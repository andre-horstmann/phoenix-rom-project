; Normal, bold and outlined glyphs: expand monochrome rows to packed pixels.
.setcpu "65816"
.macpack longbranch
.export text_packed_draw
.import text_word_prepare, text_word_row, outlined_text_row, text_narrow_words
.import text_run_metrics,text_run_cache_metrics
.import clip_span, clip_span_validated, span_validate_clip, packed_pixel_bits
.segment "ROM_TEXT_PACKED"
.a16
.i16
; Graphics frame at D. Stack: width high1/low3, background5, foreground7, clip9.
; Word-row flag11, font-strike row offset13 and original image X15 complete it.
; No call-local state survives a draw; live clipping is queried per run.
text_packed_draw:
    lda 79
    and #$1e
    beq @face_ready
    cmp #8                     ; Outline, optionally bold; other faces keep pixels.
    jne tp_fallback
    lda 23
    cmp #$8000
    jeq tp_fallback
@face_ready:
    lda 45
    cmp #25
    jcs tp_fallback
    lda 79
    bit #8
    beq :+
    .repeat 7
        pea 0                   ; Only outline faces need rolling source rows.
    .endrepeat
:
    lda 23
    pha                         ; Restore the unstyled image origin on exit.
    lda 79
    bit #8
    beq :+
    dec 23                      ; Cache bit zero now represents outline's x=-1.
:
    pea 0                       ; Current source-row byte offset, never shared.
    pea 0                       ; Word-row eligibility flag below glyph context.
    lda 127
    bne @simple_clip
    jsl $ff0000+span_validate_clip
    lda #0
    rol a
    bra @clip_ready
@simple_clip:
    lda #1
@clip_ready:
    pha
    lda 49
    eor #6
    dec a
    sta 37
    lda 81
    bit #4
    beq @solid_colors
    lda 73
    pha
    lda 75
    bra @colors_ready
@solid_colors:
    lda 73
    jsr tp_color
    pha
    lda 77
    bit #4
    beq @background_color
    lda #0                     ; ForeCopy never consumes the background word.
    bra @colors_ready
@background_color:
    lda 75
    jsr tp_color
@colors_ready:
    pha
    lda 45
    asl a
    asl a
    tax
    lda f:$fe0000+tp_width_masks+2,x
    pha
    lda f:$fe0000+tp_width_masks,x
    pha
    jsr text_word_prepare
    bcc :+
    lda #1
    sta 11,s
:
    ; Resolve a clipped first row once, rather than multiplying its index
    ; by the strike pitch again for every scanline of every DrawChar call.
    lda 55
    sec
    sbc 25
    bmi @empty_offset
    beq @empty_offset
    sta 117
    lda 63
    clc
    adc 65
    cmp 117
    beq @empty_offset
    bcc @empty_offset
    ldx 117
    lda #0
@first_strike_row:
    cpx #0
    beq @strike_offset_ready
    clc
    adc 83
    dex
    bra @first_strike_row
@empty_offset:
    lda #0
@strike_offset_ready:
    sta 13,s
    lda 11,s
    beq :+
    jsl $fe0000+text_narrow_words
    jcs tp_cleanup
:
    jmp tp_row
tp_fallback:
    clc
    rtl
; Repeat one logical color across a packed byte.
tp_color:
    and 53
    asl a
    tax
    lda 49
    cmp #4
    beq @320
    lda f:$fe0000+tp_colors640,x
    rts
@320:
    lda f:$fe0000+tp_colors320,x
    rts
tp_colors640: .word $0000,$5555,$aaaa,$ffff
tp_colors320:
    .repeat 16, color
        .word color*$1111
    .endrepeat
tp_row:
    lda 79
    bit #8
    beq @ordinary_row
    lda 1,s
    sta 13
    lda 3,s
    sta 15
    jsl $fe0000+outlined_text_row
    jmp tp_row_ready
@ordinary_row:
    stz 1
    stz 3
    stz 7
    lda 55
    sec
    sbc 25
    bmi tp_row_ready
    sta 117
    lda 63
    clc
    adc 65
    cmp 117
    beq tp_row_ready
    bcc tp_row_ready
    lda 13,s
    sta 1
    lda 43
    lsr a
    lsr a
    lsr a
    clc
    adc 1
    tay
    lda [39],y
    xba
    sta 3
    lda 43
    and #7
    tax
    clc
    adc 45
    cmp #17
    bcc @align
    iny
    iny
    lda [39],y
    xba
    sta 7
@align:
    cpx #0
    beq @aligned
    asl 7
    rol 3
    dex
    bra @align
@aligned:
    lda 3
    and 1,s
    sta 3
    lda 7
    and 3,s
    sta 7
    lda 79
    bit #1
    beq tp_row_ready
    lda 3
    lsr a
    sta 117
    lda 7
    ror a
    ora 7
    sta 7
    lda 117
    ora 3
    sta 3
tp_row_ready:
    ; Four consecutive source bytes permit an indexed two-byte bit window.
    ; Keep a zero guard after the cached glyph, including the bold extension.
    lda 3
    xba
    sta 3
    lda 7
    xba
    sta 5
    stz 7
    lda 11,s
    beq :+
    jsr text_word_row
    jmp tp_advance_row
:
    lda 29
    sta 57
tp_run:
    lda 33
    sta 35
    lda 127
    bne tp_byte
    lda 9,s
    beq :+
    jsl $ff0000+clip_span_validated
    bra @span_ready
:
    jsl $ff0000+clip_span
@span_ready:
    lda 99
    eor #$8000
    sta 117
    lda 33
    eor #$8000
    cmp 117
    bcc :+
    lda 99
    sta 35
:
    lda 101
    bne tp_byte
    lda 35
    sta 57
    jmp tp_next_run
tp_byte:
    lda 57
    sec
    sbc 21
    pha
    and 37
    sta 67
    tax
    lda 57
    sec
    sbc 67
    sta 69                      ; Absolute X at the byte's first pixel.
    clc
    adc 37
    inc a
    cmp 35
    bmi :+
    lda 35
:
    sta 1                       ; Exclusive X for this byte/run.
    lda 1
    sec
    sbc 21
    and 37
    tay
    lda 49
    cmp #4
    beq @320
    lda f:$fe0000+tp_left640,x
    and #$ff
    sta 15
    tyx
    lda f:$fe0000+tp_right640,x
    bra @mask
@320:
    lda f:$fe0000+tp_left320,x
    and #$ff
    sta 15
    tyx
    lda f:$fe0000+tp_right320,x
@mask:
    and 15
    sta 15
    pla
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    sta 19
    ; Pattern colors repeat in physical bitmap-byte coordinates, matching
    ; TextFlags bit 2 even when the port's signed origin is unaligned.
    lda 81
    bit #4
    beq @colors_ready
    lda 19
    and #1
    tax
    lda 73
    cpx #0
    beq :+
    xba
:
    and #$ff
    sta 7,s
    lda 75
    cpx #0
    beq :+
    xba
:
    and #$ff
    sta 5,s
@colors_ready:
    lda 69
    sec
    sbc 23
    sta 67
    bmi @negative
    cmp #32
    bcs tp_zero
    cmp #8
    bcc @first_window
    lsr a
    lsr a
    lsr a
    tax
    lda 3,x
    xba
    pha
    lda 67
    and #7
    tax
    pla
    bra @left
@first_window:
    tax
    lda 3
    xba
@left:
    cpx #0
    beq tp_expansion
    asl a
    dex
    bra @left
@negative:
    eor #$ffff
    inc a
    cmp #16
    bcs tp_zero
    tax
    lda 3
    xba
@right:
    cpx #0
    beq tp_expansion
    lsr a
    dex
    bra @right
tp_zero:
    lda #0
tp_expansion:
    xba
    and #$ff
    lsr a
    lsr a
    lsr a
    lsr a
    ldx 49
    cpx #4
    beq @320
    tax
    lda f:$fe0000+tp_expand640,x
    bra @expanded
@320:
    lsr a
    lsr a
    tax
    lda f:$fe0000+tp_expand320,x
@expanded:
    and #$ff
    sta 69
    lda 77
    bit #4
    beq tp_opaque
    bpl :+
    lda 69
    eor #$ff
    sta 69
:
    lda 69
    and 15
    sta 15
    and 7,s
    sta 13
    bra tp_store
tp_opaque:
    lda 69
    and 7,s
    sta 13
    lda 69
    eor #$ff
    and 5,s
    ora 13
    ldx 77
    bpl :+
    eor #$ff
:
    and 15
    sta 13
tp_store:
    lda 15
    beq tp_next_byte
    ldy 19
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
    lda 13
    eor #$ffff
    and 71
    bra @store
@or:
    lda 71
    ora 13
    bra @store
@xor:
    lda 71
    eor 13
    bra @store
@copy:
    lda 15
    eor #$ffff
    and 71
    ora 13
@store:
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
tp_next_byte:
    lda 1
    sta 57
    cmp 35
    jmi tp_byte
tp_next_run:
    lda 57
    cmp 33
    jmi tp_run
tp_advance_row:
    lda 55
    sec
    sbc 25
    bmi :+
    lda 13,s
    clc
    adc 83
    sta 13,s
:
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
    jmi tp_row
tp_cleanup:
    pla
    pla
    pla
    pla
    pla
    pla
    pla
    pla
    sta 23
    lda 79
    bit #8
    beq :+
    .repeat 7
        pla
    .endrepeat
:
    lda #0
    sec
    rtl
tp_width_masks:
    .repeat 25, width
        .if width < 16
            .word ($ffff << (16-width)) & $ffff,0
        .else
            .word $ffff,($ffff << (32-width)) & $ffff
        .endif
    .endrepeat
tp_left640: .byte $ff,$3f,$0f,$03
tp_right640: .byte $ff,$c0,$f0,$fc
tp_left320: .byte $ff,$0f
tp_right320: .byte $ff,$f0
tp_expand320: .byte $00,$0f,$f0,$ff
; Expand four monochrome pixels into four 2-bit component masks.
tp_expand640:
    .repeat 16, value
        .byte ((value & 8)*24) | ((value & 4)*12) | ((value & 2)*6) | ((value & 1)*3)
    .endrepeat
    .byte 0

.export text_fast_metrics
.import qd_char_width, qd_char_bounds, qd_get_font_info
; Fuse Phoenix's unchanged width/bounds/font-info implementations for normal
; faces. Resolve the live tables every time; replacement tools use public calls.
text_fast_metrics:
    ldy #$80
    lda [9],y
    and #$1e
    beq :+
    cmp #8
    jne tf_fallback
:
    lda 51
    cmp #1
    bne @public_metrics
    jsl $fe0000+text_run_metrics
    jcs tf_char_index
    jmp tf_resolve
@public_metrics:
    lda f:$e103c0
    sta 95
    lda f:$e103c2
    sta 97
    ora 95
    jeq tf_fallback
    lda [95]
    cmp #5
    jcc tf_fallback
    ldy #16
    lda [95],y
    tax
    iny
    iny
    lda [95],y
    sta 97
    stx 95
    ora 95
    jeq tf_fallback
    lda [95]
    cmp #$ad
    jcc tf_fallback
    ldy #$a8*4
    lda [95],y
    cmp #.loword(qd_char_width-1)
    jne tf_fallback
    iny
    iny
    lda [95],y
    cmp #$ff
    jne tf_fallback
    ldy #$ac*4
    lda [95],y
    cmp #.loword(qd_char_bounds-1)
    jne tf_fallback
    iny
    iny
    lda [95],y
    cmp #$ff
    jne tf_fallback
    ldy #$96*4
    lda [95],y
    cmp #.loword(qd_get_font_info-1)
    jne tf_fallback
    iny
    iny
    lda [95],y
    cmp #$ff
    jne tf_fallback
    lda f:$e103c8
    sta 95
    lda f:$e103ca
    sta 97
    ora 95
    jeq tf_fallback
    ldy #16
    lda [95],y
    cmp 125
    jne tf_fallback
    iny
    iny
    lda [95],y
    jne tf_fallback
    jmp tf_resolve
tf_fallback:
    clc
    rtl
tf_resolve:
    ldy #$40
    lda [9],y
    sta 25
    iny
    iny
    lda [9],y
    sta 51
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
    sta 63
    lda 25
    sec
    sbc 63
    sta 27
    sta 25
    ldy #20
    lda [95],y
    sta 65
    clc
    adc 63
    clc
    adc 25
    sta 31
    lda 79
    bit #8
    beq :+
    dec 27
    inc 31
:
    ldy #24
    lda [95],y
    asl a
    sta 83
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
    sta 97
tf_char_index:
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
    pha
    and #$ff
    sta 85
    pla
    xba
    and #$ff
    sta 23
    lda 35
    sta 99
    lda 37
    sta 101
    ldy #8
    lda [99],y
    clc
    adc 23
    sta 23                      ; Relative image origin, before adding pen X.
    stz 67
    stz 69
    lda 85
    beq @advance_ready
    lda 81
    bit #1
    beq @proportional
    ldy #6
    lda [99],y
    sta 85
    lda 79
    bit #8
    beq @mono_outline_done
    inc 85
    inc 85
@mono_outline_done:
    lda 79
    bit #1
    beq @proportional
    inc 85
@proportional:
    lda 79
    bit #1
    beq @bold_done
    inc 85
    inc 67
@bold_done:
    lda 79
    bit #8
    beq @outline_done
    inc 85
    inc 85
    inc 67
    inc 69
@outline_done:
    ldy #$8a
    lda [9],y
    clc
    adc 85
    sta 85
    lda 43
    cmp #$20
    bne @advance_ready
    ldy #$86
    lda [9],y
    clc
    adc 85
    sta 85
@advance_ready:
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
    sta 97
    ldy 7
    lda [95],y
    sta 43
    iny
    iny
    lda [95],y
    sec
    sbc 43
    sta 45
    lda 23
    ldx 69
    beq :+
    dec a
:
    cmp #0
    bpl :+
    clc
    adc 51
    bra @left
:
    lda 51
@left:
    sta 29
    lda 23
    clc
    adc 45
    clc
    adc 67
    cmp 85
    bpl :+
    lda 85
:
    clc
    adc 51
    sta 33
    lda 23
    clc
    adc 51
    sta 23
    lda 35
    clc
    adc #26
    sta 39
    lda 37
    adc #0
    sta 41
    ldx 131
    cpx #$ffff
    bne :+
    lda 177
    bne :+
    jsl $fe0000+text_run_cache_metrics
:
    lda #0
    sec
    rtl

; Draw a complete string with one cursor restore. Only unchanged Phoenix tools
; can run while the cursor is temporarily hidden; patched callbacks retain the
; public per-character behavior and observe the original hide count.
.export text_string_begin, text_string_end
.import qd_draw_char, tool_dispatch, cursor_erase, qd_show_cursor, cursor_overlap_for_draw
text_string_begin:
    lda 9
    jeq ts_skip
    lda 13
    cmp #$a604
    bne :+
    lda [5]
    and #$ff
    jeq ts_skip
:
    lda f:$e10000
    cmp #.loword((.loword(tool_dispatch)<<8)|$5c)
    jne ts_skip
    lda f:$e10002
    cmp #$ff00|(.loword(tool_dispatch)>>8)
    jne ts_skip
    lda f:$e103c0
    sta 27
    lda f:$e103c2
    sta 29
    ora 27
    jeq ts_skip
    lda [27]
    cmp #5
    jcc ts_skip
    ldy #16
    lda [27],y
    tax
    iny
    iny
    lda [27],y
    sta 29
    stx 27
    ora 27
    jeq ts_skip
    lda [27]
    cmp #$ad
    jcc ts_skip
    ldx #0
@check:
    lda f:$fe0000+ts_functions,x
    tay
    lda [27],y
    cmp f:$fe0000+ts_functions+2,x
    jne ts_skip
    iny
    iny
    lda [27],y
    cmp #$ff
    jne ts_skip
    inx
    inx
    inx
    inx
    cpx #16
    bcc @check
    lda f:$e103c8
    sta 27
    lda f:$e103ca
    sta 29
    ora 27
    jeq ts_skip
    ldy #16
    lda [27],y
    cmp 1
    jne ts_skip
    iny
    iny
    lda [27],y
    jne ts_skip
    tsc
    cmp #$1000
    bcc @cursor_guard
    cmp #$9900
    bcs @cursor_guard
    lda f:$e11318
    ora f:$e1131a
    beq @cursor_guard          ; No allocation callback may change these guards.
    sep #$20
.a8
    lda f:$e0c068
    and #$b0                   ; Parent stack and bank-zero metadata must agree.
    rep #$20
.a16
    bne @cursor_guard
    sep #$20
.a8
    lda f:$e0c018               ; 80STORE can independently remap legacy pages.
    and #$80
    rep #$20
.a16
    bne @cursor_guard
    lda #1
    sta 11
@cursor_guard:
    ldy #$100
    lda [1],y
    jne ts_skip
    jsl $fe0000+ts_line_overlap
    cmp #0
    jeq ts_skip
    lda 1
    jsl $ff0000+cursor_erase
    bcs ts_return
    ldy #$100
    lda #1
    sta [1],y
    sta 25
 ts_skip:
    lda #0
    clc
 ts_return:
    rtl
text_string_end:
    sta 27
    lda 25
    beq @done
    stz 25
    lda 1
    jsl $ff0000+qd_show_cursor
    ldx 27
    bne @done
    rtl
@done:
    lda 27
    rtl
ts_functions:
    .word $a4*4,.loword(qd_draw_char-1)
    .word $a8*4,.loword(qd_char_width-1)
    .word $ac*4,.loword(qd_char_bounds-1)
    .word $96*4,.loword(qd_get_font_info-1)

; Conservative full-width glyph-line bounds avoid restoring a distant cursor
; for every string. A separate graphics frame keeps all string locals intact.
.include "graphics-frame.inc"
ts_line_overlap:
    ldx 19
    ldy 21
    phd
    tsc
    sec
    sbc #126
    tcs
    tcd
    stx 9
    sty 11
    ldy #$80
    lda [9],y
    and #$1e
    jne tsl_overlap             ; Styled vertical extents use the generic path.
    ldy #$74
    lda [9],y
    sta 1
    iny
    iny
    lda [9],y
    sta 3
    lda [1]
    pha
    ldy #2
    lda [1],y
    sta 3
    pla
    sta 1
    lda [1]
    asl a
    clc
    adc 1
    sta 1
    bcc :+
    inc 3
:
    ldy #$40
    lda [9],y
    sta 5
    ldy #18
    sec
    sbc [1],y
    jvs tsl_overlap
    sta 27
    lda 5
    ldy #20
    clc
    adc [1],y
    jvs tsl_overlap
    sta 31
    ldy #18
    lda [9],y
    sta 29
    ldy #22
    lda [9],y
    sta 33
    clip_edge 16,27,1
    clip_edge 20,31,0
    clip_edge 8,27,1
    clip_edge 12,31,0
    clip_edge 10,29,1
    clip_edge 14,33,0
    lda 27
    eor #$8000
    sta 117
    lda 31
    eor #$8000
    cmp 117
    bcc tsl_skip
    beq tsl_skip
    lda 29
    eor #$8000
    sta 117
    lda 33
    eor #$8000
    cmp 117
    bcc tsl_skip
    beq tsl_skip
    jsl $ff0000+cursor_overlap_for_draw
    bra tsl_done
tsl_overlap:
    lda #1
    bra tsl_done
tsl_skip:
    lda #0
tsl_done:
    tax
    tsc
    clc
    adc #126
    tcs
    pld
    txa
    rtl
