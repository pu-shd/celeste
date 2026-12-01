#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2008-2022 Patrick Chevalley
# Modified by catoastro contributors, 2026.

destdir=$1

if [ -z "$destdir" ]; then
   export destdir=/tmp/skychart
fi

echo Install skychart to $destdir

install -v -m 755 -d $destdir

for f in $(sort dir.lst)
do
  install -v -m 755 -d $destdir/$f
done

for f in $(cat data.lst)
do
  install -v -m 644  $f $destdir/$f
done

unzip -d $destdir/data ../system_integration/Windows/data/zoneinfo.zip

for f in $(cat cat.lst)
do
  install -v -m 644  $f $destdir/$f
done

InstData data_spicesun $destdir
