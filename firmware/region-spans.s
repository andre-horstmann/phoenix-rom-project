; Packed region fills: sweep coverage changes, not individual destination pixels.
.setcpu "65816"
.macpack longbranch
.export draw_region_spans, draw_region_spans_validated, clip_span, clip_span_validated, span_validate_clip
.import contains_point
.import fast_clamp, packed_copy_band
.segment "ROM_REGION_SPANS"
.a16
.i16
; Graphics frame remains at D. A small stack context survives packed drawing,
; which reuses its scratch locals. No allocation, callback or persistent cache.
; S offsets: inside1 nextX3 X5 nextY7 Y9 maskBank11 mask13 right15
; bottom17 left19 top21. All three regions are validated before any write.
 .export draw_copy_spans_validated
draw_copy_spans_validated:
    pea 1                       ; Packed-copy band callback, clip/vis validated.
    sec
    bra sp_enter
draw_region_spans_validated:
    pea 0                       ; Rectangle band callback.
    sec                         ; Caller validated clip/vis and supplies no mask.
    bra sp_enter
draw_region_spans:
    pea 0
    clc
sp_enter:
    lda 27
    pha
    lda 29
    pha
    lda 31
    pha
    lda 33
    pha
    lda 107
    pha
    lda 109
    pha
    lda 27
    pha
    lda 31
    pha
    lda 29
    pha
    lda 33
    pha
    pea 1
    jcs sp_band
    lda 87
    sta 95
    lda 89
    sta 97
    jsr span_valid
    jcc sp_fallback
    lda 91
    sta 95
    lda 93
    sta 97
    jsr span_valid
    jcc sp_fallback
    lda 13,s
    sta 95
    lda 11,s
    sta 97
    ora 95
    beq sp_band
    jsr span_valid
    jcc sp_fallback
sp_band:
    lda 17,s
    sta 7,s
    lda 19,s
    sta 5,s
sp_chunk:
    lda 15,s
    sta 3,s
    lda #1
    sta 1,s
    lda 9,s
    sta 55
    lda 5,s
    sta 57
    lda 87
    sta 95
    lda 89
    sta 97
    jsr sp_gather
    lda 91
    sta 95
    lda 93
    sta 97
    jsr sp_gather
    lda 13,s
    sta 95
    lda 11,s
    sta 97
    ora 95
    beq :+
    jsr sp_gather
:
    lda 1,s
    beq sp_next_x
    lda 9,s
    sta 27
    lda 5,s
    sta 29
    lda 7,s
    sta 31
    lda 3,s
    sta 33
    lda 91
    sta 95
    lda 93
    sta 97
    lda 23,s
    bne @copy_band
    jsl $ff0000+fast_clamp
    bra @band_done
@copy_band:
    jsl $fe0000+packed_copy_band
@band_done:
    cmp #0
    bne sp_error
sp_next_x:
    lda 3,s
    sta 5,s
    eor #$8000
    sta 117
    lda 15,s
    eor #$8000
    cmp 117
    bcc :+
    beq :+
    jmp sp_chunk
:
    lda 7,s
    sta 9,s
    eor #$8000
    sta 117
    lda 17,s
    eor #$8000
    cmp 117
    bcc :+
    beq :+
    jmp sp_band
:
    lda #1
    bra sp_finish
sp_fallback:
    lda 13,s
    sta 107
    lda 11,s
    sta 109
    lda #0
sp_finish:
    tax
    .repeat 12
        pla
    .endrepeat
    txa
    cmp #1                      ; Carry set means the primitive is complete.
    lda #0
    rtl

sp_error:
    tax
    .repeat 12
        pla
    .endrepeat
    txa
    sec
    rtl

; JSR adds two bytes to the stack-context offsets.
sp_gather:
    jsr span_query
    bcs :+
    lda #0
    sta 3,s
:
    lda 113
    eor #$8000
    sta 117
    lda 5,s
    eor #$8000
    cmp 117
    bcc :+
    lda 113
    sta 5,s
:
    lda 115
    eor #$8000
    sta 117
    lda 9,s
    eor #$8000
    cmp 117
    bcc :+
    lda 115
    sta 9,s
:
    rts

; Rectangle-only caller: no extra mask, and no writes before validation.
span_validate_clip:
    lda 87
    sta 95
    lda 89
    sta 97
    jsr span_valid
    bcc @done
    lda 91
    sta 95
    lda 93
    sta 97
    jsr span_valid
@done:
    stz 107
    stz 109
    rtl

; Region pointer95/97, Y55 X57. Return coverage in Carry and the next
; possible X/Y change in 113/115. Canceled XOR edges may split a band/run
; redundantly, but cannot change its pixels. Coordinates use signed order.
span_query:
    lda #$7fff
    sta 113
    sta 115
    lda 55
    eor #$8000
    sta 123
    ldy #2
    lda [95],y
    eor #$8000
    cmp 123
    bcc :+
    beq :+
    lda [95],y
    sta 115
    clc
    rts
:
    ldy #6
    lda [95],y
    sta 115
    eor #$8000
    cmp 123
    jcc sq_below
    jeq sq_below
    lda 57
    eor #$8000
    sta 121
    ldy #4
    lda [95],y
    eor #$8000
    cmp 121
    bcc :+
    beq :+
    lda [95],y
    sta 113
    clc
    rts
:
    ldy #8
    lda [95],y
    sta 113
    eor #$8000
    cmp 121
    jcc sq_right
    jeq sq_right
    lda [95]
    cmp #10
    bne :+
    sec
    rts
:
    stz 101
    ldy #10
sq_row:
    lda [95],y
    cmp #$3fff
    beq sq_done
    sta 119
    eor #$8000
    cmp 123
    bcc sq_pairs
    beq sq_pairs
    lda 115
    eor #$8000
    sta 117
    lda 119
    eor #$8000
    cmp 117
    bcs sq_done
    lda 119
    sta 115
    bra sq_done
sq_pairs:
    iny
    iny
sq_pair:
    lda [95],y
    cmp #$3fff
    beq sq_end_row
    sta 103
    jsr sq_edge
    iny
    iny
    lda [95],y
    sta 105
    jsr sq_edge
    lda 103
    eor #$8000
    cmp 121
    bcc :+
    beq :+
    bra sq_next_pair
:
    lda 105
    eor #$8000
    cmp 121
    bcc sq_next_pair
    beq sq_next_pair
    lda 101
    eor #1
    sta 101
sq_next_pair:
    iny
    iny
    bra sq_pair
sq_end_row:
    iny
    iny
    bra sq_row
sq_done:
    lda 101
    cmp #1
    rts
sq_below:
    lda #$7fff
    sta 115
    clc
    rts
sq_right:
    lda #$7fff
    sta 113
    clc
    rts
sq_edge:
    sta 119
    eor #$8000
    cmp 121
    bcc @done
    beq @done
    sta 117
    lda 113
    eor #$8000
    cmp 117
    bcc @done
    lda 119
    sta 113
@done:
    rts

 ; Shared glyph/icon cache: next X99, coverage101, valid for this row only.
; Validate before relying on the bounded stream query. Unsupported streams
; retain the point tests and cache at most the current pixel.
clip_span_validated:
    pea 1
    bra cs_enter
clip_span:
    pea 0
cs_enter:
    lda 33
    pha
    pea 1
    lda 87
    sta 95
    lda 89
    sta 97
    lda 5,s
    bne :+
    jsr span_valid
    bcc cs_fallback
:
    jsr span_query
    jsr cs_fold
    lda 91
    sta 95
    lda 93
    sta 97
    lda 5,s
    bne :+
    jsr span_valid
    bcc cs_fallback
:
    jsr span_query
    jsr cs_fold
    pla
    sta 101
    pla
    sta 99
    pla
    rtl
cs_fold:
    bcs :+
    lda #0
    sta 3,s
:
    lda 113
    eor #$8000
    sta 117
    lda 5,s
    eor #$8000
    cmp 117
    bcc :+
    lda 113
    sta 5,s
:
    rts
cs_fallback:
    pla
    pla
    pla
    lda 87
    sta 95
    lda 89
    sta 97
    jsr contains_point
    bcc cs_out
    lda 91
    sta 95
    lda 93
    sta 97
    jsr contains_point
    bcc cs_out
    lda #1
    bra cs_finish
cs_out:
    lda #0
cs_finish:
    sta 101
    lda 57
    inc a
    sta 99
    rtl

.segment "ROM_QD_ACCEL"
; Bounded monotone stream validation. Reject unsupported/malformed inputs
; before drawing, retaining the original point renderer as fallback.
span_valid:
    lda [95]
    sta 99
    cmp #10
    beq sv_good
    bcc sv_bad
    bit #1
    bne sv_bad
    stz 105
    ldy #10
sv_row:
    cpy 99
    bcs sv_bad
    lda [95],y
    cmp #$3fff
    beq sv_end
    eor #$8000
    sta 117
    lda 105
    beq :+
    lda 101
    cmp 117
    bcs sv_bad
:
    lda 117
    sta 101
    inc 105
    stz 109
    iny
    iny
sv_coord:
    cpy 99
    bcs sv_bad
    lda [95],y
    cmp #$3fff
    beq sv_row_end
    eor #$8000
    sta 117
    lda 109
    beq :+
    lda 103
    cmp 117
    bcs sv_bad
:
    lda 117
    sta 103
    inc 109
    iny
    iny
    bra sv_coord
sv_row_end:
    lda 109
    beq sv_bad
    bit #1
    bne sv_bad
    iny
    iny
    bra sv_row
sv_end:
    iny
    iny
    cpy 99
    bne sv_bad
sv_good:
    sec
    rts
sv_bad:
    clc
    rts

.segment "ROM_REGION_SPANS"
span_query_long:
    jsr span_query
    rtl
.segment "ROM_QD_ACCEL"
span_valid_long:
    jsr span_valid
    rtl
.segment "ROM_CLIP_PROOF"
.export span_clip_contains_rect
; Promote only a fully covered, nonempty bbox. A canonical stream cannot
; change coverage before its next X/Y edge. Canceled edges only make this
; proof conservative. Preserve the optional source mask and caller position.
span_clip_contains_rect:
    lda 27
    eor #$8000
    sta 117
    lda 31
    eor #$8000
    cmp 117
    jcc cp_return
    jeq cp_return
    lda 29
    eor #$8000
    sta 117
    lda 33
    eor #$8000
    cmp 117
    jcc cp_return
    jeq cp_return
    lda 107
    pha
    lda 109
    pha
    lda 55
    pha
    lda 57
    pha
    lda 87
    sta 95
    lda 89
    sta 97
    jsl $ff0000+span_valid_long
    bcc cp_finish
    lda 91
    sta 95
    lda 93
    sta 97
    jsl $ff0000+span_valid_long
    bcc cp_finish
    lda 27
    sta 55
    lda 29
    sta 57
    lda 87
    sta 95
    lda 89
    sta 97
    jsr cp_region
    bcc cp_finish
    lda 91
    sta 95
    lda 93
    sta 97
    jsr cp_region
    bcc cp_finish
    lda #1
    sta 127
cp_finish:
    pla
    sta 57
    pla
    sta 55
    pla
    sta 109
    pla
    sta 107
cp_return:
    lda #0
    rtl
cp_region:
    jsl $ff0000+span_query_long
    bcc @no
    lda 33
    eor #$8000
    sta 117
    lda 113
    eor #$8000
    cmp 117
    bcc @no
    lda 31
    eor #$8000
    sta 117
    lda 115
    eor #$8000
    cmp 117
    bcc @no
    sec
    rts
@no:
    clc
    rts
