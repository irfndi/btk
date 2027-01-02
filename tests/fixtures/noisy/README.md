# Noisy command replay corpus

These are synthetic, deterministic stdout transcripts modeled on verbose
development commands. The original recordings in the parent directory are
unchanged. Tests replay both sets through the compiled BTK with the real
command name and enough budget to avoid truncation. They do not install
packages, run builds, or make network requests from the fixture harness.

The verbose samples cover `cargo test`, `cargo build`, `pytest -v`, `vitest`,
`go test -v`, `npm install --loglevel verbose`, `eslint --debug`,
`docker build --progress=plain`, and Git status, diff and log. The corpus
also includes signal-heavy `rg --heading`, `ls -l`, `find`, and `curl -i`
output; saving bytes must not come at the expense of matches, filenames,
file metadata, headers or response bodies.

The benchmark's aggregate is the sum of stdout bytes across both sets,
not the mean of per-file percentages. It also checks BTK's estimated
tokens (rounded-up bytes divided by four per file). This is a fixture
benchmark, not a claim about normal command output or billed LLM tokens.

```sh
blood build -o ./btk
blood test -k 'filter packs save bytes' --show-output
```
