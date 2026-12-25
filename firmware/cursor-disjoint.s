; A valid ordinary fast-bank image wholly inside one bank cannot contain SHR.
.setcpu "65816"
.macpack longbranch
.export cursor_image_disjoint
.segment "ROM_CURSOR_DISJOINT"
.a16
.i16
cursor_image_disjoint:
    phd
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 13,s
    tax
    lda f:$000009,x
    sta 1
    lda f:$00000b,x
    sta 3
    ldy #4
    lda [1],y
    cmp #2
    bcc @uncertain
    cmp #$80
    bcs @uncertain
    ldy #12
    lda [1],y
    ldy #8
    sec
    sbc [1],y
    bvs @uncertain
    bmi @uncertain
    beq @uncertain
    sta 5
    ldy #6
    lda [1],y
    beq @uncertain
    sta 7
    stz 9
@multiply:
    lsr 5
    bcc @next
    lda 9
    clc
    adc 7
    bcs @uncertain
    sta 9
@next:
    lda 5
    beq @extent
    asl 7
    bcs @uncertain
    bra @multiply
@extent:
    ldy #2
    lda [1],y
    clc
    adc 9
    bcs @uncertain
    ldx #1
    bra @finish
@uncertain:
    ldx #0
@finish:
    tsc
    clc
    adc #12
    tcs
    pld
    cpx #1
    rtl
