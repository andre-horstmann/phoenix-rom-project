; One-pass native SpecialRect with a solid fill and one-pixel logical border.
; Build one call-local packed row, retaining image/port/temporary/region clips.
.setcpu "65816"
.macpack longbranch
.export special_rectangle_fast, special_solid_fill
.import rectangle_port_setup, solid_color_word, multiply32_long
.import cursor_erase_for_draw
.include "graphics-frame.inc"
.segment "ROM_SPECIAL_SOLID"
.a16
.i16
special_rectangle_fast:
    draw_enter
    lda #1
    sta 75                     ; Native QDAux temporary clipping is mandatory.
    stz 107
    stz 109
    lda 150,s
    jsr solid_color_word
    sta 39
    lda 152,s
    jsr solid_color_word
    sta 41
    lda 125
    clc
    adc #$a6
    sta 95
    stz 97
    ldy #6
@rect:
    tyx
    lda [95],y
    sta 1,x
    sta 27,x
    dey
    dey
    bpl @rect
    lda #5
    sta 77
    lda 125
    sta 95
    jml $ff0000+rectangle_port_setup

special_solid_fill:
    tsc
    cmp #$0800
    jcc ss_no
    cmp #$9a00
    bcc :+
    cmp #$c000
    jcc ss_no
:
    lda 127
    jeq ss_no
    ldy #$6a
    ldx #4
@mask:
    lda [9],y
    cmp #$ffff
    jne ss_no
    iny
    iny
    dex
    bne @mask
    lda [9]
    and #$80
    beq @320
    lda #4
    sta 53                     ; Pixels per packed byte.
    lda #2
    sta 49                     ; Border width and pixel component bits.
    lda 21
    and #1
    beq @geometry
    lda 39
    asl a
    adc #0
    asl a
    adc #0
    sta 39
    lda 41
    asl a
    adc #0
    asl a
    adc #0
    sta 41
    bra @geometry
@320:
    lda #2
    sta 53
    lda #1
    sta 49                     ; One 320-mode pixel forms the same logical edge.
@geometry:
    lda 29
    sec
    sbc 21
    sta 95
    lsr a
    ldx 53
    cpx #4
    bne :+
    lsr a
:
    sta 99
    lda 95
    ldx 53
    dex
    stx 97
    and 97
    tax
    lda f:$fe0000+ss_left,x
    ldy 53
    cpy #4
    beq :+
    lda f:$fe0000+ss_left320,x
:
    and #$ff
    sta 103
    lda 33
    sec
    sbc 21
    sta 95
    and 97
    tax
    lda f:$fe0000+ss_right,x
    ldy 53
    cpy #4
    beq :+
    lda f:$fe0000+ss_right320,x
:
    and #$ff
    sta 105
    lda 95
    dec a
    lsr a
    ldx 53
    cpx #4
    bne :+
    lsr a
:
    sec
    sbc 99
    inc a
    jeq ss_no
    cmp #161
    jcs ss_no
    sta 67                     ; Byte count, including partial boundary bytes.
    cmp #1
    bne :+
    lda 103
    and 105
    sta 103
    lda #$ff
    sta 105
:
    lda 27
    sec
    sbc 19
    ldx 17
    jsl $ff0000+multiply32_long
    lda 119
    jne ss_no
    lda 117
    clc
    adc 13
    jcs ss_no
    clc
    adc 99
    jcs ss_no
    sta 59
    lda 15
    sta 61
    lda 31
    sec
    sbc 27
    sta 109
    dec a
    ldx 17
    jsl $ff0000+multiply32_long
    lda 119
    jne ss_no
    lda 59
    clc
    adc 117
    jcs ss_no
    clc
    adc 67
    jcs ss_no
    sta 123
    lda 61
    cmp #2
    bcc @slow
    cmp #$80
    bcc @proven
    and #$fffe
    cmp #$e0
    jne ss_no
@slow:
    lda 123
    cmp #$c000
    jcs ss_no
@proven:
    jsl $ff0000+cursor_erase_for_draw
    bcc :+
    rtl
:
    ; All eligibility checks precede the temporary buffer and visible writes.
    tsc
    sec
    sbc #324
    tcs
    inc a
    sta 113
    sta 89
    clc
    adc #162
    sta 91
    stz 115
    lda 67
    and #$fffe                 ; Initialize only the live row plus read padding.
    tay
    lda 39
@template:
    sta [113],y
    dey
    dey
    bpl @template
    lda 91
    sta 113
    lda 67
    and #$fffe
    tay
    lda 41
@frame_template:
    sta [113],y
    dey
    dey
    bpl @frame_template
    lda 89
    sta 113
    lda 3
    sta 57
    lda 49
    sta 107
@left:
    jsr ss_edge_pixel
    inc 57
    dec 107
    bne @left
    lda 7
    sec
    sbc 49
    sta 57
    lda 49
    sta 107
@right:
    jsr ss_edge_pixel
    inc 57
    dec 107
    bne @right
    lda 103
    eor #$ffff
    sta 79
    lda 105
    eor #$ffff
    sta 81
    stz 119
    lda 103
    cmp #$ff
    beq :+
    inc 119
:
    lda 67
    sta 121
    lda 105
    cmp #$ff
    beq :+
    dec 121
:
    lda 121
    dec a
    dec a
    sta 123
    lda 27
    sta 55
@row:
    lda 39
    sta 93
    lda 89
    sta 113
    lda 55
    cmp 1
    beq @border_row
    inc a
    cmp 5
    bne @row_ready
@border_row:
    lda 41
    sta 93
    lda 91
    sta 113
@row_ready:
    ldy #0
    lda 119
    beq @body
    lda [113],y
    and 103
    sta 83
    lda [59],y
    and 79
    ora 83
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    iny
@body:
    lda 67
    cmp #6
    bcc @words
    ; Only the first/last two bytes can contain a vertical border pixel.
    lda [113],y
    sta [59],y
    iny
    iny
@solid_block:
    tya
    clc
    adc #16
    cmp 123
    bcc @solid_eight
    beq @solid_eight
    bra @solid_words
@solid_eight:
    lda 93
    .repeat 8
        sta [59],y
        iny
        iny
    .endrepeat
    bra @solid_block
@solid_words:
    tya
    inc a
    cmp 123
    bcs @solid_tail
    lda 93
    sta [59],y
    iny
    iny
    bra @solid_words
@solid_tail:
    cpy 123
    bcs @last_pair
    lda 93
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    iny
@last_pair:
    lda [113],y
    sta [59],y
    iny
    iny
    bra @right_edge
@words:
    tya
    inc a
    cmp 121
    bcs @tail
    lda [113],y
    sta [59],y
    iny
    iny
    bra @words
@tail:
    cpy 121
    bcs @right_edge
    lda [113],y
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    iny
@right_edge:
    cpy 67
    bcs @next_row
    lda [113],y
    and 105
    sta 83
    lda [59],y
    and 81
    ora 83
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
@next_row:
    lda 59
    clc
    adc 17
    sta 59
    inc 55
    dec 109
    jne @row
    tsc
    clc
    adc #324
    tcs
    lda #0
    sec
    rtl
ss_no:
    lda #$ffff                 ; Retry the established general implementation.
    clc
    rtl
; Overlay one original border pixel when it survives the clipped rectangle.
ss_edge_pixel:
    lda 57
    eor #$8000
    sta 95
    lda 29
    eor #$8000
    cmp 95
    bcc :+
    bne @done
:
    lda 33
    eor #$8000
    cmp 95
    bcc @done
    beq @done
    lda 57
    sec
    sbc 21
    pha
    and 97
    tax
    lda f:$fe0000+ss_pixels,x
    ldy 53
    cpy #4
    beq :+
    lda f:$fe0000+ss_pixels320,x
:
    and #$ff
    sta 69
    and 41
    sta 71
    lda 69
    eor #$ffff
    sta 69
    pla
    lsr a
    ldx 53
    cpx #4
    bne :+
    lsr a
:
    sec
    sbc 99
    tay
    lda [113],y
    and 69
    ora 71
    sep #$20
.a8
    sta [113],y
    rep #$20
.a16
@done:
    rts
ss_left: .byte $ff,$3f,$0f,$03
ss_right: .byte $ff,$c0,$f0,$fc
ss_left320: .byte $ff,$0f
ss_right320: .byte $ff,$f0
ss_pixels: .byte $c0,$30,$0c,$03
ss_pixels320: .byte $f0,$0f
    .byte 0
