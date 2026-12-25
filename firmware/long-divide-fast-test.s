; Public LongDivide ABI checked against 512 frozen independent vectors.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
start:
    clc
    xce
    rep #$30
    sei
    cld
    phk
    plb
    lda #$5fff
    tcs
    pea $7000
    pld
    stz 0
    stz 6
@case:
    tsc
    sta 2
    ldx 0
    pea 0
    pea 0
    pea 0
    pea 0
    lda vectors+2,x
    pha
    lda vectors,x
    pha
    lda vectors+6,x
    pha
    lda vectors+4,x
    pha
    ldx #$0d0b
    jsl $e10000
    sta 4
    php
    sep #$20
.a8
    pla
    and #1
    sta 6
    rep #$20
.a16
    cpx #$0d0b
    jne failed
    ldx 0
    lda 4
    cmp vectors+16,x
    jne failed
    cmp #1
    lda #0
    rol a
    and #$ff
    cmp 6
    jne failed
    pla
    cmp vectors+8,x
    jne failed
    pla
    cmp vectors+10,x
    jne failed
    pla
    cmp vectors+12,x
    jne failed
    pla
    cmp vectors+14,x
    jne failed
    tsc
    cmp 2
    jne failed
    tdc
    cmp #$7000
    jne failed
    lda 0
    clc
    adc #18
    sta 0
    cmp #vectors_end-vectors
    jcc @case
    sep #$20
.a8
    lda #$a5
    sta f:$000300
passed: bra passed
.a16
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
stopped: bra stopped
.include "long-divide-fast-fixtures.inc"
