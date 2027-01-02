# BTK compatibility matrix (generated from corpus/capabilities.yaml)

> Generated 2027-01-02 from `corpus/capabilities.yaml` by `btk corpus gen`. Do not edit by hand.

Legend: ● full · ◐ partial · ○ rules-only · ? unknown/unverified · — none/unlisted. Every cell traces to a mechanism string in `capabilities.yaml` and a source in `research/harnesses.md`.

## 1. Tier-1 harnesses × capabilities

### exec

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `exec.command_rewrite` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.filter.tests` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.filter.vcs` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.filter.search` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.filter.infra` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.generic.cap` | exec | ● | ● | ● | ● | ◐ | ● | ● | ● |
| `exec.output_transform` | exec | ● | ● | ● | ● | ◐ | — | ● | ● |
| `exec.fail_safe` | exec | ● | ● | ● | ● | ◐ | ● | ● | ● |
| `exec.lossy_summary` | exec | ● | ● | ● | ● | ◐ | ● | ● | ● |
| `exec.recall` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.bypass` | exec | ● | ● | ● | ● | ● | ● | ● | ● |
| `exec.tee` | exec | ● | ● | ● | ● | ◐ | — | ● | ● |
| `exec.filter_packs` | exec | ● | ● | ● | ● | ● | ● | ● | ● |

### proxy

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `proxy.gateway.anthropic` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.gateway.openai` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.fail_open` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.cache_safe_edit` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.cache_align` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.tool_result_prune` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.history_compact` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.cache_accounting` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.session_budget` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.model_route` | proxy | ● | ● | ● | ● | ● | ? | ● | ● |
| `proxy.endpoint_config` | proxy | ● | ● | ● | ● | ● | ● | ● | ● |
| `proxy.request_hook_bridge` | proxy | ◐ | ◐ | ● | ● | — | — | ● | — |
| `proxy.service` | proxy | — | — | — | — | — | — | — | — |

### memory

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `memory.store` | memory | ● | ● | ● | ● | ● | ● | ● | ● |
| `memory.ingest.transcripts` | memory | ● | ● | ● | ● | ◐ | ? | ● | ● |
| `memory.inject.session_start` | memory | ● | ● | ● | ● | ● | ● | ● | ● |
| `memory.merge.conflicts` | memory | ● | ● | ● | ● | ● | ● | ● | ● |
| `memory.checkpoint_precompact` | memory | ● | ● | ◐ | ● | ● | ● | ◐ | ● |
| `memory.checkpoint_handoff` | memory | ● | ● | ◐ | ● | ● | ● | ◐ | ● |
| `memory.cross_harness` | memory | ● | ● | ● | ● | ● | ● | ● | ● |
| `memory.search_cli` | memory | ● | ● | ● | ● | ● | ● | ● | ● |
| `memory.redaction` | memory | ● | ● | ● | ● | ● | ● | ● | ● |

### adapters

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `adapters.registry_detect` | adapters | ● | ● | ● | ● | ● | ● | ● | ● |
| `adapters.hook_installer` | adapters | ● | ● | ● | ● | ◐ | ● | ● | ● |
| `adapters.claude_code` | adapters | ● | — | — | — | — | — | — | — |
| `adapters.codex` | adapters | — | ● | — | — | — | — | — | — |
| `adapters.gemini_cli` | adapters | — | — | ● | — | — | — | — | — |
| `adapters.opencode` | adapters | — | — | — | ● | — | — | — | — |
| `adapters.grok_build` | adapters | — | — | — | — | ● | — | — | — |
| `adapters.devin_local` | adapters | — | — | — | — | — | ● | — | — |
| `adapters.cline` | adapters | — | — | — | — | — | — | ● | — |
| `adapters.copilot` | adapters | — | — | — | — | — | — | — | ● |
| `adapters.factory_droid` | adapters | — | — | — | — | — | — | — | — |
| `adapters.plugin_harnesses` | adapters | — | — | — | ● | — | — | ● | — |
| `adapters.rules_only` | adapters | — | — | — | — | — | ◐ | ◐ | — |
| `adapters.mcp_register` | adapters | ● | ● | ● | ● | ● | ● | ● | ● |
| `adapters.proxy_base_url` | adapters | ● | ● | — | ● | — | — | — | — |
| `adapters.skill_file` | adapters | ● | ● | ● | ● | ● | ● | ● | ● |
| `adapters.acp_relay` | adapters | — | — | — | — | — | — | — | — |
| `adapters.agent_sdk_hooks` | adapters | — | — | — | — | — | — | ● | — |

### corpus

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `corpus.schema` | corpus | — | — | — | — | — | — | — | — |
| `corpus.generated_docs` | corpus | — | — | — | — | — | — | — | — |
| `corpus.coverage_gate` | corpus | — | — | — | — | — | — | — | — |
| `corpus.replay_fixtures` | corpus | ● | ● | ● | ● | ● | ● | ● | ● |

### telemetry

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `telemetry.ledger` | telemetry | ● | ● | ● | ● | ● | ? | ● | ● |
| `telemetry.gain` | telemetry | — | — | — | — | — | — | — | — |
| `telemetry.cache_hits` | telemetry | ● | ● | ● | ● | ● | ? | ● | ● |
| `telemetry.export` | telemetry | — | — | — | — | — | — | — | — |
| `telemetry.local_only` | telemetry | — | — | — | — | — | — | — | — |

### reporting

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `report.fingerprint_dedupe` | reporting | — | — | — | — | — | — | — | — |
| `report.redaction` | reporting | — | — | — | — | — | — | — | — |
| `report.opt_in_ratelimit` | reporting | — | — | — | — | — | — | — | — |
| `report.upstream_issue` | reporting | — | — | — | — | — | — | — | — |

### install

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `install.script` | install | — | — | — | — | — | — | — | — |
| `init.detect` | install | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.dry_run` | install | — | — | — | — | — | — | — | — |
| `init.idempotent_uninstall` | install | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.verify` | install | ● | ● | ● | ● | ◐ | ● | ● | ● |

### verify

| Capability | Layer | Claude Code | OpenAI Codex CLI | Gemini CLI | opencode | Grok Build | Devin Desktop / Devin Local | Cline | GitHub Copilot CLI |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `verify.ledger_conservation` | verify | — | — | — | — | — | — | — | — |
| `verify.compressor_budget` | verify | — | — | — | — | — | — | — | — |
| `verify.cache_prefix_preservation` | verify | — | — | — | — | — | — | — | — |
| `verify.memory_merge_determinism` | verify | — | — | — | — | — | — | — | — |
| `verify.proxy_state_machine` | verify | — | — | — | — | — | — | — | — |
| `verify.ledger_crash_recovery` | verify | — | — | — | — | — | — | — | — |
| `verify.report_at_most_once` | verify | — | — | — | — | — | — | — | — |
| `verify.store_concurrency` | verify | — | — | — | — | — | — | — | — |
| `verify.replay_e2e` | verify | ● | ● | ● | ● | ● | ● | ● | ● |
| `verify.adapter_install_idempotent` | verify | — | — | — | — | — | — | — | — |

## 2. Tier-2 harnesses × capabilities (selected layers)

| Capability | Layer | GitHub Copilot in VS Code | Aider | Amp | goose | OpenHands | Factory Droid | Zed agent panel | Continue.dev | Kilo Code | Kiro | Qwen Code | Crush | Warp agent mode | Trae | Augment Code / Auggie |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `exec.command_rewrite` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.filter.tests` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.filter.vcs` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.filter.search` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.filter.infra` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.generic.cap` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.output_transform` | exec | — | — | ● | — | — | — | — | — | ● | — | ● | ● | — | — | — |
| `exec.fail_safe` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.lossy_summary` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.recall` | exec | ● | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ◐ | ● |
| `exec.bypass` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `exec.tee` | exec | — | — | ● | — | — | — | — | — | ● | — | ● | ● | — | — | — |
| `exec.filter_packs` | exec | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `proxy.gateway.anthropic` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.gateway.openai` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.fail_open` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.cache_safe_edit` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.cache_align` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.tool_result_prune` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.history_compact` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.cache_accounting` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.session_budget` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.model_route` | proxy | — | ● | ◐ | ● | ● | ● | ● | ● | ? | ? | ? | ◐ | ? | ? | ? |
| `proxy.endpoint_config` | proxy | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| `proxy.request_hook_bridge` | proxy | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `memory.store` | memory | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | — | ● | — |
| `memory.ingest.transcripts` | memory | — | ● | ◐ | ● | ● | ● | ● | ? | ? | ? | ◐ | ● | ? | ? | ? |
| `memory.inject.session_start` | memory | — | — | ◐ | ◐ | ● | ● | — | — | — | ◐ | ● | ◐ | — | — | ◐ |
| `memory.merge.conflicts` | memory | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | — | ● | — |
| `memory.checkpoint_precompact` | memory | — | — | — | — | ◐ | ● | — | — | — | ● | ● | ● | — | — | ◐ |
| `memory.checkpoint_handoff` | memory | — | — | ◐ | ◐ | ◐ | ● | — | — | — | ● | ● | ● | — | — | ◐ |
| `memory.cross_harness` | memory | — | ● | ◐ | ◐ | ● | ● | ● | ? | ? | ◐ | ● | ◐ | ? | ? | ◐ |
| `memory.search_cli` | memory | — | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ◐ | ● |
| `memory.redaction` | memory | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | — | ● | — |
| `proxy.service` | proxy | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.registry_detect` | adapters | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| `adapters.hook_installer` | adapters | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |
| `adapters.claude_code` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.codex` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.gemini_cli` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.opencode` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.grok_build` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.devin_local` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.cline` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.copilot` | adapters | ● | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.factory_droid` | adapters | — | — | — | — | — | ● | — | — | — | — | — | — | — | — | — |
| `adapters.plugin_harnesses` | adapters | — | — | ● | — | — | — | — | — | ● | — | — | — | — | — | — |
| `adapters.rules_only` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.mcp_register` | adapters | — | — | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ◐ | ● |
| `adapters.proxy_base_url` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `adapters.skill_file` | adapters | — | — | ● | ● | ● | ● | ● | — | ● | ● | ● | — | — | — | — |
| `adapters.acp_relay` | adapters | — | — | — | ● | — | — | ● | — | — | — | — | — | — | — | — |
| `adapters.agent_sdk_hooks` | adapters | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `install.script` | install | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `init.detect` | install | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.dry_run` | install | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| `init.idempotent_uninstall` | install | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.verify` | install | ● | — | ● | ◐ | ◐ | ● | — | — | ● | ◐ | ● | ● | — | ● | ◐ |

## 3. Tier-3 / plugin / ACP harnesses

| Capability | Layer | Mistral Vibe | Pi / Oh My Pi | Hermes | Google Antigravity | OpenClaw | Kimi CLI / Kimi AI | Claude Agent SDK | ACP-speaking agents |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| `exec.command_rewrite` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.filter.tests` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.filter.vcs` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.filter.search` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.filter.infra` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.generic.cap` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.output_transform` | exec | — | — | — | — | — | — | — | — |
| `exec.fail_safe` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.lossy_summary` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.recall` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.bypass` | exec | ● | ● | ● | ● | — | — | ● | — |
| `exec.tee` | exec | — | — | — | — | — | — | — | — |
| `exec.filter_packs` | exec | ● | ● | ● | ● | — | — | ● | — |
| `proxy.gateway.anthropic` | proxy | — | — | — | — | — | — | — | — |
| `proxy.gateway.openai` | proxy | — | — | — | — | — | — | — | — |
| `proxy.fail_open` | proxy | — | — | — | — | — | — | — | — |
| `proxy.cache_safe_edit` | proxy | — | — | — | — | — | — | — | — |
| `proxy.cache_align` | proxy | — | — | — | — | — | — | — | — |
| `proxy.tool_result_prune` | proxy | — | — | — | — | — | — | — | — |
| `proxy.history_compact` | proxy | — | — | — | — | — | — | — | — |
| `proxy.cache_accounting` | proxy | — | — | — | — | — | — | — | — |
| `proxy.session_budget` | proxy | — | — | — | — | — | — | — | — |
| `proxy.model_route` | proxy | — | — | — | — | — | — | — | — |
| `proxy.endpoint_config` | proxy | ● | ● | ● | ● | ● | ● | ● | ● |
| `proxy.request_hook_bridge` | proxy | — | — | — | — | — | — | — | — |
| `memory.store` | memory | — | — | — | — | — | — | — | — |
| `memory.ingest.transcripts` | memory | — | — | — | — | — | — | ● | — |
| `memory.inject.session_start` | memory | — | — | — | — | — | — | ● | — |
| `memory.merge.conflicts` | memory | — | — | — | — | — | — | — | — |
| `memory.checkpoint_precompact` | memory | — | — | — | — | — | — | — | — |
| `memory.checkpoint_handoff` | memory | — | — | — | — | — | — | ● | — |
| `memory.cross_harness` | memory | — | — | — | — | — | — | ● | — |
| `memory.search_cli` | memory | ● | ● | ● | ● | ● | ● | ● | — |
| `memory.redaction` | memory | — | — | — | — | — | — | — | — |
| `proxy.service` | proxy | — | — | — | — | — | — | — | — |
| `adapters.registry_detect` | adapters | ● | ● | ● | ● | ● | ● | ● | ● |
| `adapters.hook_installer` | adapters | ● | ● | ● | ● | — | — | ● | — |
| `adapters.claude_code` | adapters | — | — | — | — | — | — | — | — |
| `adapters.codex` | adapters | — | — | — | — | — | — | — | — |
| `adapters.gemini_cli` | adapters | — | — | — | — | — | — | — | — |
| `adapters.opencode` | adapters | — | — | — | — | — | — | — | — |
| `adapters.grok_build` | adapters | — | — | — | — | — | — | — | — |
| `adapters.devin_local` | adapters | — | — | — | — | — | — | — | — |
| `adapters.cline` | adapters | — | — | — | — | — | — | — | — |
| `adapters.copilot` | adapters | — | — | — | — | — | — | — | — |
| `adapters.factory_droid` | adapters | — | — | — | — | — | — | — | — |
| `adapters.plugin_harnesses` | adapters | — | ● | ● | — | ● | — | — | — |
| `adapters.rules_only` | adapters | ● | — | — | ● | — | ● | — | — |
| `adapters.mcp_register` | adapters | — | — | — | — | — | — | — | — |
| `adapters.proxy_base_url` | adapters | — | — | — | — | — | — | — | — |
| `adapters.skill_file` | adapters | ● | ● | ● | ● | ● | ● | ● | — |
| `adapters.acp_relay` | adapters | — | — | — | — | — | — | — | ● |
| `adapters.agent_sdk_hooks` | adapters | — | — | — | — | — | — | ● | — |
| `install.script` | install | — | — | — | — | — | — | — | — |
| `init.detect` | install | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.dry_run` | install | — | — | — | — | — | — | — | — |
| `init.idempotent_uninstall` | install | ● | ● | ● | ● | ● | ● | ● | ● |
| `init.verify` | install | ● | ● | ● | ● | — | — | ● | — |

## 4. Exact hook mechanism by harness (from YAML)

| Harness | Facet | Exact mechanism (from YAML) | Confidence |
|---|---|---|---|
| claude-code | rewrite | PreToolUse hook: hookSpecificOutput.updatedInput (matcher Bash) | verified |
| claude-code | output | PostToolUse hook: hookSpecificOutput.updatedToolOutput (updatedMCPToolOutput for MCP) | verified |
| claude-code | proxy | ANTHROPIC_BASE_URL + ANTHROPIC_AUTH_TOKEN; settings.json env block | verified |
| claude-code | inject | SessionStart additionalContext or stdout; UserPromptSubmit additionalContext | verified |
| claude-code | precompact | PreCompact (block, stdout = summary instructions) + PostCompact | verified |
| claude-code | mcp | .mcp.json / ~/.claude.json / claude mcp add | verified |
| claude-code | transcript | ~/.claude/projects/<slug>/<session>.jsonl (JSONL; transcript_path in hook input) | verified |
| codex | rewrite | PreToolUse hook: permissionDecision=allow + hookSpecificOutput.updatedInput | verified |
| codex | output | PostToolUse hook: decision=block + reason replaces the tool result (no dedicated output field) | verified |
| codex | proxy | openai_base_url or [model_providers.<id>].base_url + env_key + wire_api in config.toml | verified |
| codex | inject | SessionStart / UserPromptSubmit additionalContext (+ additionalContextLimit) | verified |
| codex | precompact | PreCompact (continue:false stops compaction) + PostCompact | verified |
| codex | mcp | [mcp_servers.<id>] in config.toml | verified |
| codex | transcript | $CODEX_HOME/sessions/YYYY/MM/DD/rollout-*.jsonl (JSONL; transcript_path in hook input) | verified |
| gemini-cli | rewrite | BeforeTool hook: hookSpecificOutput.tool_input | verified |
| gemini-cli | output | AfterTool hook: decision=deny + reason replaces result; AfterModel can replace chunks | verified |
| gemini-cli | proxy | GOOGLE_GEMINI_BASE_URL | verified |
| gemini-cli | inject | SessionStart additionalContext; BeforeAgent additionalContext | verified |
| gemini-cli | precompact | PreCompress hook (advisory) | verified |
| gemini-cli | mcp | mcpServers in settings.json | verified |
| gemini-cli | transcript | ~/.gemini/tmp/<project_hash>/chats/session-*.jsonl | verified |
| opencode | rewrite | plugin ctx.tool.hook('execute.before') mutates event.input (V2); tool.execute.before (V1) | verified |
| opencode | output | plugin ctx.tool.hook('execute.after') mutates event.result | verified |
| opencode | proxy | opencode.json providers.<id>.settings.baseURL + apiKey | verified |
| opencode | inject | plugin session.hook('prompt'|'context') + ctx.session.instructions.entry | verified |
| opencode | precompact | plugin session.hook('compaction') can set event.result | verified |
| opencode | mcp | mcp.servers in opencode.json(c) (V1: mcp) | verified |
| opencode | transcript | ~/.local/share/opencode/opencode.db (SQLite; V1 storage/ JSON superseded) | verified |
| grok-build | rewrite | Agents Window .cursor/hooks.json preToolUse -> updated_input; Terminal .grok/hooks/*.json PreToolUse | verified |
| grok-build | output | postToolUse updated_mcp_tool_output (MCP tools only) | verified |
| grok-build | proxy | GROK_MODELS_BASE_URL; ~/.grok/config.toml [model.<id>].base_url + env_key + api_backend | verified |
| grok-build | inject | Agents Window sessionStart hook; Terminal SessionStart/UserPromptSubmit | verified |
| grok-build | precompact | preCompact hook | verified |
| grok-build | mcp | .cursor/mcp.json + ~/.cursor/mcp.json; Terminal [mcp_servers.<name>] | verified |
| grok-build | transcript | GROK_HOME (~/.grok) holds sessions; exact layout UNVERIFIED; grok export <id> | unverified |
| devin-local | rewrite | .devin/hooks.v1.json PreToolUse -> hookSpecificOutput.updatedInput | verified |
| devin-local | proxy | no public base-URL override documented | unverified |
| devin-local | inject | SessionStart hook additionalContext | verified |
| devin-local | precompact | PreCompact + PostCompaction hooks | verified |
| devin-local | mcp | .devin/mcp_config.json + ~/.config/devin/mcp_config.json + legacy ~/.codeium/<channel>/mcp_config.json | verified |
| devin-local | transcript | on-disk transcript path not documented | unverified |
| cline | rewrite | SDK plugin beforeTool replaces input (file hook PreToolUse cannot rewrite) | verified |
| cline | output | SDK plugin afterTool returns result | verified |
| cline | proxy | OpenAI Compatible provider Base URL (UI) / SDK baseUrl | verified |
| cline | inject | TaskStart contextModification; SDK plugin beforeRun.appendContext | verified |
| cline | precompact | PreCompact file hook | verified |
| cline | mcp | cline_mcp_settings.json (CLINE_MCP_SETTINGS_PATH) + mcpServers shape | verified |
| cline | transcript | ~/.cline/data/tasks/<taskId>/api_conversation_history.json + ~/.cline/data/db/sessions.db | verified |
| copilot-cli | rewrite | preToolUse hook -> modifiedArgs (snake/Pascal aliases supported) | verified |
| copilot-cli | output | postToolUse hook -> modifiedResult.textResultForLlm | verified |
| copilot-cli | proxy | ~/.copilot/providers.json providers[].baseUrl (COPILOT_PROVIDERS_CONFIG) | verified |
| copilot-cli | inject | sessionStart hook additionalContext | verified |
| copilot-cli | precompact | preCompact hook | verified |
| copilot-cli | mcp | ~/.copilot/mcp-config.json + .mcp.json + .github/mcp.json | verified |
| copilot-cli | transcript | ~/.copilot/session-state/<id>/events.jsonl + session-store.db | verified |
| copilot-vscode | rewrite | PreToolUse hook -> updatedInput (VS Code Copilot Chat) | verified |
| aider | proxy | --openai-api-base / AIDER_OPENAI_API_BASE (LiteLLM provider bases also apply) | verified |
| aider | transcript | .aider.chat.history.md + .aider.input.history + .aider.tags.cache.v3|v4 | verified |
| amp | rewrite | JS plugin amp.on('tool.call') modify/synthesize | verified |
| amp | output | JS plugin amp.on('tool.result') replacement | verified |
| amp | proxy | server-side inference; only whole-server redirect via amp.url/AMP_URL/amp.proxy | verified |
| amp | inject | JS plugin changes.prompt / agent.start (programmatic) | verified |
| amp | mcp | amp.mcpServers in settings | verified |
| amp | transcript | threads are server-side; local cache layout UNVERIFIED | unverified |
| goose | rewrite | PreToolUse hook can block only; no input rewrite documented | verified |
| goose | proxy | OPENAI_HOST/OPENAI_BASE_PATH/OPENAI_BASE_URL; GOOSE_PROVIDER__HOST | verified |
| goose | inject | SessionStart hook (Open Plugins spec; context injection not confirmed) | unverified |
| goose | mcp | extensions: map in config.yaml (stdio/streamable_http) | verified |
| goose | transcript | ~/.local/share/goose/sessions/sessions.db (SQLite since v1.10.0; .jsonl legacy) | verified |
| openhands | rewrite | .openhands/hooks.json PreToolUse (Claude-compatible schema; updatedInput not confirmed) | likely |
| openhands | proxy | llm.base_url in ~/.openhands/agent_settings.json; LLM_BASE_URL with --override-with-envs | verified |
| openhands | inject | SessionStart / UserPromptSubmit additionalContext | verified |
| openhands | precompact | PreCompact hook | unverified |
| openhands | mcp | ~/.openhands/mcp.json | verified |
| openhands | transcript | ~/.openhands/conversations/<id>/events.jsonl + metadata.json | likely |
| factory-droid | rewrite | PreToolUse hook -> hookSpecificOutput.updatedInput | verified |
| factory-droid | proxy | customModels[].baseUrl in ~/.factory/settings.json | verified |
| factory-droid | inject | SessionStart / UserPromptSubmit hooks | verified |
| factory-droid | precompact | PreCompact / SessionStart after compaction | verified |
| factory-droid | mcp | ~/.factory/mcp.json / .factory/mcp.json | verified |
| factory-droid | transcript | ~/.factory/sessions/<cwd-key>/<session-id>.jsonl | likely |
| zed | proxy | language_models.openai_compatible.<provider>.api_url in settings.json | verified |
| zed | mcp | context_servers in settings.json | verified |
| zed | transcript | ~/.local/share/zed/threads/threads.db (SQLite; schema undocumented) | likely |
| continue | proxy | models[].apiBase in config.yaml | verified |
| continue | mcp | mcpServers in config.yaml | verified |
| continue | transcript | not verified | unverified |
| kilo-code | rewrite | TS plugin tool.execute.before mutates output.args | verified |
| kilo-code | output | TS plugin tool.execute.after mutates output.output | verified |
| kilo-code | proxy | provider base URL key not verified in docs read | unverified |
| kilo-code | mcp | mcp in kilo.jsonc or .kilocode/mcp.json | verified |
| kilo-code | transcript | not verified | unverified |
| kiro | rewrite | PreToolUse trigger action=command (block/inject; input rewrite not confirmed) | likely |
| kiro | proxy | model/provider base URL keys not verified | unverified |
| kiro | inject | agent-type hook action injects a prompt | verified |
| kiro | precompact | PreCompaction / PostCompaction triggers | verified |
| kiro | mcp | .kiro/settings/mcp.json | verified |
| kiro | transcript | not documented in sources read | unverified |
| qwen-code | rewrite | PreToolUse hook (Gemini-compatible) -> tool_input | verified |
| qwen-code | output | PostToolUse hook replacing the tool output | verified |
| qwen-code | proxy | model/provider base URL keys not verified | unverified |
| qwen-code | inject | SessionStart / UserPromptSubmit hooks | verified |
| qwen-code | precompact | PreCompact / PostCompact hooks | verified |
| qwen-code | mcp | mcpServers in settings.json | verified |
| qwen-code | transcript | likely Gemini-style session JSONL; path not verified | unverified |
| crush | rewrite | PreToolUse hook -> updated_input | verified |
| crush | output | PostToolUse hook updated_output | verified |
| crush | proxy | provider base_url in provider JSON config (schema; not re-read) | unverified |
| crush | inject | SessionStart hook (context injection details not confirmed) | likely |
| crush | precompact | PreCompact (can block) + PostCompact | verified |
| crush | mcp | mcp.<name> in crushrc / crush.json | verified |
| crush | transcript | .crush/crush.db (SQLite) + .crush/logs/crush.log | likely |
| warp | proxy | no documented base-URL setting | unverified |
| warp | mcp | Settings UI/JSON; auto-discovers .mcp.json, ~/.claude.json, .codex/config.toml | verified |
| warp | transcript | not verified | unverified |
| trae | rewrite | .trae/hooks.json PreToolUse -> updatedInput | verified |
| trae | proxy | not documented | unverified |
| trae | mcp | .trae/mcp.json (verified secondhand only) | unverified |
| trae | transcript | not verified | unverified |
| auggie | rewrite | settings.json PreToolUse hook (block/deny confirmed; rewrite not confirmed) | likely |
| auggie | proxy | not verified | unverified |
| auggie | inject | PromptSubmit hook | verified |
| auggie | precompact | PreCompact hook | unverified |
| auggie | mcp | auggie mcp add <name> | verified |
| auggie | transcript | not verified | unverified |

## 5. Capability inventory

| id | layer | promise | evidence | status | harnesses with support |
|---|---|---|---|---|---|
| `exec.command_rewrite` | exec | Rewrite recognized shell commands into BTK-aware equivalents before they run, without the agent knowing. | integration, e2e, fuzz | implemented | 24 |
| `exec.filter.tests` | exec | Test, build and lint output keeps failures, assertions and locations; passes collapse to counts. | integration, e2e, fuzz | implemented | 24 |
| `exec.filter.vcs` | exec | git status/diff/log become compact summaries with reduced diff context and one line per commit. | integration, e2e, fuzz | implemented | 24 |
| `exec.filter.search` | exec | ls/tree/find/grep/rg output is grouped, counted and long lines cut. | integration, e2e, fuzz | implemented | 24 |
| `exec.filter.infra` | exec | docker/kubectl/terraform/cloud command output keeps essential fields only. | integration, e2e, fuzz | implemented | 24 |
| `exec.generic.cap` | exec | Unfiltered commands get a fail-safe cap/dedupe/group pass that never prints more than the raw output. | e2e, fuzz, lean | implemented | 24 |
| `exec.output_transform` | exec | Non-shell tool results (Read/Grep/MCP) are shaped where a harness can rewrite tool output. | integration, e2e, fuzz | implemented | 11 |
| `exec.fail_safe` | exec | Every hook fails open: errors, timeouts or malformed input leave the command untouched; exit code, stderr and signal survive. | fuzz, lean, e2e | implemented | 24 |
| `exec.lossy_summary` | exec | Opt-in lossy summaries declare what was dropped and how to recover the original. | e2e, fuzz | in-progress | 24 |
| `exec.recall` | exec | Retrieve the original command/tool output from a local content-addressed store by id or path with TTL. | integration, e2e | implemented | 27 |
| `exec.bypass` | exec | Run one command unfiltered with `btk bypass`, still counted in the ledger. | integration, e2e | implemented | 24 |
| `exec.tee` | exec | Spill the full output to a local artifact and emit only a pointer when output exceeds the cap. | e2e | implemented | 11 |
| `exec.filter_packs` | exec | Editable TOML filter packs extend or disable built-in shapes per kind or command prefix, layered user then project with fail-open fallback. | integration, e2e, fuzz | implemented | 24 |
| `proxy.gateway.anthropic` | proxy | A local Anthropic Messages-compatible gateway relays /v1/messages with streaming passthrough. | integration, e2e | implemented | 22 |
| `proxy.gateway.openai` | proxy | The same gateway speaks OpenAI Chat Completions and Responses, streaming unchanged. | integration, e2e | implemented | 22 |
| `proxy.fail_open` | proxy | Any proxy error or timeout forwards the request unmodified to the real upstream. | e2e | implemented | 22 |
| `proxy.cache_safe_edit` | proxy | Proxy edits happen only at provider cache-safe boundaries; cache-breaking transforms are rejected. | lean, tla, e2e | implemented | 22 |
| `proxy.cache_align` | proxy | Stabilise the cached prefix: stable ordering, breakpoint placement and stripping of volatile content. | integration, e2e, lean, fuzz | implemented | 22 |
| `proxy.tool_result_prune` | proxy | Oversized tool results are replaced by a preview + marker with an in-request retrieve tool (CCR-style). | integration, e2e, tla | implemented | 22 |
| `proxy.history_compact` | proxy | Deterministic history dedupe/compaction at a cache-safe boundary, preserving the prefix. | integration, e2e, lean | implemented | 22 |
| `proxy.cache_accounting` | proxy | Every request records provider cache read/write/uncached token usage. | integration, e2e | implemented | 22 |
| `proxy.session_budget` | proxy | Per-session token/cost budgets with warn and stop thresholds. | integration, e2e | implemented | 22 |
| `proxy.model_route` | proxy | Eligible auxiliary or large-read requests route to a cheaper model while keeping the cache warm and sticky. | integration, e2e | implemented | 22 |
| `proxy.endpoint_config` | proxy | Upstream endpoints (Anthropic, OpenAI, any OpenAI-compatible base URL), port and profiles are configurable from the TOML config with sane defaults. | integration, e2e | implemented | 31 |
| `proxy.request_hook_bridge` | proxy | Apply the same cache-safe edits through native request hooks where a harness exposes them. | integration, e2e | implemented | 5 |
| `memory.store` | memory | One local schema for observations, decisions, facts and the session ledger. | integration, tla | implemented | 20 |
| `memory.ingest.transcripts` | memory | Parse harness session transcripts (JSONL/SQLite/JSON) into normalized memory records. | integration, e2e | implemented | 23 |
| `memory.inject.session_start` | memory | Inject a budgeted memory slice at session start or prompt submit through the harness's context hook or instruction file. | integration, e2e | implemented | 17 |
| `memory.merge.conflicts` | memory | Merge memories deterministically, resolving conflicting facts by recency and provenance rules. | lean, fuzz | implemented | 20 |
| `memory.checkpoint_precompact` | memory | Write a checkpoint before compaction and restore it after, never blocking the harness. | integration, e2e | implemented | 14 |
| `memory.checkpoint_handoff` | memory | Explicit checkpoint, handoff and resume across sessions and machines. | integration, e2e | implemented | 17 |
| `memory.cross_harness` | memory | The same memory carries across harnesses (Claude Code today, Codex tomorrow) without re-teaching. | integration, e2e | implemented | 23 |
| `memory.search_cli` | memory | `btk memory search` lets the agent search memory on demand. | integration, e2e | implemented | 28 |
| `memory.redaction` | memory | Secrets are redacted before memory is injected, stored or reported. | fuzz, integration | implemented | 20 |
| `proxy.service` | proxy | `btk proxy service install|uninstall|status|start|stop` writes a user-level systemd --user unit or launchd plist for the loopback-only proxy, and `btk launch <claude|codex|opencode>` exports its base URL per child with fail-open behaviour. | integration, e2e | implemented | all |
| `adapters.registry_detect` | adapters | Detect installed harnesses (old and new names) and their hook capabilities before writing anything. | integration | implemented | 31 |
| `adapters.hook_installer` | adapters | Idempotently patch, back up and uninstall harness hook configuration in exact per-harness JSON/TOML shapes. | integration, e2e | implemented | 24 |
| `adapters.claude_code` | adapters | Full Claude Code adapter: hooks, base URL, CLAUDE.md/AGENTS.md, MCP, transcript ingest. | e2e | in-progress | 1 |
| `adapters.codex` | adapters | Full Codex CLI adapter: trusted hooks.json, model_providers base_url, AGENTS.md, MCP, rollout ingest. | e2e | in-progress | 1 |
| `adapters.gemini_cli` | adapters | Full Gemini CLI adapter: BeforeTool/AfterTool hooks, GOOGLE_GEMINI_BASE_URL, GEMINI.md, mcpServers, chats ingest. | e2e | in-progress | 1 |
| `adapters.opencode` | adapters | Full opencode adapter: V2 plugin hooks, provider baseURL, instructions/AGENTS.md, mcp.servers, SQLite ingest. | e2e | in-progress | 1 |
| `adapters.grok_build` | adapters | Adapter for Grok Build (Cursor) covering both .cursor and .grok hook surfaces and legacy cursor-agent. | e2e | in-progress | 1 |
| `adapters.devin_local` | adapters | Adapter for Devin Local/Desktop with legacy Windsurf/Cascade path detection and migration. | e2e | in-progress | 1 |
| `adapters.cline` | adapters | Adapter for Cline CLI/SDK: file hooks and TS plugin hooks, OpenAI-compatible base URL, rules, MCP, task history. | e2e | in-progress | 1 |
| `adapters.copilot` | adapters | Adapter for GitHub Copilot CLI and VS Code Copilot Chat hooks (including .claude cross-tool hooks). | e2e | in-progress | 2 |
| `adapters.factory_droid` | adapters | Adapter for Factory Droid: hooks.json, customModels baseUrl, AGENTS.md, MCP, sessions. | e2e | in-progress | 1 |
| `adapters.plugin_harnesses` | adapters | Adapters for plugin-based harnesses (opencode, Kilo Code, Amp, Cline SDK, Pi/OMP, Hermes, OpenClaw). | integration, e2e | implemented | 7 |
| `adapters.rules_only` | adapters | Rules-file fallback for harnesses without shell hooks: instruction block tells the agent to prefer btk commands. | integration, e2e | implemented | 5 |
| `adapters.mcp_register` | adapters | Register the BTK MCP server/skill in each harness's MCP config without clobbering existing servers. | integration, e2e | implemented | 21 |
| `adapters.proxy_base_url` | adapters | `btk init --proxy` wires Claude Code (ANTHROPIC_BASE_URL), Codex (model_providers base_url) and OpenCode (provider baseURL) to the loopback proxy, preserving secrets and file permissions, and uninstall removes it. | integration, e2e | implemented | 3 |
| `adapters.skill_file` | adapters | Install the BTK skill/instruction file so the agent knows the btk commands and recall tool. | integration, e2e | implemented | 23 |
| `adapters.acp_relay` | adapters | ACP relay that shapes tool-call output for any ACP-speaking agent while forwarding prompts untouched. | integration, e2e | implemented | 3 |
| `adapters.agent_sdk_hooks` | adapters | Hook adapters for embedded agents (Claude Agent SDK, Cline SDK) using their programmatic hook APIs. | integration, e2e | implemented | 2 |
| `corpus.schema` | corpus | Capabilities YAML schema is the single source of truth for promises, support, evidence and status. | integration | implemented | all |
| `corpus.generated_docs` | corpus | Compatibility matrix and capability docs are generated from the YAML and never hand-edited. | integration | implemented | all |
| `corpus.coverage_gate` | corpus | CI fails when an implemented capability lacks a named evidence artefact or a capability lacks a harness mechanism. | integration | implemented | all |
| `corpus.replay_fixtures` | corpus | Real transcript and hook-payload fixtures per harness replay against BTK in e2e. | integration, e2e | implemented | 28 |
| `telemetry.ledger` | telemetry | A local SQLite ledger records bytes/tokens before and after per command, tool call and request. | integration, lean, tla | implemented | 28 |
| `telemetry.gain` | telemetry | `btk gain` reports measured tokens saved per command and per session, including JSON output. | integration, e2e | implemented | all |
| `telemetry.cache_hits` | telemetry | Cache hit ratio and cache write cost are derived from provider usage fields per session. | integration, e2e | implemented | 22 |
| `telemetry.export` | telemetry | Export the ledger as JSON/CSV for dashboards without sending anything off-machine. | integration, e2e | implemented | all |
| `telemetry.local_only` | telemetry | No content or telemetry leaves the machine unless the user opts in. | e2e | implemented | all |
| `report.fingerprint_dedupe` | reporting | Defects collapse to a stable fingerprint so one issue is filed per distinct failure. | integration, tla | implemented | all |
| `report.redaction` | reporting | Reports carry versions and rule ids only after content and secrets are scrubbed. | fuzz, integration | implemented | all |
| `report.opt_in_ratelimit` | reporting | Auto-reporting is opt-in, rate-limited and at-most-once per fingerprint. | e2e, tla | implemented | all |
| `report.upstream_issue` | reporting | Deduped issues are filed upstream through GitHub API or `gh issue create`. | e2e, tla | implemented | all |
| `install.script` | install | One-line curl install (Linux/macOS, checksum verified) plus package-manager channels. | e2e | in-progress | all |
| `init.detect` | install | `btk init` detects installed harnesses by binary, config dir and env, and proposes the exact wiring. | integration, e2e | implemented | 31 |
| `init.dry_run` | install | `btk init --dry-run` shows every planned file change without writing. | integration | implemented | all |
| `init.idempotent_uninstall` | install | Re-running init is idempotent and `btk uninstall` restores the previous config. | integration, e2e | implemented | 31 |
| `init.verify` | install | `btk doctor --verify` checks wired hooks/plugins, resolves the binary and permissions, and exercises fail-open and shaping round-trips. | e2e, integration | implemented | 24 |
| `verify.ledger_conservation` | verify | Lean: tokens_before >= tokens_after and ledger sum equals reported saved. | lean | implemented | all |
| `verify.compressor_budget` | verify | Lean+Fuzz: every compressor is deterministic and never exceeds its output budget. | lean, fuzz | implemented | all |
| `verify.cache_prefix_preservation` | verify | Lean: cache-safe transforms preserve the provider cache prefix and breakpoints. | lean | implemented | all |
| `verify.memory_merge_determinism` | verify | Lean: memory merge is deterministic and conflict resolution is total. | lean | implemented | all |
| `verify.proxy_state_machine` | verify | TLA+: gateway state machine, streaming passthrough and fail-open paths. | tla | implemented | all |
| `verify.ledger_crash_recovery` | verify | TLA+: the local ledger survives crash and restart without double counting. | tla | implemented | all |
| `verify.report_at_most_once` | verify | TLA+: auto-issue reporting fires at most once per fingerprint. | tla | implemented | all |
| `verify.store_concurrency` | verify | TLA+: concurrent session-store writes are serializable. | tla | implemented | all |
| `verify.replay_e2e` | verify | E2E: replay captured real harness transcripts and hook payloads against every adapter. | integration, e2e | implemented | 28 |
| `verify.adapter_install_idempotent` | verify | Lean+TLA+: repeated install/uninstall preserves user hook entries, is idempotent and leaves at most one BTK entry per managed event. | lean, tla | implemented | all |

## 6. Coverage gaps (from the YAML)

Capabilities with no harness mechanism declared: none.

Harnesses with at least one **unverified** mechanism entry: `amp`, `auggie`, `continue`, `crush`, `devin-local`, `factory-droid`, `gemini-cli`, `goose`, `grok-build`, `kilo-code`, `kiro`, `openhands`, `qwen-code`, `trae`, `warp`, `zed`.

Harnesses with at least one capability marked `support: unknown`: `auggie`, `continue`, `devin-local`, `kilo-code`, `kiro`, `qwen-code`, `trae`, `warp`.

Harness coverage per layer (distinct harnesses with any declared mechanism): exec=27, proxy=31, memory=29, adapters=31.
