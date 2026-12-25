.setcpu "65816"
.macpack longbranch
.export test_find_handle
.import failed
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
.macro alloc size, high, bank
    pea 0
    pea 0
    pea high
    pea size
    pea $3a01
    pea $0009
    pea bank
    pea 0
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
.endmacro
.macro query address, bank, expected
    pea 0
    pea 0
    pea bank
    pea address
    call $1a02
    good
    pla
    .if expected
        cmp $c0
        jne failed
    .else
        jne failed
    .endif
    pla
    .if expected
        cmp $c2
        jne failed
    .else
        jne failed
    .endif
.endmacro

test_find_handle:
    tsc
    sta find_stack
    ; Cold boot publishes an absent descriptor; warm tool boot retains it.
    lda #$1234
    sta f:$e11643
    lda #$5678
    sta f:$e11646
    jsl $fe0000
    good
    lda f:$e11643
    cmp #$1234
    jne failed
    lda f:$e11646
    cmp #$5678
    jne failed
    lda #0
    sta f:$e11643
    sta f:$e11646
    alloc $100, 0, 4
    query $ff00, 4, 1
    query $ff01, 4, 1
    query $ffff, 4, 1
    query $feff, 4, 0
    query $ff00, 5, 0
    query $0000, 5, 0
    ; Moving growth retains the master; only the new payload resolves.
    pea 0
    pea $200
    lda $c2
    pha
    lda $c0
    pha
    call $1902
    good
    query $ff00, 4, 0
    pea 0
    pea 0
    ldy #2
    lda [$c0],y
    pha
    lda [$c0]
    pha
    call $1a02
    good
    pla
    cmp $c0
    jne failed
    pla
    cmp $c2
    jne failed
    pea 0
    pea 0
    lda $c2
    pha
    lda $c0
    pha
    call $1902
    good
    query $fd00, 4, 0
    lda $c2
    pha
    lda $c0
    pha
    call $1002
    good
    query $fd00, 4, 0
    alloc 0, 1, 5
    query $0000, 5, 1
    query $ffff, 5, 1
    ; Exercise the second master pool beyond private firmware state.
    lda #17
    sta find_count
@pool:
    alloc $10, 0, 4
    dec find_count
    bne @pool
    lda $c0
    cmp #$1700
    jcc failed
    pea 0
    pea 0
    pea 4
    lda [$c0]
    pha
    call $1a02
    good
    pla
    cmp $c0
    jne failed
    pla
    cmp $c2
    jne failed
    ; Execute MMStartUp in an allocation with an exact AUX/MAIN owner ID.
    call $0102
    good
    alloc $100, 0, 4
    lda [$c0]
    sta $c4
    ldy #2
    lda [$c0],y
    sta $c6
    pea 0
    pea owner_thunk
    lda $c2
    pha
    lda $c0
    pha
    pea 0
    pea owner_thunk_end-owner_thunk
    call $2802
    good
    phk
    per @owner_return-1
    jml [$00c4]
@owner_return:
    good
    lda find_owner
    cmp #$3a01
    jne failed
    ; Unallocated caller, nonzero D/DB: error without stack damage.
    pea 0
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    call $0202
    jcc failed
    cmp #$0207
    jne failed
    tdc
    cmp #$240
    jne failed
    sep #$20
.a8
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    rep #$20
.a16
    lda #0
    tcd
    pla
    jne failed
    tsc
    cmp find_stack
    jne failed
    call $0102
    good
    rts
owner_thunk:
    pea 0
    call $0202
    php
    pha
    lda 4,s
    sta f:find_owner
    pla
    plp
    tax
    pla
    txa
    rtl
owner_thunk_end:
find_stack: .word 0
find_count: .word 0
find_owner: .word 0
