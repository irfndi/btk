---
"btk": patch
---

Allow the `release` workflow's `workflow_dispatch` to take an optional `release_tag` input that builds the tagged tree and publishes the GitHub release for that existing `v*` tag, so a release whose tag run failed before creating it can be recovered without moving the tag. Without the input, dispatch stays a dry run. Add `docs/release-checklist.md` with the owner's pre-tag, tag and post-release verification steps.
