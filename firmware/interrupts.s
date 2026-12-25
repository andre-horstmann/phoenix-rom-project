.setcpu "65816"
.include "tool-context.inc"
.export init_interrupt_vectors, interrupt_manager, emulation_interrupt
.import heartbeat_vbl, cursor_irq_refresh
.import unexpected_interrupt, emulation_irq_return
.segment "TOOLBOX"
.a8
.i8
init_interrupt_vectors:
    lda #0
    sta f:$e100cb             ; Public no-move/interrupt-context byte.
    ldx #$20
@vector:
    lda #$5c
    sta f:$e10000,x
    lda #<unclaimed
    sta f:$e10001,x
    lda #>unclaimed
    sta f:$e10002,x
    lda #$ff
    sta f:$e10003,x
    inx
    inx
    inx
    inx
    cpx #$60
    bne @vector
    lda #<heartbeat_vbl
    sta f:$e10031
    lda #>heartbeat_vbl
    sta f:$e10032
    rts
unclaimed:
    sec
    rtl

; Native IRQ entry. Preserve full registers, then call clients in the
; documented native 8-bit environment, DBR=0, D=0, interrupts disabled.
interrupt_manager:
    jml $fe0000+interrupt_impl
.segment "ROM_INPUT_IRQ"
interrupt_impl:
    rep #$30
.a16
.i16
    pha
    phx
    phy
    phd
    phb
    lda f:TOOL_LAST_SELECTOR
    pha
    lda #0
    tcd
    sep #$30
.a8
.i8
    pha
    plb
    lda f:$e100cb
    pha                       ; Restore an existing debug/no-move count exactly.
    cmp #$ff
    beq :+                    ; Saturate rather than expose zero inside an IRQ.
    inc a
:
    sta f:$e100cb
    lda $c036
    pha
    ora #$80
    sta $c036
    ; VGC scan-line interrupts precede sound and the Mega II sources.
    lda $c023
    and #$22
    cmp #$22
    bne @sound
    jsl $e10028
    lda #$df
    sta $c032
    bcc @return
    bra @other
@sound:
    jsl $e1002c
    bcc @return
    ; C047 acknowledges both Mega II sources together. Snapshot pending
    ; enables and dispatch both clients before acknowledging either source.
    lda $c046
    and $c041
    and #$18
    beq @second
    pha
    bit #8
    beq @quarter
    jsl $fe0000+cursor_irq_refresh
    jsl $e10030
    bcs @mega_unclaimed
@quarter:
    pla
    pha
    and #$10
    beq @mega_claimed
    jsl $e10038
    bcs @mega_unclaimed
@mega_claimed:
    pla
    sta $c047
    bra @return
@mega_unclaimed:
    pla
    sta $c047
    bra @other
@second:
    lda $c023
    and #$44
    cmp #$44
    bne @response
    jsl $e10054
    lda #$bf
    sta $c032
    bcc @return
    bra @other
@response:
    lda $c027
    and #$30
    cmp #$30
    bne @other
    jsl $e10040
    bcc @return
@other:
    jsl $e1005c
    bcc @return
    jml $ff0000+unexpected_interrupt
@return:
    pla
    sta $c036
    pla
    sta f:$e100cb
    rep #$30
.a16
.i16
    pla
    sta f:TOOL_LAST_SELECTOR
    plb
    pld
    ply
    plx
    pla
    rti

; Emulation IRQs have a three-byte hardware frame. Enter the native manager
; through a synthetic four-byte RTI frame, then restore E before the real RTI.
; As with any IRQ handler, the caller must leave stack space for callbacks.
.a8
.i8
.segment "TOOLBOX"
emulation_interrupt:
    pha                       ; Preserve A low; its hidden high byte stays intact.
    lda 2,s
    and #$10                  ; The shared emulation vector also receives BRK.
    bne @brk
    clc
    xce
    lda #0                    ; Emulation RTI cannot restore PBR: resume in bank 0.
    pha
    pea .loword(emulation_irq_return)
    php
    jml $e10010
@brk:
    pla
    jml $ff0000+unexpected_interrupt
