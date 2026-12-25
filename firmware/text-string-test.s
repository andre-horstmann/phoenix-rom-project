; Compare all public string forms with independent DrawChar sequencing.
; Full SHR images, ROM font, spacing, clipping, inverse/ForeCopy and faces.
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
    pea $a0
    pea $4501
    call $0204
    pea $7000
    pld
    pea 0
    pea $7400
    call $1804
    pea 0
    pea $7400
    call $1b04
    call $9104
    call $9004
    pea 0
    pea font_info
    call $d804
    lda font_info+8
    pha
    lda font_info+6
    pha
    call $9404
    pea 0
    pea loc
    call $1d04
    pea 0
    pea bounds
    call $1f04
    pea 0
    pea 0
    call $c704
    pla
    sta 8
    pla
    sta 10
    lda 10
    pha
    lda 8
    pha
    pea 0
    pea clip
    call $6c04
    pea 0
    pea 0
    call $c904
    pla
    sta 8
    pla
    sta 10
    lda 10
    pha
    lda 8
    pha
    pea 0
    pea clip
    call $6c04
    stz 0
next_case:
    lda 0
    clc
    adc #10000
    sta f:$000360
    lda 0
    and #3
    asl a
    tax
    lda modes,x
    pha
    call $9c04
    lda 0
    lsr a
    lsr a
    and #3
    asl a
    tax
    lda faces,x
    pha
    call $9a04
    lda 0
    lsr a
    lsr a
    lsr a
    lsr a
    and #1
    pha
    call $9804
    lda 0
    .repeat 6
        lsr a
    .endrepeat
    and #3
    pha
    call $a004
    lda 0
    lsr a
    lsr a
    lsr a
    lsr a
    and #3
    pha
    call $a204
    lda #$9000
    sta f:$007484
    lda #1
    sta f:$007486
    lda 0
    and #1
    sta f:$00748a
    stz 2
render:
    ldx #31998
@reset:
    txa
    eor #$5a5a
    sta f:$e12000,x
    dex
    dex
    bpl @reset
    lda 0
    bit #32
    bne @clipped
    pea 20
    pea 10
    bra @move
@clipped:
    pea 8
    pea $fffd
@move:
    call $3a04
    lda 2
    bne strings
    stz 4
    stz 6
characters:
    ldx 4
    lda text,x
    and #$ff
    pha
    call $a404
    ldx 4
    lda text,x
    and #$ff
    cmp #$20
    bne @next
    lda 6
    clc
    adc #$9000
    sta 6
    bcc @next
    lda f:$007442
    inc a
    sta f:$007442
@next:
    inc 4
    lda 4
    cmp #text_end-text
    bcc characters
    lda f:$007442
    sta 12
    ldx #31998
@save:
    lda f:$e12000,x
    sta f:$032000,x
    dex
    dex
    bpl @save
    inc 2
    jmp render
strings:
    tsc
    sta 14
    lda 0
    and #3
    beq @pascal
    cmp #1
    beq @c
    pea 0
    pea text
    pea text_end-text
    call $a704
    bra @compare
@c:
    pea 0
    pea text
    call $a604
    bra @compare
@pascal:
    pea 0
    pea pascal
    call $a504
@compare:
    tsc
    cmp 14
    jne failed
    tdc
    cmp #$7000
    jne failed
    lda f:$007442
    cmp 12
    jne failed
    ldx #31998
@pixels:
    lda f:$e12000,x
    cmp f:$032000,x
    jne failed
    dex
    dex
    bpl @pixels
    inc 0
    lda 0
    cmp #256
    jcc next_case
    lda #$a5
    sta f:$000300
halt: bra halt
failed:
    sta f:$000362
    lda #$ff
    sta f:$000300
    bra halt
modes: .word 0,4,$8000,$8004
faces: .word 0,1,8,9
loc: .word $80
    .dword $e12000
    .word 160,0,0,200,640
bounds: .word 0,0,200,640
clip: .word 4,8,34,640
font_info: .res 16,0
pascal: .byte text_end-text
text: .byte "Wi M  by Name  Aa?"
    .repeat 95, glyph
        .byte 32+glyph
    .endrepeat
text_end: .byte 0
