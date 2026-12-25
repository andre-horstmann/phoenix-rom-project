.setcpu "65816"
.macpack longbranch
.export test_boot_tools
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

test_boot_tools:
    stz $0350
    stz $0352
    stz $0354
    stz $0356
    stz $0358
    pea 0
    pea boot_heartbeat
    call $1203
    good
    pea 2
    call $2303
    good
    ; Tick count and stack depth must survive the private boot entry.
    pea 0
    pea 0
    pea 5
    call $1603
    good
    pla
    sta $9c
    pla
    sta $9e
    lda [$9c]
    sta boot_ticks
    ldy #2
    lda [$9c],y
    sta boot_ticks+2
    tsc
    sta boot_stack
    ; Corrupt the old dispatcher and IRQ vector. Direct ROM initialization
    ; must repair these without discarding the task or its enable bit.
    lda #0
    sta f:$e10000
    sta f:$e10010
    ; Native 8-bit caller, nonzero D/DB, decimal mode and carry set.
    lda #$80
    tcd
    sep #$30
.a8
.i8
    lda #3
    pha
    plb
    ldx #$34
    ldy #$56
    lda #$77
    sed
    sec
    jsl $fe0000
    jcs failed
    cmp #0
    jne failed
    cpx #$34
    jne failed
    cpy #$56
    jne failed
    php
    pla
    and #$3c
    cmp #$3c                  ; Native 8-bit M/X, decimal and IRQ mask restored.
    jne failed
    cld
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    rep #$30
.a16
.i16
    tdc
    cmp #$80
    jne failed
    lda #0
    tcd
    lda f:$e10000
    and #$ff
    cmp #$5c
    jne failed
    lda f:$e10010
    and #$ff
    cmp #$5c
    jne failed
    lda f:$e102f4              ; Invalid RTC gets a safe date format.
    and #$ff
    jne failed
    lda f:$e10312              ; Unassigned preference fields stay unused.
    and #$ff
    cmp #$ff
    jne failed
    lda f:$e11036
    cmp #$a55a
    jne failed
    tsc
    cmp boot_stack
    jne failed
    lda [$9c]
    cmp boot_ticks
    jne failed
    ldy #2
    lda [$9c],y
    cmp boot_ticks+2
    jne failed
    lda boot_heartbeat+4
    cmp #1
    jne failed
    pea 0
    call $2903
    good
    pla
    cmp #$40
    jne failed
    cli
@heartbeat:
    bit $0350
    bpl @heartbeat
    sei
    pea 3
    call $2303
    good
    ; Repeated boot initialization preserves the inactive registered task.
    call $0101
    good
    pea 0
    pea boot_heartbeat
    call $1203
    jcc failed
    cmp #$0303
    jne failed
    call $0103
    good
    pea 0
    pea boot_heartbeat
    call $1303
    good
    ; A new allocator session starts with the original first master pointer.
    call $0102
    good
    pea 0
    pea 0
    pea 0
    pea 16
    pea $3101
    pea $8018
    pea 0
    pea 0
    call $0902
    good
    pla
    cmp $80
    jne failed
    pla
    cmp $82
    jne failed
    ; Replace active tables with independently authored RAM tables. The
    ; dispatcher must honor both the FPT pointer and a nonzero WAP.
    lda #custom_tpt
    sta f:$e103c0
    lda #0
    sta f:$e103c2
    lda #custom_wapt
    sta f:$e103c8
    lda #0
    sta f:$e103ca
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    tsc
    sta f:boot_stack
    sed
    call $0101
    good
    tsc
    cmp f:boot_stack
    jne failed
    cld
    sep #$20
.a8
    lda #0
    pha
    plb
    rep #$20
.a16
    lda #0
    tcd
    lda $0352
    cmp #$3456
    jne failed
    lda $0354
    cmp #$0012
    jne failed
    lda $0356
    cmp #$90
    jne failed
    lda $0358
    and #$0800                ; Callee saw decimal clear and caller DB=3.
    jne failed
    lda $0358
    and #$ff
    cmp #3
    jne failed
    ; Direct entry replaces RAM-installed tables with the ROM baseline.
    ldx #$1234
    ldy #$5678
    jsl $fe0000
    good
    cpx #$1234
    jne failed
    cpy #$5678
    jne failed
    lda f:$e103c2
    cmp #$ff
    jne failed
    lda f:$e103c4
    ora f:$e103c6
    ora f:$e103cc
    ora f:$e103ce
    jne failed
    rts

.a8
.i8
boot_heartbeat:
    .dword 0
    .word 1, $a55a
    lda #$80
    sta $0351
    rtl
.a16
.i16
custom_tpt:
    .dword 2, custom_fpt
custom_fpt:
    .dword 2, custom_function-1
custom_wapt:
    .dword 2, $00123456
custom_function:
    sta f:$000352
    tya
    sta f:$000354
    tdc
    sta f:$000356
    sep #$20
.a8
    phb
    pla
    sta f:$000358
    php
    pla
    sta f:$000359
    rep #$20
.a16
    lda #0
    clc
    rtl
boot_stack:
    .word 0

boot_ticks:
    .dword 0
