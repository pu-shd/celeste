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

## Follow-up105: full policies and selected product ownership

The complete JPL and NASA media policy text is retained verbatim in the two
LicenseRef files, including third-party exclusions, credit, no-endorsement,
logo and identifiable-person conditions. These are permissions with conditions,
not a blanket public-domain claim for hosted images. Retrieval:2026-11-09.
Policy/product identities are machine-recorded in data/image-policy-evidence.json.

| Policy | Fetched-page representation | Page SHA256 | Retained policy-text SHA256 |
| --- | --- | --- | --- |
| [LicenseRef-JPL-Image-Use](https://www.jpl.nasa.gov/jpl-image-use-policy/) | rendered-page-text | `cd5f9a57279aaef6b03772b437a8ea82d760cfd78c29abf1e0a09795a9f5a086` | `993648ea326eadb7e6af157fdb1369ac6d27cfa599aae276572bb61d5472e7b8` |
| [LicenseRef-NASA-Media-Use](https://www.nasa.gov/nasa-brand-center/images-and-media/) | HTML | `6859423d48cc6350e9cf4d8c57a26874125a741f70a2300a867f0f237f22f38e` | `69dda26d8b94a8ee1070a0df5833510b2abe0ebe79803676b58734684739d38b` |

The JPL page was retrieved using the public web text reader after direct operator
HTTP requests returned403. Its page SHA identifies the complete rendered text
snapshot, not raw HTML; no HTML hash is claimed. The complete policy section is
retained without paraphrase. The NASA page SHA identifies fetched HTML; the
license file retains its visible article text and all usage conditions. Local
retrieval snapshots remain under work/catoastro-execution/T10.3-*.

Each JPL row below identifies the exact selected downloadable product in that
planet-system page's table, with its Creator and Owner columns. General hosting
on a JPL domain is not used to approve unrelated third-party products on those
pages. The selected owners are Caltech/JPL/USGS or JPL/Caltech, including the
explicit McAuley attribution. Titan is a representative fictitious map, not a
Voyager surface mosaic; Mercury is Mariner10, and Venus combines
Magellan/Venera/Pioneer. The recipe credits are corrected accordingly without
changing any image bytes or pipeline parameters.

| Texture / selected file | Specific product page | Data source | Creator | Listed owner | Page SHA256 |
| --- | --- | --- | --- | --- | --- |
| ariel / `ura1vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/uranus.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `e98bd8092f74f0a1091ead610968a8f0f01debd556bef0cb6148bf50f5ac571f` |
| callisto / `jup4vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/jupiter.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `31f8f3390d528cd9a7754a8ae9a8d8f634fbf143c1ecb702deacdc373d7f7f86` |
| charon / `PIA19866~orig.jpg` | [product](https://images-api.nasa.gov/search?nasa_id=PIA19866) | NASA product record | NASA/Johns Hopkins University Applied Physics Laboratory/Southwest Research Institute | NASA-published New Horizons product | `21f9d4c4d9ed41ef89fd66cc991f5c8bdce67b3fb7e25fb314849c7679a63b34` |
| deimos / `mar2kuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/mars.html) | Viking | Caltech/JPL/USGS | Caltech/JPL/USGS | `1064ba322fe2c1839f74a15fe8fb2e220a72d0907a57c4881cf2e26e8c46a2d8` |
| dione / `sat4vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| earth / `world.200407.3x5400x2700.jpg` | [product](https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-map/) | NASA product record | NASA Earth Observatory / NASA Goddard Space Flight Center; Blue Marble Next Generation | NASA-published Blue Marble base-map product | `671668e5eba998218e1f324d2e26dee47f05cf45f7e3b3fa6abb1dfd6c50d008` |
| enceladus / `sat2vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| europa / `jup2vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/jupiter.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `31f8f3390d528cd9a7754a8ae9a8d8f634fbf143c1ecb702deacdc373d7f7f86` |
| ganymede / `jup3vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/jupiter.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `31f8f3390d528cd9a7754a8ae9a8d8f634fbf143c1ecb702deacdc373d7f7f86` |
| iapetus / `sat8vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| io / `jup1vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/jupiter.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `31f8f3390d528cd9a7754a8ae9a8d8f634fbf143c1ecb702deacdc373d7f7f86` |
| mars / `mar0kuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/mars.html) | Viking | Caltech/JPL/USGS | Caltech/JPL/USGS | `1064ba322fe2c1839f74a15fe8fb2e220a72d0907a57c4881cf2e26e8c46a2d8` |
| mercury / `mer0muu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/mercury.html) | Mariner 10 | Caltech/JPL/USGS | Caltech/JPL/USGS | `ebe41a162af187559a451531e60c1da9a00f406dcdbb177b2805e132dd1e9349` |
| mimas / `sat1vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| miranda / `ura5vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/uranus.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `e98bd8092f74f0a1091ead610968a8f0f01debd556bef0cb6148bf50f5ac571f` |
| moon / `lroc_color_2k.jpg` | [product](https://svs.gsfc.nasa.gov/4720/) | NASA product record | NASA Scientific Visualization Studio / Ernie Wright (USRA); LROC / NASA / GSFC / ASU | NASA Scientific Visualization Studio product | `2a5d533370e9d8c26ba01044f8ca13bd75d9f508db2c661f8d59cfd921bd75a0` |
| oberon / `ura4vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/uranus.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `e98bd8092f74f0a1091ead610968a8f0f01debd556bef0cb6148bf50f5ac571f` |
| phobos / `mar1kuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/mars.html) | Viking | Caltech/JPL/USGS | Caltech/JPL/USGS | `1064ba322fe2c1839f74a15fe8fb2e220a72d0907a57c4881cf2e26e8c46a2d8` |
| pluto / `PIA19858~large.jpg` | [product](https://images-api.nasa.gov/search?nasa_id=PIA19858) | NASA product record | NASA/Johns Hopkins University Applied Physics Laboratory/Southwest Research Institute | NASA-published New Horizons product | `77badb32d9fdf74dba0493d756023b5bc0b68de18c69daa36386bfefcc5c3121` |
| rhea / `sat5vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| tethys / `sat3vss2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| titan / `sat6fss1.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/saturn.html) | fictitious | Seal | JPL/Caltech | `c71c83f64a92da7f56e9e8f4126dd1d59b963b6bf54af2c579a975cdb27949b0` |
| titania / `ura3vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/uranus.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `e98bd8092f74f0a1091ead610968a8f0f01debd556bef0cb6148bf50f5ac571f` |
| triton / `nep1vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/neptune.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `8712d2a7f1159052b0025358da9d2dad2c82e5975d4aee1a86aa3a564fc2ddee` |
| umbriel / `ura2vuu2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/uranus.html) | Voyager | Caltech/JPL/USGS | Caltech/JPL/USGS | `e98bd8092f74f0a1091ead610968a8f0f01debd556bef0cb6148bf50f5ac571f` |
| venus / `ven0ajj2.jpg` | [product](https://maps.jpl.nasa.gov/tmaps/venus.html) | Magellan/ Venera/ Pioneer | JPL/Caltech (McAuley) | JPL/Caltech (McAuley) | `b2013d943574addeea49e513fcbb52b064bd7c9420ab5de2cb344e06c7980765` |

NASA product records are published by NASA Earth Observatory, NASA SVS, or the
NASA Image and Video Library. Pluto/Charon records identify the JPL center and
NASA New Horizons science-team production, with NASA/JHUAPL/SwRI credits. The
SVS Moon product retains its NASA/USRA/LROC/ASU credits; this does not grant a
license to arbitrary non-PDS ASU products. NASA media exclusions remain in force.
These records establish the selected product context and published credits;
no additional copyright guarantee is invented.

Tests require complete policy text/digests and26 exact product/source/credit
bindings. T13.1 must propagate every recipe credit line into generated NOTICES;
follow-up105 remains open until that packaging regression and native acceptance
are recorded. No third party was contacted.
