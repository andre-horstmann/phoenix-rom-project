; Public APIs, deterministic offscreen data, terminal injection into the probe.
.setcpu "65816"
.macpack longbranch
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
.endmacro
start:
    rep #$30
    sei
    cld
    pea 2
    pea $1000
    call $1804
    pea 2
    pea destination
    call $1d04
    pea 2
    pea bounds
    call $1f04
    ; Fix the public GrafPort background directly so every ROM starts with
    ; identical pixels independently of its solid-pattern adapter support.
    ldx #30
    lda #0
@background:
    sta f:$021020,x
    dex
    dex
    bpl @background
    ldx #2046
    lda #$ffff
@source:
    sta f:$024000,x
    dex
    dex
    bpl @source
    ldx #2046
    lda #0
@destination:
    sta f:$022000,x
    dex
    dex
    bpl @destination
    pea 0
    pea 0
    call $6704
    pla
    sta f:$020720
    pla
    sta f:$020722
    pea 0
    pea 0
    call $6704
    pla
    sta f:$020724
    pla
    sta f:$020726
    lda f:$020722
    pha
    lda f:$020720
    pha
    pea 2
    pea bounds
    call $6c04
    lda f:$020726
    pha
    lda f:$020724
    pha
    pea 2
    pea inset
    call $6c04
    sep #$20
.a8
    lda #1
    sta f:$0204fe
    rep #$20
.a16
    lda #4
    sta f:$020700
@copy:
    pea 2
    pea source
    pea 2
    pea bounds
    pea 0
    pea 0
    pea 0
    call $d604
    lda f:$020700
    dec a
    sta f:$020700
    bne @copy
    ldx #2046
@verify_copy:
    lda f:$022000,x
    cmp #$ffff
    jne failed_pixels
    dex
    dex
    bpl @verify_copy
    sep #$20
.a8
    lda #2
    sta f:$0204fe
    rep #$20
.a16
    lda f:$0204fa
    and #$ff
    bne @skip_scroll
    lda #4
    sta f:$020700
@scroll:
    pea 2
    pea bounds
    pea 0
    pea 1
    pea 0
    pea 0
    call $7e04
    lda f:$020700
    dec a
    sta f:$020700
    bne @scroll
@skip_scroll:
    sep #$20
.a8
    lda #3
    sta f:$0204fe
    rep #$20
.a16
    lda #16
    sta f:$020700
@sect:
    lda f:$020722
    pha
    lda f:$020720
    pha
    lda f:$020726
    pha
    lda f:$020724
    pha
    lda f:$020722
    pha
    lda f:$020720
    pha
    call $7104
    lda f:$020700
    dec a
    sta f:$020700
    bne @sect
    sep #$20
.a8
    lda #4
    sta f:$0204fe
    lda #$a5
    sta f:$0204ff
halt: bra halt
.a16
failed_pixels:
    lda #$ffff
failed:
    sta f:$0204fc
    sep #$20
.a8
    lda #$ff
    sta f:$0204ff
    bra halt
.a16
destination:
    .word $80
    .dword $022000
    .word 32,0,0,64,128
source:
    .word $80
    .dword $024000
    .word 32,0,0,64,128
bounds: .word 0,0,64,128
inset: .word 8,8,56,120
