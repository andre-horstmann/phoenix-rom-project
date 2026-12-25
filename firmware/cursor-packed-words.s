; Pairwise packed cursor composition; partial and odd edge bytes stay masked.
.setcpu "65816"
.macpack longbranch
.export cursor_word_draw
.segment "ROM_CURSOR_WORDS"
.a16
.i16
; Private cursor frame: 17/19 image,21/23 mask,13/15 SHR destination,
; 33 source byte,3 shift,35/37 boundary masks,39 destination byte,49 width.
cursor_word_draw:
    lda 19
    jsr cw_bank
    jcc cw_no
    lda 23
    jsr cw_bank
    jcc cw_no
    lda 25
    cmp #201
    jcs cw_no
    lda 27
    cmp #161
    jcs cw_no
    lda 17
    jeq cw_no
    clc
    adc 61
    jcs cw_no
    lda 21
    jeq cw_no
    clc
    adc 61
    jcs cw_no
    lda 33
    cmp #$ffff
    beq @prefix
    cmp #$100
    jcs cw_no
    clc
    adc 17
    sta 17
    lda 33
    clc
    adc 21
    sta 21
    bra @destination
@prefix:
    ; The preceding byte belongs to the cursor header/padding. Its bits
    ; land wholly outside first-byte coverage, exactly as a zero prefix.
    dec 17
    dec 21
@destination:
    lda 13
    clc
    adc f:$e1131c
    sta 13
    lda 35
    ora #$ff00
    sta 35
    lda 37
    xba
    ora #$ff
    sta 57
    lda 49
    and #$fffe
    sta 39
    lda 45
    sta 33
@row:
    ldy #0
    lda 39
    beq @tail
@pair:
    ldx 3
    jsr (cw_readers,x)
    cpy #0
    bne @full_first
    lda 35
    bra @first_ready
@full_first:
    lda #$ffff
@first_ready:
    sta 63
    tya
    inc a
    inc a
    cmp 49
    bne @coverage
    lda 57
    and 63
    sta 63
@coverage:
    lda 59
    and 63
    sta 59
    lda 61
    and 63
    sta 61
    ora 59
    beq @next
    lda [13],y
    ora 61
    eor 59
    sta [13],y
@next:
    iny
    iny
    cpy 39
    bcc @pair
@tail:
    cpy 49
    beq @next_row
    ldx 3
    jsr (cw_readers,x)
    lda 37
    cpy #0
    bne :+
    and 35
:
    sta 63
    lda 59
    and 63
    sta 59
    lda 61
    and 63
    sta 61
    lda [13],y
    ora 61
    eor 59
    sep #$20
.a8
    sta [13],y
    rep #$20
.a16
@next_row:
    lda 13
    clc
    adc #160
    sta 13
    lda 17
    clc
    adc 27
    sta 17
    lda 21
    clc
    adc 27
    sta 21
    dec 33
    jne @row
    sec
    rtl
cw_no:
    clc
    rtl
cw_bank:
    cmp #$ff
    beq @yes
    cmp #2
    bcc @no
    cmp #$80
    bcs @no
@yes:
    sec
    rts
@no:
    clc
    rts
cw_readers:
    .addr cw_read0,cw_read2,cw_read4,cw_read6
.macro window pointer, output, shift
    ; Y starts at zero and remains a nonnegative byte offset. The caller
    ; has already biased both pointers for a clipped/prefix source byte.
    lda [pointer],y
    .if shift
        .repeat shift
            asl a
        .endrepeat
        and #(($ff << shift)&$ff)*$101
        sta output
        iny
        lda [pointer],y
        dey
        .repeat 8-shift
            lsr a
        .endrepeat
        and #((1<<shift)-1)*$101
        ora output
    .endif
    sta output
.endmacro
.macro reader shift
    window 17,59,shift
    window 21,61,shift
    rts
.endmacro
cw_read0: reader 0
cw_read2: reader 2
cw_read4: reader 4
cw_read6: reader 6
