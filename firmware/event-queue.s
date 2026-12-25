.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.import cursor_draw_current
.export em_post_event, em_fake_mouse
.import validate_handle_long
.include "event-frame.inc"
.include "event-input.inc"
.segment "TOOLBOX"
.a16
.i16
em_post_event:
    jml $ff0000+post_impl
em_fake_mouse:
    jml $ff0000+fake_impl
.segment "EXT_TOOLBOX"
; Native queue format: slot 0 guard $EEEE, then 18-byte nodes containing a
; next-offset word and a 16-byte event. A free node has what=$FFFF.
post_impl:
    event_enter
    lda #0
    sta 49,s
    lda 1
    jeq @inactive
    lda 47,s
    cmp #16
    jcs @bad_code
    tax
    lda #1
    cpx #0
    beq @mask
@shift:
    asl a
    dex
    bne @shift
@mask:
    ldy #$22
    and [1],y
    jeq @masked
    jsr load_queue
    ; Validate links and count nodes before modifying the queue.
    lda 25
    sta 13
    stz 23
    stz 31
    lda 15
    dec a
    sta 19
@validate:
    lda 13
    beq @validated
    lda 19
    jeq queue_fault
    dec 19
    lda 13
    jsr validate_offset
    jsr node_address
    lda 13
    sta 23
    inc 31
    ldy #2
    lda [9],y
    cmp #16
    jcs queue_fault
    lda [9]
    sta 13
    bra @validate
@validated:
    lda 23
    cmp 27
    jne queue_fault
    stz 13
    stz 17
    lda #18
    sta 19
@find_free:
    ldy 19
    iny
    iny
    lda [5],y
    cmp #$ffff
    bne @used
    lda 13
    bne @advance
    lda 19
    sta 13
    bra @advance
@used:
    cmp #16
    jcs queue_fault
    inc 17
@advance:
    lda 19
    clc
    adc #18
    sta 19
    cmp 21
    bcc @find_free
    lda 17
    cmp 31
    jne queue_fault
    lda 13
    bne @append
    ; A full queue discards its oldest node, then appends the new event.
    lda 25
    jeq queue_fault
    sta 13
    jsr node_address
    lda [9]
    sta 25
    ldy #$2e
    sta [1],y
    bne @append
    stz 27
    ldy #$30
    sta [1],y
@append:
    lda 27
    beq @empty
    pha
    lda 13
    pha
    lda 27
    sta 13
    jsr node_address
    pla
    sta 13
    sta [9]
    pla
    bra @tail
@empty:
    ldy #$2e
    lda 13
    sta [1],y
@tail:
    ldy #$30
    lda 13
    sta [1],y
    ldy #$1a
    sta [1],y
    jsr node_address
    lda #0
    sta [9]
    ldy #2
    lda 47,s
    sta [9],y
    iny
    iny
    lda 43,s
    sta [9],y
    iny
    iny
    lda 47,s
    cmp #6
    bcs @application_msg
    lda #0                      ; Input-message high word becomes modifiers.
    bra @message_high
@application_msg:
    lda 45,s
@message_high:
    sta [9],y
    ldy #8
    lda f:TICKS
    sta [9],y
    iny
    iny
    lda f:TICKS+2
    sta [9],y
    iny
    iny
    lda f:MOUSE_Y
    sta [9],y
    iny
    iny
    lda f:MOUSE_X
    sta [9],y
    lda 47,s
    cmp #6
    bcs @current_modifiers
    lda 45,s
    bra @modifiers
@current_modifiers:
    sep #$20
.a8
    lda f:$00c025
    sta 21
    rep #$20
.a16
    lda 21
    and #$ff
    sta 21
    jsr build_modifiers
@modifiers:
    ldy #16
    sta [9],y
    lda 9
    clc
    adc #2
    ldy #$1c
    sta [1],y
    iny
    iny
    lda 11
    adc #0
    sta [1],y
    lda #0
    bra @finish
@masked:
    lda #1
    sta 49,s
    lda #0
    bra @finish
@bad_code:
    lda #$0604
    bra @finish
@inactive:
    lda #$0603
@finish:
    event_finish 6

; 1/3=WAP. Result: 5/7=queue, 15=slot count, 21=bytes, 25=head,27=tail.
load_queue:
    ldy #$24
    lda [1],y
    sta 9
    iny
    iny
    lda [1],y
    sta 11
    jsl $ff0000+validate_handle_long
    jcs handle_fault
    lda [9]
    sta 5
    ldy #2
    lda [9],y
    sta 7
    ldy #$28
    lda [1],y
    cmp 5
    jne handle_fault
    iny
    iny
    lda [1],y
    cmp 7
    jne handle_fault
    iny
    iny
    lda [1],y
    cmp #2
    jcc queue_fault
    cmp #3641
    jcs queue_fault
    sta 15
    asl a
    sta 21
    asl a
    asl a
    asl a
    clc
    adc 21
    sta 21
    ldy #MM_SIZE_HIGH
    lda [9],y
    bne @capacity_ok
    ldy #MM_SIZE
    lda [9],y
    cmp 21
    jcc handle_fault
@capacity_ok:
    ldy #2
    lda [5],y
    cmp #$eeee
    jne queue_fault
    ldy #$2e
    lda [1],y
    sta 25
    iny
    iny
    lda [1],y
    sta 27
    lda 25
    beq @head_zero
    lda 27
    jeq queue_fault
    jsr validate_offset
    lda 25
    jsr validate_offset
    rts
@head_zero:
    lda 27
    jne queue_fault
    rts
validate_offset:
    cmp #18
    jcc queue_fault
    cmp 21
    jcs queue_fault
    sta 29
    lda #0
    ldx #16
@modulo:
    asl 29
    rol a
    cmp #18
    bcc :+
    sbc #18
:
    dex
    bne @modulo
    cmp #0
    jne queue_fault
    rts
node_address:
    lda 5
    clc
    adc 13
    sta 9
    lda 7
    adc #0
    sta 11
    rts
handle_fault:
    lda #$0682
    bra fatal_event_queue
queue_fault:
    lda #$0681
fatal_event_queue:
    pha
    pea 0
    pea 0
    ldx #$1503
    jsl $e10000
    jmp fatal_event_queue

; 21=latch byte; return public event modifiers in A and local 17.
build_modifiers:
    lda #$c0
    sta 17
    lda f:MOUSE_BUTTONS
    bit #1
    beq :+
    lda 17
    and #$ff7f
    sta 17
:
    lda f:MOUSE_BUTTONS
    bit #2
    beq :+
    lda 17
    and #$ffbf
    sta 17
:
    ldx #0
@key:
    lda 21
    and f:$ff0000+latch_masks,x
    beq @next
    lda 17
    ora f:$ff0000+event_masks,x
    sta 17
@next:
    inx
    inx
    cpx #12
    bcc @key
    lda 17
    rts
latch_masks: .word $01, $02, $04, $40, $80, $10
event_masks: .word $0200, $1000, $0400, $0800, $0100, $2000

; FakeMouse(changedFlag, modLatch:padding, X, Y, buttonStatus), 10 bytes.
fake_impl:
    event_enter
    lda 1
    jeq @inactive
    lda 51,s
    bit #2
    beq @buttons
    lda 47,s
    sta f:MOUSE_X
    lda 45,s
    sta f:MOUSE_Y
    lda f:MOUSE_STATUS
    ora #$20
    sta f:MOUSE_STATUS
@buttons:
    lda #0
    sta 23
    lda 43,s
    bit #$8000
    beq :+
    inc 23
:
    bit #$1000
    beq :+
    lda 23
    ora #2
    sta 23
:
    lda 23
    sta f:MOUSE_BUTTONS
    sta f:MOUSE_LAST
    lda #$8080
    ldx 23
    txa
    and #1
    beq :+
    lda #$8000
    bra @button1
:
    lda #$8080
@button1:
    sta 25
    txa
    and #2
    beq :+
    lda 25
    and #$00ff
    sta 25
:
    ldy #$5e
    lda 25
    sta [1],y
    lda 49,s
    xba
    and #$ff
    sta 21
    jsr build_modifiers
    sta f:MOUSE_MODIFIERS
    lda 51,s
    bit #4
    beq @done
    stz 27                      ; Button number.
    lda 43,s
    bit #$8000
    beq @up0
    bit #$4000
    bne @button_1
    lda #1
    bra @post0
@up0:
    bit #$4000
    beq @button_1
    lda #2
@post0:
    jsr post_button
@button_1:
    lda #1
    sta 27
    lda 43,s
    bit #$1000
    beq @up1
    bit #$0100
    bne @done
    lda #1
    bra @post1
@up1:
    bit #$0100
    beq @done
    lda #2
@post1:
    jsr post_button
@done:
    lda 51,s
    bit #2
    beq :+
    lda #0
    sta f:$e11312
    jsl $ff0000+cursor_draw_current
    bra @finish
:
    lda #0
    bra @finish
@inactive:
    lda #$0603
@finish:
    event_finish 10
post_button:
    pea 0
    pha
    lda 17
    pha
    lda 27
    pha
    lda 1
    jsl $ff0000+em_post_event
    pla
    rts

.export em_set_event_mask
.segment "TOOLBOX"
em_set_event_mask:
    jml $ff0000+set_mask_impl
.segment "EXT_TOOLBOX"
set_mask_impl:
    event_enter
    lda 1
    beq @inactive
    ldy #$22
    lda 43,s
    sta [1],y
    lda #0
    bra @finish
@inactive:
    lda #$0603
@finish:
    event_finish 2

.export em_load_queue, em_validate_offset, em_build_modifiers
.segment "TOOLBOX"
em_load_queue:
    jsr load_queue
    rtl
em_validate_offset:
    jsr validate_offset
    rtl
em_build_modifiers:
    jsr build_modifiers
    rtl

.segment "ROM_EM_POST"
    jml $ff0000+post_mid_adapter
.segment "ROM_EVENTS"
; System 6 posts media events from a driver with P and old D saved above
; both public RTLs. Preserve its interrupt state and enter our queue ABI.
post_mid_adapter:
    tdc
    tax
    plp
    pld
    txa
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
    jml $ff0000+em_post_event
