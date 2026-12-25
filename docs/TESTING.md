# Testing the current release

## Portable checks

```sh
make check
make test-objects
```

The first command verifies complete ROM reproducibility, layout/banner,
checksums, selected generated data and the initial API inventory. The second
assembles guest programs; it does not run a CPU or validate runtime behavior.

## Optional Sweet16 integration tests

Execution needs macOS, Xcode and an external Sweet16 checkout. Sweet16's Core,
frontends and assets are not bundled or relicensed by Phoenix ROM Project.
The optional emulator checkout is not supplied or publicly linked by this
project; the portable firmware build and checks work without it.
The integration driver targets this exact external revision:

```text
bec9242d781201e1be3e6075a94e8bb8e677082a
```

Use a separate checkout at that revision if your normal development checkout
has advanced. Provide its path without whitespace:

```sh
make test-integration SWEET16_DIR=/path/to/Sweet16
```

CA65/LD65 overrides work as for the ROM build. The driver writes the emulator,
objects, synthetic test disks, logs and result JSON beneath this project's
`build/integration/`; it does not edit the external Sweet16 sources or publish
its resulting executable. No Apple ROM or commercial disk is needed for this
suite. Tests use independently authored silent/zero sound data.

The independent regression programs are named for their contracts:

| Program | Scope |
|---|---|
| `fp816-test.s` | Deterministic arithmetic, conversions, comparisons and exception flags |
| `quickdraw-contract-test.s` | Random sequence, fixed ratios, patterns, region separation and native drawing adapter |
| `sound-streaming-test.s` | DOC transfers, silent PCM streaming, completion, stop and IRQ restoration |
| `toolbox-bridge-test.s` | Synthetic ROM-dependent and independent RAM tool replacements |

`generate-fp816-fixtures.py` produces `fp816-fixtures.inc` using rational
arithmetic and IEEE encodings. These tests require no particular disk layout
or commercial program.

The suite includes boot/monitor, Toolbox replacement and both return ABIs,
interrupts/heartbeats, MM lifecycle/collision/resize/compaction, independent
pixel/copy/arithmetic fixtures, regions/clipping/text/icons, cursor/input and
sound streaming/status tests. Applicable tests run at 512 KiB and 8 MiB.
The integration result is recorded in `build/integration/result.json`.

## Disk-dependent observations

System 6.0.1 and application compatibility requires separately obtained local
fixtures. No Apple ROMs, GS/OS disks, commercial games, recordings or screenshots
are included. Use disposable copies for any operation that writes a disk.

Build the current bootstrap probe with:

```sh
make probe SWEET16_DIR=/path/to/Sweet16
```

Then observe a disposable writable copy of a local system disk, writing captures
to an existing output directory:

```sh
PHOENIX_GSOS_FRAMES=12000 PHOENIX_GSOS_OUTPUT=/path/to/captures \
  build/integration/firmware/gsos-probe --smoke-test --phoenix /path/to/disposable.2mg
```

The optional `PHOENIX_GSOS_CLOCK` setting fixes the probe-only RTC epoch and
advances it with emulated frames. Production clock behavior is unchanged.

A zero process exit is insufficient to establish compatibility: inspect final
pictures, stopped CPU/selector, event responsiveness and subsequent input.
The application observations and their limits are listed in
[COMPATIBILITY.md](COMPATIBILITY.md).
