---
"btk": minor
---

Compress file-listing and search output in the exec layer. Consecutive grep/rg hits from one file now share a single header line instead of repeating the path on every hit, and runs of hits whose content differs only in digits fold into one `start-end` line with a count. Bare-path listings (`find`, `fd`, recursive `ls`) collapse consecutive paths under one directory to the directory header plus bare names, and `ls -la` noise (`total` lines, `.`/`..` entries) is dropped. Compression is per-run and only applies when it saves at least 24 bytes, so marginal cases pass through verbatim; exit codes, stderr, never-expand and raw recall are unchanged. On `btk bench` the files category goes from 0.0% to 69.5% tokens saved (rtk: 24.7%).
