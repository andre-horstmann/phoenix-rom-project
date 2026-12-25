; Compare the full last 128 bytes with an independent pre-copy pixel oracle.
; A separate next-bank guard catches writes beyond the last destination byte.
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
    pea $80
    pea 160
    pea $4501
    call $0204
    pea 0
    pea $6800
    call $1804
    pea 0
    pea $6800
    call $1b04
    pea $7000
    pld
    stz 0
@case:
    lda 0
    clc
    adc #2400
    sta f:$000360
    ldx 0
    lda cases,x
    sta location
    sta source
    lda cases+2,x
    sta source+2
    lda cases+4,x
    sta source+4
    lda cases+6,x
    sta location+2
    lda cases+8,x
    sta 2
    lda cases+10,x
    sta 4
    lda cases+12,x
    sta 8
    stz 10
    lda #16
    ldy #$80
    cpy location
    beq :+
    lda #8
:
    sta bounds+6
    sta source+14
    pea 0
    pea location
    call $1d04
    pea 0
    pea bounds
    call $1f04
    pea 0
    pea bounds
    call $2604
    ldx #126
@seed:
    lda initial3,x
    sta f:$03ff80,x
    lda initial4,x
    sta f:$04ff80,x
    dex
    dex
    bpl @seed
    ldx #14
    lda #$a55a
@guard:
    sta f:$050000,x
    dex
    dex
    bpl @guard
    tsc
    sta 6
    pea 0
    pea source
    pea 0
    pea bounds
    lda 2
    pha
    pea 0
    lda 4
    pha
    call $d604
    tsc
    cmp 6
    jne failed
    tdc
    cmp #$7000
    jne failed
    ldy #0
@compare:
    tyx
    lda [8],y
    cmp f:$04ff80,x
    jne failed
    iny
    iny
    cpy #128
    bcc @compare
    ldx #14
@check_guard:
    lda f:$050000,x
    cmp #$a55a
    jne failed
    dex
    dex
    bpl @check_guard
    lda 0
    clc
    adc #14
    sta 0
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
halt: bra halt
.a16
location: .word $80,$ffe0,4,4
bounds: .word 0,0,8,16
source: .word $80,$ffd0,3,4,0,0,8,16
.include "copy-bank-end-fixtures.inc"
