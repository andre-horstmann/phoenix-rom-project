; Direct strike-to-word rendering for ordinary narrow 640-mode glyphs.
.setcpu "65816"
.macpack longbranch
.export text_narrow_words
.import tw_expand, tw_blend,text_font_rows
.segment "ROM_TEXT_NARROW"
.a16
.i16
; Called with text-packed's eight-word glyph context still on the stack.
; Its complete-bbox clip proof and word masks remain authoritative. Wider,
; decorated and vertically extended glyphs keep the existing renderer.
text_narrow_words:
    lda 79
    and #$1e
    jne tn_no
    lda 45
    cmp #9
    jcs tn_no
    lda 105
    cmp #3
    jcs tn_no
    lda 55
    sec
    sbc 25
    jmi tn_no
    lda 63
    clc
    adc 65
    clc
    adc 25
    cmp 31
    jmi tn_no
    jsl $fe0000+text_font_rows
    bcc :+
    rtl
:
    lda 111
    cmp #16
    bcc @shift
    cmp #$fff9
    jcc tn_no
@shift:
    clc
    adc #7
    asl a
    sta 15                     ; Fixed destination alignment for every row.
    lda 43
    and #7
    clc
    adc #7
    asl a
    sta 7                      ; Fixed strike alignment for every row.
    lda 43
    lsr a
    lsr a
    lsr a
    clc
    adc 16,s                   ; First clipped strike-row offset (JSL adds 3).
    sta 5
    lda 4,s
    sta 3                      ; Authored width mask, before optional bold.
    lda #0
    sta 87
    lda 37
    cmp #4
    bcc @opaque
    cmp #8
    bcc @compositor_ready
    and #2
    sta 91                     ; Black/white foreground is fixed for this glyph.
    lda 37
    and #4
    beq :+
    lda #$ffff
:
    sta 89                     ; Inverse coverage is expanded before sampling.
    lda #4
    sta 87
    ldx 131
    cpx #$ffff
    bne @compositor_ready
    lda 149
    cmp #1
    bne @compositor_ready
    lda 91
    clc
    adc #6                     ; Proven RAM words may preserve an odd neighbor.
    sta 87
    bra @compositor_ready
@opaque:
    lda 109
    ldx 37
    beq :+
    eor #$ffff
:
    sta 89
    lda #2
    sta 87
@compositor_ready:
    lda #2
    sta 13
    lda 79
    bit #1
    bne tn_row
    stz 13
    lda 3
    ldx 15
    jsr (tn_shifts,x)
    sta 3                      ; Width mask in final destination alignment.
    lda 43
    and #7
    clc
    adc 111
    cmp #16
    bcc @net_shift
    cmp #$fff9
    bcs @net_shift
    lda #4
    sta 13                     ; No authored ink reaches either output word.
    bra tn_row
@net_shift:
    clc
    adc #7
    asl a
    sta 7
tn_row:
    ldy 5
    ldx 13
    jmp (tn_loaders,x)
tn_ink_ready:
    sta 57
    xba
    and #$ff
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldx 101
    ldy 99
    jsr tw_blend
    lda 105
    cmp #2
    bne @next
    lda 57
    and #$ff
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldx 103
    ldy 99
    iny
    iny
    jsr tw_blend
@next:
tn_next_row:
    lda 5
    clc
    adc 83
    sta 5
    lda 59
    clc
    adc 17
    sta 59
    bcc :+
    inc 61
:
    inc 55
    lda 55
    cmp 31
    jmi tn_row
    sec
    rtl
tn_compositors: .addr tn_ink_ready,tn_opaque_ready,tn_fore_ready,tn_fast_black,tn_fast_white
tn_loaders: .addr tn_plain,tn_bold,tn_blank
tn_plain:
    lda [39],y
    xba
    ldx 7
    jsr (tn_shifts,x)
    and 3
    ldx 87
    jmp (tn_compositors,x)
tn_bold:
    lda [39],y
    xba
    ldx 7
    jsr (tn_shifts,x)
    and 3
    sta 57
    lsr a
    ora 57
    ldx 15
    jsr (tn_shifts,x)
    ldx 87
    jmp (tn_compositors,x)
tn_blank:
    lda #0
    ldx 87
    jmp (tn_compositors,x)
tn_no:
    clc
    rtl
; Source/destination shifts are selected once per glyph; no per-bit loops.
tn_shifts:
    .addr tn_r7,tn_r6,tn_r5,tn_r4,tn_r3,tn_r2,tn_r1,tn_zero
    .addr tn_l1,tn_l2,tn_l3,tn_l4,tn_l5,tn_l6,tn_l7,tn_l8
    .addr tn_l9,tn_l10,tn_l11,tn_l12,tn_l13,tn_l14,tn_l15
tn_r7: lsr a
tn_r6: lsr a
tn_r5: lsr a
tn_r4: lsr a
tn_r3: lsr a
tn_r2: lsr a
tn_r1: lsr a
tn_zero: rts
tn_l15: asl a
tn_l14: asl a
tn_l13: asl a
tn_l12: asl a
tn_l11: asl a
tn_l10: asl a
tn_l9: asl a
tn_l8: asl a
tn_l7: asl a
tn_l6: asl a
tn_l5: asl a
tn_l4: asl a
tn_l3: asl a
tn_l2: asl a
tn_l1: asl a
    rts

; The opaque mode and inverse background were resolved once per glyph. Keep
; the same byte/word coverage as the generic compositor, including odd tails.
.macro opaque_word coverage
    .local byte,done
    and 107
    eor 89
    sta 69
    lda [59],y
    sta 71
    eor 69
    and coverage
    eor 71
    ldx coverage
    cpx #$100
    bcc byte
    sta [59],y
    bra done
byte:
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
done:
.endmacro
tn_opaque_ready:
    sta 57
    xba
    and #$ff
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldy 99
    opaque_word 101
    lda 105
    cmp #2
    jne tn_opaque_next
    lda 57
    and #$ff
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    iny
    iny
    opaque_word 103
tn_opaque_next:
    jmp tn_next_row

; ForeCopy leaves empty rows and empty half-windows completely untouched.
.macro foreground_word coverage
    .local done,white,store,byte
    and coverage
    beq done
    ldx 91
    bne white
    eor #$ffff
    and [59],y
    bra store
white:
    ora [59],y
store:
    ldx coverage
    cpx #$100
    bcc byte
    sta [59],y
    bra done
byte:
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
done:
.endmacro
tn_fore_ready:
    eor 89
    sta 57
    jeq tn_next_row
    xba
    and #$ff
    beq tn_fore_second
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldy 99
    foreground_word 101
tn_fore_second:
    lda 105
    cmp #2
    jne tn_next_row
    lda 57
    and #$ff
    jeq tn_next_row
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldy 99
    iny
    iny
    foreground_word 103
    jmp tn_next_row

.segment "ROM_TEXT_FORE_FAST"
; A contained RAM image with disjoint metadata permits a preserved-neighbor
; word write for a one-byte tail. The same masks leave that neighbor identical.
.macro fast_foreground label,white
    .local second
label:
    eor 89
    sta 57
    jeq tn_next_row
    xba
    and #$ff
    beq second
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    and 101
    beq second
    ldy 99
    .if white
        ora [59],y
    .else
        eor #$ffff
        and [59],y
    .endif
    sta [59],y
second:
    lda 105
    cmp #2
    jne tn_next_row
    lda 57
    and #$ff
    jeq tn_next_row
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    and 103
    jeq tn_next_row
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
    jmp tn_next_row
.endmacro
fast_foreground tn_fast_black,0
fast_foreground tn_fast_white,1
