# BTK security review

Findings, fixes and accepted design notes from the adversarial review of `main` (2027-01-02).
BTK's security posture is fail-open on availability and fail-closed on filesystem boundaries and
secret handling: shaping/hooks/proxy never block the harness, while adapters refuse surprising
file links and redaction runs before local storage or upload.

## Fixed defects

- **Recall id path traversal.** `btk recall <id>` / `btk exec --recall <id>` and the MCP
  `btk_recall` tool built `$BTK_HOME/recall/<id>.out` without validating the id, so
  `btk recall ../../../path/to/name` read any `*.out` file outside the store. Recall ids are now
  required to match the content id shape (`12` lowercase hex characters) before any filesystem
  access; everything else returns `no entry` / an MCP error.
- **Proxy absolute-form request targets.** A request line such as
  `POST http://other-host/v1/messages HTTP/1.1` sent the request (including the client's
  `Authorization` header) to `other-host` instead of the configured upstream, turning the loopback
  gateway into an open forward proxy and leaking credentials. Request targets are reduced to origin
  form (path + query) before API selection and forwarding, so only the configured upstream is ever
  contacted.
- **Colon-style credential redaction.** Redaction covered `key=value`, `Bearer` tokens, known
  prefixes and long hex blobs, but missed quoted JSON/colon assignments such as
  `"api_key":"..."` and `password: ...`, so those values reached memory, reports and MCP output.
  Redaction now also masks values after a credential key and colon, quoted or unquoted, including
  escaped quotes inside JSON strings. `Authorization: Bearer <token>` keeps its two-pass handling.

## Design notes

- **Proxy upstream routing and credentials.** `Authorization` is forwarded verbatim to whichever
  upstream serves the request. If `[proxy.routes]` sends a request named for one provider to a
  different configured upstream, that upstream receives the original credential header. This is
  intentional for OpenAI-compatible relays, but operators should only route to providers they trust
  with those headers. The listener binds loopback only.
- **Proxy session accounting is in-memory and unbounded.** Every distinct session id seen in a
  request body/header gets an entry in the gateway's session map (window=0 retains all entries for
  the process lifetime). Loopback-only and bounded by process restart; run with a rolling window or
  restart for long-lived gateways exposed to untrusted local clients.
- **MCP line buffering.** `btk mcp` accumulates stdin until a newline; a very long line without one
  is buffered in memory. The peer is the harness parent process, not a network client.
- **Recall store links and permissions.** Recall entries are written as plain files under the user's
  data directory with default umask permissions and content-addressed names. `btk recall` only
  reads ids that match the generated shape; a local attacker able to create a symlinked `*.out`
  with a valid id can affect what recall returns, which is already within their file access.
- **Installer trust model.** Releases are verified against `SHA256SUMS` before install and fail
  closed on a missing/mismatched entry. The source-build fallback clones git and compiles locally
  without a release checksum, as printed in the installer output.
- **Hook payload limits.** Hook stdin is capped at 4 MiB; larger or malformed payloads return the
  neutral `{}` response with exit 0.
- **Adapter file writes.** Config replacement preserves live permissions via atomic chmod before
  rename, keeps symlinks as symlinks, refuses hardlinked targets and fails closed on dangling
  symlinks and non-regular backup paths (covered by existing adapter tests).
- **Redaction is best-effort.** Known provider prefixes, long hex, e-mail addresses, home paths,
  `Bearer` values and named credential fields are masked; arbitrary high-entropy values under
  unrecognised field names cannot be identified reliably. Reports remain opt-in.

## Tested and held

- PreToolUse rewriter: pipes, redirections, lists, subshells, command substitution, backticks,
  comments, newlines, env assignments, builtins, interactive tools, double-writes and already-btk
  commands stay untouched or wrap once; path quoting preserves spaces and quotes.
- Hook envelopes: malformed JSON, empty stdin, unknown events and oversized payloads return `{}`
  with exit 0; unknown input fields are preserved.
- Proxy: loopback listener, header validation (no CRLF injection), hop-header stripping, SSE
  passthrough, fail-open corrupt config/ledger.
- Memory/ledger/report SQLite paths use parameterised statements; corrupt stores quarantine or
  read as empty; ledger conservation constraints hold.
- Installer: checksum mismatch, missing `SHA256SUMS`, missing asset entry and runtime-validation
  failure fail closed and leave an existing binary intact.
