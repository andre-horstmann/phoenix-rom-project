.setcpu "65816"
.macpack longbranch
.export test_decimal_conversion
.import failed
.segment "CODE"
.a16
.i16
test_decimal_conversion:
    tsc
    sta decimal_stack
    stz decimal_index
@case:
    lda #$aaaa
    sta f:$027000
    sta f:$027002
    sta f:$027004
    sta f:$027006
    ldx decimal_index
    lda decimal_vectors,x
    pha
    pea 2
    pea $7000
    lda decimal_vectors+2,x
    pha
    lda decimal_vectors+4,x
    pha
    ldx #$260b
    jsl $e10000
    sta decimal_error
    php
    sep #$20
.a8
    pla
    and #1
    sta decimal_carry
    rep #$20
.a16
    ldx decimal_index
    lda decimal_error
    cmp decimal_vectors+6,x
    jne failed
    cmp #1
    lda #0
    rol a
    cmp decimal_carry
    jne failed
    lda f:$027000
    cmp decimal_vectors+8,x
    jne failed
    lda f:$027002
    cmp decimal_vectors+10,x
    jne failed
    lda f:$027004
    cmp decimal_vectors+12,x
    jne failed
    lda f:$027006
    cmp decimal_vectors+14,x
    jne failed
    tsc
    cmp decimal_stack
    jne failed
    txa
    clc
    adc #16
    sta decimal_index
    cmp #decimal_end-decimal_vectors
    jcc @case
    ; Long output pointer crosses a bank while D/DB and input flags differ.
    lda #$aaaa
    sta f:$02fffc
    sta f:$02fffe
    sta f:$030000
    sta f:$030002
    pea 123
    pea 2
    pea $fffd
    pea 5
    pea 0
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    cli
    ldx #$260b
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    php
    sep #$20
.a8
    pla
    and #$0c
    jne failed
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    rep #$20
.a16
    sei
    tdc
    cmp #$240
    jne failed
    lda #0
    tcd
    lda f:$02fffc
    cmp #$20aa
    jne failed
    lda f:$02fffe
    cmp #$3120
    jne failed
    lda f:$030000
    cmp #$3332
    jne failed
    lda f:$030002
    cmp #$aaaa
    jne failed
    tsc
    cmp decimal_stack
    jne failed
    rts
decimal_stack: .word 0
decimal_index: .word 0
decimal_error: .word 0
decimal_carry: .word 0
; Expected bytes/status checked with Apple ROM 01 after System 6.0.1 boot.
decimal_vectors:
    .word $0000, 5, $0000, $0000
    .byte $20,$20,$20,$20,$30,$aa,$aa,$aa
    .word $0001, 5, $0000, $0000
    .byte $20,$20,$20,$20,$31,$aa,$aa,$aa
    .word $ffff, 5, $0000, $0000
    .byte $36,$35,$35,$33,$35,$aa,$aa,$aa
    .word $ffff, 6, $0001, $0000
    .byte $20,$20,$20,$20,$2d,$31,$aa,$aa
    .word $8000, 6, $0001, $0000
    .byte $2d,$33,$32,$37,$36,$38,$aa,$aa
    .word $7fff, 5, $0001, $0000
    .byte $33,$32,$37,$36,$37,$aa,$aa,$aa
    .word $3039, 4, $0000, $0b04
    .byte $32,$33,$34,$35,$aa,$aa,$aa,$aa
    .word $0000, 0, $0000, $0b04
    .byte $aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $0000, 1, $0000, $0000
    .byte $30,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $ffff, 1, $0001, $0b04
    .byte $31,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $ffff, 2, $0001, $0000
    .byte $2d,$31,$aa,$aa,$aa,$aa,$aa,$aa
    .word $8000, 5, $0001, $0b04
    .byte $33,$32,$37,$36,$38,$aa,$aa,$aa
    .word $007b, 8, $0000, $0000
    .byte $20,$20,$20,$20,$20,$31,$32,$33
    .word $8000, 5, $0000, $0000
    .byte $33,$32,$37,$36,$38,$aa,$aa,$aa
    .word $000a, 1, $0000, $0b04
    .byte $30,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $ffff, 8, $ffff, $0000
    .byte $20,$20,$20,$20,$20,$20,$2d,$31
decimal_end:
