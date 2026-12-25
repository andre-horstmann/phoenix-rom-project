.setcpu "65816"
.macpack longbranch
.export test_compact_memory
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
.macro alloc count, attrs
    pea 0
    pea 0
    pea 0
    pea count
    pea $3101
    pea attrs
    pea 4
    pea 0
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
.endmacro
.macro push_handle
    lda $c2
    pha
    lda $c0
    pha
.endmacro
.macro resize count
    pea 0
    pea count
    push_handle
    call $1902
.endmacro
.macro pointer address
    lda [$c0]
    cmp #address
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
.endmacro

test_compact_memory:
    tsc
    sta compact_stack
    lda #1
    sta f:$000366
    ; Read both RTC pages and every reference, retaining the border nibble.
    lda f:$e0c034
    and #15
    sta compact_border
    pea 2
    pea $7f80
    call $0a03
    good
    ldy #0
@battery:
    tya
    and #$ff
    eor #$5a
    sta compact_value
    tyx
    lda f:$027f80,x
    and #$ff
    cmp compact_value
    jne failed
    phy
    pea 0
    tya
    pha
    call $0c03
    good
    pla
    cmp compact_value
    jne failed
    ply
    iny
    cpy #256
    bcc @battery
    lda f:$e0c034
    and #15
    cmp compact_border
    jne failed
    lda #2
    sta f:$000366
    call $0102
    good
    ; A sixteen-byte hole forces an overlapping upward move.
    lda #3
    sta f:$000366
    alloc $10, $0009
    lda $c0
    sta compact_hole
    alloc $100, $0009
    pointer $fef0
    ldy #0
@fill:
    tya
    eor #$a55a
    tyx
    sta f:$04fef0,x
    iny
    iny
    cpy #$100
    bcc @fill
    pea $e1
    lda compact_hole
    pha
    call $1002
    good
    lda #4
    sta f:$000366
    sep #$20
.a8
    lda #1
    sta f:$e100cb
    rep #$20
.a16
    call $1f02
    good
    pointer $fef0
    sep #$20
.a8
    lda #0
    sta f:$e100cb
    rep #$20
.a16
    lda #5
    sta f:$000366
    ldy #$3210
    call $1f02
    good
    cpy #0                    ; Dispatcher supplies the WAP high word.
    jne failed
    pointer $ff00
    lda #51
    sta f:$000366
    ldy #0
@copied:
    tya
    eor #$a55a
    tyx
    cmp f:$04ff00,x
    jne failed
    iny
    iny
    cpy #$100
    bcc @copied
    lda f:$e100ff
    and #$ff
    jne failed
    lda #6
    sta f:$000366
    resize $80
    good
    pointer $ff00
    resize $100
    good
    pointer $ff00
    ; Growing this topmost block requires relocation; its master stays fixed.
    lda #7
    sta f:$000366
    resize $200
    good
    lda [$c0]
    cmp #$ff00
    jeq failed
    sta $c4
    lda #4
    sta $c6
    ldy #0
@resized:
    tya
    eor #$a55a
    cmp [$c4],y
    jne failed
    iny
    iny
    cpy #$100
    bcc @resized
    lda #8
    sta f:$000366
    resize 0
    good
    lda [$c0]
    jne failed
    ldy #2
    lda [$c0],y
    jne failed
    lda $c0
    sta compact_empty
    lda #9
    sta f:$000366
    resize $10
    good
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    resize 0
    good
    alloc $10, $8009
    lda $c0
    cmp compact_empty
    jeq failed
    lda [$c0]
    sta compact_address
    lda #10
    sta f:$000366
    resize $ffff
    jcc failed
    cmp #$0204
    jne failed
    lda [$c0]
    cmp compact_address
    jne failed
    call $1f02
    good
    lda [$c0]
    cmp compact_address
    jne failed
    lda #11
    sta f:$000366
    ; Page-aligned movable blocks remain aligned in their specified bank.
    alloc $31, $000d
    call $1f02
    good
    lda [$c0]
    and #$ff
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    ; Whole-bank allocations and exact-address reservations stay pinned.
    pea 0
    pea 0
    pea 1
    pea 0
    pea $3101
    pea $0019
    pea 5
    pea 0
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    lda #$cafe
    sta f:$050000
    lda #$beef
    sta f:$05fffe
    call $1f02
    good
    lda [$c0]
    jne failed
    ldy #2
    lda [$c0],y
    cmp #5
    jne failed
    lda f:$050000
    cmp #$cafe
    jne failed
    lda f:$05fffe
    cmp #$beef
    jne failed
    pea 0
    pea 0
    pea 0
    pea $20
    pea $3101
    pea $4013
    pea 4
    pea $6000
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    call $1f02
    good
    pointer $6000
    ; Oversized requests leave the original master and payload untouched.
    pea 2
    pea 0
    push_handle
    call $1902
    jcc failed
    cmp #$0201
    jne failed
    pointer $6000
    ; Invalid handle, no stack damage or mutation of other allocations.
    pea 0
    pea 16
    pea 0
    pea 0
    call $1902
    jcc failed
    cmp #$0206
    jne failed
    tsc
    cmp compact_stack
    jne failed
    call $0102
    good
    rts
compact_stack: .word 0
compact_hole: .word 0
compact_empty: .word 0
compact_address: .word 0
compact_border: .word 0
compact_value: .word 0
