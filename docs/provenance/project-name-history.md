# Project name and preserved evidence

NavCeleste was named catoastro during the earlier remediation run. The owner
cleared NavCeleste and authorized renaming the private fork and integration
branch; pu-shd/cartes retains its name. The old fork URL is a permanent redirect
and must never be reused.

Historical evidence keeps its original bytes: c74 handoff (now in
../plans/navceleste-handoff-c74.md), dated contributor notices, GPL grants,
original attestations, pinned upstream-profile and scientific vector inventories,
fixed file-format producer/algorithm names, and old GitHub issue/PR/run URLs.
Original source commit IDs and legal/data hashes are never rewritten for naming.
The latest owner instruction explicitly supersedes the older T12.8 request to
rename T12.6 notices and CHANGES.md. Existing catoedits/recordsort contracts and
original clean-room recorder/test markers are historical technical interfaces.

Active source references use pu-shd/navceleste. Build environment variables use
NAVCELESTE_; CI uses NAVCELESTE_SOURCE_SSH_KEY while source remains private. The
old CI credential is retired only after the replacement has passed CI. This
rename/rotation does not complete [Cartes #56](https://github.com/pu-shd/navceleste/issues/112)'s eventual short-lived/public-source goal.
All app product identity belongs in the source branding unit; packaging consumes
the locked source identity. Translation overlays preserve upstream PO bytes and
the source footprint gate requires an explicit reason for every upstream edit.

The owner subsequently authorized consolidating both private Git histories in
pu-shd/navceleste on 2026-11-11. Source remains on main and packaging is on its
own packaging branch. The historical Cartes repository keeps its name and
evidence. The long-lived source key is retired after same-repository token CI
passes; see repository-consolidation.md for the cutover and authentication rules.
