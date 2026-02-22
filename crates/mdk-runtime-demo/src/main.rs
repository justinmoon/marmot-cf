use std::time::Instant;

fn main() {
    let start = Instant::now();

    match mdk_runtime_demo::run_scenario() {
        Ok(()) => {
            let elapsed_ms = start.elapsed().as_secs_f64() * 1000.0;
            println!("ok elapsed_ms={elapsed_ms:.3}");
        }
        Err(e) => {
            eprintln!("error: {e}");
            std::process::exit(1);
        }
    }
}
