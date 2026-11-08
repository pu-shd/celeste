# Patches

The original two macOS patches are now the first two change commits in
`pu-shd/catoastro`. `upstream.lock.json` pins the exact fork commit and records
the upstream base in `based_on`. The patch queue is empty.

Future numbered `NNNN-description.patch` files must be reviewed, listed in
`upstream.lock.json` in filename order, and pinned by SHA-256. Untracked or
modified patches stop the fetch. Prefer changes through PRs in the fork.
