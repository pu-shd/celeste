#!/bin/bash
# Modified by catoastro contributors, 2026.

destdir=$1

if [ -z "$destdir" ]; then
   export destdir=/tmp/skychart
fi

echo Uninstall skychart from $destdir

for f in $(cat data.lst)
do
  rm -fv $destdir/$f
done


rm -rf $destdir/data/zoneinfo

for f in $(cat docs.lst)
do
  rm -fv $destdir/$f
done


for f in $(cat cat.lst)
do
  rm -fv $destdir/$f
done

rmdir "$destdir/doc" 2>/dev/null || true
for f in $(sort -r dir.lst)
do
  rmdir -v $destdir/$f
done

