.macro finish_call bytes
    sta 1,s
    sep #$20
.a8
    lda 22,s
    sta 22+bytes,s           ; Copy high-to-low: two-byte args overlap the RTL.
    rep #$20
.a16
    lda 20,s
    sta 20+bytes,s
    sep #$20
.a8
    lda 19,s
    and #$fe
    sta 19+bytes,s
    rep #$20
.a16
    lda 1,s
    beq :+
    sep #$20
.a8
    lda 19+bytes,s
    ora #1
    sta 19+bytes,s
    rep #$20
.a16
:
    lda 13,s
    tay
    lda 15,s
    tax
    lda 17,s
    tcd
    lda 1,s
    sta 17+bytes,s
    tsc
    clc
    adc #16+bytes
    tcs
    pla
    plp
    rtl
.endmacro
