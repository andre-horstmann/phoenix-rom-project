.setcpu "65816"
.macpack longbranch
.export qd_line
.import qd_render_region, qd_rectangle, draw_rectangle_bounds
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_line:
    jml $ff0000+line_impl
.segment "ROM_LINES"
; Lines are rasterized to one horizontal union span per affected row. This
; prevents a thick pen from applying XOR more than once to overlapping pixels.
; The resulting temporary region uses the shared pattern/mask/clip renderer.
.macro port_edge source,dest,lower
    ldy #source
    lda [5],y
    eor #$8000
    sta 113
    lda dest
    eor #$8000
    cmp 113
    .if lower
        bcs :+
    .else
        bcc :+
    .endif
    lda [5],y
    sta dest
:
.endmacro
.macro local_edge source,dest,lower
    lda source
    eor #$8000
    sta 113
    lda dest
    eor #$8000
    cmp 113
    .if lower
        bcs :+
    .else
        bcc :+
    .endif
    lda source
    sta dest
:
.endmacro
line_impl:
    draw_enter
    stz 9
    stz 11
    stz 13
    stz 15
    stz 107
    lda 125
    jeq line_inactive
    sta 1
    stz 3
    ldy #$24
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ldy #$40
    lda [5],y
    sta 37
    iny
    iny
    lda [5],y
    sta 39
    lda 139,s
    sta 41
    lda 141,s
    sta 43
    lda 131
    cmp #$3d04
    bne @absolute
    lda 41
    clc
    adc 37
    sta 41
    lda 43
    clc
    adc 39
    sta 43
@absolute:
    lda 41
    sta 75
    lda 43
    sta 77
    ldy #$72
    lda [5],y
    jmi line_success
    ldy #$44
    lda [5],y
    sta 33
    jeq line_success
    jmi line_success
    iny
    iny
    lda [5],y
    sta 35
    jeq line_success
    jmi line_success
    jsl $fe0000+line_axis_bounds
    bcc :+
    jmp axis_line_hold
:
    ldy #16
    ldx #0
@port_rect:
    lda [5],y
    sta 25,x
    iny
    iny
    inx
    inx
    cpx #8
    bcc @port_rect
    port_edge 8,25,1
    port_edge 10,27,1
    port_edge 12,29,0
    port_edge 14,31,0
    ; Narrow rows to the line's swept vertical extent before allocating.
    lda 37
    eor #$8000
    sta 113
    lda 41
    eor #$8000
    cmp 113
    bcc @end_above
    lda 37
    sta 63
    lda 41
    bra @vertical_extent
@end_above:
    lda 41
    sta 63
    lda 37
@vertical_extent:
    clc
    adc 33
    bvc :+
    lda #$7fff
:
    sta 67
    local_edge 63,25,1
    local_edge 67,29,0
    lda 29
    sec
    sbc 25
    bvc :+
    eor #$8000
:
    jeq line_success
    jmi line_success
    cmp #4680
    jcs line_memory
    sta 71
    lda 31
    sec
    sbc 27
    bvc :+
    eor #$8000
:
    jeq line_success
    jmi line_success
    ; Complex region coordinates reserve $3FFF as the row/edge sentinel.
    lda 25
    cmp #$c000
    bcs :+
    bit #$8000
    jne line_memory
:
    lda 29
    bpl :+
    bra @x_range
:
    cmp #$3fff
    jcs line_memory
@x_range:
    lda 27
    cmp #$c000
    bcs :+
    bit #$8000
    jne line_memory
:
    lda 31
    bmi :+
    cmp #$3fff
    jcs line_memory
:
    ; Heap compaction must not invalidate the active window's port pointer.
    sep #$20
.a8
    lda f:$e100cb
    sta 111
    cmp #$ff
    beq :+
    inc a
:
    sta f:$e100cb
    rep #$20
.a16
    inc 107
    ; Axis-aligned strokes are one filled rectangle; no temporary MM handles.
    lda 37
    cmp 41
    jeq axis_line
    lda 39
    cmp 43
    jeq axis_line
    lda 71
    asl a
    asl a
    sta 73
    jsr allocate_buffer
    jcs line_done
    stx 9
    sty 11
    lda [9]
    sta 17
    ldy #2
    lda [9],y
    sta 19
    lda 71
    asl a
    sta 113
    asl a
    clc
    adc 113
    asl a
    clc
    adc 113
    clc
    adc #18
    jsr allocate_buffer
    jcs line_done
    stx 13
    sty 15
    lda [13]
    sta 21
    ldy #2
    lda [13],y
    sta 23
    ldy #0
@empty_rows:
    lda #$7fff
    sta [17],y
    iny
    iny
    lda #$8000
    sta [17],y
    iny
    iny
    cpy 73
    bcc @empty_rows
    lda #$7fff
    sta 115
    sta 117
    lda #$8000
    sta 119
    sta 121
    jsr set_line_steps
@anchor:
    jsr add_pen_rectangle
    lda 59
    beq @rasterized
    dec 59
    lda 61
    bne @major_y
    lda 39
    clc
    adc 49
    sta 39
    lda 57
    sec
    sbc 55
    sta 57
    bcs @anchor
    clc
    adc 53
    sta 57
    lda 37
    clc
    adc 51
    sta 37
    bra @anchor
@major_y:
    inc 37
    lda 57
    sec
    sbc 55
    sta 57
    bcs @anchor
    clc
    adc 53
    sta 57
    lda 39
    clc
    adc 49
    sta 39
    bra @anchor
@rasterized:
    lda 115
    cmp #$7fff
    jeq line_success
    jsr build_line_region
    lda 15
    pha
    lda 13
    pha
    lda 1
    ldx #$7a04
    jsl $ff0000+qd_render_region
    bra line_done
line_success:
    lda #0
    bra line_done
line_inactive:
    lda #$0402
    bra line_done
line_memory:
    lda #$0201
line_done:
    sta 109
    lda 13
    ora 15
    beq :+
    lda 15
    pha
    lda 13
    pha
    ldx #$1002
    jsl $e10000
:
    lda 9
    ora 11
    beq :+
    lda 11
    pha
    lda 9
    pha
    ldx #$1002
    jsl $e10000
:
    lda 107
    beq :+
    sep #$20
.a8
    lda 111
    sta f:$e100cb
    rep #$20
.a16
:
    lda 109
    bne @return
    ldy #$40
    lda 75
    sta [5],y
    iny
    iny
    lda 77
    sta [5],y
@return:
    lda 109
    draw_finish 4

; Common small axes need no duplicate port bbox/row-sweep preparation.
axis_line_hold:
    sep #$20
.a8
    lda f:$e100cb
    sta 111
    cmp #$ff
    beq :+
    inc a
:
    sta f:$e100cb
    rep #$20
.a16
    inc 107
; Preserve native work scratch just as the region-based line path does.
axis_line:
    lda 39
    eor #$8000
    sta 113
    lda 43
    eor #$8000
    cmp 113
    bcc @left_end
    lda 39
    sta 27
    lda 43
    bra @right
@left_end:
    lda 43
    sta 27
    lda 39
@right:
    clc
    adc 35
    bvs @fallback_error
    sta 31
    tdc
    clc
    adc #25
    tax
    lda 1
    jsl $ff0000+draw_rectangle_bounds
    jmp line_done
@fallback_error:
    jmp line_memory

; A=bytes, return long handle X/Y and error A/carry. Each buffer is locked
; and bank-local; all ownership belongs to the current QuickDraw user ID.
allocate_buffer:
    sta 113
    pea 0
    pea 0
    pea 0
    pha
    ldy #$0a
    lda [1],y
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 109
    pla
    tax
    pla
    tay
    lda 109
    beq :+
    sec
    rts
:
    clc
    rts

; Canonical top-to-bottom direction makes reverse drawing select the same
; pixels and gives the native QuickDraw raster phase on either slope.
set_line_steps:
    lda 43
    eor #$8000
    sta 113
    lda 39
    eor #$8000
    cmp 113
    bcc @x_positive
    beq @x_positive
    lda 39
    sec
    sbc 43
    sta 45
    lda #$ffff
    bra @x_step
@x_positive:
    lda 43
    sec
    sbc 39
    sta 45
    lda #1
@x_step:
    sta 49
    lda 41
    eor #$8000
    sta 113
    lda 37
    eor #$8000
    cmp 113
    bcc @y_positive
    beq @y_positive
    lda 37
    sec
    sbc 41
    sta 47
    lda #$ffff
    bra @y_step
@y_positive:
    lda 41
    sec
    sbc 37
    sta 47
    lda #1
@y_step:
    sta 51
    ; Use the topmost endpoint first. Horizontal lines use left-to-right.
    lda 47
    beq @horizontal_order
    lda 51
    bmi @reverse
    bra @canonical
@horizontal_order:
    lda 49
    bpl @canonical
@reverse:
    jsr swap_endpoints
    lda 49
    eor #$ffff
    inc a
    sta 49
    lda 51
    eor #$ffff
    inc a
    sta 51
@canonical:
    lda 45
    cmp 47
    bcc @choose_y
    stz 61
    sta 53
    lda 47
    sta 55
    bra @remaining
@choose_y:
    lda #1
    sta 61
    lda 47
    sta 53
    lda 45
    sta 55
@remaining:
    stz 57
    lda 53
    sta 59
    rts
swap_endpoints:
    lda 37
    pha
    lda 41
    sta 37
    pla
    sta 41
    lda 39
    pha
    lda 43
    sta 39
    pla
    sta 43
    rts

add_pen_rectangle:
    lda 37
    sta 63
    clc
    adc 33
    bvc :+
    lda #$7fff
:
    sta 65
    lda 39
    sta 67
    clc
    adc 35
    bvc :+
    lda #$7fff
:
    sta 69
    local_edge 25,63,1
    local_edge 29,65,0
    local_edge 27,67,1
    local_edge 31,69,0
    lda 65
    eor #$8000
    sta 113
    lda 63
    eor #$8000
    cmp 113
    jcs @done
    lda 69
    eor #$8000
    sta 113
    lda 67
    eor #$8000
    cmp 113
    jcs @done
    local_edge 63,115,0
    local_edge 67,117,0
    local_edge 65,119,1
    local_edge 69,121,1
    lda 63
    sec
    sbc 25
    asl a
    asl a
    tay
@row:
    lda 67
    eor #$8000
    sta 113
    lda [17],y
    eor #$8000
    cmp 113
    bcc :+
    lda 67
    sta [17],y
:
    iny
    iny
    lda 69
    eor #$8000
    sta 113
    lda [17],y
    eor #$8000
    cmp 113
    bcs :+
    lda 69
    sta [17],y
:
    iny
    iny
    inc 63
    lda 63
    cmp 65
    bne @row
@done:
    rts

; Convert row unions to the standard XOR-edge region representation.
build_line_region:
    lda #10
    sta 81
    stz 83
    stz 85
    stz 93
    lda 25
    sta 91
@row:
    ldy 93
    lda [17],y
    sta 87
    eor #$8000
    sta 113
    iny
    iny
    lda [17],y
    sta 89
    eor #$8000
    cmp 113
    bcc @empty
    beq @empty
    bra @compare
@empty:
    stz 87
    stz 89
@compare:
    jsr compare_row
    lda 93
    clc
    adc #4
    sta 93
    inc 91
    lda 91
    cmp 29
    bne @row
    stz 87
    stz 89
    jsr compare_row
    lda #$3fff
    jsr append_word
    lda 81
    sta [21]
    ldy #2
    ldx #0
@bounds:
    lda 115,x
    sta [21],y
    iny
    iny
    inx
    inx
    cpx #8
    bcc @bounds
    rts
compare_row:
    lda 87
    cmp 83
    bne @changed
    lda 89
    cmp 85
    beq @done
@changed:
    jsr emit_edges
    lda 87
    sta 83
    lda 89
    sta 85
@done:
    rts
emit_edges:
    stz 95
    lda 83
    cmp 85
    beq @current
    sta 99
    lda 85
    sta 101
    lda #4
    sta 95
@current:
    lda 87
    cmp 89
    beq @sort
    ldx 95
    sta 99,x
    lda 89
    sta 101,x
    inx
    inx
    inx
    inx
    stx 95
@sort:
    lda #4
    sta 97
@pass:
    ldx #0
@pair:
    txa
    clc
    adc #2
    cmp 95
    bcs @next_pass
    lda 99,x
    eor #$8000
    sta 113
    lda 101,x
    eor #$8000
    cmp 113
    bcs @ordered
    lda 99,x
    pha
    lda 101,x
    sta 99,x
    pla
    sta 101,x
@ordered:
    inx
    inx
    bra @pair
@next_pass:
    dec 97
    bne @pass
    lda 91
    jsr append_word
    ldx #0
@edge:
    cpx 95
    bcs @end
    txa
    clc
    adc #2
    cmp 95
    bcs @emit
    lda 99,x
    cmp 101,x
    bne @emit
    inx
    inx
    inx
    inx
    bra @edge
@emit:
    lda 99,x
    jsr append_word
    inx
    inx
    bra @edge
@end:
    lda #$3fff
    jsr append_word
    rts
append_word:
    ldy 81
    sta [21],y
    iny
    iny
    sty 81
    rts

.segment "ROM_LINE_BOUNDS"
; Narrow common axes only; unusual pen extents and signed/sentinel cases use
; the existing checked path. The shared renderer performs exact port clipping.
line_axis_bounds:
    lda 37
    cmp 41
    beq @axis
    lda 39
    cmp 43
    bne @no
@axis:
    lda 33
    cmp #201
    bcs @no
    lda 35
    cmp #641
    bcs @no
    lda 37
    cmp #200
    bcs @no
    lda 41
    cmp #200
    bcs @no
    lda 39
    cmp #640
    bcs @no
    lda 43
    cmp #640
    bcs @no
    lda 37
    cmp 41
    bcc @start_above
    lda 41
    sta 25
    lda 37
    bra @bottom
@start_above:
    sta 25
    lda 41
@bottom:
    clc
    adc 33
    sta 29
    sec
    rtl
@no:
    clc
    rtl
