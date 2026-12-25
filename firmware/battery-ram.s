.setcpu "65816"
.export read_bparam, read_bram, rtc_read_byte, init_bram_cache
.include "handle-return.inc"
.segment "TOOLBOX"
.a16
.i16
read_bparam:
    jml $ff0000+read_impl
read_bram:
    jml $ff0000+read_all_impl
; System 6's ReadBParam/ReadBRAM replacements read the ROM 01 mirror at
; E1:02C0. Populate it at native Toolbox boot without changing RTC bytes.
; Entry/return M=X=8, as for the other native boot initialization services.
.a8
.i8
init_bram_cache:
    jml $fe0000+init_cache_impl
rtc_read_long:
    jsr read_byte
    rtl
rtc_write_long:
    jsr write_byte
    rtl
.segment "ROM_BRAM_DEFAULTS"
init_cache_impl:
    php
    rep #$30
.a16
.i16
    pha
    phx
    phy
    phd
    tsc
    sec
    sbc #12
    tcs
    tcd
    jsl $ff0000+rtc_bram_valid
    bcc @defaults
    ldy #0
@byte:
    tya
    jsl $ff0000+rtc_read_long
    tyx
    sep #$20
.a8
    sta f:$e102c0,x
    rep #$20
.a16
    iny
    cpy #256
    bcc @byte
    brl @done
@defaults:
    ; A missing battery image is not a usable set of preferences. Publish
    ; independent Phoenix defaults in the volatile mirror, retaining RTC.
    ; Slot 7 is our block-device card, not the AppleTalk firmware.
    ldx #254
    lda #$ffff                 ; Unassigned parameters are marked unused.
@clear:
    sta f:$e102c0,x
    dex
    dex
    bpl @clear
    ldx #55
    sep #$20
.a8
@parameters:
    lda f:$fe0000+default_parameters,x
    sta f:$e102c0,x
    dex
    bpl @parameters
    lda #1                     ; Phoenix exposes US keyboard/display only.
    sta f:$e102f8
    sta f:$e10301
    lda #0
    sta f:$e102f9
    sta f:$e10302
    rep #$20
.a16
    lda #0
    ldx #$fa
@sum:
    asl a
    adc #0
    clc
    adc f:$e102c0,x
    dex
    dex
    bpl @sum
    sta f:$e103bc
    eor #$aaaa
    sta f:$e103be
@done:
    lda #$a55a
    sta f:$e11036             ; Volatile mirror is initialized.
    tsc
    clc
    adc #12
    tcs
    pld
    ply
    plx
    pla
    plp
    rtl
default_parameters:
    ; Functional settings, not executable ROM material: printer/modem ports,
    ; white text on black, sound, fast speed, internal slots 1..6 and our
    ; external slot-7 card, US keyboard, repeat/double-click/caret defaults,
    ; date/time format 0 and no RAM disk. Other fields remain unassigned.
    .byte 0,0,0,1,0,0,13,6,2,1,1,0
    .byte 1,0,0,0,0,0,7,6,2,1,1,0
    .byte 0,0,15,0,0,0,5,6
    .byte 1,0,0,0,0,0,0,1
    .byte 0,0,0,0,3,2,2,2
    .byte 0,0,0,0,0,0,0,0
 ; A first parameter edit after an absent/bad battery commits the effective
; defaults as its base. Later boots therefore see the same settings as the
; RAM-patched readers. Raw ReadBRAM stays a hardware read; boot itself does
; not rewrite persistent bytes. Called with write protection already off.
commit_default_base:
    lda f:$e11036
    cmp #$a55a
    bne @return
    jsl $ff0000+rtc_bram_valid
    bcs @return
    ldy #0
@byte:
    tyx
    lda f:$e102c0,x
    and #$ff
    tax
    tya
    jsl $ff0000+rtc_write_long
    iny
    cpy #252
    bcc @byte
@return:
    rtl
.segment "EXT_TOOLBOX"
.a16
.i16
read_impl:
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
    lda 23,s
    jsr read_byte
    sta 25,s
    rep #$20
.a16
    lda #0
    finish_call 2
read_all_impl:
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
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    ldy #0
@loop:
    tya
    jsr read_byte
    sep #$20
.a8
    sta [9],y
    rep #$20
.a16
    iny
    cpy #256
    bcc @loop
    lda #0
    finish_call 4

; A = reference number (low byte). Preserve X/Y and the border color.
; Return the byte zero-extended with 16-bit A; scratch 1/3/5.
rtc_read_byte:
read_byte:
    and #$00ff
    sta 3
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    ora #$b8
    sta 5
    sep #$20
.a8
    lda f:$e0c034
    and #$0f
    sta 1
    sta f:$e0c034
    lda 5
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    lda 3
    and #$1f
    asl a
    asl a
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    ora #$40
    sta f:$e0c034
    lda f:$e0c033
    sta 5
    lda 1
    sta f:$e0c034
    rep #$20
.a16
    lda 5
    and #$00ff
    rts

.export write_bparam, write_bram
.segment "TOOLBOX"
.a16
.i16
write_bparam:
    jml $ff0000+write_impl
write_bram:
    jml $ff0000+write_all_impl
.segment "EXT_TOOLBOX"
write_impl:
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
    lda #0
    jsr write_protect
    jsl $fe0000+commit_default_base
    lda 25,s
    tax
    lda 23,s
    jsr write_byte
    jsr update_checksum
    lda #$80
    jsr write_protect
    lda #0
    finish_call 4
write_all_impl:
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
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    lda #0
    jsr write_protect
    ldy #0
@write:
    sep #$20
.a8
    lda [9],y
    rep #$20
.a16
    and #$ff
    tax
    tya
    jsr write_byte
    iny
    cpy #252
    bcc @write
    jsr update_checksum
    lda #$80
    jsr write_protect
    lda #0
    finish_call 4

; Extended RTC RAM write: A=reference low byte, X=value low byte. Retain
; X/Y and the border nibble. Use the hardware port, never emulator memory.
write_byte:
    and #$ff
    sta 3
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    ora #$38
    sta 5
    sep #$20
.a8
    lda f:$e0c034
    and #$0f
    sta 1
    sta f:$e0c034
    lda 5
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    lda 3
    and #$1f
    asl a
    asl a
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    txa
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    lda 1
    sta f:$e0c034
    rep #$20
.a16
    phx
    txa
    ldx 3
    sep #$20
.a8
    sta f:$e102c0,x
    rep #$20
.a16
    plx
    rts
write_protect:
    sta 5
    sep #$20
.a8
    lda f:$e0c034
    and #$0f
    sta 1
    sta f:$e0c034
    lda #$35
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    lda 5
    sta f:$e0c033
    lda 1
    ora #$a0
    sta f:$e0c034
    lda 1
    sta f:$e0c034
    rep #$20
.a16
    rts

; Battery RAM integrity words: rotate the 16-bit sum and add each little-
; endian word, processing addresses $FA..$00. Store sum and XOR-$AAAA copy.
update_checksum:
    jsr calculate_checksum
    ldx 7
    lda #$fc
    jsr write_byte
    lda 7
    xba
    tax
    lda #$fd
    jsr write_byte
    lda 7
    eor #$aaaa
    sta 9
    tax
    lda #$fe
    jsr write_byte
    lda 9
    xba
    tax
    lda #$ff
    jsr write_byte
    rts

; Private caller supplies scratch words 1..11 and native 16-bit M/X.
; Validate both integrity words without changing RTC RAM or preferences.
.export rtc_bram_valid
rtc_bram_valid:
    phx
    phy
    jsr calculate_checksum
    lda #$fc
    jsr read_byte
    sta 9
    lda #$fd
    jsr read_byte
    xba
    ora 9
    cmp 7
    bne @invalid
    lda #$fe
    jsr read_byte
    sta 9
    lda #$ff
    jsr read_byte
    xba
    ora 9
    eor #$aaaa
    cmp 7
    bne @invalid
    ply
    plx
    sec
    rtl
@invalid:
    ply
    plx
    clc
    rtl
calculate_checksum:
    stz 7
    ldy #$fa
@word:
    tya
    jsr read_byte
    sta 9
    iny
    tya
    jsr read_byte
    xba
    ora 9
    sta 9
    dey
    lda 7
    asl a
    adc #0
    clc
    adc 9
    sta 7
    dey
    dey
    bpl @word
    rts
