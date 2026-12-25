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
    pea $7000
    pld
    tsc
    sta saved_s
    lda #5000
    sta f:$000360
    lda f:$e1002d
    sta saved_vector
    lda f:$e1002f
    and #$ff
    sta saved_vector+2
    pea 0
    call $0608
    pla
    jne failed
    pea $6100
    call $0208
    pea 0
    call $0608
    pla
    cmp #$ffff
    jne failed
    pea 0
    pea 0
    call $0b08
    pla
    sta table
    pla
    sta table+2
    ora table
    jeq failed
    ; Raw RAM transfers include a block ending exactly at the DOC boundary.
    pea 0
    pea raw_data
    pea $fe00
    pea 512
    call $0908
    pea 0
    pea readback
    pea $fe00
    pea 512
    call $0a08
    ldx #510
@ram:
    lda raw_data,x
    cmp readback,x
    jne failed
    dex
    dex
    bpl @ram
    pea 0
    pea raw_data
    pea $ffff
    pea 2
    ldx #$0908
    jsl $e10000
    jcc failed
    cmp #$0811
    jne failed
    ; Muted, zero-valued PCM tests exercise the transfer/IRQ protocol only.
    pea 1
    pea 0
    pea block
    call $0e08
    pea 0
    call $1008
    pla
    cmp #1
    jne failed
    pea 0
    pea 0
    call $1108
    pla
    cmp #$0100
    jne failed
    ; A rejected replacement must leave the running generator untouched.
    pea 1
    pea 0
    pea invalid_block
    ldx #$0e08
    jsl $e10000
    jcc failed
    cmp #$0811
    jne failed
    lda f:$006112
    cmp #block
    jne failed
    cli
    stz attempts
@wait:
    pea 0
    pea 0
    call $1408
    pla
    bne @done
    inc attempts
    lda attempts
    cmp #$7000
    jcc @wait
    jmp failed
@done:
    sei
    lda #5001
    sta f:$000360
    ; Five pages, spread across an initial block and a chained block.
    lda f:$006116
    cmp #silence+512
    jne failed
    lda f:$006118
    jne failed
    lda f:$00611a
    jne failed
    lda block+4
    cmp #3
    jne failed
    lda next_block+4
    cmp #2
    jne failed
    pea 0
    pea 0
    call $1108
    pla
    cmp #$8100
    jne failed
    pea 1
    call $0f08
    pea 0
    call $1008
    pla
    jne failed
    call $0308
    lda f:$e1002d
    cmp saved_vector
    jne failed
    lda f:$e1002f
    and #$ff
    cmp saved_vector+2
    jne failed
    pea 0
    call $0608
    pla
    jne failed
    tsc
    cmp saved_s
    jne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@stop: bra @stop
.a16
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$5a
    sta f:$000300
@halt: bra @halt
.a16
saved_s: .word 0
saved_vector: .dword 0
table: .dword 0
attempts: .word 0
block:
    .dword silence
    .word 3,0,0,0
    .dword next_block
    .word 0
next_block:
    .dword silence
    .word 2,0,$1000,1
    .dword 0
    .word 0
invalid_block:
    .dword silence
    .word 1,0,$ff00,0
    .dword 0
    .word 0
raw_data:
    .repeat 512,n
        .byte (n*73+17)&255
    .endrepeat
readback: .res 512,0
silence: .res 768,0
