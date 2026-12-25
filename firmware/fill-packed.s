; Packed copy/XOR fills with proven bank-contained destination ranges.
; Constant patterns and 640-mode two-byte rows use the same block writer.
.setcpu "65816"
.macpack longbranch
.export packed_constant_fill
.import multiply32_long, tw_expand, masked_fill320
.segment "ROM_FILL_PACKED"
.a16
.i16
; Graphics frame at D, invoked after clipping and cursor preservation.
; C clear retains the row renderer; no published state changes on fallback.
.macro packed_row_loop loop_target, varying, xor_mode
    .local block, tail, tail_words, last, next_row
    .if varying
        jsr cf_load_pattern_row
    .endif
    ldx 59
    lda 103
    cmp #$ff
    beq :+
    lda a:$0000,x
    .if xor_mode
        eor 107
    .else
        and 111
        ora 107
    .endif
    sep #$20
.a8
    sta a:$0000,x
    rep #$20
.a16
    inx
:
    lda 67
    lsr a
    sta 115
block:
    lda 115
    cmp #16
    jcc tail
    sec
    sbc #16
    sta 115
    .if xor_mode
        .repeat 16, word
            lda a:$0000+word*2,x
            eor 69
            sta a:$0000+word*2,x
        .endrepeat
    .else
    lda 69
    .repeat 16, word
        sta a:$0000+word*2,x
    .endrepeat
    .endif
    txa
    clc
    adc #32
    tax
    jmp block
tail:
    lda 115
    cmp #8
    bcc tail_words
    sec
    sbc #8
    sta 115
    .if !xor_mode
        lda 69
    .endif
    .repeat 8, word
        .if xor_mode
            lda a:$0000+word*2,x
            eor 69
        .endif
        sta a:$0000+word*2,x
    .endrepeat
    txa
    clc
    adc #16
    tax
tail_words:
    lda 115
    beq last
    .if !xor_mode
        lda 69
    .endif
@word:
    .if xor_mode
        lda a:$0000,x
        eor 69
    .endif
    sta a:$0000,x
    inx
    inx
    dec 115
    bne @word
last:
    lda 67
    bit #1
    beq next_row
    lda 69
    .if xor_mode
        eor a:$0000,x
    .endif
    sep #$20
.a8
    sta a:$0000,x
    rep #$20
.a16
    inx
next_row:
    lda 105
    cmp #$ff
    beq :+
    lda a:$0000,x
    .if xor_mode
        eor 109
    .else
        and 113
        ora 109
    .endif
    sep #$20
.a8
    sta a:$0000,x
    rep #$20
.a16
:
    lda 59
    clc
    adc 17
    sta 59
    .if varying
        inc 55
    .endif
    dec 65
    jne loop_target
.endmacro
packed_constant_fill:
    lda 63
    bit #2
    bne @full_pen
    lda 49
    cmp #2
    beq :+
    cmp #4                     ; Constant 320-mode masks repeat four bytes.
    jne cf_fallback
:
    lda 47
    jne cf_fallback
    lda 109                    ; Start with constant-pattern copy fills only.
    jeq cf_fallback
@full_pen:
    lda 47
    beq @copy_pattern
    cmp #2
    jne cf_fallback
    lda 77
    cmp #3
    bne @xor_pattern
    lda #$ffff                 ; InvertRect does not use the port pattern.
    sta 75
    lda #1
    sta 109
@xor_pattern:
    lda 109                    ; Varying XOR patterns retain the established path.
    jeq cf_fallback
    bra @pattern_ok
@copy_pattern:
    lda 109
    bne @pattern_ok
    lda 83
    cmp #2                     ; Each 640-mode row repeats one packed word.
    jne cf_fallback
@pattern_ok:
    lda 101
    sec
    sbc 99
    inc a
    sta 67                      ; Complete bytes in each row.
    lda 31
    sec
    sbc 55
    sta 65                      ; Number of rows.
    dec a
    ldx 17
    jsl $ff0000+multiply32_long
    lda 119
    jne cf_fallback
    lda 59
    clc
    adc 99
    jcs cf_fallback
    sta 71
    clc
    adc 117
    jcs cf_fallback
    clc
    adc 67
    jcs cf_fallback
    sta 123                     ; Exclusive final byte, including one-byte columns.
    ; Byte-edge reads and preserved neighboring word writes require RAM,
    ; excluding I/O, ROM and other unproven mapping aliases.
    lda 61
    cmp #2
    bcc @slow_destination
    cmp #$80
    bcc @ram_destination
    and #$fffe
    cmp #$e0
    jne cf_fallback
@slow_destination:
    lda 123
    cmp #$c000
    jcs cf_fallback
@ram_destination:
    lda 63
    bit #2
    jeq cf_masked_prepare
    ; 119 survives the writer: bit0 selects per-row patterns, bit1 is the
    ; left-edge byte phase, bit2 is the right edge relative to the left.
    ; Range validation above proved multiply high word 119 is zero.
    lda 109
    bne @constant_rows
    inc 119
    lda 99
    clc
    adc 113
    and #1
    asl a
    ora 119
    sta 119
    lda 101
    sec
    sbc 99
    and #1
    asl a
    asl a
    ora 119
    sta 119
    bra @not_flat
@constant_rows:
    ; Full contiguous rows form one stream when the pattern phase repeats.
    lda 103
    and 105
    cmp #$ff
    bne @not_flat
    lda 67
    cmp 17
    bne @not_flat
    bit #1
    beq @flat
    lda 75
    xba
    eor 75
    and #$ff
    bne @not_flat
@flat:
    lda 117
    clc
    adc 67
    sta 67
    lda #1
    sta 65
@not_flat:
    stz 121
    lda 47
    beq :+
    cmp #2
    bne @column_checked
:
    lda 119
    bne @column_checked         ; A varying pattern must be loaded per row.
    lda 67
    cmp #1
    bne @column_checked
    lda 61
    cmp #2
    bcc @slow_column
    cmp #$80
    bcc @ordinary_column
    and #$fffe
    cmp #$e0
    bne @column_checked
@slow_column:
    lda 123
    cmp #$c000                  ; A preserved neighbor must also be ordinary RAM.
    bcs @column_checked
@ordinary_column:
    lda 47
    lsr a
    inc a
    sta 121                     ; 1=copy, 2=XOR; both preserve the neighbor byte.
@column_checked:
    lda 99
    clc
    adc 113
    and #1
    beq :+
    lda 75
    xba
    bra @pattern
:
    lda 75
@pattern:
    sta 69
    lda 67
    cmp #1
    bne :+
    lda 103
    and 105
    sta 103
    lda #$ff
    sta 105
:
    lda 103
    eor #$ffff
    sta 111
    lda 105
    eor #$ffff
    sta 113
    lda 69
    and 103
    sta 107
    lda 67
    dec a
    and #1
    beq :+
    lda 69
    xba
    bra @right_color
:
    lda 69
@right_color:
    and 105
    sta 109
    lda 103
    cmp #$ff
    beq :+
    dec 67
    lda 69
    xba
    sta 69
:
    lda 105
    cmp #$ff
    beq :+
    dec 67
:
    lda 71
    sta 59
    phb
    sep #$20
.a8
    lda 61
    pha
    plb
    rep #$20
.a16
    lda 121
    beq :+
    cmp #2
    jeq cf_xor_column
    jmp cf_column
:
    lda 119
    jne cf_pattern_row
    lda 47
    jne cf_xor_row
cf_row:
    packed_row_loop cf_row, 0, 0
cf_done:
    plb
    lda 31
    sta 55
    lda #0
    sec
    rtl
.segment "ROM_FILL_COLUMN"
cf_column:
    ldx 59
@row:
    lda a:$0000,x
    and 111
    ora 107
    sta a:$0000,x
    txa
    clc
    adc 17
    tax
    dec 65
    bne @row
    stx 59
    jmp cf_done
.segment "ROM_FILL_PACKED"
cf_pattern_row:
    packed_row_loop cf_pattern_row, 1, 0
    jmp cf_done
cf_xor_row:
    packed_row_loop cf_xor_row, 0, 1
    jmp cf_done
cf_load_pattern_row:
    lda 55
    and #7
    asl a
    tay
    lda [43],y
    sta 75
    lda 119
    bit #2
    beq :+
    lda 75
    xba
    sta 75
:
    lda 75
    and 103
    sta 107
    lda 119
    bit #4
    beq @right_even
    lda 75
    xba
    bra @right_color
@right_even:
    lda 75
@right_color:
    and 105
    sta 109
    lda 103
    cmp #$ff
    beq @interior_even
    lda 75
    xba
    bra @interior_color
@interior_even:
    lda 75
@interior_color:
    sta 69
    rts
cf_fallback:
    clc
    rtl

; Same bank/range proof as the unmasked writer. A logical pen-mask row has
; eight 640-mode pixels, so it repeats every word. Combine that word once per
; row, including signed bitmap origins and the independent rectangle edges.
cf_masked_prepare:
    lda 49
    cmp #4
    bne :+
    jml $ff0000+masked_fill320
:
    lda 99
    clc
    adc 113
    and #1
    sta 119                    ; Logical byte parity before the first pixel.
    lda 67
    cmp #1
    bne :+
    lda 103
    and 105
    sta 103
    lda #$ff
    sta 105
:
    lda 71
    sta 59
    phb
    sep #$20
.a8
    lda 61
    pha
    plb
    rep #$20
.a16
cf_masked_row:
    lda 55
    and #7
    clc
    adc #$6a
    tay
    lda [9],y
    and #$ff
    jeq cf_masked_next
    sta 117
    lda 21
    and #3
    tax
    lda 117
@rotate:
    cpx #0
    beq @expanded
    cmp #$80
    rol a
    and #$ff
    dex
    bra @rotate
@expanded:
    asl a
    tax
    lda f:$fe0000+tw_expand,x
    sta 117
    lda 75
    ldx 119
    beq :+
    xba
    pha
    lda 117
    xba
    sta 117
    pla
:
    sta 69
    ldx 59
    lda 67
    sta 115
    lda 103
    cmp #$ff
    beq @left_ready
    and 117
    jsr cf_masked_edge
    inx
    dec 115
    lda 117
    xba
    sta 117
    lda 69
    xba
    sta 69
@left_ready:
    lda 105
    cmp #$ff
    beq :+
    dec 115
:
    lda 117
    eor #$ffff
    sta 111
    lda 69
    and 117
    sta 123
    lda 115
    lsr a
    tay
@block:
    cpy #4
    bcc @tail
    .repeat 4, word
        lda a:$0000+word*2,x
        and 111
        ora 123
        sta a:$0000+word*2,x
    .endrepeat
    txa
    clc
    adc #8
    tax
    tya
    sec
    sbc #4
    tay
    bra @block
@tail:
    cpy #0
    beq @last
@word:
    lda a:$0000,x
    and 111
    ora 123
    sta a:$0000,x
    inx
    inx
    dey
    bne @word
@last:
    lda 115
    bit #1
    beq @right
    lda 117
    and #$ff
    jsr cf_masked_edge
    inx
    lda 117
    xba
    sta 117
    lda 69
    xba
    sta 69
@right:
    lda 105
    cmp #$ff
    beq cf_masked_next
    and 117
    jsr cf_masked_edge
cf_masked_next:
    lda 59
    clc
    adc 17
    sta 59
    inc 55
    dec 65
    jne cf_masked_row
    jmp cf_done
; A = pixel coverage byte, X = physical destination, 69 = source word.
; Read a proven RAM neighbor, but write only the covered byte.
cf_masked_edge:
    and #$ff
    sta 107
    eor #$ffff
    sta 109
    lda 69
    and 107
    sta 107
    lda a:$0000,x
    and 109
    ora 107
    sep #$20
.a8
    sta a:$0000,x
    rep #$20
.a16
    rts

; Non-byte-aligned 640-mode, eight-pixel-wide copy patterns. Prepare all eight
; source rows once in call-local storage, using the same rotation as a constant
; pattern. Both packed and byte-row fallbacks then see correctly phased bytes.
; Restore the original source pointer, stack, result and carry on every return.
.export phase_shifted_fill
.import fast_rectangle_ready
.segment "ROM_PHASE_FILL"
.a16
.i16
phase_shifted_fill:
    stx 113                    ; 2 * (bitmap-left & 3), from fast_rectangle.
    lda 45
    pha
    lda 43
    pha
    tsc
    sec
    sbc #16
    tcs
    inc a
    sta 119
    stz 121                    ; Long buffer pointer in bank-zero stack RAM.
    ldy #0
@row:
    lda [43],y
    xba
    ldx 113
@rotate:
    asl a
    adc #0
    dex
    bne @rotate
    xba
    sta [119],y
    iny
    iny
    cpy #16
    bcc @row
    lda 119
    sta 43
    stz 45
    lda [43]
    sta 75
    jsl $ff0000+fast_rectangle_ready
    php
    pha
    lda 20,s
    sta 43
    lda 22,s
    sta 45
    lda 1,s
    sta 21,s                   ; Result and flags above the temporary buffer.
    sep #$20
.a8
    lda 3,s
    sta 23,s
    rep #$20
.a16
    tsc
    clc
    adc #20
    tcs
    pla
    plp
    rtl

.segment "ROM_XOR_COLUMN"
; The same contained-word proof as cf_column: XOR only the masked low byte.
cf_xor_column:
    lda 107
    jeq cf_done
    ldx 59
@row:
    lda a:$0000,x
    eor 107
    sta a:$0000,x
    txa
    clc
    adc 17
    tax
    dec 65
    bne @row
    stx 59
    jmp cf_done
