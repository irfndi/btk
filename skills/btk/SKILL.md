---
name: btk
description: BTK (Blood Token Killer) shapes noisy command output, records tokens saved, and gives agents a shared memory and context store. Use whenever you run shell commands, check savings, or recall knowledge from earlier sessions.
---

# BTK — Blood Token Killer

BTK is installed for this harness. It fails open: if a BTK command fails or is unavailable, run the
command normally and keep working.

## Commands an agent should know

- `btk exec -- <command>` — run a shell command through BTK output shaping. Use it for noisy
  commands (tests, builds, logs, `git status` / `git diff`); stdout is trimmed to what matters and
  the exit code is preserved.
- `btk gain` — show tokens saved per command and per session. Add `--json` for machine-readable
  output.
- `btk memory add <text>` — store a note for later sessions.
- `btk memory search <query>` — recall relevant notes.
- `btk context [--budget <tokens>]` — assemble a budgeted context block.
- `btk report` — opt-in, redacted defect report (never sends secrets).

## Rules

- Prefer `btk exec -- <command>` over bare commands when output is likely large.
- If BTK returns an error, continue as normal; BTK never blocks your work.
- Never paste secrets into `btk memory`. BTK redacts what it can, but do not rely on it.
