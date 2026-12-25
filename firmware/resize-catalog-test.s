; Ordinary in-place growth must terminate after all populated catalog pages.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro handle off
    lda off+2
    pha
    lda off
    pha
.endmacro
.macro allocate size,address,owner
    pea 0
    pea 0
    pea 0
    pea size
    pea owner
    pea $c003
    pea 2
    pea address
    call $0902
.endmacro
.macro grow size
    pea 0
    pea size
    handle 0
    call $1902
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
    call $0102
    good
    stz 6
@masters:
    pea 0
    pea 0
    pea 0
    pea 0
    pea $4501
    pea 0
    pea 0
    pea 0
    call $0902
    good
    pla
    pla
    inc 6
    lda 6
    cmp #600
    bcc @masters
    lda #11000
    sta f:$000360
    allocate 16,$1000,$4601
    good
    pla
    sta 0
    pla
    sta 2
    ldx #14
@seed:
    txa
    eor #$5a5a
    sta f:$021000,x
    dex
    dex
    bpl @seed
    grow 64
    good
    jsr size64
    pea 0
    pea 0
    pea 2
    pea $103f
    call $1a02
    good
    pla
    cmp 0
    jne failed
    pla
    cmp 2
    jne failed
    pea $ffff
    pea $ffff
    pea 2
    pea $1040
    call $1a02
    good
    pla
    jne failed
    pla
    jne failed
    allocate 16,$1030,$4701
    jcc failed
    cmp #$0201
    jne failed
    pla
    jne failed
    pla
    jne failed
    allocate 16,$1040,$4701
    good
    pla
    sta 4
    pla
    sta 6
    grow 80
    jcc failed
    cmp #$0204
    jne failed
    jsr size64
    handle 4
    call $1002
    good
    grow 80
    good
    ldx #14
@verify:
    txa
    eor #$5a5a
    cmp f:$021000,x
    jne failed
    dex
    dex
    bpl @verify
    lda #$a5
    sta f:$000300
halt: bra halt
failed:
    sta f:$000362
    lda #$ff
    sta f:$000300
    bra halt
size64:
    pea $ffff
    pea $ffff
    handle 0
    call $1802
    good
    pla
    cmp #64
    jne failed
    pla
    jne failed
    rts
