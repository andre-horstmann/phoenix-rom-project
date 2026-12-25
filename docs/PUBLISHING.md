# Publishing the prepared 2.0 release

The prepared repository contains one current implementation snapshot and its
current documentation. Development reports, old ROMs, proprietary test media
and the originating project's Git history are not included.

1. Run `make check`, `make test-objects` and the optional integration suite.
2. Run `make package`; verify the archive and `dist/SHA256SUMS`.
3. Create an empty Git hosting repository, suggested slug `phoenix-rom-project`.
4. Add that repository as `origin` and push this project's `main` branch.
5. Create tag `v2.0` for the reviewed release commit and publish a release using
   [RELEASE.md](RELEASE.md), attaching the archive and checksum file.

The repository, tag and public release must refer to the same reviewed current
snapshot. The package script excludes Git metadata and ignored integration
builds. Use the existing MIT license and retain the Unscii notices in both
source and binary distributions.

Repository creation/push and publication are separate from the local preparation;
no remote URL or hosted CI result is assumed by the prepared source tree.
