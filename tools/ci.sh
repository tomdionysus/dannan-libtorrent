#!/bin/sh
#
# Dannan Libtorrent - libtorrent for the Stack
#
# Copyright (C) 2026 Tom Cully <mail@tomcully.com>
# Licensed under the GNU GPLv3 - see <https://www.gnu.org/licenses/gpl-3.0.html>
#
# One CI step on Debian 13, in GitHub's runner or a local container.
#
#   tools/ci.sh check      the header block on every script and source, clang-format,
#                          and the packages' names, prefix and checksum agreeing
#   tools/ci.sh deb        the packages (tools/build-deb.sh, libtorrent's tests and the
#                          consumer inside), linted, then installed and the consumer built
#                          against the installed tree
#   tools/ci.sh install-deb <tag>
#                          for a dependant's CI: builds the tag's packages (tests skipped)
#                          and installs them; DANNAN_LIBTORRENT_REPOSITORY names another
#                          clone source
#
# The stack's Boost must be installed first (dannan-boost's tools/ci.sh install-deb).
# Needs git and dpkg-dev; check needs clang-format; deb and install-deb need curl,
# lintian (deb), and root or sudo for apt.

set -eu

top=$(cd "$(dirname "$0")/.." && pwd)
out=${DANNAN_LIBTORRENT_CI_OUT:-$top/build-ci}
step=${1:-}
sudo=
if [ "$(id -u)" -ne 0 ]; then sudo=sudo; fi

versions() {
  version=$(dpkg-parsechangelog -S Version)
  upstream=${version%-*}
  boost=$(sed -n 's|.*/opt/dannan/boost-\([0-9][0-9.]*[0-9]\).*|\1|p' debian/control | head -1)
  package=dannan-libtorrent${upstream%.*}-boost${boost%.*}
  prefix=/opt/dannan/libtorrent-$upstream-boost${boost%.*}
}

case "$step" in
  check)
    cd "$top"
    missing=0
    for f in $(git ls-files '*.sh' '*.cpp' 'debian/rules' '*CMakeLists.txt' '.github/workflows/*.yml'); do
      if ! head -3 "$f" | grep -qE '^(//|#) Dannan Libtorrent - libtorrent for the Stack$'; then
        echo "no header block: $f"
        missing=1
      fi
    done
    [ "$missing" = 0 ]
    git ls-files '*.cpp' '*.h' | xargs clang-format --dry-run -Werror
    versions
    grep -qx "Package: $package" debian/control
    grep -qx "Package: $package-dev" debian/control
    grep -qx "Depends: dannan-boost${boost%.*}-dev," debian/control || grep -qx " dannan-boost${boost%.*}-dev," debian/control
    grep -qF "$prefix." debian/control
    grep -q " libtorrent-rasterbar_$upstream.orig.tar.xz\$" upstream/SHA256SUMS
    grep -q "libtorrent-rasterbar_$upstream.orig.tar.xz" debian/copyright
    for f in debian/"$package".lintian-overrides debian/"$package"-dev.lintian-overrides; do
      grep -qF "[opt/dannan/libtorrent-$upstream-boost${boost%.*}/*]" "$f"
    done
    ;;
  deb)
    cd "$top"
    $sudo apt-get build-dep -y ./
    tools/build-deb.sh
    lintian --fail-on error,warning build-deb/*.changes
    versions
    $sudo apt-get install -y ./build-deb/"$package"_"$version"_*.deb ./build-deb/"$package"-dev_"$version"_*.deb
    rm -rf "$out/installed"
    cmake -S test/consumer -B "$out/installed" -DCMAKE_BUILD_TYPE=Release -DLibtorrentRasterbar_ROOT="$prefix" \
      -DEXPECTED_LIBTORRENT_VERSION="$upstream" -DEXPECTED_BOOST_VERSION="$boost"
    cmake --build "$out/installed"
    (cd "$out/installed" && ./consumer)
    ;;
  install-deb)
    tag=${2:?usage: tools/ci.sh install-deb <tag>}
    repository=${DANNAN_LIBTORRENT_REPOSITORY:-https://github.com/tomdionysus/dannan-libtorrent.git}
    work="$out/install-deb"
    rm -rf "$work"
    mkdir -p "$work"
    git clone --quiet --depth 1 --branch "$tag" "$repository" "$work/src"
    $sudo apt-get install -y --no-install-recommends dpkg-dev curl ca-certificates
    $sudo apt-get build-dep -y "$work/src"
    (cd "$work/src" && DEB_BUILD_OPTIONS="${DEB_BUILD_OPTIONS:+$DEB_BUILD_OPTIONS }nocheck" tools/build-deb.sh)
    $sudo apt-get install -y "$work"/src/build-deb/dannan-libtorrent*_"$(cd "$work/src" && dpkg-parsechangelog -S Version)"_*.deb
    dpkg-query -W -f='${Package} ${Version}\n' 'dannan-libtorrent*'
    ;;
  *)
    echo "usage: tools/ci.sh check|deb|install-deb <tag>" >&2
    exit 2
    ;;
esac
