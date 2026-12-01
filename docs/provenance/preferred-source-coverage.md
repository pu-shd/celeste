# Complete corresponding-source coverage

T13.3's original complete source gate is strengthened to require54 nonempty
SkyChart source/provenance/input files. In addition to the application and Earth
pipeline, it explicitly requires Gaia density source/CSV, planetary recipes and
all34 raw image inputs, preferred FreeMono source/package archives and metadata,
font exception text, policy evidence and CHANGES.md. Pinned Autoconf source and
all its relevant license/exception texts are now a required component too.

All included nested source archives retain their manifest SHA256 check. FPC,
Lazarus and required native components remain mandatory. The normal complete
archive still contains nine complete source components; eight have explicit
required-file inventories, while the legacy spicesun source-input archive retains
its exact locked checksum and unresolved licensing status. This change does not
approve that archive or replace its terms with a blanket project license.

Five omission regressions fail against the previous gate and pass once these
inputs are mandatory. Empty required compiler source also fails. The stronger
gate passed against the actual c70 complete source archive: eight mandatory
components and54 nonempty required SkyChart files. Preferred font archive
contents are additionally checked by the fork's existing FreeMono tests and
recorded47-file nested-source proof. No source inputs or license texts are dropped.

## License review closure inputs

The platform build now uses the checked-in, reproducible DE440s Sun subset
and its pinned NAIF source recipe. The old `spicesun` download leaves the
packaging lock and the corresponding-source bundle. The bundle requires the
source rights ledger and its live inventories, the default star recipes,
GeoNames source and snapshot, the current data conversion tools and the
reviewed offline documentation. The existing compiler, native library and
complete license-text checks continue to apply.
