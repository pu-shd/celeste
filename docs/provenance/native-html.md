<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Native HTML view replacement (T1.2)

## Previous component and scope

The object-detail and DSS status forms used Lazarus TurboPower IPro. Its
MPL-1.1 notices do not supply a GNU secondary-license grant through a simple
version upgrade; owner O3 directs replacement. See the packaging repository's
T1.1 memo and full pinned file inventory. This replacement does not elect a new
license for IPro.

## Replacement and inputs

`cu_htmlview.pas` hosts AppKit's read-only, selectable NSTextView in an LCL
control. NSAttributedString imports the existing HTML, including tables and
local image attachments. An NSScrollView supplies scrolling. The view exposes
stream loading, font sizing, vertical position, select/copy and a link event.

`cu_htmlcontent.pas` replaces only anchor href values with private numeric
tokens and retains the original values in a per-document map. The native link
delegate consumes navigation and dispatches only a current, valid token through
the existing application handler. The parser fixture establishes that IPro
returns entity and percent escapes literally; those callback values are
preserved. Named entities for the portable text representation use FPC's
HTMLDefs public resolver (FCL with its existing linking exception); numeric
Unicode references are validated separately. Other markup and image references
are preserved byte for byte by the token adapter.

The shipped Apple Silicon build uses AppKit. The non-macOS compilation path
provides text and clickable links; it is a compile-compatible fallback, not a
claim of equivalent HTML layout/image support on an unshipped Linux release.
Further non-macOS UI work is outside this macOS candidate's acceptance.

Inputs were the old caller API and generated HTML conventions, recorded parser
outputs, the published AppKit API, and the pinned FPC Cocoa/HTMLDefs interfaces.
This is not a designated clean-room task: the integration contributor could
inspect the existing source. The replacement rendering/token code was written
for this workstream; no IPro implementation was copied. Vector and integration
authorship is recorded by the focused commits in source PR #5; the same
contributor performed both. Existing caller copyright notices remain intact.

## Verification

The original-parser vectors were committed and run before caller changes.
Corrected baseline CI run 42508918203 compiles all three applications and passes
the exact comparison of five href values and one image source. See
[baseline evidence](html-baseline.md).

The replacement's content vectors cover those callbacks, retained table/image
markup, UTF-8, entity handling, quoted/unquoted attributes, ignored comments/raw
script text and rejection of malformed/unmapped link tokens. Linux compile CI
runs both the baseline and replacement content tests.

On macOS, the normal make target builds and runs native_view.pas in the isolated
build VM. It checks a real hosted NSTextView, imported object text and a local
PNG attachment, native delegate callbacks against the baseline, selection/copy
to the guest pasteboard, scrolling, font updates and resizing. It writes an
explicit JSON report and prints CATOASTRO_HTML_TEST into the VM build log;
missing results or failed assertions fail the build. Tests and their binaries
are not installed in the application.

### Local images (issue #47)

AppKit performs the HTML import in a sandboxed helper process. That helper reads
a `file:` image under `~/Library` only when it sits inside the base URL folder.
The app's base URL is its current directory, `Celeste.app/Contents/Resources`,
while the Details thumbnails are written to `~/Library/Application
Support/Celeste/tmp`. The import therefore produced the missing-image `?`
placeholder for every Solar System body.

`ExtractLocalImages` in `cu_htmlcontent.pas` replaces each `<img>` whose source
is an absolute local path with a marker and records the path and declared size.
After the import, `cu_htmlview.pas` replaces each marker with an attachment it
loads from the file itself. Relative, remote, commented and scripted images are
left to AppKit. Because the file is read on every render, a reused name such as
`info.png` always shows the current picture.

The content vectors cover marker extraction, paths with spaces, entity
decoding, declared sizes and the cases left alone. `native_view.pas` now writes
its fixture under `~/Library/Caches` and renders from a separate current
directory, as the app does. It requires the attachment to hold the fixture's
PNG bytes at its point size, not just an attachment, which the placeholder
also satisfied. That check failed before the fix and passes after it.

Packaging adds required manual questions for detail rendering/images/links and
DSS HTML status/error display. The owner performs them during candidate manual
testing. Native VM/launch evidence, final CI runs and the no-IPro link-map result
will be attached before merge; they are not claimed complete by this draft.

References:
[AppKit NSTextView](https://developer.apple.com/documentation/appkit/nstextview),
[NSAttributedString HTML import](https://developer.apple.com/documentation/foundation/nsattributedstring/init(html:options:documentattributes:)),
[pinned FPC Cocoa bindings](https://gitlab.com/freepascal.org/fpc/source/-/tree/12e49a77d1c5b801fe8e4a2f77df27aa3dce848b/packages/cocoaint/src/appkit),
[pinned HTMLDefs interface](https://gitlab.com/freepascal.org/fpc/source/-/blob/12e49a77d1c5b801fe8e4a2f77df27aa3dce848b/packages/fcl-xml/src/htmldefs.pp).
