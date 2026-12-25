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
    pea $7000
    pld
    tsc
    sta saved_s
    pea $6000
    ldx #$020a
    jsl $e10000
    jcs failed
    stz index
    stz mode
next:
    ldx index
    txa
    clc
    adc #4000
    sta f:$000360
    stz $6000
    lda #$5aa5
    sta before_src
    sta after_src
    sta before_dst
    sta after_dst
    ldx index
    ldy #0
@copy2:
    lda numeric_cases+8,x
    sta source,y
    lda numeric_cases+18,x
    sta dest,y
    inx
    inx
    iny
    iny
    cpy #10
    bcc @copy2
    lda #source
    sta 10
    stz 12
    lda #dest
    sta 14
    stz 16
    lda mode
    beq @pointers
    ldx #8
@banks:
    lda source,x
    sta f:$03fffc,x
    lda dest,x
    sta f:$04fffc,x
    dex
    dex
    bpl @banks
    lda #$fffc
    sta 10
    sta 14
    lda #3
    sta 12
    inc a
    sta 16
@pointers:
    ldx index
    lda numeric_cases+2,x
    bit #$100
    beq :+
    lda 14
    sta 10
    lda 16
    sta 12
:
    lda numeric_cases+2,x
    and #$ff
    cmp #1
    beq @unary
    lda 12
    pha
    lda 10
    pha
@unary:
    lda 16
    pha
    lda 14
    pha
    lda numeric_cases,x
    pha
    ldy #$a500
    ldx #$090a
    jsl $e10000
    sta returned_a
    stx returned_x
    sty returned_y
    php
    sep #$20
.a8
    pla
    sta returned_p
    rep #$20
.a16
    lda returned_a
    jne failed
    tsc
    cmp saved_s
    jne failed
    tdc
    cmp #$7000
    jne failed
    lda returned_p
    and #1
    jne failed
    ldx index
    lda numeric_cases+2,x
    and #$ff
    cmp #2
    bne @result
    lda returned_x
    and #$ff
    cmp numeric_cases+6,x
    jne failed
    lda numeric_cases+6,x
    cmp #2
    bne :+
    lda #0
:
    sta 20
    lda returned_y
    and #$ff
    cmp 20
    jne failed
    lda numeric_cases+6,x
    and #$c2
    sta 20
    lda returned_p
    and #$c2
    cmp 20
    jne failed
@result:
    ldy #0
@word:
    lda [14],y
    cmp numeric_cases+28,x
    jne failed
    inx
    inx
    iny
    iny
    cpy #10
    bcc @word
    ldx index
    lda $6000
    cmp numeric_cases+4,x
    jne failed
    lda before_src
    cmp #$5aa5
    jne failed
    cmp after_src
    jne failed
    cmp before_dst
    jne failed
    cmp after_dst
    jne failed
    lda index
    clc
    adc #38
    sta index
    cmp #numeric_cases_end-numeric_cases
    jcc next
    inc mode
    lda mode
    cmp #2
    bcs done
    stz index
    jmp next
done:
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@stop: bra @stop
.a16
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$5a
    sta f:$000300
@halt: bra @halt
.a16
saved_s: .word 0
index: .word 0
mode: .word 0
returned_a: .word 0
returned_x: .word 0
returned_y: .word 0
returned_p: .word 0
before_src: .word 0
source: .res 10
after_src: .word 0
before_dst: .word 0
dest: .res 10
after_dst: .word 0
.include "fp816-fixtures.inc"
