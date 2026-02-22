# OpenClaw on Cloudflare Workers (what exists + practical design)

Date: 2026-02-22

## Direct answer

Yes, you should run a hybrid stack:
- TypeScript for Worker platform glue and orchestration
- Rust->WASM for MLS/crypto-critical logic

## Existing OpenClaw-on-Workers example (explicit)

1. `cloudflare/moltworker`
- https://github.com/cloudflare/moltworker
- This is a real OpenClaw deployment path on Cloudflare Workers infrastructure.
- Important nuance: it runs OpenClaw in **Cloudflare Sandbox containers**, not pure lightweight Worker isolates.
- Repo README calls out:
  - experimental status
  - Workers paid plan requirement
  - cold starts in the minute range (`Slow first request: Cold starts take 1-2 minutes`)

Implication: this proves OpenClaw can run on Cloudflare infra today, but this specific container approach does not solve fast cold-start goals by itself.

## Other relevant GitHub patterns people are using

1. `cloudflare/workers-rs`
- https://github.com/cloudflare/workers-rs
- Canonical Rust-on-Workers path; explicitly `wasm32-unknown-unknown` and no Tokio runtime assumptions.

2. `cloudflare/rustwasm-worker-template`
- https://github.com/cloudflare/rustwasm-worker-template
- End-to-end template for Rust/wasm deploy with Wrangler.

3. `wg/cf-worker-wasm`
- https://github.com/wg/cf-worker-wasm
- Minimal hybrid example: JS Worker imports wasm-bindgen JS/WASM package and calls Rust exports.

4. `Spl0itable/nosflare`
- https://github.com/Spl0itable/nosflare
- Nostr relay/service on Workers using Durable Objects + websocket flows, implemented in TS with secp via noble curves.

## How OpenClaw should map to Worker architecture

Current local OpenClaw marmot integration is sidecar-driven (Node process spawning `marmotd`):
- `~/code/openclaw-marmot/README.md`
- `~/code/openclaw-marmot/openclaw/extensions/marmot/src/channel.ts`

In Workers, replace sidecar boundary with wasm boundary:

1. Worker + Durable Objects (TS)
- inbound HTTP/chat/websocket handling
- relay/session lifecycle
- platform bindings (D1/KV/R2/Queues)
- retries/backoff/policy

2. Rust WASM module (`wasm32-unknown-unknown`)
- identity/key package lifecycle
- process welcome
- decrypt group message
- encrypt outgoing group message

3. Persistence model
- DO = serialized mutator for per-bot/group state
- D1/KV/R2 = persisted snapshots, indexes, metadata

## TS vs WASM split (recommended)

- TS:
  - Cloudflare APIs, routing, websockets, account/channel orchestration, observability
- WASM:
  - deterministic protocol logic and crypto/state-machine transitions

This split matches the successful patterns above and avoids trying to force full server/process semantics into Worker isolates.
