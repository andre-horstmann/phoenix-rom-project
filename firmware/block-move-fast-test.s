; Memmove oracle computes every source byte from its original address, so it
; never depends on the implementation's copy direction or chunk boundaries.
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
    lda #$5fff
    tcs
    pea $7000
    pld
    stz 0
next_case:
    lda 0
    clc
    adc #7000
    sta f:$000360
    ldx 0
    lda cases,x
    sta 4
    sta 20
    lda cases+2,x
    sta 6
    lda cases+4,x
    sta 8
    sta 16
    lda cases+6,x
    sta 10
    clc
    adc #3
    sta 18
    lda cases+8,x
    sta 12
    ; Fill and freeze both complete 32-KiB regions, not just the destination.
    ldx #0
@seed:
    stx 40
    txa
    xba
    eor 40
    and #$ff
    sta 42
    xba
    ora 42
    eor #$2322
    sta f:$028000,x
    sta f:$058000,x
    eor #$1111
    sta f:$038000,x
    sta f:$068000,x
    inx
    inx
    bpl @seed
    ldx #0
@seed_low:
    stx 40
    txa
    xba
    eor 40
    and #$ff
    sta 42
    xba
    ora 42
    eor #$0100
    sta f:$008000,x
    eor #$1111
    sta f:$018000,x
    inx
    inx
    cpx #$4000
    bcc @seed_low
    ldx #30
    lda #$a55a
@guard:
    sta f:$030000,x
    sta f:$040000,x
    dex
    dex
    bpl @guard
    lda 6
    sta 26
    asl a
    asl a
    asl a
    asl a
    clc
    adc 26
    sta 26
    stz 24
    lda 12
    beq execute
@oracle:
    lda 20
    and #$7fff
    sta 40
    xba
    eor 40
    eor 26
    and #$ff
    sep #$20
.a8
    sta [16]
    rep #$20
.a16
    inc 20
    inc 16
    inc 24
    lda 24
    cmp 12
    bcc @oracle
execute:
    tsc
    sta 22
    lda 6
    pha
    lda 4
    pha
    lda 10
    pha
    lda 8
    pha
    pea 0
    lda 12
    pha
    call $2b02
    tsc
    cmp 22
    jne failed
    tdc
    cmp #$7000
    jne failed
    ldx #0
@compare:
    lda f:$028000,x
    cmp f:$058000,x
    jne failed
    lda f:$038000,x
    cmp f:$068000,x
    jne failed
    inx
    inx
    bpl @compare
    ldx #0
@verify_low:
    stx 40
    txa
    xba
    eor 40
    and #$ff
    sta 42
    xba
    ora 42
    eor #$0100
    cmp f:$008000,x
    jne failed
    eor #$1111
    cmp f:$018000,x
    jne failed
    inx
    inx
    cpx #$4000
    bcc @verify_low
    ldx #30
@check:
    lda f:$030000,x
    cmp #$a55a
    jne failed
    lda f:$040000,x
    cmp #$a55a
    jne failed
    dex
    dex
    bpl @check
    lda 0
    clc
    adc #10
    sta 0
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
halt: bra halt
.a16
cases:
    .repeat 24,index
        .scope
        .if index < 8
            length = index*2
        .elseif index < 16
            length = (index-8)*32+31
        .else
            length = (index-15)*512
        .endif
        .word $9000,2,$e000,3,length
        .word $f000,2,$f000,3,length
        .word $c000,2,$c001,2,length
        .word $c001,2,$c000,2,length
        .word $f000,2,$f000,2,length
        .word $9000,0,$e000,3,length
        .word $b000,1,$e000,2,length
        .endscope
    .endrepeat
    .repeat 5,index
        .scope
        .if index=0
            length=33
        .elseif index=1
            length=65
        .elseif index=2
            length=513
        .elseif index=3
            length=1023
        .else
            length=4095
        .endif
        .word $9000,2,$e000,3,length
        .word $f000,2,$f000,3,length
        .word $c000,2,$c001,2,length
        .word $c001,2,$c000,2,length
        .word $f000,2,$f000,2,length
        .word $9000,0,$e000,3,length
        .word $b000,1,$e000,2,length
        .endscope
    .endrepeat
cases_end:
