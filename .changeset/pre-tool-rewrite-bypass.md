---
"btk": minor
---

Add the PreToolUse command rewriter and `btk bypass`. Harness hooks (Claude Code, Codex CLI, Gemini CLI, Grok Build, Copilot CLI) now wrap recognized single shell commands as `<btk> exec -- <command>` before they run and emit each harness's documented rewrite envelope; pipes, redirections, chains, substitutions, heredocs, interactive tools, builtins, already-wrapped commands, `[hooks] exclude_commands` and malformed config all leave the command untouched. `btk bypass -- <command>` runs one command completely unfiltered with byte-for-byte stdout, stderr and exit code while recording a zero-saved `exec.bypass` ledger row so `btk gain` still shows the bypassed volume.
