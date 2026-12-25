; SANE workspace lifecycle and the implemented FP816 subset. The base version
; remains unavailable until the full SANE interfaces and environments exist.
.setcpu "65816"
.macpack longbranch
.export sane_fpt
.import unavailable_tool_version, qd_status, sane_fp_gate, unsupported_tool
.include "event-frame.inc"
.segment "ROM_SANE_GATE"
.a16
.i16
sane_service:
    jml $fe0000+sane_impl
.segment "ROM_SANE"
sane_fpt:
    .dword $0c
    .dword $ff0000+sane_service-1
    .dword $ff0000+sane_service-1
    .dword $ff0000+sane_service-1
    .dword $ff0000+unavailable_tool_version-1
    .dword $ff0000+sane_service-1
    .dword $ff0000+qd_status-1
    .dword $ff0000+unsupported_tool-1, $ff0000+unsupported_tool-1
    .dword $ff0000+sane_fp_gate-1
    .dword $ff0000+unsupported_tool-1, $ff0000+unsupported_tool-1
sane_impl:
    event_enter
    lda 35
    cmp #$020a
    beq @startup
    stz 5
    bra @publish
@startup:
    lda 43,s
    cmp #$0200
    bcc @invalid
    cmp #$bf01
    bcs @invalid
    sta 5
    stz 7
    ; Fresh environment: round-to-nearest, extended precision, no exception
    ; flags, halts disabled and NIL halt vector. The caller owns this page.
    ldy #254
    lda #0
@clear:
    sta [5],y
    dey
    dey
    bpl @clear
@publish:
    pea 0
    pea $0a
    pea 0
    lda 5
    pha
    ldx #$0d01
    jsl $e10000
    bra @finish
@invalid:
    lda #2
@finish:
    ldx 35
    cpx #$020a
    bne @no_args
    event_finish 2
@no_args:
    event_finish 0
