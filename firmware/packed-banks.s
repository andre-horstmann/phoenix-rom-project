; Immutable-bank MVN variants, selected only for contained ordinary RAM.
; No self-modifying code, mapping changes or bank-crossing copies are used.
.setcpu "65816"
.macpack longbranch
.export snapshot_bank_copy,copy_bank_span
.segment "ROM_BANK_COPY"
.a16
.i16
snapshot_bank_copy:
    lda 61
    cmp #$e1
    bne sb_no
    lda 25
    cmp #64
    bcc sb_no
    phb
    lda 23
    sta 113
@row:
    ldx 41
    txa
    asl a
    tax
    ldy 39
    lda 25
    dec a
    jsr (snapshot_banks-4,x)
    lda 59
    clc
    adc 51
    sta 59
    lda 39
    clc
    adc 25
    sta 39
    dec 113
    bne @row
    plb
    sec
    rtl
sb_no:
    clc
    rtl

copy_bank_span:
    lda 45
    cmp #2
    bcc cb_no
    cmp #$80
    bcs cb_no
    lda 61
    cmp #$e1
    bne cb_no
    tya
    pha
    lda 87
    sec
    sbc 1,s
    sta 123
    pla
    lda 123
    cmp #64
    bcc cb_no
    lda 43
    clc
    adc 87
    bcs cb_no
    lda 59
    clc
    adc 87
    bcs cb_no
    cmp #$c000
    bcs cb_no
    tya
    clc
    adc 43
    sta 117
    tya
    clc
    adc 59
    sta 119
    phb
    lda 45
    cmp #66
    bcs @upper
    asl a
    tax
    ldy 119
    lda 123
    dec a
    jsr (copy_banks0-4,x)
    bra @done
@upper:
    asl a
    tax
    ldy 119
    lda 123
    dec a
    jsr (copy_banks1-132,x)
@done:
    plb
    ldy 87
    sec
    rtl
cb_no:
    clc
    rtl

.segment "ROM_SNAPSHOT_BANKS"
snapshot_banks:
    .repeat 126,bank
        .addr .ident(.sprintf("snapshot_bank_%02x",bank+2))
    .endrepeat
    .repeat 126,bank
.ident(.sprintf("snapshot_bank_%02x",bank+2)):
        ldx 59
        mvn #$e1,#(bank+2)
        rts
    .endrepeat
.segment "ROM_COPY_BANKS0"
copy_banks0:
    .repeat 64,bank
        .addr .ident(.sprintf("copy_bank_%02x",bank+2))
    .endrepeat
    .repeat 64,bank
.ident(.sprintf("copy_bank_%02x",bank+2)):
        ldx 117
        mvn #(bank+2),#$e1
        rts
    .endrepeat
.segment "ROM_COPY_BANKS1"
copy_banks1:
    .repeat 62,bank
        .addr .ident(.sprintf("copy_bank_%02x",bank+66))
    .endrepeat
    .repeat 62,bank
.ident(.sprintf("copy_bank_%02x",bank+66)):
        ldx 117
        mvn #(bank+66),#$e1
        rts
    .endrepeat
