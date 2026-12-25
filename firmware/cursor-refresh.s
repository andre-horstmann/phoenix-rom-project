; Keep input moving at safe QD boundaries and on VBL, independently of GetNextEvent.
.setcpu "65816"
.macpack longbranch
.export cursor_refresh, cursor_irq_refresh
.import cursor_draw, em_poll_input
.include "event-frame.inc"
ACTIVE = $e11624              ; Scheduler ends at 1623; RAM.Disk starts at 1643.
.segment "ROM_CURSOR_REFRESH"
.a16
.i16
cursor_refresh:
    ; Keep the unchanged direct renderer's stack footprint on tiny or reserved
    ; stacks. The optional event poll needs the application's normal headroom.
    tsc
    cmp #$0800
    bcc refresh_direct
    cmp #$9a00
    bcc :+
    cmp #$c000
    bcc refresh_direct
:
    lda f:ACTIVE
    bne refresh_direct
    sep #$20
.a8
    lda f:$e0c027
    and #$80
    rep #$20
.a16
    beq refresh_direct
    jmp refresh_poll
refresh_direct:
    lda #0
    jml $ff0000+cursor_draw
refresh_poll:
    event_enter
    lda f:ACTIVE
    jne @draw
    sep #$20
.a8
    lda f:$e0c027
    and #$80
    rep #$20
.a16
    jeq @draw
    lda f:$e103c8
    sta 5
    lda f:$e103ca
    sta 7
    ora 5
    jeq @draw
    ldy #24                     ; Active Event Manager work page, not a RAM FPT.
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    jne @draw
    lda 9
    jeq @draw
    lda #1
    sta f:ACTIVE
    lda 9
    jsl $ff0000+em_poll_input   ; Posts physical button edges before drawing.
    sta 13
    lda #0
    sta f:ACTIVE
    lda 13
    event_finish 0
@draw:
    lda #0
    jsl $ff0000+cursor_draw
    event_finish 0

; Called in the public native 8-bit IRQ environment. Never allocate a cursor
; backup in an interrupt or borrow GS/OS's shallow reserved system stack.
.a8
.i8
cursor_irq_refresh:
    php
    rep #$30
.a16
.i16
    pha
    phx
    phy
    phd
    tsc
    cmp #$0800
    bcc @done
    cmp #$9a00
    bcc @stack_ok
    cmp #$c000
    bcc @done
@stack_ok:
    lda f:$e11318
    ora f:$e1131a
    beq @done
    sep #$20
.a8
    lda f:$e0c029
    and #$80
    rep #$20
.a16
    beq @done
    jsl $fe0000+cursor_refresh
@done:
    pld
    ply
    plx
    pla
    plp
    rtl
