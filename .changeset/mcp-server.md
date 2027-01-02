---
"btk": minor
---

Add a stdio MCP server (`btk mcp`) and idempotent MCP registration (`btk init --mcp`). The server speaks JSON-RPC 2.0 line-delimited over stdio and serves `btk_recall` (paginated recall-store retrieval), `btk_memory_search`, `btk_memory_add`, `btk_context` and `btk_gain`, with all output and stored memory redacted and malformed frames answered as clean JSON-RPC errors instead of crashing. `btk init --mcp` registers the resolved absolute btk binary in each harness's MCP config (JSON `mcpServers`, opencode `mcp`, Zed `context_servers`, Codex TOML) without clobbering existing servers; reruns are idempotent, live permissions (0600/0644) are preserved through an atomic temp file, symlinked configs stay symlinked, and hardlinks or dangling symlinks fail closed in dry-run and apply. `btk uninstall` removes only the btk MCP entry. Dry-run and JSON output no longer echo raw config or instruction contents.
