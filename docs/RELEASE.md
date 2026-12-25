# Phoenix ROM Project 2.0

An experimental, independently written 128 KiB Apple IIgs-compatible firmware
for the tested Sweet16 environment, distributed under MIT with Unscii font
notices retained.

The package includes the current complete firmware source, a reproducible ROM
image, build instructions, guest tests, current compatibility observations,
known missing services and a ROM-derived API inventory.

System 6.0.1 boots to an interactive Finder. The documented application scope
includes Teach. Memory, drawing,
event, sound and floating-point services are partial implementations; this
release is not a complete Apple ROM replacement or a ready-to-burn hardware ROM.

- [Build](BUILD.md)
- [Compatibility](COMPATIBILITY.md)
- [Known incompatibilities](INCOMPATIBILITIES.md)
- [Exact initial ROM API inventory](API_STATUS.md)
- [Validation](VALIDATION.json)

The image is `release/Sweet16PhoenixROM01.bin`, 131072 bytes. SHA-256:

```text
20d2a941c40496013be21f8d574b0e3d3cbc1836a0ff3632b69d02585942fe97
```

The loader format marker remains `Sweet16 Phoenix ROM01 v1` at offset 4.
The displayed firmware release is 2.0. These identify different things.
The default no-disk screen displays Sweet16 Play because this image retains
the current validated Sweet16 integration behavior.
