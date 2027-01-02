# Real harness e2e tests

Requires Python 3.9+, git, curl, npm, Clang 16+, the Blood version pinned in
`package.blood`, and the three harness CLIs. Versions exercised:

```sh
npm install --prefix /path/to/harnesses \
  @anthropic-ai/claude-code@2.1.358 opencode-ai@1.19.6 @openai/codex@0.180.0
python3 tests/e2e/harness_e2e.py --harness-dir /path/to/harnesses/node_modules/.bin
```

The suite exercises the one-line installer with a local source remote: it
checks that the canonical URL selects `main`, a custom URL follows the
remote default, and an explicit ref overrides it. It initializes BTK in
isolated homes, then runs `git status` and two `git log --stat` calls in the
same history session through each harness with and without BTK. The repeat
checks session dedup and recall.
The model is a deterministic loopback server; no provider credentials or
billed inference are used. The suite uses npm to prepare OpenCode's plugin
SDK and a source build may need network access for Blood dependencies.

The table measures the tool results **sent back to the model**, not full
prompts or provider usage. The token estimate is one token per four
characters, rounded down separately for each tool result. The printed
artifact directory contains the exact HTTP bodies and CLI output.
`--work-dir` can point to an existing persistent parent directory.
