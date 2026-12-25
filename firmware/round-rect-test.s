; Public round-rectangle calls against independent complete pixel images.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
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
    pea $6000
    pea $0080
    pea $00a0
    pea $4501
    call $0204
    pea 0
    pea 0
    pea 0
    pea 128
    pea $4501
    pea $c013
    pea 3
    pea $8000
    call $0902
    pla
    pla
    pea $7000
    pld
    pea 0
    pea 0
    call $6704
    pla
    sta 8
    pla
    sta 10
    stz 0
    tsc
    sta 2
next_case:
    lda 0
    clc
    adc #8000
    sta f:$000360
    ldx 0
    lda cases,x
    sta loc
    lda cases+2,x
    sta loc+8
    sta area
    clc
    adc #16
    sta loc+12
    sta area+4
    lda cases+4,x
    sta loc+10
    sta area+2
    sta 6
    lda cases,x
    beq :+
    lda #32
    bra @width
:
    lda #16
@width:
    clc
    adc 6
    sta loc+14
    sta area+6
    pea 0
    pea loc
    call $1d04
    pea 0
    pea area
    call $1f04
    lda 10
    pha
    lda 8
    pha
    pea 0
    pea area
    call $6c04
    lda 10
    pha
    lda 8
    pha
    call $c804
    pea 0
    pea pattern
    call $3004
    pea 0
    pea back
    call $3404
    ldx 0
    lda cases+16,x
    pha
    lda cases+18,x
    pha
    call $2c04
    ldx 0
    lda cases+14,x
    pha
    call $2e04
    ldy #126
@reset:
    lda initial,y
    tyx
    sta f:$038000,x
    dey
    dey
    bpl @reset
    ldx 0
    pea 0
    lda cases+6,x
    pha
    lda cases+8,x
    pha
    lda cases+10,x
    pha
    lda cases+12,x
    cmp #$6104
    bne :+
    pea 0
    pea pattern
:
    lda cases+12,x
    tax
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    tdc
    cmp #$7000
    jne failed
    tsc
    cmp 2
    jne failed
    ldx 0
    lda cases+20,x
    sta 4
    ldy #126
@pixels:
    tyx
    lda f:$038000,x
    cmp (4),y
    jne failed
    dey
    dey
    bpl @pixels
    lda 0
    clc
    adc #22
    sta 0
    cmp #cases_end-cases
    jcc next_case
    lda #$a5
    sta f:$000300
@done:
    bra @done
failed:
    lda #$ff
    sta f:$000300
@failed:
    bra @failed
loc: .word $80,$8000,3,8,0,0,16,32
area: .word 0,0,16,32
.ifdef CIRCLE_ROUND_TEST
.include "circle-round-rect-fixtures.inc"
.elseif .defined(SMALL_ROUND_TEST)
.include "small-round-rect-fixtures.inc"
.else
.include "round-rect-fixtures.inc"
.endif
