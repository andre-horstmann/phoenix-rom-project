; Constant-pattern 320-mode pen masks, full byte edges, proved RAM extent.
.setcpu "65816"
.macpack longbranch
.import packed_pen320
.export masked_fill320
.segment "ROM_MASKED_FILL320"
.a16
.i16
masked_fill320:
    lda 103
    and 105
    cmp #$ff
    bne @no
    lda 67
    cmp #4
    bcc @no
    lda 99
    clc
    adc 113
    and #3
    sta 119
    bit #1
    beq :+
    lda 75
    xba
    bra @pattern
:
    lda 75
@pattern:
    sta 69
    lda 71
    sta 59
    phb
    lda 61
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    bra @row
@no:
    clc
    rtl
@row:
    lda 55
    and #7
    clc
    adc #$6a
    tay
    lda [9],y
    and #$ff
    jeq @next
    ldx 21
    txa
    and #1
    beq :+
    lda [9],y
    and #$ff
    cmp #$80
    rol a
    and #$ff
    bra @mask
:
    lda [9],y
    and #$ff
@mask:
    asl a
    asl a
    sta 117
    .repeat 4,phase
        lda 119
        clc
        adc #phase
        and #3
        ora 117
        tax
        lda f:$fe0000+packed_pen320,x
        and #$ff
        sta 71
        eor #$ff
        sta 107+phase*2
        lda 69
        .if phase&1
            xba
        .endif
        and 71
        xba
        ora 107+phase*2
        sta 107+phase*2
    .endrepeat
    lda 67
    lsr a
    lsr a
    tay
    ldx 59
    sep #$20
.a8
@block:
    .repeat 4,phase
        lda a:$0000,x
        and 107+phase*2
        ora 108+phase*2
        sta a:$0000,x
        inx
    .endrepeat
    dey
    bne @block
    lda 67
    and #3
    tay
    beq @written
    .repeat 3,phase
        lda a:$0000,x
        and 107+phase*2
        ora 108+phase*2
        sta a:$0000,x
        inx
        dey
        beq @written
    .endrepeat
@written:
    rep #$20
.a16
@next:
    lda 59
    clc
    adc 17
    sta 59
    inc 55
    dec 65
    jne @row
    plb
    lda 31
    sta 55
    lda #0
    sec
    rtl
