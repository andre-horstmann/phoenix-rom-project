# Phoenix ROM Project

Phoenix ROM Project provides an independently written, experimental 128 KiB
Apple IIgs-compatible firmware image. The current release is **2.0**.
It boots the tested GS/OS System 6.0.1 environments to an interactive Finder
in Sweet16 and implements the ROM services needed by the tested applications.

The firmware is a partial implementation. It is not a complete Apple ROM 01
or ROM 3 replacement, and operation on original hardware, FPGA systems and
other emulators has not been established.

## Build

Install GNU Make, Python 3.9 or later and the `ca65` / `ld65` tools from
[cc65](https://github.com/cc65/cc65). From this repository:

```sh
make
make check
```

The image is `build/Sweet16PhoenixROM01.bin`. A ready-built identical image,
its SHA-256 and release metadata are included in [release/](release/).
The ROM build needs no Sweet16 checkout, Xcode, Apple ROM or system disk.
See [the complete build instructions](docs/BUILD.md).

## Current status

- System 6.0.1 Finder startup, windows, menus and selected file/disk operations.
- Partial Memory Manager, QuickDraw II, Event Manager, Miscellaneous Tools,
  Integer Math, Sound Tools and SANE services.
- Unscii 8 normal glyphs with proportional advances and project-authored UI symbols.
- Documented smoke-test coverage for Teach.
- Independent guest regression tests, with optional execution using an external
  locally available Sweet16 macOS checkout.

[Compatibility](docs/COMPATIBILITY.md) describes observed behavior.
[Known incompatibilities](docs/INCOMPATIBILITIES.md) lists missing services and
limits. The [generated ROM API inventory](docs/API_STATUS.md) lists the initial
ROM dispatch slots, including unsupported selectors. GS/OS supplies many
additional managers from disk.

## Repository

| Path | Contents |
|---|---|
| `firmware/` | ROM assembly, linker layout, guest tests and deterministic fixtures |
| `firmware/resources/` | Unscii 8 input and upstream notice |
| `tools/` | Verification, API inventory, integration and packaging tools |
| `tests/` | Optional Sweet16 integration driver |
| `release/` | Current 2.0 ROM, manifest and checksum |
| `docs/` | Current build, compatibility, testing and release documentation |

`make package` creates a reproducible archive containing current source,
documentation, notices and the ROM. The archive contains no Git history.
For contributions, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Original project code is available under the [MIT License](LICENSE).
The Unscii font data retains its upstream public-domain/CC0 status; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). The external Sweet16 emulator
is not included in this license grant. No Apple ROMs, GS/OS disks, commercial
games, screenshots or recorded audio are distributed here.

Apple IIgs and GS/OS names identify compatibility targets. This project is
not affiliated with or endorsed by Apple.
