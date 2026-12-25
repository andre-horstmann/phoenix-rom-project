.setcpu "65816"
.macpack longbranch
.export test_busy_flag
.import failed
.segment "CODE"
.a16
.i16
.macro call selector
    ldx #selector
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro enqueue target
    pea 0
    pea 0
    pea target
    call $0907
    good
    pla
    cmp #$ff
    jne failed
.endmacro
.macro flag expected
    lda f:$e100ff
    and #$ff
    cmp #expected
    jne failed
.endmacro
.macro preserve vector, expected
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    lda #$cd
    pha
    rep #$20
.a16
    lda #$55aa
    ldx #$1234
    ldy #$5678
    plp
    jsl vector
    php
    sta f:busy_a
    txa
    sta f:busy_x
    tya
    sta f:busy_y
    tdc
    sta f:busy_d
    sep #$20
.a8
    pla
    sta f:busy_p
    phb
    pla
    sta f:busy_db
    lda #0
    pha
    plb
    rep #$20
.a16
    cld
    sei
    lda #0
    tcd
    lda busy_a
    cmp #$55aa
    jne failed
    lda busy_x
    cmp #$1234
    jne failed
    lda busy_y
    cmp #$5678
    jne failed
    lda busy_d
    cmp #$90
    jne failed
    lda busy_db
    and #$ff
    cmp #3
    jne failed
    lda busy_p
    and #$ff
    cmp #$cd
    jne failed
    tsc
    cmp busy_stack
    jne failed
    flag expected
.endmacro

test_busy_flag:
    lda #1
    sta $0362
    jsl $fe0000
    good
    tsc
    sta busy_stack
    lda f:$e100fe
    sta busy_guard
    lda f:$e10100
    sta busy_guard+2
    sep #$20
.a8
    lda #$a5
    sta f:$e100fe
    lda #$5a
    sta f:$e10100
    rep #$20
.a16
    preserve $e10064, 1
    preserve $e10068, 0
    jsl $e10068              ; No underflow at zero.
    flag 0
    sep #$20
.a8
    lda #$ff
    sta f:$e100ff
    rep #$20
.a16
    jsl $e10064              ; Byte overflow matches ROM 01.
    flag 0
    lda f:$e100fe
    and #$ff
    cmp #$a5
    jne failed
    lda f:$e10100
    and #$ff
    cmp #$5a
    jne failed
    lda #2
    sta $0362
    stz busy_count
    stz busy_mode
    jsl $e10064
    jsl $e10064
    enqueue busy_one
    enqueue busy_two
    enqueue busy_three
    enqueue busy_four
    pea 0
    pea 0
    pea busy_four
    call $0907
    good
    pla
    jne failed              ; Fifth task returns FALSE with no tool error.
    cli
    jsl $e10068
    flag 1
    lda busy_count
    jne failed
    jsl $e10068
    php
    sep #$20
.a8
    pla
    and #4
    jne failed              ; IRQ mask restored after masked callbacks.
    rep #$20
.a16
    sei
    lda busy_count
    cmp #4
    jne failed
    ldx #0
@order:
    txa
    lsr a
    inc a
    cmp busy_log,x
    jne failed
    inx
    inx
    cpx #8
    bcc @order
    flag 0
    ; Even at zero, SchAddTask defers execution until a DECBUSYFLG call.
    enqueue busy_four
    lda busy_count
    cmp #4
    jne failed
    jsl $e10068
    lda busy_count
    cmp #5
    jne failed
    lda #3
    sta $0362
    stz busy_count
    lda #1
    sta busy_mode
    enqueue busy_one
    enqueue busy_two
    jsl $e10064
    jsl $e10068
    lda busy_count
    cmp #3
    jne failed
    lda busy_log
    cmp #1
    jne failed
    lda busy_log+2
    cmp #2
    jne failed
    lda busy_log+4
    cmp #3
    jne failed
    tdc
    jne failed
    sep #$20
.a8
    phb
    pla
    jne failed
    rep #$20
.a16
    flag 0
    lda f:$e11612
    jne failed              ; No lingering scheduler-drain state.
    lda #4
    sta $0362
    stz busy_count
    lda #2
    sta busy_mode
    enqueue busy_one
    enqueue busy_two
    jsl $e10064
    jsl $e10068
    lda busy_count
    cmp #1
    jne failed              ; SchFlush inside task 1 discards task 2.
    stz busy_mode
    enqueue busy_two
    call $0a07
    good
    jsl $e10068
    lda busy_count
    cmp #1
    jne failed
    ; SchBootInit resets both a pending queue and the public busy byte.
    enqueue busy_two
    jsl $e10064
    call $0107
    good
    flag 0
    jsl $e10068
    lda busy_count
    cmp #1
    jne failed
    tsc
    cmp busy_stack
    jne failed
    ; Restore public guard bytes, then reset all firmware state.
    sep #$20
.a8
    lda busy_guard
    sta f:$e100fe
    lda busy_guard+2
    sta f:$e10100
    rep #$20
.a16
    jsl $fe0000
    good
    rts

busy_one:
    lda #1
    jsr busy_record
    lda f:busy_mode
    cmp #2
    beq @flush
    cmp #1
    bne @done
    jsl $e10064
    enqueue busy_three
    jsl $e10068
    lda f:busy_count
    cmp #1
    jne failed              ; Nested decrement must not recursively drain.
    lda #$60
    tcd
    sep #$20
.a8
    lda #2
    pha
    plb
    rep #$20
.a16
    sed                     ; Drain restores its own context after the task.
@done:
    rtl
@flush:
    call $0a07
    rtl
busy_two:
    lda #2
    jsr busy_record
    rtl
busy_three:
    lda #3
    jsr busy_record
    rtl
busy_four:
    lda #4
    jsr busy_record
    rtl
busy_record:
    sta f:busy_value
    flag 0
    php
    sep #$20
.a8
    pla
    and #$34
    cmp #4                  ; Native 16-bit M/X and IRQs masked.
    jne failed
    rep #$20
.a16
    lda f:busy_count
    asl a
    tax
    lda f:busy_value
    sta f:busy_log,x
    lda f:busy_count
    inc a
    sta f:busy_count
    rts
busy_stack: .word 0
busy_guard: .dword 0
busy_a: .word 0
busy_x: .word 0
busy_y: .word 0
busy_d: .word 0
busy_p: .word 0
busy_db: .word 0
busy_count: .word 0
busy_mode: .word 0
busy_value: .word 0
busy_log: .res 16, 0
