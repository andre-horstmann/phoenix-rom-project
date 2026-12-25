# Compatibility — Phoenix ROM 2.0

The supported environment is **Sweet16**, using the 128 KiB Phoenix image.
Compatibility means the bounded observations below, not complete coverage
of every API, application feature or hardware configuration.

## Operating system and desktop

| Environment or action | Current observed scope |
|---|---|
| Minimal System 6.0.1 installation | Boots to an interactive Finder |
| Official System 6.0.1 System Disk | Boots to Finder |
| Finder windows | Open/close, drag, overlapping-window repaint and scrolling exercised |
| Apple menu | About, Help and Control Panels display and close/reopen; selected control panels exercised |
| File operations | New folder, rename, empty-folder duplication, Get Info and Put Away exercised on disposable writable media |
| Edit menu | Select All and empty clipboard window observed; no complete clipboard round trip established |
| View / Windows | Small icons, date/size/kind views and Stack Windows invoked; coverage is partial |
| Preferences / Colors | Selected changes retain their state when reopened in the running Finder |
| Aliases | Alias creation and subsequent opening of a System-folder alias exercised |
| Disk operations | Verify, eject, erase and initialize exercised on disposable virtual media; physical hardware is not covered |
| Shutdown / restart | Cancel, safe-to-switch-off screen and restart back to Finder exercised |
| Additional disks | Mount/unmount and browsing additional SystemTools volumes exercised |

Finder managers supplied by the system disk are part of this environment.
Their presence is not evidence that the same manager is implemented in ROM.

## Applications

Teach (SystemTools2) has been exercised for launch, document/text display,
Edit-menu inspection, limited scripted text input and Quit to Finder.
These are bounded observations rather than exhaustive editor tests; they do
not establish full editing, saving, printing or clipboard compatibility.

## Implemented service families

| Family | Scope |
|---|---|
| Boot / monitor | Slot 7 SmartPort and slot 5 block boot; 40-column text output, keyboard, cursor, window/scroll and redirection services |
| Tool Locator | Active TPT/FPT dispatch, SetTSPtr replacement, GetWAP/SetWAP, both return conventions and selected native adapters |
| Memory Manager | Stable master handles, allocation/freeing, fixed reservations, resize/reallocation, compaction, ownership, purge/lock, copy and free-space queries; single payload at most 64 KiB |
| Miscellaneous / interrupts | Time/BRAM subset, user IDs, busy nesting, heartbeat queue, vectors, tick/IRQ integration and scheduler subset |
| QuickDraw II | Ports, regions, clipping, lines/rectangles/rounded outlines, patterns/masks, copies, scrolling, text, icons, palettes, cursors and selected native drawing adapters |
| Event Manager | Event queue, polling, keyboard/mouse state, masks, window/update integration and time queries |
| Integer Math | Implemented fixed/integer arithmetic and decimal/hex conversions; see the ROM selector inventory for exact coverage |
| Sound Tools | DOC RAM transfer, lifecycle/status/volume/stop, IRQ vectors and mode-1 free-form PCM streaming |
| SANE | Lifecycle and selected FP816 arithmetic/conversions/comparisons in the extended nearest-even environment |

The generated [API inventory](API_STATUS.md) identifies exact initial ROM
selectors. A populated handler still has the limits listed in
[INCOMPATIBILITIES.md](INCOMPATIBILITIES.md).

## Validation scope

The firmware regression suite runs at 512 KiB and 8 MiB in Sweet16 on macOS.
Tests cover stack/register preservation, failure atomicity, independent
arithmetic/pixel/copy oracles, mapped boundaries and interrupt behavior.
[VALIDATION.json](VALIDATION.json) records the current package checks.
Original Apple ROMs, system disks and commercial programs are external local
fixtures and are not included in the project.
