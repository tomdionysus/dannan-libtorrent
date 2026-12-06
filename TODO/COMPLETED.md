# Completed

Newest first.

## 2026-12-06

- 2.0.11-1 built on an arm64 build machine and staged. Proven: libtorrent's tests 106 of 106; the library
  needs only libssl, libcrypto and the C++ runtime; compile_commands.json names only
  `/opt/dannan/boost-1.92.0`; lintian clean; the consumer links with Boost 1.92.0. The
  `-dev` install uses `dh_install --autodest`, so each path keeps its place under the prefix.
- Repository created for libtorrent 2.0.11 on Boost 1.92 (names and prefix agreed with
  Dannan). Feasibility: Debian's source configures against the stack's Boost only.
