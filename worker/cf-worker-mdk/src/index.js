import init, { run_demo_bindgen } from "./pkg/mdk_runtime_demo.js";
import wasmBinary from "./pkg/mdk_runtime_demo_bg.wasm";
const wasmReady = init(wasmBinary);

export default {
  async fetch() {
    await wasmReady;
    const t0 = Date.now();
    const code = run_demo_bindgen();
    const elapsedMs = Date.now() - t0;
    return new Response(JSON.stringify({ code, elapsedMs }), {
      headers: { "content-type": "application/json" },
      status: code === 0 ? 200 : 500,
    });
  },
};
