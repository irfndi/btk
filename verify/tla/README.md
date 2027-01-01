# BTK TLA+ models

Four bounded TLA+ modules checked with [tla-blood](https://github.com/irfndi/tla-blood), a TLA+
model checker written in Blood. They cover the concurrent/protocol side of BTK that the Lean
proofs cannot express.

## Run

Build tla-blood from source at the pinned commit (CI uses the same pin) with Blood 0.0.30:

```sh
git clone https://github.com/irfndi/tla-blood.git /tmp/tla-blood
cd /tmp/tla-blood
git checkout 7253f09c02ec4c1e96de8eaea4cc952eef4c5ce3246c34fd54e2f3470b0085b5
blood build tla_blood.main -o ./tla-blood
```

Then from the repository root:

```sh
verify/tla/check.sh /tmp/tla-blood/tla-blood
```

`check.sh` runs every spec and requires exit code 0 with "No error has been found." It then
re-runs each spec with `--invariant SanityViolated` (a deliberately too-strong invariant) and
requires exit code 12, proving each model explores states and the safety invariants are not
vacuously true.

Each spec's config (`<Name>.cfg`) lists its `INIT`, `NEXT` and invariants.

## Model → Blood obligation

| Capability (`corpus/capabilities.yaml`) | Module | Invariants | Blood obligation it constrains |
|---|---|---|---|
| `verify.proxy_state_machine` | `ProxyCacheStateMachine.tla` | `CachePrefixIntact`, `BoundaryBound` | The proxy session may append messages, compact/edit/prune only the dirty suffix after `boundary`, and advance the boundary only by snapshotting the message it covers. Index `<= boundary` always equals the provider-cached snapshot: no edit may touch a cached message. |
| `verify.ledger_crash_recovery` | `LedgerCrashRecovery.tla` | `Conservation`, `PendingValid` | A crash at any step (staged event in flight, or idle/restart) leaves the durable ledger equal to `sumBefore - sumAfter` over committed events. An event is either committed atomically or dropped; never counted twice. Concurrent/repeated `Begin` is disallowed while a node is pending. |
| `verify.report_at_most_once` | `ReportAtMostOnce.tla` | `NoDuplicateIssue`, `WithinRateLimit` | Auto-reporting creates at most one issue per fingerprint: only the `"open"` marker may send, an ambiguous timeout marks `"sent"` so it is never retried, and only a definite failure (`Lost`) returns to `"open"` without creating. Per-window send count never exceeds the budget and `budget` never goes negative. |
| `verify.store_concurrency` | `StoreConcurrency.tla` | `NoLostUpdate`, `NoTornVersion` | Two session-store writers using optimistic compare-and-swap on `version`: a stale writer re-reads instead of overwriting. When both finish, both updates are present (`memory = 2`) and `version = memory`. |

## Bounds

All models are finite for fast CI (a few thousand states at most):

- `ProxyCacheStateMachine`: 4 transcript slots, message ids `0..3`.
- `LedgerCrashRecovery`: tokens `0..3`, at most 2 committed events.
- `ReportAtMostOnce`: 2 fingerprints, rate budget 2.
- `StoreConcurrency`: 2 writers (`"a"`, `"b"`).

## Notes on the tla-blood subset

The pinned tla-blood slice supports the operators used here (bulleted conjunctions, `\E`/`\A`,
function constructors/updates `[f EXCEPT ![...] = ...]`, `IF ... THEN ... ELSE ...`, `UNCHANGED`,
`INVARIANT`, `--invariant`). It does not implement `LET`, `INSTANCE`, sequence operators or
liveness, so each module is self-contained and safety-only with fixed-size function maps.
