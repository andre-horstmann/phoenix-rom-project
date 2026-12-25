.setcpu "65816"
.macpack longbranch
.export test_integer_math
.import failed
.segment "CODE"
.a16
.i16
test_integer_math:
    tsc
    sta math_stack
    ; Stateless IMBootInit preserves the native caller context and stack.
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    ldy #$5678
    sei
    sed
    sec
    ldx #$010b
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    cpx #$010b
    jne failed
    cpy #0                    ; Dispatcher supplies the Integer Math WAP high word.
    jne failed
    php
    sep #$20
.a8
    pla
    and #$0c
    cmp #$04                  ; Toolbox dispatch clears decimal mode.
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
    cld
    tdc
    cmp #$90
    jne failed
    lda #0
    tcd
    tsc
    cmp math_stack
    jne failed
    stz math_index
@divide:
    ldx math_index
    pea 0
    pea 0
    pea 0
    pea 0
    lda divide_vectors+2,x
    pha
    lda divide_vectors,x
    pha
    lda divide_vectors+6,x
    pha
    lda divide_vectors+4,x
    pha
    ldx #$0d0b
    jsl $e10000
    sta math_error
    php
    sep #$20
.a8
    pla
    and #1
    sta math_carry
    rep #$20
.a16
    cpx #$0d0b
    jne failed
    ldx math_index
    lda math_error
    cmp divide_vectors+16,x
    jne failed
    cmp #1
    lda #0
    rol a
    and #$ff
    cmp math_carry
    jne failed
    pla
    cmp divide_vectors+8,x
    jne failed
    pla
    cmp divide_vectors+10,x
    jne failed
    pla
    cmp divide_vectors+12,x
    jne failed
    pla
    cmp divide_vectors+14,x
    jne failed
    tsc
    cmp math_stack
    jne failed
    txa
    clc
    adc #18
    sta math_index
    cmp #divide_vectors_end-divide_vectors
    jcc @divide
    stz math_index
@multiply:
    ldx math_index
    pea 0
    pea 0
    lda multiply_vectors,x
    pha
    lda multiply_vectors+2,x
    pha
    ldx #$090b
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    cpx #$090b
    jne failed
    ldx math_index
    pla
    cmp multiply_vectors+4,x
    jne failed
    pla
    cmp multiply_vectors+6,x
    jne failed
    tsc
    cmp math_stack
    jne failed
    txa
    clc
    adc #8
    sta math_index
    cmp #multiply_vectors_end-multiply_vectors
    jcc @multiply
    ; Nonzero D/DB, decimal input and IRQs enabled: private scratch is per-call.
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    pea 0
    pea 0
    pea 0
    pea 0
    pea $ffff
    pea $ffff
    pea 0
    pea 3
    sed
    cli
    ldx #$0d0b
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    php
    sep #$20
.a8
    pla
    and #$0c
    jne failed                 ; IRQ mask restored and decimal cleared by dispatch.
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
    pla
    cmp #$5555
    jne failed
    pla
    cmp #$5555
    jne failed
    pla
    jne failed
    pla
    jne failed
    tsc
    cmp math_stack
    jne failed
    rts
math_stack: .word 0
math_index: .word 0
math_error: .word 0
math_carry: .word 0
; Frozen results generated with Python's integer //, %, and * operators.
divide_vectors:
    .dword $00000000, $00000001, $00000000, $00000000
    .word $0000
    .dword $00000001, $00000001, $00000001, $00000000
    .word $0000
    .dword $00000007, $00000003, $00000002, $00000001
    .word $0000
    .dword $ffffffff, $00000002, $7fffffff, $00000001
    .word $0000
    .dword $80000000, $00000003, $2aaaaaaa, $00000002
    .word $0000
    .dword $80000000, $ffffffff, $00000000, $80000000
    .word $0000
    .dword $ffffffff, $80000000, $00000001, $7fffffff
    .word $0000
    .dword $ffffffff, $ffffffff, $00000001, $00000000
    .word $0000
    .dword $76543210, $00012345, $00006800, $00002a10
    .word $0000
    .dword $00010000, $00000100, $00000100, $00000000
    .word $0000
    .dword $00000000, $00000000, $00000000, $00000000
    .word $0b01
    .dword $12345678, $00000000, $12345678, $00000000
    .word $0b01
    .dword $ffffffff, $00000000, $ffffffff, $00000000
    .word $0b01
    .dword $80000000, $00000000, $80000000, $00000000
    .word $0b01
    .dword $80000000, $00000001, $80000000, $00000000
    .word $0000
    .dword $12345678, $00010001, $00001234, $00004444
    .word $0000
    .dword $ffffffff, $80000001, $00000001, $7ffffffe
    .word $0000
    .dword $fffffffe, $7fffffff, $00000002, $00000000
    .word $0000
    .dword $80000001, $80000000, $00000001, $00000001
    .word $0000
    .dword $fffffff0, $ffffffef, $00000001, $00000001
    .word $0000
    .dword $69ea9b5a, $64bbb86b, $00000001, $052ee2ef
    .word $0000
    .dword $adda9bc6, $eb8b6fd7, $00000000, $adda9bc6
    .word $0000
    .dword $a21347f4, $db132f00, $00000000, $a21347f4
    .word $0000
    .dword $67465c3f, $6b5f0a9d, $00000000, $67465c3f
    .word $0000
    .dword $03a1efb6, $d99ca186, $00000000, $03a1efb6
    .word $0000
    .dword $b7a9dc95, $ee9795bf, $00000000, $b7a9dc95
    .word $0000
    .dword $b3a0a4aa, $828142d9, $00000001, $311f61d1
    .word $0000
    .dword $3ed8a157, $f4003470, $00000000, $3ed8a157
    .word $0000
    .dword $29563996, $27af7f96, $00000001, $01a6ba00
    .word $0000
    .dword $84713c77, $1f4a9ab0, $00000004, $0746d1b7
    .word $0000
    .dword $d2ed5d89, $f9456ecd, $00000000, $d2ed5d89
    .word $0000
    .dword $1632f517, $03d47e3f, $00000005, $030c7ddc
    .word $0000
    .dword $1973d649, $f1120406, $00000000, $1973d649
    .word $0000
    .dword $9630db36, $49b45da8, $00000002, $02c81fe6
    .word $0000
    .dword $bb15ca8b, $95208b1c, $00000001, $25f53f6f
    .word $0000
    .dword $d3eaa9ae, $e0f13664, $00000000, $d3eaa9ae
    .word $0000
    .dword $f8412105, $e0e2dd2f, $00000001, $175e43d6
    .word $0000
    .dword $11e52461, $0cbbd62d, $00000001, $05294e34
    .word $0000
    .dword $4bba593d, $fc96feb8, $00000000, $4bba593d
    .word $0000
    .dword $79005dc0, $7c5675bd, $00000000, $79005dc0
    .word $0000
    .dword $868cff96, $3a7b7ea7, $00000002, $11960248
    .word $0000
    .dword $fb85245c, $9469a124, $00000001, $671b8338
    .word $0000
    .dword $47dae1ab, $17da45aa, $00000003, $004c10ad
    .word $0000
    .dword $31f9cdd6, $f66e80dc, $00000000, $31f9cdd6
    .word $0000
    .dword $8590d02b, $00008000, $00010b21, $0000502b
    .word $0000
    .dword $dad84660, $0000c475, $00011d2c, $00004144
    .word $0000
    .dword $2eaf4c38, $0000c14d, $00003dd3, $0000a0c1
    .word $0000
    .dword $8ddc1f70, $0000f758, $000092d3, $000011e8
    .word $0000
    .dword $d610509f, $0000d6a4, $0000ff4f, $0000b803
    .word $0000
    .dword $2d2f73a5, $0000680e, $00006f2a, $00004f59
    .word $0000
    .dword $d9a2db75, $00004d96, $0002ce1a, $00004639
    .word $0000
    .dword $b2d4908c, $00008e86, $00014136, $00007a48
    .word $0000
    .dword $de5609e1, $0000ac37, $00014a81, $00005c2a
    .word $0000
    .dword $642c1211, $000074f1, $0000db4a, $00001967
    .word $0000
    .dword $e2120696, $00005fcb, $00025c28, $00001ade
    .word $0000
    .dword $bc85e385, $00008a97, $00015c3c, $00002421
    .word $0000
divide_vectors_end:
multiply_vectors:
    .word $0000, $0000
    .dword $00000000
    .word $ffff, $ffff
    .dword $fffe0001
    .word $8000, $0002
    .dword $00010000
    .word $8000, $8000
    .dword $40000000
    .word $0005, $004c
    .dword $0000017c
    .word $ff00, $0100
    .dword $00ff0000
    .word $8001, $ffff
    .dword $80007fff
    .word $ffff, $8000
    .dword $7fff8000
    .word $7786, $8ea9
    .dword $429b3b76
    .word $793f, $1797
    .dword $0b2c2d29
    .word $ea05, $c45e
    .dword $b381c1d6
    .word $694b, $a727
    .dword $44bff76d
    .word $0257, $c9cd
    .dword $01d82eab
    .word $ac05, $5e77
    .dword $3f79cc53
    .word $5e37, $a9ac
    .dword $3e719bf4
    .word $266c, $0b6d
    .dword $01b6fffc
    .word $e312, $6616
    .dword $5a8caf8c
    .word $d9a7, $53ff
    .dword $4769f259
    .word $f639, $9c0f
    .dword $96192957
    .word $dc8e, $edd1
    .dword $cce385ee
    .word $5841, $3c50
    .dword $14cad050
    .word $bb29, $6bf6
    .dword $4eedfc66
    .word $c502, $f746
    .dword $be4acc8c
    .word $3d44, $fd8e
    .dword $3cae2fb8
multiply_vectors_end:
