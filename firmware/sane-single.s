; Extended80 to IEEE binary32, round to nearest/even. Finite underflow,
; overflow and signaling NaNs update the default SANE exception flags.
.setcpu "65816"
.macpack longbranch
.export fp_to_single
.segment "ROM_SANE_SINGLE"
.a16
.i16
fp_to_single:
    ldy #6
@load:
    tyx
    lda [5],y
    sta 13,x
    dey
    dey
    bpl @load
    stz 23
    ldy #8
    lda [5],y
    and #$8000
    sta 25
    lda [5],y
    and #$7fff
    cmp #$7fff
    jeq single_special
    bne :+
:
    cmp #0
    bne :+
    inc a
:
    sec
    sbc #$3f80
    sta 21
    cmp #1
    bpl single_round
    lda #1
    sec
    sbc 21
    cmp #65
    bcc :+
    lda #65
:
    tax
@shift:
    lsr 19
    ror 17
    ror 15
    ror 13
    bcc :+
    lda #1
    sta 23
:
    dex
    bne @shift
    lda #1
    sta 21
single_round:
    lda 17
    xba
    and #$ff
    sta 29
    lda 19
    xba
    and #$ff00
    ora 29
    sta 29
    lda 19
    xba
    and #$ff
    sta 31
    lda 13
    ora 15
    ora 23
    sta 27
    lda 17
    and #$ff
    ora 27
    beq single_range
    lda #$1000
    jsr single_exception
    lda 17
    bit #$80
    beq single_range
    and #$7f
    ora 27
    bne @increment
    lda 29
    bit #1
    beq single_range
@increment:
    inc 29
    bne single_range
    inc 31
    lda 31
    cmp #$100
    bcc single_range
    lsr 31
    ror 29
    inc 21
single_range:
    lda 21
    cmp #255
    bpl single_overflow
    cmp #1
    bne single_pack
    lda 31
    bit #$80
    bne single_pack
    stz 21
    lda 27
    sta 27
    lda 13
    ora 15
    ora 23
    sta 27
    lda 17
    and #$ff
    ora 27
    beq single_pack
    lda #$200
    jsr single_exception
single_pack:
    lda 29
    sta [9]
    lda 21
    xba
    lsr a
    ora 25
    sta 27
    lda 31
    and #$7f
    ora 27
    ldy #2
    sta [9],y
    rtl
single_overflow:
    lda #$1400
    jsr single_exception
    lda #255
    sta 21
    lda #$80
    sta 31
    stz 29
    bra single_pack
single_exception:
    pha
    lda 1
    beq @no_work
    pla
    ora [1]
    sta [1]
    rts
@no_work:
    pla
    rts
.segment "ROM_SANE_SINGLE_TAIL"
single_special:
    lda #255
    sta 21
    lda 17
    xba
    and #$ff
    sta 29
    lda 19
    xba
    and #$ff00
    ora 29
    sta 29
    lda 19
    xba
    and #$ff
    sta 31
    lda 19
    and #$7fff
    ora 17
    ora 15
    ora 13
    beq @infinity
    lda 19
    bit #$4000
    bne @quiet
    lda #$100
    jsr single_exception
@quiet:
    lda 31
    ora #$40
    sta 31
@infinity:
    jmp single_pack
