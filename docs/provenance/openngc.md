<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# OpenNGC conversion attribution (T10.7)

The existing OpenNGC README explicitly grants CC-BY-SA-4.0 and credits Mattia
Verga and its source catalogs. The installed DSoutlines README carries the
same explicit OpenNGC grant. Those positive grants govern the retained data;
no general US-government status or application-code license is substituted.
Primary project: https://github.com/mattiaverga/OpenNGC
License: https://creativecommons.org/licenses/by-sa/4.0/

The original NGC.csv/addendum and CatGen projects in tools/cat/openngc/src,
and the outline/surface conversion tables in tools/cat/DSoutlines, remain in
corresponding source. New NOTICE.txt files inside both installed catalogs name
the author, link the license, acknowledge upstream catalog sources and describe
the conversion to binary records/indexes or drawing records. The adapted data
retain their share-alike license. No existing catalog byte changes.

All57existing installed file sizes/hashes are frozen in data/openngc-before.json.
Tests require both notices, per-file approved manifest entries and byte equality.
Original grant identities (SHA256):

- tools/cat/openngc/src/README.md: `f6b2be22ec3bf5b3952efc6f4150ee745737b4ffb1f04505cc8b3fad37d0a45b`
- tools/cat/DSoutlines/README.md: `ff6e766c07555fb0ca96670b3f02159b3be08016907f50ab969ed7dccad82ce1`
