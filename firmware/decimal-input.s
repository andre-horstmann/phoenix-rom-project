.setcpu "65816"
.macpack longbranch
.export dec_to_int, dec_to_long
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
dec_to_int:
dec_to_long:
    jml $ff0000+parse_impl
.segment "EXT_TOOLBOX"
parse_impl:
    event_enter
    lda 47,s
    sta 1
    lda 49,s
    sta 3
    lda 45,s
    sta 5
    lda 43,s
    sta 7
    stz 9
    stz 11
    stz 13
    stz 23
    stz 25
    ldy #0
@character:
    cpy 5
    jeq @end
    lda [1],y
    and #$7f
    iny
    cmp #$20
    bne @sign
    lda 25
    beq @character
    jmp @illegal
@sign:
    cmp #$2b
    beq @plus
    cmp #$2d
    bne @digit
    lda #1
    sta 9
@plus:
    lda 7
    jeq @illegal
    lda 25
    jne @illegal
    lda #1
    sta 25
    bra @character
@digit:
    sec
    sbc #$30
    cmp #10
    jcs @illegal
    sta 15
    lda #2
    sta 25
    ; Keep a 32-bit accumulator and detect every lost high bit.
    lda 11
    sta 19
    lda 13
    sta 21
    asl 11
    rol 13
    bcc :+
    inc 23
:
    asl 19
    rol 21
    bcc :+
    inc 23
:
    asl 19
    rol 21
    bcc :+
    inc 23
:
    asl 19
    rol 21
    bcc :+
    inc 23
:
    lda 19
    clc
    adc 11
    sta 19
    lda 21
    adc 13
    sta 21
    bcc :+
    inc 23
:
    lda 19
    clc
    adc 15
    sta 11
    lda 21
    adc #0
    sta 13
    bcc :+
    inc 23
:
    jmp @character
@end:
    lda 25
    cmp #1
    jeq @illegal                ; A sign must be followed immediately by digits.
    lda 23
    jne @overflow
    ldx 35
    cpx #$290b
    beq @long_range
    lda 13
    jne @overflow
    lda 7
    beq @negate
    lda 11
    cmp #$8000
    bcc @negate
    bne @overflow
    lda 9
    beq @overflow
    bra @negate
@long_range:
    lda 7
    beq @negate
    lda 13
    cmp #$8000
    bcc @negate
    bne @overflow
    lda 11
    bne @overflow
    lda 9
    beq @overflow
@negate:
    lda 9
    beq @result
    lda #0
    sec
    sbc 11
    sta 11
    lda #0
    sbc 13
    sta 13
@result:
    lda 11
    sta 51,s
    ldx 35
    cpx #$290b
    bne :+
    lda 13
    sta 53,s
:
    lda #0
    bra @finish
@illegal:
    lda #$0b02
    bra @finish
@overflow:
    lda #$0b03
@finish:
    event_finish 8
