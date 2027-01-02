---
"btk": minor
---

Add recallable lossy summaries for large git diffs, long git logs, object-transfer progress, and repeated build warnings. The summaries state what was dropped, preserve hard errors and explicit git output formats, and keep the original bytes recoverable through `btk exec --recall` or `--tee`. On the benchmark corpus, git output savings rise from 65.7% to 83.3%, build output from 32.7% to 61.2%, and overall command-output savings from 73.0% to 81.3%.
