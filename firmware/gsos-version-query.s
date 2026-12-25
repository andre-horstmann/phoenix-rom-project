.setcpu "65816"
.segment "CODE"
.a16
.i16
; Diagnostic guest program, injected only after the reference boot capture.
; GS/OS Reference: GetVersionGS ($202A), one output word after pCount.
; The host prepares the parameter block at $0944 and reads results $0940..47.
start:
    sei
    cld
    clc
    xce
    rep #$30
    lda #0
    tcd
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    jsl $e100a8
    .word $202a
    .dword $000944
    sta $0940                 ; GS/OS error code
    php
    sep #$20
.a8
    pla
    sta $0942                 ; Carry bit indicates an error
    lda #$a5
    sta $0943                 ; Query completed
@done:
    bra @done
