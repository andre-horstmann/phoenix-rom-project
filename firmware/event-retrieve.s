.setcpu "65816"
.macpack longbranch
.export em_get_event, em_poll_input, em_mouse_query, em_flush_events, em_set_switch
.import em_load_queue, em_validate_offset, em_build_modifiers
.import em_fake_mouse, em_post_event, cursor_draw_current
.include "graphics-frame.inc"
.include "event-frame.inc"
.include "event-input.inc"
SWITCH_PENDING = $e1102a
.segment "TOOLBOX"
.a16
.i16
em_get_event:
    jml $ff0000+get_event
em_poll_input:
    jml $ff0000+poll_input
em_mouse_query:
    jml $ff0000+mouse_query
em_flush_events:
    jml $ff0000+flush_events
em_set_switch:
    lda #1
    sta f:SWITCH_PENDING
    lda #0
    clc
    rtl
.segment "ROM_EVENTS"
get_event:
    draw_enter
    lda 125
    sta 1
    stz 3
    jeq event_inactive
    lda 139,s
    sta 87
    lda 141,s
    sta 89
    lda 143,s
    sta 79
    lda #0
    sta 145,s
    lda 1
    jsl $ff0000+em_poll_input
    jcs event_finish_error
    ; Initialize a complete null record, including current physical state.
    ldy #4
    lda #0
@clear:
    sta [87],y
    dey
    dey
    bpl @clear
    ldy #6
    lda f:TICKS
    sta [87],y
    iny
    iny
    lda f:TICKS+2
    sta [87],y
    iny
    iny
    lda f:MOUSE_Y
    sta [87],y
    iny
    iny
    lda f:MOUSE_X
    sta [87],y
    iny
    iny
    lda f:MOUSE_MODIFIERS
    sta [87],y
    ldy #$10
    lda 87
    sta [1],y
    iny
    iny
    lda 89
    sta [1],y
    lda 131
    cmp #$1606
    jeq event_queue
    cmp #$1706
    jeq event_queue
    ; Window Manager shares the upper half of the Event Manager work page.
    ; Pending deactivation (+82, old window +88) precedes activation
    ; (+80, new window +84). Availability does not consume either flag.
    lda 79
    bit #$100
    jeq @switch
    ldy #$82
    lda [1],y
    beq @pending_activation
    sty 97
    ldy #$88
    stz 91
    bra @activation_pointer
@pending_activation:
    ldy #$80
    lda [1],y
    jeq @switch
    sty 97
    ldy #$84
    lda #1
    sta 91
@activation_pointer:
    lda [1],y
    sta 93
    iny
    iny
    lda [1],y
    sta 95
    ; changeFlag indicates an application/system-window transition. The
    ; Window Manager retains the outgoing kind at +8C and the new kind
    ; in the private window header reached through +84.
    ldy #$88
    lda [1],y
    iny
    iny
    ora [1],y
    beq @activation_record
    ldy #$84
    lda [1],y
    sta 9
    iny
    iny
    lda [1],y
    sta 11
    ora 9
    beq @activation_record
    ldy #4
    lda [9],y
    ldy #$8c
    eor [1],y
    bpl @activation_record
    lda 91
    ora #2
    sta 91
@activation_record:
    lda 131
    cmp #$0a06
    bne :+
    ldy 97
    lda #0
    sta [1],y
:
    lda #8
    sta [87]
    ldy #2
    lda 93
    sta [87],y
    iny
    iny
    lda 95
    sta [87],y
    ldy #14
    lda [87],y
    and #$fffc
    ora 91
    sta [87],y
    jmp event_present
@switch:
    lda 79
    bit #$200
    jeq event_queue
    lda f:SWITCH_PENDING
    jeq event_queue
    lda #9
    sta [87]
    lda 131
    cmp #$0a06
    bne :+
    lda #0
    sta f:SWITCH_PENDING
:
    jmp event_present
event_queue:
    jsl $ff0000+em_load_queue
    stz 73
    lda 15
    sta 77
    lda 25
    sta 13
@search:
    lda 13
    jeq event_update
    dec 77
    jeq event_corrupt
    jsl $ff0000+em_validate_offset
    jsr retrieve_node
    lda [9]
    sta 75
    ldy #2
    lda [9],y
    cmp #16
    jcs event_corrupt
    tax
    lda #1
    cpx #0
    beq @mask
@shift:
    asl a
    dex
    bne @shift
@mask:
    and 79
    bne @found
    lda 13
    sta 73
    lda 75
    sta 13
    bra @search
@found:
    ldy #0
@copy:
    iny
    iny
    lda [9],y
    dey
    dey
    sta [87],y
    iny
    iny
    cpy #16
    bcc @copy
    lda 131
    cmp #$0a06
    beq @remove
    cmp #$1606
    bne event_present
@remove:
    ; Free only this node, maintaining FIFO order of unmatched events.
    ldy #2
    lda #$ffff
    sta [9],y
    lda #0
    sta [9]
    lda 73
    beq @head
    pha
    lda 13
    pha
    lda 73
    sta 13
    jsr retrieve_node
    lda 75
    sta [9]
    pla
    sta 13
    pla
    bra @tail
@head:
    ldy #$2e
    lda 75
    sta [1],y
@tail:
    lda 13
    cmp 27
    bne event_present
    ldy #$30
    lda 73
    sta [1],y
    bra event_present
event_update:
    lda 131
    cmp #$1606
    beq event_deliver
    cmp #$1706
    beq event_deliver
    lda 79
    bit #$40
    beq event_deliver
    ldy #$8e
    lda [1],y
    iny
    iny
    ora [1],y
    beq event_deliver
    pea 0
    lda 89
    pha
    lda 87
    pha
    ldx #$0a0e
    jsl $e10000
    sta 91
    pla
    ldx 91
    beq :+
    txa
    jmp event_finish_error
:
    cmp #0
    beq event_deliver
event_present:
    lda #$ffff
    sta 145,s
event_deliver:
    ldy #$1c
    lda 87
    sta [1],y
    iny
    iny
    lda 89
    sta [1],y
    lda 131
    cmp #$0a06
    bne @done
    ; The Desk Manager receives even null events, when it is active.
    pea 0
    pea 0
    pea 0
    pea 5
    ldx #$0c01
    jsl $e10000
    pla
    sta 93
    pla
    ora 93
    beq @done
    ; Private SystemEvent takes the sixteen-byte event by value.
    pea 0
    ldy #14
@desk_record:
    lda [87],y
    pha
    dey
    dey
    bpl @desk_record
    ldx #$1a05
    jsl $e10000
    sta 91
    pla
    ldx 91
    beq :+
    txa
    jmp event_finish_error
:
    cmp #0
    beq @done
    lda #0
    sta 145,s
@done:
    lda [87]
    bne :+
    sta 145,s
:
    lda #0
event_finish_error:
    draw_finish 6
event_inactive:
    lda #$0603
    bra event_finish_error
event_corrupt:
    lda #$0681
    bra event_finish_error
retrieve_node:
    lda 5
    clc
    adc 13
    sta 9
    lda 7
    adc #0
    sta 11
    rts

; Poll the real ADB registers. The emulator's firmware-visible absolute
; mouse cache avoids dropping motion when the signed 7-bit delta saturates.
poll_input:
    event_enter
    lda 1
    jeq poll_done
    stz 29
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
    sta 7
    lda f:$0005fc
    and #$ff
    xba
    ora 7
    sta 7
    lda 5
    cmp f:$e11026
    bne @move
    lda 7
    cmp f:$e11028
    beq @buttons
@move:
    lda f:MOUSE_STATUS
    ora #$20
    sta f:MOUSE_STATUS
    inc 29
    lda 5
    sta f:$e11026
    lda 7
    sta f:$e11028
    ; Clamp unsigned screen coordinates to the configured mouse rectangle.
    lda 5
    cmp f:MIN_X
    bcs :+
    lda f:MIN_X
:
    cmp f:MAX_X
    bcc :+
    lda f:MAX_X
:
    sta f:MOUSE_X
    lda 7
    cmp f:MIN_Y
    bcs :+
    lda f:MIN_Y
:
    cmp f:MAX_Y
    bcc :+
    lda f:MAX_Y
:
    sta f:MOUSE_Y
    lda #0
    sta f:$e11312
@buttons:
    lda #0
    sta 23
    lda f:MOUSE_BUTTONS
    bit #1
    beq :+
    lda #$4000
    sta 23
:
    lda f:MOUSE_BUTTONS
    bit #2
    beq :+
    lda 23
    ora #$100
    sta 23
:
    sep #$20
.a8
    lda f:$00c025
    sta 21
    lda f:$00c027
    bit #$80
    jeq @no_packet
    ; Align to X first if a prior driver left the hardware between reads.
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
    lda 25
    bit #$80
    bne :+
    lda 23
    ora #$1000
    sta 23
:
    lda 27
    bit #$80
    bne @relative
    lda 23
    ora #$8000
    sta 23
@relative:
    lda 29
    bne @post_mouse
    lda 25
    and #$7f
    bit #$40
    beq :+
    ora #$ff80
:
    clc
    adc f:MOUSE_X
    jsr clamp_x
    sta f:MOUSE_X
    lda 27
    and #$7f
    bit #$40
    beq :+
    ora #$ff80
:
    clc
    adc f:MOUSE_Y
    jsr clamp_y
    sta f:MOUSE_Y
    lda 25
    ora 27
    and #$7f
    beq @post_mouse
    lda f:MOUSE_STATUS
    ora #$20
    sta f:MOUSE_STATUS
    lda #0
    sta f:$e11312
    bra @post_mouse
@no_packet:
    rep #$20
.a16
    ; ReadMouse2 may have consumed a hardware packet since the last EM
    ; poll. Retain EM's previous bits, but use the shared physical latch for
    ; the current state so neither a down nor an up edge is lost.
    lda f:MOUSE_LAST
    bit #1
    beq :+
    lda 23
    ora #$8000
    sta 23
:
    lda f:MOUSE_LAST
    bit #2
    beq :+
    lda 23
    ora #$1000
    sta 23
:
@post_mouse:
    ; FakeMouse's public ABI centralizes edge posting and modifiers.
    pea 4
    lda 21
    and #$ff
    xba
    pha
    lda f:MOUSE_X
    pha
    lda f:MOUSE_Y
    pha
    lda 23
    pha
    lda 1
    jsl $ff0000+em_fake_mouse
    jcs poll_done
    sep #$20
.a8
    lda f:$00c000
    bpl @no_key
    sta 25
    lda f:$00c010
    rep #$20
.a16
    lda 25
    and #$7f
    sta 25
    lda 21
    and #8
    beq :+
    lda #5
    bra @key
:
    lda #3
@key:
    pea 0
    pha
    lda f:MOUSE_MODIFIERS
    pha
    lda 25
    pha
    lda 1
    jsl $ff0000+em_post_event
    pla
    bra @draw
@no_key:
    rep #$20
.a16
@draw:
    jsl $ff0000+cursor_draw_current
poll_done:
    lda #0
    event_finish 0

; Signed displacement may put a relative packet outside either clamp edge.
clamp_x:
    eor #$8000
    sta 5
    lda f:MIN_X
    eor #$8000
    cmp 5
    bcc :+
    lda f:MIN_X
    rts
:
    lda f:MAX_X
    eor #$8000
    cmp 5
    bcs :+
    lda f:MAX_X
    rts
:
    lda 5
    eor #$8000
    rts
clamp_y:
    eor #$8000
    sta 7
    lda f:MIN_Y
    eor #$8000
    cmp 7
    bcc :+
    lda f:MIN_Y
    rts
:
    lda f:MAX_Y
    eor #$8000
    cmp 7
    bcs :+
    lda f:MAX_Y
    rts
:
    lda 7
    eor #$8000
    rts

mouse_query:
    draw_enter
    lda 125
    sta 1
    stz 3
    jsl $ff0000+em_poll_input
    lda 131
    cmp #$0c06
    jeq @position
    lda 139,s
    cmp #2
    jcs @bad_button
    tax
    lda #1
    cpx #0
    beq :+
    asl a
:
    and f:MOUSE_BUTTONS
    sta 91
    lda 131
    cmp #$0d06
    jeq @state
    jsl $ff0000+em_load_queue
    lda 15
    sta 77
    lda 25
    sta 13
    stz 73
@pending:
    lda 13
    jeq @state
    dec 77
    jeq event_corrupt_mouse
    jsl $ff0000+em_validate_offset
    jsr retrieve_node
    lda [9]
    sta 75
    ldy #2
    lda [9],y
    cmp #16
    jcs event_corrupt_mouse
    cmp #1
    beq @mouse_event
    cmp #2
    bne @next
@mouse_event:
    sta 79
    ldy #4
    lda [9],y
    cmp 139,s
    bne @next
    stz 91
    lda 131
    cmp #$0f06
    bne @state
    lda 79
    cmp #2
    bne @state
    ; WaitMouseUp consumes the pending release for this button only.
    ldy #2
    lda #$ffff
    sta [9],y
    lda #0
    sta [9]
    lda 73
    beq @unlink_head
    sta 13
    jsr retrieve_node
    lda 75
    sta [9]
    bra @unlink_tail
@unlink_head:
    ldy #$2e
    lda 75
    sta [1],y
@unlink_tail:
    lda 75
    bne @state
    ldy #$30
    lda 73
    sta [1],y
    bra @state
@next:
    lda 13
    sta 73
    lda 75
    sta 13
    jmp @pending
@state:
    lda 91
    beq @up
    lda #$ffff
    bra @button
@up:
    lda #0
@button:
    sta 141,s
    lda #0
    draw_finish 2
@bad_button:
    lda #$0605
    draw_finish 2
@position:
    lda 139,s
    sta 87
    lda 141,s
    sta 89
    lda f:MOUSE_Y
    sta [87]
    ldy #2
    lda f:MOUSE_X
    sta [87],y
    ; GlobalToLocal translates through the current pixel-image bounds.
    lda 89
    pha
    lda 87
    pha
    ldx #$8504
    jsl $e10000
    draw_finish 4

event_corrupt_mouse:
    lda #$0681
    draw_finish 2

flush_events:
    draw_enter
    lda 125
    sta 1
    stz 3
    jeq @inactive
    lda #0
    sta 143,s
    jsl $ff0000+em_load_queue
    stz 73
    lda 15
    sta 77
    lda 25
    sta 13
@node:
    lda 13
    beq @done
    dec 77
    jeq @corrupt
    jsl $ff0000+em_validate_offset
    jsr retrieve_node
    lda [9]
    sta 75
    ldy #2
    lda [9],y
    cmp #16
    jcs @corrupt
    sta 79
    tax
    lda #1
    cpx #0
    beq @mask
@shift:
    asl a
    dex
    bne @shift
@mask:
    sta 81
    and 139,s
    bne @stop
    lda 81
    and 141,s
    beq @keep
    lda #$ffff
    sta [9],y
    lda #0
    sta [9]
    lda 73
    beq @head
    sta 13
    jsr retrieve_node
    lda 75
    sta [9]
    bra @tail
@head:
    ldy #$2e
    lda 75
    sta [1],y
@tail:
    lda 75
    bne @next
    ldy #$30
    lda 73
    sta [1],y
    bra @next
@keep:
    lda 13
    sta 73
@next:
    lda 75
    sta 13
    bra @node
@stop:
    lda 79
    sta 143,s
@done:
    lda #0
    draw_finish 4
@inactive:
    lda #$0603
    draw_finish 4
@corrupt:
    lda #$0681
    draw_finish 4

; System 6's input wrapper forwards GetNextEvent with two RTL addresses.
.segment "ROM_EM_GET_NEXT"
    php
    pha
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
    jml $ff0000+em_get_event
