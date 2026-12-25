; Placement against independent intervals, main/aux shadow aliases and floors.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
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
    ldx #$0102
    jsl $e10000
    good
    lda #600
    sta 4
@warm:
    pea 0
    pea 0
    pea 0
    pea 0
    pea $6200
    pea 0
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    good
    pla
    pla
    dec 4
    bne @warm
    pea $6200
    ldx #$1102
    jsl $e10000
    good
    stz 0
    stz 30
    tsc
    sta 26
@case:
    lda 0
    clc
    adc #12000
    sta f:$000360
    ldx 0
    lda cases,x
    sta 2
    ldy #0
    lda (2),y
    sta 10
    iny
    iny
    lda (2),y
    sta 12
    iny
    iny
    lda (2),y
    sta 14
    iny
    iny
    lda (2),y
    sta 16
    iny
    iny
    lda (2),y
    sta 18
    iny
    iny
    lda (2),y
    sta 4
    lda 2
    clc
    adc #12
    sta 6
    lda 4
    beq @request
@reserve:
    pea 0
    pea 0
    pea 0
    ldy #4
    lda (6),y
    pha
    pea $6100
    pea $c003
    ldy #0
    lda (6),y
    pha
    iny
    iny
    lda (6),y
    pha
    ldx #$0902
    jsl $e10000
    good
    pla
    pla
    lda 6
    clc
    adc #6
    sta 6
    dec 4
    bne @reserve
@request:
    pea 0
    pea 0
    pea 0
    lda 14
    pha
    pea $6100
    lda 12
    pha
    lda 10
    pha
    pea 0
    ldx #$0902
    jsl $e10000
    sta 28
    php
    sep #$20
.a8
    pla
    and #1
    sta 30
    rep #$20
.a16
    lda 28
    cmp 18
    jne failed
    cmp #1
    lda #0
    rol a
    cmp 30
    jne failed
    pla
    sta 22
    pla
    sta 24
    lda 18
    bne @error_result
    lda [22]
    cmp 16
    jne failed
    ldy #2
    lda [22],y
    cmp 10
    jne failed
    bra @release
@error_result:
    lda 22
    ora 24
    jne failed
@release:
    pea $6100
    ldx #$1102
    jsl $e10000
    good
    tsc
    cmp 26
    jne failed
    tdc
    cmp #$7000
    jne failed
    inc 0
    inc 0
    lda 0
    cmp #cases_end-cases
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
.include "alloc-low-proof-fixtures.inc"
