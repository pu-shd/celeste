<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Original edit-control runtime probes

H1 is an explicit 1695-case public-API manifest generated before replacement:
70 application UI roots (58 forms/12 frames), 187 direct numeric/wheel controls,
parsing, original used ranges, invalid input, retained values, typed convenience
views, formatting, event order, property order and constructor-installed wheel
branches. Every case has stable identity and explicit observation records.

The isolated ARM64 compiler Dockerfile/Compose compiler service runs this suite
alongside the native Apple Silicon VM build. Existing compiler pins and project
virtual-environment lockfiles apply. No application/component executable runs on
the operator. The generator only inspects source metadata and writes authored
fixture facts. `docker-compose build compiler` and `docker-compose run --rm
compiler` run the Linux compiler path.

During T6.1, `--record-original` compiles/links the unchanged original units and
requires their exact recorded source hashes. That is original implementation
runtime evidence, not a re-created control. The replacement build forbids this
mode. After originals are captured on both platforms, immutable platform oracles
will be committed and normal builds will use `--compare`; a missing/failed oracle,
wrong input hash, mismatch, duplicate/missing case or empty inventory fails closed.
The H1 cases define the actual execution manifest (still unexecuted); the spec's unexecuted B1 proposals
remain draft future coverage and are never reported as passing observations.

Every application root from `skychart/*.lfm` and `varobs/*.lfm` is linked and loaded. Roots that upstream merges added after H1, listed in `POST_H1_ROOTS` in
`tools/testing/edits_inputs.py` (the `fu_obslist` frame from 4.3-5070), are in the
UI manifest and load with the others, but add no cases to the frozen inputs,
whose hash the recorded oracles pin.
Forms use their real class and unchanged resource through CreateNew/resource
streaming; frames use real constructors. This tests runtime component/property
resolution and original numeric controls, without entering application OnCreate
or manual window flows. Root lifecycle callbacks and timers are quiesced only
after successful streaming to prevent background application actions during
controlled probes. Source LFM hashes and minimum component inventories are
required. The UI-source manifest is separate from immutable numeric/wheel probe
inputs, so later authorized About/branding edits can update their own resource
hashes without rewriting recorded behavior oracles. Public edit/wheel event hooks remain intact. This resource-load gate
does not claim manual visual, focus, keyboard, IME or physical mouse acceptance.

All new baseline code/fixtures are preparatory and unexecuted until VM/compiler
artifacts prove otherwise. Failures must be recorded and fixed before freezing
oracles; expected API exceptions in deliberate malformed-input probes are
observations, while harness/configuration/load failures terminate the suite.
