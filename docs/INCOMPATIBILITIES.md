# Known incompatibilities — Phoenix ROM 2.0

This list describes current limits. It does not list resolved development
stops or imply that an absent ROM tool cannot be provided by GS/OS from disk.

## Missing initial ROM toolsets

| Toolset | Initial ROM status |
|---|---|
| Desk Manager ($05) | No ROM FPT; empty accessory list is published for a disk-supplied manager |
| ADB Tools ($09) | No ROM FPT |
| Serial I/O ($0D) | No ROM FPT |
| Window Manager ($0E) | Status query only; version reports unavailable; window operations come from disk |
| Toolsets $0F and above | No slot in the initial ROM TPT; managers such as Menu/Control and other GS/OS services require disk-supplied tools |

The [generated API inventory](API_STATUS.md) lists every unsupported slot within
the current ROM tables and all unavailable version queries. Selectors outside
those table bounds are not implemented by the initial ROM dispatcher either.

Examples of missing Tool Locator services include `GetTSPtr` ($0901) and
`GetFuncPtr` ($0B01). These selectors are initial-ROM holes even though their
related setter/work-area operations are present. The inventory also exposes
17 unsupported Memory Manager slots and 53 unsupported QuickDraw II slots;
that includes unimplemented/reserved positions, not a claim that each position
is a documented public function.

## Partial functions and fixed entry points

| Area | Limitation |
|---|---|
| FWEntry | IDROUTINE ($FE1F) is supported; other firmware targets return error $0301 |
| Internal ROM entry points | Only explicit adapters in the current layout are supported; arbitrary Apple private-ROM entry addresses are not compatible |
| ROM format | The image is 128 KiB with ROM-01-oriented adapters; it does not implement the complete ROM 3 firmware |
| OS entry $E1:00A8 | The OS dispatcher is installed by the loaded operating system; it is not a stand-alone GS/OS implementation in this ROM |
| Memory payloads | A single handle cannot exceed 64 KiB or span multiple payload banks; no general cross-bank compactor |
| SANE version | The base version query remains unavailable because the complete interface is not implemented |
| SANE FP816 | Selected arithmetic/conversions/comparisons only; no general environment controls, alternate rounding/precision environments, halt machinery, decimal or elementary functions |
| Sound playback | Mode 1 streaming only; other playback modes return an error; no complete synthesis/double-buffer machinery |
| Sound user IRQ vectors | Stored vectors do not constitute custom synthesis callback support |
| SmartPort GetFormatOptions | $0B/$4B is rejected as an unsupported command; GS/OS uses its supported fallback |
| RAM disk | Firmware descriptor exists without an implemented backing RAM disk |
| Mouse | Polling and physical/button/event integration are implemented; new mouse-IRQ delivery is not claimed |
| Keyboard / BRAM preferences | US keyboard/display support; complete international firmware preferences are not implemented |
| Text monitor | 40-column text-page-one subset; no complete interactive monitor or 80-column monitor |
| Fonts / appearance | Unscii 8 differs from Apple's system font; exact Apple typography and all border behavior are not promised |

## Unsupported calls can stop execution

For unsupported version/status queries, the dispatcher normally returns
`funcNotFoundErr` ($0002). For other unknown calls, it cannot safely infer a
Pascal parameter-frame size and can enter a diagnostic stop with interrupts
disabled. SANE likewise retains a diagnostic stop for unsupported FP opwords.
A successful boot therefore does not guarantee that an arbitrary application
will keep running. Report the selector/entry point and stopped CPU state when
reproducible.

## Not established

- Complete System 5.x or other System 6 revisions.
- Exhaustive Teach editing, save/print and clipboard round trips.
- Complete Finder menu workflows beyond the documented observations.
- General application coverage and audio fidelity beyond the documented observations.
- Runtime behavior on original Apple IIgs hardware, FPGA implementations,
  other emulators, or the Windows Sweet16 frontend for this release package.
- Full Apple ROM 01/3 conformance or general compatibility with undocumented
  Apple heap layouts and private implementation entry points.

The virtual slot firmware delegates block I/O through Sweet16-specific COP
services. Physical disk controllers and a hardware deployment require a port;
this is not a ready-to-burn hardware ROM.
