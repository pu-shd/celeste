<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# INDI discovery and local horizons

Connect to the INDI server in the mount settings to see the devices it
advertises. The client requests their properties and displays the detected
device names. Driver installation and configuration belong to the server.
The old static driver list and its instructions leave both the installer and
source.

In the observatory settings, select a local text file to plot an obstruction
profile. Each row has an azimuth in degrees followed by the altitude in
degrees. Start at north, azimuth zero. The chart interpolates between rows.
This example describes a synthetic profile with small obstructions east and
west. The example file is available in the source checkout at
`tools/data/horizon/example.txt`.

```text
0 0
90 5
180 0
270 5
```

The chart uses a flat profile when the path is empty or its file is missing.
The former Geneva example leaves both the installer and source. Existing
observer profiles can point to a local horizon file.
