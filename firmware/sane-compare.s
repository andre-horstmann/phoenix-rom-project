; Extended80 comparisons return SANE's low X/Y relation bytes and N/V/Z.
.setcpu "65816"
.macpack longbranch
.export fp_compare_extended
.segment "ROM_SANE_COMPARE"
.a16
.i16
fp_compare_extended:
    lda 5
    sta 27
    lda 7
    sta 29
    jsr comparison_nan
    bcs @unordered
    lda 9
    sta 27
    lda 11
    sta 29
    jsr comparison_nan
    bcs @unordered
    ldy #8
    lda [5],y
    sta 13
    and #$7fff
    sta 17
    lda [9],y
    sta 15
    and #$7fff
    sta 19
    ; Both signed zeros compare equal.
    ora 17
    bne @signs
    stz 21
    ldy #6
@zeros:
    lda [5],y
    ora [9],y
    ora 21
    sta 21
    dey
    dey
    bpl @zeros
    lda 21
    beq @equal
@signs:
    lda 13
    eor 15
    bmi @opposite
    lda 17
    cmp 19
    bne @ordered
    ldy #6
@word:
    lda [5],y
    cmp [9],y
    bne @ordered
    dey
    dey
    bpl @word
@equal:
    lda #2
    rtl
@opposite:
    lda 13
    bmi @less
    bra @greater
@ordered:
    bcs @larger_magnitude
    lda 13
    bmi @greater
@less:
    lda #$80
    rtl
@larger_magnitude:
    lda 13
    bmi @less
@greater:
    lda #$40
    rtl
@unordered:
    lda #1
    rtl
comparison_nan:
    ldy #8
    lda [27],y
    and #$7fff
    cmp #$7fff
    bne @ordinary
    ldy #6
    lda [27],y
    sta 23
    and #$7fff
    sta 21
    ldy #4
@fraction:
    lda [27],y
    ora 21
    sta 21
    dey
    dey
    bpl @fraction
    lda 21
    beq @ordinary
    lda 43
    and #$ff
    cmp #$0a
    beq @invalid
    lda 23
    bit #$4000
    bne @nan
@invalid:
    lda 1
    beq @nan
    lda [1]
    ora #$100
    sta [1]
@nan:
    sec
    rts
@ordinary:
    clc
    rts
