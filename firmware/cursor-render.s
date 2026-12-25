.setcpu "65816"
.macpack longbranch
.export cursor_draw, cursor_draw_current, cursor_erase, cursor_restore_vector
.export cursor_erase_for_draw, cursor_overlap_for_draw
.export qd_show_cursor, qd_hide_cursor, qd_obscure_cursor
.import new_handle, unsupported_tool, cursor_packed_draw, cursor_image_overlap, cursor_refresh, cursor_image_disjoint
.include "handle-return.inc"
.include "event-input.inc"
DRAWN = $e11310
OBSCURED = $e11312
BACKUP = $e11318
LEFT_BYTE = $e1131c
TOP_ROW = $e1131e
SAVED_WIDTH = $e11320
SAVED_HEIGHT = $e11322
LAST_X = $e11324
LAST_Y = $e11326
LAST_WORK = $e11328
.segment "TOOLBOX"
.a16
.i16
qd_show_cursor:
    jml $ff0000+show_impl
qd_hide_cursor:
    jml $ff0000+hide_impl
qd_obscure_cursor:
    jml $ff0000+obscure_impl
cursor_draw_current:
    jml $fe0000+cursor_refresh
.segment "EXT_TOOLBOX"
.macro simple_enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #10
    tcs
    tcd
.endmacro
show_impl:
    simple_enter
    lda 11
    jeq simple_inactive
    sta 9
    stz 11
    ldy #$100
    lda [9],y
    beq :+
    dec a
    sta [9],y
:
    lda 9
    jsl $ff0000+cursor_draw
    finish_call 0
hide_impl:
    simple_enter
    lda 11
    jeq simple_inactive
    sta 9
    stz 11
    jsl $ff0000+cursor_erase
    bcs simple_finish
    ldy #$100
    lda [9],y
    cmp #$ffff
    beq :+
    inc a
    sta [9],y
:
    lda #0
    bra simple_finish
obscure_impl:
    simple_enter
    lda 11
    jeq simple_inactive
    lda #1
    sta f:OBSCURED
    jsl $ff0000+cursor_erase
simple_finish:
    finish_call 0
simple_inactive:
    lda #$0402
    bra simple_finish

; Internal routines use a 64-byte native frame; no parameters are stripped.
.macro render_enter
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
.endmacro
.macro render_finish
    sta 63
    sep #$20
.a8
    lda 71,s
    and #$fe
    sta 71,s
    rep #$20
.a16
    lda 63
    beq :+
    sep #$20
.a8
    lda 71,s
    ora #1
    sta 71,s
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
    sta 69,s
    tsc
    clc
    adc #68
    tcs
    pla
    plp
    rtl
.endmacro
cursor_restore_vector:
    php
    rep #$30
    pha
    jsl $ff0000+cursor_erase
    bcs @fatal
    pla
    plp
    rtl
@fatal:
    pha
    pea 0
    pea 0
    ldx #$1503
    jsl $e10000
    jml $ff0000+unsupported_tool
cursor_erase:
    render_enter
    jsr erase_pixels
    render_finish
cursor_draw:
    render_enter
    lda 1
    bne @work_ready
    ; Event Manager callers can request the current QD work area implicitly.
    lda f:$e103c8
    sta 5
    lda f:$e103ca
    sta 7
    ora 5
    jeq draw_success
    ldy #16
    lda [5],y
    sta 1
    iny
    iny
    lda [5],y
    jne draw_success            ; QD direct pages are always in bank zero.
    lda 1
    jeq draw_success
@work_ready:
    ; Event polling does not redraw an unchanged cursor. Real drawing erases
    ; it first, and movement, HideCursor and SetCursor invalidate DRAWN.
    lda f:DRAWN
    beq @redraw
    lda f:LAST_WORK
    cmp 1
    bne @redraw
    lda f:LAST_X
    cmp f:MOUSE_X
    bne @redraw
    lda f:LAST_Y
    cmp f:MOUSE_Y
    bne @redraw
    ldy #$100
    lda [1],y
    bne @redraw
    lda f:OBSCURED
    jeq draw_success
@redraw:
    jsr erase_pixels
    jcs draw_finish
    ldy #$100
    lda [1],y
    jne draw_success
    lda f:OBSCURED
    jne draw_success
    ldy #$16c
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    ora 5
    jeq draw_success
    lda [5]
    sta 25                      ; Record height.
    jeq draw_success
    ldy #2
    lda [5],y
    sta 27                      ; Words per row including zero padding.
    cmp #2
    jcc draw_success
    lda #4
    sta 29                      ; Bits per pixel.
    lda #2
    sta 31                      ; Pixels per byte.
    lda #320
    sta 61                      ; Screen width.
    ldy #8
    lda [1],y
    and #$80
    beq :+
    lda #2
    sta 29
    lda #4
    sta 31
    lda #640
    sta 61
:
    ; Compute image size and locate the hotspot at the end of the record.
    lda 27
    asl a
    sta 27                      ; Bytes per source row.
    ldx 25
    jsr multiply16
    sta 49                      ; Bytes per image/mask.
    asl a
    clc
    adc #4
    tay
    lda [5],y
    sta 55                      ; Hotspot Y.
    iny
    iny
    lda [5],y
    sta 57                      ; Hotspot X.
    lda f:MOUSE_Y
    sec
    sbc 55
    jvs draw_success
    sta 33
    lda f:MOUSE_X
    sec
    sbc 57
    jvs draw_success
    sta 35
    ; Vertical clipping, retaining the source row where drawing begins.
    stz 37
    stz 41
    lda 33
    bpl @top_positive
    eor #$ffff
    inc a
    sta 37
    bra @height
@top_positive:
    cmp #200
    jcs draw_success
    sta 41
@height:
    lda 25
    sec
    sbc 37
    jcc draw_success
    jeq draw_success
    sta 45
    lda #200
    sec
    sbc 41
    cmp 45
    bcs :+
    sta 45
:
    ; Horizontal clipping. A wide source row may span more than 65535
    ; logical pixels; in that case it necessarily covers the clipped screen.
    stz 39
    stz 43
    lda 35
    bpl @left_positive
    eor #$ffff
    inc a
    sta 39
    bra @width
@left_positive:
    cmp 61
    jcs draw_success
    sta 43
@width:
    lda 61
    sec
    sbc 43
    sta 47
    lda 27
    sec
    sbc #2                      ; Exclude each row's padding word.
    asl a                       ; Two 4-bit pixels per byte.
    bcs @wide
    ldx 29
    cpx #2
    bne @width_no_overflow
    asl a
    bcs @wide
@width_no_overflow:
    sec
    sbc 39
    jcc draw_success
    jeq draw_success
    cmp 47
    bcs @wide
    sta 47
@wide:
    ; Save whole destination bytes, including partial bytes at either edge.
    lda 43
    jsr byte_index
    sta f:LEFT_BYTE
    lda 43
    clc
    adc 47
    clc
    adc 31
    dec a
    jsr byte_index
    sec
    sbc f:LEFT_BYTE
    sta 49
    sta f:SAVED_WIDTH
    lda 41
    sta f:TOP_ROW
    lda 45
    sta f:SAVED_HEIGHT
    jsr ensure_backup
    jcs draw_finish
    lda f:BACKUP
    sta 9
    lda f:BACKUP+2
    sta 11
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
    jsr screen_row
    clc
    adc f:LEFT_BYTE
    sta 13
    sta 55
    lda #$e1
    sta 15
    lda 45
    sta 51
    lda 49
    and #$fffe
    sta 63
@save_row:
    lda 63
    ldy #0
    cmp #0
    beq @save_tail
@save_word:
    lda [13],y
    sta [9],y
    iny
    iny
    cpy 63
    bcc @save_word
@save_tail:
    cpy 49
    beq @saved
    sep #$20
.a8
    lda [13],y
    sta [9],y
    rep #$20
.a16
@saved:
    lda 9
    clc
    adc 49
    sta 9
    bcc :+
    inc 11
:
    lda 13
    clc
    adc #160
    sta 13
    dec 51
    bne @save_row
    lda 55
    sec
    sbc f:LEFT_BYTE
    sta 13                      ; Full screen row, without left-byte offset.
    ; Source row pointers start at the vertically clipped image/mask row.
    lda 27
    ldx 25
    jsr multiply16
    sta 61
    lda 27
    ldx 37
    jsr multiply16
    clc
    adc #4
    clc
    adc 5
    sta 17
    lda 7
    adc #0
    sta 19
    lda 17
    clc
    adc 61
    sta 21
    lda 19
    adc #0
    sta 23
    jsl $fe0000+cursor_packed_draw
    lda f:MOUSE_X
    sta f:LAST_X
    lda f:MOUSE_Y
    sta f:LAST_Y
    lda 1
    sta f:LAST_WORK
    lda #1
    sta f:DRAWN
draw_success:
    lda #0
draw_finish:
    render_finish

; Allocate once for the largest possible clipped screen rectangle. Keeping
; this bounded 32000-byte buffer avoids allocation during cursor movement.
ensure_backup:
    lda f:BACKUP
    ora f:BACKUP+2
    bne @ready
    pea 0
    pea 0
    pea 0
    pea 32000
    ldy #$0a
    lda [1],y
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    tax
    pla
    sta f:BACKUP
    pla
    sta f:BACKUP+2
    txa
    bne @error
@ready:
    lda #0
    clc
    rts
@error:
    sec
    rts

; Restore exactly the bytes saved before the previous cursor was drawn.
erase_pixels:
    lda f:DRAWN
    jeq @done
    lda f:BACKUP
    sta 9
    lda f:BACKUP+2
    sta 11
    ora 9
    beq @bad_handle
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
    lda f:TOP_ROW
    sta 41
    jsr screen_row
    clc
    adc f:LEFT_BYTE
    sta 13
    lda #$e1
    sta 15
    lda f:SAVED_WIDTH
    sta 49
    lda f:SAVED_HEIGHT
    sta 45
    lda 45
    sta 51
    lda 49
    and #$fffe
    sta 63
@row:
    lda 63
    ldy #0
    cmp #0
    beq @tail
@word:
    lda [9],y
    sta [13],y
    iny
    iny
    cpy 63
    bcc @word
@tail:
    cpy 49
    beq @restored
    sep #$20
.a8
    lda [9],y
    sta [13],y
    rep #$20
.a16
@restored:
    lda 9
    clc
    adc 49
    sta 9
    bcc :+
    inc 11
:
    lda 13
    clc
    adc #160
    sta 13
    dec 51
    bne @row
    lda #0
    sta f:DRAWN
@done:
    lda #0
    clc
    rts
@bad_handle:
    lda #$0206
    sec
    rts

screen_row:
    lda 41
    asl a
    asl a
    asl a
    asl a
    asl a
    sta 55
    asl a
    asl a
    clc
    adc 55
    clc
    adc #$2000
    rts
byte_index:
    lsr a
    ldx 29
    cpx #2
    bne :+
    lsr a
:
    rts
pixel_address:
    sta 55
    jsr byte_index
    tay
    lda 55
    ldx 29
    cpx #2
    bne @mode320
    and #3
    eor #3
    asl a
    tax
    rts
@mode320:
    and #1
    eor #1
    asl a
    asl a
    tax
    rts
multiply16:
    sta 55
    stx 57
    stz 59
    lda 57
    beq @done
@bit:
    lsr 57
    bcc :+
    lda 59
    clc
    adc 55
    sta 59
:
    lda 57
    beq @done
    asl 55
    bra @bit
@done:
    lda 59
    rts

.segment "ROM_QD_ACCEL"
; Graphics-frame contract: current port at 9/11, clipped destination bbox
; at 27/29/31/33. Preserve all caller locals and registers. Only canonical
; SHR LocInfos get the overlap shortcut; unusual/aliased images fall back.
cursor_erase_for_draw:
    jsl $ff0000+cursor_overlap_for_draw
    cmp #1
    beq :+
    lda #0
    clc
    rtl
:
    jml $ff0000+cursor_erase
cursor_overlap_for_draw:
    php
    pha
    phx
    phy
    lda f:DRAWN
    jeq ced_skip
    jsl $fe0000+cursor_image_disjoint
    jcs ced_skip
    ldy #2
    lda [9],y
    cmp #$2000
    jne ced_erase
    ldy #4
    lda [9],y
    cmp #$e1
    jne ced_erase
    ldy #6
    lda [9],y
    cmp #160
    jne ced_erase
    jsl $fe0000+cursor_image_overlap
    cmp #0
    beq ced_skip
ced_erase:
    ply
    plx
    pla
    plp
    lda #1
    clc
    rtl
ced_skip:
    ply
    plx
    pla
    plp
    lda #0
    clc
    rtl
