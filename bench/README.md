# BTK token benchmark

From the repository root:

```sh
blood build -o ./btk
./btk bench
```

The headline is **BTK command-output tokens saved versus raw**. It is computed
from the sum across fixtures, not an average of their percentages. Use
`./btk bench --json` for the machine-readable report; the headline value is
`overall.saved_pct_x10.btk` (e.g. 341 means 34.1%). `--corpus <dir>` selects a
different manifest directory. Percentages are rounded down and clamped at zero
for tools that expand output; the adjacent token counts still show expansion.
Only shaping is timed, once per fixture; nearest-rank p50/p95 and the maximum
are from local monotonic-clock samples in microseconds, so timings will vary.

## What the corpus covers

`corpus/manifest.json` in this directory indexes the workload, reference
versions and token counts, exit codes, filter kinds, and IDs from BTK's existing
[capability catalog](../corpus/capabilities.yaml). The runner uses the same
catalog parser as `btk corpus`; it rejects unknown capability IDs if a
`capabilities_path` is set. Paths are relative to the workload manifest.

| Category | Workloads |
| --- | --- |
| Git | Real dirty status, multi-file unified diff, verbose log and local push with terminal redraws |
| Tests | Cargo success and two failures with backtraces, pytest passes/skip/failure, ANSI Vitest suites, Blood property tests |
| Files | Long listings, nested paths and ripgrep hits across service directories |
| Build | Cargo warning storm, TypeScript diagnostics and Docker layer progress |
| Logs | JSON API logs with repeated traffic and distinct errors, ANSI CI-style progress and summaries |
| Sessions | Claude Code hook, OpenCode plugin, Codex rewrite-only hook and Cursor cross-harness recall scenarios |

Most outputs were captured by running the named tools on a controlled sample
workspace, with machine-specific paths replaced. The JSON API and CI-style
logs were captured from a local sample WSGI app and a sample status emitter;
they are not customer or production logs. Two additional diagnostic captures
reuse `tests/fixtures` directly. Terminal controls in the capture files are
intentional.

The benchmark measures output shaping, not the whole BTK product or child
command runtime. It uses the production Blood shaper and its built-in filter
packs, never local overrides. The optional fixture `argv` selects command-specific
packs; the runner does not execute it. Replay excludes recall pointer overhead.
If shaping would make the output longer,
the runner keeps the original rather than cutting it to fit.
`exit_code_preserved` checks the status carried alongside that capture during
replay; real subprocess status, stderr, tee, recall, and bypass are separately
covered by the exec integration tests. Session scenarios exercise accounting,
not live proxy, hook install, memory, reporting, or release/verification
operations; see `btk corpus coverage` for capability evidence and gaps.

## Command comparison

All four columns use the same **ceil(UTF-8 bytes / 4)** estimate. The fixture
is the raw baseline; BTK is measured live. RTK 1.4.0 and tokf 0.2.55 are pinned
from offline filter runs against those exact fixture bytes. If a published
offline filter is unavailable, the entry is marked `passthrough` and charged
the full raw count. References do not measure command rewrites, tool startup,
stderr policy or recall, and they are not certified to preserve diagnostics.
In particular some tools specialize the command they launch (e.g. changing
Git status format), while here all filters start with the same capture.

To verify the pins live, install the published binaries and check out the
matching tokf source (tag `tokf-v0.2.55`), then run:

```sh
python3 bench/pin_baselines.py --check \
  --tokf-filters /path/to/tokf/crates/tokf-cli/filters
```

The script uses `rtk pipe --filter` and `tokf apply --exit-code`, not the
commands that created the fixtures. Omit `--check` to refresh the pins.
The default benchmark never spawns either baseline binary and needs no network.

## Agent session accounting

The four JSON files contain **simulated** usage counters and tool-output
references to the captured command fixtures. The existing Claude Code and
OpenCode transcript-ingest fixtures are linked for context; neither supplies
provider usage for this run. Captured normalized usage can use the same schema
with `usage_source: "recorded"`; no live provider calls are made by the runner.

Raw session billable-equivalent tokens are non-overlapping input, output and
cache-write tokens plus cache-read tokens at 0.1×. Each tool's counterfactual
replaces only the estimated tokens in fresh, uncached tool output; historical
references marked `fresh_input: false` and all provider cache counters are
untouched. The resulting percentages are **modeled** bill reduction, not
measured provider savings or a price estimate. These counters do not enter
the command-output headline.
