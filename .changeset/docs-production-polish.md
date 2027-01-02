---
"btk": patch
---

Documentation production polish and CLI help consistency.

- README is now a complete front door: quickstart, the full 23-harness wiring table with
  `btk doctor --verify`, the real command surface, current benchmark numbers with reproduction
  commands, the verification story and updated caveats.
- Add `docs/cli.md` (every command and flag as implemented), `docs/troubleshooting.md`
  (hooks, proxy, ledger/`BTK_HOME`, config, recall, reporting, MCP), `docs/security.md` (local
  stores, what never leaves the machine, report opt-in flow, permissions, crypto limits) and
  `docs/upgrading.md` (versioning, releases, upgrades).
- Fix the generated capabilities doc link to the compatibility matrix and the stale architecture
  command table/config notes.
- `btk memory|context|corpus|ledger|filters|mcp|doctor --help` now prints usage with exit code 0
  instead of an unknown-subcommand error or silence.
