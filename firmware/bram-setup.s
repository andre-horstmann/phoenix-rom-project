.setcpu "65816"
.macpack longbranch
.export bram_setup
.import rtc_read_byte, rtc_bram_valid
.segment "TOOLBOX"
.a16
.i16
bram_setup:
    jml $ff0000+setup_impl
.segment "EXT_TOOLBOX"
; Native firmware vector, either M/X width. Carry set retains slot selection.
; Preserve all caller registers/status; all scratch is local to this call.
setup_impl:
    php
    sei
    cld
    rep #$30
.a16
.i16
    pha
    phx
    phy
    phd
    phb
    tsc
    sec
    sbc #64
    tcs
    tcd
    ldy #0
@read:
    tya
    clc
    adc #$18
    jsr rtc_read_byte
    tyx
    sep #$20
.a8
    sta 17,x
    rep #$20
.a16
    iny
    cpy #$1e
    bcc @read
    sep #$20
.a8
    lda 17                    ; Color/monochrome.
    and #1
    ror a
    ror a
    and #$80
    sta f:$e0c021
    lda 19                    ; Text/background colors.
    and #15
    asl a
    asl a
    asl a
    asl a
    sta 7
    lda 20
    and #15
    ora 7
    sta f:$e0c022
    lda f:$e0c029             ; Preserve the active video mode.
    and #$df
    sta 7
    lda 17
    and #1
    asl a
    asl a
    asl a
    asl a
    asl a
    ora 7
    sta f:$e0c029
    lda f:$e0c03c
    and #$70
    sta 7
    lda 23
    and #15
    ora 7
    sta f:$e0c03c
    ; Display language and keyboard character-set selection.
    lda 34
    and #7
    asl a
    asl a
    asl a
    asl a
    asl a
    ora #8
    sta 7
    lda 22
    and #1
    asl a
    asl a
    asl a
    asl a
    ora 7
    sta f:$e0c02b
    lda 74                    ; Original carry controls all slot selection.
    and #1
    bne @speed
    lda #0
    sta 7
    rep #$20
.a16
    ldx #1
@slot:
    sep #$20
.a8
    lda 25,x                  ; Slot 1 reference $21 at local 26.
    and #1
    beq @next_slot
    lda f:$ff0000+slot_masks,x
    ora 7
    sta 7
@next_slot:
    rep #$20
.a16
    inx
    cpx #8
    bcc @slot
    sep #$20
.a8
    lda 7
    sta f:$e0c02d
    lda 28                    ; Slot 3 uses its own soft switch.
    beq @internal_three
    sta f:$e0c00b
    bra @speed
@internal_three:
    sta f:$e0c00a
@speed:
    ; An empty/corrupt parameter image does not express a user preference
    ; for 1 MHz. Use the firmware's fast default, retaining valid slow mode.
    lda 25
    and #1
    bne @speed_ready
    rep #$20
.a16
    jsl $ff0000+rtc_bram_valid
    sep #$20
.a8
    bcs @speed_ready
    lda #1
    sta 25
@speed_ready:
    lda f:$e0c02d
    and #$40
    bne @external_six
    lda #4                    ; Internal floppy slot must slow for its I/O.
    bra @save_speed
@external_six:
    lda #0
@save_speed:
    sta 7
    lda 25
    and #1
    beq @set_speed
    lda #$80
@set_speed:
    ora 7
    sta f:$e0c036
    ; Retain ADB device addresses while updating layout and repeat rates.
    lda #$0b
    sta f:$e0c026
    lda f:$e0c026
    bne :+
    lda #$32                 ; Default keyboard/mouse addresses before ADB init.
:
    sta 9
    lda f:$e0c026
    lda f:$e0c026
    lda #6
    sta f:$e0c026
    lda 9
    sta f:$e0c026
    lda 35
    and #15
    sta f:$e0c026
    lda 38
    and #15
    asl a
    asl a
    asl a
    asl a
    sta 7
    lda #7
    sec
    sbc 37
    and #15
    ora 7
    sta f:$e0c026
    ; Only preference-controlled ADB modes are changed.
    lda #5
    sta f:$e0c026
    lda #$5c
    sta f:$e0c026
    lda 36
    and #1
    asl a
    asl a
    asl a
    asl a
    sta 7
    lda 41                    ; Shift+CapsLock lowercase.
    and #1
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    ora 7
    sta 7
    lda 42                    ; Fast space/delete.
    and #1
    asl a
    asl a
    ora 7
    sta 7
    lda 43                    ; Dual-speed keys.
    and #1
    asl a
    asl a
    asl a
    ora 7
    sta 7
    lda #4
    sta f:$e0c026
    lda 7
    sta f:$e0c026
    lda 21
    and #15
    sta f:$e0c034
    rep #$30
.a16
.i16
    tsc
    clc
    adc #64
    tcs
    plb
    pld
    ply
    plx
    pla
    plp
    rtl
slot_masks: .byte 0,2,4,0,$10,$20,$40,$80
