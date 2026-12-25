; Exact 8x8 products from the quarter-square identity, not an approximation.
.setcpu "65816"
.export multiply_small
.segment "ROM_MULTIPLY_SMALL"
.a16
.i16
; 121/111 operands, both <=255; 117/119 result, X=0, Y unchanged.
multiply_small:
    lda 121
    clc
    adc 111
    asl a
    tax
    cpx #512
    bcs :+
    lda f:$ff0000+quarter_squares0,x
    bra :++
:
    lda f:$ff0000+quarter_squares1-512,x
:
    sta 117
    lda 121
    sec
    sbc 111
    bcs :+
    eor #$ffff
    inc a
:
    asl a
    tax
    cpx #512
    bcs :+
    lda f:$ff0000+quarter_squares0,x
    bra :++
:
    lda f:$ff0000+quarter_squares1-512,x
:
    sta 119
    lda 117
    sec
    sbc 119
    sta 117
    stz 119
    stz 111
    ldx #0
    rtl
.segment "ROM_QUARTER_SQUARES0"
quarter_squares0:
    .repeat 256, n
        .word n*n/4
    .endrepeat
.segment "ROM_QUARTER_SQUARES1"
quarter_squares1:
    .repeat 255, n
        .word (n+256)*(n+256)/4
    .endrepeat
