.setcpu "65816"
.macpack longbranch
.export test_fixed_handles
.import failed
.segment "CODE"
.a16
.i16
.macro call selector
    ldx #selector
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro reserve size_lo, size_hi, attrs, address, bank
    pea 0
    pea 0
    pea size_hi
    pea size_lo
    pea $3101
    pea attrs
    pea bank
    pea address
    call $0902
.endmacro
.macro take
    good
    pla
    sta $c0
    pla
    sta $c2
.endmacro
.macro at address, bank
    lda [$c0]
    cmp #address
    jne failed
    ldy #2
    lda [$c0],y
    cmp #bank
    jne failed
.endmacro
.macro error code
    jcc failed
    cmp #code
    jne failed
    pla
    jne failed
    pla
    jne failed
.endmacro

test_fixed_handles:
    tsc
    sta mm_stack
    call $0102
    good
    lda #$a55a
    sta f:$006800
    lda #$5aa5
    sta f:$0081fe
    lda #$cafe
    sta f:$0067fe
    lda #$beef
    sta f:$008200
    reserve $1a00, 0, $4013, $6800, 0 ; 1: actual bootstrap reservation
    take
    at $6800, 0
    lda f:$006800
    cmp #$a55a
    jne failed
    lda f:$0081fe
    cmp #$5aa5
    jne failed
    lda f:$0067fe
    cmp #$cafe
    jne failed
    lda f:$008200
    cmp #$beef
    jne failed
    reserve $1a00, 0, $4013, $6800, 0
    error $0201
    reserve $20, 0, $4013, $67f0, 0
    error $0201
    reserve $20, 0, $4013, $81f0, 0
    error $0201
    reserve $1c00, 0, $4013, $6700, 0
    error $0201
    reserve $100, 0, $4013, $6700, 0 ; 2: adjacent before
    take
    at $6700, 0
    reserve $100, 0, $4013, $8200, 0 ; 3: adjacent after
    take
    at $8200, 0
    reserve $10, 0, $4013, $fff0, 5 ; 4: end exactly at the bank boundary
    take
    at $fff0, 5
    reserve 8, 0, $4013, $fff8, 5
    error $0201
    reserve $20, 0, $4013, $fff0, 5
    error $0201
    lda #$1122
    sta f:$060000
    lda #$3344
    sta f:$06fffe
    reserve 0, 1, $8019, 0, 6       ; 5: full 64 KiB bank, fixed-bank only
    take
    at 0, 6
    lda $c0
    sta mm_whole
    lda $c2
    sta mm_whole+2
    lda f:$060000
    cmp #$1122
    jne failed
    lda f:$06fffe
    cmp #$3344
    jne failed
    reserve 16, 0, $4013, $2000, 6
    error $0201
    reserve 16, 0, $4011, 0, 6
    error $0201
    reserve $21, 0, $4013, $2013, 5 ; 6: exact byte address, unaligned
    take
    at $2013, 5
    reserve 16, 0, $4017, $2111, 5
    error $0208
    reserve $100, 0, $c015, $beef, 5 ; 7: page-aligned fixed bank; low hint ignored
    take
    lda [$c0]
    and #$ff
    jne failed
    ldy #2
    lda [$c0],y
    cmp #5
    jne failed
    ; Ordinary placement must skip a fixed interval inserted just below it.
    reserve $100, 0, $8018, 0, 0    ; 8
    take
    lda [$c0]
    sec
    sbc #$100
    sta mm_gap
    ldy #2
    lda [$c0],y
    sta mm_gap+2
    pea 0
    pea 0
    pea 0
    pea $100
    pea $3101
    pea $4013
    lda mm_gap+2
    pha
    lda mm_gap
    pha
    call $0902                     ; 9
    take
    reserve $100, 0, $8018, 0, 0    ; 10
    take
    ldy #2
    lda [$c0],y
    cmp mm_gap+2
    jne failed
    lda [$c0]
    clc
    adc #$100
    jcs failed
    cmp mm_gap
    bcc :+
    jne failed
:
    reserve $100, 0, $401b, $3000, 0
    error $0201                    ; no-special constraint
    reserve 16, 0, $4013, 0, 0
    error $0201
    reserve 16, 0, $4013, $1400, $e1
    error $0201                    ; firmware metadata
    reserve 16, 0, $4013, $c000, 0
    error $0201                    ; I/O
    reserve 16, 0, $4013, $2000, $fe
    error $0201                    ; ROM
    reserve 16, 0, $4013, $2000, $80
    error $0201                    ; uninstalled/non-RAM
    reserve 16, 0, $4013, $2000, $0100
    error $0208                    ; non-24-bit location
    reserve 1, 1, $4013, 0, 5
    error $0201                    ; current manager is bank-local
    reserve 16, 0, $4013, $6800, $e0
    error $0201                    ; conservative shadow-alias protection
    reserve $100, 0, $4013, $4000, $e1 ; 11
    take
    at $4000, $e1
    reserve $100, 0, $4013, $4000, 1
    error $0201
    ; A short PtrToHand copy must accept a full-bank handle's 32-bit capacity.
    pea 0
    pea mm_pattern
    lda mm_whole+2
    pha
    lda mm_whole
    pha
    pea 0
    pea 16
    call $2802
    good
    ldx #14
@copy_check:
    lda f:$060000,x
    cmp mm_pattern,x
    jne failed
    dex
    dex
    bpl @copy_check
    ; Fixed allocation with nonzero caller D/DB and exact stack restoration.
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    reserve 16, 0, $4013, $5000, 7 ; 12
    good
    pla
    sta f:mm_context
    pla
    sta f:mm_context+2
    tdc
    cmp #$90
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
    lda mm_context
    sta $c0
    lda mm_context+2
    sta $c2
    at $5000, 7
    tsc
    cmp mm_stack
    jne failed
    ; All prior failures must leave record capacity intact (80 total records).
    lda #$6000
    sta mm_fill
@fill:
    pea 0
    pea 0
    pea 0
    pea 16
    pea $3101
    pea $4013
    pea 7
    lda mm_fill
    pha
    call $0902
    take
    lda mm_fill
    clc
    adc #16
    sta mm_fill
    cmp #$6440
    bcc @fill
    sep #$20
.a8
    lda #1
    sta f:$e100cb
    rep #$20
.a16
    reserve 16, 0, $4013, $6440, 7
    error $0201
    sep #$20
.a8
    lda #0
    sta f:$e100cb
    rep #$20
.a16
    pea $e1
    pea $1200
    call $1002
    jcc failed
    cmp #$0206
    jne failed
    pea $e1
    pea $1fe0
    call $1002
    good
    reserve 16, 0, $4013, $6440, 7
    take
    lda $c0
    cmp #$1fe0
    jne failed
    reserve 16, 0, $4013, $6450, 7
    take
    lda $c2
    cmp #$e1
    jeq failed                ; The 81st handle comes from a protected Fast-RAM page.
    lda f:$e11330
    cmp #1
    jne failed
    call $0102
    good
    tsc
    cmp mm_stack
    jne failed
    rts
mm_stack: .word 0
mm_gap: .dword 0
mm_whole: .dword 0
mm_context: .dword 0
mm_fill: .word 0
mm_pattern: .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
