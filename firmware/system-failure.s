.setcpu "65816"
.macpack longbranch
.export sys_fail_mgr, default_sys_fail, fatal_halt
.segment "TOOLBOX"
.a16
.i16
sys_fail_mgr:
    lda 4,s
    ora 6,s
    beq @default
    clc
    jml $e1001c
@default:
    sec
    jml $e1001c

.segment "EXT_TOOLBOX"
; SYSDMGRV: native 16-bit entry, pointer at 4,S, error at 8,S.
; Carry set chooses the default message. This routine does not return.
default_sys_fail:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 27,s
    sta 9
    lda 23,s
    sta 1
    lda 25,s
    sta 3
    stz 5
    stz 7
    lda 19,s
    and #1
    beq @display
    lda #.loword(default_message)
    sta 1
    lda #$ff
    sta 3
    lda #10
    sta 5
    lda #8
    sta 7
@display:
    sep #$20
.a8
    lda f:$e0c029
    and #$7f
    sta f:$e0c029
    lda #0
    sta f:$e0c00c
    sta f:$e0c054
    sta f:$e0c051
    sta f:$e0c052
    sta f:$e0c034
    lda #$f0
    sta f:$e0c022
    rep #$10
.i16
    ldx #$3ff
    lda #$a0
@clear:
    sta f:$e00400,x
    dex
    bpl @clear
    rep #$20
.a16
    lda [1]
    and #$ff
    sta 11
    ldy #1
@message:
    lda 11
    beq @hex_start
    sep #$20
.a8
    lda [1],y
    jsr emit
    rep #$20
.a16
    iny
    dec 11
    bra @message
@hex_start:
    lda #4
    sta 11
@hex:
    lda 9
    xba
    lsr a
    lsr a
    lsr a
    lsr a
    and #15
    tax
    sep #$20
.a8
    lda f:$ff0000+hex_digits,x
    jsr emit
    rep #$20
.a16
    asl 9
    asl 9
    asl 9
    asl 9
    dec 11
    bne @hex
fatal_halt:
    bra fatal_halt

.a8
; Print to the bounded 40-column text screen without relying on OS vectors.
emit:
    phx
    phy
    rep #$20
.a16
    and #$7f
    cmp #13
    beq @newline
    cmp #10
    beq @newline
    ora #$80
    pha
    lda 5
    asl a
    tax
    lda f:$ff0000+text_rows,x
    clc
    adc 7
    tax
    pla
    sep #$20
.a8
    sta f:$e00000,x
    rep #$20
.a16
    inc 7
    lda 7
    cmp #40
    bcc @done
@newline:
    stz 7
    lda 5
    cmp #23
    bcs @done
    inc 5
@done:
    ply
    plx
    sep #$20
.a8
    rts
hex_digits: .byte "0123456789ABCDEF"
default_message: .byte 20,"FATAL SYSTEM ERROR: "
text_rows:
.repeat 24, row
    .word $0400+(row & 7)*$80+(row / 8)*40
.endrepeat

; The System 6 Misc patch retains the RAM dispatcher return at this native
; SysFailMgr tail. Reuse the public handler with its documented argument frame.
.segment "ROM_SYS_FAIL_TAIL"
.a16
.i16
    jml $ff0000+native_sys_fail
.segment "EXT_TOOLBOX"
native_sys_fail:
    pla
    sep #$20
.a8
    pla
    rep #$20
.a16
    jml $ff0000+sys_fail_mgr
