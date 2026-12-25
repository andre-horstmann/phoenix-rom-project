; Default-environment extended80 addition/subtraction. A 16-bit guard word
; and sticky bit retain rounding information while aligning 64-bit significands.
.setcpu "65816"
.macpack longbranch
.export fp_add_extended, fp_round_child, fp_store_child
.segment "ROM_SANE_ADD"
.a16
.i16
fp_add_extended:
    phd
    tsc
    sec
    sbc #64
    tcs
    tcd
    lda 65,s
    tax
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
    sta 43
    stz 13
    stz 23
    stz 45
    ldy #6
@read:
    tyx
    lda [1],y
    sta 15,x
    lda [5],y
    sta 25,x
    dey
    dey
    bpl @read
    ldy #8
    lda [1],y
    and #$8000
    sta 37
    lda 43
    bit #2
    beq :+
    lda 37
    eor #$8000
    sta 37
:
    lda [1],y
    and #$7fff
    sta 33
    lda [5],y
    and #$8000
    sta 39
    lda [5],y
    and #$7fff
    sta 35
    lda 33
    cmp #$7fff
    jeq add_source_special
    lda 35
    cmp #$7fff
    jeq add_dest_special
    lda 33
    bne :+
    inc 33
:
    lda 35
    bne :+
    inc 35
:
    lda 35
    cmp 33
    bcs add_align
    ldx #8
@swap:
    lda 13,x
    pha
    lda 23,x
    sta 13,x
    pla
    sta 23,x
    dex
    dex
    bpl @swap
    lda 33
    pha
    lda 35
    sta 33
    pla
    sta 35
    lda 37
    pha
    lda 39
    sta 37
    pla
    sta 39
add_align:
    lda 35
    sec
    sbc 33
    cmp #81
    bcc :+
    lda #81
:
    tax
    beq @operate
@right:
    lsr 21
    ror 19
    ror 17
    ror 15
    ror 13
    bcc :+
    lda 13
    ora #1
    sta 13
:
    dex
    bne @right
@operate:
    lda 37
    cmp 39
    bne add_subtract
    clc
    .repeat 5, n
        lda 23+n*2
        adc 13+n*2
        sta 23+n*2
    .endrepeat
    bcc add_normalize
    ror 31
    ror 29
    ror 27
    ror 25
    ror 23
    bcc :+
    lda 23
    ora #1
    sta 23
:
    inc 35
    jmp add_round
add_subtract:
    sec
    .repeat 5, n
        lda 23+n*2
        sbc 13+n*2
        sta 23+n*2
    .endrepeat
    bcs add_normalize
    sec
    .repeat 5, n
        lda 23+n*2
        eor #$ffff
        adc #0
        sta 23+n*2
    .endrepeat
    lda 39
    eor #$8000
    sta 39
add_normalize:
    lda 23
    ora 25
    ora 27
    ora 29
    ora 31
    bne @shift
    stz 35
    lda 37
    and 39
    sta 39
    jmp add_store
@shift:
    lda 31
    bmi add_round
    lda 35
    cmp #1
    beq add_round
    asl 23
    rol 25
    rol 27
    rol 29
    rol 31
    dec 35
    bra @shift
fp_round_child:
add_round:
    lda 23
    beq @range
    lda #$1000
    ora 45
    sta 45
    lda 23
    cmp #$8000
    bcc @range
    bne @increment
    lda 25
    bit #1
    beq @range
@increment:
    inc 25
    bne @range
    inc 27
    bne @range
    inc 29
    bne @range
    inc 31
    bne @range
    lda #$8000
    sta 31
    inc 35
@range:
    lda 35
    cmp #$7fff
    bcc @subnormal
    lda #$7fff
    sta 35
    lda #$8000
    sta 31
    stz 25
    stz 27
    stz 29
    lda 45
    ora #$1400
    sta 45
    bra add_store
@subnormal:
    cmp #1
    bne add_store
    lda 31
    bmi add_store
    stz 35
    lda 45
    beq add_store
    ora #$200
    sta 45
fp_store_child:
add_store:
    ldy #6
@word:
    tyx
    lda 25,x
    sta [5],y
    dey
    dey
    bpl @word
    lda 35
    ora 39
    ldy #8
    sta [5],y
    lda 9
    beq @return
    lda [9]
    ora 45
    sta [9]
@return:
    tsc
    clc
    adc #64
    tcs
    pld
    lda #0
    clc
    rtl
add_source_special:
    lda 15
    ora 17
    ora 19
    sta 47
    lda 21
    and #$7fff
    ora 47
    bne @source_nan
    lda 35
    cmp #$7fff
    bne @source_infinity
    lda 25
    ora 27
    ora 29
    sta 47
    lda 31
    and #$7fff
    ora 47
    jne add_dest_special
    lda 37
    cmp 39
    beq @source_infinity
    lda #$100
    sta 45
    stz 39
    stz 25
    stz 27
    stz 29
    lda #$c000
    sta 31
    jmp add_store
@source_nan:
    lda 21
    bit #$4000
    bne @source_infinity
    lda #$100
    sta 45
    lda 21
    ora #$4000
    sta 21
@source_infinity:
    ldx #6
@copy:
    lda 15,x
    sta 25,x
    dex
    dex
    bpl @copy
    lda 37
    sta 39
    lda #$7fff
    sta 35
    jmp add_store
add_dest_special:
    lda 25
    ora 27
    ora 29
    sta 47
    lda 31
    and #$7fff
    ora 47
    jeq add_store
    lda 31
    bit #$4000
    jne add_store
    ora #$4000
    sta 31
    lda #$100
    sta 45
    jmp add_store
