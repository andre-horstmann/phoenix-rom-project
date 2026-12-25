; Synthetic API-only benchmark, injected into a disposable observation run.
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
    ; Initialize the public GrafPort fields directly so the before/after
    ; baseline also has a correct offscreen port despite its missing setters.
    ldx #14
@loc:
    lda f:$020000+locinfo,x
    sta f:$021000,x
    dex
    dex
    bpl @loc
    ldx #6
@rect:
    lda f:$020000+bounds,x
    sta f:$021010,x
    dex
    dex
    bpl @rect
    pea 2
    pea $1000
    call $1b04
    lda #$ffff
    ldx #510
@clear_pixels:
    sta f:$022000,x
    dex
    dex
    bpl @clear_pixels
    call $9004
    call $3604
    sep #$20
.a8
    lda #1
    sta f:$0204fe
    rep #$20
.a16
    lda #16
    sta f:$020700
@fill:
    pea 2
    pea bounds
    call $5404
    lda f:$020700
    dec a
    sta f:$020700
    bne @fill
    sep #$20
.a8
    lda #2
    sta f:$0204fe
    rep #$20
.a16
    lda #64
    sta f:$020700
@line:
    pea 0
    pea 8
    call $3a04
    pea 63
    pea 8
    call $3c04
    lda f:$020700
    dec a
    sta f:$020700
    bne @line
    sep #$20
.a8
    lda #3
    sta f:$0204fe
    rep #$20
.a16
    call $9104
    lda #100
    sta f:$020700
@event:
    pea 0
    pea 0
    pea 2
    pea $0720
    call $0b06
    pla
    lda f:$020700
    dec a
    sta f:$020700
    bne @event
    sep #$20
.a8
    lda #4
    sta f:$0204fe
    lda #$a5
    sta f:$0204ff
halt: bra halt
.a16
failed:
    sta f:$0204fc
    sep #$20
.a8
    lda #$ff
    sta f:$0204ff
    bra halt
.a16
locinfo:
    .word $80
    .dword $022000
    .word 16,0,0,32,64
bounds: .word 0,0,32,64
