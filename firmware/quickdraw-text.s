.setcpu "65816"
.macpack longbranch
.export qd_char_bounds, qd_char_width
.segment "TOOLBOX"
.a16
.i16
qd_char_bounds:
    jml $ff0000+char_bounds_impl
qd_char_width:
    jml $ff0000+char_width_impl
.segment "EXT_TOOLBOX"
.macro text_enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #62
    tcs
    tcd
    lda 63
    sta 1
    stz 3
.endmacro
.macro text_finish bytes
    sta 63
    sep #$20
.a8
    lda 74,s
    sta 74+bytes,s
    rep #$20
.a16
    lda 72,s
    sta 72+bytes,s
    sep #$20
.a8
    lda 71,s
    and #$fe
    sta 71+bytes,s
    rep #$20
.a16
    lda 63
    beq :+
    sep #$20
.a8
    lda 71+bytes,s
    ora #1
    sta 71+bytes,s
    rep #$20
.a16
:
    lda 65,s
    tay
    lda 67,s
    tax
    lda 69,s
    tcd
    lda 63,s
    sta 69+bytes,s
    tsc
    clc
    adc #68+bytes
    tcs
    pla
    plp
    rtl
.endmacro
char_width_impl:
    text_enter
    jsr font_init
    bcs @finish
    lda 75,s
    jsr measure_char
    lda 29
    sta 77,s
    lda #0
@finish:
    text_finish 2
char_bounds_impl:
    text_enter
    jsr font_init
    jcs @finish
    lda 79,s
    jsr measure_char
    lda 43
    sec
    sbc 35
    sta 55
    lda 43
    clc
    adc 37
    sta 59
    lda 31
    bpl :+
    clc
    adc 45
    bra @left
:
    lda 45
@left:
    sta 57
    lda 31
    clc
    adc 33
    cmp 29
    bpl :+
    lda 29
:
    clc
    adc 45
    sta 61
    lda 75,s
    sta 13
    lda 77,s
    sta 15
    ldy #0
@write:
    tyx
    lda 55,x
    sta [13],y
    iny
    iny
    cpy #8
    bcc @write
    lda #0
@finish:
    text_finish 6
font_init:
    lda 1
    jeq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$74
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    sta 11
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
    lda [9]
    asl a
    clc
    adc 9
    sta 9
    bcc :+
    inc 11
:
    ldy #2
    lda [9],y
    sta 21
    iny
    iny
    lda [9],y
    sta 23
    ldy #16
    lda [9],y
    asl a
    clc
    adc #16
    clc
    adc 9
    sta 13
    lda 11
    adc #0
    sta 15
    lda 23
    sec
    sbc 21
    clc
    adc #3
    asl a
    sta 25
    lda 13
    sec
    sbc 25
    sta 17
    lda 15
    sbc #0
    sta 19
    ldy #$40
    lda [5],y
    sta 43
    iny
    iny
    lda [5],y
    sta 45
    ldy #$80
    lda [5],y
    sta 47
    ldy #$7c
    lda [5],y
    sta 49
    ldy #8
    lda [9],y
    sta 51
    ldy #$8a                   ; Integer half of fixed chExtra.
    lda [5],y
    sta 53
    ; Reuse the common face-adjusted metrics without modifying the port.
    pea 0
    tdc
    clc
    adc #35
    pha
    ldx #$9604
    jsl $e10000
    cmp #1
    rts
@inactive:
    lda #$0402
    sec
    rts
; Input A=ASCII character. Output width29, image origin31, image width33.
measure_char:
    and #$ff
    sta 27
    cmp 21
    bcc @missing
    cmp 23
    bcc @index
    beq @index
@missing:
    lda 23
    inc a
@index:
    sec
    sbc 21
    asl a
    sta 25
    tay
    lda [13],y
    cmp #$ffff
    bne @entry
    lda 23
    inc a
    bra @index
@entry:
    pha
    and #$ff
    sta 29
    pla
    xba
    and #$ff
    clc
    adc 51
    sta 31
    ldy 25
    lda [17],y
    sta 33
    iny
    iny
    lda [17],y
    sec
    sbc 33
    sta 33
    lda 29
    beq @done
    lda 49
    bit #1
    beq :+
    lda 39
    sta 29
:
    lda 47
    bit #1
    beq :+
    inc 29
    inc 33
:
    lda 47
    bit #8
    beq :+
    dec 31
    inc 29
    inc 29
    inc 33
    inc 33
:
    lda 47
    bit #$10
    beq :+
    inc 29
    inc 33
:
    lda 47
    bit #2
    beq :+
    ; Italics extend the upper image to the right by half the ascent.
    lda 35
    lsr a
    clc
    adc 33
    sta 33
:
    lda 29
    clc
    adc 53
    sta 29
    lda 27
    cmp #$20
    bne @done
    ldy #$86
    lda [5],y
    clc
    adc 29
    sta 29
@done:
    rts

.export qd_get_rom_font
.import phoenix_font_handle
.segment "TOOLBOX"
qd_get_rom_font:
    jml $ff0000+rom_font_impl
.segment "EXT_TOOLBOX"
rom_font_impl:
    text_enter
    lda 75,s
    sta 13
    lda 77,s
    sta 15
    ldy #14
@copy:
    tyx
    lda f:$ff0000+rom_font_record,x
    sta [13],y
    dey
    dey
    bpl @copy
    lda #0
    text_finish 4
rom_font_record:
    .word 0,0,8
    .dword $ff0000+phoenix_font_handle
    .dword $ff0000+rom_font_name
    .word 8
rom_font_name:
    .byte 9,"Phoenix 8"

.export qd_string_width, qd_cstring_width, qd_text_width
.segment "TOOLBOX"
qd_string_width:
    jml $ff0000+string_width_impl
qd_cstring_width:
    jml $ff0000+cstring_width_impl
qd_text_width:
    jml $ff0000+text_width_impl
.segment "EXT_TOOLBOX"
string_width_impl:
    text_enter
    jsr font_init
    jcs width_finish_four
    lda 75,s
    sta 59
    lda 77,s
    sta 61
    lda [59]
    and #$ff
    sta 55
    jsr advance_string
    bra width_loop_init
cstring_width_impl:
    text_enter
    jsr font_init
    jcs width_finish_four
    lda 75,s
    sta 59
    lda 77,s
    sta 61
    lda #$ffff
    sta 55
    bra width_loop_init
text_width_impl:
    text_enter
    jsr font_init
    jcs width_finish_six
    lda 77,s
    sta 59
    lda 79,s
    sta 61
    lda 75,s
    sta 55
width_loop_init:
    stz 57
    stz 63                      ; Fractional extra spacing carried across spaces.
@loop:
    lda 55
    beq @result
    lda [59]
    and #$ff
    ldx 67
    cpx #$aa04
    bne :+
    cmp #0
    beq @result
:
    jsr measure_char
    lda 27
    cmp #$20
    bne @add
    ldy #$84
    lda [5],y
    clc
    adc 63
    sta 63
    bcc @add
    inc 29
@add:
    lda 57
    clc
    adc 29
    sta 57
    jsr advance_string
    dec 55
    bra @loop
@result:
    lda 57
    ldx 67
    cpx #$ab04
    beq text_width_result
    sta 79,s
    lda #0
width_finish_four:
    text_finish 4
text_width_result:
    sta 81,s
    lda #0
width_finish_six:
    text_finish 6
advance_string:
    inc 59
    bne :+
    inc 61
:
    rts
