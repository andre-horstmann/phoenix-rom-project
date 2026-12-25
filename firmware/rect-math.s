.setcpu "65816"
.macpack longbranch
.export qd_rect_math
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_rect_math:
    jml $ff0000+rect_math
.segment "ROM_RECT_MATH"
rect_math:
    draw_enter
    lda 131
    cmp #$8004
    jcs point_math
    cmp #$4a04
    jeq set_rectangle
    cmp #$4b04
    jeq displace
    cmp #$4c04
    jeq displace
    lda 139,s
    sta 1
    lda 141,s
    sta 3
    lda 143,s
    sta 5
    lda 145,s
    sta 7
    lda 147,s
    sta 9
    lda 149,s
    sta 11
    lda 131
    cmp #$5004
    jeq points_to_rect
    cmp #$4d04
    jeq combine_rect
    cmp #$4e04
    jeq combine_rect
    ldy #6
@read:
    tyx
    lda [1],y
    sta 27,x
    dey
    dey
    bpl @read
    lda 131
    cmp #$5104
    beq equal_rect
    cmp #$4f04
    beq point_in_rect
    jsr not_empty
    sta 143,s
    lda #0
    draw_finish 4
equal_rect:
    ldy #6
@compare:
    tyx
    lda [5],y
    cmp 27,x
    bne bool_false
    dey
    dey
    bpl @compare
    bra bool_true
point_in_rect:
    jsr not_empty
    beq bool_false
    lda [5]
    eor #$8000
    sta 17
    lda 27
    eor #$8000
    cmp 17
    bcc :+
    bne bool_false
:
    lda 31
    eor #$8000
    cmp 17
    bcc bool_false
    beq bool_false
    ldy #2
    lda [5],y
    eor #$8000
    sta 17
    lda 29
    eor #$8000
    cmp 17
    bcc :+
    bne bool_false
:
    lda 33
    eor #$8000
    cmp 17
    bcc bool_false
    beq bool_false
bool_true:
    lda #$ffff
    bra bool_result
bool_false:
    lda #0
bool_result:
    sta 147,s
    lda #0
    draw_finish 8
not_empty:
    lda 27
    eor #$8000
    sta 17
    lda 31
    eor #$8000
    cmp 17
    bcc @empty
    beq @empty
    lda 29
    eor #$8000
    sta 17
    lda 33
    eor #$8000
    cmp 17
    bcc @empty
    beq @empty
    lda #$ffff
    rts
@empty:
    lda #0
    rts
set_rectangle:
    lda 147,s
    sta 1
    lda 149,s
    sta 3
    lda 143,s
    sta [1]
    ldy #2
    lda 145,s
    sta [1],y
    iny
    iny
    lda 139,s
    sta [1],y
    iny
    iny
    lda 141,s
    sta [1],y
    lda #0
    draw_finish 12
displace:
    lda 143,s
    sta 1
    lda 145,s
    sta 3
    lda 139,s
    sta 17
    lda 141,s
    sta 19
    ldy #0
    lda [1],y
    clc
    adc 17
    sta [1],y
    iny
    iny
    lda [1],y
    clc
    adc 19
    sta [1],y
    lda 131
    cmp #$4c04
    bne :+
    lda #0
    sec
    sbc 17
    sta 17
    lda #0
    sec
    sbc 19
    sta 19
:
    iny
    iny
    lda [1],y
    clc
    adc 17
    sta [1],y
    iny
    iny
    lda [1],y
    clc
    adc 19
    sta [1],y
    lda #0
    draw_finish 8
points_to_rect:
    lda [9]
    sta 27
    ldy #2
    lda [9],y
    sta 29
    lda [5]
    sta 31
    lda [5],y
    sta 33
    jmp store_rect
combine_rect:
    ; Snapshot inputs before writing, so any source may alias destination.
    ldy #6
@read:
    tyx
    lda [9],y
    sta 27,x
    lda [5],y
    sta 35,x
    dey
    dey
    bpl @read
    lda 131
    cmp #$4d04
    beq @intersection
    ; An empty input contributes no area to a union.
    jsr not_empty
    beq @second
    lda 35
    eor #$8000
    sta 17
    lda 39
    eor #$8000
    cmp 17
    bcc store_rect
    beq store_rect
    lda 37
    eor #$8000
    sta 17
    lda 41
    eor #$8000
    cmp 17
    bcc store_rect
    beq store_rect
    lda #0
    bra @choose
@second:
    ldx #6
@copy:
    lda 35,x
    sta 27,x
    dex
    dex
    bpl @copy
    bra store_rect
@intersection:
    lda #1
@choose:
    sta 21
    ldx #0
@edge:
    lda 27,x
    eor #$8000
    sta 17
    lda 35,x
    eor #$8000
    cmp 17
    lda #0
    rol a
    eor 21
    cpx #4
    bcc :+
    eor #1
:
    and #1
    bne :+
    lda 35,x
    sta 27,x
:
    inx
    inx
    cpx #8
    bcc @edge
    lda 131
    cmp #$4d04
    bne store_rect
    jsr not_empty
    sta 151,s
    bne store_rect
    stz 27
    stz 29
    stz 31
    stz 33
store_rect:
    ldy #6
@write:
    tyx
    lda 27,x
    sta [1],y
    dey
    dey
    bpl @write
    lda #0
    draw_finish 12

point_math:
    lda 139,s
    sta 1
    lda 141,s
    sta 3
    lda 143,s
    sta 5
    lda 145,s
    sta 7
    lda 131
    cmp #$8204
    beq @set
    lda [1]
    sta 27
    ldy #2
    lda [1],y
    sta 29
    lda 131
    cmp #$8304
    jeq @equal
    cmp #$8404
    jcs @convert
    ; AddPt/SubPt read the source point before replacing the destination.
    lda [5]
    sta 31
    lda [5],y
    sta 33
    lda 131
    cmp #$8104
    beq @subtract
    lda 27
    clc
    adc 31
    sta 27
    lda 29
    clc
    adc 33
    bra @horizontal
@subtract:
    lda 27
    sec
    sbc 31
    sta 27
    lda 29
    sec
    sbc 33
@horizontal:
    sta 29
    bra @store_eight
@set:
    lda 139,s
    sta 27
    lda 141,s
    sta 29
    lda 143,s
    sta 1
    lda 145,s
    sta 3
@store_eight:
    lda 27
    sta [1]
    ldy #2
    lda 29
    sta [1],y
    lda #0
    draw_finish 8
@equal:
    lda [5]
    cmp 27
    bne @different
    lda [5],y
    cmp 29
    bne @different
    lda #$ffff
    bra @result
@different:
    lda #0
@result:
    sta 147,s
    lda #0
    draw_finish 8
@convert:
    lda 125
    sta 9
    stz 11
    beq @store_four
    ldy #$24
    lda [9],y
    sta 5
    iny
    iny
    lda [9],y
    sta 7
    ldy #8
    lda [5],y
    sta 31
    iny
    iny
    lda [5],y
    sta 33
    lda 131
    cmp #$8504
    beq @to_local
    lda #0
    sec
    sbc 31
    sta 31
    lda #0
    sec
    sbc 33
    sta 33
@to_local:
    lda 27
    clc
    adc 31
    sta 27
    lda 29
    clc
    adc 33
    sta 29
@store_four:
    lda 27
    sta [1]
    ldy #2
    lda 29
    sta [1],y
    lda #0
    draw_finish 4
