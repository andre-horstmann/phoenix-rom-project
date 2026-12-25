; Contained ordinary-RAM BlockMove. No generated code or mapping changes.
.setcpu "65816"
.macpack longbranch
.export block_move_fast
.segment "ROM_BLOCK_MOVE_FAST"
.a16
.i16
block_move_fast:
    lda 11
    jne bm_no
    lda 9
    cmp #32
    jcc bm_no
    lda 3
    cmp #$80
    jcs bm_no
    cmp #2
    bcs bm_source_ready
    ; Low-bank sources retain the original indirect-long read mapping.
    ; The destination stays in distinct ordinary fast RAM, so neither
    ; main/aux mapping nor video-shadow aliases can create an overlap.
    sep #$20
.a8
    lda f:$e0c068
    and #$b0
    sta 11
    lda f:$e0c018
    and #$80
    ora 11
    rep #$20
.a16
    and #$ff
    jne bm_low_decline
    lda 1
    cmp #$0800
    jcc bm_no
    lda 9
    dec a
    clc
    adc 1
    jcs bm_no
    cmp #$c000
    jcs bm_no
bm_source_ready:
    stz 11
    lda 7
    cmp #2
    jcc bm_no
    cmp #$80
    jcs bm_no
    lda 9
    dec a
    clc
    adc 1
    jcs bm_no
    lda 9
    dec a
    clc
    adc 5
    jcs bm_no
    lda 7
    cmp 3
    bne bm_forward
    lda 5
    cmp 1
    bcc bm_forward
    jeq bm_yes
    sec
    sbc 1
    cmp 9
    jcc bm_backward
bm_forward:
    phb
    lda 7
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    ldx 5
    ldy #0
@block:
    lda 9
    cmp #16
    bcc @words
    sec
    sbc #16
    sta 9
    .repeat 8,word
        lda [1],y
        sta a:$0000+word*2,x
        iny
        iny
    .endrepeat
    txa
    clc
    adc #16
    tax
    bra @block
@words:
    lda 9
    cmp #2
    bcc @tail
    dec 9
    dec 9
    lda [1],y
    sta a:$0000,x
    iny
    iny
    inx
    inx
    bra @words
@tail:
    lda 9
    beq @done
    sep #$20
.a8
    lda [1],y
    sta a:$0000,x
    rep #$20
.a16
@done:
    plb
bm_yes:
    lda #0
    sec
    rtl
bm_no:
    clc
    rtl
bm_backward:
    phb
    lda 7
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    lda 9
    dec a
    tay
    clc
    adc 5
    tax
    lda 9
    bit #1
    beq @pair_start
    sep #$20
.a8
    lda [1],y
    sta a:$0000,x
    rep #$20
.a16
    dey
    dex
    dec 9
@pair_start:
    dey
    dex
@block:
    lda 9
    cmp #16
    bcc @words
    sec
    sbc #16
    sta 9
    .repeat 8
        lda [1],y
        sta a:$0000,x
        dey
        dey
        dex
        dex
    .endrepeat
    bra @block
@words:
    lda 9
    beq @done
    dec 9
    dec 9
    lda [1],y
    sta a:$0000,x
    dey
    dey
    dex
    dex
    bra @words
@done:
    plb
    lda #0
    sec
    rtl

bm_low_decline:
    stz 11
    clc
    rtl
