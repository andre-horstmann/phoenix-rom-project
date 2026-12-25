.setcpu "65816"
.macpack longbranch
.export qd_pp_to_port, fast_copy_rows
.import packed_copy_word_span,snapshot_bank_copy,copy_bank_span
.import span_validate_clip, draw_copy_spans_validated
.import contains_point, pixel_shift, multiply32, region_data, put_pixel, prepare_simple_clip
.import cursor_erase, cursor_draw_current, dec_busy_flag, cursor_erase_for_draw, cursor_overlap_for_draw
.include "event-frame.inc"
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_pp_to_port:
    jml $ff0000+copy_impl
.segment "ROM_QD_PIXEL_COPY_TAIL"
    jml $ff0000+copy_mid_adapter
.segment "EXT_TOOLBOX"
copy_mid_adapter:
    tdc
    tax
    pld
    ; Drop the RAM dispatch RTL while retaining its caller and parameters.
    php
    txa
    pha
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    event_enter
    ; Copy the original seven words; the private call owns its own arguments.
    lda 55
    pha
    lda 53
    pha
    lda 51
    pha
    lda 49
    pha
    lda 47
    pha
    lda 45
    pha
    lda 43
    pha
    lda 1
    jsl $ff0000+qd_pp_to_port
    sta 17
    jsl $ff0000+dec_busy_flag
    lda 17
    event_finish 14

copy_impl:
    draw_enter
    stz 35
    stz 37
    stz 81                      ; Whether the physical cursor was erased.
    lda 125
    jeq inactive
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
    sta 47
    lda 141,s
    sta 27
    lda 143,s
    sta 29
    lda 145,s
    sta 95
    lda 147,s
    sta 97
    ldy #6
@rect:
    tyx
    lda [95],y
    sta 1,x
    dey
    dey
    bpl @rect
    lda 149,s
    sta 95
    lda 151,s
    sta 97
    lda [95]
    eor [9]
    and #$80
    jne bad_chunkiness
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
    ldy #2
    lda [95],y
    sta 43
    iny
    iny
    lda [95],y
    sta 45
    iny
    iny
    lda [95],y
    sta 51
    ldy #8
    lda [95],y
    sta 63
    iny
    iny
    lda [95],y
    sta 65
    iny
    iny
    lda [95],y
    sta 67
    iny
    iny
    lda [95],y
    sta 69
    ; Clip the source rectangle to its actual bitmap, shifting the destination
    ; origin by the amount removed at the left and top edges.
    lda 1
    eor #$8000
    sta 117
    lda 63
    eor #$8000
    cmp 117
    bcc :+
    lda 63
    sec
    sbc 1
    clc
    adc 27
    sta 27
    lda 63
    sta 1
:
    lda 3
    eor #$8000
    sta 117
    lda 65
    eor #$8000
    cmp 117
    bcc :+
    lda 65
    sec
    sbc 3
    clc
    adc 29
    sta 29
    lda 65
    sta 3
:
    lda 5
    eor #$8000
    sta 117
    lda 67
    eor #$8000
    cmp 117
    bcs :+
    lda 67
    sta 5
:
    lda 7
    eor #$8000
    sta 117
    lda 69
    eor #$8000
    cmp 117
    bcs :+
    lda 69
    sta 7
:
    lda 5
    sec
    sbc 1
    bvc :+
    eor #$8000
:
    jmi empty_copy
    jeq empty_copy
    sta 23
    clc
    adc 27
    jvs bad_rect
    sta 31
    lda 7
    sec
    sbc 3
    bvc :+
    eor #$8000
:
    jmi empty_copy
    jeq empty_copy
    clc
    adc 29
    jvs bad_rect
    sta 33
    lda 29
    sta 73
    lda 27
    sta 75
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
    jmi empty_copy
    jeq empty_copy
    lda 33
    sec
    sbc 29
    bvc :+
    eor #$8000
:
    jmi empty_copy
    jeq empty_copy
    ; Keep a packed snapshot, making overlapping source/destination safe.
    lda 3
    sec
    sbc 65
    pha
    and #1
    ldx 49
    cpx #4
    beq :+
    pla
    pha
    and #3
:
    sta 83                      ; Pixel phase of first source pixel in its byte.
    pla
    jsr byte_index
    sta 79
    lda 7
    sec
    sbc 65
    dec a
    jsr byte_index
    inc a
    sec
    sbc 79
    sta 25                      ; Bytes per packed snapshot row.
    ldx 23
    jsr multiply32
    lda 119
    cmp #2
    jcs no_memory
    beq :+
    cmp #1
    bne :+
    lda 117
    jne no_memory
:
    ; An immutable disjoint source can be read directly. Keep the checked
    ; snapshot allocation size across the bank/range validation helper.
    lda 119
    pha
    lda 117
    pha
    jsl $ff0000+direct_copy_prepare
    pla
    sta 117
    pla
    sta 119
    lda 109
    bne @source_ready
    pea 0
    pea 0
    lda 119
    pha
    lda 117
    pha
    lda 125
    sta 95
    stz 97
    ldy #$0a
    lda [95],y
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 77
    pla
    sta 35
    pla
    sta 37
    lda 77
    jne copy_done
@source_ready:
    ; Remove the cursor before sampling a source that might be screen memory.
    jsl $ff0000+cursor_erase_for_draw
    jcs copy_done
    lda f:$e11310
    beq @cursor_removed
    ; Sampling a screen source needs the same overlap test as writing the
    ; destination. Preserve the destination frame across this second check.
    lda 149,s
    sta 95
    lda 151,s
    sta 97
    lda 9
    pha
    lda 11
    pha
    ldx #0
@save_cursor_bbox:
    lda 27,x
    pha
    inx
    inx
    cpx #8
    bcc @save_cursor_bbox
    lda 95
    sta 9
    lda 97
    sta 11
    ldx #6
@source_cursor_bbox:
    lda 1,x
    sta 27,x
    dex
    dex
    bpl @source_cursor_bbox
    jsl $ff0000+cursor_overlap_for_draw
    sta 77
    ldx #6
@restore_cursor_bbox:
    pla
    sta 27,x
    dex
    dex
    bpl @restore_cursor_bbox
    pla
    sta 11
    pla
    sta 9
    lda 77
    beq @cursor_removed
    jsl $ff0000+cursor_erase
    jcs copy_done
@cursor_removed:
    inc 81
    lda 1
    sec
    sbc 63
    ldx 51
    jsr multiply32
    lda 117
    clc
    adc 43
    sta 59
    lda 119
    adc 45
    sta 61
    lda 59
    clc
    adc 79
    sta 59
    bcc :+
    inc 61
:
    lda 109
    beq @snapshot
    lda 59
    sta 39
    lda 61
    sta 41
    lda 51
    sta 25                      ; Direct source retains its actual row stride.
    bra @regions
@snapshot:
    jsr snapshot_pointer
    jsl $fe0000+fast_snapshot_rows
    jcs @snapshot_ready
    stz 77
@snapshot_row:
    ldy #0
    sep #$20
.a8
@byte:
    lda [59],y
    sta [39],y
    iny
    cpy 25
    bcc @byte
    rep #$20
.a16
    lda 59
    clc
    adc 51
    sta 59
    bcc :+
    inc 61
:
    lda 39
    clc
    adc 25
    sta 39
    bcc :+
    inc 41
:
    inc 77
    lda 77
    cmp 23
    bcc @snapshot_row
@snapshot_ready:
    jsr snapshot_pointer
@regions:
    ldy #$18
    lda [9],y
    sta 95
    iny
    iny
    lda [9],y
    sta 97
    jsr region_data
    jcs copy_done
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
    jcs copy_done
    lda 95
    sta 91
    lda 97
    sta 93
    jsl $ff0000+prepare_simple_clip
    ; Phase eligibility needs the destination image origin before testing.
    ldy #10
    lda [9],y
    sta 21
    jsl $ff0000+fast_copy_prepare
    lda 31
    sec
    sbc 27
    jmi empty_copy
    jeq empty_copy
    lda 33
    sec
    sbc 29
    jmi empty_copy
    jeq empty_copy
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
    sbc 75
    ldx 25
    jsr multiply32
    lda 117
    clc
    adc 39
    sta 43
    lda 119
    adc 41
    sta 45
    lda 85
    beq @draw_row
    cmp #2
    beq @complex_copy
    jsl $fe0000+packed_copy_rows
    jmp empty_copy
@complex_copy:
    stz 107
    stz 109
    jsl $ff0000+draw_copy_spans_validated
    jmp copy_done
@draw_row:
    lda 29
    sta 57
@pixel:
    lda 127
    bne @regions_inside
    lda 87
    sta 95
    lda 89
    sta 97
    jsr contains_point
    jcc @next
    lda 91
    sta 95
    lda 93
    sta 97
    jsr contains_point
    jcc @next
@regions_inside:
    lda 57
    sec
    sbc 73
    clc
    adc 83
    pha
    jsr pixel_shift
    stx 67
    pla
    jsr byte_index
    tay
    lda [43],y
    and #$ff
    ldx 67
    beq :+
@shift:
    lsr a
    dex
    bne @shift
:
    and 53
    sta 69
    lda 47
    bpl :+
    lda 69
    eor 53
    sta 69
:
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
    adc 25
    sta 43
    bcc :+
    inc 45
:
    inc 55
    lda 55
    cmp 31
    jmi @draw_row
empty_copy:
    lda #0
copy_done:
    sta 77
    lda 35
    ora 37
    beq :+
    lda 37
    pha
    lda 35
    pha
    ldx #$1002
    jsl $e10000
:
    lda 81
    beq @result
    jsl $ff0000+cursor_draw_current
    ldx 77
    bne @result
    sta 77
@result:
    lda 77
    draw_finish 14
inactive:
    lda #$0403
    jmp copy_done
bad_rect:
    lda #$0411
    jmp copy_done
bad_chunkiness:
    lda #$0420
    jmp copy_done
no_memory:
    lda #$0201
    jmp copy_done
snapshot_pointer:
    lda [35]
    sta 39
    ldy #2
    lda [35],y
    sta 41
    rts
byte_index:
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    rts

.segment "ROM_FAST_DRAW"
; Ordinary RAM banks and slow auxiliary RAM are unaliased with each other.
; Refuse main/aux shadow banks and any image crossing a 64 KiB boundary.
; Compare complete image intervals, conservatively retaining a snapshot for
; all overlapping images, even when their requested rectangles are separate.
direct_copy_prepare:
    stz 109
    lda 45
    jsr dcp_bank
    bcc dcp_return
    ldy #4
    lda [9],y
    sta 105
    jsr dcp_bank
    bcc dcp_return
    ; Use the full source image, not only its clipped source rectangle.
    lda 67
    sec
    sbc 63
    bvs dcp_return
    bmi dcp_return
    beq dcp_return
    ldx 51
    beq dcp_return
    jsr multiply32
    lda 119
    bne dcp_return
    lda 117
    clc
    adc 43
    bcs dcp_return
    sta 99                     ; Exclusive source end; retain sampler guard.
    ldy #2
    lda [9],y
    sta 101
    ldy #12
    lda [9],y
    ldy #8
    sec
    sbc [9],y
    bvs dcp_return
    bmi dcp_return
    beq dcp_return
    pha
    ldy #6
    lda [9],y
    tax
    pla
    cpx #0
    beq dcp_return
    jsr multiply32
    lda 119
    bne dcp_return
    lda 117
    dec a                      ; Inclusive last destination byte permits $FFFF.
    clc
    adc 101
    bcs dcp_return
    sta 103                    ; Inclusive destination end; no extra write.
    lda 45
    cmp 105
    bne dcp_safe
    lda 99
    cmp 101
    bcc dcp_safe
    beq dcp_safe
    lda 103
    cmp 43
    bcc dcp_safe               ; Inclusive end must be strictly before source.
    rtl
dcp_safe:
    inc 109
dcp_return:
    rtl
dcp_bank:
    cmp #$e1
    beq @yes
    cmp #2
    bcc @no
    cmp #$80
    bcs @no
@yes:
    sec
    rts
@no:
    clc
    rts

; Byte copying is valid only for copy mode, rectangular masks and equal
; packed-pixel phase. All other combinations retain the pixel renderer.
fast_copy_prepare:
    stz 85
    lda 127
    bne @rect_clamp
    jsl $ff0000+span_validate_clip
    bcc fcp_return
    lda #2
    sta 85
    rtl
@rect_clamp:
    lda 87
    sta 95
    lda 89
    sta 97
    jsr fcp_clamp
    lda 91
    sta 95
    lda 93
    sta 97
    jsr fcp_clamp
    inc 85
fcp_return:
    rtl
.macro copy_edge source,dest,lower
    ldy #source
    lda [95],y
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
    lda [95],y
    sta dest
:
.endmacro
fcp_clamp:
    copy_edge 2,27,1
    copy_edge 4,29,1
    copy_edge 6,31,0
    copy_edge 8,33,0
    rts
fast_copy_rows:
    ; First/last byte masks retain unrelated edge pixels. Snapshot storage
    ; makes both horizontal and vertical overlaps independent of direction.
    lda 29
    sec
    sbc 21
    pha
    jsl $ff0000+fcp_shift
    sta 63
    lda #$ff
@first_mask:
    ldx 63
    beq @first_ready
    lsr a
    dec 63
    bra @first_mask
@first_ready:
    sta 69
    pla
    jsl $ff0000+fcp_byte_index
    sta 77
    lda 33
    sec
    sbc 21
    dec a
    jsl $ff0000+fcp_byte_index
    inc a
    sec
    sbc 77
    sta 67
    lda 33
    sec
    sbc 21
    eor #$ffff
    inc a
    jsl $ff0000+fcp_shift
    sta 63
    lda #$ff
@last_mask:
    ldx 63
    beq @last_ready
    asl a
    dec 63
    bra @last_mask
@last_ready:
    and #$ff
    sta 71
    lda 29
    sec
    sbc 73
    clc
    adc 83
    jsl $ff0000+fcp_byte_index
    sta 79
    lda 59
    clc
    adc 77
    sta 59
    bcc :+
    inc 61
:
    lda 43
    clc
    adc 79
    sta 43
    bcc :+
    inc 45
:
    lda 67
    sta 87
    lda 71
    cmp #$ff
    beq @row
    dec 87
@row:
    ldy #0
    lda 69
    cmp #$ff
    beq @words
    ldx 67
    cpx #1
    bne :+
    and 71
:
    jsr fcp_edge
    iny
    cpy 67
    beq @row_done
@words:
    jsl $fe0000+copy_bank_span
    jcs @last_edge
@word_blocks:
    ; Retain exactly the same word read/write order; only the loop bookkeeping
    ; is amortized over sixteen packed bytes. Edge and bank-crossing semantics
    ; remain with the existing long-indirect accesses.
    tya
    clc
    adc #16
    cmp 87
    bcc @block
    bne @word_tail
@block:
    .repeat 8
        lda [43],y
        sta [59],y
        iny
        iny
    .endrepeat
    bra @word_blocks
@word_tail:
    ; The interior has no edge masks: copy sixteen packed bits per step.
    tya
    inc a
    cmp 87
    bcs @odd_byte
    lda [43],y
    sta [59],y
    iny
    iny
    bra @word_tail
@odd_byte:
    cpy 87
    bcs @last_edge
    sep #$20
.a8
    lda [43],y
    sta [59],y
    rep #$20
.a16
    iny
@last_edge:
    cpy 67
    beq @row_done
    lda 71
    jsr fcp_edge
@row_done:
    lda 59
    clc
    adc 17
    sta 59
    bcc :+
    inc 61
:
    lda 43
    clc
    adc 25
    sta 43
    bcc :+
    inc 45
:
    inc 55
    lda 55
    cmp 31
    jne @row
    rtl
fcp_edge:
    sta 65
    lda [43],y
    and 65
    sta 101
    lda 65
    eor #$ff
    and [59],y
    ora 101
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    rts
; Shift count for a pixel within a byte, not the high-bit glyph convention.
fcp_shift:
    ldx 49
    cpx #4
    beq @320
    and #3
    asl a
    rtl
@320:
    and #1
    asl a
    asl a
    rtl
.segment "EXT_TOOLBOX"
fcp_byte_index:
    jsr byte_index
    rtl

.segment "ROM_COPY_SPANS"
.export packed_copy_band
.import multiply32_long
; Rebase each exact region band from the immutable captured source and image
; bases. Snapshot/disjoint-source proof precedes this entry. The packed row
; copier's scratch overlaps the region pointers: retain them on this stack.
packed_copy_band:
    lda 87
    pha
    lda 89
    pha
    lda 91
    pha
    lda 93
    pha
    lda 27
    sta 55
    sec
    sbc 19
    ldx 17
    jsl $ff0000+multiply32_long
    lda 117
    clc
    adc 13
    sta 59
    lda 119
    adc 15
    sta 61
    lda 27
    sec
    sbc 75
    ldx 25
    jsl $ff0000+multiply32_long
    lda 117
    clc
    adc 39
    sta 43
    lda 119
    adc 41
    sta 45
    jsl $fe0000+packed_copy_rows
    pla
    sta 93
    pla
    sta 91
    pla
    sta 89
    pla
    sta 87
    lda #0
    clc
    rtl

; The captured source makes transfer modes and byte phase independent of
; overlap direction. Retain the faster word copier for aligned plain copies.
packed_copy_rows:
    lda 47
    bne pcr_general
    lda #1
    ldx 49
    cpx #4
    beq :+
    lda #3
:
    sta 117
    lda 73
    sec
    sbc 83
    sec
    sbc 21
    and 117
    bne pcr_general
    jml $ff0000+fast_copy_rows
pcr_general:
    lda 49
    eor #6
    dec a
    sta 107                     ; Pixels per byte minus one.
    lda 29
    sec
    sbc 21
    pha
    and 107
    sta 109                     ; Destination first pixel's byte phase.
    tax
    lda 49
    cmp #4
    beq @left320
    lda f:$fe0000+pcr_left640,x
    bra @first_mask
@left320:
    lda f:$fe0000+pcr_left320,x
@first_mask:
    and #$ff
    sta 65
    pla
    jsr pcr_byte_index
    sta 77
    lda 33
    sec
    sbc 21
    pha
    and 107
    tax
    lda 49
    cmp #4
    beq @right320
    lda f:$fe0000+pcr_right640,x
    bra @last_mask
@right320:
    lda f:$fe0000+pcr_right320,x
@last_mask:
    and #$ff
    sta 67
    pla
    dec a
    jsr pcr_byte_index
    sta 79
    lda 29
    sec
    sbc 73
    clc
    adc 83
    sec
    sbc 109
    pha
    and 107
    asl a
    ldx 49
    cpx #2
    beq :+
    asl a
:
    sta 63                      ; High-bit source-window shift count.
    pla
    jsr pcr_byte_index
    sta 85                      ; Signed first source byte, including -1.
pcr_row:
    lda 85
    sta 87
    lda 77
    sta 93
pcr_byte:
    lda #$ff
    ldx 93
    cpx 77
    bne :+
    and 65
:
    cpx 79
    bne :+
    and 67
:
    sta 89
    ldy 87
    cpy #$ffff
    beq @prefix
    lda [43],y
    xba
    bra @window
@prefix:
    lda [43]
    and #$ff
@window:
    ldx 63
    beq @shifted
@shift:
    asl a
    dex
    bne @shift
@shifted:
    xba
    and #$ff
    ldx 47
    bpl :+
    eor #$ff
:
    and 89
    sta 69
    ldy 93
    lda [59],y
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
    lda 89
    eor #$ffff
    and 71
    ora 69
@store:
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    inc 87
    inc 93
    jsl $fe0000+packed_copy_word_span
    lda 93
    cmp 79
    jcc pcr_byte
    jeq pcr_byte
    lda 43
    clc
    adc 25
    sta 43
    bcc :+
    inc 45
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
    jmi pcr_row
    lda #0
    rtl
pcr_byte_index:
    cmp #$8000
    ror a
    ldx 49
    cpx #4
    beq :+
    cmp #$8000
    ror a
:
    rts
pcr_left640: .byte $ff,$3f,$0f,$03
pcr_right640: .byte $ff,$c0,$f0,$fc
pcr_left320: .byte $ff,$0f
pcr_right320: .byte $ff,$f0

.segment "ROM_SNAPSHOT_COPY"
; Copy the complete packed source into the existing overlap-safe MM snapshot.
; Restrict word reads/writes to proven bank-contained RAM. The byte fallback
; retains arbitrary bank crossings and mapped/I/O sources. No alias assumption
; about the requested rectangles changes, and no snapshot allocation is skipped.
fast_snapshot_rows:
    lda 23
    jeq @fallback
    dec a
    ldx 51
    jsl $ff0000+multiply32_long
    lda 119
    jne @fallback
    lda 117
    clc
    adc 59
    jcs @fallback
    clc
    adc 25
    jcs @fallback
    sta 115                    ; Exclusive source extent, including row gaps.
    lda 61
    cmp #2
    bcc @slow_source
    cmp #$80
    bcc @source_ready
    and #$fffe
    cmp #$e0
    jne @fallback
@slow_source:
    lda 115
    cmp #$c000
    jcs @fallback
@source_ready:
    lda 41
    cmp #2
    jcc @fallback
    cmp #$80
    jcs @fallback
    lda 23
    ldx 25
    jsl $ff0000+multiply32_long
    lda 119
    jne @fallback
    lda 117
    clc
    adc 39
    jcs @fallback
    sta 117
    lda 61
    cmp 41
    bne @disjoint
    lda 115
    cmp 39
    bcc @disjoint
    beq @disjoint
    lda 117
    cmp 59
    bcc @disjoint
    jne @fallback
@disjoint:
    jsl $fe0000+snapshot_bank_copy
    jcs @complete
    lda 23
    sta 113
@row:
    ldy #0
    lda 25
    lsr a
    sta 111
@block:
    lda 111
    cmp #8
    bcc @tail
    sec
    sbc #8
    sta 111
    .repeat 8
        lda [59],y
        sta [39],y
        iny
        iny
    .endrepeat
    bra @block
@tail:
    lda 111
    beq @last
@word:
    lda [59],y
    sta [39],y
    iny
    iny
    dec 111
    bne @word
@last:
    lda 25
    bit #1
    beq @next
    sep #$20
.a8
    lda [59],y
    sta [39],y
    rep #$20
.a16
@next:
    lda 59
    clc
    adc 51
    sta 59
    lda 39
    clc
    adc 25
    sta 39
    dec 113
    bne @row
@complete:
    sec
    rtl
@fallback:
    clc
    rtl
