#!/bin/bash
# Modified by catoastro contributors, 2026.

destdir=$1

if [ -z "$destdir" ]; then
   export destdir=/tmp/skychart
fi

echo Uninstall skychart from $destdir

for f in $(cat data.lst)
do
  rm -fv $destdir/share/skychart/$f
done


for f in $(cat docs.lst)
do
  rm -fv $destdir/share/skychart/$f
done

for f in $(cat cat.lst)
do
  rm -fv $destdir/share/skychart/$f
done

rmdir "$destdir/share/skychart/doc" 2>/dev/null || true
for f in $(sort -r dir.lst)
do
  rmdir -v $destdir/share/skychart/$f
done

rmdir -v $destdir/share/skychart

