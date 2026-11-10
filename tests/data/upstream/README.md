# Recorded upstream metadata

`5054-5056.json` was recorded from Git log and NUL-delimited numstat between
upstream 4.3-5054 (`b2e4038f70bdff0cf994846aea39dff2c05a03bc`) and 4.3-5056
(`96b9810c6a5058fa32ee307c64f409e59752800c`). It contains no source bodies.
The adjacent Markdown is the reviewed golden issue body, including both commit
messages, both files and exact line counts. Expected flags are networking and
one rebrand path (`u_constant.pas`); no replaced code or shipped data changed.

`rebrand-paths.json` records the 17 paths from the fork's reviewed
`config/branding-upstream-allowlist.json` at
`2f7d16f217d653b24bca39c63bf5a2dac0e1a94b`. The exact-path rule in
`config/upstream-tracking.json` must match this inventory. Review both together
if the fork's permitted footprint changes.
