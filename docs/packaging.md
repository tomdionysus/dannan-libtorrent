# Packaging

## Source

Debian's `libtorrent-rasterbar_<version>.orig.tar.xz` from deb.debian.org, checked against
`upstream/SHA256SUMS` (its SHA-256 as Debian's `.dsc` gives it). Debian carries no patches
for 2.0.11, so its orig tarball is the whole source. `tools/build-deb.sh` fetches it into
`upstream/` when absent; `debian/rules` refuses it unless the checksum matches.

## Build

`debian/rules` unpacks into `debian/build/`, then configures with CMake and Ninja under
Debian's build flags and hardening, as Debian does, with:

- `CMAKE_INSTALL_PREFIX=/opt/dannan/libtorrent-<version>-boost<major.minor>`, libdir `lib`;
- `Boost_ROOT=/opt/dannan/boost-<boost>`, `Boost_NO_SYSTEM_PATHS=ON`; CMake's find modules otherwise, as Debian
  (OpenSSL's own config does not carry libcrypto with `OpenSSL::SSL`);
- `python-bindings=OFF` (the stack's Boost has no compiled Boost.Python);
- `build_tests` on unless `nocheck`.

The versions come from `debian/changelog` (libtorrent) and `debian/control` (Boost, from
the `dannan-boost` dependency); package names and prefix are derived from them and
`tools/build-deb.sh` refuses a mismatch.

## Checks inside the build

- The CMake cache's `Boost_DIR` is the stack's Boost.
- `compile_commands.json` names `-isystem /opt/dannan/boost-<boost>/include` and never
  `/usr/include/boost`.
- libtorrent's tests run under ctest, all of them (106 on 2.0.11, all passing on Boost 1.92).
  Sixteen of them start libtorrent's own web and proxy servers with `python3`, a build dependency for that.
- The installed `LibtorrentRasterbarConfig.cmake` has its bare `find_dependency(Boost)`
  rewritten to Boost `<boost>` EXACT under the stack's prefix only; the build fails if the
  line it replaces is not there.
- No file outside the prefix, and no build path recorded in any installed file.
- `test/consumer` builds against the staged tree and runs: static_asserts on both
  versions, the library mapped from the prefix, a loopback session that checks a torrent
  it made and gets its info hashes back.

## Packages

- `dannan-libtorrent<series>-boost<series>`: `libtorrent-rasterbar.so.<soversion>`.
- `-dev`: headers, the unversioned `.so`, CMake and pkg-config files, depends on
  `dannan-boost<series>-dev`.

The library is not in the linker's path, so no ldconfig trigger; consumers set RUNPATH.

## After the build

On a claimed Pi: `ldd` of the consumer and of the library (libtorrent from the prefix,
no Debian libtorrent), lintian, `tools/ci.sh deb`. The debs are staged for
the apt repository; publishing is the maintainer's word.

## Taking a new libtorrent or Boost

- libtorrent: new tarball checksum in `upstream/SHA256SUMS`, new changelog entry, the
  package names and prefix if the series changes, lintian overrides' prefix; check Debian's
  `debian/patches` for the new version (none may be carried).
- Boost (Dannan tells Macha when its pin moves): the `dannan-boost` dependency in
  `debian/control`, which renames the packages and prefix; consumers move with it.
