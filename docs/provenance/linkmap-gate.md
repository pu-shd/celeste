# Link-map gate (T0.4)

FPC `-Xm` is enabled alongside the existing smartlink, strip and stack options.
Maps are copied out of the throwaway VM before cleanup, in a separate directory
outside the app. The transfer is hash checked; the full export archive is
recorded as `link_map_archive` in build state. Missing required maps fail the build.

The structural checker requires one linked-output path, arm64 architecture,
object/section/symbol headers, and parsed object and symbol rows. Empty,
missing, ambiguous or unparsed input fails. It checks forbidden object/unit
names and class/symbol identifiers case-insensitively, and separately checks
for dynamically loaded getdss and plan404 files in the app.

Tests were written first for both parsing and collection. The full integrated
local suite passes 259 tests with no skips, plus shellcheck, ruff, formatting,
mypy, lock and schema checks. Tests include a complete clean map set passing,
forbidden inputs failing, and missing/malformed/hostile paths failing closed.
No existing release gate changed. This evidence command must pass after all
corresponding removals land; its current failure is not release approval.

## Native baseline

`4.3-5054-c5` builds fork main `4cbe8f559a9e2c12e82b40fa0892ee029be05c7c`
in VM `cartes-build-4.3-5054-c5-5d5dce0d`. All seven guest boundary checks pass.
The native automated test exits 0: launch stays alive 20 seconds and no crash
reports appear. Manual checks remain unrun; the tested stage is incomplete.

Build log: `/Users/bino/cartes-work/sign/4.3-5054-c5/arm64/logs/build.log`.
Native report: `/Users/bino/cartes-work/sign/4.3-5054-c5/arm64/reports/native-candidate.json`.
Maps: `/Users/bino/cartes-work/build/4.3-5054-c5/arm64/staged/linkmaps`.
Full gate report: `work/catoastro-execution/linkmap-c5.json` (local).

```text
gate exit: 1 (expected on encumbered baseline)
parse errors: []
catgen.map: 488 objects, 36289 symbols; enhedit/enhedits, mrecsort, mwCompFrom, mwFixedRecSort
cdc.map: 796 objects, 74124 symbols; IPro, LibXmlComps/LibXmlParser,
         enhedit/enhedits, mrecsort/mwCompFrom/mwFixedRecSort, libmysql/pasmysql, sofa_*
cdcicon.map: 539 objects, 40002 symbols; enhedit/enhedits, libmysql/pasmysql, sofa_*
varobs.map: 476 objects, 38391 symbols; enhedits
forbidden dynamic files: libgetdss.dylib, libplan404.dylib
```

The original license review suspected the MySQL path was unused on macOS;
the map establishes that its units are linked. T7.1 must remove those units,
not just omit a MySQL setting. All other required baseline findings are present.
