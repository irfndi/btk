# BTK capabilities (generated from corpus/capabilities.yaml)

> Generated 2027-01-02 from `corpus/capabilities.yaml` by `btk corpus docs`. Do not edit by hand.

Totals: 81 capabilities — 70 implemented, 11 in-progress, 0 planned.

Every implemented capability must name at least one evidence artefact; `btk corpus coverage` and CI enforce it. The harness × capability matrix is in [`compatibility-matrix.md`](compatibility-matrix.md).

## exec

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `exec.command_rewrite` | implemented | Rewrite recognized shell commands into BTK-aware equivalents before they run, without the agent knowing. | integration, e2e, fuzz | `src/exec/rewrite.blood`, `src/hooks/hooks.blood`, `src/adapters/spec.blood`, `src/rewrite_tests.blood`, `tests/fixtures/replay/claude_pre_tool_use.json`, `tests/fixtures/replay/codex_pre_tool_use.json`, `tests/fixtures/replay/gemini_before_tool.json`, `tests/fixtures/replay/grok_pre_tool_use.json`, `tests/fixtures/replay/copilot_pre_tool_use.json` |
| `exec.filter.tests` | implemented | Test, build and lint output keeps failures, assertions and locations; passes collapse to counts. | integration, e2e, fuzz | `src/exec/shape.blood`, `src/exec/classify.blood`, `src/exec_tests.blood`, `src/exec_e2e_tests.blood`, `tests/fixtures/pytest.txt`, `tests/fixtures/cargo_test.txt`, `tests/fixtures/tsc.txt`, `tests/fixtures/vitest.txt`, `filters/test.toml`, `filters/build.toml`, `filters/lint.toml`, `filters/go-test.toml`, `filters/jest.toml`, `filters/playwright.toml`, `src/fuzz_tests.blood` |
| `exec.filter.vcs` | implemented | git status/diff/log become compact summaries with reduced diff context and one line per commit. | integration, e2e, fuzz | `src/exec/shape.blood`, `src/exec_e2e_tests.blood`, `tests/fixtures/git_status.txt`, `tests/fixtures/git_diff.txt`, `tests/fixtures/git_log.txt`, `filters/git-status.toml`, `filters/git-diff.toml`, `filters/git-log.toml`, `src/fuzz_tests.blood` |
| `exec.filter.search` | implemented | ls/tree/find/grep/rg output is grouped, counted and long lines cut. | integration, e2e, fuzz | `src/exec/shape.blood`, `src/exec_e2e_tests.blood`, `tests/fixtures/rg.txt`, `tests/fixtures/ls.txt`, `filters/search.toml`, `filters/find.toml`, `filters/listing.toml`, `src/fuzz_tests.blood` |
| `exec.filter.infra` | implemented | docker/kubectl/terraform/cloud command output keeps essential fields only. | integration, e2e, fuzz | `src/exec/shape.blood`, `src/exec_e2e_tests.blood`, `tests/fixtures/docker_build.txt`, `filters/docker.toml`, `filters/net.toml`, `filters/kubectl.toml`, `filters/terraform.toml`, `filters/aws.toml`, `src/fuzz_tests.blood` |
| `exec.generic.cap` | implemented | Unfiltered commands get a fail-safe cap/dedupe/group pass that never prints more than the raw output. | e2e, fuzz, lean | `src/exec/shape.blood`, `verify/lean/BTK/Shaping.lean#shape_budget`, `src/exec_tests.blood`, `src/fuzz_tests.blood`, `src/exec_packs_tests.blood` |
| `exec.output_transform` | implemented | Non-shell tool results (Read/Grep/MCP) are shaped where a harness can rewrite tool output. | integration, e2e, fuzz | `src/hooks/hooks.blood`, `src/adapters_tests.blood`, `tests/fixtures/replay/claude_post_tool_use.json` |
| `exec.fail_safe` | implemented | Every hook fails open: errors, timeouts or malformed input leave the command untouched; exit code, stderr and signal survive. | fuzz, lean, e2e | `src/exec/shape.blood#fail_open`, `verify/lean/BTK/Shaping.lean#shape_selection`, `src/exec_tests.blood`, `src/adapters_tests.blood`, `tests/fixtures/replay/codex_post_tool_use.json`, `src/exec_e2e_tests.blood`, `src/fuzz_tests.blood` |
| `exec.lossy_summary` | in-progress | Opt-in lossy summaries declare what was dropped and how to recover the original. | e2e, fuzz | `src/exec/shape.blood (SUMMARY_MARKER, summarize_*)`, `src/exec_packs_tests.blood (lossy summary integration + property tests)`, `src/exec_e2e_tests.blood (lossy summaries cut bytes and recall restores the original byte for byte)` |
| `exec.recall` | implemented | Retrieve the original command/tool output from a local content-addressed store by id or path with TTL. | integration, e2e | `src/exec/store.blood`, `src/exec/recall.blood`, `src/exec.blood`, `src/exec_e2e_tests.blood`, `src/recall_proxy_ux_e2e_tests.blood`, `tests/fixtures/replay/exec_pytest.txt` |
| `exec.bypass` | implemented | Run one command unfiltered with `btk bypass`, still counted in the ledger. | integration, e2e | `src/exec/bypass.blood`, `src/exec.blood`, `src/cli.blood`, `src/rewrite_tests.blood` |
| `exec.tee` | implemented | Spill the full output to a local artifact and emit only a pointer when output exceeds the cap. | e2e | `src/exec.blood`, `src/exec_e2e_tests.blood`, `src/exec_e2e_tests.blood` |
| `exec.filter_packs` | implemented | Editable TOML filter packs extend or disable built-in shapes per kind or command prefix, layered user then project with fail-open fallback. | integration, e2e, fuzz | `src/exec/packs.blood`, `src/exec/filters.blood`, `filters/README.md`, `filters/gh.toml`, `filters/npm.toml`, `filters/ruff.toml`, `filters/mypy.toml`, `filters/pip-uv.toml`, `src/exec_packs_tests.blood`, `src/exec_filters_tests.blood`, `src/exec_e2e_tests.blood` |

## proxy

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `proxy.gateway.anthropic` | implemented | A local Anthropic Messages-compatible gateway relays /v1/messages with streaming passthrough. | integration, e2e | `src/proxy/proxy.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.gateway.openai` | implemented | The same gateway speaks OpenAI Chat Completions and Responses, streaming unchanged. | integration, e2e | `src/proxy/proxy.blood`, `src/proxy/usage.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.fail_open` | implemented | Any proxy error or timeout forwards the request unmodified to the real upstream. | e2e | `src/proxy/proxy.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.cache_safe_edit` | implemented | Proxy edits happen only at provider cache-safe boundaries; cache-breaking transforms are rejected. | lean, tla, e2e | `verify/lean/BTK/Cache.lean#cache_prefix_intact`, `verify/tla/ProxyCacheStateMachine.tla`, `src/proxy/editor.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood`, `tests/proxy_cache_replay.py`, `src/fuzz_tests.blood` |
| `proxy.cache_align` | implemented | Stabilise the cached prefix: stable ordering, breakpoint placement and stripping of volatile content. | integration, e2e, lean, fuzz | `src/proxy/editor.blood`, `src/proxy/config.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood`, `tests/proxy_cache_replay.py`, `verify/lean/BTK/Cache.lean#cache_prefix_intact`, `src/fuzz_tests.blood` |
| `proxy.tool_result_prune` | implemented | Oversized tool results are replaced by a preview + marker with an in-request retrieve tool (CCR-style). | integration, e2e, tla | `src/proxy/editor.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood`, `verify/tla/ProxyCacheStateMachine.tla`, `tests/proxy_cache_replay.py`, `src/fuzz_tests.blood` |
| `proxy.history_compact` | implemented | Deterministic history dedupe/compaction at a cache-safe boundary, preserving the prefix. | integration, e2e, lean | `src/proxy/editor.blood`, `src/proxy_tests.blood`, `verify/lean/BTK/Cache.lean#cache_prefix_intact`, `tests/proxy_cache_replay.py`, `src/fuzz_tests.blood` |
| `proxy.cache_accounting` | implemented | Every request records provider cache read/write/uncached token usage. | integration, e2e | `src/proxy/usage.blood`, `src/proxy/proxy.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.session_budget` | implemented | Per-session token/cost budgets with warn and stop thresholds. | integration, e2e | `src/proxy/budget.blood`, `src/proxy/proxy.blood`, `src/proxy/config.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.model_route` | implemented | Eligible auxiliary or large-read requests route to a cheaper model while keeping the cache warm and sticky. | integration, e2e | `src/proxy/route.blood`, `src/proxy/config.blood`, `src/proxy/proxy.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.endpoint_config` | implemented | Upstream endpoints (Anthropic, OpenAI, any OpenAI-compatible base URL), port and profiles are configurable from the TOML config with sane defaults. | integration, e2e | `src/proxy/config.blood`, `src/proxy/proxy.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood`, `docs/architecture.md` |
| `proxy.request_hook_bridge` | implemented | Apply the same cache-safe edits through native request hooks where a harness exposes them. | integration, e2e | `src/proxy/bridge.blood`, `src/proxy/editor.blood`, `src/hooks/hooks.blood`, `src/adapters/spec.blood`, `src/adapters_tests.blood`, `src/proxy_tests.blood`, `src/proxy_e2e_tests.blood` |
| `proxy.service` | implemented | `btk proxy service install|uninstall|status|start|stop` writes a user-level systemd --user unit or launchd plist for the loopback-only proxy, and `btk launch <claude|codex|opencode>` exports its base URL per child with fail-open behaviour. | integration, e2e | `src/proxy/service.blood`, `src/launch.blood`, `src/recall_proxy_ux_e2e_tests.blood`, `src/proxy_e2e_tests.blood` |

## memory

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `memory.store` | implemented | One local schema for observations, decisions, facts and the session ledger. | integration, tla | `src/memory/store.blood`, `src/memory/record.blood`, `src/memory_tests.blood`, `verify/tla/StoreConcurrency.tla`, `src/fuzz_tests.blood` |
| `memory.ingest.transcripts` | implemented | Parse harness session transcripts (JSONL/SQLite/JSON) into normalized memory records. | integration, e2e | `src/memory/ingest.blood`, `src/memory_tests.blood`, `tests/fixtures/memory/claude-session.jsonl`, `tests/fixtures/memory/opencode.db`, `src/fuzz_tests.blood` |
| `memory.inject.session_start` | implemented | Inject a budgeted memory slice at session start or prompt submit through the harness's context hook or instruction file. | integration, e2e | `src/hooks/hooks.blood`, `src/memory/context.blood`, `src/adapters_tests.blood` |
| `memory.merge.conflicts` | implemented | Merge memories deterministically, resolving conflicting facts by recency and provenance rules. | lean, fuzz | `verify/lean/BTK/Memory.lean#merge_comm`, `verify/lean/BTK/Memory.lean#merge_assoc`, `src/memory/record.blood`, `src/memory_tests.blood` |
| `memory.checkpoint_precompact` | implemented | Write a checkpoint before compaction and restore it after, never blocking the harness. | integration, e2e | `src/memory/context.blood`, `src/hooks/hooks.blood`, `src/adapters_tests.blood` |
| `memory.checkpoint_handoff` | implemented | Explicit checkpoint, handoff and resume across sessions and machines. | integration, e2e | `src/memory/command.blood`, `src/memory/context.blood`, `src/memory_tests.blood` |
| `memory.cross_harness` | implemented | The same memory carries across harnesses (Claude Code today, Codex tomorrow) without re-teaching. | integration, e2e | `src/memory/ingest.blood`, `src/memory_tests.blood`, `src/adapters_tests.blood` |
| `memory.search_cli` | implemented | `btk memory search` lets the agent search memory on demand. | integration, e2e | `src/memory/command.blood`, `src/memory/context.blood`, `src/memory_tests.blood` |
| `memory.redaction` | implemented | Secrets are redacted before memory is injected, stored or reported. | fuzz, integration | `src/core/redact.blood`, `src/memory/store.blood`, `src/memory_tests.blood` |

## adapters

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `adapters.registry_detect` | implemented | Detect installed harnesses (old and new names) and their hook capabilities before writing anything. | integration | `src/adapters/registry.blood`, `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.hook_installer` | implemented | Idempotently patch, back up and uninstall harness hook configuration in exact per-harness JSON/TOML shapes. | integration, e2e | `src/adapters/install.blood`, `src/adapters/files.blood`, `src/adapters/spec.blood`, `src/adapters_tests.blood`, `verify/lean/BTK/Adapters.lean#init_idempotent`, `verify/lean/BTK/Adapters.lean#uninstall_init_clean`, `verify/tla/AdapterInstallUninstall.tla`, `src/fuzz_tests.blood` |
| `adapters.claude_code` | in-progress | Full Claude Code adapter: hooks, base URL, CLAUDE.md/AGENTS.md, MCP, transcript ingest. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood`, `skills/btk/SKILL.md` |
| `adapters.codex` | in-progress | Full Codex CLI adapter: trusted hooks.json, model_providers base_url, AGENTS.md, MCP, rollout ingest. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood`, `skills/btk/SKILL.md` |
| `adapters.gemini_cli` | in-progress | Full Gemini CLI adapter: BeforeTool/AfterTool hooks, GOOGLE_GEMINI_BASE_URL, GEMINI.md, mcpServers, chats ingest. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood`, `skills/btk/SKILL.md` |
| `adapters.opencode` | in-progress | Full opencode adapter: V2 plugin hooks, provider baseURL, instructions/AGENTS.md, mcp.servers, SQLite ingest. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood`, `skills/btk/SKILL.md` |
| `adapters.grok_build` | in-progress | Adapter for Grok Build (Cursor) covering both .cursor and .grok hook surfaces and legacy cursor-agent. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.devin_local` | in-progress | Adapter for Devin Local/Desktop with legacy Windsurf/Cascade path detection and migration. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.cline` | in-progress | Adapter for Cline CLI/SDK: file hooks and TS plugin hooks, OpenAI-compatible base URL, rules, MCP, task history. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.copilot` | in-progress | Adapter for GitHub Copilot CLI and VS Code Copilot Chat hooks (including .claude cross-tool hooks). | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.factory_droid` | in-progress | Adapter for Factory Droid: hooks.json, customModels baseUrl, AGENTS.md, MCP, sessions. | e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.plugin_harnesses` | implemented | Adapters for plugin-based harnesses (opencode, Kilo Code, Amp, Cline SDK, Pi/OMP, Hermes, OpenClaw). | integration, e2e | `src/adapters/spec.blood`, `src/adapters/install.blood`, `src/adapters_tests.blood` |
| `adapters.rules_only` | implemented | Rules-file fallback for harnesses without shell hooks: instruction block tells the agent to prefer btk commands. | integration, e2e | `src/adapters/spec.blood`, `src/adapters_tests.blood` |
| `adapters.mcp_register` | implemented | Register the BTK MCP server/skill in each harness's MCP config without clobbering existing servers. | integration, e2e | `src/mcp/mcp.blood`, `src/adapters/mcp.blood`, `src/adapters/files.blood`, `src/mcp_tests.blood`, `src/adapters_tests.blood` |
| `adapters.proxy_base_url` | implemented | `btk init --proxy` wires Claude Code (ANTHROPIC_BASE_URL), Codex (model_providers base_url) and OpenCode (provider baseURL) to the loopback proxy, preserving secrets and file permissions, and uninstall removes it. | integration, e2e | `src/adapters/proxycfg.blood`, `src/adapters/install.blood`, `src/adapters/files.blood`, `src/recall_proxy_ux_e2e_tests.blood` |
| `adapters.skill_file` | implemented | Install the BTK skill/instruction file so the agent knows the btk commands and recall tool. | integration, e2e | `skills/btk/SKILL.md`, `src/adapters/skill.blood`, `src/adapters_tests.blood` |
| `adapters.acp_relay` | implemented | ACP relay that shapes tool-call output for any ACP-speaking agent while forwarding prompts untouched. | integration, e2e | `src/acp/acp.blood`, `src/acp_tests.blood`, `src/exec/recovery.blood`, `tests/fixtures/acp/fake_agent.py` |
| `adapters.agent_sdk_hooks` | implemented | Hook adapters for embedded agents (Claude Agent SDK, Cline SDK) using their programmatic hook APIs. | integration, e2e | `src/adapters/spec.blood`, `src/hooks/hooks.blood`, `src/adapters_tests.blood`, `src/replay_e2e_tests.blood`, `tests/fixtures/replay/claude_agent_sdk_pre_tool_use.json`, `tests/fixtures/replay/claude_agent_sdk_post_tool_use.json` |

## corpus

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `corpus.schema` | implemented | Capabilities YAML schema is the single source of truth for promises, support, evidence and status. | integration | `src/corpus/corpus.blood`, `src/corpus_tests.blood`, `corpus/capabilities.yaml` |
| `corpus.generated_docs` | implemented | Compatibility matrix and capability docs are generated from the YAML and never hand-edited. | integration | `src/corpus/matrix.blood`, `src/corpus/docs.blood`, `docs/capabilities.md`, `src/corpus_tests.blood` |
| `corpus.coverage_gate` | implemented | CI fails when an implemented capability lacks a named evidence artefact or a capability lacks a harness mechanism. | integration | `src/corpus/corpus.blood`, `.github/workflows/ci.yml`, `src/corpus_tests.blood` |
| `corpus.replay_fixtures` | implemented | Real transcript and hook-payload fixtures per harness replay against BTK in e2e. | integration, e2e | `tests/fixtures/replay`, `src/replay_e2e_tests.blood` |

## telemetry

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `telemetry.ledger` | implemented | A local SQLite ledger records bytes/tokens before and after per command, tool call and request. | integration, lean, tla | `src/ledger/ledger.blood`, `src/ledger_tests.blood`, `verify/lean/BTK/Accounting.lean#run_conservation`, `verify/tla/LedgerCrashRecovery.tla` |
| `telemetry.gain` | implemented | `btk gain` reports measured tokens saved per command and per session, including JSON output. | integration, e2e | `src/ledger/gain.blood`, `src/ledger_tests.blood` |
| `telemetry.cache_hits` | implemented | Cache hit ratio and cache write cost are derived from provider usage fields per session. | integration, e2e | `src/proxy/usage.blood`, `src/proxy/proxy.blood`, `src/proxy_e2e_tests.blood` |
| `telemetry.export` | implemented | Export the ledger as JSON/CSV for dashboards without sending anything off-machine. | integration, e2e | `src/ledger/gain.blood`, `src/ledger_tests.blood` |
| `telemetry.local_only` | implemented | No content or telemetry leaves the machine unless the user opts in. | e2e | `src/report_tests.blood`, `src/adapters_tests.blood`, `src/core/redact.blood` |

## reporting

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `report.fingerprint_dedupe` | implemented | Defects collapse to a stable fingerprint so one issue is filed per distinct failure. | integration, tla | `src/report/failure.blood`, `src/report_tests.blood`, `verify/tla/ReportAtMostOnce.tla`, `verify/lean/BTK/Report.lean#at_most_once`, `src/fuzz_tests.blood` |
| `report.redaction` | implemented | Reports carry versions and rule ids only after content and secrets are scrubbed. | fuzz, integration | `src/report/render.blood`, `src/core/redact.blood`, `src/report_tests.blood`, `verify/lean/BTK/Report.lean#redact_idempotent`, `src/fuzz_tests.blood` |
| `report.opt_in_ratelimit` | implemented | Auto-reporting is opt-in, rate-limited and at-most-once per fingerprint. | e2e, tla | `src/report/command.blood`, `src/report/config.blood`, `src/report/ledger.blood`, `src/report_tests.blood`, `verify/tla/ReportAtMostOnce.tla`, `verify/lean/BTK/Report.lean#at_most_once`, `src/fuzz_tests.blood` |
| `report.upstream_issue` | implemented | Deduped issues are filed upstream through GitHub API or `gh issue create`. | e2e, tla | `src/report/filing.blood`, `src/report_tests.blood`, `verify/tla/ReportAtMostOnce.tla`, `src/fuzz_tests.blood` |

## install

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `install.script` | in-progress | One-line curl install (Linux/macOS, checksum verified) plus package-manager channels. | e2e | `scripts/install.sh`, `scripts/smoke-install.sh`, `.github/workflows/release.yml` |
| `init.detect` | implemented | `btk init` detects installed harnesses by binary, config dir and env, and proposes the exact wiring. | integration, e2e | `src/adapters/registry.blood`, `src/adapters/init.blood`, `src/adapters_tests.blood` |
| `init.dry_run` | implemented | `btk init --dry-run` shows every planned file change without writing. | integration | `src/adapters/init.blood`, `src/adapters_tests.blood` |
| `init.idempotent_uninstall` | implemented | Re-running init is idempotent and `btk uninstall` restores the previous config. | integration, e2e | `src/adapters/install.blood`, `src/adapters/files.blood`, `src/adapters_tests.blood`, `verify/lean/BTK/Adapters.lean#init_idempotent`, `verify/lean/BTK/Adapters.lean#uninstall_init_clean`, `verify/tla/AdapterInstallUninstall.tla`, `src/fuzz_tests.blood` |
| `init.verify` | implemented | `btk doctor --verify` checks wired hooks/plugins, resolves the binary and permissions, and exercises fail-open and shaping round-trips. | e2e, integration | `src/core/doctor.blood`, `src/adapters/verify.blood`, `src/adapters_tests.blood` |

## verify

| Capability | Status | Promise | Evidence | Artefacts |
|---|---|---|---|---|
| `verify.ledger_conservation` | implemented | Lean: tokens_before >= tokens_after and ledger sum equals reported saved. | lean | `verify/lean/BTK/Accounting.lean#run_conservation`, `verify/tla/LedgerCrashRecovery.tla`, `src/ledger_tests.blood` |
| `verify.compressor_budget` | implemented | Lean+Fuzz: every compressor is deterministic and never exceeds its output budget. | lean, fuzz | `verify/lean/BTK/Shaping.lean#shape_budget`, `verify/lean/BTK/Shaping.lean#shape_selection`, `src/exec_tests.blood` |
| `verify.cache_prefix_preservation` | implemented | Lean: cache-safe transforms preserve the provider cache prefix and breakpoints. | lean | `verify/lean/BTK/Cache.lean#cache_prefix_intact`, `verify/tla/ProxyCacheStateMachine.tla`, `src/proxy_tests.blood`, `tests/proxy_cache_replay.py` |
| `verify.memory_merge_determinism` | implemented | Lean: memory merge is deterministic and conflict resolution is total. | lean | `verify/lean/BTK/Memory.lean#merge_assoc`, `verify/lean/BTK/Memory.lean#pick_comm`, `src/memory_tests.blood`, `src/fuzz_tests.blood` |
| `verify.proxy_state_machine` | implemented | TLA+: gateway state machine, streaming passthrough and fail-open paths. | tla | `verify/tla/ProxyCacheStateMachine.tla` |
| `verify.ledger_crash_recovery` | implemented | TLA+: the local ledger survives crash and restart without double counting. | tla | `verify/tla/LedgerCrashRecovery.tla`, `src/ledger_tests.blood` |
| `verify.report_at_most_once` | implemented | TLA+: auto-issue reporting fires at most once per fingerprint. | tla | `verify/tla/ReportAtMostOnce.tla`, `src/report_tests.blood`, `verify/lean/BTK/Report.lean#at_most_once` |
| `verify.store_concurrency` | implemented | TLA+: concurrent session-store writes are serializable. | tla | `verify/tla/StoreConcurrency.tla` |
| `verify.replay_e2e` | implemented | E2E: replay captured real harness transcripts and hook payloads against every adapter. | integration, e2e | `tests/fixtures/replay`, `src/replay_e2e_tests.blood` |
| `verify.adapter_install_idempotent` | implemented | Lean+TLA+: repeated install/uninstall preserves user hook entries, is idempotent and leaves at most one BTK entry per managed event. | lean, tla | `verify/lean/BTK/Adapters.lean#init_idempotent`, `verify/lean/BTK/Adapters.lean#uninstall_init_clean`, `verify/tla/AdapterInstallUninstall.tla`, `src/adapters_tests.blood` |
