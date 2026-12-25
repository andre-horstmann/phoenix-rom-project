# Building Phoenix ROM 2.0

## Prerequisites

- GNU Make.
- Python 3.9 or later, using the standard library only.
- `ca65` and `ld65` from the [cc65 toolchain](https://github.com/cc65/cc65).

The validated toolchain was built from the cc65 2.19 source package. Its
assembler and linker report `V2.18 - N/A`; the actual release-image checksum
is the reproducibility criterion. Native Xcode, a C compiler and an emulator
are not required for this ROM build.

On macOS, the tools can be installed with Homebrew:

```sh
brew install cc65 python
make
make check
```

On Debian/Ubuntu:

```sh
sudo apt-get install cc65 make python3
make
make check
```

Windows users can use the same GNU Make workflow under WSL. The local release
validation was performed on macOS arm64; the Linux CI configuration verifies
the portable build when the repository workflow is run. Native Windows and
WSL execution have not been validated for this release.

To use tools installed elsewhere:

```sh
make CA65=/path/to/ca65 LD65=/path/to/ld65
make check CA65=/path/to/ca65 LD65=/path/to/ld65
```

## Outputs

| File | Purpose |
|---|---|
| `build/Sweet16PhoenixROM01.bin` | 131072-byte image: bank FE followed by bank FF |
| `build/phoenix.map` | Linker segments and symbols |
| `build/phoenix.lbl` | Exported debugger labels |
| `build/phoenix.dbg` | Complete linked debug information |

The ordered module list in `mk/modules.mk` and fixed layout in
`firmware/rom.cfg` are part of the image definition. Changing link order can
change code addresses even when the files assemble successfully.

`make check` compares the entire rebuilt image with the bundled 2.0 image and
manifest, checks the reset vector and release banner, verifies generated font,
ellipse, cursor and copy fixtures, and checks the generated API inventory.
The expected SHA-256 is:

```text
20d2a941c40496013be21f8d574b0e3d3cbc1836a0ff3632b69d02585942fe97
```

`make test-objects` assembles all guest test/benchmark sources. It does not
execute them. See [TESTING.md](TESTING.md) for runtime tests.

## Regeneration and packaging

```sh
make api-status
make package
```

`make api-status` updates the initial ROM API inventory from the linked image,
not from an advertised Apple API list. `make package` first runs the build
checks, then writes `dist/phoenix-rom-project-2.0.zip` and `dist/SHA256SUMS`.
The archive includes Git-tracked current source and ROM without Git metadata.
When building from the source archive, `release/source-files.txt` supplies the
same explicit file list; unrelated local files are not picked up.

`make clean` removes `build/`. It retains the bundled release image.
For a future firmware version, update VERSION, the firmware banner, manifest,
reference image, compatibility documentation and API inventory together.
