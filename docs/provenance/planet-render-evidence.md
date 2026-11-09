# Planet texture VM render evidence (T10.3)

Modified by catoastro contributors,2026.

The original three Earth PNG/JPEG and Moon PNG probes remain required. The
extended gate also requires a PNG preview and decoded128-square bitmap for
every one of the34 bundled planetary JPEG files, for37 complete records.
All spherical maps use the source-built xplanet in the isolated build executor,
with an explicit per-body config naming the actual texture. The two existing
square previews (solar disk and Saturn rings) are decoded/resized with guest
sips rather than incorrectly projected as spherical maps.

The host rechecks every preview hash and bitmap dimensions/pixel completeness/
color diversity after transfer. Missing, corrupt, duplicate or unparsed previews
fail the build. A regression first demonstrated that the old three-only report
was accepted without the additional texture evidence. Positive executor and VM
transfer fixtures now carry all37 previews; omitted evidence still fails closed.

This is automated render/format evidence. Owner manual interaction tests remain
outside this run. The actual VM images must be inspected before T10.3 closure.
