.setcpu "65816"
.macpack longbranch
.export init_icon_vector
.import pixel_shift, multiply32, region_data, put_pixel, prepare_simple_clip, clip_span, clip_span_validated, span_validate_clip
.import cursor_draw_current, cursor_erase_for_draw, icon_packed_draw
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a8
.i8
init_icon_vector:
    ldx #3
@copy:
    lda f:$ff0000+icon_vector,x
    sta f:$e01eb0,x
    dex
    bpl @copy
    rts
icon_vector:
    .byte $5c
    .addr icon_from_ram
    .byte $ff
.a16
.i16
.segment "EXT_TOOLBOX"
; QDAux parses the public icon record, scales its horizontal coordinates for
; 640 mode and calls this native drawing vector with QD's direct pages.
; Packed source bytes are unchanged: a 320-mode nibble becomes two pixels
; in 640 mode. Masking and selection still act on the original nibble.
icon_from_ram:
    tdc
    draw_enter
    lda 125
    sta 95
    stz 97
    ldy #6
@bounds:
    tyx
    lda [95],y
    sta 27,x
    dey
    dey
    bpl @bounds
    lda 27
    sta 23
    lda 29
    sta 25
    ldy #$24
    lda [95],y
    sta 9
    iny
    iny
    lda [95],y
    sta 11
    ldy #$ee
    lda [95],y
    sta 1
    iny
    iny
    lda [95],y
    sta 3
    ldy #$ea
    lda [95],y
    sta 5
    iny
    iny
    lda [95],y
    sta 7
    ldy #$fe
    lda [95],y
    sta 35
    ldy #$e4
    lda [95],y
    sta 37
    ldy #$d2
    lda [95],y
    sta 39
    clip_edge 16,27,1
    clip_edge 18,29,1
    clip_edge 20,31,0
    clip_edge 22,33,0
    clip_edge 8,27,1
    clip_edge 10,29,1
    clip_edge 12,31,0
    clip_edge 14,33,0
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi icon_success
    jeq icon_success
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi icon_success
    jeq icon_success
    jsl $ff0000+cursor_erase_for_draw
    jcs icon_finish
    ldy #$18
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    jsr region_data
    jcs icon_finish
    lda 95
    sta 87
    lda 97
    sta 89
    ldy #$1c
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    jsr region_data
    jcs icon_finish
    lda 95
    sta 91
    lda 97
    sta 93
    jsl $ff0000+prepare_simple_clip
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi icon_empty_clip
    jeq icon_empty_clip
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi icon_empty_clip
    jeq icon_empty_clip
    ldy #2
    lda [9],y
    sta 13
    iny
    iny
    lda [9],y
    sta 15
    iny
    iny
    lda [9],y
    sta 17
    ldy #8
    lda [9],y
    sta 19
    iny
    iny
    lda [9],y
    sta 21
    lda #4
    sta 49
    lda #$0f
    sta 53
    lda [9]
    and #$80
    beq :+
    lda #2
    sta 49
    lda #3
    sta 53
:
    stz 47                      ; Icon masking uses copy, independent of pen mode.
    lda 27
    sta 55
    sec
    sbc 19
    ldx 17
    jsr multiply32
    lda 117
    clc
    adc 13
    sta 59
    lda 119
    adc 15
    sta 61
    lda 27
    sec
    sbc 23
    ldx 39
    jsr multiply32
    lda 117
    clc
    adc 1
    sta 43
    lda 119
    adc 3
    sta 45
    lda 117
    clc
    adc 5
    sta 5
    lda 119
    adc 7
    sta 7
    jsl $fe0000+icon_packed_draw
    bcc @prepare_general_clip
    jmp icon_empty_clip
@prepare_general_clip:
    jsl $ff0000+span_validate_clip
    lda #0
    rol a
    pha
@row:
    lda 29
    sta 99
    sta 57
@pixel:
    lda 127
    bne @regions_inside
    lda 99
    eor #$8000
    sta 117
    lda 57
    eor #$8000
    cmp 117
    bcc @span_ready
    lda 1,s
    beq :+
    jsl $ff0000+clip_span_validated
    bra @span_ready
:
    jsl $ff0000+clip_span
@span_ready:
    lda 101
    jeq @next
@regions_inside:
    lda 57
    sec
    sbc 25
    sta 77
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    pha
    and #1
    eor #1
    asl a
    asl a
    sta 63                      ; Nibble shift: high nibble first.
    pla
    lsr a
    tay
    lda [43],y
    and #$ff
    sta 65
    lda [5],y
    and #$ff
    sta 73
    ldx 63
    beq @nibbles
@shift:
    lsr 65
    lsr 73
    dex
    bne @shift
@nibbles:
    lda 73
    and #$0f
    jeq @next
    sta 75
    lda 65
    and #$0f
    sta 65
    ; Offline gray repeats FF0F / 0FFF in logical icon coordinates.
    lda #$0f
    sta 79
    lda 77
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    and #3
    sta 83
    lda 55
    and #1
    asl a
    eor #2
    cmp 83
    bne @display
    stz 79
@display:
    lda 37
    bit #2
    beq :+
    lda #3
    sta 65
:
    lda 37
    bit #4
    beq :+
    lda 65
    and 79
    sta 65
:
    lda 37
    bit #1
    beq @color_mapping
    lda 65
    beq @selected_white
    lda #0
    bra @selected_store
@selected_white:
    lda #$0f
@selected_store:
    sta 65
@color_mapping:
    lda 35
    bmi @packed
    lda 37
    and #$ff00
    beq @packed
    lda 37
    xba
    and #$0f
    sta 79                     ; Foreground for each zero source component.
    lda 37
    xba
    lsr a
    lsr a
    lsr a
    lsr a
    and 65
    sta 83
    lda 65
    eor #$ffff
    and 79
    ora 83
@mapped:
    sta 65
@packed:
    lda 49
    cmp #4
    beq @pixel_value
    lda 77
    and #1
    bne @pixel_value
    lsr 65
    lsr 65
    lsr 75
    lsr 75
@pixel_value:
    lda 65
    and 53
    sta 69
    lda 75
    and 53
    sta 75
    jeq @next
    cmp 53
    beq @put
    ; A partial mask changes only its selected component bits.
    lda 57
    sec
    sbc 21
    pha
    jsr pixel_shift
    stx 67
    pla
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    tay
    lda [59],y
    and #$ff
    ldx 67
    beq :+
@old_shift:
    lsr a
    dex
    bne @old_shift
:
    and 53
    sta 83
    lda 75
    eor #$ffff
    and 83
    sta 83
    lda 69
    and 75
    ora 83
    sta 69
@put:
    jsr put_pixel
@next:
    inc 57
    lda 57
    cmp 33
    jmi @pixel
    lda 59
    clc
    adc 17
    sta 59
    bcc :+
    inc 61
:
    lda 43
    clc
    adc 39
    sta 43
    bcc :+
    inc 45
:
    lda 5
    clc
    adc 39
    sta 5
    bcc :+
    inc 7
:
    inc 55
    lda 55
    cmp 31
    jmi @row
    pla
    jsl $ff0000+cursor_draw_current
    bra icon_finish
icon_empty_clip:
    jsl $ff0000+cursor_draw_current
    jcs icon_finish
icon_success:
    lda #0
icon_finish:
    draw_finish 0
