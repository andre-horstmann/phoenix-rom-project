# Third-party material

## Unscii 8 normal

The bundled `firmware/resources/unscii-8.hex` is the Unscii 8 normal glyph source
from [viznut/unscii](https://github.com/viznut/unscii). Its SHA-256 is:

```text
03094f7fbab7085cf6a6b624cee61e47e71ce5d0c2f308c2f4436afdc17f776c
```

The upstream statement allows treating this font as public domain or CC0. Its
GPL exceptions concern Unifont-derived material, including `unifont.hex`,
`hex2bdf.pl` and `unscii-16-full.*`; those files are not bundled here. The full
upstream notice is retained at
[firmware/resources/unscii-8-NOTICE.txt](firmware/resources/unscii-8-NOTICE.txt).

The Unscii-derived glyph data in `firmware/phoenix-font.s`,
`firmware/font-row-data.s` and the ROM retains that status. The original
proportional layout, generation/rendering code and UI symbol implementation
are covered by the project's MIT License. The MIT grant does not erase the
font's upstream notice.

## External tools and test environment

cc65, GNU Make, Python and the optional Sweet16 emulator are external tools,
not included in the source archive or covered by its MIT grant. Their own
licenses continue to apply. Optional integration executables/assets stay in
ignored build output and are not part of a Phoenix release package.

No Apple ROM code/images, Apple font files, GS/OS disk images, commercial games,
recorded sound or screenshots are included in this distribution. MacRoman is
used as an encoding mapping.
