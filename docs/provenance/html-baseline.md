<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# HTML adapter baseline (T1.2)

Before changing either application caller, `ipro_vectors.pas` parsed the
representative detail fixture with the pinned original IPro parser in the
isolated Linux AArch64 compile container (Xvfb supplies the GTK display).
CI run 42508084887 compiled all three applications and executed the fixture:
five anchors and one image were observed. The complete parser output is in
its linux-compile-evidence artifact.

The first expectation assumed HTML entity decoding in HRef. Actual IPro
returns `https://example.invalid/query?a=1&amp;b=2` literally. That discovery is
recorded in expected.json; no application code has changed in this baseline
commit. Percent escapes, application-relative VarType/Link/numeric hrefs and
image source paths are likewise preserved literally. The replacement must
match these recorded callbacks, rather than silently change their encoding.
Its native HTML import uses private link tokens and dispatches the original
recorded href through the existing application callback.

The standalone baseline comparison fails on any changed link, image, order
or count, including missing results. A final green baseline run is required
before changing the application callers. No existing release gate is relaxed.

Corrected baseline CI run 42508918203 compiled all three applications and passed
the exact original-parser comparison before caller integration. The downloaded
ipro-observed.json equals expected.json exactly (five links, one image).
