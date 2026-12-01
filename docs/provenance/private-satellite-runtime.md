<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Optional satellite predictions

NavCeleste's release source and application packages exclude QuickSat, its
magnitude data, its documentation and the old nonfree install target. The
calendar retains the existing compatible interface for observers with a
separately obtained QuickSat installation. Put `quicksat.exe`, `quicksat.mag`
and the TLE files in `satellites` under the app's private data directory.
Choose the TLE file in the Satellite calendar. The calendar reads both support
files from that directory, writes its result there and reports the expected
path if the executable or magnitude file is missing. Existing Windows and
Wine support applies to this optional external tool.

Obtain the tool and its data from [the original author](https://www.mmccants.org)
when choosing to use this mode. The maintained distribution workflow builds
NavCeleste and its reviewed data from source without these private inputs.
