.setcpu "65816"
.macpack longbranch
.export test_heartbeat
.import failed
.segment "CODE"
.a16
.i16
.macro call selector
    ldx #selector
    jsl $e10000
.endmacro
.macro taskcall selector, task
    pea 0
    pea task
    call selector
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro error value
    jcc failed
    cmp #value
    jne failed
.endmacro
.macro source value
    pea value
    call $2303
    good
.endmacro

test_heartbeat:
    ; Chain a client installed through the public API to the default VBL task.
    pea $0c
    pea 0
    pea vbl_wrapper
    call $1003
    good
    pea 0
    pea 0
    pea $0c
    call $1103
    good
    pla
    cmp #vbl_wrapper
    jne failed
    pla
    jne failed
    ; Invalid vector references return an error and a cleared result.
    pea 0
    pea 0
    pea $ffff
    call $1103
    error $0301
    pla
    jne failed
    pla
    jne failed
    ; GetAddr(tickCount), including a rollover through the low word.
    pea 0
    pea 0
    pea 5
    call $1603
    good
    pla
    sta $90
    pla
    sta $92
    ; The ROM 01 fallback receives the public RAM tool's extra RTL frame.
    pea 0
    pea 0
    pea 5
    jsl public_getaddr
    good
    pla
    cmp $90
    jne failed
    pla
    cmp $92
    jne failed
    pea $ffff
    pea $ffff
    pea $ffff
    jsl public_getaddr
    error $0301
    pla
    jne failed
    pla
    jne failed
    lda #$fffe
    sta [$90]
    ldy #2
    lda #0
    sta [$90],y
    stz $0330
    stz $0332
    stz $0334
    stz $0336
    stz $0338
    stz $033a
    stz $033c
    stz $033e
    stz $0340
    ; Registration errors must leave the chain untouched.
    taskcall $1203, bad_task
    error $0304
    pea 0
    pea 0
    call $1203
    error $0304
    taskcall $1203, once_task
    good
    taskcall $1203, once_task
    error $0303
    taskcall $1203, periodic_task
    good
    lda #0
    sta once_task+6
    taskcall $1203, inactive_task
    error $0305
    lda #$a55a
    sta once_task+6
    taskcall $1203, inactive_task
    good
    lda f:$e100d8
    cmp #once_task
    jne failed
    lda f:$e100da
    jne failed
    lda once_task
    cmp #periodic_task
    jne failed
    lda periodic_task
    cmp #inactive_task
    jne failed
    taskcall $1303, bad_task
    error $0306
    source 8
    source 9
    pea 16
    call $2303
    error $0301
    ; Detect a cyclic link without traversing indefinitely or changing it.
    lda #once_task
    sta once_task
    taskcall $1203, bad_task
    error $0304
    taskcall $1303, inactive_task
    error $0305
    lda #periodic_task
    sta once_task
    ; Verify every documented enable bit, then disable them before real IRQs.
    source 0
    source 2
    source 4
    source 6
    source 10
    source 12
    source 14
    pea 0
    call $2903
    good
    pla
    cmp #$f7
    jne failed
    source 1
    source 3
    source 5
    source 7
    source 11
    source 13
    source 15
    pea 0
    call $2903
    good
    pla
    jne failed
    ; Source updates preserve unrelated hardware bits.
    sep #$20
.a8
    lda #1
    sta f:$00c041
    rep #$20
.a16
    source 2
    sep #$20
.a8
    lda f:$00c041
    cmp #9
    jne failed
    rep #$20
.a16
    ; Callbacks deliberately alter D, DB, X and Y. The interrupted program
    ; must retain its full registers and nonzero direct page.
    lda #$beef
    sta f:$e1102c
    lda #$90
    tcd
    lda #$cafe
    ldx #$1234
    ldy #$5678
    cli
@wait:
    bit $0332
    bpl @wait
    sei
    cmp #$cafe
    jne failed
    cpx #$1234
    jne failed
    cpy #$5678
    jne failed
    tdc
    cmp #$90
    jne failed
    lda f:$e1102c
    cmp #$beef
    jne failed
    lda #0
    tcd
    source 3
    sep #$20
.a8
    lda f:$00c041
    cmp #1
    jne failed
    lda #0
    sta f:$00c041
    rep #$20
.a16
    lda $0330
    cmp #1
    jne failed
    lda $0332
    cmp #$8003
    jne failed
    lda $0338
    cmp #6
    jne failed
    lda [$90]
    cmp #4
    jne failed
    ldy #2
    lda [$90],y
    cmp #1
    jne failed
    ; Remove middle, head and last, then reuse the empty queue.
    taskcall $1303, periodic_task
    good
    lda once_task
    cmp #inactive_task
    jne failed
    taskcall $1303, once_task
    good
    taskcall $1303, inactive_task
    good
    taskcall $1203, self_task
    good
    taskcall $1203, skipped_task
    good
    source 2
    cli
@self:
    lda $0334
    beq @self
    sei
    source 3
    lda $0334
    cmp #1
    jne failed
    lda $0336
    jne failed
    ; ClearHeartBeat from inside a callback cancels the remaining traversal.
    taskcall $1203, clear_task
    good
    taskcall $1203, skipped_task
    good
    source 2
    cli
@clear:
    lda $033a
    beq @clear
    sei
    source 3
    lda $0336
    jne failed
    call $1403
    good
    ; A header spanning banks $03/$04 must invoke code at $04:0004.
    sep #$20
.a8
    ldx #0
@copy_banked:
    lda banked_template,x
    sta f:$03fffc,x
    inx
    cpx #banked_end-banked_template
    bne @copy_banked
    rep #$20
.a16
    pea 3
    pea $fffc
    call $1203
    good
    source 2
    cli
@banked_wait:
    bit $0340
    bpl @banked_wait
    sei
    source 3
    pea 3
    pea $fffc
    call $1303
    good
    ; Exercise the real quarter-second source alongside VBL. Both share
    ; C047, so acknowledging VBL first must not discard the timer event.
    pea $0e
    pea 0
    pea quarter_handler
    call $1003
    good
    source 2
    source 4
    cli
@quarter_wait:
    bit $033c
    bpl @quarter_wait
    sei
    source 5
    source 3
    ; The one-second VGC source has its own acknowledge register and must
    ; not advance the VBL tick count when VBL is disabled.
    lda [$90]
    sta $0094
    pea $15
    pea 0
    pea second_handler
    call $1003
    good
    source 6
    cli
@second_wait:
    bit $033e
    bpl @second_wait
    sei
    source 7
    lda [$90]
    cmp $0094
    jne failed
    ; Simulate TS2 modifying the public list without our private cached count.
    call $1403
    good
    lda f:$e100d8
    ora f:$e100da
    jne failed
    stz $0342
    lda #external_task
    sta f:$e100d8
    lda #0
    sta f:$e100da
    lda #once_task
    sta external_task
    lda #periodic_task
    sta once_task
    lda #once_task
    sta periodic_task       ; A cycle after a noncyclic prefix must terminate.
    taskcall $1303, inactive_task
    error $0305
    stz periodic_task
    lda #$100
    sta periodic_task+2     ; Non-24-bit links are also rejected atomically.
    taskcall $1303, inactive_task
    error $0305
    stz periodic_task+2
    taskcall $1303, once_task
    good
    taskcall $1303, periodic_task
    good
    ; Reinstall only through the public head: VBL must not trust count zero.
    call $1403
    good
    lda #external_task
    sta f:$e100d8
    source 2
    cli
@external:
    lda $0342
    beq @external
    sei
    source 3
    lda $0342
    cmp #1
    jne failed
    lda f:$e100d8
    cmp #external_task
    jne failed
    ; RAM clears the head while the cached count is nonzero.
    lda #0
    sta f:$e100d8
    taskcall $1303, external_task
    error $0306
    taskcall $1203, inactive_task
    good
    taskcall $1303, inactive_task
    good
    lda f:$e100d8
    ora f:$e100da
    jne failed
    call $1403
    good
    ; Restore the public vector saved by the preceding IRQ regression.
    pea $0c
    lda $9a
    pha
    lda $98
    pha
    call $1003
    good
    rts

; Construct the same extra RTL as the dynamic dispatcher for a RAM FPT.
public_getaddr:
    phk
    pea @dispatch_return-1
    jml $fe9909
@dispatch_return:
    rtl

.a8
.i8
external_task:
    .dword 0
    .word 1, $a55a
    inc $0342
    rtl
vbl_wrapper:
    inc $0338
    jml [$0098]
once_task:
    .dword 0
    .word 1, $a55a
    inc $0330
    rtl
inactive_task:
    .dword 0
    .word 0, $a55a
    inc $0331
    rtl
periodic_task:
    .dword 0
    .word 2, $a55a
    rep #$30
.a16
.i16
    lda f:$000332
    inc a
    cmp #3
    bne :+
    ora #$8000
:
    sta f:$000332
    lda #2
    sta f:periodic_task+4
    ; A public query in the IRQ must not replace the foreground tool context.
    pea 0
    pea 0
    call $2503
    good
    pla
    pla
    lda #$6000
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    ldx #$dead
    ldy #$beef
    sep #$30
.i8
    rtl
self_task:
    .dword 0
    .word 1, $a55a
    rep #$30
.a16
.i16
    taskcall $1303, skipped_task
    good
    taskcall $1303, self_task
    good
    inc $0334
    sep #$30
.a8
.i8
    rtl
clear_task:
    .dword 0
    .word 1, $a55a
    rep #$30
.a16
.i16
    call $1403
    good
    inc $033a
    sep #$30
.a8
.i8
    rtl
skipped_task:
    .dword 0
    .word 1, $a55a
    inc $0336
    rtl
bad_task:
    .dword 0
    .word 1, 0
    rtl

.a8
.i8
quarter_handler:
    lda #$80
    sta $033d
    clc
    rtl
second_handler:
    lda #$80
    sta $033f
    clc
    rtl

; Position-independent native callback, copied to $04:0004 by the test.
banked_template:
    .dword 0
    .word 1, $a55a
    lda #$80
    sta f:$000341
    rtl
banked_end:
