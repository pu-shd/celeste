<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Planetary textures (T10.3)

Modified by catoastro contributors, 2026.

All34 bundled JPEGs are individually listed in data/images/planets.json with
input URL/hash/size, output hash/size, dimensions, transform, license and credit.
The original34 hashes were recorded first in tests/data/planet-textures-before.json.
Every selected input is retained in data/sources/planets with its license sidecar.

USGS Voyager/Viking mosaics: official https://maps.jpl.nasa.gov/tmaps/ catalog.
Its per-system tables identify Caltech/JPL/USGS creators and ownership, including
all five Uranian moons. These collaborative mosaics use the explicit JPL
any-purpose image permission, not an invented blanket public-domain declaration.
Credit and all policy qualifications apply. Gaps and historical processing remain
visible. Venus is the Magellan/Venera/Pioneer composite. Titan is the source's
explicitly fictional representative atmosphere, not an observed surface map.

Hyperion: the ungridded, north-up, zero-longitude-centered800x400 relief map in
PDS Stooke V3.0. The guide explicitly declares the maps public domain and gives
the citation. Voyager2 imagery; P.Thomas control. Visualization, not photometry.
https://sbnarchive.psi.edu/pds3/multi_mission/MULTI_SA_MULTI_6_STOOKEMAPS_V3_0/document/00_map_guide.html

Moon: NASA SVS CGI Moon Kit4720, December2025 LRO color map,2048x1024.
Credit NASA SVS/Ernie Wright(USRA), LROC/NASA/GSFC/ASU. This NASA-published
visualization uses NASA's media terms. This does not declare all ASU curated
website products public domain; LROC terms distinguish public PDS data from
separately copyrighted non-PDS curated images. https://svs.gsfc.nasa.gov/4720/

Pluto/Charon: NASA-published New Horizons global maps PIA19858/PIA19866, credited
NASA/JHUAPL/SwRI; north-up simple cylindrical, zero longitude centered. NASA image
records carry mission credits and no separate copyright assertion. NASA's media
terms apply; no blanket permission for unrelated JHUAPL products is inferred.
Pluto uses NASA's large rendition because the original exceeds the pipeline's
64-million-pixel bound. Unknown coverage is preserved without invented terrain.

Earth: previously reviewed NASA BMNG July2004 base image. Jupiter: owner-authorized
HST OPAL map retained byte-identically, NASA/ESA/HST OPAL credit and STScI
public-domain use policy. Original mkjup.sh documents OPAL2016 processing. No
unsupported byte-identity claim to a newly downloaded TIFF is made.

Saturn/Uranus/Neptune/Sun: Solar System Scope/INOVE CC BY4.0, explicitly permits
adaptation and commercial redistribution. https://atlas.solarsystemscope.com/textures/
The JPL alternatives are fictional representative atmospheres; no static global
photosphere mosaic describes the changing Sun. Source color tuning and fictional
gap filling are documented limitations. Full attribution and license are retained.

Existing names and dimensions are preserved. Spherical maps retain published
north-up/central-meridian conventions, convert to RGB, and use pinned Pillow13,
LANCZOS and quality95/subsampling0 JPEG encoding. Jupiter is an identity copy.
The solar preview orthographically projects the licensed Sun texture, radius405
on its1024-square canvas, preserving107-pixel margins. It is a representative
static illustration, not a current solar observation. The ring preview projects
the licensed radial RGBA profile into a512-square annulus, inner radius0.48 of
outer, composited on black. Neither preview is stretched into a spherical map.

Tests cover complete34-file inventory/hashes/licenses, unchanged Jupiter,
orientation, checksum rejection and transform contracts. VM rendering inspection
and complete native build gates remain required before task acceptance.
