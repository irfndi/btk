---
"btk": minor
---

Add the turnkey recall and proxy UX. A top-level `btk recall <id>` alias prints a stored full output, `btk recall --list` / `--prune` manage the store, and `[recall]` (or `[exec]`) sets `retention_days` (default 30) plus `max_entries` / `max_bytes` caps so `~/.local/share/btk/recall/` cannot grow unbounded. The proxy now stamps pruned, trimmed and shaped tool results with a recall id, declares a `btk_retrieve` tool when it is cache-safe, and answers `btk_retrieve` tool calls from the store on the request path. `btk proxy service install|uninstall|status|start|stop` writes a loopback-only systemd --user unit or launchd plist, `btk init --proxy` opt-in wires Claude Code, Codex and OpenCode base URLs (preserving secrets, file modes and symlinks, failing closed on hardlinks and dangling symlinks), and `btk launch <claude|codex|opencode> [args...]` ensures the proxy is healthy and exports its base URL to that child only, failing open when it is not.
