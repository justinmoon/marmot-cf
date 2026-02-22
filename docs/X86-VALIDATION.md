# x86 Linux Validation (Hetzner)

Date: 2026-02-22
Host: `100.73.239.5` (same machine as `ssh hetzner`; executed via `ssh slipbot` because `openclaw@hetzner` key auth is not enabled)

## Environment

- OS: `Linux hetzner 6.12.51 #1-NixOS SMP PREEMPT_DYNAMIC`
- Arch: `x86_64`
- CPU: `AMD Ryzen 7 3700X 8-Core Processor` (16 vCPU)
- Nix: `2.31.3`

## Command run

```bash
ssh slipbot 'cd ~/code/marmot-cf && nix develop -c ./scripts/repro.sh'
```

## Result

- Repro script completed successfully.
- Worker local smoke (`wrangler dev`) returned successful responses.

From `logs/mdk-runtime-demo-startup-measure.log` on host:
- wasm compile median: `340.505 ms`
- wasm instantiate+run median: `8.198 ms`
- wasm total median: `348.671 ms`
- native process startup median: `4.187 ms`

From `logs/cf-worker-responses.log` on host:
- first request: `{"code":0,"elapsedMs":89}`
- second request: `{"code":0,"elapsedMs":18}`

## Note

Cloudflare auth/deploy was not executed on this host in this run; only local Worker dev mode was validated.
