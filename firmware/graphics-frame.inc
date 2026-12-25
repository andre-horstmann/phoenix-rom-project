.macro draw_enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #126
    tcs
    tcd
    lda 127
    sta 125
.endmacro
.macro draw_finish bytes
    sta 127
    .if bytes
    sep #$20
.a8
    lda 138,s
    sta 138+bytes,s
    rep #$20
.a16
    lda 136,s
    sta 136+bytes,s
    .endif
    sep #$20
.a8
    lda 135,s
    and #$fe
    sta 135+bytes,s
    rep #$20
.a16
    lda 127
    beq :+
    sep #$20
.a8
    lda 135+bytes,s
    ora #1
    sta 135+bytes,s
    rep #$20
.a16
:
    lda 129,s
    tay
    lda 131,s
    tax
    lda 133,s
    tcd
    lda 127,s
    sta 133+bytes,s
    tsc
    clc
    adc #132+bytes
    tcs
    pla
    plp
    rtl
.endmacro
; Signed clipping against the port rectangle and pixel-image bounds.
.macro clip_edge source, dest, lower
    ldy #source
    lda dest
    sec
    sbc [9],y
    bvc :+
    eor #$8000
:
    .if lower
        bpl :+
    .else
        bmi :+
    .endif
    lda [9],y
    sta dest
:
.endmacro
