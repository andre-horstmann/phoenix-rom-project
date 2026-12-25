.setcpu "65816"
.macpack longbranch
.export qd_draw_char, qd_draw_string, qd_draw_cstring, qd_draw_text
.import pixel_shift, multiply32, region_data, put_pixel, prepare_simple_clip, clip_span, clip_span_validated, span_validate_clip
.import cursor_draw_current, cursor_erase_for_draw, text_packed_draw, text_fast_metrics
.import text_string_begin, text_string_end,text_run_next,text_run_clip,text_run_cursor
.export char_begin,draw_char_return
.include "event-frame.inc"
.include "graphics-frame.inc"
.include "tool-context.inc"
.segment "TOOLBOX"
.a16
.i16
qd_draw_char:
    jml $ff0000+draw_char_impl
qd_draw_string:
qd_draw_cstring:
qd_draw_text:
    jml $fe0000+draw_string_impl
.segment "ROM_TEXT_STRING"
draw_string_impl:
    event_enter
    stz 25
    lda 1
    jeq string_inactive
    lda 35
    sta 13
    cmp #$a704
    beq @text
    lda 43
    sta 5
    lda 45
    sta 7
    lda #$ffff
    sta 9
    lda 13
    cmp #$a504
    bne @ready
    lda [5]
    and #$ff
    sta 9
    jsr next_character
    bra @ready
@text:
    lda 43
    sta 9
    lda 45
    sta 5
    lda 47
    sta 7
@ready:
    stz 11                     ; Direct sibling calls require live canonical guards.
    stz 23
    ldy #$24
    lda [1],y
    sta 19
    iny
    iny
    lda [1],y
    sta 21
    jsl $fe0000+text_string_begin
    jcs string_finish
@loop:
    lda 9
    jeq string_success
    lda [5]
    and #$ff
    sta 17
    ldx 13
    cpx #$a604
    bne :+
    cmp #0
    jeq string_success
:
    lda 11
    beq @public_char
    .repeat 30
        pea 0                  ; Call-local clip/font metadata, never global.
    .endrepeat
    lda 17
    pha
    lda #$a404
    sta f:TOOL_LAST_SELECTOR
    ldx #$ffff                  ; Private shared-frame marker, never public ABI.
    lda 1
    ldy #0
    jsl $ff0000+draw_char_run
    sta 31
    tsc
    clc
    adc #60
    tcs
    lda 31
    jmp string_finish
@public_char:
    lda 17
    pha
    ldx #$a404
    jsl $e10000
    jcs string_finish
    ; Fractional word spacing is accumulated across the complete string.
    lda 17
    cmp #$20
    bne :+
    ldy #$84
    lda [19],y
    clc
    adc 23
    sta 23
    bcc :+
    ldy #$42
    lda [19],y
    inc a
    sta [19],y
:
    jsr next_character
    dec 9
    jmp @loop
string_success:
    lda #0
string_finish:
    jsl $fe0000+text_string_end
    ldx 13
    cpx #$a704
    beq @six
    event_finish 4
@six:
    event_finish 6
string_inactive:
    lda 35
    sta 13
    lda #$0403
    jmp string_finish
next_character:
    inc 5
    bne :+
    inc 7
:
    rts

.segment "EXT_TOOLBOX"
draw_char_impl:
    draw_enter
    stz 51                      ; Public entry resolves every live metrics hook.
    bra char_begin
; The enclosing DrawString verified dispatcher, DrawChar, all metrics and WAP.
; SEI plus the allocation-free canonical glyph path keeps that proof local.
draw_char_run:
    draw_enter
    lda #1
    sta 51
char_begin:
    lda 125
    jeq char_inactive
    sta 95
    stz 97
    ldy #$24
    lda [95],y
    sta 9
    iny
    iny
    lda [95],y
    sta 11
    lda 139,s
    and #$ff
    sta 43
    jsl $fe0000+text_fast_metrics
    bcc :+
    jmp char_clip_start
:
    lda 43
    pea 0
    pha
    ldx #$a804
    jsl $e10000
    sta 77
    pla
    sta 85
    lda 77
    jne char_finish
    ; Bounds include the background, advance and synthesized font faces.
    lda 43
    pha
    pea 0
    tdc
    clc
    adc #27
    pha
    ldx #$ac04
    jsl $e10000
    jcs char_finish
    ldy #$40
    lda [9],y
    sta 25                      ; Baseline Y.
    iny
    iny
    lda [9],y
    sta 51                      ; Pen X before the character.
    ldy #$80
    lda [9],y
    sta 79
    ldy #$7c
    lda [9],y
    sta 81
    ldy #$82
    lda [9],y
    sta 77
    and #3
    sta 47
    ldy #$8c
    lda [9],y
    sta 73
    iny
    iny
    lda [9],y
    sta 75
    ldy #$74
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    lda [95]
    pha
    ldy #2
    lda [95],y
    sta 37
    pla
    sta 35
    sta 95
    lda 37
    sta 97
    lda [95]
    asl a
    clc
    adc 35
    sta 35
    bcc :+
    inc 37
:
    lda 35
    sta 95
    lda 37
    sta 97
    ldy #18
    lda [95],y
    sta 63                      ; Unstyled ascent, for locating the strike.
    iny
    iny
    lda [95],y
    sta 65                      ; Unstyled descent.
    ldy #24
    lda [95],y
    asl a
    sta 83                      ; Strike bytes per row.
    ldy #2
    lda [95],y
    sta 1
    iny
    iny
    lda [95],y
    sta 3
    ldy #16
    lda [95],y
    asl a
    clc
    adc #16
    clc
    adc 35
    sta 95
    lda 37
    adc #0
    sta 97                      ; Offset/width table.
    lda 43
    cmp 1
    bcc @missing
    cmp 3
    bcc @index
    beq @index
@missing:
    lda 3
    inc a
@index:
    sec
    sbc 1
    asl a
    sta 7
    tay
    lda [95],y
    cmp #$ffff
    beq @missing
    xba
    and #$ff
    sta 23
    ; Turn character offset + kernMax into a destination image origin.
    lda 35
    sta 99
    lda 37
    sta 101
    ldy #8
    lda [99],y
    clc
    adc 23
    clc
    adc 51
    sta 23
    lda 25
    sec
    sbc 63
    sta 25                      ; Top of the unstyled glyph image.
    lda 3
    sec
    sbc 1
    clc
    adc #3
    asl a
    sta 5
    lda 95
    sec
    sbc 5
    sta 95
    lda 97
    sbc #0
    sta 97                      ; Location table.
    ldy 7
    lda [95],y
    sta 43                      ; First glyph bit in every strike row.
    iny
    iny
    lda [95],y
    sec
    sbc 43
    sta 45                      ; Glyph image width.
    lda 35
    clc
    adc #26
    sta 39
    lda 37
    adc #0
    sta 41                      ; Font strike pointer.
char_clip_start:
    ldx 131
    cpx #$ffff
    bne char_clip_uncached
    lda 149
    cmp #1
    bne char_clip_uncached
    .repeat 4, edge
        lda 27+edge*2
        sec
        sbc 141+edge*2
        bvc :+
        eor #$8000
:
        .if edge < 2
            bpl :+
        .else
            bmi :+
        .endif
        lda 141+edge*2
        sta 27+edge*2
:
    .endrepeat
    jmp char_clip_nonempty
char_clip_uncached:
    ; Only the actual destination and its two regions constrain the pixels.
    clip_edge 16,27,1
    clip_edge 18,29,1
    clip_edge 20,31,0
    clip_edge 22,33,0
    clip_edge 8,27,1
    clip_edge 10,29,1
    clip_edge 12,31,0
    clip_edge 14,33,0
char_clip_nonempty:
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi char_advance
    jeq char_advance
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi char_advance
    jeq char_advance
    ldy #$72
    lda [9],y
    jmi char_advance
    jsl $ff0000+cursor_erase_for_draw
    jcs char_finish
    ldx 131
    cpx #$ffff
    bne char_clip_regions
    lda 149
    cmp #1
    bne char_clip_regions
    sta 127
    jmp char_clip_ready
char_clip_regions:
    ldy #$18
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    jsr region_data
    jcs char_finish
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
    jcs char_finish
    lda 95
    sta 91
    lda 97
    sta 93
    jsl $ff0000+prepare_simple_clip
    ldx 131
    cpx #$ffff
    bne char_clip_ready
    jsl $fe0000+text_run_clip
char_clip_ready:
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi char_empty_clip
    jeq char_empty_clip
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi char_empty_clip
    jeq char_empty_clip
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
    jsl $fe0000+text_packed_draw
    bcc @prepare_general_clip
    jmp char_empty_clip
@prepare_general_clip:
    jsl $ff0000+span_validate_clip
    lda #0
    rol a
    pha
@row:
    ; Normal text with rectangular clipping samples a strike row once.
    ; Complex clips reuse 99/101 as a horizontal coverage-run cache.
    lda 127
    bne @plain_row
    lda 29
    sta 99
    bra @row_ready
@plain_row:
    lda 79
    and #$1f
    bne @row_ready
    stz 101
    lda 55
    sec
    sbc 25
    bmi @row_ready
    sta 117
    lda 63
    clc
    adc 65
    cmp 117
    beq @row_ready
    bcc @row_ready
    ldx 117
    lda #0
@strike_row:
    cpx #0
    beq @strike_ready
    clc
    adc 83
    dex
    bra @strike_row
@strike_ready:
    sta 99
    inc 101
@row_ready:
    lda 29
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
    jeq @next_pixel
@regions_inside:
    lda 127
    beq @styled
    lda 79
    and #$1f
    bne @styled
    jsr plain_pixel
    bra @sampled
@styled:
    jsr styled_pixel
@sampled:
    sta 69
    lda 77
    bit #4
    beq @two_colors
    bpl :+
    lda 69
    eor #1
    sta 69
:
    lda 69
    jeq @next_pixel
    lda 73
    bra @color
@two_colors:
    lda 69
    beq @background
    lda 73
    bra @color
@background:
    lda 75
@color:
    sta 69
    lda 81
    bit #4
    beq @solid_color
    lda 57
    sec
    sbc 21
    pha
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    and #1
    beq :+
    lda 69
    xba
    sta 69
:
    pla
    jsr pixel_shift
    lda 69
    and #$ff
    cpx #0
    beq @value_ready
@color_shift:
    lsr a
    dex
    bne @color_shift
    bra @value_ready
@solid_color:
    lda 69
@value_ready:
    and 53
    sta 69
    lda 77
    bit #4
    bne @put
    bpl @put
    lda 69
    eor 53
    sta 69
@put:
    ; The shared pixel writer uses local 65 as scratch. Here that word is
    ; the font descent; losing it cropped low-ascent control glyphs to 3 rows.
    lda 65
    pha
    jsr put_pixel
    pla
    sta 65
@next_pixel:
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
    inc 55
    lda 55
    cmp 31
    jmi @row
    pla
char_empty_clip:
    jsl $fe0000+text_run_cursor
    jcs char_finish
char_advance:
    ldy #$42
    lda 51
    clc
    adc 85
    sta [9],y
    lda #0
char_finish:
    sta 127
    ldx 131
    cpx #$ffff
    bne draw_char_return
    lda 127
    bne draw_char_return
    jml $fe0000+text_run_next
draw_char_return:
    lda 127
    draw_finish 2
char_inactive:
    lda #$0403
    bra char_finish

.segment "ROM_FAST_DRAW"
; Unstyled text can reuse the strike row across all destination pixels.
; These locals remain private because this path requires rectangular regions.
plain_pixel:
    lda 101
    beq @outside
    lda 57
    sec
    sbc 23
    bmi @outside
    cmp 45
    bcs @outside
    clc
    adc 43
    sta 119
    lsr a
    lsr a
    lsr a
    clc
    adc 99
    tay
    lda [39],y
    and #$ff
    sta 117
    lda 119
    and #7
    tax
    lda f:$ff0000+font_masks,x
    and 117
    beq @outside
    lda #1
    rts
@outside:
    lda #0
    rts

.segment "EXT_TOOLBOX"
; Return one monochrome foreground pixel, including standard synthetic faces.
; Sample coordinates are relative to the glyph image, not its advance width.
styled_pixel:
    lda 57
    sec
    sbc 23
    sta 107
    lda 55
    sec
    sbc 25
    sta 109
    jsr face_pixel
    sta 111
    lda 79
    bit #$10
    beq @underline
    dec 107
    dec 109
    jsr face_pixel
    ora 111
    sta 111
    inc 107
    inc 109
@underline:
    lda 79
    bit #4
    beq @result
    lda 109
    cmp 63
    bne @result
    lda 57
    sec
    sbc 51
    bmi @result
    cmp 85
    bcs @result
    lda #1
    sta 111
@result:
    lda 111
    rts
; Outline is the eight-neighbour dilation of the italic/bold glyph minus its
; interior. Shadow reuses the same face translated by one destination pixel.
face_pixel:
    jsr bold_pixel
    sta 113
    lda 79
    bit #8
    beq @result
    stz 115
    lda 107
    pha
    lda 109
    pha
    dec 107
    dec 109
    jsr outline_sample
    inc 107
    jsr outline_sample
    inc 107
    jsr outline_sample
    inc 109
    jsr outline_sample
    inc 109
    jsr outline_sample
    dec 107
    jsr outline_sample
    dec 107
    jsr outline_sample
    dec 109
    jsr outline_sample
    pla
    sta 109
    pla
    sta 107
    lda 113
    eor #1
    and 115
    rts
@result:
    lda 113
    rts
outline_sample:
    jsr bold_pixel
    ora 115
    sta 115
    rts
bold_pixel:
    jsr raw_pixel
    sta 121
    lda 79
    bit #1
    beq @result
    dec 107
    jsr raw_pixel
    inc 107
    ora 121
    rts
@result:
    lda 121
    rts
raw_pixel:
    lda 109
    bmi @outside
    sta 117
    lda 63
    clc
    adc 65
    cmp 117
    beq @outside
    bcc @outside
    lda 79
    bit #2
    beq @x
    lda 63
    dec a
    sec
    sbc 109
    bpl :+
    lda #0
:
    lsr a
    sta 117
    lda 107
    sec
    sbc 117
    bra @check_x
@x:
    lda 107
@check_x:
    bmi @outside
    cmp 45
    bcs @outside
    clc
    adc 43
    sta 119
    lsr a
    lsr a
    lsr a
    sta 117
    lda 109
    sta 123
    lda 83
    ; Row multiplication uses only scratch 117/119/121/123 in the generic
    ; helper, so use a bounded repeated addition here to retain the bit index.
    stz 123
    ldx 109
@row_offset:
    cpx #0
    beq @address
    clc
    adc 123
    sta 123
    lda 83
    dex
    bra @row_offset
@address:
    lda 123
    clc
    adc 117
    tay
    lda [39],y
    and #$ff
    sta 117
    lda 119
    and #7
    tax
    lda f:$ff0000+font_masks,x
    and 117
    beq @outside
    lda #1
    rts
@outside:
    lda #0
    rts
font_masks:
    .byte $80,$40,$20,$10,8,4,2,1
