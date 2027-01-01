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

Not live yet — `scripts/install.sh` is the skeleton for that one line.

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
