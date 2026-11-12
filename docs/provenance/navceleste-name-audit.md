# NavCeleste identity and upstream footprint audit

The owner cleared NavCeleste and authorized renaming only the private fork.
Authenticated GitHub lookup of the old pu-shd/catoastro name resolves to
pu-shd/navceleste, still private with default branch main. The packaging repository
remains pu-shd/cartes, with default integration branch navceleste and milestone
NavCeleste 1.0. Existing historical URLs retain the redirect and are not rewritten.

This audit uses fork main 2f7d16f217d653b24bca39c63bf5a2dac0e1a94b and
[its successful CI](https://github.com/pu-shd/navceleste/actions/runs/42828980941).
The immutable comparison boundaries are upstream/4.3-5056
(96b9810c6a5058fa32ee307c64f409e59752800c) and accepted prebrand fork
307eb96dd4224264472e0098bdce9d66f0500dfc. The upstream merge passed the complete
4.3-5056-c2 VM/native build before branding began.

Canonical product identity remains in skychart/cu_branding.pas: product/companion
names, bundle IDs, URLs, user agent, private data-directory name, About text and
version. Other units reference it. Forty-three product-name PO overlays leave
original upstream PO bytes unchanged. Original authors and required Pascal
Script credit remain. Icons remain separate owner-review drafts.

The required source report build/branding-footprint.json lists every upstream
path and its separate rebrand delta. The rebrand allowlist has these 17 files:

- `install_darwin.sh`
- `skychart/Makefile.in`
- `skychart/catgen.lpr`
- `skychart/cdc.lpr`
- `skychart/component/downloaddialog/downloaddialog.pas`
- `skychart/cu_httpdownload.pas`
- `skychart/fu_config_solsys.pas`
- `skychart/pu_about.pas`
- `skychart/pu_catgen.pas`
- `skychart/pu_main.pas`
- `skychart/pu_splash.pas`
- `skychart/pu_updcatalog.pas`
- `skychart/u_constant.pas`
- `skychart/u_help.pas`
- `varobs/u_param.pas`
- `varobs/variables1.pas`
- `varobs/varobs.lpr`

Each requires an explicit reason in config/branding-upstream-allowlist.json.
The check runs in the normal local/container suite and CI; it rejects new or
stale entries, direct PO edits and altered frozen legal/scientific evidence.
The current complete upstream report separately lists 472 modified and 299 retired
paths, including accepted remediation before branding. Seventy-two paths have
exact reviewed scientific-feature before/after identities under [Cartes #117](https://github.com/pu-shd/navceleste/issues/117); those
are not blanket rebrand exceptions. Optional declarative legal metadata does
not add a new product-identity site or relax the scanner.

Remaining catoastro spellings are historical authorship, dated modification
notices/CHANGES, attestations/recorders/oracles, original issue/PR/run URLs and
fixed technical contracts. Examples are catoastro-planfit.bin, its producer and
algorithm tags, the ephemeris method label, clean-room test markers and the
internal catoastro-link HTML navigation scheme. They retain original bytes so
scientific hashes, recorded vectors and clean-room provenance remain valid.
The latest owner instruction explicitly supersedes the earlier [Cartes #112](https://github.com/pu-shd/navceleste/issues/115) request
to rewrite T12.6 notices and CHANGES. These exceptions are already documented
in project-name-history.md in both repositories; they are not active app product,
bundle or support identities. The scientific input downloader also reads its HTTP
identity from the same canonical unit, with actual outgoing-header and strict
missing/ambiguous/unsafe identity tests. The original binary producer and
algorithm tags retain their scientific provenance; they are separate from
current HTTP identity.

Later upstream merges must review the17-file list and establish any new
upstream/prebrand boundary explicitly. Never refresh the immutable baseline,
scientific identities or license exceptions just to make a new diff pass.
