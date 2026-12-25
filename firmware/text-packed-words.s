; Opaque and foreground-copy 640-mode glyphs, eight pixels per word.
.setcpu "65816"
.macpack longbranch
.export text_word_prepare, text_word_row, tw_expand
.import tw_blend, outline_cache_safe
.segment "ROM_TEXT_WORDS"
.a16
.i16
; Called by JSR after the five normal glyph context words plus a flag word.
; Foreground is stack9, background7; persistent locals99..111 are unused by
; the row sampler and need no region queries after a complete-bbox clip proof.
text_word_prepare:
    lda 49
    cmp #2
    jne tw_no
    lda 127
    jeq tw_no
    lda 77
    and #$7fff
    beq @mode_ready
    cmp #4                     ; ForeCopy retains all non-ink destination pixels.
    jne tw_no
@mode_ready:
    lda 33
    sec
    sbc 29
    cmp #29
    jcs tw_no
    lda 29
    sec
    sbc 21
    pha
    and #3
    sta 67
    tax
    lda f:$fe0000+tw_left,x
    and #$ff
    sta 101
    pla
    lsr a
    lsr a
    sta 99
    lda 33
    sec
    sbc 21
    pha
    and #3
    tax
    lda f:$fe0000+tw_right,x
    and #$ff
    sta 103
    pla
    dec a
    lsr a
    lsr a
    sec
    sbc 99
    inc a
    cmp #9
    jcs tw_no
    sta 105                     ; Byte count, converted to word count below.
    lda 29
    sec
    sbc 67
    jvs tw_no
    sec
    sbc 23
    jvs tw_no
    sta 111                     ; Glyph-relative X of first physical byte.
    lda 9,s
    sta 107
    lda 7,s
    sta 109
    lda 99
    and #1
    beq @colors
    lda 107
    xba
    sta 107
    lda 109
    xba
    sta 109
@colors:
    lda 105
    cmp #1
    bne @more
    lda 101
    and 103
    sta 101
    stz 103
    bra @ready
@more:
    cmp #2
    bne @many
    lda 103
    xba
    ora 101
    sta 101
    stz 103
    bra @ready
@many:
    lda 101
    ora #$ff00
    sta 101
    lda 105
    bit #1
    bne @ready
    lda 103
    xba
    ora #$ff
    sta 103
@ready:
    lda 77
    bit #4
    bne :+
    lda 107
    eor 109                    ; Opaque color = ((fg XOR bg) AND ink) XOR bg.
    sta 107
:
    lda 105
    inc a
    lsr a
    sta 105
    lda 77
    and #4
    sta 37
    lda 77
    bpl :+
    inc 37
    inc 37
:
    lda 77
    bit #4
    beq @blend_ready
    lda 107
    beq @black
    cmp #$ffff
    bne @blend_ready
    lda 37
    and #2
    asl a
    clc
    adc #10
    sta 37
    bra @blend_ready
@black:
    lda 37
    and #2
    asl a
    clc
    adc #8
    sta 37
@blend_ready:
    sec
    rts
tw_no:
    clc
    rts

text_word_row:
    lda 105
    cmp #1
    bne @multiple
    lda 111
    sta 67
    jsr tw_sample
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    ldx 101
    ldy 99
    jmp tw_blend
@multiple:
    stz 113
    lda 99
    sta 115
    lda 111
    sta 67
tw_word:
    jsr tw_sample
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    pha
    lda 113
    beq @first
    inc a
    cmp 105
    beq @last
    ldx #$ffff
    bra @blend
@first:
    ldx 101
    bra @blend
@last:
    ldx 103
@blend:
    pla
    ldy 115
    jsr tw_blend
    inc 113
    lda 113
    cmp 105
    beq @done
    lda 115
    clc
    adc #2
    sta 115
    lda 67
    clc
    adc #8
    sta 67
    bra tw_word
@done:
    rts
; Eight monochrome pixels from the normalized four-byte row cache3..6.
; Byte7 is the existing zero guard, also covering bold's ninth/25th bit.
tw_sample:
    lda 67
    bmi @prefix
    cmp #32
    bcs @zero
    lsr a
    lsr a
    lsr a
    tax
    lda 3,x
    xba
    pha
    lda 67
    and #7
    tax
    pla
@left:
    cpx #0
    beq @sampled
    .repeat 6
        asl a
        dex
        beq @sampled
    .endrepeat
    asl a
    bra @sampled
@prefix:
    eor #$ffff
    inc a
    cmp #8
    bcs @zero
    tax
    lda 3
    xba
@right:
    .repeat 6
        lsr a
        dex
        beq @sampled
    .endrepeat
    lsr a
@sampled:
    xba
    and #$ff
    rts
@zero:
    lda #0
    rts
; A=expanded monochrome mask, X=coverage, Y=destination byte offset.
tw_left: .byte $ff,$3f,$0f,$03
tw_right: .byte $ff,$c0,$f0,$fc
tw_expand:
    .repeat 256, value
        .word (((value>>7)&1)*$00c0) | (((value>>6)&1)*$0030) | (((value>>5)&1)*$000c) | (((value>>4)&1)*$0003) | (((value>>3)&1)*$c000) | (((value>>2)&1)*$3000) | (((value>>1)&1)*$0c00) | ((value&1)*$0300)
    .endrepeat

; Build outline/bold-outline once per scanline. High/low words remain in the
; packed renderer's ordinary 3/7 row cache. The glyph has a one-bit zero prefix
; (its caller shifts the origin left one), leaving room for dilation at x=-1.
; Preserve persistent word-render context99..111, font and region pointers.
.export outlined_text_row
outlined_text_row:
    lda 55
    sec
    sbc 25
    sta 35
    lda 32,s
    cmp #$ffff
    jeq ot_uncached
    cmp #1
    jeq ot_cached
    jsl $fe0000+outline_cache_safe
    bcc @uncertain
    lda 35
    dec a
    jsr ot_raw_row
    lda 3
    sta 20,s
    lda 7
    sta 22,s
    lda 35
    jsr ot_raw_row
    lda 3
    sta 24,s
    lda 7
    sta 26,s
    lda 35
    inc a
    jsr ot_raw_row
    lda 3
    sta 28,s
    lda 7
    sta 30,s
    lda #1
    sta 32,s
    bra ot_cached
@uncertain:
    lda #$ffff
    sta 32,s
ot_uncached:
    lda 35
    jsr ot_raw_row
    lda 3
    sta 95
    lda 7
    sta 97
    lda 35
    dec a
    jsr ot_raw_row
    lda 3
    ora 95
    sta 69
    lda 7
    ora 97
    sta 71
    lda 35
    inc a
    jsr ot_raw_row
    lda 3
    ora 69
    sta 113
    lda 7
    ora 71
    sta 115
ot_dilate:
    ; Dilation of the three-row union, minus the center's actual ink.
    asl a
    sta 7
    lda 113
    rol a
    sta 3
    lda 113
    lsr a
    sta 117
    lda 115
    ror a
    sta 119
    lda 95
    eor #$ffff
    sta 121
    lda 3
    ora 113
    ora 117
    and 121
    sta 3
    lda 97
    eor #$ffff
    sta 121
    lda 7
    ora 115
    ora 119
    and 121
    sta 7
    rtl
ot_cached:
    lda 24,s
    sta 95
    ora 20,s
    ora 28,s
    sta 113
    lda 26,s
    sta 97
    ora 22,s
    ora 30,s
    sta 115
    lda 24,s
    sta 20,s
    lda 26,s
    sta 22,s
    lda 28,s
    sta 24,s
    lda 30,s
    sta 26,s
    lda 35
    inc a
    inc a
    jsr ot_raw_row
    lda 3
    sta 28,s
    lda 7
    sta 30,s
    lda 115
    jmp ot_dilate
; A=signed source row; masks13/15 bound the authored strike width.
ot_raw_row:
    sta 121
    bmi @zero
    lda 45
    beq @zero
    lda 63
    clc
    adc 65
    cmp 121
    beq @zero
    bcc @zero
    ldx 121
    lda #0
@offset:
    cpx #0
    beq @address
    clc
    adc 83
    dex
    bra @offset
@address:
    sta 1
    lda 43
    lsr a
    lsr a
    lsr a
    clc
    adc 1
    tay
    lda [39],y
    xba
    sta 3
    stz 7
    lda 43
    and #7
    tax
    clc
    adc 45
    cmp #17
    bcc @align
    iny
    iny
    lda [39],y
    xba
    sta 7
@align:
    cpx #0
    beq @masked
    asl 7
    rol 3
    dex
    bra @align
@masked:
    lda 3
    and 13
    sta 3
    lda 7
    and 15
    sta 7
    lda 79
    bit #1
    beq @prefix
    lda 3
    lsr a
    sta 117
    lda 7
    ror a
    ora 7
    sta 7
    lda 117
    ora 3
    sta 3
@prefix:
    lsr 3
    ror 7
    rts
@zero:
    stz 3
    stz 7
    rts
