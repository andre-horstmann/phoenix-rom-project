; Deterministic drawing workloads, independent of game RNG/tick-based delays.
; Inject after Finder has booted, using PHOENIX_GSOS_RENDER_BENCHMARK.
; Probe phase 1 = 64 shifted 52x48 packed copies; phase 2 = 16 card outlines.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
.endmacro
start:
    phk
    plb
    rep #$30
    sei
    cld
    ; The probe starts on a shallow stack. Give these nested drawing calls
    ; the same ordinary application headroom with both ROMs.
    lda #$5fff
    tcs
    pea 2
    pea port
    call $1804
    pea 2
    pea loc
    call $1d04
    pea 2
    pea bounds
    call $1f04
    call $9004
    lda #0
    ldx #2046
@initial_clear:
    sta f:$022000,x
    dex
    dex
    bpl @initial_clear
    ldx #2046
@source:
    txa
    eor #$a56c
    sta f:$025000,x
    dex
    dex
    bpl @source
    lda #1
    sta f:$0204fe
    lda #64
    sta iterations
@copy:
    pea 2
    pea source
    pea 2
    pea area
    pea 3
    pea 0
    pea 0
    call $d604
    dec iterations
    bne @copy
    ; Save a checksum of every copied row before drawing the card outlines.
    lda #0
    ldx #2046
@checksum:
    clc
    adc f:$022000,x
    rol a
    adc #1
    dex
    dex
    bpl @checksum
    sta f:$0204fc
    lda #2
    sta f:$0204fe
    lda #16
    sta iterations
@card:
    pea 2
    pea area
    pea 10
    pea 10
    call $5d04
    dec iterations
    bne @card
    lda #3
    sta f:$0204fe
    lda #0
    ldx #2046
@clear:
    sta f:$022000,x
    dex
    dex
    bpl @clear
    sep #$20
.a8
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
iterations: .word 0
loc: .word 0
    .dword $022000
    .word 32
bounds: .word 0,0,64,64
source: .word 0
    .dword $025000
    .word 32,0,0,64,64
area: .word 0,0,48,52
port: .res 170,0
