; Native ROM convenience calls used inside RAM Toolbox implementations.
; They add a second return around the ordinary parameter frame; keep the
; currently installed FPT live through the public two-return dispatcher.
.setcpu "65816"
.segment "ROM_TOOL_HELPERS"
.a16
.i16
    ldx #$0902
    jml $fe0000+helper_dispatch
    nop
    jml $fe0000+helper_dispose
    nop
    jml $fe0000+helper_erase
    nop
    jml $fe0000+helper_set_vector
    nop
    jml $fe0000+helper_get_vector
.segment "ROM_PRIVATE_HELPERS"
helper_dispatch:
    jsl $e10004
    rtl
helper_dispose:
    ldx #$1002
    bra helper_dispatch
helper_erase:
    ldx #$6904
    bra helper_dispatch
helper_set_vector:
    ldx #$1003
    bra helper_dispatch
helper_get_vector:
    ldx #$1103
    bra helper_dispatch

; Native RAM code can synthesize a bank-FE RTS followed by its original RTL.
.segment "ROM_LONG_RETURN"
    rtl
.segment "ROM_CURSOR_CLEANUP"
    jmp cursor_cleanup
.segment "ROM_PRIVATE_HELPERS"
.import cursor_erase
cursor_cleanup:
    php
    sei
    cld
    pha
    phx
    phy
    phd
    tdc
    beq @done
    jsl $ff0000+cursor_erase
    ; Native cursor bookkeeping lives on the second work page. Its backing
    ; handle may differ from Phoenix's cursor image and background backup.
    tdc
    tax
    lda f:$0001b2,x
    pha
    lda f:$0001b0,x
    pha
    lda #0
    sta f:$0001b0,x
    sta f:$0001b2,x
    sta f:$000152,x
    ldx #$1002
    jsl $e10000
    lda f:$e11316
    pha
    lda f:$e11314
    pha
    ldx #$1002
    jsl $e10000
    lda f:$e1131a
    pha
    lda f:$e11318
    pha
    ldx #$1002
    jsl $e10000
    lda #0
    sta f:$e11314
    sta f:$e11316
    sta f:$e11318
    sta f:$e1131a
    sta f:$e11310
    sta f:$e11312
    sta f:$e11328
@done:
    pld
    ply
    plx
    pla
    plp
    lda #0
    clc
    rts

; QDShutDown's RAM tail has saved D above both RTLs and no parameters.
.segment "ROM_BUSY_STRIP0"
    phd
    jml $fe0000+busy_zero
.segment "ROM_PRIVATE_HELPERS"
.import to_busy_strip
busy_zero:
    ldx #0
    pld
    ldy #0
    jml $ff0000+to_busy_strip

; MMStartUp resolves the loader-owned ID without allocating session state.
; Its matching shutdown consumes that ID after the application has released
; its private blocks (Toolbox Reference I, Memory Manager housekeeping).
; Ownership of program segments remains with the System Loader.
.export mm_shut_down
.segment "TOOLBOX"
mm_shut_down:
    jml $fe0000+mm_shutdown_impl
.segment "ROM_PRIVATE_HELPERS"
.include "event-frame.inc"
mm_shutdown_impl:
    event_enter
    lda #0
    event_finish 2
