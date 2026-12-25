.setcpu "65816"
.macpack longbranch
.export em_start_up, em_shut_down, em_status, em_do_windows, em_reset, em_boot_init
.include "handle-return.inc"
.include "event-input.inc"
.segment "TOOLBOX"
.a16
.i16
em_start_up:
    jml $ff0000+start_impl
em_shut_down:
    jml $ff0000+shutdown_impl
em_status:
    php
    rep #$20
    cmp #0
    beq :+
    lda #$ffff
:
    sta 5,s
    plp
    lda #0
    clc
    rtl
em_do_windows:
    php
    rep #$20
    sta 5,s
    plp
    lda #0
    clc
    rtl
em_reset:
    cmp #0
    beq em_boot_init
    lda #$0602
    sec
    rtl
em_boot_init:
    lda #0
    clc
    rtl

.segment "ROM_EM_START"
    php
    pha
    cld
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    jml $ff0000+em_start_up

.segment "ROM_EM_SHUTDOWN"
.a16
.i16
    ; The RAM Event Manager restores its WAP in A before this native tail.
    ; Remove its extra dispatcher RTL while preserving A, P and the caller.
    php
    pha
    cld
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    jml $ff0000+em_shut_down

.segment "EXT_TOOLBOX"
.macro enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #10
    tcs
    tcd
.endmacro
; A one-page work area and a bank-local array of (link word, event record).
; Slot zero is a guard, and queueSize live slots follow it. $FFFF what means
; unused. The public head/tail are byte offsets into this allocation.
start_impl:
    enter
    lda 11
    jne @duplicate
    lda 33
    bne :+
    lda #20
:
    cmp #3640
    jcs @too_large
    inc a
    sta 5
    asl a
    sta 7
    asl a
    asl a
    asl a
    clc
    adc 7
    sta 7                       ; 18 bytes * (queueSize+1), at most 65520.
    pea 0
    pea 0
    pea 0
    pha
    lda 23
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    tax
    pla
    sta 1
    pla
    sta 3
    cpx #0
    jne @no_memory
    lda [1]
    sta 9
    ldy #2
    lda [1],y
    sta 11
    lda 1
    pha
    lda 3
    pha
    lda 9
    pha
    lda 11
    pha
    lda 35
    sta 9
    stz 11
    lda #0
    ldy #$fe
@clear_work:
    sta [9],y
    dey
    dey
    bpl @clear_work
    ldy #$2a
    pla
    sta [9],y
    sta 3
    dey
    dey
    pla
    sta [9],y
    sta 1
    dey
    dey
    pla
    sta [9],y
    dey
    dey
    pla
    sta [9],y
    ; The public journal flag/vector must be inactive at every EMStartUp.
    ; System 6 ReadMouse consults these even after EMShutDown.
    lda #0
    sta f:$e100e1
    sta f:$e100e3
    sta f:$e100e5
    ; Initialize every queue link/event and the native guard/free markers.
    ldy #0
    lda #0
@clear_queue:
    sta [1],y
    iny
    iny
    cpy 7
    bcc @clear_queue
    ldy #2
    lda #$eeee
    sta [1],y
    ldy #20
    lda #$ffff
@free_slots:
    sta [1],y
    tya
    clc
    adc #18
    tay
    lda #$ffff
    cpy 7
    bcc @free_slots
    ldy #$22
    sta [9],y
    ldy #$2c
    lda 5
    sta [9],y
    ldy #$3e
    lda #1
    sta [9],y
    ldy #$5a
    sta [9],y
    ldy #$5e
    lda #$8080
    sta [9],y
    ldy #$60
    lda 23
    sta [9],y
    ldy #$6c
    sta [9],y
    ; Mouse clamps are inclusive in firmware, exclusive in EMStartUp.
    lda 31
    sta f:MIN_X
    sta f:MOUSE_X
    lda 29
    dec a
    sta f:MAX_X
    lda 27
    sta f:MIN_Y
    sta f:MOUSE_Y
    lda 25
    dec a
    sta f:MAX_Y
    lda #0
    sta f:MOUSE_BUTTONS
    sta f:MOUSE_LAST
    sta f:MOUSE_STATUS
    lda #$c0
    sta f:MOUSE_MODIFIERS
    lda #0
    sta f:$e11026
    sta f:$e11028
    sta f:$e1102a
    lda #1
    sta f:MOUSE_MODE
    ; Before the Window Manager installs its callbacks, these hooks describe
    ; an inactive window layer. Calls return no activation/update event.
    ldy #$42
@hooks:
    lda #.loword(no_window_event)
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    iny
    iny
    cpy #$56
    bcc @hooks
    pea 0
    pea 6
    pea 0
    lda 35
    pha
    ldx #$0d01
    jsl $e10000
    finish_call 14
@duplicate:
    lda #$0601
    bra @finish
@too_large:
    lda #$0606
    bra @finish
@no_memory:
    lda #$0607
@finish:
    finish_call 14
no_window_event:
    lda #0
    clc
    rtl
shutdown_impl:
    enter
    lda 11
    jeq @done
    sta 9
    stz 11
    ldy #$24
    lda [9],y
    sta 1
    iny
    iny
    lda [9],y
    sta 3
    ora 1
    beq @clear
    lda 3
    pha
    lda 1
    pha
    ldx #$1002
    jsl $e10000
@clear:
    lda #0
    ldy #$24
    sta [9],y
    iny
    iny
    sta [9],y
    pea 0
    pea 6
    pea 0
    pea 0
    ldx #$0d01
    jsl $e10000
@done:
    lda #0
    finish_call 0
