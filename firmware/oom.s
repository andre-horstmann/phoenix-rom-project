.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.export init_oom, add_oom, remove_oom
.include "handle-return.inc"
HEAD = $e112c0
ACTIVE = $e112c4
NEXT = $e112c6
.segment "TOOLBOX"
.a8
.i8
init_oom:
    lda #0
    ldx #9
@clear:
    sta f:HEAD,x
    dex
    bpl @clear
    rts
.a16
.i16
add_oom:
    jml $ff0000+queue_impl
remove_oom:
    jml $ff0000+queue_impl
.segment "EXT_TOOLBOX"
; Linked headers: long next, word version=0, signature A55A, then code.
; API calls validate before writing, bound corrupt/cyclic queues, and keep
; the next-callback cursor valid when an active client unregisters a node.
queue_impl:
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
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    and #$ff00
    jne @invalid
    lda 9
    ora 11
    jeq @invalid
    ldy #4
    lda [9],y
    jne @invalid
    iny
    iny
    lda [9],y
    cmp #$a55a
    jne @invalid
    lda f:HEAD
    sta 1
    lda f:HEAD+2
    sta 3
    stz 5
    stz 7
    lda #$ffff
    sta 23,s                 ; Input pointer is already retained in 9/11.
@walk:
    lda 1
    ora 3
    jeq @missing
    lda 3
    and #$ff00
    jne @invalid
    ldy #4
    lda [1],y
    jne @invalid
    iny
    iny
    lda [1],y
    cmp #$a55a
    jne @invalid
    lda 1
    cmp 9
    bne @next
    lda 3
    cmp 11
    beq @found
@next:
    lda 1
    sta 5
    lda 3
    sta 7
    lda [1]
    pha
    ldy #2
    lda [1],y
    sta 3
    pla
    sta 1
    lda 23,s
    dec a
    sta 23,s
    jne @walk
    jmp @invalid
@found:
    lda 15,s
    cmp #$0c02
    jeq @success             ; Adding an already registered client is harmless.
    lda [9]
    sta 1
    ldy #2
    lda [9],y
    sta 3
    lda 5
    ora 7
    beq @head
    lda 1
    sta [5]
    lda 3
    sta [5],y
    bra @cursor
@head:
    lda 1
    sta f:HEAD
    lda 3
    sta f:HEAD+2
@cursor:
    lda f:NEXT
    cmp 9
    bne @unlink
    lda f:NEXT+2
    cmp 11
    bne @unlink
    lda 1
    sta f:NEXT
    lda 3
    sta f:NEXT+2
@unlink:
    lda #0
    sta [9]
    sta [9],y
    bra @success
@missing:
    lda 15,s
    cmp #$0d02
    beq @not_found
    lda f:HEAD
    sta [9]
    ldy #2
    lda f:HEAD+2
    sta [9],y
    lda 9
    sta f:HEAD
    lda 11
    sta f:HEAD+2
@success:
    lda #0
    bra @finish
@not_found:
    lda #$0380
    bra @finish
@invalid:
    lda #$0381
@finish:
    finish_call 4

.export new_handle_retry
.import new_handle_impl, compact_mem, purge_payload
.include "handle-registry.inc"
; Retry failed allocations only after a complete failed transaction. Each
; attempt receives its own copy of the original parameters and result area.
new_handle_retry:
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
    stz 9
recovery_try:
    pea 0
    pea 0
    lda 33
    pha
    lda 31
    pha
    lda 29
    pha
    lda 27
    pha
    lda 25
    pha
    lda 23
    pha
    jsl $ff0000+new_handle_impl
    sta 7
    pla
    sta 1
    pla
    sta 3
    lda 7
    jeq recovery_success
    cmp #$0201
    jne recovery_finish
    lda f:ACTIVE
    jne recovery_no_memory
    lda f:$e100cb
    and #$ff
    jne recovery_no_memory
    lda 9
    cmp #6
    jcs recovery_no_memory
    tax
    lda 31
    ldy 33
    jsr reclaim_memory
    inc 9
    jmp recovery_try
recovery_success:
    lda 1
    sta 35,s
    lda 3
    sta 37,s
    lda #0
    bra recovery_finish
recovery_no_memory:
    lda #$0201
recovery_finish:
    finish_call 12

; X=phase, A/Y=requested bytes. Preserve the entire caller context. The
; callback queue is validated before execution and recursion is suppressed.
reclaim_memory:
    php
    sei
    cld
    phb
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #20
    tcs
    tcd
    lda 21,s
    sta 1
    lda 23,s
    sta 3
    lda 25,s
    sta 5
    jeq recovery_callbacks
    cmp #5
    jeq recovery_callbacks
    cmp #1
    jeq recovery_compact
    lda #5
    sec
    sbc 5
    xba
    sta 13                     ; Purge level 3, then 2, then 1.
    first_record 9
recovery_purge:
    lda 9
    ora 11
    jeq recovery_compact
    ldy #MM_ATTRIBUTES
    lda [9],y
    bit #$c002
    jne recovery_next_record
    and #$0300
    cmp 13
    jne recovery_next_record
    jsr purge_payload
recovery_next_record:
    next_record 9
    bra recovery_purge
recovery_compact:
    jsl $ff0000+compact_mem
    jmp recovery_done
recovery_callbacks:
    lda #0
    ldx 5
    beq :+
    inc a
:
    sta 15
    lda #$ffff
    sta 7
    lda f:HEAD
    sta 9
    lda f:HEAD+2
    sta 11
recovery_validate:
    lda 9
    ora 11
    jeq recovery_validated
    jsr check_header
    lda [9]
    pha
    ldy #2
    lda [9],y
    sta 11
    pla
    sta 9
    dec 7
    jne recovery_validate
    jmp oom_corrupt
recovery_validated:
    lda #1
    sta f:ACTIVE
    lda f:HEAD
    sta f:NEXT
    lda f:HEAD+2
    sta f:NEXT+2
    lda #$ffff
    sta 7
recovery_callback:
    lda f:NEXT
    sta 9
    lda f:NEXT+2
    sta 11
    ora 9
    jeq recovery_queue_done
    jsr check_header
    lda [9]
    sta f:NEXT
    ldy #2
    lda [9],y
    sta f:NEXT+2
    lda 9
    clc
    adc #8
    sta 17
    lda 11
    adc #0
    sta 19
    pea 0
    pea 0
    lda 3
    pha
    lda 1
    pha
    lda 15
    pha
    phk
    pea .loword(callback_return-1)
    sep #$20
.a8
    lda 19
    pha
    rep #$20
.a16
    lda 17
    dec a
    pha
    lda #0
    tcd
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
    rtl
callback_return:
    rep #$30
    sei
    cld
    pla
    tax
    pla
    tay
    tsc
    tcd
    cpy 3
    jcc recovery_subtract
    jne recovery_queue_done
    cpx 1
    jcs recovery_queue_done
recovery_subtract:
    txa
    sta 17
    tya
    sta 19
    lda 1
    sec
    sbc 17
    sta 1
    lda 3
    sbc 19
    sta 3
    dec 7
    jne recovery_callback
    jmp oom_corrupt
recovery_queue_done:
    lda #0
    sta f:ACTIVE
recovery_done:
    tsc
    clc
    adc #20
    tcs
    pla
    ply
    plx
    pld
    plb
    plp
    rts
check_header:
    lda 11
    and #$ff00
    bne oom_corrupt
    ldy #4
    lda [9],y
    bne oom_corrupt
    iny
    iny
    lda [9],y
    cmp #$a55a
    bne oom_corrupt
    rts
oom_corrupt:
    pea $0209
    pea 0
    pea 0
    ldx #$1503
    jsl $e10000
    jmp oom_corrupt
