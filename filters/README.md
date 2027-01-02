# Exec filter packs

Inspect, validate and verify packs from the CLI:

```sh
btk filters list                      # effective packs, with builtin/user/project provenance
btk filters validate [path]           # parse every pack or one file; non-zero on errors
btk filters test <pack> --file out.txt --command "gh pr view"
```

Embedded packs cover git, tests (cargo/go/pytest/jest/playwright/vitest), builds
(npm/pnpm/bun/pip/uv), lint (ruff/mypy/eslint), cloud/infra (docker/kubectl/terraform/aws),
gh, search, listings, logs and net.

BTK embeds these defaults in the binary, so it works without an installed
`filters/` directory. To customize a pack, copy its TOML file to
`$BTK_HOME/filters/` (or `$XDG_CONFIG_HOME/btk/filters/`, defaulting to
`~/.config/btk/filters/`) or to `.btk/filters/` in your current directory.
BTK reads local project rules automatically; in an untrusted project, use
`btk exec --raw -- <command>` to bypass shaping.

Files are read in filename order within each directory. A valid pack replaces
the entire earlier pack with the same `name`, not just the fields it specifies:
embedded defaults < user packs < project packs. Only readable TOML files up to
64 KiB are loaded. Invalid files are skipped without affecting earlier packs.
To disable the default test pack, use:

```toml
name = "test"
enabled = false
```

That disables the extra pack rules; the legacy filter for the command still
applies. To skip all filters, pass `--raw`.

## Schema

```toml
name = "my-cargo-test"
enabled = true
kinds = ["test"]
commands = [["cargo", "test"], ["cargo", "nextest"]]
drop_blank = true
drop_prefixes = ["progress:"]
drop_contains = ["cache hit"]
drop_suffixes = ["... ok"]
keep_prefixes = ["test result:"]
keep_contains = ["retrying"]
```

- `name` is required. `enabled` defaults to true. An enabled pack must specify
  at least one kind or command prefix. If both are present, both must match.
- `kinds` accepts the same names as `btk exec --kind`. `commands` contains
  alternative argv prefixes; prefixes match whole tokens, not substrings.
  Use the executable basename, e.g. `cargo` also matches `/usr/bin/cargo`.
- Line rules use case-sensitive literals on ANSI-stripped, trimmed lines.
  Any matching keep rule takes precedence over all drop rules, including
  the built-in filter. With packs active, common diagnostic wording is also
  protected before applying the output budget. Use `--raw` or `--tee` when
  you need the complete output.
- `drop_dividers = true` drops decoration-only lines of three or more repeated
  `-`, `=`, `_`, `⎯`, or `─` characters. Dividers with labels are kept.
- `drop_pytest_passes = true` drops verbose pytest progress lines in
  `file.py::test_name PASSED [N%]` form, not arbitrary lines that say PASSED.
- `max_diff_context` sets the number of unchanged lines kept per run within a
  unified diff hunk; it is 1 if no matching pack specifies a limit. When
  several packs specify it, the smallest limit applies, but matching keep
  rules still win. The default Git diff pack sets it to 0. Use `--raw` to
  obtain an applicable patch.
- `summary` opts a pack into a lossy reduction that replaces the line filter's
  answer when the output has the shape it understands. Recognized modes:
  `git-diff` (per-file insertion/deletion counts for multi-file patches),
  `git-log` (`<short-sha> <subject>` rows, capped at 20), `git-progress`
  (transfer noise dropped, ref updates kept) and `warning-blocks` (repeated
  cargo-style warning blocks condensed). A summary opens with
  `[btk] summary: ` and declares what it dropped; the original output is
  stored and its recall pointer printed, so nothing is unrecoverable.
  Summaries never fire on output that does not parse as the expected shape,
  on output containing a hard error at column zero, or — for the git modes —
  when argv carries a content-format flag (`--stat`, `-p`, `--format`, ...).
  Small outputs stay as printed: a handful of commits or a small diff is more
  readable than its summary. Because a summary replaces keep/drop line rules
  wholesale when it fires, keep rules are not a way to exempt content from
  one; override or disable the pack instead.
