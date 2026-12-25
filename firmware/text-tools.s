.setcpu "65816"
.export init_text_globals, set_text_globals, get_text_globals
.export set_text_device, get_text_device, init_text_device
.import init_text_monitor
.include "handle-return.inc"
GLOBALS = $e112d0
DEVICES = $e112dc
.segment "TOOLBOX"
.a8
.i8
init_text_globals:
    ldx #8
@pair:
    lda #$ff
    sta f:GLOBALS,x
    lda #0
    sta f:GLOBALS+1,x
    sta f:GLOBALS+3,x
    lda #$80
    sta f:GLOBALS+2,x
    dex
    dex
    dex
    dex
    bpl @pair
    lda #0
    ldx #17
@devices:
    sta f:DEVICES,x
    dex
    bpl @devices
    lda #3
    sta f:DEVICES+2
    sta f:DEVICES+8
    sta f:DEVICES+14
    rts
.a16
.i16
set_text_globals:
    jml $ff0000+set_globals_impl
get_text_globals:
    jml $ff0000+get_globals_impl
init_text_device:
    jml $fe0000+init_device_impl
set_text_device:
    jml $ff0000+set_device_impl
get_text_device:
    jml $ff0000+get_device_impl
.segment "EXT_TOOLBOX"
set_globals_impl:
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
    lda 15,s
    xba
    and #$ff
    sec
    sbc #9
    asl a
    asl a
    tax
    lda 25,s                  ; AND mask, followed by OR mask.
    and #$ff
    sta f:GLOBALS,x
    lda 23,s
    and #$ff
    sta f:GLOBALS+2,x
    lda #0
    finish_call 4

get_globals_impl:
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
    lda 15,s
    xba
    and #$ff
    sec
    sbc #$0c
    asl a
    asl a
    tax
    lda f:GLOBALS+2,x
    sta 23,s
    lda f:GLOBALS,x
    sta 25,s
    lda #0
    finish_call 0

set_device_impl:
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
    cmp #3
    bcs @bad_type
    lda 15,s
    xba
    and #$ff
    sec
    sbc #$0f
    asl a
    sta 9
    asl a
    clc
    adc 9
    tax
    lda 27,s
    sta f:DEVICES,x
    lda 23,s
    sta f:DEVICES+2,x
    lda 25,s
    sta f:DEVICES+4,x
    lda #0
    bra @finish
@bad_type:
    lda #$0c01
@finish:
    finish_call 6

get_device_impl:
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
    lda 15,s
    xba
    and #$ff
    sec
    sbc #$12
    asl a
    sta 9
    asl a
    clc
    adc 9
    tax
    lda f:DEVICES,x
    sta 27,s
    lda f:DEVICES+2,x
    sta 23,s
    lda f:DEVICES+4,x
    sta 25,s
    lda #0
    finish_call 0

.include "event-frame.inc"
.segment "ROM_TEXT_DEVICE"
.a16
.i16
init_device_impl:
    event_enter
    lda 43,s
    cmp #3
    bcs @invalid
    asl a
    sta 5
    asl a
    clc
    adc 5
    tax
    lda f:DEVICES,x
    bne @invalid               ; Other device protocols are not supplied here.
    lda f:DEVICES+4,x
    bne @invalid
    lda f:DEVICES+2,x
    cmp #3                     ; Built-in monitor/keyboard BASIC interface.
    bne @invalid
    lda 43,s
    jsl $ff0000+init_text_monitor
    lda #0
    bra @finish
@invalid:
    lda #$0c01
@finish:
    event_finish 2

; System 6 Text Tools retains its RAM dispatcher return and jumps here after
; checking the BASIC slot signature. Its device records belong to the RAM
; tool, not Phoenix's base FPT. Never interpret this entry as private MM code.
.segment "ROM_TEXT_INIT_TAIL"
.a16
.i16
    jml $fe0000+native_init_device
.segment "ROM_TEXT_DEVICE"
native_init_device:
    pla                         ; Drop only the extra RAM dispatcher RTL.
    sep #$20
.a8
    pla
    rep #$20
.a16
    event_enter
    lda 43,s
    cmp #3
    bcs @invalid
    tax
    lda f:$e115b0,x             ; Three byte-sized native driver types.
    and #$ff
    bne @invalid
    txa
    asl a
    asl a
    tax
    lda f:$e115b5,x
    bne @invalid
    lda f:$e115b3,x
    beq @builtin                ; Slot zero is the built-in text console.
    cmp #3
    bne @invalid
@builtin:
    lda 43,s
    jsl $ff0000+init_text_monitor
    lda #0
    bra @finish
@invalid:
    lda #$0c01
@finish:
    event_finish 2
