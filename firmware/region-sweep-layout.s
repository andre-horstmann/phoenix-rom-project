; Choose a bounded stack bitmap/output workspace for small region operations.
; The region algebra itself remains shared with the checked heap sweep.
.setcpu "65816"
.macpack longbranch
.export region_sweep_layout
.import rect_resolve
.segment "ROM_REGION_LAYOUT"
.a16
.i16
region_sweep_layout:
    ; GS/OS invokes format callbacks on its $BE00..$BFFF system stack,
    ; immediately above its direct page. Absolute S is not free capacity:
    ; a bounded bitmap can overwrite the saved application stack at $BD48.
    ; Use the existing heap sweep in OS-reserved bank-zero memory instead.
    tsc
    cmp #$9a00
    bcc @application_stack
    cmp #$c000
    jcc layout_no
@application_stack:
    ; Leave generous stack headroom for nested public MM dispatch/callbacks.
    cmp #$0800
    jcc layout_no
    lda #32767
    sta 79
    stz 81
    lda 1
    sta 101
    lda 3
    sta 103
    jsl $ff0000+rect_resolve
    jcs layout_no
    lda 101
    sta 13
    lda 103
    sta 15
    lda 107
    sta 45
    lda 111
    sta 41
    lda 113
    sta 121
    jsr layout_scan
    jcc layout_no
    lda 5
    sta 101
    lda 7
    sta 103
    jsl $ff0000+rect_resolve
    jcs layout_no
    lda 101
    sta 17
    lda 103
    sta 19
    lda 107
    sta 47
    lda 111
    sta 43
    lda 113
    sta 123
    jsr layout_scan
    jcc layout_no
    lda 81
    cmp 79
    bcs @span
    stz 129
    lda #16
    bra @stride
@span:
    lda 79
    lsr a
    lsr a
    lsr a
    sta 129                     ; Absolute bitmap byte for the first edge.
    lda 81
    lsr a
    lsr a
    lsr a
    sec
    sbc 129
    clc
    adc #16                     ; Include the exclusive edge, round to 16.
    and #$fff0
    cmp #129
    bcs layout_no
@stride:
    sta 127
    asl a
    clc
    adc 127
    sta 131                     ; Metadata in the unused fourth quarter.
    clc
    adc 127
    clc
    adc #256
    sta 135                     ; Four bitmaps plus a 256-byte output.
    tsc
    sec
    sbc 135
    bcc layout_no
    cmp #1024
    bcc layout_no
    lda #256
    sta 137
    lda #1
    sta 133
    sec
    rtl
layout_no:
    clc
    rtl

; Bound every actual stream edge, rather than trusting the region bbox.
; The shared apply_row retains pair ordering, Y and allocation checks.
layout_scan:
    lda 107
    beq @yes
    cmp #1
    bne @complex
    ldy #4
    lda [101],y
    jsr layout_edge
    bcc @no
    ldy #8
    lda [101],y
    jsr layout_edge
    rts
@complex:
    ldy #10
@row:
    cpy 113
    bcs @no
    lda [101],y
    cmp #$3fff
    beq @yes
    iny
    iny
@edge:
    cpy 113
    bcs @no
    lda [101],y
    cmp #$3fff
    beq @end_row
    jsr layout_edge
    bcc @no
    iny
    iny
    bra @edge
@end_row:
    iny
    iny
    bra @row
@yes:
    sec
    rts
@no:
    clc
    rts
layout_edge:
    clc
    adc #$4000
    cmp #32767
    bcs @no
    cmp 79
    bcs :+
    sta 79
:
    cmp 81
    bcc :+
    sta 81
:
    sec
    rts
@no:
    clc
    rts

.export region_uniform_byte
.import emit_word_long
; Uniform output and XOR-delta bytes need one bounds/edge update, not eight
; pixel iterations. Carry clear requests the unchanged mixed-byte renderer.
region_uniform_byte:
    lda 85
    beq @delta_type
    cmp #$ff
    jne uniform_mixed
@delta_type:
    lda 87
    beq @zero_delta
    cmp #$ff
    jne uniform_mixed
    lda #1
    bra @delta_ready
@zero_delta:
    lda #0
@delta_ready:
    sta 69
    lda 85
    beq @transition
    lda #1
    sta 73
    lda 59
    cmp #$3fff
    bne :+
    lda 53
    sta 59
:
    lda 77
    eor #$8000
    sta 117
    lda 61
    eor #$8000
    cmp 117
    bcc :+
    lda 77
    sta 61
:
    lda 77
    clc
    adc #8
    eor #$8000
    sta 117
    lda 65
    eor #$8000
    cmp 117
    bcs @transition
    lda 77
    clc
    adc #8
    sta 65
@transition:
    lda 69
    cmp 67
    beq @next
    sta 67
    lda 77
    bmi :+
    cmp #$3fff
    bcs uniform_bad
:
    jsl $ff0000+emit_word_long
    bcs uniform_error
    lda #1
    sta 71
@next:
    lda 77
    clc
    adc #8
    sta 77
    lda #0
    sec
    rtl
uniform_bad:
    lda #$0432
uniform_error:
    sec
    rtl
uniform_mixed:
    clc
    rtl

; Toggle a checked half-open bit interval in a sweep bitmap. Only boundary
; bytes need masks; the interior can invert sixteen independent bits at once.
.export region_toggle_range
region_toggle_range:
    lda 93
    dec a
    lsr a
    lsr a
    lsr a
    sec
    sbc 129
    clc
    adc 115
    pha                         ; Last touched byte offset (stack word 3).
    lda 93
    and #7
    beq @full_last
    tax
    lda f:$fe0000+rt_prefix,x
    eor #$ff
    and #$ff
    bra @last_ready
@full_last:
    lda #$ff
@last_ready:
    pha                         ; Last-byte mask (stack word 1).
    lda 95
    and #7
    tax
    lda f:$fe0000+rt_prefix,x
    and #$ff
    sta 117
    lda 95
    lsr a
    lsr a
    lsr a
    sec
    sbc 129
    clc
    adc 115
    tay
    cmp 3,s
    bne @first
    lda 117
    and 1,s
    sta 117
    jsr rt_byte
    bra @done
@first:
    jsr rt_byte
    iny
@words:
    tya
    inc a
    cmp 3,s
    bcs @tail
    lda [25],y
    eor #$ffff
    sta [25],y
    iny
    iny
    bra @words
@tail:
    tya
    cmp 3,s
    beq @last
    lda #$ff
    sta 117
    jsr rt_byte
    iny
@last:
    lda 1,s
    sta 117
    jsr rt_byte
@done:
    pla
    pla
    lda 93
    sta 95
    lda #0
    clc
    rtl
rt_byte:
    lda [25],y
    eor 117
    sep #$20
.a8
    sta [25],y
    rep #$20
.a16
    rts
rt_prefix: .byte $ff,$7f,$3f,$1f,$0f,7,3,1,0
