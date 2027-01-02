---
"btk": patch
---

Make the shared stores safe under concurrency and crash recovery: ledger and memory writers serialize through a bounded lock and SQLite busy timeout instead of quarantining a healthy database on lock contention, transient lock/not-found errors are retried with backoff, the memory schema migration is transactional and self-heals a version marker left without its table, recall writes are atomic and never prune the entry they just saved, and `SIGKILL` mid-write, corrupt/truncated stores and read-only homes stay fail-open with a usable store. Adds bounded concurrency, crash-recovery and proxy-streaming stress tests in `src/concurrency_tests.blood`.
