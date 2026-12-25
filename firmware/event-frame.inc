; Native service frame with 32 locals. Incoming WAP is retained at local 31.
.macro event_enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #30
    tcs
    tcd
    lda 31
    sta 1
    stz 3
.endmacro
.macro event_finish bytes
    sta 31
    sep #$20
.a8
    lda 42,s
    sta 42+bytes,s
    rep #$20
.a16
    lda 40,s
    sta 40+bytes,s
    sep #$20
.a8
    lda 39,s
    and #$fe
    sta 39+bytes,s
    rep #$20
.a16
    lda 31
    beq :+
    sep #$20
.a8
    lda 39+bytes,s
    ora #1
    sta 39+bytes,s
    rep #$20
.a16
:
    lda 33,s
    tay
    lda 35,s
    tax
    lda 37,s
    tcd
    lda 31,s
    sta 37+bytes,s
    tsc
    clc
    adc #36+bytes
    tcs
    pla
    plp
    rtl
.endmacro
