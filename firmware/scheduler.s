.setcpu "65816"
.macpack longbranch
.export init_scheduler, inc_busy_flag, dec_busy_flag
.export sch_boot_init, sch_add_task, sch_flush
BUSY = $e100ff
COUNT = $e11610
ACTIVE = $e11612
QUEUE = $e11614
.segment "TOOLBOX"
.a8
.i8
init_scheduler:
    lda #0
    sta f:BUSY
    ldx #19
@clear:
    sta f:COUNT,x
    dex
    bpl @clear
    rts
.a16
.i16
; Firmware ABI: full native mode, every register and status bit preserved.
inc_busy_flag:
    php
    sei
    pha
    sep #$20
.a8
    lda f:BUSY
    inc a
    sta f:BUSY
    rep #$20
.a16
    pla
    plp
    rtl

dec_busy_flag:
    php
    sei
    cld
    pha
    phx
    phy
    phd
    phb
    tsc
    sec
    sbc #4
    tcs
    tcd
    sep #$20
.a8
    lda f:BUSY
    beq @ready
    dec a
    sta f:BUSY
    bne @done8
@ready:
    lda f:ACTIVE
    bne @done8
    lda #1
    sta f:ACTIVE
    rep #$20
.a16
@next:
    sep #$20
.a8
    lda f:BUSY
    bne @drained8
    rep #$20
.a16
    lda f:COUNT
    beq @drained
    dec a
    sta f:COUNT
    lda f:QUEUE
    sta 1
    lda f:QUEUE+2
    sta 3
    ; Free the slot before the callback, allowing nested SchAddTask/SchFlush.
    ldx #0
@shift:
    lda f:QUEUE+4,x
    sta f:QUEUE,x
    inx
    inx
    cpx #12
    bcc @shift
    ; Tasks run in native 16-bit mode, decimal clear, with IRQs masked.
    ; D/DB are undefined by the task ABI; give them a deterministic zero.
    lda #0
    tcd
    sep #$20
.a8
    pha
    plb
    lda 14,s
    and #$f7
    ora #$04
    pha
    plp
.a16
    sep #$20
.a8
    lda #$ff
    pha
    rep #$20
.a16
    pea .loword(@returned-1)
    sep #$20
.a8
    lda 6,s                  ; Target bank, with three return bytes pushed.
    pha
    rep #$20
.a16
    lda 5,s                  ; Target low word, with four return bytes pushed.
    dec a                    ; RTL increments only PC; bank is kept unchanged.
    pha
    rtl
@returned:
    rep #$30
    sei
    cld
    tsc
    tcd
    bra @next
@drained8:
    rep #$20
.a16
@drained:
    lda #0
    sta f:ACTIVE
    bra @restore
@done8:
    rep #$20
.a16
@restore:
    tsc
    clc
    adc #4
    tcs
    plb
    pld
    ply
    plx
    pla
    plp
    rtl

sch_boot_init:
    php
    sei
    phx
    sep #$30
.a8
.i8
    jsr init_scheduler
    rep #$30
.a16
.i16
    plx
    plp
    lda #0
    clc
    rtl
sch_flush:
    php
    sei
    lda #0
    sta f:COUNT              ; Keep ACTIVE set if called from a running task.
    plp
    lda #0
    clc
    rtl

sch_add_task:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #4
    tcs
    tcd
    lda f:COUNT
    cmp #4
    bcs @full
    asl a
    asl a
    tax
    lda 15,s
    sta f:QUEUE,x
    lda 17,s
    sta f:QUEUE+2,x
    lda f:COUNT
    inc a
    sta f:COUNT
    lda #$00ff
    bra @result
@full:
    lda #0
@result:
    sta 19,s
    lda 12,s
    sta 16,s
    sep #$20
.a8
    lda 14,s
    sta 18,s
    lda 11,s
    and #$fe
    sta 15,s
    rep #$20
.a16
    lda 5,s
    tay
    lda 7,s
    tax
    lda 9,s
    tcd
    tsc
    clc
    adc #14
    tcs
    lda #0
    plp
    rtl
