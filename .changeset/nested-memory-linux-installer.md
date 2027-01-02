---
"btk": patch
---

Fix memory ingestion for harness session files nested in dated or project directories, such as Codex `sessions/YYYY/MM/DD/rollout-*.jsonl`, while skipping symlink loops and non-candidate files. Harden the Linux release path with native glibc x86_64/arm64 assets, checksum and asset-entry validation, staged runtime validation before replacing an existing `btk`, no source fallback for a pinned missing release asset, and clearer musl or older-glibc guidance.
