---
"btk": minor
---

Expand built-in filter packs and add manual/ROI tooling.

- Built-in TOML packs now cover gh, kubectl, terraform, aws, go test, jest, playwright, ruff, mypy, npm/pnpm/bun and pip/uv, each backed by bench fixtures; never_expand and exit_code_preserved stay verified.
- Add `btk filters list|validate|test <pack>`: list effective packs with builtin/user/project provenance, validate pack files with typed errors, and shape sample input with one pack.
- `btk gain` adds `--export json|csv`, `--daily` and `--by-command`, separating bytes/4 estimated exec savings from provider-reported proxy cache-read/cache-write/uncached counters; nothing leaves the machine.
- `btk report` supports `--title` and `--body` manual reports under the existing opt-in, redaction, fingerprint dedupe and daily-cap gates, while default mode returns nothing_to_report when no failure signal exists.
