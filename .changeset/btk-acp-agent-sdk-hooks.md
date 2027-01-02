---
"btk": minor
---

Add the `btk acp` Agent Client Protocol relay (shapes `session/update` tool-call text with recall pointers, forwards prompts and malformed frames untouched) and the `claude-agent-sdk` adapter that installs a Claude Agent SDK settings file with fail-open rewrite and shaping hooks. Hook shaping now attaches a `btk exec --recall <id>` pointer whenever it changes a tool output.
