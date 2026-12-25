.setcpu "65816"
.macpack longbranch
.export int_to_dec, int_to_hex
.include "handle-return.inc"
.segment "TOOLBOX"
.a16
.i16
int_to_hex:
    jml $fe0000+hex_impl
int_to_dec:
    jml $ff0000+int_impl
.segment "EXT_TOOLBOX"
; Int2Dec: value, long destination, length, signed flag. Right-justified,
; space-padded. On overflow retain the rightmost digits, as ROM 01 does.
int_impl:
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 27,s
    sta 1
    lda 29,s
    sta 3
    lda 25,s
    sta 11
    stz 9
    lda 23,s
    beq @digit
    lda 31,s
    bpl @digit
    eor #$ffff
    inc a
    sta 31,s
    inc 9
@digit:
    lda 11
    jeq @overflow
    lda 31,s
    sta 5
    stz 7
    ldx #16
@divide:
    asl 5
    rol 7
    lda 7
    cmp #10
    bcc @next
    sbc #10
    sta 7
    inc 5
@next:
    dex
    bne @divide
    lda 5
    sta 31,s
    dec 11
    ldy 11
    lda 7
    clc
    adc #$30
    sep #$20
.a8
    sta [1],y
    rep #$20
.a16
    lda 5
    bne @digit
    lda 9
    beq @pad
    lda 11
    beq @overflow
    dec 11
    ldy 11
    lda #$2d
    sep #$20
.a8
    sta [1],y
    rep #$20
.a16
@pad:
    lda 11
    beq @success
    dec 11
    ldy 11
    sep #$20
.a8
    lda #$20
    sta [1],y
    rep #$20
.a16
    bra @pad
@success:
    lda #0
    bra @finish
@overflow:
    lda #$0b04
@finish:
    finish_call 10

; TS2's nonzero Int2Dec branch enters ROM 01 with dispatcher/caller RTLs.
; Adapt only that extra return frame, then use the same Phoenix conversion.
.segment "ROM_INT2DEC"
.a16
.i16
    php
    sep #$20
.a8
    lda 1,s
    sta 4,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    plp
    jml $ff0000+int_to_dec

; Int2Hex/Long2Hex use uppercase, zero-padded unsigned hexadecimal. As for
; Int2Dec, retain the least significant digits and report a short destination.
.include "event-frame.inc"
.segment "ROM_HEX_OUTPUT"
.a16
.i16
hex_impl:
    event_enter
    lda 43,s
    sta 5
    lda 45,s
    sta 1
    lda 47,s
    sta 3
    lda 49,s
    sta 7
    stz 9
    lda 35
    cmp #$230b
    bne @digits
    lda 51,s
    sta 9
@digits:
    lda 5
    beq @done
    dec 5
    ldy 5
    lda 7
    and #15
    tax
    sep #$20
.a8
    lda f:$fe0000+hex_output_digits,x
    sta [1],y
    rep #$20
.a16
    ldx #4
@shift:
    lsr 9
    ror 7
    dex
    bne @shift
    bra @digits
@done:
    lda 7
    ora 9
    beq :+
    lda #$0b04
:
    ldx 35
    cpx #$230b
    beq @long
    event_finish 8
@long:
    event_finish 10
hex_output_digits: .byte "0123456789ABCDEF"
