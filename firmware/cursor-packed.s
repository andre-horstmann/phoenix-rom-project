; Compose packed cursor image/mask bytes, preserving clipped edge bits.
; Pixel semantics are unchanged: (screen OR mask) XOR image.
.setcpu "65816"
.macpack longbranch
.export cursor_packed_draw
.import cursor_word_draw,cursor_verified_draw
.segment "ROM_CURSOR_PACKED"
.a16
.i16
; Caller is cursor-render's 64-byte private frame, with resolved source rows.
; 13/15 screen row, 17/19 image row, 21/23 mask row, 27 rowBytes,
; 29 bits/pixel, 31 pixels/byte, 39 sourceX, 43 destinationX,
; 45 height, 47 width, 49 saved destination bytes/row.
cursor_packed_draw:
    jsl $fe0000+cursor_verified_draw
    bcc :+
    lda #0
    clc
    rtl
:
    lda 39
    lsr a
    ldx 29
    cpx #4
    beq :+
    lsr a
:
    sta 33                      ; First source byte, possibly -1 after phase.
    lda 31
    dec a
    sta 63
    lda 39
    and 63
    asl a
    ldx 29
    cpx #2
    beq :+
    asl a
:
    sta 3                       ; Source bit phase.
    lda 43
    and 63
    asl a
    ldx 29
    cpx #2
    beq :+
    asl a
:
    sta 57                      ; Destination bit phase.
    lda 3
    sec
    sbc 57
    bcs :+
    dec 33
:
    and #7
    sta 3                       ; Shift for a big-endian two-byte window.
    lda #$ff
    ldx 57
@first_mask:
    cpx #0
    beq @first_done
    lsr a
    dex
    bra @first_mask
@first_done:
    sta 35
    lda 43
    clc
    adc 47
    and 63
    asl a
    ldx 29
    cpx #2
    beq :+
    asl a
:
    cmp #0
    beq @whole_last
    eor #7
    inc a
    tax
    lda #$ff
@last_mask:
    asl a
    dex
    bne @last_mask
    and #$ff
    bra @last_done
@whole_last:
    lda #$ff
@last_done:
    sta 37
    lda f:$e1131c
    sta 39                      ; Destination byte index within screen row.
    stz 51
    jsl $fe0000+cursor_word_draw
    bcc cp_row
    lda #0
    clc
    rtl
cp_row:
    stz 53
cp_byte:
    lda 33
    clc
    adc 53
    tay
    cpy #$ffff
    beq @before_image
    lda [17],y
    xba
    bra @image_window
@before_image:
    lda [17]
    and #$ff                    ; Zero prefix before the first cursor byte.
@image_window:
    ldx 3
    beq @image_ready
@image_shift:
    asl a
    dex
    bne @image_shift
@image_ready:
    xba
    and #$ff
    sta 59
    cpy #$ffff
    beq @before_mask
    lda [21],y
    xba
    bra @mask_window
@before_mask:
    lda [21]
    and #$ff
@mask_window:
    ldx 3
    beq @mask_ready
@mask_shift:
    asl a
    dex
    bne @mask_shift
@mask_ready:
    xba
    and #$ff
    sta 61
    ora 59
    beq cp_next_byte
    lda #$ff
    sta 63
    lda 53
    bne :+
    lda 35
    sta 63
:
    lda 53
    inc a
    cmp 49
    bne :+
    lda 37
    and 63
    sta 63
:
    lda 59
    and 63
    sta 59
    lda 61
    and 63
    sta 61
    lda 39
    clc
    adc 53
    tay
    lda [13],y
    and #$ff
    ora 61
    eor 59
    sep #$20
.a8
    sta [13],y
    rep #$20
.a16
cp_next_byte:
    inc 53
    lda 53
    cmp 49
    jcc cp_byte
cp_next_row:
    lda 13
    clc
    adc #160
    sta 13
    lda 17
    clc
    adc 27
    sta 17
    bcc :+
    inc 19
:
    lda 21
    clc
    adc 27
    sta 21
    bcc :+
    inc 23
:
    inc 51
    lda 51
    cmp 45
    jcc cp_row
    lda #0
    clc
    rtl

.segment "ROM_CURSOR_OVERLAP"
.export cursor_image_overlap
; Standard SHR storage, any valid signed coordinate origin. The outer caller
; saved all registers/P; retain every graphics-frame local. Stack context:
; image height1/width3, physical top5/bottom7/left9/right11.
cursor_image_overlap:
    cld
    tsc
    sec
    sbc #12
    tcs
    ldy #12
    lda [9],y
    ldy #8
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    jeq ci_overlap
    cmp #201
    jcs ci_overlap
    sta 1,s
    ldy #14
    lda [9],y
    ldy #10
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    jeq ci_overlap
    sta 3,s
    lda [9]
    bit #$80
    beq @width320
    lda 3,s
    cmp #641
    jcs ci_overlap
    bra @coordinates
@width320:
    lda 3,s
    cmp #321
    jcs ci_overlap
@coordinates:
    ldy #8
    lda 27
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    sta 5,s
    lda 31
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    cmp 1,s
    bcc :+
    jne ci_overlap
:
    sta 7,s
    ldy #10
    lda 29
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    sta 9,s
    lda 33
    sec
    sbc [9],y
    jvs ci_overlap
    jmi ci_overlap
    cmp 3,s
    bcc :+
    jne ci_overlap
:
    sta 11,s
    lda f:$e1131e
    clc
    adc f:$e11322
    jcs ci_overlap
    cmp 5,s
    jcc ci_skip
    jeq ci_skip
    lda 7,s
    cmp f:$e1131e
    jcc ci_skip
    jeq ci_skip
    lda [9]
    bit #$80
    beq @x320
    lda f:$e1131c
    asl a
    asl a
    tax
    lda f:$e1131c
    clc
    adc f:$e11320
    jcs ci_overlap
    asl a
    asl a
    bra @horizontal
@x320:
    lda f:$e1131c
    asl a
    tax
    lda f:$e1131c
    clc
    adc f:$e11320
    bcs ci_overlap
    asl a
@horizontal:
    cmp 9,s
    bcc ci_skip
    beq ci_skip
    txa
    cmp 11,s
    bcs ci_skip
ci_overlap:
    ldx #1
    bra ci_finish
ci_skip:
    ldx #0
ci_finish:
    tsc
    clc
    adc #12
    tcs
    txa
    rtl
