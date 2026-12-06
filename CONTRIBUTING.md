# Contributing to Dannan Libtorrent

- libtorrent is packaged unmodified, from Debian's source tarball, checked against
  `upstream/SHA256SUMS`. No patch to libtorrent is carried here; a fix belongs upstream or
  in Debian.
- The only build difference from Debian's is Boost: the stack's, under its own prefix,
  and no other. `debian/rules` checks the CMake cache and every compile line for it.
- Everything installs under `/opt/dannan/libtorrent-<version>-boost<major.minor>`. Nothing in
  `/usr`, no ld.so.conf entry, no ldconfig trigger.
- `test/consumer` and all of libtorrent's own tests pass before a release.
- Work happens on `develop` or a `feature/<name>` branch squash-merged onto it; `main` is
  the last release. Short imperative commit subjects, no emoji, no attribution lines.
- POSIX `sh` with two-space indent; C++ formatted by `.clang-format`; the header block on
  every script and source (`tools/ci.sh check` enforces both).
