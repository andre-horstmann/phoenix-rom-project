; Deterministic public QD workload, independent font and pixel assertions.
.setcpu "65816"
.macpack longbranch
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
.endmacro
.macro phase n,count
    sep #$20
.a8
    lda #n
    sta f:$0204fe
    rep #$20
.a16
    lda #count
    sta f:$020700
.endmacro
start:
    rep #$30
    sei
    cld
    pea 2
    pea $1000
    call $1804
    pea 2
    pea locinfo
    call $1d04
    pea 2
    pea bounds
    call $1f04
    call $9004
    call $3604
    pea 0
    call $3704
    ; A real MM handle keeps the font API identical for both ROMs.
    pea 0
    pea 0
    pea 0
    pea font_end-font
    pea $4501
    pea $8018
    pea 0
    pea 0
    call $0902
    pla
    sta f:$020704
    pla
    sta f:$020706
    pea 2
    pea font
    lda f:$020706
    pha
    lda f:$020704
    pha
    pea 0
    pea font_end-font
    call $2802
    lda f:$020706
    pha
    lda f:$020704
    pha
    call $9404
    pea 0
    call $9a04
    pea 0
    call $9c04
    pea 0
    call $a004
    pea 3
    call $a204
    phase 1,16
@fills:
    pea 2
    pea bounds
    call $5404
    lda f:$020700
    dec a
    sta f:$020700
    bne @fills
    ldx #510
@verify_fill:
    lda f:$022000,x
    jne failed_pixels
    lda #$ffff
    sta f:$022000,x
    dex
    dex
    bpl @verify_fill
    phase 2,16
@frames:
    pea 2
    pea bounds
    call $5304
    lda f:$020700
    dec a
    sta f:$020700
    bne @frames
    ldx #0
@verify_frame:
    lda #0
    cpx #16
    bcc @compare
    cpx #496
    bcs @compare
    txa
    and #15
    beq @left
    cmp #14
    beq @right
    lda #$ffff
    bra @compare
@left:
    lda #$ff3f
    bra @compare
@right:
    lda #$fcff
@compare:
    cmp f:$022000,x
    jne failed_pixels
    inx
    inx
    cpx #512
    bcc @verify_frame
    lda #$ffff
    ldx #510
@clear_text:
    sta f:$022000,x
    dex
    dex
    bpl @clear_text
    phase 3,64
@text:
    pea 1
    pea 3
    call $3a04
    pea 65
    call $a404
    lda f:$020700
    dec a
    sta f:$020700
    bne @text
    sep #$20
.a8
    lda #4
    sta f:$0204fe
    lda #$a5
    sta f:$0204ff
halt: bra halt
.a16
failed_pixels:
    lda #$ffff
failed:
    sta f:$0204fc
    sep #$20
.a8
    lda #$ff
    sta f:$0204ff
    bra halt
.a16
locinfo:
    .word $80
    .dword $022000
    .word 16,0,0,32,64
bounds: .word 0,0,32,64
font:
    .word 6,0,0,3,$0101,3
    .word 0,65,65,3,0,0,3,3
font_ow:
    .word (font_widths-font_ow)/2
    .word 3,0,0,1
    .byte $fc,0,$fc,0,$fc,0
    .word 0,3,6
font_widths: .word 3,3,$ffff
font_end:
