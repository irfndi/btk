---
"btk": minor
---

Add `btk doctor --verify [--json]` and native plugins for Pi/Oh My Pi, Hermes and OpenClaw. `doctor --verify` checks every detected and wired harness: the configured hook command or plugin path exists, the `btk` binary resolves and is executable, settings files warn when group/world-readable, and each configured hook command runs a synthetic fail-open payload plus a shaping round-trip in an isolated `BTK_HOME`. Init and uninstall now preserve symlinked config targets and live permission bits (new settings files are 0600), refuse hardlinked files and dangling symlinks in both dry-run and apply, and never echo raw config or instruction contents in `--dry-run`/`--json`.
