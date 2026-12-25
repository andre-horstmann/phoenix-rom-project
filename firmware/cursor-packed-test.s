; Public cursor calls, complete SHR pixel and restoration checks.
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
    pea $7000
    pld
    pea 0
    pea 0
    pea 0
    pea 32000
    pea $3101
    pea $8018
    pea 0
    pea 0
    call $0902
    pla
    sta 0
    pla
    sta 2
    lda [0]
    sta 4
    ldy #2
    lda [0],y
    sta 6
    lda #$ffff
    sta 8
    stz 10
cursor_case:
    lda 10
    clc
    adc #4000
    sta f:$000360
    ldx 10
    lda cases,x
    cmp 8
    beq @mode_ready
    pha
    lda 8
    cmp #$ffff
    beq :+
    call $0304
:
    pla
    sta 8
    pea $6000
    pha
    pea $00a0
    pea $4501
    call $0204
@mode_ready:
    ldx #31998
@clear:
    txa
    tay
    lda #$5a5a
    sta f:$e12000,x
    sta [4],y
    dex
    dex
    bpl @clear
    pea 0
    pea cursor
    call $8e04
    ldx 10
    lda cases+2,x
    sta f:$e11010
    lda cases+4,x
    sta f:$e11012
    lda cases+6,x
    sta 12
    lda (12)
    sta 14
    ldy #2
@patch:
    lda 14
    beq @show
    lda (12),y
    tax
    iny
    iny
    lda (12),y
    phy
    txy
    sep #$20
.a8
    sta [4],y
    rep #$20
.a16
    ply
    iny
    iny
    dec 14
    bra @patch
@show:
    call $9104
    ldx #31998
@verify:
    txa
    tay
    lda f:$e12000,x
    cmp [4],y
    jne failed
    dex
    dex
    bpl @verify
    call $9004
    ldx #31998
    lda #$5a5a
@restored:
    cmp f:$e12000,x
    jne failed
    dex
    dex
    bpl @restored
    lda 10
    clc
    adc #8
    sta 10
    cmp #cases_end-cases
    jcc cursor_case
    jsr test_shifted_drawing
    call $0304
    lda 2
    pha
    lda 0
    pha
    call $1002
    lda #$a5
    sta f:$000300
halt: bra halt
failed:
    sta f:$000362
    lda #$ff
    sta f:$000300
    bra halt
.include "cursor-packed-fixtures.inc"

; Draw both outside and beneath a live cursor in three coordinate systems.
; Hiding afterwards must leave the exact screen produced without a cursor.
test_shifted_drawing:
    call $0304
    stz 18
@origin:
    stz 16
    ldx 18
    lda shift_origins,x
    sta shift_loc+8
    clc
    adc #200
    sta shift_loc+12
    lda shift_loc+8
    clc
    adc #20
    sta shift_near
    inc a
    sta shift_near+4
    lda shift_loc+8
    clc
    adc #40
    sta shift_far
    inc a
    sta shift_far+4
    lda shift_origins+2,x
    sta shift_loc+10
    clc
    adc #640
    sta shift_loc+14
    lda shift_loc+10
    clc
    adc #20
    sta shift_near+2
    clc
    adc #4
    sta shift_near+6
    lda shift_loc+10
    clc
    adc #100
    sta shift_far+2
    clc
    adc #4
    sta shift_far+6
@pass:
    lda 18
    clc
    adc 16
    clc
    adc #9000
    sta f:$000360
    pea $6000
    pea $80
    pea $a0
    pea $4501
    call $0204
    pea 0
    pea shift_loc
    call $1d04
    pea 0
    pea shift_loc+8
    call $1f04
    pea 0
    call $3704
    pea 0
    pea shift_cursor
    call $8e04
    lda #20
    sta f:$e11010
    sta f:$e11012
    ldx #31998
    lda #$5a5a
@clear:
    sta f:$e12000,x
    dex
    dex
    bpl @clear
    lda 16
    beq :+
    call $9104
:
    pea 0
    pea shift_far
    call $5404
    pea 0
    pea shift_near
    call $5404
    lda 16
    beq @save
    call $9004
    ldy #31998
@compare:
    tyx
    lda f:$e12000,x
    cmp [4],y
    jne failed
    dey
    dey
    bpl @compare
    lda 18
    clc
    adc #4
    cmp #12
    beq @done
    sta 18
    call $0304
    jmp @origin
@save:
    ldy #31998
@copy:
    tyx
    lda f:$e12000,x
    sta [4],y
    dey
    dey
    bpl @copy
    inc 16
    call $0304
    jmp @pass
@done:
    rts
shift_origins: .word 0,0,$fffc,$fff4,3,12
shift_loc: .word $80
    .dword $e12000
    .word 160,0,0,200,640
shift_near: .res 8
shift_far: .res 8
shift_cursor: .word 2,2,$0fff,$f000,$0fff,$f000,0,0
