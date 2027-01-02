# Exec filter packs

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
