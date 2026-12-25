; Prealigned masks for unchanged Phoenix ASCII font rows only.
.setcpu "65816"
.macpack longbranch
.export text_font_rows
.import phoenix_font_strike,phoenix_font_locations
.import font_row_indices,font_row_plane0,font_row_plane1,font_row_plane2,font_row_plane3
.segment "ROM_FONT_ROWS_PROOF"
.a16
.i16
text_font_rows:
    lda 79
    bit #1                     ; Synthetic bold keeps the live strike renderer.
    jne fr_no
    lda 37
    cmp #4
    bcc @supported_mode        ; Opaque, including inverse color output.
    cmp #8
    jcc fr_no                  ; Colored ForeCopy retains the general renderer.
@supported_mode:
    lda 41
    cmp #$ff
    jne fr_no
    lda 39
    cmp #.loword(phoenix_font_strike)
    jne fr_no
    lda 83
    cmp #174
    jne fr_no
    lda 31
    sec
    sbc 25
    cmp #9
    jcs fr_no
    lda 111
    beq @phase
    cmp #$fffd
    jcc fr_no
@phase:
    eor #$ffff
    inc a
    asl a
    tax
    lda f:$fe0000+fr_planes,x
    sta 91
    lda #$fe
    sta 93
    lda 139
    and #$ff
    cmp #32
    jcc fr_no
    cmp #127
    jcs fr_no
    asl a
    tax
    lda f:$ff0000+phoenix_font_locations,x
    cmp 43
    jne fr_no
    lda f:$ff0000+phoenix_font_locations+2,x
    sec
    sbc 43
    cmp 45
    jne fr_no
    ldx 131
    cpx #$ffff
    bne @destination_proof
    lda 149
    cmp #1
    beq @destination_ready
@destination_proof:
    ; Only unchanged-neighbor word writes are added to the public glyph path.
    ; Prove all such accesses stay in physical RAM, excluding bank-zero maps.
    lda 61
    cmp #$e0
    beq @contained
    cmp #$e1
    beq @contained
    cmp #2
    jcc fr_no
    cmp #$80
    jcs fr_no
@contained:
    lda 31
    sec
    sbc 55
    dec a
    jmi fr_no
    tax
    lda 59
    clc
    adc 99
    jcs fr_no
    clc
    adc #4
    jcs fr_no
@extent:
    cpx #0
    beq @end
    clc
    adc 17
    jcs fr_no
    dex
    bra @extent
@end:
    ldx 61
    cpx #$e0
    bcc @destination_ready
    cmp #$c001
    jcs fr_no
@destination_ready:
    lda 139
    and #$ff
    sec
    sbc #32
    asl a
    asl a
    asl a
    clc
    adc 55
    sec
    sbc 25
    sta 5
    lda 31
    sec
    sbc 55
    sta 55                     ; Remaining rows; all writes were bank-contained.
    lda 37
    cmp #4
    bcs @fore_mode
    lda 109
    ldx 37
    beq :+
    eor #$ffff
:
    sta 89
    jmp fr_opaque_row
@fore_mode:
    lda 37
    and #2
    sta 87
    lda 37
    and #4
    beq :+
    lda #$ffff
:
    sta 89
    lda 87
    beq :+
    jmp fr_white_row
:
    jmp fr_black_row
.segment "ROM_FONT_ROWS"
.macro fore_rows label,white
label:
    ldx 5
    lda f:$fe0000+font_row_indices,x
    and #$ff
    sta 7
    tay
    lda [91],y
    eor 89
    and 101
    beq @second
    ldy 99
    .if white
        ora [59],y
    .else
        eor #$ffff
        and [59],y
    .endif
    sta [59],y
@second:
    lda 105
    cmp #2
    bne @next
    ldy 7
    iny
    iny
    lda [91],y
    eor 89
    and 103
    beq @next
    ldy 99
    iny
    iny
    .if white
        ora [59],y
    .else
        eor #$ffff
        and [59],y
    .endif
    sta [59],y
@next:
    inc 5
    lda 59
    clc
    adc 17
    sta 59
    dec 55
    bne label
    sec
    rtl
.endmacro
fore_rows fr_black_row,0
fore_rows fr_white_row,1
fr_no:
    clc
    rtl
fr_planes:
    .addr font_row_plane0,font_row_plane1,font_row_plane2,font_row_plane3

.macro opaque_mask coverage
    and 107
    eor 89
    sta 57
    lda [59],y
    sta 71
    eor 57
    and coverage
    eor 71
    sta [59],y
.endmacro
.segment "ROM_FONT_OPAQUE"
fr_opaque_row:
    ldx 5
    lda f:$fe0000+font_row_indices,x
    and #$ff
    sta 7
    tay
    lda [91],y
    ldy 99
    opaque_mask 101
    lda 105
    cmp #2
    bne fr_opaque_next
    ldy 7
    iny
    iny
    lda [91],y
    ldy 99
    iny
    iny
    opaque_mask 103
fr_opaque_next:
    inc 5
    lda 59
    clc
    adc 17
    sta 59
    dec 55
    jne fr_opaque_row
    sec
    rtl
