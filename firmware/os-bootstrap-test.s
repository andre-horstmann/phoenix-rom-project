.setcpu "65816"
.macpack longbranch
.export test_os_bootstrap, emu_a, emu_x, emu_y, emu_p, emu_db, emu_d, emu_event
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
.macro alloc owner, address, handle
    pea 0
    pea 0
    pea 0
    pea $40
    pea owner
    pea $4013
    pea 5
    pea address
    call $0902
    good
    pla
    sta handle
    pla
    sta handle+2
.endmacro
.macro dispose handle
    lda handle+2
    pha
    lda handle
    pha
    call $1002
.endmacro
.macro all owner
    pea owner
    call $1102
.endmacro

test_os_bootstrap:
    lda #1
    sta $0364
    jsl $fe0000
    good
    tsc
    sta compat_stack
    pea 0
    pea $12
    pea 0
    pea compat_fpt
    call $0a01
    good
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    pea 0
    pea 0
    pea $21
    pea $4321
    pea $beef
    call $0212
    good
    pla
    cmp #$cafe
    jne failed
    pla
    cmp #$34
    jne failed
    tdc
    cmp #$90
    jne failed
    sep #$20
.a8
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    rep #$20
.a16
    lda #0
    tcd
    pea $1234
    call $0312
    jcc failed
    cmp #$55aa
    jne failed
    tsc
    cmp compat_stack
    jne failed
    lda #2
    sta $0364
    jsl $fe0000
    good
    alloc $3101, $1000, h_one
    alloc $3201, $1040, h_two
    alloc $3102, $1080, h_three
    lda #$dead
    sta f:$051000
    lda #$beef
    sta f:$051040
    all $3101
    good
    dispose h_one
    good                    ; ROM 01 permits re-disposal of a known freed slot.
    lda f:$051000
    cmp #$dead
    jne failed
    lda f:$e11004
    sta compat_high
    alloc $3301, $1000, h_new
    lda h_new
    cmp h_one
    jne failed
    lda f:$e11004
    cmp compat_high          ; Reuse must not shrink the high-water mark.
    jne failed
    alloc $3103, $10c0, h_extra
    lda h_extra
    cmp #$1160
    jne failed
    lda f:$051040
    cmp #$beef
    jne failed
    all $3001
    good                    ; AUX zero frees both $3201 and $3301.
    lda h_two
    sta $b0
    lda h_two+2
    sta $b2
    lda [$b0]
    jne failed
    lda h_three
    sta $b0
    lda h_three+2
    sta $b2
    lda [$b0]
    cmp #$1080
    jne failed
    dispose h_three
    good
    dispose h_three
    good
    pea $e1
    pea $1200
    call $1002
    jcc failed
    cmp #$0206
    jne failed
    all 0
    jcc failed
    cmp #$0207
    jne failed
    lda #3
    sta $0364
    ; FWEntry returns four words, in Y/X/A/P order on the stack.
    pea 0
    pea 0
    pea 0
    pea 0
    pea $ab12
    pea $cd34
    pea $ef56
    pea $fe1f
    call $2403
    good
    pla
    cmp #1
    jne failed
    pla
    jne failed
    pla
    cmp #$7f
    jne failed
    pla
    and #$3dff              ; Ignore IDROUTINE's undefined NZV status bits.
    cmp #$0400
    jne failed
    tsc
    cmp compat_stack
    jne failed
    lda #4
    sta $0364
    jsl $fe0000
    good
    stz emu_event
    stz $0368
    pea $0c
    pea 0
    pea compat_vbl
    call $1003
    good
    pea 2
    call $2303
    good
    tsc
    sta emu_stack
    lda #$01a0
    tcs
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    lda #$0300
    tcd
    ldx #$34
    ldy #$56
    lda #$a55a
    sec
    xce
.a8
.i8
    sed
    sec
    cli
@wait_emu_irq:
    bit $68                  ; D=$0300: poll bank-zero flag without touching A/DB.
    bpl @wait_emu_irq
    php
    sta f:emu_a
    xba
    sta f:emu_a+1
    xba
    txa
    sta f:emu_x
    tya
    sta f:emu_y
    pla
    sta f:emu_p
    phb
    pla
    sta f:emu_db
    sei
    cld
    clc
    xce
    rep #$30
.a16
.i16
    tdc
    sta f:emu_d
    lda #0
    tcd
    lda f:emu_stack
    tcs
    sep #$20
.a8
    lda #0
    pha
    plb
    rep #$20
.a16
    lda #41
    sta $0364
    lda emu_a
    cmp #$a55a
    jne failed
    lda #42
    sta $0364
    lda emu_x
    and #$ff
    cmp #$34
    jne failed
    lda #43
    sta $0364
    lda emu_y
    and #$ff
    cmp #$56
    jne failed
    lda #44
    sta $0364
    lda emu_d
    cmp #$300
    jne failed
    lda #45
    sta $0364
    lda emu_db
    and #$ff
    cmp #3
    jne failed
    lda #46
    sta $0364
    lda emu_p
    and #$0d
    cmp #9
    jne failed
    lda #47
    sta $0364
    lda emu_event
    and #$ff
    cmp #$80
    jne failed
    lda #48
    sta $0364
    tsc
    cmp compat_stack
    jne failed
    jsl $fe0000
    good
    rts

compat_fpt: .dword 4, compat_boot-1, compat_parameters-1, compat_error-1
compat_boot:
    lda #0
    clc
    rtl
compat_parameters:
    cpx #$0212
    jne failed
    lda 3,s                 ; Dispatcher return bank.
    and #$ff
    cmp #$ff
    jne failed
    lda 7,s
    cmp #$beef
    jne failed
    lda 9,s
    cmp #$4321
    jne failed
    lda 11,s
    cmp #$21
    jne failed
    ; Nested private ROM service must preserve this public RAM-tool frame.
    pea 0
    pea $f900
    call $2003
    good
    pla
    cmp #$f901
    jne failed
    pea $f901
    call $2103
    good
    lda #$cafe
    sta 13,s
    lda #$34
    sta 15,s
    ; Strip six input bytes while retaining both RTL addresses.
    sep #$20
.a8
    lda 6,s
    sta 12,s
    rep #$20
.a16
    lda 4,s
    sta 10,s
    sep #$20
.a8
    lda 3,s
    sta 9,s
    rep #$20
.a16
    lda 1,s
    sta 7,s
    tsc
    clc
    adc #6
    tcs
    lda #0
    clc
    rtl
compat_error:
    lda 7,s
    cmp #$1234
    jne failed
    sep #$20
.a8
    lda 6,s
    sta 8,s
    rep #$20
.a16
    lda 4,s
    sta 6,s
    sep #$20
.a8
    lda 3,s
    sta 5,s
    rep #$20
.a16
    lda 1,s
    sta 3,s
    tsc
    clc
    adc #2
    tcs
    lda #$55aa
    sec
    rtl
.a8
.i8
compat_vbl:
    lda #$80
    sta f:emu_event
    sta f:$000368
    ldx #$23
    ldy #$67
    clc
    rtl
.a16
.i16
compat_stack: .word 0
compat_high: .word 0
h_one: .dword 0
h_two: .dword 0
h_three: .dword 0
h_new: .dword 0
h_extra: .dword 0
emu_stack: .word 0
emu_event: .word 0
emu_a: .word 0
emu_x: .word 0
emu_y: .word 0
emu_p: .word 0
emu_db: .word 0
emu_d: .word 0
