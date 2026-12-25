; Overlapping PPToPort compared with independently authored source/shift bytes.
; Includes odd pointers, ordinary RAM at $C000, and a 64-KiB crossing fallback.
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
    phk
    plb
    pea $6000
    pea $80
    pea 160
    pea $4501
    call $0204
    pea 0
    pea $6800
    call $1804
    pea 0
    pea $6800
    call $1b04
    pea $7000
    pld
    stz case_index
@case:
    lda case_index
    clc
    adc #2200
    sta f:$000360
    ldx case_index
    lda cases,x
    sta location
    lda cases+2,x
    sta location+2
    sta 8
    lda cases+4,x
    sta location+4
    sta 10
    lda #64
    ldy #$80
    cpy location
    beq :+
    lda #32
:
    sta bounds+6
    sta source_rect+6
    pea 0
    pea location
    call $1d04
    pea 0
    pea bounds
    call $1f04
    pea 0
    pea bounds
    call $2604
    ldy #0
@seed:
    lda initial,y
    sta [8],y
    iny
    iny
    cpy #80
    bcc @seed
    tsc
    sta saved_stack
    pea 0
    pea location
    pea 0
    pea source_rect
    pea 0
    pea 1
    pea 0
    call $d604
    tsc
    cmp saved_stack
    jne failed
    ldy #0
@compare:
    lda [8],y
    cmp expected,y
    jne failed
    iny
    iny
    cpy #80
    bcc @compare
    lda case_index
    clc
    adc #6
    sta case_index
    cmp #cases_end-cases
    jcc @case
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
case_index: .word 0
saved_stack: .word 0
location: .word $80
    .dword $022000
    .word 16
bounds: .word 0,0,5,64
source_rect: .word 0,0,4,64
initial:
    .repeat 80, index
        .byte (index*73+27)&$ff
    .endrepeat
expected:
    .repeat 80, index
        .if index < 16
            .byte (index*73+27)&$ff
        .else
            .byte ((index-16)*73+27)&$ff
        .endif
    .endrepeat
cases:
    .word $80,$2000,2
    .word $80,$0ff1,2
    .word $80,$bff0,3
    .word $80,$fff0,2
    .word $80,$2000,7
    .word $00,$2000,2
    .word $00,$0ff1,2
    .word $00,$bff0,3
    .word $00,$fff0,2
    .word $00,$2000,7
cases_end:
