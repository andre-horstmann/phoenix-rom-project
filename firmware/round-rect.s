; Independent rounded-rectangle rasterizer. Pixel centers determine coverage;
; rows are disjoint, so patterned/XOR operations never apply twice to a pixel.
.setcpu "65816"
.macpack longbranch
.export qd_round_rect
.import qd_rectangle, multiply32_long
.import rr_ellipse_offsets,rr_ellipse_values0,rr_ellipse_values1
.import rr_circle_values0,rr_circle_values1,rr_circle_values2
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_round_rect:
    jml $fe0000+rr_start
.segment "ROM_ROUND_RECT"
rr_start:
    draw_enter
    lda 131
    xba
    and #$ff
    sec
    sbc #$5d
    sta 19
    lda 125
    sta 1
    jeq rr_inactive
    sta 95
    stz 97
    ldy #$24
    lda [95],y
    sta 3
    iny
    iny
    lda [95],y
    sta 5
    lda 19
    cmp #4
    beq @fill
    lda 139
    sta 17
    lda 141
    sta 15
    lda 143
    sta 95
    lda 145
    sta 97
    bra @rect
@fill:
    lda 143
    sta 17
    lda 145
    sta 15
    lda 147
    sta 95
    lda 149
    sta 97
@rect:
    ldy #6
@copy:
    tyx
    lda [95],y
    sta 7,x
    sta 49,x
    dey
    dey
    bpl @copy
    lda 11
    sec
    sbc 7
    jeq rr_success
    jmi rr_success
    lda 13
    sec
    sbc 9
    jeq rr_success
    jmi rr_success
    lda 15
    bpl :+
    stz 15
:
    lda 17
    bpl :+
    stz 17
:
    lda 19
    bne @rows
    ldy #$46
    lda [3],y
    sta 21
    jeq rr_success
    jmi rr_success
    lda 13
    sec
    sbc 21
    sta 55
    lda 9
    clc
    adc 21
    sta 51
    ldy #$44
    lda [3],y
    sta 23
    jeq rr_success
    jmi rr_success
    lda 7
    clc
    adc 23
    sta 49
    lda 11
    sec
    sbc 23
    sta 53
@rows:
    lda 7
    sta 25
    lda 11
    sta 39
    ; Skip rows outside the port rectangle and its pixel image.
    ldy #16
    jsr rr_clip_top
    ldy #8
    jsr rr_clip_top
    ldy #20
    jsr rr_clip_bottom
    ldy #12
    jsr rr_clip_bottom
rr_row:
    lda 25
    eor #$8000
    sta 95
    lda 39
    eor #$8000
    cmp 95
    jcc rr_success
    jeq rr_success
    jsr rr_group_middle
    ldx #6
@outer:
    lda 7,x
    sta 41,x
    dex
    dex
    bpl @outer
    jsr rr_span
    lda 29
    sta 35
    lda 33
    sta 37
    lda 19
    bne @whole
    lda 15
    pha
    lda 17
    pha
    lda 21
    asl a
    sta 95
    lda 15
    sec
    sbc 95
    bpl :+
    lda #0
:
    sta 15
    lda 23
    asl a
    sta 95
    lda 17
    sec
    sbc 95
    bpl :+
    lda #0
:
    sta 17
    ldx #6
@inner:
    lda 49,x
    sta 41,x
    dex
    dex
    bpl @inner
    jsr rr_span
    pla
    sta 17
    pla
    sta 15
    lda 29
    cmp 33
    beq @whole
    lda 33
    pha
    lda 29
    sta 33
    lda 35
    sta 29
    jsr rr_emit
    sta 87
    pla
    sta 29
    lda 87
    jne rr_finish
    lda 37
    sta 33
    jsr rr_emit
    bra @next
@whole:
    lda 35
    sta 29
    lda 37
    sta 33
    jsr rr_emit
@next:
    cmp #0
    jne rr_finish
    lda 121
    sta 25
    jmp rr_row
rr_success:
    lda #0
    bra rr_finish
rr_inactive:
    lda #$0402
rr_finish:
    ldx 19
    cpx #4
    beq @fill_exit
    draw_finish 8
@fill_exit:
    draw_finish 12
rr_clip_top:
    lda [3],y
    eor #$8000
    sta 95
    lda 25
    eor #$8000
    cmp 95
    bcs :+
    lda [3],y
    sta 25
:
    rts
rr_clip_bottom:
    lda [3],y
    eor #$8000
    sta 95
    lda 39
    eor #$8000
    cmp 95
    bcc :+
    lda [3],y
    sta 39
:
    rts
.segment "ROM_ROUND_GROUP"
rr_emit:
    lda 29
    eor #$8000
    sta 95
    lda 33
    eor #$8000
    cmp 95
    bcc @empty
    beq @empty
    lda 25
    sta 27
    lda 121
    sta 31
    pea 0
    tdc
    clc
    adc #27
    pha
    lda 19
    cmp #4
    bne @ordinary
    lda 141
    pha
    lda 139
    pha
@ordinary:
    lda 19
    bne :+
    inc a
:
    clc
    adc #$53
    xba
    ora #4
    tax
    lda 1
    jsl $ff0000+qd_rectangle
    rts
@empty:
    lda #0
    rts
.segment "ROM_ROUND_RECT"
; Bbox 41..47, diameters 15/17 and row25 -> half-open span29/33.
rr_span_impl:
    lda 43
    sta 29
    sta 33
    lda 45
    sec
    sbc 41
    jeq @done
    jmi @done
    sta 83
    lda 47
    sec
    sbc 43
    jeq @done
    jmi @done
    sta 81
    lda 25
    sec
    sbc 41
    jmi @done
    cmp 83
    jcs @done
    sta 85
    lda 45
    dec a
    sec
    sbc 25
    cmp 85
    bcs :+
    sta 85
:
    lda 47
    sta 33
    lda 15
    jeq @done
    cmp 81
    bcs :+
    sta 81
:
    lda 17
    jeq @done
    cmp 83
    bcs :+
    sta 83
:
    jsr rr_circle_span
    jcs @done
    lda 85
    asl a
    sta 95
    lda 83
    dec a
    sec
    sbc 95
    jeq @done
    jmi @done
    sta 85
    lda 81
    tax
    jsl $ff0000+multiply32_long
    lda 117
    sta 57
    lda 119
    sta 59
    lda 83
    tax
    jsl $ff0000+multiply32_long
    lda 117
    sta 61
    sta 99
    lda 119
    sta 63
    sta 101
    lda 57
    sta 95
    lda 59
    sta 97
    jsr rr_product
    ldx #6
@rhs:
    lda 107,x
    sta 65,x
    dex
    dex
    bpl @rhs
    lda 85
    tax
    jsl $ff0000+multiply32_long
    lda 117
    sta 95
    lda 119
    sta 97
    lda 57
    sta 99
    lda 59
    sta 101
    jsr rr_product
    sec
    lda 65
    sbc 107
    sta 73
    lda 67
    sbc 109
    sta 75
    lda 69
    sbc 111
    sta 77
    lda 71
    sbc 113
    sta 79
    stz 89
    lda 81
    inc a
    lsr a
    sta 91
@search:
    lda 89
    cmp 91
    beq @found
    clc
    adc 91
    lsr a
    sta 93
    asl a
    sta 95
    lda 81
    dec a
    sec
    sbc 95
    bpl :+
    lda #0
:
    tax
    jsl $ff0000+multiply32_long
    lda 117
    sta 95
    lda 119
    sta 97
    lda 61
    sta 99
    lda 63
    sta 101
    jsr rr_product
    ldx #6
@compare:
    lda 107,x
    cmp 73,x
    bcc @inside
    bne @outside
    dex
    dex
    bpl @compare
@inside:
    lda 93
    sta 91
    bra @search
@outside:
    lda 93
    inc a
    sta 89
    bra @search
@found:
    lda 43
    clc
    adc 89
    sta 29
    lda 47
    sec
    sbc 89
    sta 33
@done:
    rts
; Unsigned 32x32 ->64, factors95/97 and99/101, result107..113.
; The carry chain avoids overflow even for the largest signed QD diameters.
rr_product:
    stz 103
    stz 105
    stz 107
    stz 109
    stz 111
    stz 113
@bit:
    lda 99
    ora 101
    jeq @done
    lsr 101
    ror 99
    bcc @shift
    clc
    lda 107
    adc 95
    sta 107
    lda 109
    adc 97
    sta 109
    lda 111
    adc 103
    sta 111
    lda 113
    adc 105
    sta 113
@shift:
    asl 95
    rol 97
    rol 103
    rol 105
    bra @bit
@done:
    rts

.segment "ROM_ROUND_GROUP"
; The straight middle has identical spans on every scan line. Emit one
; vertical band, retaining absolute pen/mask phases in the rectangle backend.
; Curved rows and all ambiguous geometry keep the existing one-row path.
rr_span:
    lda 121
    pha
    jsr rr_span_impl
    pla
    sta 121
    rts
rr_group_middle:
    lda 25
    inc a
    sta 121
    lda 17
    sta 95
    lda 15
    beq @outer_half
    lda 11
    sec
    sbc 7
    cmp 95
    bcs :+
    sta 95
:
    lda 95
    lsr a
@outer_half:
    sta 95
    clc
    adc 7
    eor #$8000
    sta 97
    lda 25
    eor #$8000
    cmp 97
    jcc @done
    lda 11
    sec
    sbc 95
    sta 99
    eor #$8000
    sta 97
    lda 25
    eor #$8000
    cmp 97
    jcs @done
    lda 39
    eor #$8000
    cmp 97
    bcs :+
    lda 39
    sta 99
:
    lda 19
    jne @commit
    lda 53
    sec
    sbc 49
    jvs @done
    jmi @commit
    jeq @commit
    sta 101
    lda 55
    sec
    sbc 51
    jvs @done
    jmi @commit
    jeq @commit
    lda 21
    asl a
    bcs @inner_square
    sta 95
    lda 15
    sec
    sbc 95
    bcc @inner_square
    beq @inner_square
    lda 23
    asl a
    bcs @inner_square
    sta 95
    lda 17
    sec
    sbc 95
    bcc @inner_square
    cmp 101
    bcc :+
    lda 101
:
    lsr a
    bra @inner_half
@inner_square:
    lda #0
@inner_half:
    sta 95
    clc
    adc 49
    eor #$8000
    sta 97
    lda 25
    eor #$8000
    cmp 97
    bcc @done
    lda 53
    sec
    sbc 95
    sta 95
    eor #$8000
    sta 97
    lda 25
    eor #$8000
    cmp 97
    bcs @done
    lda 99
    eor #$8000
    cmp 97
    bcc @commit
    lda 95
    sta 99
@commit:
    lda 99
    sta 121
@done:
    rts

.segment "ROM_ROUND_FAST"
; Exact preclassified small ellipses; other dimensions retain 64-bit geometry.
rr_circle_span:
    lda 81
    cmp #65
    bcs @no
    lda 83
    cmp #65
    bcs @no
    lda 85
    asl a
    inc a
    cmp 83
    bcs @yes
    lda 83
    asl a
    tax
    lda f:$fe0000+rr_ellipse_offsets,x
    sta 95
    lda 85
    asl a
    clc
    adc 95
    tax
    lda 81
    cmp 83
    bne @ellipse
    jsl $fe0000+rr_circle_lookup
    bra @inset
@ellipse:
    cpx #1056
    bcs @second
    lda f:$fe0000+rr_ellipse_values0,x
    bra @multiply
@second:
    lda f:$fe0000+rr_ellipse_values1-1056,x
@multiply:
    ldx 81
    jsl $ff0000+multiply32_long
    lda 81
    sec
    sbc 119
    lsr a
@inset:
    sta 95
    clc
    adc 43
    sta 29
    lda 47
    sec
    sbc 95
    sta 33
@yes:
    sec
    rts
@no:
    clc
    rts

.segment "ROM_CIRCLE_LOOKUP"
; A circle uses the exact integer pixel-center inset already classified by
; the ellipse generator. The ordinary ellipse path keeps its width multiply.
rr_circle_lookup:
    txa
    lsr a
    tax
    cpx #352
    bcs @later
    lda f:$fe0000+rr_circle_values0,x
    bra @byte
@later:
    cpx #704
    bcs @last
    lda f:$fe0000+rr_circle_values1-352,x
    bra @byte
@last:
    lda f:$fe0000+rr_circle_values2-704,x
@byte:
    and #$ff
    rtl
