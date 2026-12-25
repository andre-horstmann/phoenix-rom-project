.setcpu "65816"
.macpack longbranch
.export qd_set_port_loc, qd_get_port_loc, qd_set_port_rect, qd_get_port_rect
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_set_port_loc:
    jml $ff0000+set_loc
qd_get_port_loc:
    jml $ff0000+get_loc
qd_set_port_rect:
    jml $ff0000+set_rect
qd_get_port_rect:
    jml $ff0000+get_rect
.segment "ROM_QD_PROPERTIES"
set_loc:
    event_enter
    lda #0
    sta 13
    lda #16
    sta 15
    stz 17
    bra copy_field
get_loc:
    event_enter
    lda #0
    sta 13
    lda #16
    sta 15
    lda #1
    sta 17
    bra copy_field
set_rect:
    event_enter
    lda #16
    sta 13
    lda #8
    sta 15
    stz 17
    bra copy_field
get_rect:
    event_enter
    lda #16
    sta 13
    lda #8
    sta 15
    lda #1
    sta 17
copy_field:
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    clc
    adc 13
    sta 5
    iny
    iny
    lda [1],y
    adc #0
    sta 7
    lda 43,s
    sta 9
    lda 45,s
    sta 11
    lda 17
    bne @read
    ldy #0
@write_loop:
    lda [9],y
    sta [5],y
    iny
    iny
    cpy 15
    bcc @write_loop
    lda 1
    clc
    adc #12
    clc
    adc 13
    sta 9
    stz 11
    ldy #0
@cache_field:
    lda [5],y
    sta [9],y
    iny
    iny
    cpy 15
    bcc @cache_field
    bra @done
@read:
    ldy #0
@read_loop:
    lda [5],y
    sta [9],y
    iny
    iny
    cpy 15
    bcc @read_loop
@done:
    lda #0
    bra @finish
@inactive:
    lda #$0402
@finish:
    event_finish 4

.export qd_get_font_info
.segment "TOOLBOX"
qd_get_font_info:
    jml $ff0000+font_info_impl
.segment "ROM_QD_PROPERTIES"
font_info_impl:
    event_enter
    lda 1
    jeq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$74
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    sta 11
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
    ; The IIGS header supplies the offset, in words, of the Mac font header.
    lda [9]
    asl a
    clc
    adc 9
    sta 9
    bcc :+
    inc 11
:
    ldy #18
    lda [9],y
    sta 17
    iny
    iny
    lda [9],y
    sta 19
    iny
    iny
    lda [9],y
    sta 23
    ldy #6
    lda [9],y
    sta 21
    ; Font info includes synthetic face changes, but no extra spacing.
    ldy #$80
    lda [5],y
    sta 25
    bit #1
    beq :+
    inc 21
:
    lda 25
    bit #8
    beq :+
    inc 17
    inc 19
    inc 21
    inc 21
:
    lda 25
    bit #$10
    beq :+
    inc 19
    inc 21
:
    lda 25
    bit #4
    beq :+
    lda 19
    bne :+
    inc 19
:
    lda 43,s
    sta 9
    lda 45,s
    sta 11
    ldy #0
@write:
    tyx
    lda 17,x
    sta [9],y
    iny
    iny
    cpy #8
    bcc @write
    lda #0
    bra @finish
@inactive:
    lda #$0402
@finish:
    event_finish 4

.import unsupported_tool,property_scalar
.export property_impl,property_table,property_index
.export qd_port_property
.segment "TOOLBOX"
qd_port_property:
    jml $fe0000+property_scalar
.segment "ROM_QD_PROPERTIES"
property_impl:
    event_enter
    lda 35
    xba
    and #$ff
    tax
    lda f:$fe0000+property_index,x
    and #$ff
    cmp #$ff
    bne :+
    ldx 35
    jml $ff0000+unsupported_tool
:
    asl a
    asl a
    asl a
    tax
@found:
    lda f:$ff0000+property_table+2,x
    sta 13
    lda f:$ff0000+property_table+4,x
    sta 15
    lda f:$ff0000+property_table+6,x
    sta 17
    lda 1
    jeq @inactive
    ldy #$24
    lda [1],y
    sta 21
    iny
    iny
    lda [1],y
    sta 23
    lda 21
    clc
    adc 13
    sta 5
    lda 23
    adc #0
    sta 7
    lda 43,s
    sta 9
    lda 45,s
    sta 11
    lda 17
    cmp #2
    bcc @copy
    tsc
    clc
    adc #43
    sta 9
    stz 11
@copy:
    lda 17
    bit #1
    jeq @read
    ldy #0
@write_loop:
    lda [9],y
    sta [5],y
    iny
    iny
    cpy 15
    bcc @write_loop
    lda 13
    cmp #$18
    beq @clip_handle
    cmp #$1c
    beq @vis_handle
    ; SetFont also updates the public current-font cache used by RAM tools.
    lda 13
    cmp #$74
    bne @success
    ldy #$14e
    lda [5]
    sta [1],y
    ldy #2
    lda [5],y
    ldy #$150
    sta [1],y
    bra @success
@clip_handle:
    lda #$60
    bra @region_handle
@vis_handle:
    lda #$50
@region_handle:
    sta 27
    lda [5]
    sta 9
    ldy #2
    lda [5],y
    sta 11
    ldy 27
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
    lda 27
    cmp #$50
    bne :+
    ldy #$2a
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
:
    lda 9
    ora 11
    beq @no_region_data
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
@no_region_data:
    lda 27
    clc
    adc #4
    tay
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
    bra @success
@read:
    ldy #0
@read_loop:
    lda [5],y
    sta [9],y
    iny
    iny
    cpy 15
    bcc @read_loop
@success:
    lda #0
    bra @finish
@inactive:
    lda #$0402
@finish:
    ldx 17
    cpx #2
    jeq @no_args
    cpx #3
    bne @four_args
    ldx 15
    cpx #2
    bne @four_args
    event_finish 2
@four_args:
    event_finish 4
@no_args:
    event_finish 0
; One authoritative property definition generates both the field descriptors
; and the constant-time selector index. Duplicate selectors fail assembly.
.macro port_property selector, offset, size, kind
    .ident(.sprintf("port_property_%02x", selector)) = (*-property_table)/8
    .word selector,offset,size,kind
.endmacro
property_table:
    port_property $c6,$18,4,3
    port_property $c7,$18,4,2
    port_property $c8,$1c,4,3
    port_property $c9,$1c,4,2
    port_property $3a,$40,4,3
    port_property $29,$40,4,0
    port_property $2a,$40,50,1
    port_property $2b,$40,50,0
    port_property $2c,$44,4,3
    port_property $2d,$44,4,0
    port_property $2e,$48,2,3
    port_property $2f,$48,2,2
    port_property $30,$4a,32,1
    port_property $31,$4a,32,0
    port_property $32,$6a,8,1
    port_property $33,$6a,8,0
    port_property $34,$20,32,1
    port_property $35,$20,32,0
    port_property $3e,$90,4,3
    port_property $3f,$90,4,2
    port_property $40,$94,4,3
    port_property $41,$94,4,2
    port_property $42,$98,4,3
    port_property $43,$98,4,2
    port_property $44,$9c,4,3
    port_property $45,$9c,4,2
    port_property $46,$a2,4,3
    port_property $47,$a2,4,2
    port_property $48,$a6,4,3
    port_property $49,$a6,4,2
    port_property $94,$74,4,3
    port_property $95,$74,4,2
    port_property $98,$7c,2,3
    port_property $99,$7c,2,2
    port_property $9a,$80,2,3
    port_property $9b,$80,2,2
    port_property $9c,$82,2,3
    port_property $9d,$82,2,2
    port_property $9e,$84,4,3
    port_property $9f,$84,4,2
    port_property $a0,$8c,2,3
    port_property $a1,$8c,2,2
    port_property $a2,$8e,2,3
    port_property $a3,$8e,2,2
    port_property $d4,$88,4,3
    port_property $d5,$88,4,2
    port_property $d2,$7e,2,3
    port_property $d3,$7e,2,2
    port_property $d0,$78,4,3
    port_property $d1,$78,4,2

property_table_end:
.assert (property_table_end-property_table)/8 < 255, error, "property index byte overflow"
.segment "ROM_PROPERTY_INDEX"
property_index:
    .repeat 256, selector
        .if .defined(.ident(.sprintf("port_property_%02x", selector)))
            .byte .ident(.sprintf("port_property_%02x", selector))
        .else
            .byte $ff
        .endif
    .endrepeat

.export qd_pen_normal
.segment "TOOLBOX"
qd_pen_normal:
    jml $ff0000+pen_normal_impl
.segment "ROM_QD_PROPERTIES"
pen_normal_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda #1
    ldy #$44
    sta [5],y
    iny
    iny
    sta [5],y
    lda #0
    iny
    iny
@black:
    sta [5],y
    iny
    iny
    cpy #$6a
    bcc @black
    lda #$ffff
@mask:
    sta [5],y
    iny
    iny
    cpy #$72
    bcc @mask
    lda #0
    bra @finish
@inactive:
    lda #$0403
@finish:
    event_finish 0

.export qd_move, qd_pen_visibility
.segment "TOOLBOX"
qd_move:
    jml $ff0000+move_impl
qd_pen_visibility:
    jml $ff0000+pen_visibility_impl
.segment "ROM_QD_PROPERTIES"
move_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$40
    lda [5],y
    clc
    adc 43,s
    sta [5],y
    iny
    iny
    lda [5],y
    clc
    adc 45,s
    sta [5],y
    lda #0
    bra @finish
@inactive:
    lda #$0403
@finish:
    event_finish 4
pen_visibility_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$72
    lda [5],y
    ldx 35
    cpx #$2704
    bne @show
    dec a
    bra @store
@show:
    inc a
@store:
    sta [5],y
    lda #0
    bra @finish
@inactive:
    lda #$0403
@finish:
    event_finish 0

; Port geometry follows the documented distinction: MovePortTo moves only
; portRect; SetOrigin changes portRect, pixel bounds and the visible region.
.export qd_port_geometry, qd_port_clip
.import qd_offset_rgn, qd_copy_rgn, qd_rect_rgn
.segment "TOOLBOX"
qd_port_geometry:
    jml $ff0000+geometry_impl
qd_port_clip:
    jml $ff0000+port_clip_impl
.segment "ROM_QD_PROPERTIES"
geometry_impl:
    event_enter
    lda 1
    jeq geometry_inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda 35
    cmp #$2104
    beq geometry_size
    ldy #$10
    lda 43,s
    sec
    sbc [5],y
    sta 17
    iny
    iny
    lda 45,s
    sec
    sbc [5],y
    sta 19
    lda 35
    cmp #$2304
    bne geometry_move
    ; First move the visible region. Failure leaves the port unchanged.
    ldy #$1e
    lda [5],y
    pha
    dey
    dey
    lda [5],y
    pha
    lda 19
    pha
    lda 17
    pha
    lda 1
    jsl $ff0000+qd_offset_rgn
    jcs geometry_finish
    ldy #8
    jsr offset_port_rectangle
geometry_move:
    ldy #$10
    jsr offset_port_rectangle
    lda #0
    bra geometry_finish
geometry_size:
    ldy #$10
    lda [5],y
    clc
    adc 43,s
    ldy #$14
    sta [5],y
    ldy #$12
    lda [5],y
    clc
    adc 45,s
    ldy #$16
    sta [5],y
    lda #0
    bra geometry_finish
geometry_inactive:
    lda #$0402
geometry_finish:
    pha
    lda 1
    beq @geometry_restored
    ; 5/7 identifies the port on successful geometry paths.
    pla
    pha
    bne @geometry_restored
    ldy #22
@cache_geometry:
    lda [5],y
    pha
    tya
    clc
    adc #12
    tay
    pla
    sta [1],y
    tya
    sec
    sbc #14
    tay
    bpl @cache_geometry
@geometry_restored:
    pla
    event_finish 4
; Rectangle at port+Y, preserving the displacement in locals17/19.
offset_port_rectangle:
    lda [5],y
    clc
    adc 17
    sta [5],y
    iny
    iny
    lda [5],y
    clc
    adc 19
    sta [5],y
    iny
    iny
    lda [5],y
    clc
    adc 17
    sta [5],y
    iny
    iny
    lda [5],y
    clc
    adc 19
    sta [5],y
    rts
port_clip_impl:
    event_enter
    lda 1
    jeq geometry_inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda 35
    cmp #$b404
    beq @visible
    cmp #$b504
    bne @clipping
@visible:
    ldy #$1c
    bra @region
@clipping:
    ldy #$18
@region:
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    sta 11
    lda 35
    cmp #$b504
    beq @get
    cmp #$2504
    beq @get
    cmp #$2604
    beq @rect
    ; CopyRgn(source, destination).
    lda 45,s
    pha
    lda 45,s
    pha
    lda 11
    pha
    lda 9
    pha
    lda 1
    jsl $ff0000+qd_copy_rgn
    jmp geometry_finish
@get:
    lda 11
    pha
    lda 9
    pha
    lda 49,s
    pha
    lda 49,s
    pha
    lda 1
    jsl $ff0000+qd_copy_rgn
    jmp geometry_finish
@rect:
    lda 11
    pha
    lda 9
    pha
    lda 49,s
    pha
    lda 49,s
    pha
    lda 1
    jsl $ff0000+qd_rect_rgn
    jmp geometry_finish

.export qd_solid_pattern
.segment "TOOLBOX"
qd_solid_pattern:
    jml $ff0000+solid_pattern_impl
.segment "ROM_QD_PROPERTIES"
solid_pattern_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda 43,s
    and #$0f
    sta 17
    lda [5]
    and #$80
    beq @nibble
    lda 17
    and #3
    sta 17
    asl a
    asl a
    ora 17
    sta 17
@nibble:
    lda 17
    asl a
    asl a
    asl a
    asl a
    ora 17
    sta 17
    xba
    ora 17
    sta 17
    ldy #$4a
    lda 35
    cmp #$3704
    beq :+
    ldy #$20
:
    ldx #16
@fill:
    lda 17
    sta [5],y
    iny
    iny
    dex
    bne @fill
    lda #0
    bra @done
@inactive:
    lda #$0402
@done:
    event_finish 2

; SolidPattern(color, destination): 32 bytes in the current port's pixel mode.
.export qd_make_solid_pattern
.segment "ROM_MAKE_SOLID_GATE"
qd_make_solid_pattern:
    jml $fe0000+make_solid_pattern_impl
.segment "ROM_MAKE_SOLID"
make_solid_pattern_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda 47,s
    and #$0f
    sta 17
    lda [5]
    and #$80
    beq @nibble
    lda 17
    and #3
    sta 17
    asl a
    asl a
    ora 17
    sta 17
@nibble:
    lda 17
    asl a
    asl a
    asl a
    asl a
    ora 17
    sta 17
    xba
    ora 17
    sta 17
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    ldy #30
@fill:
    lda 17
    sta [5],y
    dey
    dey
    bpl @fill
    lda #0
    bra @done
@inactive:
    lda #$0402
@done:
    event_finish 6
