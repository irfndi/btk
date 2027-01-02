# BTK — Blood Token Killer

One binary, one install line, any harness: BTK makes coding-agent sessions cheaper, longer-lived
and faster without changing how you work.

BTK is written entirely in [Blood](https://blood-lang.org)
([anomalyco/blood](https://github.com/anomalyco/blood)). It ships four layers behind one `btk`
binary — transparent `exec` output shaping, a prompt-cache-safe local `proxy`, a local
harness-agnostic `memory + context` store, and `adapters + corpus` that wire it into each harness —
and it fails open: if BTK errors, the harness behaves exactly as it did before.

> Status: pre-alpha. This repository currently holds the toolchain skeleton and the research that
> grounds the first wave of work.

## Install

```sh
curl -fsSL https://btk.dev/install.sh | sh
btk init
```

`scripts/install.sh` detects the OS/arch, installs the SHA-256-verified release binary when one
exists for the platform, and otherwise builds from source with Blood. It installs `btk` into
`~/.local/bin` (override with `BTK_INSTALL_DIR`) and the harness registry into
`~/.local/share/btk/capabilities.yaml` (`BTK_DATA_DIR`). `btk init` then detects installed
harnesses and wires hooks, instruction blocks, and the BTK skill; `btk uninstall` removes only
BTK's own entries.

## For coding agents

If you are an agent in a repository that uses BTK: run noisy shell commands through
`btk exec -- <command>`, check savings with `btk gain`, and use `btk memory add`,
`btk memory search`, `btk context` and `btk report`. BTK fails open — if a BTK command errors,
run the original command and keep working. The full skill is [skills/btk/SKILL.md](skills/btk/SKILL.md).

## Build from source

```sh
curl -fsSL https://blood-lang.org/install.sh | sh   # Blood toolchain, v0.0.30+
export PATH="$HOME/.blood/bin:$PATH"
blood check && blood test && blood build -o ./btk
```

Blood needs Clang 16+ (Clang 18+ on Linux arm64 and non-Windows arm64 macOS) and glibc 2.27+ on
Linux.

## Links

- Charter and layer design: `.capy` captain drive, `plans/btk-charter.md`
- Blood language guide, condensed for this repo: [research/blood-guide.md](research/blood-guide.md)
- What Blood can and cannot do for BTK: [research/blood-capability-report.md](research/blood-capability-report.md)
- Blood itself: https://github.com/anomalyco/blood

## License

MIT — see [LICENSE](LICENSE).
