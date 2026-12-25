; System 6 QDStartUp flag $0100 preserves an already visible SHR screen.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    tsc
    sta saved_stack
    stz case_index
next_case:
    lda case_index
    clc
    adc #1800
    sta f:$000360
    tax
    ldx case_index
    lda cases,x
    sta master
    lda cases+2,x
    sta video
    lda #$5aa5
    ldx #$7ffe
seed:
    sta f:$e12000,x
    dex
    dex
    bpl seed
    sep #$20
.a8
    lda video
    sta f:$e0c029
    rep #$20
.a16
    pea $6000
    lda master
    pha
    pea 160
    pea $4501
    call $0204
    pea 0
    call $1704
    pla
    cmp master
    jne failed
    lda master
    bit #$0100
    beq cleared
    lda video
    bit #$80
    beq cleared
    ; Retain pixels and unused bytes. SCBs and palettes initialize even when
    ; a live no-clear handoff changes from 640 to 320 or stays in 640 mode.
    ldx #$7ffe
preserved:
    cpx #$7e00
    bcs @next
    cpx #$7d00
    bcc @pixel
    cpx #$7dc8
    bcc @next
@pixel:
    lda f:$e12000,x
    cmp #$5aa5
    jne failed
@next:
    dex
    dex
    bpl preserved
    bra configured
cleared:
    ; If SHR was off, even the no-clear flag must perform normal startup.
    ldx #$7cfe
pixels:
    lda f:$e12000,x
    jne failed
    dex
    dex
    bpl pixels
configured:
    lda master
    and #$ff
    sta expected
    xba
    ora expected
    sta expected
    ldx #198
scbs:
    lda f:$e19d00,x
    cmp expected
    jne failed
    dex
    dex
    bpl scbs
    ldx #510
palette:
    txa
    and #31
    tay
    lda master
    bit #$80
    beq palette320
    lda colors640,y
    bra color
palette320:
    lda colors320,y
color:
    cmp f:$e19e00,x
    jne failed
    dex
    dex
    bpl palette
check_video:
    lda f:$e0c029
    and #$ff
    sta expected
    lda video
    ora #$80
    cmp expected
    jne failed
    call $0304
    tsc
    cmp saved_stack
    jne failed
    lda case_index
    clc
    adc #4
    sta case_index
    cmp #cases_end-cases
    jcc next_case
    sep #$20
.a8
    lda #$a5
    sta f:$000300
passed: bra passed
.a16
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
stopped: bra stopped
.a16
saved_stack: .word 0
case_index: .word 0
master: .word 0
video: .word 0
expected: .word 0
cases:
    .word $0180,$a1             ; Screen preservation with a live display.
    .word $c180,$a1             ; Additional System 6 master flags retained.
    .word $0100,$81             ; Pixel preservation also supports mode changes to 320.
    .word $0180,$21             ; Inactive SHR still initializes in 640 mode.
    .word $0100,$01             ; Inactive SHR still initializes in 320 mode.
    .word $0080,$a1             ; Ordinary startup still clears a live display.
    .word $0000,$01
cases_end:
colors320:
    .word $000,$777,$841,$72c,$00f,$080,$f70,$d00
    .word $fa9,$ff0,$0e0,$4df,$daf,$78f,$ccc,$fff
colors640:
    .word $000,$f00,$0f0,$fff,$000,$00f,$ff0,$fff
    .word $000,$f00,$0f0,$fff,$000,$00f,$ff0,$fff
