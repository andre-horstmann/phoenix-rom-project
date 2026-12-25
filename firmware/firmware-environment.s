.setcpu "65816"
.export firmware_environment_entry

STATE_REG = $e0c068
SPEED_REG = $e0c036
LC_WRITE_RAM = $e0c083
; ROM 01 compatibility checkpoint observed at the System 6.0.1 call boundary.
; These are language-card bank-2 RAM addresses, not generally readable while
; ROM is selected. Keep their physical location for bootstrap compatibility.
SAVED_STATE = $e1da4a
SAVED_SPEED = $e1da4b

.segment "FIRMWARE_ENVIRONMENT"
firmware_environment_entry:
    jml $ff0000+prepare_environment

.segment "TOOLBOX"
; Native-mode private firmware entry used by START.GS.OS at $FF:1C06.
; Capture the caller's memory/speed environment, enable LC RAM writes and
; restore memory-read selection and speed. The LC write latch stays enabled.
; No initialization of the Toolbox, ADB or heartbeat list belongs here.
.a8
.i8
prepare_environment:
    php
    sei
    rep #$30
.a16
.i16
    phx
    phy
    sep #$20
.a8
    lda f:STATE_REG
    pha
    ; Two reads implement the hardware's language-card write-enable protocol.
    lda f:LC_WRITE_RAM
    lda f:LC_WRITE_RAM
    lda f:SPEED_REG
    sta f:SAVED_SPEED
    pha
    ora #$80
    sta f:SPEED_REG
    lda 2,s
    sta f:SAVED_STATE
    pla
    sta f:SPEED_REG
    pla
    sta f:STATE_REG
    rep #$30
.a16
.i16
    and #$00ff                ; Return the saved memory state, zero extended.
    ply
    plx
    plp
    rtl
