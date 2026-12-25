.setcpu "65816"
.macpack longbranch
.include "tool-context.inc"
.export init_rect_vectors, qd_rectangle, draw_region_masked, draw_rectangle_bounds, draw_erase_bounds
.export contains_point, pixel_shift, multiply32, multiply32_long, region_data, put_pixel
.export prepare_simple_clip, fast_clamp, packed_pixel_bits
.export rectangle_port_setup, solid_color_word, packed_pen320
.import special_rectangle_fast, special_solid_fill
.import multiply_small
.import draw_region_spans, draw_region_spans_validated, span_validate_clip, packed_constant_fill, span_clip_contains_rect
.import qd_hide_cursor, qd_show_cursor
.import native_text_resize, phase_shifted_fill
.import cursor_draw_current, cursor_erase_for_draw, unsupported_tool
.include "event-frame.inc"
.segment "TOOLBOX"
.a8
.i8
init_rect_vectors:
    ; TS2 patches three-byte destinations in this 128-entry jump table.
    ; Every entry needs its JML opcode, including not-yet-implemented ones.
    rep #$10
.i16
    ldx #$1fc
@initialize:
    cpx #$114                  ; Preserve the separately initialized QDVersion.
    beq @advance
    lda #$5c
    sta f:$e01e00,x
    lda #.lobyte(unsupported_tool)
    sta f:$e01e01,x
    lda #.hibyte(unsupported_tool)
    sta f:$e01e02,x
    lda #$ff
    sta f:$e01e03,x
@advance:
    dex
    dex
    dex
    dex
    bpl @initialize
    sep #$10
.i8
    ldx #3
@copy:
    lda f:$fe0000+native_hide_vector,x
    sta f:$e01e98,x
    lda f:$fe0000+native_show_vector,x
    sta f:$e01e9c,x
    lda f:$fe0000+text_buffer_vector,x
    sta f:$e01fac,x
    lda f:$ff0000+pattern_vector,x
    sta f:$e01e40,x
    lda f:$ff0000+rectangle_vector,x
    sta f:$e01e0c,x
    lda f:$ff0000+finish_rectangle_vector,x
    sta f:$e01f88,x
    sta f:$e01ea0,x
    lda f:$ff0000+completed_scan_vector,x
    sta f:$e01e90,x
    sta f:$e01e94,x
    lda f:$ff0000+deferred_pattern_vector,x
    sta f:$e01e3c,x
    sta f:$e01ea8,x
    lda f:$ff0000+prepare_pen_vector,x
    sta f:$e01e6c,x
    dex
    bpl @copy
    rts
.segment "ROM_TOOL_EXITS"
native_hide_vector:
    .byte $5c
    .addr native_cursor_hide
    .byte $fe
native_show_vector:
    .byte $5c
    .addr native_cursor_show
    .byte $fe
text_buffer_vector:
    .byte $5c
    .addr native_text_resize
    .byte $fe
.segment "TOOLBOX"
pattern_vector:
    .byte $5c
    .addr pattern_from_ram
    .byte $ff
prepare_pen_vector:
    .byte $5c
    .addr prepare_pen
    .byte $ff
completed_scan_vector:
    .byte $5c
    .addr completed_scan
    .byte $ff
deferred_pattern_vector:
    .byte $5c
    .addr deferred_pattern
    .byte $ff
finish_rectangle_vector:
    .byte $5c
    .addr rectangle_prepared
    .byte $ff
rectangle_vector:
    .byte $5c
    .addr rectangle_from_ram
    .byte $ff
.a16
.i16
qd_rectangle:
    jml $ff0000+rectangle_public
.segment "EXT_TOOLBOX"
pattern_from_ram:
    tdc
    event_enter
    lda 51
    sta 5
    lda 53
    sta 7
    jsr copy_pattern
    ; Native RAM shape wrappers reserve these option bits for their own use.
    ldy #$2ec
    lda [1],y
    and #$87ff
    sta [1],y
    lda #0
    event_finish 0
copy_pattern:
    lda 1
    clc
    adc #$10e
    sta 9
    stz 11
    ldy #30
@copy:
    lda [5],y
    sta [9],y
    dey
    dey
    bpl @copy
    rts
rectangle_public:
    event_enter
    lda 1
    jeq @inactive
    lda 35
    xba
    and #$ff
    sec
    sbc #$53
    ldy #$38
    sta [1],y
    cmp #4
    bne @ordinary
    lda 43
    sta 5
    lda 45
    sta 7
    jsr copy_pattern
    lda 47
    sta 5
    lda 49
    sta 7
    bra @rect
@ordinary:
    lda 43
    sta 5
    lda 45
    sta 7
@rect:
    lda 1
    clc
    adc #$a6
    sta 9
    stz 11
    ldy #6
@copy:
    lda [5],y
    sta [9],y
    dey
    dey
    bpl @copy
    lda 1
    jsl $ff0000+draw_rectangle
    bra @finish
@inactive:
    lda #$0403
@finish:
    ldx 35
    cpx #$5704
    beq @eight
    event_finish 4
@eight:
    event_finish 8
prepare_pen:
    ; The native wrapper caches the mode here; our renderer reads pattern
    ; and mask directly from the selected port rather than a second cache.
    phy
    ldy #$48
    lda [$24],y
    sta $b6
    ply
    rtl
completed_scan:
    ; The complete primitive, including all clipping, ran at scan setup.
    lda #0
    sec
    rtl
deferred_pattern:
    ; Pattern selection is performed directly from the port by our backend.
    rtl
rectangle_prepared:
    lda f:TOOL_LAST_SELECTOR
    cmp #$0c12
    jeq special_rectangle_prepared
@ordinary_shape:
    ; The TS2 standard-shape wrapper uses carry set for a completed shape.
    ; This backend finishes a rectangle here instead of preparing native
    ; ROM scan buffers whose private format Phoenix does not use.
    lda $3a
    cmp #$30
    beq :+
    jml $ff0000+unsupported_tool
:
    tdc
    jsl $ff0000+draw_rectangle_cached
    sec
    rtl
rectangle_from_ram:
    tdc
    jml $ff0000+draw_rectangle

.include "graphics-frame.inc"

draw_region_masked:
    draw_enter
    stz 75
    lda 131
    sta 95
    lda 129
    sta 97
    jsr region_data
    jcs draw_finish_call
    lda 95
    sta 107
    lda 97
    sta 109
    bra draw_rectangle_start
draw_rectangle_cached:
    sec
    bra draw_rectangle_enter
draw_rectangle:
    clc
draw_rectangle_enter:
    draw_enter
    lda 135
    and #1
    sta 75
    stz 107
    stz 109
draw_rectangle_start:
    lda 125
    jeq draw_inactive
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
    lda 125
    sta 95
    ldy #$38
    lda [95],y
    sta 77
rectangle_port_setup:
    ldy #$24
    lda [95],y
    sta 9
    iny
    iny
    lda [95],y
    sta 11
    clip_edge 16,27,1
    clip_edge 18,29,1
    clip_edge 20,31,0
    clip_edge 22,33,0
    clip_edge 8,27,1
    clip_edge 10,29,1
    clip_edge 12,31,0
    clip_edge 14,33,0
    lda 75
    beq @clipped
    ; TS2/QDAux use this temporary clipping rectangle for icon erases,
    ; menu labels and other internal drawing without mutating the port.
    lda 9
    pha
    lda 11
    pha
    lda 125
    sta 9
    stz 11
    clip_edge $1c,27,1
    clip_edge $1e,29,1
    clip_edge $20,31,0
    clip_edge $22,33,0
    pla
    sta 11
    pla
    sta 9
@clipped:
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi draw_success
    jeq draw_success
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi draw_success
    jeq draw_success
    ldy #$72
    lda [9],y
    jmi draw_success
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
    ldy #$44
    lda [9],y
    sta 81                      ; Pen height.
    iny
    iny
    lda [9],y
    sta 79                      ; Pen width.
    lda 77
    bne :+
    lda 81
    jeq draw_success
    lda 79
    jeq draw_success
:
    ; Resolve clipping before deciding which actual bands touch the cursor.
    ldy #$18
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    jsr region_data
    jcs draw_finish_call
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
    jcs draw_finish_call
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
    jmi draw_empty_clip
    jeq draw_empty_clip
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi draw_empty_clip
    jeq draw_empty_clip
    lda 77
    cmp #5
    bne :+
    jsl $fe0000+special_solid_fill
    cmp #0
    jne draw_finish_call
    jsl $ff0000+cursor_draw_current
    jmp draw_finish_call
:
    lda #4
    sta 49
    sta 83                      ; Pattern row bytes in 320 mode.
    lda #$0f
    sta 53
    lda [9]
    and #$80
    beq @pattern
    lda #2
    sta 49
    sta 83
    lda #3
    sta 53
    ldy #$a0
    lda [9],y
    bpl @pattern
    lda #4
    sta 83                      ; Optional 16-pixel-wide 640-mode patterns.
@pattern:
    lda 9
    clc
    adc #$4a
    sta 43
    lda 11
    adc #0
    sta 45
    ldy #$48
    lda [9],y
    sta 47
    lda 77
    cmp #2
    beq @background
    cmp #3
    beq @invert
    cmp #4
    bne @pattern_ready
    lda 125
    clc
    adc #$10e
    sta 43
    stz 45
    stz 47
    bra @pattern_ready
@background:
    lda 9
    clc
    adc #$20
    sta 43
    lda 11
    adc #0
    sta 45
    stz 47
    bra @pattern_ready
@invert:
    lda #2
    sta 47
@pattern_ready:
    jsl $ff0000+fast_rectangle
    bcs @packed_done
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
    jsl $ff0000+cursor_erase_for_draw
    jcs draw_finish_call
    jmp @row
@packed_done:
    cmp #0
    jne draw_finish_call
    jsl $ff0000+cursor_draw_current
    jmp draw_finish_call
@row:
    lda 55
    and #7
    tay
    ; A byte per scan line in the repeating 8-by-8 pen mask.
    tya
    clc
    adc #$6a
    tay
    lda [9],y
    and #$ff
    sta 63
    lda 55
    and #7
    asl a
    ldx 83
    cpx #4
    bne :+
    asl a
:
    sta 85
    lda 29
    sta 57
@pixel:
    lda 77
    jne @mask
    ; Frame only the interior border; a zero pen dimension draws nothing.
    lda 55
    sec
    sbc 1
    cmp 81
    bcc @mask
    lda 5
    sec
    sbc 55
    cmp 81
    bcc @mask
    beq @mask
    lda 57
    sec
    sbc 3
    cmp 79
    bcc @mask
    lda 7
    sec
    sbc 57
    cmp 79
    beq @mask
    jcc @mask
    ; The interior of a frame is never drawn. Jump to the right stroke
    ; instead of visiting every interior pixel, including with complex clips.
    lda 7
    sec
    sbc 79
    jvs @next_pixel
    tax
    eor #$8000
    sta 117
    lda 57
    eor #$8000
    cmp 117
    jcs @next_pixel
    lda 33
    eor #$8000
    cmp 117
    bcc @frame_row_done
    beq @frame_row_done
    stx 57
    jmp @pixel
@frame_row_done:
    jmp @after_pixels
@mask:
    lda 57
    and #7
    tax
    lda f:$ff0000+mask_bits,x
    and 63
    jeq @next_pixel
    lda 127
    bne @regions_inside
    lda 87
    sta 95
    lda 89
    sta 97
    jsr contains_point
    jcc @next_pixel
    lda 91
    sta 95
    lda 93
    sta 97
    jsr contains_point
    jcc @next_pixel
@regions_inside:
    lda 107
    ora 109
    beq @region_clipped
    lda 107
    sta 95
    lda 109
    sta 97
    jsr contains_point
    jcc @next_pixel
@region_clipped:
    lda 77
    cmp #3
    beq @invert_pixel
    lda 57
    and #7
    ldx 49
    cpx #4
    beq @pattern320
    ldx 83
    cpx #4
    bne :+
    lda 57
    and #15
:
    lsr a
@pattern320:
    lsr a
    clc
    adc 85
    tay
    lda [43],y
    and #$ff
    sta 65
    lda 57
    jsr pixel_shift
    stx 67
    lda 65
    ldx 67
    beq :+
@shift_source:
    lsr a
    dex
    bne @shift_source
:
    and 53
    sta 69
    lda 47
    bpl @pixel_value
    lda 69
    eor 53
    sta 69
    bra @pixel_value
@invert_pixel:
    lda 53
    sta 69
@pixel_value:
    jsr put_pixel
@next_pixel:
    inc 57
    lda 57
    cmp 33
    jmi @pixel
@after_pixels:
    inc 55
    lda 59
    clc
    adc 17
    sta 59
    bcc :+
    inc 61
:
    lda 55
    cmp 31
    jmi @row
    jsl $ff0000+cursor_draw_current
    bra draw_finish_call
draw_empty_clip:
    jsl $ff0000+cursor_draw_current
    jcs draw_finish_call
draw_success:
    lda #0
draw_finish_call:
    draw_finish 0
draw_inactive:
    lda #$0403
    bra draw_finish_call

; Internal callers supply a complete 2-/4-bit pixel mask in 53. Compose
; transfer modes directly in its destination byte: no old-pixel extraction.
put_pixel:
    lda 57
    sec
    sbc 21
    pha
    jsr pixel_shift
    stx 67
    pla
    lsr a
    ldx 49
    cpx #2
    bne :+
    lsr a
:
    tay
    lda 69
    and 53
    asl a
    asl a
    asl a
    clc
    adc 67
    tax
    lda f:$fe0000+packed_pixel_bits,x
    and #$ff
    sta 69
    lda [59],y
    and #$ff
    sta 71
    lda 47
    and #3
    beq @copy
    cmp #1
    beq @or
    cmp #2
    beq @xor
    lda 69
    eor #$ffff
    and 71
    bra @store
@or:
    lda 71
    ora 69
    bra @store
@xor:
    lda 71
    eor 69
    bra @store
@copy:
    lda 53
    asl a
    asl a
    asl a
    clc
    adc 67
    tax
    lda f:$fe0000+packed_pixel_bits,x
    eor #$ffff
    and 71
    ora 69
@store:
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    rts

; The pixel image uses packed bytes with its leftmost pixel in the high bits.
pixel_shift:
    ldx 49
    cpx #2
    bne @320
    and #3
    eor #3
    asl a
    tax
    rts
@320:
    and #1
    eor #1
    asl a
    asl a
    tax
    rts
multiply32_long:
    jsr multiply32
    rtl
; Unsigned 16x16 -> 32. Iterate only the smaller operand's live bits.
; Result 117/119; 111/121/123 scratch, X=0 and Y unchanged as before.
multiply32:
    sta 121
    stx 111
    stz 117
    stz 119
    stz 123
    cmp #$100
    bcs @wide_product
    cpx #$100
    bcs @wide_product
    jsl $fe0000+multiply_small
    rts
@wide_product:
    cmp 111
    bcs :+
    pha
    lda 111
    sta 121
    pla
    sta 111
:
    lda 111
    beq @done
@bit:
    lsr 111
    bcc :+
    lda 117
    clc
    adc 121
    sta 117
    lda 119
    adc 123
    sta 119
:
    lda 111
    beq @done
    asl 121
    rol 123
    bra @bit
@done:
    ldx #0
    rts

region_data:
    lda 95
    ora 97
    beq @invalid
    lda [95]
    pha
    ldy #2
    lda [95],y
    sta 97
    pla
    sta 95
    ora 97
    beq @invalid
    lda [95]
    cmp #10
    bcc @invalid
    bit #1
    bne @invalid
    lda #0
    clc
    rts
@invalid:
    lda #$0206
    sec
    rts
; Region bbox rejects most pixels quickly. Complex rows XOR their coverage.
contains_point:
    ldy #2
    lda 55
    eor #$8000
    sta 117
    lda [95],y
    eor #$8000
    cmp 117
    bcc :+
    jne @outside
:
    ldy #6
    lda [95],y
    eor #$8000
    cmp 117
    jcc @outside
    jeq @outside
    ldy #4
    lda 57
    eor #$8000
    sta 117
    lda [95],y
    eor #$8000
    cmp 117
    bcc :+
    jne @outside
:
    ldy #8
    lda [95],y
    eor #$8000
    cmp 117
    jcc @outside
    jeq @outside
    lda [95]
    cmp #10
    beq @inside
    sta 99
    stz 101
    ldy #10
@row:
    cpy 99
    jcs @outside
    lda [95],y
    cmp #$3fff
    beq @done
    sec
    sbc 55
    bpl @maybe_equal
    bra @pairs
@maybe_equal:
    bne @done
@pairs:
    iny
    iny
    cpy 99
    jcs @outside
    lda [95],y
    cmp #$3fff
    beq @next_row
    sta 103
    iny
    iny
    cpy 99
    jcs @outside
    lda [95],y
    sta 105
    lda 57
    sec
    sbc 103
    bmi @pairs
    lda 57
    sec
    sbc 105
    bpl @pairs
    lda 101
    eor #1
    sta 101
    bra @pairs
@next_row:
    iny
    iny
    bra @row
@done:
    lda 101
    jeq @outside
@inside:
    sec
    rts
@outside:
    clc
    rts
mask_bits:
    .byte $80,$40,$20,$10,8,4,2,1

; QDAux SpecialRect uses several scan values ($20/$33/$3F in Finder).
; Only its public selector identifies this operation; A is not a selector.
; Its last public selector distinguishes those two native paths. Work.$38 belongs to
; the previous ordinary shape; interpreting it here can invert the desktop
; instead of filling a menu. Its native RAM frame has a saved D plus both
; RTLs above fillColor, frameColor and rectPtr.
special_rectangle_prepared:
    tdc
    jsl $fe0000+special_rectangle_fast
    cmp #$ffff
    bne :+
    tdc
    jsl $fe0000+special_rectangle_impl
:

    sec
    rtl
.segment "ROM_SPECIAL_OLD"
special_rectangle_impl:
    draw_enter
    lda 125
    sta 1
    stz 3
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ; The wrapper adds one RTL before this 128-local service frame.
    lda 150,s
    jsr solid_color_word
    sta 89
    lda 152,s
    jsr solid_color_word
    sta 87
    ldy #$38
    lda [1],y
    sta 13
    ldy #$44
    lda [5],y
    sta 17
    iny
    iny
    lda [5],y
    sta 19
    iny
    iny
    lda [5],y
    sta 21
    lda 5
    clc
    adc #$4a
    sta 9
    lda 7
    adc #0
    sta 11
    lda 1
    clc
    adc #$10e
    sta 95
    stz 97
    ldy #30
@save:
    tyx
    lda [9],y
    sta 23,x
    lda [95],y
    sta 55,x
    dey
    dey
    bpl @save
    sep #$20
.a8
    lda f:$e100cb
    sta 111
    cmp #$ff
    beq :+
    inc a
:
    sta f:$e100cb
    rep #$20
.a16
    ldy #$38
    lda #4
    sta [1],y
    ldy #30
@fill_pattern:
    lda 89
    sta [95],y
    dey
    dey
    bpl @fill_pattern
    lda 1
    jsl $ff0000+draw_rectangle_cached
    cmp #0
    jne @restore
    ldy #$38
    sta [1],y
    ldy #$48
    sta [5],y
    ldy #$44
    lda #1
    sta [5],y
    lda [5]
    and #$80
    beq :+
    lda #2
    bra @width
:
    lda #1
@width:
    iny
    iny
    sta [5],y
    ldy #30
@frame_pattern:
    lda 87
    sta [9],y
    dey
    dey
    bpl @frame_pattern
    lda 1
    jsl $ff0000+draw_rectangle_cached
@restore:
    sta 107
    ldy #$38
    lda 13
    sta [1],y
    ldy #$44
    lda 17
    sta [5],y
    iny
    iny
    lda 19
    sta [5],y
    iny
    iny
    lda 21
    sta [5],y
    ldy #30
@restore_patterns:
    tyx
    lda 23,x
    sta [9],y
    lda 55,x
    sta [95],y
    dey
    dey
    bpl @restore_patterns
    sep #$20
.a8
    lda 111
    sta f:$e100cb
    rep #$20
.a16
    lda 107
    draw_finish 0
solid_color_word:
    ; SpecialRect uses all four color bits in both display modes. In 640
    ; mode the nibble describes the alternating pair, unlike SetSolidPenPat.
    and #$0f
    sta 99
    asl a
    asl a
    asl a
    asl a
    ora 99
    sta 99
    xba
    ora 99
    rts

.segment "ROM_FAST_DRAW"
; Packed-byte rectangles, patterned pen masks and validated region spans.
; Unsupported streams/nonconstant unaligned patterns retain pixel drawing.
fast_rectangle:
    lda #2
    sta 63                      ; Bit1: all pen-mask pixels; bit0: constant pattern.
    stz 115
    ldy #$6a
    ldx #4
@mask:
    lda [9],y
    cmp #$ffff
    beq :+
    stz 63
:
    ora 115
    sta 115
    iny
    iny
    dex
    bne @mask
    lda 115
    bne :+
    lda #0
    sec
    rtl
:
    ; Pattern identity is stable across this call's frame strips/region bands.
    lda [43]
    sta 75
    lda 83
    asl a
    asl a
    tax
    dex
    ldy #2
@constant_pattern:
    lda [43],y
    cmp 75
    bne @pattern_ready
    iny
    iny
    dex
    bne @constant_pattern
    inc 63
@pattern_ready:
    lda 21
    and #3
    ldx 49
    cpx #2
    beq :+
    lda 21
    and #1
    asl a
:
    asl a
    beq fast_rectangle_ready
    tax
    lda 77
    cmp #3
    beq fast_rectangle_ready   ; InvertRect has no source-pattern phase.
    lda 63
    bit #1
    bne @constant_phase
    lda 49
    cmp #2
    jne fast_fallback
    lda 83
    cmp #2
    jne fast_fallback
    lda 47
    jne fast_fallback
    jml $ff0000+phase_shifted_fill
@constant_phase:
    lda 75
    xba
@rotate_pattern:
    asl a
    adc #0
    dex
    bne @rotate_pattern
    xba
    sta 75
.export fast_rectangle_ready
fast_rectangle_ready:
    lda 107
    ora 109
    bne fast_complex
    lda 127
    beq fast_complex
    lda 77
    jeq fast_frame
    jmp fast_clamp
fast_complex:
    lda 77
    bne @fill
    lda 107
    ora 109
    bne fast_fallback
    jsl $ff0000+span_validate_clip
    bcc fast_fallback
    jml $ff0000+fast_frame
@fill:
    jml $ff0000+draw_region_spans
fast_fallback:
    clc
    rtl
.macro fast_edge source,dest,lower
    ldy #source
    lda dest
    sec
    sbc [95],y
    bvc :+
    eor #$8000
:
    .if lower
        bpl :+
    .else
        bmi :+
    .endif
    lda [95],y
    sta dest
:
.endmacro
fast_clamp:
    ; The caller supplies an already clipped rectangle: either the common
    ; bbox, a clipped frame strip, or an exact validated region band.
    lda 63
    and #1
    sta 109
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jmi fast_complete
    jeq fast_complete
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi fast_complete
    jeq fast_complete
    ; A span's effective rectangle has real coverage, including holes in
    ; complex clipping. Preserve the cursor only for an intersecting band.
    jsl $ff0000+cursor_erase_for_draw
    bcc :+
    sec
    rtl
:
    lda 29
    sec
    sbc 21
    pha
    ldx 49
    cpx #2
    bne @left320
    and #3
    tax
    lda f:$ff0000+left_masks640,x
    bra @left_mask
@left320:
    and #1
    tax
    lda f:$ff0000+left_masks320,x
@left_mask:
    and #$ff
    sta 103
    pla
    jsr fast_byte_index
    sta 99
    lda 33
    sec
    sbc 21
    pha
    ldx 49
    cpx #2
    bne @right320
    and #3
    tax
    lda f:$ff0000+right_masks640,x
    bra @right_mask
@right320:
    and #1
    tax
    lda f:$ff0000+right_masks320,x
@right_mask:
    and #$ff
    sta 105
    pla
    dec a
    jsr fast_byte_index
    sta 101
    lda 21
    jsr fast_byte_index
    sta 113
    lda 83
    dec a
    sta 111
    lda 27
    sta 55
    sec
    sbc 19
    ldx 17
    jsr multiply32
    ; multiply32 owns 111..123; restore the persistent pattern phase/mask.
    lda 117
    clc
    adc 13
    sta 59
    lda 119
    adc 15
    sta 61
    lda 21
    jsr fast_byte_index
    sta 113
    lda 83
    dec a
    sta 111
    lda 107
    pha
    lda 111
    pha
    lda 113
    pha
    jsl $fe0000+packed_constant_fill
    pla
    sta 113
    pla
    sta 111
    pla
    sta 107
    jcs fast_complete
ffc_row:
    lda 63
    bit #2
    beq @partial_mask
    lda #$ff
    bra @mask_ready
@partial_mask:
    lda 55
    and #7
    clc
    adc #$6a
    tay
    lda [9],y
    and #$ff
@mask_ready:
    sta 65
    jeq fast_fill_next_row
    cmp #$ff
    beq @pen_phase_ready
    lda 21
    and #3
    ldx 49
    cpx #2
    beq :+
    lda 21
    and #1
:
    tax
    lda 65
@rotate_pen:
    cpx #0
    beq @rotated_pen
    cmp #$80
    rol a
    and #$ff
    dex
    bra @rotate_pen
@rotated_pen:
    sta 65
@pen_phase_ready:
    lda 55
    and #7
    asl a
    ldx 83
    cpx #4
    bne :+
    asl a
:
    sta 85
    lda 65
    cmp #$ff
    bne ffc_masked_bytes
    lda 47
    bne ffc_masked_bytes
    jsr fast_fill_copy_row
    jmp fast_fill_next_row
ffc_masked_bytes:
    lda 99
    sta 57
ffc_byte:
    lda #$ff
    sta 117
    lda 57
    cmp 99
    bne :+
    lda 103
    sta 117
:
    lda 57
    cmp 101
    bne :+
    lda 105
    and 117
    sta 117
:
    lda 65
    cmp #$ff
    beq :+
    jsr ffc_pen_byte
    sta 117
    jeq ffc_next_byte
:
    lda 77
    cmp #3
    beq ffc_invert
    lda 109
    beq @row_pattern
    lda 57
    clc
    adc 113
    and #1
    beq :+
    lda 75
    xba
    bra @source_byte
:
    lda 75
    bra @source_byte
@row_pattern:
    lda 57
    clc
    adc 113
    and 111
    clc
    adc 85
    tay
    lda [43],y
@source_byte:
    and #$ff
    ldx 47
    bpl :+
    eor #$ff
:
    sta 69
    bra ffc_destination
ffc_invert:
    lda #$ff
    sta 69
ffc_destination:
    ldy 57
    lda [59],y
    and #$ff
    sta 71
    lda 47
    and #3
    beq ffc_copy
    cmp #1
    beq ffc_or
    cmp #2
    beq ffc_xor
    lda 69
    eor #$ff
    and 71
    bra ffc_combine
ffc_or:
    lda 69
    ora 71
    bra ffc_combine
ffc_xor:
    lda 69
    eor 71
    bra ffc_combine
ffc_copy:
    lda 69
ffc_combine:
    and 117
    sta 69
    lda 117
    eor #$ff
    and 71
    ora 69
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
ffc_next_byte:
    inc 57
    lda 57
    cmp 101
    jcc ffc_byte
    jeq ffc_byte
fast_fill_next_row:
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
    jmi ffc_row
fast_complete:
    lda #0
    sec
    rtl
fast_byte_index:
    lsr a
    ldx 49
    cpx #2
    bne :+
    lsr a
:
    rts
.segment "ROM_QD_ACCEL"
; Expand one 8-pixel pen-mask row at this byte's absolute X phase.
ffc_pen_byte:
    lda 57
    clc
    adc 113
    ldx 49
    cpx #4
    beq @320
    and #1
    beq @high
    lda 65
    and #$0f
    bra @640_index
@high:
    lda 65
    lsr a
    lsr a
    lsr a
    lsr a
@640_index:
    tax
    lda f:$fe0000+packed_pen640,x
    and 117
    rts
@320:
    and #3
    sta 119
    lda 65
    asl a
    asl a
    ora 119
    tax
    lda f:$fe0000+packed_pen320,x
    and 117
    rts

.segment "ROM_FAST_DRAW"
left_masks640: .byte $ff,$3f,$0f,$03
right_masks640: .byte $ff,$c0,$f0,$fc
left_masks320: .byte $ff,$0f
right_masks320: .byte $ff,$f0
.segment "EXT_TOOLBOX"

.segment "ROM_QD_ACCEL"
; Copy-mode interior: repeat the 2/4-byte pattern using word stores. The
; independently masked edge bytes retain pixels outside the rectangle.
fast_fill_copy_row:
    lda 101
    inc a
    sta 67
    lda 105
    cmp #$ff
    beq :+
    dec 67
:
    lda 99
    sta 57
    lda 103
    cmp #$ff
    beq @prepare
    ldx 99
    cpx 101
    bne :+
    and 105
:
    jsr fast_fill_edge
    inc 57
    lda 57
    cmp 101
    bcc @prepare
    beq @prepare
    rts
@prepare:
    lda 57
    jsr fast_pattern_word
    sta 69
    lda 57
    inc a
    inc a
    jsr fast_pattern_word
    sta 71
    ldy 57
@words:
    tya
    inc a
    cmp 67
    bcs @remainder
    lda 69
    sta [59],y
    iny
    iny
    tya
    inc a
    cmp 67
    bcs @remainder
    lda 71
    sta [59],y
    iny
    iny
    bra @words
@remainder:
    sty 57
    cpy 67
    bcs @last
    lda #$ff
    jsr fast_fill_edge
    inc 57
@last:
    lda 57
    cmp 101
    bne @done
    lda 105
    jsr fast_fill_edge
@done:
    rts
fast_fill_edge:
    sta 65
    lda 57
    jsr fast_pattern_word
    and 65
    sta 117
    ldy 57
    lda 65
    eor #$ff
    and [59],y
    ora 117
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    rts
fast_pattern_word:
    ldx 109
    beq @general
    clc
    adc 113
    and #1
    beq @even
    lda 75
    xba
    rts
@even:
    lda 75
    rts
@general:
    sta 119
    clc
    adc 113
    and 111
    clc
    adc 85
    tay
    lda [43],y
    and #$ff
    sta 117
    lda 119
    inc a
    clc
    adc 113
    and 111
    clc
    adc 85
    tay
    lda [43],y
    and #$ff
    xba
    ora 117
    rts

.segment "ROM_QD_ACCEL"
; FrameRect is four disjoint patterned strips. Corners belong to top/bottom
; only, so XOR and other transfer modes touch each pixel exactly once.
fast_frame:
    lda 127
    sta 73                      ; Simple or complex clip, stable across strips.
    lda 79
    jmi fast_fallback
    lda 81
    jmi fast_fallback
    lda 5
    sec
    sbc 1
    jvs fast_fallback
    lda 7
    sec
    sbc 3
    jvs fast_fallback
    lda 1
    clc
    adc 81
    jvs fast_fallback
    pha                       ; inner top
    lda 5
    sec
    sbc 81
    jvs ff_bad2
    pha                       ; inner bottom
    lda 3
    clc
    adc 79
    jvs ff_bad4
    pha                       ; inner left
    lda 7
    sec
    sbc 79
    jvs ff_bad6
    pha                       ; inner right
    lda 5,s
    sec
    sbc 7,s
    jvs ff_full
    jmi ff_full
    jeq ff_full
    lda 1,s
    sec
    sbc 3,s
    jvs ff_full
    jmi ff_full
    jeq ff_full
    ; Preserve the effective bbox, including QDAux's temporary cached
    ; port rectangle. Rebuilding strips must never widen that clipping.
    lda 27
    pha
    lda 29
    pha
    lda 31
    pha
    lda 33
    pha
    lda #1
    sta 77
    lda 1
    sta 27
    lda 3
    sta 29
    lda 15,s
    sta 31
    lda 7
    sta 33
    jsr ff_strip
    cmp #0
    bne ff_error
    lda 13,s
    sta 27
    lda 3
    sta 29
    lda 5
    sta 31
    lda 7
    sta 33
    jsr ff_strip
    cmp #0
    bne ff_error
    lda 15,s
    sta 27
    lda 3
    sta 29
    lda 13,s
    sta 31
    lda 11,s
    sta 33
    jsr ff_strip
    cmp #0
    bne ff_error
    lda 15,s
    sta 27
    lda 9,s
    sta 29
    lda 13,s
    sta 31
    lda 7
    sta 33
    jsr ff_strip
    cmp #0
    bne ff_error
    pla
    pla
    pla
    pla
    pla
    pla
    pla
    pla
    lda #0
    sec
    rtl
ff_error:
    tax
    .repeat 8
        pla
    .endrepeat
    txa
    sec
    rtl
ff_full:
    pla
    pla
    pla
    pla
    lda #1
    sta 77
    lda 73
    bne :+
    stz 109
    jml $ff0000+draw_region_spans_validated
:
    jml $ff0000+fast_clamp
ff_bad6:
    pla
ff_bad4:
    pla
ff_bad2:
    pla
    jml $ff0000+fast_fallback
.macro ff_stack_edge offset,dest,lower
    lda offset,s
    eor #$8000
    sta 117
    lda dest
    eor #$8000
    cmp 117
    .if lower
        bcs :+
    .else
        bcc :+
    .endif
    lda offset,s
    sta dest
:
.endmacro
ff_strip:
    ; The saved effective bbox already includes port/image/region clipping.
    ff_stack_edge 9,27,1
    ff_stack_edge 7,29,1
    ff_stack_edge 5,31,0
    ff_stack_edge 3,33,0
    lda 91
    sta 95
    lda 93
    sta 97
    lda 73
    bne @simple
    stz 109
    jsl $ff0000+draw_region_spans_validated
    rts
@simple:
    jsl $ff0000+fast_clamp
    rts

.segment "ROM_QD_ACCEL"
; All renderers use a graphics frame. 127 held entry A, copied to WAP125
; on entry, and is overwritten with the error on exit. While drawing it can
; hold the rectangular-clip flag, avoiding two point tests per pixel.
prepare_simple_clip:
    lda #1
    sta 127
    lda 87
    sta 95
    lda 89
    sta 97
    ldx #2
@region:
    lda [95]
    cmp #10
    beq :+
    stz 127
:
    fast_edge 2,27,1
    fast_edge 4,29,1
    fast_edge 6,31,0
    fast_edge 8,33,0
    dex
    beq @done
    lda 91
    sta 95
    lda 93
    sta 97
    bra @region
@done:
    lda 127
    bne :+
    jml $fe0000+span_clip_contains_rect
:
    rtl

.segment "ROM_PIXEL_TABLES"
; Byte-indexed packed value/phase table, shared by all pixel transfer modes.
; A trailing byte permits a harmless 16-bit fetch at the final entry.
packed_pixel_bits:
    .repeat 16, value
        .repeat 8, shift
            .byte (value << shift) & $ff
        .endrepeat
    .endrepeat
    .byte 0

.segment "ROM_PEN_MASK_TABLES"
packed_pen320:
    .repeat 256, value
        .repeat 4, phase
            .byte (((value >> (6-2*phase)) & 2)*$78) | (((value >> (6-2*phase)) & 1)*$0f)
        .endrepeat
    .endrepeat
packed_pen640:
    .repeat 16, value
        .byte ((value & 8)*24) | ((value & 4)*12) | ((value & 2)*6) | ((value & 1)*3)
    .endrepeat
    .byte 0

.segment "ROM_QD_ACCEL"
; Private line backend: A=WAP, X=bank-zero bounds pointer. Keep native WAP
; shape/mode scratch untouched and avoid a public rectangle service frame.
draw_erase_bounds:
    sec
    bra bounds_enter
draw_rectangle_bounds:
    clc
bounds_enter:
    draw_enter
    stz 75
    stz 107
    stz 109
    stx 95
    stz 97
    ldy #6
@bounds:
    tyx
    lda [95],y
    sta 1,x
    sta 27,x
    dey
    dey
    bpl @bounds
    lda 135
    and #1
    inc a
    sta 77
    lda 125
    sta 95
    jmp rectangle_port_setup

; Native font renderers bracket direct writes with the QD cursor hooks.
; Conservatively shield the complete draw and balance nested/hidden cursors.
.segment "ROM_TOOL_EXITS"
native_cursor_hide:
    tdc
    jml $ff0000+qd_hide_cursor
native_cursor_show:
    tdc
    jml $ff0000+qd_show_cursor
