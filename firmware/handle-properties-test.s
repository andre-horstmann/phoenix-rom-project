.setcpu "65816"
.macpack longbranch
.export test_handle_properties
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
.macro alloc size, attrs, address
    pea 0
    pea 0
    pea 0
    pea size
    pea $3101
    pea attrs
    pea 4
    pea address
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
.endmacro
.macro handle
    lda $c2
    pha
    lda $c0
    pha
.endmacro
.macro property selector
    handle
    call selector
    good
.endmacro
.macro at location
    lda [$c0]
    cmp #location
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
.endmacro
.macro empty_error
    pea 0
    pea 0
    handle
    call $1902
    jcc failed
    cmp #$0204
    jne failed
.endmacro

test_handle_properties:
    tsc
    sta property_stack
    call $0102
    good
    alloc $10, $0009, 0
    lda $c0
    sta property_hole
    alloc $100, $8009, 0
    at $fef0
    lda #$a55a
    sta f:$04fef0
    lda #$beef
    sta f:$04ffee
    ; A foreign direct/data bank must survive the metadata operation.
    handle
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    call $2202
    good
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
    property $2002
    property $2002
    pea $e1
    lda property_hole
    pha
    call $1002
    good
    call $1f02
    good
    at $fef0                   ; Locked block cannot fill the adjacent hole.
    empty_error
    at $fef0
    property $2202
    property $2202
    call $1f02
    good
    at $ff00
    lda f:$04ff00
    cmp #$a55a
    jne failed
    lda f:$04fffe
    cmp #$beef
    jne failed
    ; A lock protects the data pointer again, including failed growth.
    property $2002
    pea 1
    pea 0
    handle
    call $1902
    jcc failed
    cmp #$0204
    jne failed
    at $ff00
    property $2202
    pea 0
    pea 0
    handle
    call $1902
    good
    property $2002
    property $2202             ; Valid zero-size handles can change lock state.
    property $1002
    handle
    call $2002
    jcc failed
    cmp #$0206
    jne failed
    pea 0
    pea 0
    call $2202
    jcc failed
    cmp #$0206
    jne failed
    ; Unlock does not remove the fixed/exact-address attributes.
    alloc $20, $c013, $6000
    property $2202
    call $1f02
    good
    at $6000
    empty_error
    at $6000
    property $1002
    tsc
    cmp property_stack
    jne failed
    call $0102
    good
    rts
property_stack: .word 0
property_hole: .word 0
