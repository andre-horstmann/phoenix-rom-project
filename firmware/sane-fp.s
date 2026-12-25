; Independent binary-format conversion for the SANE FP816 interface.
.setcpu "65816"
.macpack longbranch
.export sane_fp_gate, sane_fp_bridge
.import unsupported_tool, fp_add_extended, fp_to_single, fp_compare_extended, fp_multiply_divide, fp_round_integer, fp_to_integer
.include "event-frame.inc"
.segment "ROM_SANE_FP_GATE"
.a16
.i16
sane_fp_gate:
    jml $fe0000+fp_impl
.segment "ROM_SANE_FP"
; Match only TS2's native FP816 wrapper and its explicit ROM-base tail.
; Other RAM arithmetic replacements remain live.
sane_fp_bridge:
    lda 9
    cmp #$090a
    bne @done
    lda 7
    cmp #$80
    bcs @done
    lda 5
    inc a
    sta 1
    lda 7
    sta 3
    lda [1]
    cmp #$5b0b                   ; PHD / TCD: saved incoming SANE work page.
    bne @done
    ldy #2
    lda [1],y
    cmp #$7a64
    bne @done
    ldy #76
    lda [1],y
    cmp #$b85c                   ; JML $FE:D3B8: native FP816 base body.
    bne @done
    iny
    iny
    lda [1],y
    cmp #$fed3
    bne @done
    lda #.loword(sane_fp_gate-1)
    sta 5
    lda #$ff
    sta 7
@done:
    rtl
fp_impl:
    event_enter
    lda 45,s
    sta 9
    lda 47,s
    sta 11
    lda 49,s
    sta 5
    lda 51,s
    sta 7
    lda 43,s
    cmp #$0310
    jeq fp_integer_out
    cmp #$0410
    jeq fp_integer_out
    cmp #$14
    jeq fp_unary
    cmp #$16
    jeq fp_unary
    cmp #$0d
    jeq fp_unary
    cmp #$0f
    jeq fp_unary
    cmp #8
    jeq fp_compare
    cmp #$0a
    jeq fp_compare
    cmp #0
    jeq fp_add
    cmp #$0002
    jeq fp_add
    cmp #4
    jeq fp_muldiv
    cmp #6
    jeq fp_muldiv
    cmp #$0210
    jeq fp_single
    cmp #$040e                   ; FI2X: signed 16-bit integer to extended80.
    jeq fp_from_int16
    cmp #$030e                   ; FL2X: signed 32-bit integer to extended80.
    jeq fp_from_int32
    cmp #$020e                   ; FS2X: exact binary32 to extended80.
    jne fp_unsupported
    lda [5]
    sta 13
    ldy #2
    lda [5],y
    sta 15
    and #$8000
    sta 19
    lda 15
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #$ff
    sta 17
    lda 15
    and #$7f
    sta 15
    lda 17
    beq @subnormal
    cmp #$ff
    beq @special
    clc
    adc #$3f80
    sta 17
    lda 15
    ora #$80
    sta 15
    bra @store
@special:
    jsl $fe0000+fp_single_input_special
    bra @store
@subnormal:
    lda 13
    ora 15
    beq @store
    lda #$3f81
    sta 17
@normalize:
    lda 15
    bit #$80
    bne @store
    asl 13
    rol 15
    dec 17
    bra @normalize
@store:
    lda #0
    sta [9]
    ldy #2
    sta [9],y
    lda 13
    xba
    and #$ff00
    ldy #4
    sta [9],y
    lda 13
    xba
    and #$ff
    sta 21
    lda 15
    xba
    ora 21
    ldy #6
    sta [9],y
    lda 17
    ora 19
    ldy #8
    sta [9],y
    lda #0
    jmp fp_done
fp_integer_out:
    jsl $fe0000+fp_to_integer
    jmp fp_done
fp_unary:
    jsl $fe0000+fp_round_integer
    lda #0
    event_finish 6
fp_compare:
    jsl $fe0000+fp_compare_extended
    sta 25
    lda 35,s
    and #$ff00
    ora 25
    sta 35,s
    lda 25
    cmp #2
    bne :+
    lda #0
:
    sta 27
    lda 33,s
    and #$ff00
    ora 27
    sta 33,s
    sep #$20
.a8
    lda 39,s
    and #$3d
    sta 39,s
    lda 25
    and #$c2
    ora 39,s
    sta 39,s
    rep #$20
.a16
    lda #0
    jmp fp_done
fp_muldiv:
    jsl $fe0000+fp_multiply_divide
    jmp fp_done
fp_single:
    jsl $fe0000+fp_to_single
    lda #0
    jmp fp_done
fp_add:
    jsl $fe0000+fp_add_extended
    jmp fp_done
fp_from_int16:
    lda [5]
    sta 13
    lda #0
    bit 13
    bpl :+
    dec a
:
    sta 15
    bra fp_integer
fp_from_int32:
    lda [5]
    sta 13
    ldy #2
    lda [5],y
    sta 15
fp_integer:
    stz 19
    lda 15
    bpl @magnitude
    lda #$8000
    sta 19
    lda 13
    eor #$ffff
    clc
    adc #1
    sta 13
    lda 15
    eor #$ffff
    adc #0
    sta 15
@magnitude:
    lda 13
    ora 15
    beq @zero
    lda #$401e
    sta 17
@normalize:
    lda 15
    bmi @store
    asl 13
    rol 15
    dec 17
    bra @normalize
@zero:
    stz 17
@store:
    lda #0
    sta [9]
    ldy #2
    sta [9],y
    lda 13
    ldy #4
    sta [9],y
    lda 15
    ldy #6
    sta [9],y
    lda 17
    ora 19
    ldy #8
    sta [9],y
    lda #0
    jmp fp_done
fp_done:
    event_finish 10
fp_unsupported:
    ; Unknown FP opwords retain a diagnostic stop; no guessed cleanup/result.
    jml $ff0000+unsupported_tool

.segment "ROM_SANE_CONVERT_SPECIAL"
; IEEE signaling NaNs become quiet extended NaNs and accrue invalid.
fp_single_input_special:
    lda #$7fff
    sta 17
    lda 13
    ora 15
    beq @integer_bit
    lda 15
    bit #$40
    bne @integer_bit
    ora #$40
    sta 15
    lda 1
    beq @integer_bit
    lda [1]
    ora #$100
    sta [1]
@integer_bit:
    lda 15
    ora #$80
    sta 15
    rtl
