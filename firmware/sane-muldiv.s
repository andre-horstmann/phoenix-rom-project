; Default-environment extended80 multiplication/division. Exact 128-bit products
; and a restoring quotient retain 16 guard bits plus sticky for shared rounding.
.setcpu "65816"
.macpack longbranch
.export fp_multiply_divide
.import fp_round_child, fp_store_child
.segment "ROM_SANE_MULDIV"
.a16
.i16
fp_multiply_divide:
    phd
    tsc
    sec
    sbc #64
    tcs
    tcd
    lda 65,s
    tax
    jsr math_initialize
    lda 21
    ora 31
    jne math_special
    lda 51
    bne :+
    inc 51
:
@normalize_a:
    lda 19
    bmi @normalize_b_start
    asl 13
    rol 15
    rol 17
    rol 19
    dec 51
    bra @normalize_a
@normalize_b_start:
    lda 53
    bne :+
    inc 53
:
@normalize_b:
    lda 29
    bmi @exponent
    asl 23
    rol 25
    rol 27
    rol 29
    dec 53
    bra @normalize_b
@exponent:
    lda 53
    sta 57
    lda #0
    bit 53
    bpl :+
    dec a
:
    sta 55
    lda #0
    bit 51
    bpl :+
    dec a
:
    sta 49
    lda 61
    cmp #4
    beq @multiply_exponent
    lda 57
    sec
    sbc 51
    sta 57
    lda 55
    sbc 49
    sta 55
    lda 57
    clc
    adc #$3fff
    sta 57
    lda 55
    adc #0
    sta 55
    bra math_divide
@multiply_exponent:
    lda 57
    clc
    adc 51
    sta 57
    lda 55
    adc 49
    sta 55
    lda 57
    sec
    sbc #$3fff
    sta 57
    lda 55
    sbc #0
    sta 55
    jmp math_multiply
math_divide:
    jsr math_compare_ba
    bcs @subtract
    asl 23
    rol 25
    rol 27
    rol 29
    lda 57
    bne :+
    dec 55
:
    dec 57
@subtract:
    jsr math_subtract_ba
    lda #1
    sta 33
    stz 35
    stz 37
    stz 39
    stz 41
    lda #79
    sta 49
@bit:
    asl 23
    rol 25
    rol 27
    rol 29
    bcs @take
    jsr math_compare_ba
    bcc @zero
@take:
    jsr math_subtract_ba
    sec
    bra @emit
@zero:
    clc
@emit:
    rol 33
    rol 35
    rol 37
    rol 39
    rol 41
    dec 49
    bne @bit
    lda 23
    ora 25
    ora 27
    ora 29
    sta 31
    jmp math_result
math_multiply:
    ldx #14
    lda #0
@zero:
    sta 33,x
    dex
    dex
    bpl @zero
    lda #64
    sta 49
@bit:
    lsr 29
    ror 27
    ror 25
    ror 23
    bcc @shift
    clc
    .repeat 4, n
        lda 41+n*2
        adc 13+n*2
        sta 41+n*2
    .endrepeat
@shift:
    ror 47
    ror 45
    ror 43
    ror 41
    ror 39
    ror 37
    ror 35
    ror 33
    dec 49
    bne @bit
    lda 47
    bpl @normalize
    inc 57
    bne @sticky
    inc 55
    bra @sticky
@normalize:
    asl 33
    rol 35
    rol 37
    rol 39
    rol 41
    rol 43
    rol 45
    rol 47
@sticky:
    lda 33
    ora 35
    ora 37
    sta 31
    ldx #0
@quotient:
    lda 39,x
    sta 33,x
    inx
    inx
    cpx #10
    bcc @quotient
math_result:
    lda 31
    beq :+
    lda 33
    ora #1
    sta 33
:
    ldx #0
@copy:
    lda 33,x
    sta 23,x
    inx
    inx
    cpx #10
    bcc @copy
    lda 59
    sta 39
    stz 45
    lda 55
    bmi @underflow
    bne @overflow
    lda 57
    cmp #$7fff
    bcs @overflow
    cmp #1
    bcc @underflow
    sta 35
    jml $fe0000+fp_round_child
@underflow:
    lda #81
    ldx 55
    beq @difference
    ldx 57
    cpx #$ffb0
    bcc @shift_count
@difference:
    lda #1
    sec
    sbc 57
    cmp #82
    bcc @shift_count
    lda #81
@shift_count:
    tax
@right:
    lsr 31
    ror 29
    ror 27
    ror 25
    ror 23
    bcc :+
    lda 23
    ora #1
    sta 23
:
    dex
    bne @right
    lda #1
    sta 35
    jml $fe0000+fp_round_child
@overflow:
    lda #$7fff
    sta 35
    jml $fe0000+fp_round_child
math_compare_ba:
    ldx #6
@word:
    lda 23,x
    cmp 13,x
    bne @done
    dex
    dex
    bpl @word
    sec
@done:
    rts
math_subtract_ba:
    sec
    .repeat 4, n
        lda 23+n*2
        sbc 13+n*2
        sta 23+n*2
    .endrepeat
    rts

.segment "ROM_SANE_MATH_INIT"
math_initialize:
    lda f:$000005,x
    sta 1
    lda f:$000007,x
    sta 3
    lda f:$000009,x
    sta 5
    lda f:$00000b,x
    sta 7
    lda f:$000001,x
    sta 9
    stz 11
    lda f:$00002b,x
    sta 61
    ldy #6
@word:
    tyx
    lda [1],y
    sta 13,x
    lda [5],y
    sta 23,x
    dey
    dey
    bpl @word
    ldy #8
    lda [1],y
    and #$8000
    sta 55
    lda [5],y
    and #$8000
    sta 57
    eor 55
    sta 59
    lda [1],y
    and #$7fff
    sta 51
    lda [5],y
    and #$7fff
    sta 53
    stz 21
    stz 31
    lda 13
    ora 15
    ora 17
    ora 19
    ora 51
    bne @not_zero
    lda #1
    sta 21
    bra @second
@not_zero:
    lda 51
    cmp #$7fff
    bne @second
    lda 19
    and #$7fff
    ora 13
    ora 15
    ora 17
    beq @infinity
    lda #4
    bra @set
@infinity:
    lda #2
@set:
    sta 21
@second:
    jmp math_class_b
math_class_b:
    lda 23
    ora 25
    ora 27
    ora 29
    ora 53
    bne @not_zero
    lda #1
    sta 31
    rts
@not_zero:
    lda 53
    cmp #$7fff
    bne @done
    lda 29
    and #$7fff
    ora 23
    ora 25
    ora 27
    beq @inf
    lda #4
    bra @set
@inf:
    lda #2
@set:
    sta 31
@done:
    rts

.segment "ROM_SANE_SPECIAL"
math_special:
    stz 45
    lda 21
    bit #4
    bne @source_nan
    lda 31
    bit #4
    bne @dest_nan
    lda 61
    cmp #4
    bne @divide
    lda 21
    ora 31
    cmp #3
    beq @invalid
    bit #2
    bne @infinity
    bra @zero
@divide:
    lda 21
    cmp 31
    beq @invalid
    lda 31
    cmp #2
    beq @infinity
    lda 21
    cmp #2
    beq @zero
    cmp #1
    bne @zero
    lda #$800
    sta 45
    bra @infinity
@invalid:
    lda #$100
    sta 45
    stz 59
    lda #$c000
    bra @constant
@infinity:
    lda #$8000
@constant:
    sta 31
    stz 25
    stz 27
    stz 29
    lda #$7fff
    sta 35
    bra @return
@zero:
    stz 25
    stz 27
    stz 29
    stz 31
    stz 35
    bra @return
@source_nan:
    ldx #6
@copy_a:
    lda 13,x
    sta 25,x
    dex
    dex
    bpl @copy_a
    lda 55
    sta 59
    bra @quiet
@dest_nan:
    ldx #6
@copy_b:
    lda 23,x
    sta 25,x
    dex
    dex
    bpl @copy_b
    lda 57
    sta 59
@quiet:
    lda #$7fff
    sta 35
    lda 31
    bit #$4000
    bne @return
    ora #$4000
    sta 31
    lda #$100
    sta 45
@return:
    lda 59
    sta 39
    jml $fe0000+fp_store_child
