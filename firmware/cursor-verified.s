; A copied default cursor is immutable during this SEI-protected draw only
; after its complete live record agrees with the Phoenix-owned ROM record.
.setcpu "65816"
.macpack longbranch
.export cursor_verified_draw
.import phoenix_cursor_640,phoenix_cursor_320,cursor_phases_640,cursor_phases_320
.segment "ROM_CURSOR_VERIFIED"
.a16
.i16
cursor_verified_draw:
    lda 39
    ora 37
    jne cv_no
    lda 25
    cmp #14
    jne cv_no
    cmp 45
    jne cv_no
    lda 7
    cmp #$ff
    beq @bank
    cmp #2
    jcc cv_no
    cmp #$80
    jcs cv_no
@bank:
    lda 29
    cmp #2
    beq cv_640
    lda 27
    cmp #8
    jne cv_no
    lda 47
    cmp #12
    jne cv_no
    lda 5
    clc
    adc #232
    jcs cv_no
    ldx #224
    ldy #224
@verify320:
    .repeat 4,word
        lda [5],y
        cmp f:$ff0000+phoenix_cursor_320+word*2,x
        jne cv_no
        iny
        iny
    .endrepeat
    txa
    sec
    sbc #8
    tax
    tay
    bpl @verify320
    lda 43
    and #1
    beq :+
    lda #224
:
    tax
    lda 13
    clc
    adc f:$e1131c
    sta 13
    lda #14
    sta 55
    jmp cv_rows320
cv_640:
    lda 27
    cmp #6
    jne cv_no
    lda 47
    cmp #16
    jne cv_no
    lda 5
    clc
    adc #176
    jcs cv_no
    ldx #168
    ldy #168
@verify:
    .repeat 4,word
        lda [5],y
        cmp f:$ff0000+phoenix_cursor_640+word*2,x
        jne cv_no
        iny
        iny
    .endrepeat
    txa
    sec
    sbc #8
    tax
    tay
    bpl @verify
    ; Phase index is multiplied independently, without any mutable cache.
    lda 43
    and #3
    asl a
    tax
    lda f:$fe0000+cv_offsets,x
    tax
    lda 13
    clc
    adc f:$e1131c
    sta 13
    lda #14
    sta 55
    jmp cv_rows640
cv_no:
    clc
    rtl
cv_offsets: .word 0,168,336,504
.macro pair table,offset,lastbyte
    .local skip
    lda f:$fe0000+table+offset+2,x
    ora f:$fe0000+table+offset,x
    beq skip
    lda [13],y
    ora f:$fe0000+table+offset+2,x
    eor f:$fe0000+table+offset,x
    .if lastbyte
        sep #$20
.a8
        sta [13],y
        rep #$20
.a16
    .else
        sta [13],y
    .endif
skip:
.endmacro
.macro rows label,table,width,rowbytes
label:
    ldy #0
    .repeat width/2,word
        pair table,word*4,0
        iny
        iny
    .endrepeat
    cpy 49
    beq :+
    pair table,(width/2)*4,1
:
    txa
    clc
    adc #rowbytes
    tax
    lda 13
    clc
    adc #160
    sta 13
    dec 55
    jne label
    sec
    rtl
.endmacro
rows cv_rows640,cursor_phases_640,4,12
rows cv_rows320,cursor_phases_320,6,16
