.setcpu "65816"
.export read_time_hex
.segment "TOOLBOX"
.a16
.i16
; Miscellaneous Tools ReadTimeHex ($0D03), eight result bytes, no arguments.
; Read the emulated RTC's seconds since 1904 through its hardware interface.
read_time_hex:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #16
    tcs
    tcd
    sep #$20
.a8
    lda f:$00c034
    and #$0f
    sta 15
    ldx #0
@read:
    lda f:$ff0000+commands,x
    sta f:$00c033
    lda 15
    ora #$a0
    sta f:$00c034
    ora #$40
    sta f:$00c034
    lda f:$00c033
    sta 1,x
    lda 15
    sta f:$00c034
    inx
    cpx #4
    bne @read
    rep #$20
.a16
    lda #60
    sta 7
    jsr divide
    sep #$20
.a8
    lda 5
    sta 27,s
    rep #$20
.a16
    jsr divide
    sep #$20
.a8
    lda 5
    sta 28,s
    rep #$20
.a16
    lda #24
    sta 7
    jsr divide
    sep #$20
.a8
    lda 5
    sta 29,s
    rep #$20
.a16
    lda 1
    sta 9                       ; Remaining days
    lda #7
    sta 7
    jsr divide
    lda 5
    clc
    adc #5                      ; 1904-01-01 was Friday
    cmp #7
    bcc :+
    sbc #7
:
    inc a
    sep #$20
.a8
    sta 34,s
    lda #0
    sta 33,s
    rep #$20
.a16
    lda #4                      ; Year minus 1900
    sta 11
@year:
    lda #365
    ldx 11
    txa
    and #3
    bne :+
    lda #366
    bra @year_days
:
    lda #365
@year_days:
    sta 7
    lda 9
    cmp 7
    bcc @year_found
    sec
    sbc 7
    sta 9
    inc 11
    bra @year
@year_found:
    sep #$20
.a8
    lda 11
    sta 30,s
    rep #$20
.a16
    ldx #0
@month:
    lda f:$ff0000+month_days,x
    and #$ff
    sta 7
    cpx #1
    bne :+
    lda 11
    and #3
    bne :+
    inc 7
:
    lda 9
    cmp 7
    bcc @date
    sec
    sbc 7
    sta 9
    inx
    bra @month
@date:
    sep #$20
.a8
    lda 9
    sta 31,s
    txa
    sta 32,s
    rep #$20
.a16
    tsc
    clc
    adc #16
    tcs
    ply
    plx
    pld
    plp
    lda #0
    clc
    rtl

; Unsigned 32-bit quotient in 1..4, 16-bit divisor 7, remainder 5.
divide:
    stz 5
    ldy #32
@bit:
    asl 1
    rol 3
    rol 5
    lda 5
    cmp 7
    bcc :+
    sbc 7
    sta 5
    inc 1
:
    dey
    bne @bit
    rts
commands: .byte $81,$85,$89,$8d
month_days: .byte 31,28,31,30,31,30,31,31,30,31,30,31
