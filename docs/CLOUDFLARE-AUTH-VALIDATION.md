# Cloudflare Auth Validation

Date: 2026-02-22
Repo: `marmot-cf`

## Auth

`wrangler whoami` succeeded for account:
- account id: `3efee88789aea868c425eb15aba7e728`
- email: `justin@pikachat.org`

## workers.dev setup

Initially deploy failed because no workers.dev subdomain existed.
A subdomain was registered for the account:
- `marmotcfjustin.workers.dev`

## Deployment

Worker:
- name: `mdk-openmls-wasm-probe`
- URL: `https://mdk-openmls-wasm-probe.marmotcfjustin.workers.dev`
- latest version id: `544dd427-201a-48c6-b521-658552ea6963`

`wrangler deployments list` shows successful deployments for this worker.

## Runtime response sanity check

Direct `curl` from this shell to the workers.dev URL currently fails TLS handshake.
To confirm edge execution, a public fetch proxy request was used:

- `https://r.jina.ai/http://mdk-openmls-wasm-probe.marmotcfjustin.workers.dev/`
- response body: `{"code":0,"elapsedMs":0}`

That confirms the deployed worker executes and returns the expected JSON payload.
