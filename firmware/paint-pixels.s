.setcpu "65816"
.macpack longbranch
.export qd_paint_pixels
.import qd_pp_to_port, dec_busy_flag
.include "graphics-frame.inc"
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_paint_pixels:
    jml $ff0000+paint_impl
.segment "ROM_QD_PAINT_PIXELS_TAIL"
    jml $ff0000+paint_mid_adapter
.segment "ROM_FAST_DRAW"
; Native TS2 entry: saved D, dispatcher RTL, caller RTL, block pointer.
paint_mid_adapter:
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
    ; Tail-enter the private ABI: the selector marker requests the native
    ; busy decrement without adding another service frame to the guest stack.
    ldx #$ff04
    jml $ff0000+paint_impl

; PaintPixels has its own LocInfos and mask, independent of the current port.
; A private stack GrafPort reuses the packed overlap-safe copying backend.
paint_impl:
    event_enter
    lda 1
    jeq paint_inactive
    lda 43
    sta 13
    lda 45
    sta 15
    ldy #4
    lda [13],y
    sta 21
    iny
    iny
    lda [13],y
    sta 23
    ldy #18
    lda [13],y
    sta 25
    iny
    iny
    lda [13],y
    sta 27
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    sep #$20
.a8
    lda f:$e100cb
    sta 19
    cmp #$ff
    beq :+
    inc a
:
    sta f:$e100cb
    rep #$20
.a16
    tsc
    sec
    sbc #184
    tcs
    inc a
    sta 9
    stz 11
    ldy #168
    lda #0
@clear:
    sta [9],y
    dey
    dey
    bpl @clear
    ldy #14
@loc:
    lda [21],y
    sta [9],y
    dey
    dey
    bpl @loc
    ldy #8
@bounds:
    lda [21],y
    pha
    tya
    clc
    adc #8
    tay
    pla
    sta [9],y
    tya
    sec
    sbc #6
    tay
    cpy #16
    bcc @bounds
    lda 25
    ora 27
    bne @mask_ready
    lda 9
    clc
    adc #170
    sta 21
    stz 23
    lda #10
    sta [21]
    ldy #2
    ldx #16
@clip_bounds:
    phy
    txy
    lda [9],y
    ply
    sta [21],y
    iny
    iny
    inx
    inx
    cpy #10
    bcc @clip_bounds
    lda 9
    clc
    adc #180
    sta 29
    stz 31                     ; Temporary bank zero; event_finish replaces A.
    lda 21
    sta [29]
    ldy #2
    lda #0
    sta [29],y
    lda 29
    sta 25
    stz 27
@mask_ready:
    ldy #$18
    lda 25
    sta [9],y
    ldy #$1c
    sta [9],y
    ldy #$1a
    lda 27
    sta [9],y
    ldy #$1e
    sta [9],y
    ldy #$24
    lda 9
    sta [1],y
    iny
    iny
    lda #0
    sta [1],y
    ldy #12
    lda [13],y
    sta 21
    iny
    iny
    lda [13],y
    sta 23
    ldy #2
    lda [13],y
    pha
    lda [13]
    pha
    ldy #10
    lda [13],y
    pha
    ldy #8
    lda [13],y
    pha
    ldy #2
    lda [21],y
    pha
    lda [21]
    pha
    ldy #16
    lda [13],y
    pha
    lda 1
    ldx #$d604
    jsl $ff0000+qd_pp_to_port
    sta 17
    ldy #$24
    lda 5
    sta [1],y
    iny
    iny
    lda 7
    sta [1],y
    sep #$20
.a8
    lda 19
    sta f:$e100cb
    rep #$20
.a16
    tdc
    tcs
    lda 17
    bra paint_return
paint_inactive:
    lda #$0402
paint_return:
    sta 17
    lda 35
    cmp #$ff04
    bne @finish
    jsl $ff0000+dec_busy_flag
    stz 35
@finish:
    lda 17
    event_finish 4
