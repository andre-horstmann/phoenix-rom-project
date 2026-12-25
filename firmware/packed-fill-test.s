; Actual VRAM-equivalent bytes compared with an independent per-pixel oracle.
.setcpu "65816"
.macpack longbranch
.ifdef CROSSING_FILL_TEST
BUFFER = $02fef0
.else
BUFFER = $022000
.endif
.ifdef MASKED_FILL320_TEST
TEST_MODE = 0
TEST_WIDTH = 192
TEST_CLIP_RIGHT = 188
.else
TEST_MODE = $80
TEST_WIDTH = 384
TEST_CLIP_RIGHT = 374
.endif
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
    phk
    plb
    tsc
    sta saved_stack
    pea $6000
    pea TEST_MODE
    pea 160
    pea $4501
    call $0204
    pea 0
    pea $6800
    call $1804
    pea 0
    pea $6800
    call $1b04
    pea 0
    pea location
    call $1d04
    pea 0
    pea bounds
    call $1f04
    pea 0
    pea clipping
    call $2604
.ifdef XOR_FILL_TEST
    pea 2
    call $2e04
.endif
    pea $7000
    pld
    stz case_index
next_case:
    lda case_index
    clc
    adc #1900
    sta f:$000360
    ldx case_index
    lda cases,x
    sta shape+2
    lda cases+2,x
    sta shape+6
    lda cases+4,x
    sta 0
    stz 2
.ifdef XOR_FILL_TEST
    lda cases+6,x
    sta 4
    lda cases+8,x
    sta 6
.endif
.ifdef MASKED_FILL_TEST
    lda cases+6,x
    sta bounds+2
    sta location+10
    clc
    adc #TEST_WIDTH
    sta bounds+6
    sta location+14
    lda cases+6,x
    clc
    adc #2
    sta clipping+2
    lda cases+6,x
    clc
    adc #TEST_CLIP_RIGHT
    sta clipping+6
    pea 0
    pea location
    call $1d04
    pea 0
    pea bounds
    call $1f04
    pea 0
    pea clipping
    call $2604
    ; Moving bitmap coordinates does not move the independent visible region.
    ; Include negative coordinates explicitly in both clipping operands.
    lda f:$00681e
    pha
    lda f:$00681c
    pha
    pea 0
    pea bounds
    call $6c04
    ldx case_index
    lda cases+8,x
    sta 4
    pea 0
    lda cases+10,x
    pha
    call $3204
.endif
    lda #$5aa5
    ldx #958
seed:
    sta f:BUFFER,x
    dex
    dex
    bpl seed
    sta f:BUFFER-2
    sta f:BUFFER+960
.ifdef XOR_FILL_TEST
    pea 0
    lda 4
    pha
    call $3004
    pea 0
    pea shape
    ldx 6
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
.else
    pea 0
    pea shape
    pea 0
.ifdef MASKED_FILL_TEST
    lda 4
    pha
.else
    pea pattern
.endif
    call $5704
.endif
    ldy #0
compare:
    tyx
    lda f:BUFFER,x
    cmp [0],y
    jne failed
    iny
    iny
    cpy #960
    bcc compare
    lda f:BUFFER-2
    cmp #$5aa5
    jne failed
    lda f:BUFFER+960
    cmp #$5aa5
    jne failed
    tsc
    cmp saved_stack
    jne failed
    lda case_index
    clc
.ifdef XOR_FILL_TEST
    adc #10
.else
.ifdef MASKED_FILL_TEST
    adc #12
.else
    adc #6
.endif
.endif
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
shape: .word 0,0,10,TEST_WIDTH
location:
    .word TEST_MODE
    .dword BUFFER
    .word 96
bounds: .word 0,0,10,TEST_WIDTH
clipping: .word 1,2,9,TEST_CLIP_RIGHT
.ifdef XOR_FILL_TEST
.include "xor-fill-fixtures.inc"
.else
.ifdef PHASE_FILL_TEST
.include "phase-fill-fixtures.inc"
.else
.ifdef MASKED_FILL_TEST
.ifdef MASKED_FILL320_TEST
.include "masked-fill320-fixtures.inc"
.else
.include "masked-fill-fixtures.inc"
.endif
.else
.include "packed-fill-fixtures.inc"
.endif
.endif
.endif
