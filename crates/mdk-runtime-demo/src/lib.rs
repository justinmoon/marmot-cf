use mdk_core::groups::NostrGroupConfigData;
use mdk_core::prelude::*;
use mdk_memory_storage::MdkMemoryStorage;
use nostr::{EventBuilder, EventId, Kind, Keys, RelayUrl};
#[cfg(target_arch = "wasm32")]
use wasm_bindgen::prelude::*;

pub fn run_scenario() -> Result<(), String> {
    let relay_url = RelayUrl::parse("wss://relay.example.com").map_err(|e| e.to_string())?;

    let alice_keys = Keys::generate();
    let bob_keys = Keys::generate();

    let alice_mdk = MDK::new(MdkMemoryStorage::default());
    let bob_mdk = MDK::new(MdkMemoryStorage::default());

    let (bob_kp_hex, bob_kp_tags, _hash_ref) = bob_mdk
        .create_key_package_for_event(&bob_keys.public_key(), [relay_url.clone()])
        .map_err(|e| e.to_string())?;

    let bob_kp_event = EventBuilder::new(Kind::MlsKeyPackage, bob_kp_hex)
        .tags(bob_kp_tags)
        .sign_with_keys(&bob_keys)
        .map_err(|e| e.to_string())?;

    let config = NostrGroupConfigData::new(
        "WASM Demo Group".to_string(),
        "local wasm runtime probe".to_string(),
        None,
        None,
        None,
        vec![relay_url],
        vec![alice_keys.public_key(), bob_keys.public_key()],
    );

    let create = alice_mdk
        .create_group(&alice_keys.public_key(), vec![bob_kp_event], config)
        .map_err(|e| e.to_string())?;

    let welcome = create
        .welcome_rumors
        .first()
        .ok_or_else(|| "missing welcome rumor".to_string())?;

    bob_mdk
        .process_welcome(&EventId::all_zeros(), welcome)
        .map_err(|e| e.to_string())?;

    let pending = bob_mdk
        .get_pending_welcomes(None)
        .map_err(|e| e.to_string())?
        .into_iter()
        .next()
        .ok_or_else(|| "missing pending welcome".to_string())?;

    bob_mdk.accept_welcome(&pending).map_err(|e| e.to_string())?;

    let rumor = EventBuilder::new(Kind::Custom(9), "hello from wasm").build(alice_keys.public_key());
    let wrapped_msg = alice_mdk
        .create_message(&create.group.mls_group_id, rumor)
        .map_err(|e| e.to_string())?;

    bob_mdk
        .process_message(&wrapped_msg)
        .map_err(|e| e.to_string())?;

    let bob_group = bob_mdk
        .get_groups()
        .map_err(|e| e.to_string())?
        .into_iter()
        .next()
        .ok_or_else(|| "missing joined group".to_string())?;

    let messages = bob_mdk
        .get_messages(&bob_group.mls_group_id, None)
        .map_err(|e| e.to_string())?;

    if messages.is_empty() {
        return Err("no decrypted messages found".to_string());
    }

    Ok(())
}

#[no_mangle]
pub extern "C" fn run_demo() -> i32 {
    match run_scenario() {
        Ok(()) => 0,
        Err(_) => 1,
    }
}

#[cfg_attr(target_arch = "wasm32", wasm_bindgen)]
pub fn run_demo_bindgen() -> i32 {
    run_demo()
}
