use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

use wasmtime::{Engine, Linker, Module, Store};
use wasmtime_wasi::p2::WasiCtxBuilder;
use wasmtime_wasi::preview1;

fn stat_median(values: &[Duration]) -> Duration {
    let mut sorted = values.to_vec();
    sorted.sort_unstable();
    sorted[sorted.len() / 2]
}

fn stat_avg(values: &[Duration]) -> Duration {
    let total_nanos: u128 = values.iter().map(Duration::as_nanos).sum();
    Duration::from_nanos((total_nanos / values.len() as u128) as u64)
}

fn fmt_ms(d: Duration) -> String {
    format!("{:.3}", d.as_secs_f64() * 1000.0)
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 3 {
        eprintln!("usage: measure_startup <wasm_path> <native_path> [iterations]");
        std::process::exit(2);
    }

    let wasm_path = &args[1];
    let native_path = &args[2];
    let iterations: usize = args.get(3).and_then(|s| s.parse().ok()).unwrap_or(100);

    let engine = Engine::default();
    let mut compile_times = Vec::with_capacity(iterations);
    let mut inst_run_times = Vec::with_capacity(iterations);
    let mut total_wasm_times = Vec::with_capacity(iterations);

    for _ in 0..iterations {
        let t0 = Instant::now();
        let module = Module::from_file(&engine, wasm_path)?;
        let compile_dt = t0.elapsed();

        let t1 = Instant::now();
        let mut linker = Linker::new(&engine);
        preview1::add_to_linker_sync(&mut linker, |wasi| wasi)?;
        let mut wasi_builder = WasiCtxBuilder::new();
        let wasi = wasi_builder.build_p1();
        let mut store = Store::new(&engine, wasi);
        let instance = linker.instantiate(&mut store, &module)?;
        let start = instance.get_typed_func::<(), ()>(&mut store, "_start")?;
        start.call(&mut store, ())?;
        let inst_run_dt = t1.elapsed();

        compile_times.push(compile_dt);
        inst_run_times.push(inst_run_dt);
        total_wasm_times.push(compile_dt + inst_run_dt);
    }

    let mut native_times = Vec::with_capacity(iterations);
    for _ in 0..iterations {
        let t0 = Instant::now();
        let status = Command::new(native_path)
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()?;
        if !status.success() {
            return Err(format!("native process failed: {status}").into());
        }
        native_times.push(t0.elapsed());
    }

    println!("iterations: {iterations}");
    println!(
        "wasm compile: median={} ms avg={} ms",
        fmt_ms(stat_median(&compile_times)),
        fmt_ms(stat_avg(&compile_times))
    );
    println!(
        "wasm instantiate+run: median={} ms avg={} ms",
        fmt_ms(stat_median(&inst_run_times)),
        fmt_ms(stat_avg(&inst_run_times))
    );
    println!(
        "wasm total (compile+run): median={} ms avg={} ms",
        fmt_ms(stat_median(&total_wasm_times)),
        fmt_ms(stat_avg(&total_wasm_times))
    );
    println!(
        "native process startup: median={} ms avg={} ms",
        fmt_ms(stat_median(&native_times)),
        fmt_ms(stat_avg(&native_times))
    );

    Ok(())
}
