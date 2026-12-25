.setcpu "65816"
.macpack longbranch
.export qd_render_region
.import validate_handle_long, draw_region_masked
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_render_region:
    jml $ff0000+render_region
.segment "EXT_TOOLBOX"
render_region:
    draw_enter
    stz 15
    lda 125
    jeq region_inactive
    sta 1
    stz 3
    lda 131
    cmp #$7d04
    bne @ordinary
    lda 143,s
    sta 79
    lda 145,s
    sta 81
    bra @validate
@ordinary:
    lda 139,s
    sta 79
    lda 141,s
    sta 81
@validate:
    lda 79
    sta 9
    lda 81
    sta 11
    jsl $ff0000+validate_handle_long
    jcs region_done
    ldy #8
    lda [9],y
    sta 83
    iny
    iny
    lda [9],y
    sta 85
    lda [9]
    sta 5
    ldy #2
    lda [9],y
    sta 7
    lda 5
    ora 7
    jeq region_invalid
    lda [5]
    cmp #10
    jcc region_invalid
    bit #1
    jne region_invalid
    ldx 85
    bne @valid
    cmp 83
    jcc @valid
    jne region_invalid
@valid:
    ; Preserve shared work fields: callers may be native RAM drawing tools.
    ldy #$38
    lda [1],y
    sta 17
    iny
    iny
    lda [1],y
    sta 19
    ldy #6
@save_rect:
    tyx
    lda 1
    clc
    adc #$a6
    sta 9
    stz 11
    lda [9],y
    sta 21,x
    dey
    dey
    bpl @save_rect
    lda 1
    clc
    adc #$10e
    sta 9
    ldy #30
@save_pattern:
    tyx
    lda [9],y
    sta 43,x
    dey
    dey
    bpl @save_pattern
    inc 15
    ldy #$38
    lda 131
    xba
    and #$ff
    sec
    sbc #$79
    sta [1],y
    iny
    iny
    lda #$30
    sta [1],y
    lda 1
    clc
    adc #$a6
    sta 9
    ldy #6
@bounds:
    iny
    iny
    lda [5],y
    dey
    dey
    sta [9],y
    dey
    dey
    bpl @bounds
    lda 131
    cmp #$7d04
    bne @draw
    lda 139,s
    sta 5
    lda 141,s
    sta 7
    lda 1
    clc
    adc #$10e
    sta 9
    ldy #30
@pattern:
    lda [5],y
    sta [9],y
    dey
    dey
    bpl @pattern
@draw:
    ldx 79
    ldy 81
    lda 1
    jsl $ff0000+draw_region_masked
region_done:
    sta 75
    lda 15
    beq @finish
    ldy #$38
    lda 17
    sta [1],y
    iny
    iny
    lda 19
    sta [1],y
    lda 1
    clc
    adc #$a6
    sta 9
    stz 11
    ldy #6
@restore_rect:
    tyx
    lda 21,x
    sta [9],y
    dey
    dey
    bpl @restore_rect
    lda 1
    clc
    adc #$10e
    sta 9
    ldy #30
@restore_pattern:
    tyx
    lda 43,x
    sta [9],y
    dey
    dey
    bpl @restore_pattern
@finish:
    lda 75
    ldx 131
    cpx #$7d04
    beq @eight
    draw_finish 4
@eight:
    draw_finish 8
region_inactive:
    lda #$0402
    jmp region_done
region_invalid:
    lda #$0206
    jmp region_done
