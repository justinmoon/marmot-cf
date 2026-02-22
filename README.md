# marmot-cf

Proof-of-concept repo showing MDK/OpenMLS can run in WebAssembly for both:

- `wasm32-wasip1` (Wasmtime/server runtime)
- `wasm32-unknown-unknown` (Cloudflare Workers style runtime)

Goal: demonstrate that startup can be sub-100ms when wasm compilation is cached/precompiled.

## What this demo contains

- `crates/mdk-runtime-demo/`
  - Real MLS path in Rust:
    - key package creation
    - group create
    - welcome process
    - decrypt incoming message
    - encrypt outgoing message
- `crates/mdk-wasm-probe/`
  - Minimal compile probe for `mdk-core` on wasm targets
- `crates/startup-baseline/`
  - Wasmtime startup measurement harness
- `worker/cf-worker-mdk/`
  - Cloudflare Worker demo that imports wasm-bindgen output
- `patches/`
  - `openmls` and `mdk` patches used for current wasm support path
- `logs/`
  - Captured build/runtime evidence from successful runs
- `docs/REPORT.md`
  - Results and measurements
- `docs/OPENCLAW-WORKERS.md`
  - OpenClaw-on-Cloudflare architecture notes and references

## Quick start

Use the repo dev shell (self-contained):

```bash
cd ~/code/marmot-cf
nix develop
```

Then run in shell:

```bash
./scripts/repro.sh
```

One-shot form:

```bash
nix develop -c ./scripts/repro.sh
```

Optional (skip worker smoke):

```bash
SKIP_WRANGLER=1 ./scripts/repro.sh
```

## Dependency model (GitHub-publishable)

No local path dependencies are used by the Rust crates.

Pinned git dependencies:
- `mdk-core` / `mdk-memory-storage` from `https://github.com/justinmoon/mdk.git` at `b263dbb54aedb8541791703d80a13d3d8cae9a31`
- OpenMLS crates patched via `[patch.crates-io]` from `https://github.com/justinmoon/openmls.git` at `03f0fddbf7f7fcd61d4c54a8902520bb7be92754`

`patches/` is kept as a readable record of what changed upstream.

## Result snapshot

From the latest benchmark run (`logs/mdk-runtime-demo-startup-measure.log`):

- wasm compile median: `138.355 ms`
- wasm instantiate+run median: `4.208 ms`
- wasm total median: `142.528 ms`
- native process startup median: `3.279 ms`

Interpretation:
- compile-on-demand is >100ms
- instantiate+run is single-digit ms
- production should precompile/cache wasm module
