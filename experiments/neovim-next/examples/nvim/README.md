# Reviewing a branch in the former Diffview profile

This is a snapshot for the guided tour, not the current editor configuration.

The explicit three-dot range compares the merge base of `origin/main` and
`HEAD` to committed `HEAD`, like a PR's Files changed view. It excludes unrelated
changes added only to the base branch and excludes uncommitted local edits.
Both sides are historical snapshots, not editable working-tree buffers.
Plain `:DiffviewOpen` without a range instead reviewed local/index changes.
