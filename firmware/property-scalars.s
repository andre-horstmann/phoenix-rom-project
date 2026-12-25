; Small scalar QD properties need neither a 32-byte event frame nor a copy loop.
; The authoritative property descriptors still select every field and mode.
.setcpu "65816"
.macpack longbranch
.export property_scalar,property_get_port
.import property_impl,property_table,property_index
.segment "ROM_PROPERTY_SCALARS"
.a16
.i16
.macro finish bytes
    lda #0
    sta 7
    sep #$20
.a8
    lda 18,s
    sta 18+bytes,s
    rep #$20
.a16
    lda 16,s
    sta 16+bytes,s
    sep #$20
.a8
    lda 15,s
    and #$fe
    sta 15+bytes,s
    rep #$20
.a16
    lda 9,s
    tay
    lda 11,s
    tax
    lda 13,s
    tcd
    lda 7,s
    sta 13+bytes,s
    tsc
    clc
    adc #12+bytes
    tcs
    pla
    plp
    rtl
.endmacro
.macro enter
    php
    sei
    cld
    phd
    phx
    phy
    tay
    tsc
    sec
    sbc #8
    tcs
    tcd
.endmacro
property_get_port:
    enter
    tya
    bne :+
    lda #$0402
    jmp ps_port_error
:
    clc
    adc #$24
    sta 1
    lda #0
    adc #0
    sta 3
    ldy #4
    jmp ps_read
ps_port_error:
    ; A null WAP keeps its reserved result untouched, with the standard error.
    sta 7
    sep #$20
.a8
    lda 15,s
    ora #1
    sta 15,s
    rep #$20
.a16
    lda 9,s
    tay
    lda 11,s
    tax
    lda 13,s
    tcd
    lda 7,s
    sta 13,s
    tsc
    clc
    adc #12
    tcs
    pla
    plp
    rtl
property_scalar:
    enter
    sty 7
    tya
    jeq ps_fallback
    tax
    lda f:$000024,x
    sta 1
    lda f:$000026,x
    sta 3
    lda 11,s
    xba
    and #$ff
    tax
    lda f:$fe0000+property_index,x
    and #$ff
    cmp #$ff
    jeq ps_fallback
    asl a
    asl a
    asl a
    tax
    lda f:$ff0000+property_table+6,x
    cmp #2
    jcc ps_fallback
    cmp #4
    jcs ps_fallback
    sta 5
    lda f:$ff0000+property_table+4,x
    cmp #2
    beq @size
    cmp #4
    jne ps_fallback
@size:
    tay
    lda f:$ff0000+property_table+2,x
    cmp #$18                   ; Region/font setters update additional WAP caches.
    jeq ps_fallback
    cmp #$1c
    jeq ps_fallback
    cmp #$74
    jeq ps_fallback
    clc
    adc 1
    sta 1
    lda 3
    adc #0
    sta 3
    lda 5
    bit #1
    beq ps_read
    cpy #2
    beq ps_write_word
    lda 19,s
    sta [1]
    lda 21,s
    ldy #2
    sta [1],y
    finish 4
ps_write_word:
    lda 19,s
    sta [1]
    finish 2
ps_read:
    cpy #2
    beq ps_read_word
    lda [1]
    sta 19,s
    ldy #2
    lda [1],y
    sta 21,s
    finish 0
ps_read_word:
    lda [1]
    sta 19,s
    finish 0
ps_fallback:
    tsc
    clc
    adc #6
    tcs
    pla                         ; Original WAP, followed by untouched saved registers.
    ply
    plx
    pld
    plp
    jml $ff0000+property_impl
