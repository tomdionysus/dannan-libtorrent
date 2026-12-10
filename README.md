# Dannan Libtorrent

[![CI](https://github.com/tomdionysus/dannan-libtorrent/actions/workflows/ci.yml/badge.svg)](https://github.com/tomdionysus/dannan-libtorrent/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)

libtorrent-rasterbar 2.0.11 built against the stack's Boost 1.92.0, as two Debian packages:
`dannan-libtorrent2.0-boost1.92` (the shared library) and `dannan-libtorrent2.0-boost1.92-dev`
(headers, CMake and pkg-config files).

libtorrent's API carries Boost.Asio types, so a program built on the stack's Boost cannot
link Debian's `libtorrent-rasterbar2.0t64`, which is built on Debian's Boost. This is
Debian's own 2.0.11 source, unmodified, built the way Debian builds it, with only the Boost
changed. It installs under `/opt/dannan/libtorrent-2.0.11-boost1.92` and is found through
RUNPATH only: nothing goes into `/usr` or the linker's search path, so it never shadows
Debian's package, which can stay installed beside it. The Python bindings are not built.

## Install

From the tomcully.com apt repository:

```
sudo curl -fsSLo /etc/apt/sources.list.d/tomcully.sources https://tomcully.com/apt/tomcully.sources
sudo apt update
sudo apt install dannan-libtorrent2.0-boost1.92-dev
```

The -dev package brings in `dannan-boost1.92-dev`.

## Use

```cmake
find_package(LibtorrentRasterbar 2.0.11 EXACT CONFIG REQUIRED)
target_link_libraries(app PRIVATE LibtorrentRasterbar::torrent-rasterbar)
set_target_properties(app PROPERTIES INSTALL_RPATH /opt/dannan/libtorrent-2.0.11-boost1.92/lib)
```

```
cmake -S . -B build -DLibtorrentRasterbar_ROOT=/opt/dannan/libtorrent-2.0.11-boost1.92
```

The package's CMake configuration finds Boost 1.92.0 under `/opt/dannan/boost-1.92.0` and
no other; configuration fails if it is missing.

## More

- [docs/packaging.md](docs/packaging.md): how the packages are built, checked and tested,
  and how a new libtorrent or Boost is taken.
- [CONTRIBUTING.md](CONTRIBUTING.md): the rules for changes.
- [LLMS.yaml](LLMS.yaml): a map of this project for people and for AI agents.

## Licence

The packaging (`debian/`, `tools/`, `test/`) is GPLv3, see [LICENSE](LICENSE). libtorrent
itself is under the BSD 3-clause licence, with the other notices its sources carry, all in
the package's `copyright` file.
