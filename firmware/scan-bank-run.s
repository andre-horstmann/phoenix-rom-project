; Read-only bank search inside a proved contiguous issued master range.
.setcpu "65816"
.macpack longbranch
.export scan_bank_run
.segment "ROM_BANK_SCAN"
.a16
.i16
scan_bank_run:
    pha
    sep #$20
.a8
    bra scan_blocks
scan_tail:
    cmp a:$0002,x
    beq scan_found
    dey
    beq scan_none
    rep #$20
.a16
    txa
    clc
    adc #32
    tax
    sep #$20
.a8
    lda 1,s
    bra scan_tail
scan_none:
    rep #$20
.a16
    pla
    clc
    rtl
scan_found:
    rep #$20
.a16
    pla
    sec
    rtl
found_0:
    rep #$20
.a16
    pla
    sec
    rtl
found_1:
    rep #$20
.a16
    txa
    clc
    adc #32
    tax
    tya
    sec
    sbc #1
    tay
    pla
    sec
    rtl
found_2:
    rep #$20
.a16
    txa
    clc
    adc #64
    tax
    tya
    sec
    sbc #2
    tay
    pla
    sec
    rtl
found_3:
    rep #$20
.a16
    txa
    clc
    adc #96
    tax
    tya
    sec
    sbc #3
    tay
    pla
    sec
    rtl
scan_blocks:
.a8
    cpy #9
    bcc scan_tail
    cmp a:$0002,x
    beq found_0
    cmp a:$0022,x
    beq found_1
    cmp a:$0042,x
    beq found_2
    cmp a:$0062,x
    beq found_3
    cmp a:$0082,x
    beq found_4
    cmp a:$00a2,x
    beq found_5
    cmp a:$00c2,x
    beq found_6
    cmp a:$00e2,x
    beq found_7
    rep #$20
.a16
    txa
    clc
    adc #256
    tax
    tya
    sec
    sbc #8
    tay
    sep #$20
.a8
    lda 1,s
    bra scan_blocks
found_4:
    rep #$20
.a16
    txa
    clc
    adc #128
    tax
    tya
    sec
    sbc #4
    tay
    pla
    sec
    rtl
found_5:
    rep #$20
.a16
    txa
    clc
    adc #160
    tax
    tya
    sec
    sbc #5
    tay
    pla
    sec
    rtl
found_6:
    rep #$20
.a16
    txa
    clc
    adc #192
    tax
    tya
    sec
    sbc #6
    tay
    pla
    sec
    rtl
found_7:
    rep #$20
.a16
    txa
    clc
    adc #224
    tax
    tya
    sec
    sbc #7
    tay
    pla
    sec
    rtl
