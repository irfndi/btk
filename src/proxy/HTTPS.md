# Upstream HTTPS check

`btk proxy` now links the `tls.awslc` + `crypto.awslc` backends, so the default upstreams
(`https://api.anthropic.com`, `https://api.openai.com`) work without a code change while the
local listener stays plain HTTP on loopback.

The TLS backend is early/unaudited in Blood (see `research/blood-capability-report.md`). The
shim links AWS-LC, but the Blood bindings are not audited.

## Manual check performed on 2027-01-02

```sh
# Start the gateway with default HTTPS upstreams
BTK_HOME=$(mktemp -d) ./btk proxy --port 18096 >/tmp/btk-proxy.log 2>&1 &
sleep 0.4

# A real TLS handshake reaches Anthropic and returns its 401 auth error
curl -sS -X POST http://127.0.0.1:18096/v1/messages \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: invalid-test-key' \
  --data '{"model":"claude-sonnet-4-5","max_tokens":1,"messages":[{"role":"user","content":"hi"}]}'
# => {"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"},...}
```

A local self-signed TLS stub is not used in CI because the binary trusts the system root store;
use a certificate trusted by your OS when exercising a local HTTPS upstream. Plain HTTP loopback
stubs remain covered by `src/proxy_e2e_tests.blood`.
