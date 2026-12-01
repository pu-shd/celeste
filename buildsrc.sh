#!/bin/bash 
# Modified by catoastro contributors, 2026.

# Script to make the full source tar for release

version=4.3
repo=https://github.com/pchev/skychart.git

builddir=/tmp/skychart-src  # Be sure this is set to a non existent directory, it is removed after the run!

wd=`pwd`

# Get revision number
rev=$(git rev-list --count --first-parent HEAD)
verdir=skychart-$version-$rev-src

mkdir -p $builddir
cd $builddir
if [[ $? -ne 0 ]]; then exit 1;fi

# export sources
#svn export $repo/trunk $verdir
git clone --depth=1 $repo $verdir
if [[ $? -ne 0 ]]; then exit 1;fi

cd $verdir
rm -rf .git .gitignore
cd ..

# revision include
cat <<EOF > $verdir/skychart/revision.inc
// Created by source export for version $version
const RevisionStr = '$rev';
EOF

cd "$builddir"

# tar files
tar cvJf $verdir.tar.xz $verdir

mv $verdir.tar.xz $wd/

cd $wd
rm -rf $builddir

