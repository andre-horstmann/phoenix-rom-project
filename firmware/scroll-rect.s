.setcpu "65816"
.macpack longbranch
.export qd_scroll_rect
.import qd_new_rgn, qd_dispose_rgn, qd_empty_rgn, qd_rect_rgn, qd_copy_rgn
.import qd_region_boolean, qd_offset_rgn, qd_render_region, qd_pp_to_port
.import dec_busy_flag, find_handle, scroll_simple
.segment "TOOLBOX"
.a16
.i16
qd_scroll_rect:
    jml $ff0000+scroll_impl
.segment "ROM_QD_SCROLL_RECT_TAIL"
    jml $ff0000+scroll_mid_adapter
.segment "ROM_LINES"
scroll_mid_adapter:
    tdc
    tax
    pld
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
    ldx #$ff04
    jmp scroll_impl
.segment "ROM_SCROLL"
scroll_impl:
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
    stz 13
    stz 15
    stz 17
    stz 19
    stz 53
    stz 55
    lda 1
    jeq sc_inactive
    lda 75,s
    sta 33
    lda 77,s
    sta 35
    lda 79,s
    sta 31
    lda 81,s
    sta 29
    ora 31
    jne sc_move
    lda 33
    ora 35
    jeq sc_success
    lda 35
    pha
    lda 33
    pha
    lda 1
    jsl $ff0000+qd_empty_rgn
    jmp sc_done
sc_move:
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$18
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    sta 11
    lda 83,s
    sta 37
    lda 85,s
    sta 39
    ; First intersect signed rectangles without allocating region machinery.
    ldy #6
@rect:
    tyx
    lda [37],y
    sta 41,x
    dey
    dey
    bpl @rect
    ldx #16
    jsr sc_clamp_rect
    ldx #8
    jsr sc_clamp_rect
    lda 41
    sec
    sbc 45
    bvc :+
    eor #$8000
:
    jpl sc_empty
    lda 43
    sec
    sbc 47
    bvc :+
    eor #$8000
:
    jpl sc_empty
    ; Pin a managed GrafPort while temporary regions can resize. A stack
    ; or static port has no owner. Unlike raising NoMove globally, this
    ; permits our own temporary region payloads to grow and relocate.
    pea 0
    pea 0
    lda 7
    pha
    lda 5
    pha
    jsl $ff0000+find_handle
    pla
    sta 37
    pla
    sta 39
    ora 37
    beq :+
    ldy #4
    lda [37],y
    sta 23
    ora #$8000
    sta [37],y
    inc 53
:
    jsl $fe0000+scroll_simple
    jcs sc_done
    pea 0
    pea 0
    lda 1
    jsl $ff0000+qd_new_rgn
    sta 21
    pla
    sta 13
    pla
    sta 15
    lda 21
    jne sc_done
    lda 15
    pha
    lda 13
    pha
    pea 0
    tdc
    clc
    adc #41
    pha
    lda 1
    jsl $ff0000+qd_rect_rgn
    jcs sc_done
    ; The entire scroll area is the intersection, including source holes.
    lda 9
    sta 57
    lda 11
    sta 59
    jsr sc_intersect
    jcs sc_done
    ldy #$1c
    lda [5],y
    sta 57
    iny
    iny
    lda [5],y
    sta 59
    jsr sc_intersect
    jcs sc_done
    lda [13]
    sta 57
    ldy #2
    lda [13],y
    sta 59
    ldy #2
@bbox:
    tyx
    lda [57],y
    sta 39,x
    iny
    iny
    cpy #10
    bcc @bbox
    lda 41
    sec
    sbc 45
    bvc :+
    eor #$8000
:
    jpl sc_empty
    lda 43
    sec
    sbc 47
    bvc :+
    eor #$8000
:
    jpl sc_empty
    ; A displacement at least as large as the bbox exposes the whole area.
    lda 29
    jsr sc_abs
    sta 61
    lda 47
    sec
    sbc 43
    cmp 61
    jcc sc_expose_all
    jeq sc_expose_all
    lda 31
    jsr sc_abs
    sta 61
    lda 45
    sec
    sbc 41
    cmp 61
    jcc sc_expose_all
    jeq sc_expose_all
    pea 0
    pea 0
    lda 1
    jsl $ff0000+qd_new_rgn
    sta 21
    pla
    sta 17
    pla
    sta 19
    lda 21
    jne sc_done
    lda 15
    pha
    lda 13
    pha
    lda 19
    pha
    lda 17
    pha
    lda 1
    jsl $ff0000+qd_copy_rgn
    jcs sc_done
    lda 19
    pha
    lda 17
    pha
    lda 29
    pha
    lda 31
    pha
    lda 1
    jsl $ff0000+qd_offset_rgn
    jcs sc_done
    lda 15
    pha
    lda 13
    pha
    lda 19
    pha
    lda 17
    pha
    lda 19
    pha
    lda 17
    pha
    lda 1
    ldx #$7104
    jsl $ff0000+qd_region_boolean
    jcs sc_done
    ; Clip destination to area INTERSECT translated(area); source holes
    ; cannot leak into destination. PPToPort snapshots before writing.
    ldy #$18
    lda 17
    sta [5],y
    iny
    iny
    lda 19
    sta [5],y
    inc 55
    lda 41
    clc
    adc 31
    sta 49
    lda 43
    clc
    adc 29
    sta 51
    lda 7
    pha
    lda 5
    pha
    pea 0
    tdc
    clc
    adc #41
    pha
    lda 51
    pha
    lda 49
    pha
    pea 0
    lda 1
    jsl $ff0000+qd_pp_to_port
    sta 21
    jsr sc_restore_clip
    lda 21
    jne sc_done
    ; Compute exposed pixels only after the copy; this supports destination
    ; aliases in the boolean engine and leaves the original clip untouched.
    lda 15
    pha
    lda 13
    pha
    lda 19
    pha
    lda 17
    pha
    lda 15
    pha
    lda 13
    pha
    lda 1
    ldx #$7304
    jsl $ff0000+qd_region_boolean
    jcs sc_done
sc_expose_all:
    lda 15
    pha
    lda 13
    pha
    lda 1
    ldx #$7b04
    jsl $ff0000+qd_render_region
    jcs sc_done
    ; Publish last so an update handle aliasing the clip/vis region cannot
    ; change which pixels are erased by this operation.
    lda 33
    ora 35
    beq sc_success
    lda 15
    pha
    lda 13
    pha
    lda 35
    pha
    lda 33
    pha
    lda 1
    jsl $ff0000+qd_copy_rgn
    jmp sc_done
sc_empty:
    lda 33
    ora 35
    beq sc_success
    lda 35
    pha
    lda 33
    pha
    lda 1
    jsl $ff0000+qd_empty_rgn
    bra sc_done
sc_success:
    lda #0
    bra sc_done
sc_inactive:
    lda #$0402
sc_done:
    sta 21
    jsr sc_restore_clip
    lda 17
    ora 19
    beq :+
    lda 19
    pha
    lda 17
    pha
    jsl $ff0000+qd_dispose_rgn
:
    lda 13
    ora 15
    beq :+
    lda 15
    pha
    lda 13
    pha
    jsl $ff0000+qd_dispose_rgn
:
    lda 53
    beq :+
    ldy #4
    lda 23
    sta [37],y
:
    lda 67
    cmp #$ff04
    bne :+
    jsl $ff0000+dec_busy_flag
    stz 67
:
    ; 64-local frame, Pascal twelve-byte argument cleanup.
    lda 21
    sta 63
    sep #$20
.a8
    lda 74,s
    sta 86,s
    rep #$20
.a16
    lda 72,s
    sta 84,s
    sep #$20
.a8
    lda 71,s
    and #$fe
    sta 83,s
    rep #$20
.a16
    lda 63
    beq :+
    sep #$20
.a8
    lda 83,s
    ora #1
    sta 83,s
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
    sta 81,s
    tsc
    clc
    adc #80
    tcs
    pla
    plp
    rtl
sc_restore_clip:
    lda 55
    beq :+
    ldy #$18
    lda 9
    sta [5],y
    iny
    iny
    lda 11
    sta [5],y
    stz 55
:
    rts
sc_intersect:
    lda 15
    pha
    lda 13
    pha
    lda 59
    pha
    lda 57
    pha
    lda 15
    pha
    lda 13
    pha
    lda 1
    ldx #$7104
    jsl $ff0000+qd_region_boolean
    rts
sc_abs:
    bpl :+
    eor #$ffff
    inc a
:
    rts
; X identifies a port/image bbox. Signed clamping, preserving empty inputs.
sc_clamp_rect:
    stx 61
    ldy #0
@edge:
    tya
    clc
    adc 61
    tay
    lda [5],y
    sta 57
    tya
    sec
    sbc 61
    tay
    tyx
    lda 41,x
    eor #$8000
    sta 59
    lda 57
    eor #$8000
    cpy #4
    bcc @lower
    cmp 59
    bcs @next
    bra @take
@lower:
    cmp 59
    bcc @next
@take:
    lda 57
    sta 41,x
@next:
    iny
    iny
    cpy #8
    bcc @edge
    rts
