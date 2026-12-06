# Active

## Resume here

1. 2.0.11-1 is staged for the apt repository. Publishing it
   waits on Tom's word; the coordinator is told.
2. Not yet run: `tools/ci.sh deb` on a Pi.
3. Macha then repins to Dannan 0.15.0 on these packages (Macha's own plan).

## Decisions

- 2026-12-06, Tom: the repository is mirrored to a private git host with every push. Tags wait on his word.
- 2026-12-10, Tom: public on GitHub. CI runs on develop and main only, and builds the
  amd64 and arm64 packages.
