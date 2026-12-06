#!/bin/sh
#
# Dannan Libtorrent - libtorrent for the Stack
#
# Copyright (C) 2026 Tom Cully <mail@tomcully.com>
# Licensed under the GNU GPLv3 - see <https://www.gnu.org/licenses/gpl-3.0.html>
#
# Builds dannan-libtorrent<major.minor>-boost<major.minor> and its -dev package on
# Debian trixie from a git checkout. The version is debian/changelog's:
# libtorrent's own, then the packaging's revision. Debian's source tarball is
# fetched into upstream/ when it is not there already, and debian/rules refuses
# it unless it matches upstream/SHA256SUMS. The packages are written to build-deb/.
#
#   sudo apt install dpkg-dev curl && sudo apt build-dep ./
#   tools/build-deb.sh [dpkg-buildpackage options]
#
# DEB_BUILD_OPTIONS=nocheck skips libtorrent's tests; parallel=N sets the jobs,
# one per CPU when not given.

set -eu

top=$(git rev-parse --show-toplevel)
cd "$top"

version=$(dpkg-parsechangelog -S Version)
upstream=${version%-*}
series=${upstream%.*}
boost=$(sed -n 's|.*/opt/dannan/boost-\([0-9][0-9.]*[0-9]\).*|\1|p' debian/control | head -1)
package=$(sed -n 's/^Package: \(dannan-libtorrent[0-9.]*-boost[0-9.]*\)$/\1/p' debian/control)
if [ "$package" != "dannan-libtorrent$series-boost${boost%.*}" ]; then
  echo "build-deb.sh: debian/control names $package, debian/changelog says $upstream and Boost is $boost" >&2
  exit 1
fi
name=libtorrent-rasterbar_$upstream.orig.tar.xz
if ! grep -q " $name\$" upstream/SHA256SUMS; then
  echo "build-deb.sh: upstream/SHA256SUMS has no checksum for $name" >&2
  exit 1
fi

if [ ! -f "upstream/$name" ]; then
  curl -fsSL --retry 3 -o "upstream/$name.part" "https://deb.debian.org/debian/pool/main/libt/libtorrent-rasterbar/$name"
  mv "upstream/$name.part" "upstream/$name"
fi

case " ${DEB_BUILD_OPTIONS:-} " in
  *" parallel="*) ;;
  *) export DEB_BUILD_OPTIONS="${DEB_BUILD_OPTIONS:+$DEB_BUILD_OPTIONS }parallel=$(nproc)" ;;
esac

dpkg-buildpackage -us -uc -b "$@"

mkdir -p build-deb
for f in ../"$package"*_"$version"_*.deb ../dannan-libtorrent_"$version"_*.buildinfo ../dannan-libtorrent_"$version"_*.changes; do
  if [ -e "$f" ]; then mv "$f" build-deb/; fi
done
ls -l build-deb/*"$version"*
