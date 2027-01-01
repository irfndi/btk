# BTK formal verification

No unit-test tree: BTK's runtime behaviour is covered by integration/e2e/fuzz from the build
threads; this directory holds the formal obligations.

- `lean/` — Lean 4 models and sorry-free proofs of the abstract invariants:
  token-accounting conservation, shaping budget/exit/selection, cache-prefix preservation,
  and memory-merge commutativity/idempotence/associativity.
- `tla/` — TLA+ models model-checked with [irfndi/tla-blood](https://github.com/irfndi/tla-blood):
  the proxy cache state machine, ledger crash recovery, at-most-once reporting, and concurrent
  session-store writers.

Each README maps every theorem/model to the Blood implementation obligation and the
`verify.*` capability ID it constrains. CI runs both suites in `.github/workflows/verify.yml`.
