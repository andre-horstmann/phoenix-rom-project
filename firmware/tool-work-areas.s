.setcpu "65816"
.macpack longbranch
.export set_wap, get_wap, to_strip, to_busy_strip
.import dec_busy_flag
.include "handle-return.inc"
.segment "TOOLBOX"
.a16
.i16
get_wap:
    jml $ff0000+get_impl
set_wap:
    jml $ff0000+set_impl
to_busy_strip:
    jsl $ff0000+dec_busy_flag
    jml $ff0000+strip_impl
to_strip:
    jml $ff0000+strip_impl
.segment "EXT_TOOLBOX"
; SetWAP(kind, tool, opaque 32-bit WAP). The WAPT has no count in slot zero;
; its extent is the corresponding active TPT count, including reserved slot 0.
set_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda #1
    sta 7                   ; Writes require an installed FPT.
    lda 29,s
    tay
    lda 27,s
    jsr lookup_wap
    bcs @finish
    lda 23,s
    sta [1],y
    iny
    iny
    lda 25,s
    sta [1],y
    lda #0
@finish:
    finish_call 8

; GetWAP(kind, tool): return the complete opaque value, including NIL.
get_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda #0
    sta 27,s
    sta 29,s
    stz 7                   ; Read the active WAPT without requiring a callable FPT.
    lda 25,s
    tay
    lda 23,s
    jsr lookup_wap
    bcs @success
    lda [1],y
    sta 27,s
    iny
    iny
    lda [1],y
    sta 29,s
@success:
    lda #0                  ; Absent/out-of-range WAP queries return NIL, no error.
@finish:
    finish_call 4

; A=tool, Y=kind. Return [1]+Y pointing at its active WAPT slot.
; Slot zero is reserved. Local 7 selects strict FPT validation for writes.
lookup_wap:
    cmp #0
    beq @bad_tool
    cmp #$100
    bcs @bad_tool
    sta 9
    tya
    and #$8000
    beq :+
    lda #4
:
    tax
    lda f:$e103c0,x
    sta 1
    lda f:$e103c2,x
    sta 3
    ora 1
    beq @bad_tool
    lda 9
    cmp [1]
    bcs @bad_tool
    asl a
    asl a
    tay
    sty 9
    lda 7
    beq @wapt
    lda [1],y
    pha
    iny
    iny
    lda [1],y
    sta 5
    pla
    ora 5
    beq @bad_tool
@wapt:
    lda f:$e103c8,x
    sta 1
    lda f:$e103ca,x
    sta 3
    ora 1
    beq @bad_tool
    ldy 9
    lda #0
    clc
    rts
@bad_tool:
    lda #1
    sec
    rts

; Public Tool Locator exits: X=error, Y=bytes to remove. Preserve both RTLs,
; since RAM tools can return to a nested dispatcher/BootInit caller first.
strip_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    stx 1
    sty 3
    lda 17,s
    sta 11
    tsc
    clc
    adc #25
    sta 5
    clc
    adc 3
    sta 7
    ; Two RTLs are six bytes. Copy whole words backwards when both windows
    ; stay in bank zero; wrapping windows keep the original byte path.
    lda 5
    cmp #5
    bcc @byte_setup
    lda 7
    cmp #5
    bcc @byte_setup
    dec 5
    dec 7
    lda #3
    sta 9
@copy_words:
    ldx 5
    lda f:$000000,x
    ldx 7
    sta f:$000000,x
    dec 5
    dec 5
    dec 7
    dec 7
    dec 9
    bne @copy_words
    inc 7
    bra @copied
@byte_setup:
    lda #6
    sta 9
@copy:
    sep #$20
.a8
    ldx 5
    lda f:$000000,x
    ldx 7
    sta f:$000000,x
    rep #$20
.a16
    dec 5
    dec 7
    dec 9
    bne @copy
@copied:
    ; Destination now points at the status slot immediately below the RTLs.
    ldx 7
    sep #$20
.a8
    lda 19,s
    and #$fe
    sta f:$000000,x
    rep #$20
.a16
    lda 1
    beq @status
    sep #$20
.a8
    lda f:$000000,x
    ora #1
    sta f:$000000,x
    rep #$20
.a16
@status:
    dex
    sep #$20
.a8
    lda 2,s
    sta f:$000000,x
    dex
    lda 1,s
    sta f:$000000,x
    rep #$20
.a16
    ; Place SP below the saved result/status before restoring D and X/Y.
    dex
    stx 5
    lda 13,s
    tay
    lda 15,s
    tax
    lda 11,s
    tcd
    lda 5,s
    tcs
    pla
    plp
    rtl

; ROM 01's eight-parameter-byte tool exit, used by the RAM AddToQueue patch.
; X carries its error; the link editing has already completed in RAM.
.segment "ROM_STRIP8_SUCCESS"
    phd
    ldx #0
    pld
.segment "ROM_STRIP8"
.a16
.i16
    ldy #8
    jml $ff0000+to_strip

; The System 6 SetVector patch has already committed the vector and uses
; ROM 01's successful six-argument-byte exit, with both RTLs still present.
.segment "ROM_STRIP6"
.a16
.i16
    phd
    jml $ff0000+strip_six
.segment "EXT_TOOLBOX"
strip_six:
    ldx #0
    pld
    ldy #6
    jml $ff0000+to_strip

; Four-byte exit retains the error in X; RAM desk services use this tail.
.segment "ROM_STRIP4_SUCCESS"
    phd
    ldx #0
    pld
.segment "ROM_STRIP4"
.a16
.i16
    jml $ff0000+strip_four
.segment "EXT_TOOLBOX"
strip_four:
    ldy #4
    jml $ff0000+to_strip

; Busy eight-byte exit: QD's RAM wrapper has its saved D above both RTLs.
.segment "ROM_BUSY_STRIP8_SUCCESS"
.a16
.i16
    phd
    ldx #0
.segment "ROM_BUSY_STRIP8"
    jml $ff0000+busy_strip_eight
.segment "EXT_TOOLBOX"
busy_strip_eight:
    pld
    ldy #8
    jml $ff0000+to_busy_strip

.segment "ROM_BUSY_STRIP4"
.a16
.i16
    jml $ff0000+busy_strip_four
.segment "EXT_TOOLBOX"
busy_strip_four:
    pld
    ldy #4
    jml $ff0000+to_busy_strip

; Successful busy exits used by RAM QuickDraw region and window services.
; Both full entries (PHD) and their mid-entries accept the native saved-D
; frame above the dispatcher and caller RTLs.
.segment "ROM_BUSY_STRIP6"
    phd
    jml $ff0000+busy_strip_six
.segment "EXT_TOOLBOX"
busy_strip_six:
    ldx #0
    pld
    ldy #6
    jml $ff0000+to_busy_strip

.segment "ROM_BUSY_STRIP10"
    phd
    jml $ff0000+busy_strip_ten
.segment "ROM_BUSY_STRIP12"
    phd
    jml $ff0000+busy_strip_twelve
.segment "ROM_BUSY_STRIP2"
    phd
    jml $ff0000+busy_strip_two
.segment "EXT_TOOLBOX"
busy_strip_ten:
    ldx #0
    pld
    ldy #10
    jml $ff0000+to_busy_strip
busy_strip_twelve:
    ldx #0
    pld
    ldy #12
    jml $ff0000+to_busy_strip
busy_strip_two:
    ldx #0
    pld
    ldy #2
    jml $ff0000+to_busy_strip

.segment "ROM_STRIP12"
    phd
    ldx #0
    pld
.segment "ROM_STRIP12_TAIL"
    jml $fe0000+strip_twelve
.segment "ROM_TOOL_EXITS"
strip_twelve:
    ldy #12
    jml $ff0000+to_strip

; Ordinary tool tails also have full, saved-D and already-restored-D entries.
; Preserve the error in X at the last entry; success entries clear it.
.segment "ROM_STRIP2"
    phd
    ldx #0
    pld
.segment "ROM_STRIP2_TAIL"
    jml $fe0000+strip_two
.segment "ROM_STRIP10"
    phd
    ldx #0
    pld
.segment "ROM_STRIP10_TAIL"
    jml $fe0000+strip_ten
.segment "ROM_STRIP14"
    phd
    ldx #0
    pld
.segment "ROM_STRIP14_TAIL"
    jml $fe0000+strip_fourteen
.segment "ROM_TOOL_EXITS"
strip_two:
    ldy #2
    jml $ff0000+to_strip
strip_ten:
    ldy #10
    jml $ff0000+to_strip
strip_fourteen:
    ldy #14
    jml $ff0000+to_strip
