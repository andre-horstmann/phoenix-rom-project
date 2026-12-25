; Unary extended80 sign operations and default nearest-even integer rounding.
.setcpu "65816"
.macpack longbranch
.export fp_round_integer
.segment "ROM_SANE_ROUND"
.a16
.i16
fp_round_integer:
    ldy #8
    lda [9],y
    sta 21
    lda 43
    cmp #$0d
    jeq @negate
    cmp #$0f
    jeq @absolute
    lda 21
    and #$8000
    sta 23
    lda 21
    and #$7fff
    sta 21
    cmp #$403e
    jcs round_integer_special
    ldy #6
@read:
    tyx
    lda [9],y
    sta 13,x
    dey
    dey
    bpl @read
    lda 13
    ora 15
    ora 17
    ora 19
    jeq round_integer_zero
    lda 21
    cmp #$3fff
    jcc round_integer_small
    lda #$403e
    sec
    sbc 21
    sta 29
    tax
    stz 25
    stz 27
@right:
    lsr 19
    ror 17
    ror 15
    ror 13
    lda 25
    ora 27
    sta 27
    lda #0
    adc #0
    sta 25
    dex
    bne @right
    lda 25
    ora 27
    beq @left
    jsr round_integer_inexact
    lda 43
    cmp #$16
    beq @left
    lda 25
    beq @left
    lda 27
    bne @increment
    lda 13
    bit #1
    beq @left
@increment:
    inc 13
    bne @left
    inc 15
    bne @left
    inc 17
    bne @left
    inc 19
@left:
    ldx 29
@bit:
    asl 13
    rol 15
    rol 17
    rol 19
    dex
    bne @bit
    bcc round_integer_store
    sec
    ror 19
    ror 17
    ror 15
    ror 13
    inc 21
    bra round_integer_store
@negate:
    lda 21
    eor #$8000
    sta [9],y
    rtl
@absolute:
    lda 21
    and #$7fff
    sta [9],y
    rtl
round_integer_small:
    jsr round_integer_inexact
    lda 43
    cmp #$16
    beq round_integer_zero
    lda 21
    cmp #$3ffe
    bne round_integer_zero
    lda 19
    and #$7fff
    ora 13
    ora 15
    ora 17
    beq round_integer_zero       ; Exactly +/-0.5 rounds to signed zero.
    lda #$8000
    sta 19
    stz 13
    stz 15
    stz 17
    lda #$3fff
    sta 21
    bra round_integer_store
round_integer_zero:
    stz 13
    stz 15
    stz 17
    stz 19
    stz 21
round_integer_store:
    lda 13
    ora 15
    ora 17
    ora 19
    bne :+
    stz 21
:
    ldy #6
@word:
    tyx
    lda 13,x
    sta [9],y
    dey
    dey
    bpl @word
    lda 21
    ora 23
    ldy #8
    sta [9],y
    lda #0
    rtl
round_integer_inexact:
    lda 1
    beq :+
    lda [1]
    ora #$1000
    sta [1]
:
    rts
round_integer_special:
    ; Large integral values and infinities already have no fractional bits.
    cmp #$7fff
    bne @done
    ldy #6
    lda [9],y
    and #$7fff
    sta 25
    ldy #4
@fraction:
    lda [9],y
    ora 25
    sta 25
    dey
    dey
    bpl @fraction
    lda 25
    beq @done
    ldy #6
    lda [9],y
    bit #$4000
    bne @done
    ora #$4000
    sta [9],y
    lda 1
    beq @done
    lda [1]
    ora #$100
    sta [1]
@done:
    lda #0
    rtl

; Extended80 to signed integer, default nearest-even environment.
.segment "ROM_SANE_INT_OUT"
.export fp_to_integer
fp_to_integer:
    ldy #6
@read:
    tyx
    lda [5],y
    sta 13,x
    dey
    dey
    bpl @read
    ldy #8
    lda [5],y
    and #$8000
    sta 23
    lda [5],y
    and #$7fff
    sta 21
    stz 27
    stz 29
    stz 31
    cmp #$401e
    jcs @large
    lda 13
    ora 15
    ora 17
    ora 19
    beq @check
    lda 21
    cmp #$3fbe
    bcc @tiny
    lda #$403e
    sec
    sbc 21
    tax
@shift:
    lsr 19
    ror 17
    ror 15
    ror 13
    lda 27
    ora 29
    sta 29
    lda #0
    adc #0
    sta 27
    dex
    bne @shift
    lda 27
    ora 29
    sta 31
    beq @check
    lda 27
    beq @check
    lda 29
    bne @increment
    lda 13
    bit #1
    beq @check
@increment:
    inc 13
    bne @check
    inc 15
    bra @check
@tiny:
    stz 13
    stz 15
    stz 17
    stz 19
    inc 31
@check:
    lda 43
    cmp #$0410
    bne @long
    lda 15
    ora 17
    ora 19
    jne @invalid
    lda 13
    cmp #$8000
    bcc @valid
    jne @invalid
    lda 23
    jeq @invalid
    bra @valid
@long:
    lda 17
    ora 19
    jne @invalid
    lda 15
    cmp #$8000
    bcc @valid
    jne @invalid
    lda 13
    jne @invalid
    lda 23
    jeq @invalid
@valid:
    lda 31
    beq @sign
    lda 1
    beq @sign
    lda [1]
    ora #$1000
    sta [1]
@sign:
    lda 23
    beq @store
    lda 13
    eor #$ffff
    clc
    adc #1
    sta 13
    lda 15
    eor #$ffff
    adc #0
    sta 15
@store:
    lda 13
    sta [9]
    lda 43
    cmp #$0310
    bne @done
    lda 15
    ldy #2
    sta [9],y
@done:
    lda #0
    rtl
@large:
    ; Only the negative endpoint can have exponent 31 (or 15 for FI).
    cmp #$401e
    jne @invalid
    lda 43
    cmp #$0310
    jne @invalid
    lda 23
    jeq @invalid
    lda 19
    cmp #$8000
    jne @invalid
    lda 13
    ora 15
    ora 17
    jne @invalid
    stz 13
    lda #$8000
    sta 15
    bra @store
@invalid:
    lda 1
    beq :+
    lda [1]
    ora #$0100
    sta [1]
:
    stz 13
    lda #$8000
    sta 15
    lda 43
    cmp #$0410
    bne @store
    lda #$8000
    sta 13
    bra @store
