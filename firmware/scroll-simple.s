; Rectangular ScrollRect geometry with a stack clip and direct exposed strips.
; Parent has pinned the managed port. Complex regions retain the general path.
.setcpu "65816"
.macpack longbranch
.export scroll_simple
.import qd_pp_to_port, qd_empty_rgn, draw_erase_bounds
.segment "ROM_SCROLL_SIMPLE"
.a16
.i16
; Parent frame: work1, port5/7, clip9/11, dx29/dy31, update33/35, area41..47.
; Carry clear: unchanged general path; carry set: completed with normal error A.
scroll_simple:
    lda 9
    sta 57
    lda 11
    sta 59
    jsr ss_check_clip
    bcc :+
    cmp #0
    jeq ss_fallback
    sec
    rtl
:
    ldy #$1c
    lda [5],y
    sta 57
    iny
    iny
    lda [5],y
    sta 59
    jsr ss_check_clip
    bcc :+
    cmp #0
    jeq ss_fallback
    sec
    rtl
:
    ; Keep unusual coordinate/sentinel cases in the established sweep.
    ldx #6
@coordinate:
    lda 41,x
    clc
    adc #$4000
    cmp #32767
    jcs ss_fallback
    dex
    dex
    bpl @coordinate
    lda 45
    sec
    sbc 41
    bvc :+
    eor #$8000
:
    jmi ss_empty
    jeq ss_empty
    lda 47
    sec
    sbc 43
    bvc :+
    eor #$8000
:
    jmi ss_empty
    jeq ss_empty
    ; Own 96-byte frame: output/strip49..83, error85, parent89/91.
    phd
    tsc
    sec
    sbc #96
    tcs
    tcd
    lda 97,s
    sta 89
    stz 91
    ldy #47
@copy_parent:
    tyx
    lda [89],y
    sta 0,x
    dey
    dey
    bpl @copy_parent
    lda 29
    jsr ss_abs
    sta 61
    lda 47
    sec
    sbc 43
    cmp 61
    jcc ss_whole
    jeq ss_whole
    lda 31
    jsr ss_abs
    sta 61
    lda 45
    sec
    sbc 41
    cmp 61
    jcc ss_whole
    jeq ss_whole
    ; Overlap B = area intersect translated(area), always a rectangle.
    lda #10
    sta 57
    lda 41
    sta 59
    lda 45
    sta 63
    lda 31
    bmi @up
    clc
    adc 41
    sta 59
    bra @horizontal
@up:
    clc
    adc 45
    sta 63
@horizontal:
    lda 43
    sta 61
    lda 47
    sta 65
    lda 29
    bmi @left
    clc
    adc 43
    sta 61
    bra @mask
@left:
    clc
    adc 47
    sta 65
@mask:
    tdc
    clc
    adc #57
    sta 67
    stz 69
    tdc
    clc
    adc #67
    ldy #$18
    sta [5],y
    iny
    iny
    lda #0
    sta [5],y
    ; PPToPort captures overlapping sources before writing. The stack mask
    ; is read only and cannot relocate during its temporary allocations.
    lda 7
    pha
    lda 5
    pha
    pea 0
    tdc
    clc
    adc #41
    pha
    lda 43
    clc
    adc 29
    pha
    lda 41
    clc
    adc 31
    pha
    pea 0
    lda 1
    jsl $ff0000+qd_pp_to_port
    sta 85
    ldy #$18
    lda 9
    sta [5],y
    iny
    iny
    lda 11
    sta [5],y
    lda 85
    jne ss_finish
    ; Keep B outside the output workspace while it is reused for strips.
    ldx #6
@save_b:
    lda 59,x
    sta 13,x
    dex
    dex
    bpl @save_b
    lda 31
    beq ss_x_strip
    lda 41
    sta 49
    lda 45
    sta 53
    lda 31
    bmi @bottom_strip
    lda 13
    sta 53
    bra @y_width
@bottom_strip:
    lda 17
    sta 49
@y_width:
    lda 43
    sta 51
    lda 47
    sta 55
    jsr ss_erase_strip
    jcs ss_finish
ss_x_strip:
    lda 29
    jeq ss_one_strip
    lda 13
    sta 49
    lda 17
    sta 53
    lda 43
    sta 51
    lda 47
    sta 55
    lda 29
    bmi @right_strip
    lda 15
    sta 55
    bra @erase_x
@right_strip:
    lda 19
    sta 51
@erase_x:
    jsr ss_erase_strip
    jcs ss_finish
    lda 31
    jeq ss_one_strip
    ; Diagonal displacement exposes an L with three XOR boundary rows.
    lda 51
    sta 25
    lda 55
    sta 27
    lda #36
    sta 49
    ldx #6
@l_bounds:
    lda 41,x
    sta 51,x
    dex
    dex
    bpl @l_bounds
    lda 41
    sta 59
    lda 45
    sta 75
    lda #$3fff
    sta 65
    sta 73
    sta 81
    sta 83
    lda 15
    sta 69
    lda 19
    sta 71
    lda 31
    bmi @lower_full
    lda 13
    sta 67
    lda 43
    sta 61
    lda 47
    sta 63
    lda 25
    sta 77
    lda 27
    sta 79
    bra ss_publish
@lower_full:
    lda 17
    sta 67
    lda 25
    sta 61
    lda 27
    sta 63
    lda 43
    sta 77
    lda 47
    sta 79
    bra ss_publish
ss_one_strip:
    ldx #6
@shift_bounds:
    lda 49,x
    sta 51,x
    dex
    dex
    bpl @shift_bounds
    lda #10
    sta 49
    bra ss_publish
ss_whole:
    ldx #6
@whole_bounds:
    lda 41,x
    sta 49,x
    dex
    dex
    bpl @whole_bounds
    jsr ss_erase_strip
    jcs ss_finish
    bra ss_one_strip
ss_publish:
    lda 33
    ora 35
    beq ss_success
    pea 0
    lda 49
    pha
    lda 35
    pha
    lda 33
    pha
    ldx #$1902
    jsl $e10000
    jcs ss_finish
    pea 0
    tdc
    clc
    adc #49
    pha
    lda 35
    pha
    lda 33
    pha
    pea 0
    lda 49
    pha
    ldx #$2802
    jsl $e10000
    bra ss_finish
ss_success:
    lda #0
ss_finish:
    tax
    tsc
    clc
    adc #96
    tcs
    pld
    txa
    sec
    rtl
ss_erase_strip:
    tdc
    clc
    adc #49
    tax
    lda 1
    jsl $ff0000+draw_erase_bounds
    cmp #1
    rts
ss_abs:
    bpl :+
    eor #$ffff
    inc a
:
    rts
ss_fallback:
    lda #0
    clc
    rtl
ss_empty:
    lda 33
    ora 35
    beq :+
    lda 35
    pha
    lda 33
    pha
    lda 1
    jsl $ff0000+qd_empty_rgn
    sec
    rtl
:
    lda #0
    sec
    rtl

; A valid short region is clamped into the parent area. Carry set with zero
; means complex: retain the shared checked implementation. Nonzero is an error.
ss_check_clip:
    pea 0
    pea 0
    lda 59
    pha
    lda 57
    pha
    ldx #$1802
    jsl $e10000
    sta 61
    pla
    sta 49
    pla
    sta 51
    lda 61
    bne @return
    lda [57]
    pha
    ldy #2
    lda [57],y
    sta 59
    pla
    sta 57
    ora 59
    beq @invalid
    lda [57]
    cmp #10
    bne @complex
    lda 51
    bne @clamp
    lda 49
    cmp #10
    bcc @invalid
@clamp:
    ldx #0
    ldy #2
@edge:
    lda [57],y
    eor #$8000
    sta 61
    cpy #6
    bcs @upper
    lda 41,x
    eor #$8000
    cmp 61
    bcs @next
    bra @take
@upper:
    lda 41,x
    eor #$8000
    cmp 61
    bcc @next
@take:
    lda [57],y
    sta 41,x
@next:
    iny
    iny
    inx
    inx
    cpx #8
    bcc @edge
    lda #0
    clc
    rts
@invalid:
    lda #$0206
    sec
    rts
@complex:
    lda #0
@return:
    sec
    rts
