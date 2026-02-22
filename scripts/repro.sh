#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OPENMLS_DIR="$ROOT_DIR/.deps/openmls"
OPENMLS_FORK_URL="https://github.com/justinmoon/openmls.git"
OPENMLS_REV="03f0fddbf7f7fcd61d4c54a8902520bb7be92754"
MDK_FORK_URL="https://github.com/justinmoon/mdk.git"
MDK_REV="b263dbb54aedb8541791703d80a13d3d8cae9a31"
LOG_DIR="$ROOT_DIR/logs"

mkdir -p "$ROOT_DIR/.deps" "$LOG_DIR/openmls-main" "$ROOT_DIR/worker/cf-worker-mdk/src/pkg"

echo "Using OpenMLS fork: $OPENMLS_FORK_URL @ $OPENMLS_REV"
echo "Using MDK fork: $MDK_FORK_URL @ $MDK_REV"

if [[ ! -d "$OPENMLS_DIR/.git" ]]; then
  git clone "$OPENMLS_FORK_URL" "$OPENMLS_DIR"
fi

git -C "$OPENMLS_DIR" fetch origin
git -C "$OPENMLS_DIR" checkout --detach "$OPENMLS_REV"

(
  cd "$OPENMLS_DIR"
  if cargo check -p openmls --target wasm32-unknown-unknown >"$LOG_DIR/openmls-main/openmls-unknown-nojs.log" 2>&1; then
    echo "Expected wasm32-unknown-unknown without js to fail, but it passed."
    exit 1
  fi
  cargo check -p openmls --target wasm32-unknown-unknown -F js >"$LOG_DIR/openmls-main/openmls-unknown-js.log" 2>&1
  cargo check -p openmls --target wasm32-wasip1 >"$LOG_DIR/openmls-main/openmls-wasip1-no-wasi.log" 2>&1
  cargo check -p openmls --target wasm32-wasip1 -F wasi >"$LOG_DIR/openmls-main/openmls-wasip1-wasi.log" 2>&1
)

cargo build --manifest-path "$ROOT_DIR/crates/mdk-wasm-probe/Cargo.toml" --target wasm32-unknown-unknown --features unknown >"$LOG_DIR/mdk-wasm-probe-unknown.log" 2>&1
cargo build --manifest-path "$ROOT_DIR/crates/mdk-wasm-probe/Cargo.toml" --target wasm32-wasip1 --features wasi >"$LOG_DIR/mdk-wasm-probe-wasip1.log" 2>&1

cargo build --manifest-path "$ROOT_DIR/crates/mdk-runtime-demo/Cargo.toml" --target wasm32-unknown-unknown --release --features unknown >"$LOG_DIR/mdk-runtime-demo-unknown-build.log" 2>&1
cargo build --manifest-path "$ROOT_DIR/crates/mdk-runtime-demo/Cargo.toml" --target wasm32-wasip1 --release --features wasi >"$LOG_DIR/mdk-runtime-demo-wasip1-build.log" 2>&1
cargo build --manifest-path "$ROOT_DIR/crates/mdk-runtime-demo/Cargo.toml" --release >"$LOG_DIR/mdk-runtime-demo-native-build.log" 2>&1
"$ROOT_DIR/crates/mdk-runtime-demo/target/release/mdk-runtime-demo" >"$LOG_DIR/mdk-runtime-demo-native.log" 2>&1

cargo run --manifest-path "$ROOT_DIR/crates/startup-baseline/Cargo.toml" --release --bin measure_startup -- \
  "$ROOT_DIR/crates/mdk-runtime-demo/target/wasm32-wasip1/release/mdk-runtime-demo.wasm" \
  "$ROOT_DIR/crates/mdk-runtime-demo/target/release/mdk-runtime-demo" \
  >"$LOG_DIR/mdk-runtime-demo-startup-measure.log" 2>&1

wasm-bindgen --target web --out-dir "$ROOT_DIR/worker/cf-worker-mdk/src/pkg" \
  "$ROOT_DIR/crates/mdk-runtime-demo/target/wasm32-unknown-unknown/release/mdk_runtime_demo.wasm"
cp "$ROOT_DIR/crates/mdk-runtime-demo/target/wasm32-unknown-unknown/release/mdk_runtime_demo.wasm" \
  "$ROOT_DIR/worker/cf-worker-mdk/src/mdk_runtime_demo.wasm"

if [[ "${SKIP_WRANGLER:-0}" != "1" ]]; then
  (
    cd "$ROOT_DIR/worker/cf-worker-mdk"
    npx wrangler dev --local >"$LOG_DIR/cf-worker-dev.log" 2>&1 &
    WRANGLER_PID=$!
    trap 'kill "$WRANGLER_PID" >/dev/null 2>&1 || true' EXIT
    sleep 8
    {
      date -u
      curl -sS http://127.0.0.1:8787/
      curl -sS http://127.0.0.1:8787/
    } >"$LOG_DIR/cf-worker-responses.log"
    kill "$WRANGLER_PID" >/dev/null 2>&1 || true
    wait "$WRANGLER_PID" >/dev/null 2>&1 || true
    trap - EXIT
  )
else
  echo "Skipping wrangler smoke test (SKIP_WRANGLER=1)"
fi

echo "Repro complete. Key log: $LOG_DIR/mdk-runtime-demo-startup-measure.log"
