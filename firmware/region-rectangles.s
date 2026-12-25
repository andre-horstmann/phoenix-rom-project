; Two rectangular regions need only a 3x3 cell sweep and a 64-byte stack result.
.setcpu "65816"
.macpack longbranch
.export rectangle_boolean
.import rect_resolve, region_size_matches
.segment "ROM_FAST_DRAW"
.a16
.i16
rectangle_boolean:
    stz 115
    lda 1
    sta 101
    lda 3
    sta 103
    jsl $ff0000+rect_resolve
    jcs rb_error
    lda 113
    cmp #10
    jne rb_fallback
    ldy #2
@a:
    tyx
    lda [101],y
    sta 11,x                    ; A top/left/bottom/right at 13..19.
    iny
    iny
    cpy #10
    bcc @a
    lda 5
    sta 101
    lda 7
    sta 103
    jsl $ff0000+rect_resolve
    jcs rb_error
    lda 113
    cmp #10
    jne rb_fallback
    ldy #2
@b:
    tyx
    lda [101],y
    sta 35,x                    ; B top/left/bottom/right at 37..43.
    iny
    iny
    cpy #10
    bcc @b
    ; Stream sentinels and the general bitmap's coordinate domain retain
    ; their established behavior through fallback for unusual rectangles.
    ldx #0
@coords:
    lda 13,x
    eor #$8000
    cmp #$bfff
    jcs rb_fallback
    lda 15,x
    clc
    adc #$4000
    cmp #32767
    jcs rb_fallback
    txa
    clc
    adc #4
    tax
    cpx #8
    bcc @coords
    ldx #24
@bcoords:
    lda 13,x
    eor #$8000
    cmp #$bfff
    jcs rb_fallback
    lda 15,x
    clc
    adc #$4000
    cmp #32767
    jcs rb_fallback
    inx
    inx
    inx
    inx
    cpx #32
    bcc @bcoords
    lda 15
    sta 81
    lda 19
    sta 83
    lda 39
    sta 85
    lda 43
    sta 87
    lda 13
    sta 89
    lda 17
    sta 91
    lda 37
    sta 93
    lda 41
    sta 95
    ldx #81
    jsr rb_sort
    ldx #89
    jsr rb_sort
    tsc
    sec
    sbc #64
    tcs
    inc a
    sta 33
    stz 35
    lda #10
    sta 55
    lda #$3fff
    sta 59
    sta 61
    lda #$c000
    sta 65
    stz 63
    stz 49
    stz 73
rb_y:
    ldx 49
    lda 89,x
    sta 53
    eor #$8000
    sta 121
    lda 73
    beq :+
    lda 53
    sta 63
:
    stz 75
    stz 51
rb_x:
    ldx 51
    lda 81,x
    cmp 83,x
    jeq rb_next_x
    sta 97
    eor #$8000
    sta 123
    ldx #0
    jsr rb_member
    sta 107
    ldx #24
    jsr rb_member
    sta 109
    lda 57
    beq @and
    cmp #1
    beq @or
    cmp #2
    beq @diff
    lda 107
    eor 109
    bra @result
@and:
    lda 107
    and 109
    bra @result
@or:
    lda 107
    ora 109
    bra @result
@diff:
    lda 109
    eor #1
    and 107
@result:
    jeq rb_next_x
    ldx 51
    lda f:$ff0000+rb_bits,x
    ora 75
    sta 75
    lda 59
    cmp #$3fff
    bne :+
    lda 53
    sta 59
:
    lda 97
    eor #$8000
    sta 117
    lda 61
    eor #$8000
    cmp 117
    bcc :+
    lda 97
    sta 61
:
    ldx 51
    lda 83,x
    eor #$8000
    sta 117
    lda 65
    eor #$8000
    cmp 117
    bcs rb_next_x
    lda 83,x
    sta 65
rb_next_x:
    inc 51
    inc 51
    lda 51
    cmp #6
    jcc rb_x
    lda 75
    eor 73
    sta 77
    jeq rb_next_y
    lda 53
    jsr rb_emit
    stz 79
    ldx #0
rb_edges:
    cpx #6
    beq @zero
    lda 81,x
    cmp 83,x
    beq @next                   ; Ignore zero-width cells / duplicate edges.
    lda f:$ff0000+rb_bits,x
    and 77
    beq @zero
    lda #1
    bra @test
@zero:
    lda #0
@test:
    cmp 79
    beq @next
    sta 79
    lda 81,x
    jsr rb_emit
@next:
    inx
    inx
    cpx #8
    bcc rb_edges
    lda #$3fff
    jsr rb_emit
rb_next_y:
    lda 75
    sta 73
    inc 49
    inc 49
    lda 49
    cmp #8
    jcc rb_y
    lda 59
    cmp #$3fff
    bne @nonempty
    lda #10
    sta 55
    stz 59
    stz 61
    stz 63
    stz 65
    bra rb_header
@nonempty:
    lda #$3fff
    jsr rb_emit
    lda 55
    cmp #28
    bne rb_header
    ldy #12
    lda [33],y
    ldy #20
    cmp [33],y
    bne rb_header
    ldy #14
    lda [33],y
    ldy #22
    cmp [33],y
    bne rb_header
    lda #10
    sta 55
rb_header:
    lda 55
    sta [33]
    ldy #2
@bounds:
    tyx
    lda 57,x
    sta [33],y
    iny
    iny
    cpy #10
    bcc @bounds
    lda 55
    jsl $fe0000+region_size_matches
    bcs @resized
    pea 0
    lda 55
    pha
    lda 11
    pha
    lda 9
    pha
    ldx #$1902
    jsl $e10000
    jcs rb_finish
@resized:
    lda [9]
    sta 101
    ldy #2
    lda [9],y
    sta 103
    pea 0
    lda 33
    pha
    lda 103
    pha
    lda 101
    pha
    pea 0
    lda 55
    pha
    ldx #$2b02
    jsl $e10000
rb_finish:
    sta 119
    tsc
    clc
    adc #64
    tcs
rb_error:
    lda #1
    sta 115
rb_fallback:
    rtl

.segment "ROM_QD_ACCEL"
; Four-element sorting network via three adjacent bubble passes.
rb_sort:
    stx 111
    lda #3
    sta 113
@pass:
    ldx 111
    ldy #3
@pair:
    lda 0,x
    eor #$8000
    sta 117
    lda 2,x
    eor #$8000
    cmp 117
    bcs @ordered
    lda 0,x
    pha
    lda 2,x
    sta 0,x
    pla
    sta 2,x
@ordered:
    inx
    inx
    dey
    bne @pair
    dec 113
    bne @pass
    rts
rb_member:
    lda 13,x
    eor #$8000
    cmp 121
    bcc :+
    beq :+
    bra @no
:
    lda 17,x
    eor #$8000
    cmp 121
    bcc @no
    beq @no
    lda 15,x
    eor #$8000
    cmp 123
    bcc :+
    beq :+
    bra @no
:
    lda 19,x
    eor #$8000
    cmp 123
    bcc @no
    beq @no
    lda #1
    rts
@no:
    lda #0
    rts
rb_emit:
    ldy 55
    sta [33],y
    inc 55
    inc 55
    rts
rb_bits: .word 1,2,4
