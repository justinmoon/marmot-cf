# WASM Startup POC Report

Date: 2026-02-22
Repo: `marmot-cf`

## Summary

This demo proves MDK/OpenMLS can be built and executed in WebAssembly for both:

- `wasm32-wasip1` (Wasmtime)
- `wasm32-unknown-unknown` (Cloudflare Worker runtime style)

It also measures startup behavior for a real MLS flow.

## What was demonstrated

1. `mdk-core` compiles for `wasm32-wasip1` and `wasm32-unknown-unknown` with local dependency patching.
2. OpenMLS target gating behavior works as intended:
- unknown target without `js` fails
- unknown target with `js` passes
- wasip1 target passes
3. Real MLS flow runs in wasm (`crates/mdk-runtime-demo`):
- key package lifecycle
- welcome process
- decrypt inbound group message
- encrypt outbound group message
4. Cloudflare Worker local integration works with wasm-bindgen glue (`worker/cf-worker-mdk`).
   - latest response sample (`logs/cf-worker-responses.log`): cold-ish `65 ms`, warm `7 ms`, both `code=0`.

## Latest benchmark snapshot

Source: `logs/mdk-runtime-demo-startup-measure.log`

- wasm compile median: `138.355 ms`
- wasm instantiate+run median: `4.208 ms`
- wasm total median: `142.528 ms`
- native process startup median: `3.279 ms`

Interpretation:
- compile-on-demand exceeds 100ms
- instantiate+run is already single-digit ms
- target architecture for low-latency startup: precompile/cache module

## Dependency details

The demo crates are publishable and use pinned git dependencies (not local path deps):

- OpenMLS fork: `https://github.com/justinmoon/openmls.git` @ `03f0fddbf7f7fcd61d4c54a8902520bb7be92754`
- MDK fork: `https://github.com/justinmoon/mdk.git` @ `b263dbb54aedb8541791703d80a13d3d8cae9a31`

`patches/` keeps a readable diff record of what was changed.

## How to reproduce

```bash
cd ~/code/marmot-cf
nix develop -c ./scripts/repro.sh
```
