.setcpu "65816"
.macpack longbranch
.export em_time_query
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
em_time_query:
    jml $fe0000+time_impl
.segment "ROM_MISC_TIME"
time_impl:
    event_enter
    lda 35
    cmp #$1006
    beq @ticks
    cmp #$2503
    beq @ticks
    lda #$2e
    ldx 35
    cpx #$1206
    bne :+
    inc a
:
    pea 0
    pha
    ldx #$0c03
    jsl $e10000
    sta 17
    pla
    and #$ff
    cmp #5
    bcc :+
    lda #2                      ; Corrupt/out-of-range settings use the default.
:
    asl a
    tax
    lda 35
    cmp #$1206
    beq @caret
    lda f:$fe0000+double_click_ticks,x
    bra @value
@caret:
    lda f:$fe0000+caret_ticks,x
@value:
    sta 43,s
    lda #0
    sta 45,s
    lda 17
    bra @finish
@ticks:
    lda f:$e100dc
    sta 43,s
    lda f:$e100de
    sta 45,s
    lda #0
@finish:
    event_finish 0
double_click_ticks: .word 50,40,30,20,10
caret_ticks: .word 0,60,30,15,10

.segment "ROM_EM_TICK"
    jml $ff0000+tick_mid_helper
.segment "EXT_TOOLBOX"
; System 6 TickCount reserves four local result bytes above two helper RTLs.
; This internal entry neither consumes public parameters nor restores their D.
tick_mid_helper:
    cmp #0
    beq @inactive
    php
    sei
    lda f:$e100dc
    sta 8,s
    lda f:$e100de
    sta 10,s
    plp
    ldx #0
    lda #0
    clc
    rtl
@inactive:
    ldx #$0603
    txa
    sec
    rtl

; ReadMouse2 is also used after EMShutDown. Poll physical mouse state without
; depending on a live Event Manager WAP, event queue, cursor or journaling.
.export read_mouse, set_mouse_mode
.include "event-input.inc"
.segment "TOOLBOX"
.a16
.i16
set_mouse_mode:
    jml $fe0000+mouse_mode_impl
read_mouse:
    jml $fe0000+mouse_read_impl
.segment "ROM_READ_MOUSE"
    ; System 6 installs this base entry directly in its RAM function table.
    ; Drop the RAM dispatcher RTL, retaining the caller's own return/status.
    php
    sep #$20
.a8
    lda 1,s
    sta 4,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    plp
    jml $fe0000+mouse_read_impl
.segment "ROM_MISC_MOUSE"
mouse_read_impl:
    event_enter
    lda f:MOUSE_X
    sta 1
    lda f:MOUSE_Y
    sta 3
    lda f:MOUSE_LAST
    sta 7
    lda f:$00047c
    and #$ff
    sta 5
    lda f:$00057c
    and #$ff
    xba
    ora 5
    sta 5
    lda f:$0004fc
    and #$ff
    sta 9
    lda f:$0005fc
    and #$ff
    xba
    ora 9
    sta 9
    stz 13
    lda 5
    cmp f:$e11026
    bne @absolute
    lda 9
    cmp f:$e11028
    beq @packet
@absolute:
    inc 13
    lda 5
    sta f:$e11026
    jsr mouse_clamp_x
    sta f:MOUSE_X
    lda 9
    sta f:$e11028
    jsr mouse_clamp_y
    sta f:MOUSE_Y
@packet:
    stz 25
    stz 27
    sep #$20
.a8
    lda f:$00c027
    bit #$80
    beq @no_packet
    bit #2
    beq :+
    lda f:$00c024
:
    lda f:$00c024
    sta 25
    lda f:$00c024
    sta 27
    rep #$20
.a16
    stz 7
    lda 25
    bit #$80
    bne :+
    lda #2
    sta 7
:
    lda 27
    bit #$80
    bne :+
    inc 7
:
    lda 13
    bne @status
    lda 25
    jsr mouse_delta
    clc
    adc f:MOUSE_X
    jsr mouse_clamp_x
    sta f:MOUSE_X
    lda 27
    jsr mouse_delta
    clc
    adc f:MOUSE_Y
    jsr mouse_clamp_y
    sta f:MOUSE_Y
    bra @status
@no_packet:
    rep #$20
.a16
@status:
    lda 7
    sta f:MOUSE_LAST           ; Physical state; EM retains its previous edge.
    and #1
    beq :+
    lda #$80
:
    sta 11
    lda f:MOUSE_STATUS
    and #$80
    lsr a
    ora 11
    sta 11
    lda f:MOUSE_STATUS
    and #$20
    ora 11
    sta 11
    lda 1
    cmp f:MOUSE_X
    bne @moved
    lda 3
    cmp f:MOUSE_Y
    beq @return
@moved:
    lda #0
    sta f:$e11312              ; Motion also releases ObscureCursor.
    lda 11
    ora #$20
    sta 11
@return:
    lda 11
    and #$80                  ; Remember this read's button; consume movement.
    sta f:MOUSE_STATUS
    lda 11
    xba
    sta 11
    lda f:MOUSE_MODE
    and #$ff
    ora 11
    sta 43,s
    lda f:MOUSE_Y
    sta 45,s
    lda f:MOUSE_X
    sta 47,s
    lda #0
    event_finish 0
mouse_delta:
    and #$7f
    bit #$40
    beq :+
    ora #$ff80
:
    rts
mouse_clamp_x:
    sta 15
    eor #$8000
    sta 17
    lda f:MIN_X
    eor #$8000
    cmp 17
    bcc :+
    lda f:MIN_X
    rts
:
    lda f:MAX_X
    eor #$8000
    cmp 17
    bcs :+
    lda f:MAX_X
    rts
:
    lda 15
    rts
mouse_clamp_y:
    sta 15
    eor #$8000
    sta 17
    lda f:MIN_Y
    eor #$8000
    cmp 17
    bcc :+
    lda f:MIN_Y
    rts
:
    lda f:MAX_Y
    eor #$8000
    cmp 17
    bcs :+
    lda f:MAX_Y
    rts
:
    lda 15
    rts

.segment "ROM_MOUSE_MODE"
.a16
.i16
mouse_mode_impl:
    event_enter
    lda 43,s
    and #$0f
    sta f:MOUSE_MODE
    lda #0
    event_finish 2
