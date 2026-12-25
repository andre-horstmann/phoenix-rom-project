.setcpu "65816"
.macpack longbranch
.export fw_entry
.segment "TOOLBOX"
.a16
.i16
; Partial FWEntry: IDROUTINE is the supported firmware target. Four result
; words are P (high byte), A, X, Y; Y is on top after the eight input bytes.
fw_entry:
    php
    sei
    cld
    phd
    phb
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda #0
    sta 32,s
    sta 34,s
    sta 36,s
    sta 38,s
    lda 24,s
    cmp #$fe1f
    bne @unsupported
    lda #0
    tcd
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    lda 28,s
    tax
    lda 26,s
    tay
    lda 20,s
    and #4
    bne @masked
    cli                      ; Firmware observes the caller's interrupt mask.
@masked:
    lda 30,s
    sep #$30
.a8
.i8
    jsr $fe1f                ; Execute Phoenix's actual firmware identification.
    php
    sta 37,s
    txa
    sta 35,s
    tya
    sta 33,s
    pla
    and #$cf                 ; Returned P uses native 16-bit mode bits.
    sta 39,s                 ; ROM 01 convention: P in the high byte.
    rep #$30
.a16
.i16
    lda #0
    bra @finish
@unsupported:
    lda #$0301
@finish:
    sta 1,s
    sep #$20
.a8
    lda 23,s
    sta 31,s
    rep #$20
.a16
    lda 21,s
    sta 29,s
    sep #$20
.a8
    lda 20,s
    and #$fe
    sta 28,s
    rep #$20
.a16
    lda 1,s
    beq :+
    sep #$20
.a8
    lda 28,s
    ora #1
    sta 28,s
    rep #$20
.a16
:
    lda 13,s
    tay
    lda 15,s
    tax
    sep #$20
.a8
    lda 17,s
    pha
    plb
    rep #$20
.a16
    lda 18,s
    tcd
    lda 1,s
    sta 26,s
    tsc
    clc
    adc #25
    tcs
    pla
    plp
    rtl
