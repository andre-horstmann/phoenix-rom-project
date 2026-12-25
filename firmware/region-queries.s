.setcpu "65816"
.macpack longbranch
.export qd_region_query
.import validate_handle_long, region_data, contains_point
.include "graphics-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_region_query:
    jml $ff0000+query_impl
.segment "EXT_TOOLBOX"
query_impl:
    draw_enter
    lda 139,s
    sta 9
    lda 141,s
    sta 11
    jsl $ff0000+validate_handle_long
    jcs query_finish
    lda 9
    sta 95
    lda 11
    sta 97
    jsr region_data
    jcs query_finish
    ldx 131
    cpx #$7504
    beq @point
    lda #0
    sta 143,s
    ldy #2
    lda [95],y
    sta 117
    ldy #6
    lda [95],y
    sec
    sbc 117
    bvc :+
    eor #$8000
:
    bmi @empty
    beq @empty
    ldy #4
    lda [95],y
    sta 117
    ldy #8
    lda [95],y
    sec
    sbc 117
    bvc :+
    eor #$8000
:
    bmi @empty
    beq @empty
    lda #0
    bra query_finish
@empty:
    lda #$ffff
    sta 143,s
    lda #0
    bra query_finish
@point:
    lda 143,s
    sta 5
    lda 145,s
    sta 7
    lda [5]
    sta 55
    ldy #2
    lda [5],y
    sta 57
    jsr contains_point
    lda #0
    bcc :+
    dec a
:
    sta 147,s
    lda #0
query_finish:
    ldx 131
    cpx #$7504
    beq @eight
    draw_finish 4
@eight:
    draw_finish 8

.export qd_offset_rgn
.segment "TOOLBOX"
qd_offset_rgn:
    jml $ff0000+offset_impl
.segment "EXT_TOOLBOX"
offset_impl:
    draw_enter
    lda 143,s
    sta 9
    lda 145,s
    sta 11
    jsl $ff0000+validate_handle_long
    jcs offset_finish
    ldy #8
    lda [9],y
    sta 83
    iny
    iny
    lda [9],y
    sta 85
    lda 9
    sta 95
    lda 11
    sta 97
    jsr region_data
    jcs offset_finish
    ; Do not walk beyond the allocation if a region header is corrupt.
    lda [95]
    sta 81
    ldx 85
    bne :+
    cmp 83
    bcc :+
    beq :+
    lda #$0206
    jmp offset_finish
:
    lda 139,s
    sta 77
    lda 141,s
    sta 79
    ldy #2
@bounds:
    lda [95],y
    clc
    adc 77
    sta [95],y
    iny
    iny
    lda [95],y
    clc
    adc 79
    sta [95],y
    iny
    iny
    cpy #10
    bcc @bounds
    lda 81
    cmp #10
    beq @done
    ldy #10
@row:
    cpy 81
    bcs @done
    lda [95],y
    cmp #$3fff
    beq @done
    clc
    adc 77
    sta [95],y
    iny
    iny
@edge:
    cpy 81
    bcs @done
    lda [95],y
    cmp #$3fff
    beq @end_row
    clc
    adc 79
    sta [95],y
    iny
    iny
    bra @edge
@end_row:
    iny
    iny
    bra @row
@done:
    lda #0
offset_finish:
    draw_finish 8
