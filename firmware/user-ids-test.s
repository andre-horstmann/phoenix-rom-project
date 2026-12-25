.setcpu "65816"
.macpack longbranch
.export test_user_ids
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
.macro get tag, expected
    pea $5555
    pea tag
    call $2003
    good
    pla
    cmp #expected
    jne failed
.endmacro
.macro fixed_get tag, expected
    pea $5555
    pea tag
    jsl fixed_id_client
    good
    pla
    cmp #expected
    jne failed
.endmacro
.macro release tag
    pea tag
    call $2103
    good
.endmacro
.macro active tag
    pea tag
    call $2203
    good
.endmacro
.macro missing tag
    pea tag
    call $2203
    jcc failed
    cmp #$030b
    jne failed
.endmacro

test_user_ids:
    tsc
    sta id_stack
    ; The ROM-01 fallback shares exactly the same ID pool as public dispatch.
    fixed_get $4a99, $4a01
    get $4b99, $4b02
    release $4a01
    fixed_get $4c00, $4c01
    ; All nonzero types have independent pools; input MAIN is ignored.
    get $1aab, $1a01
    get $1bcd, $1b02
    get $2a00, $2a01
    get $3200, $3201
    get $f900, $f901
    active $1f01
    release $1c01
    missing $1a01
    active $1a02
    get $1e00, $1e01
    release $1c01
    release $1c01             ; Missing IDs and MAIN zero are harmless deletes.
    release $1000
    release $0000
    missing $1000
    pea $5555
    pea $0f12
    call $2003
    jcc failed
    cmp #$0301
    jne failed
    pla
    cmp #$5555               ; An error must not overwrite the result slot.
    jne failed
    ; Resetting the Memory Manager must not reset the independent ID pool.
    call $0102
    good
    active $1b02
    active $3201
    ; Native caller context: D and DB nonzero, IRQ mask retained, stack exact.
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    fixed_get $ab99, $ab01
    cld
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
    tsc
    cmp id_stack
    jne failed
    ; Claim every main number in a previously unused type, across all bits
    ; and bitmap-byte boundaries. Aux variations may not bypass exhaustion.
    sep #$20
.a8
    lda f:$e0c036
    sta id_speed
    ora #$80
    sta f:$e0c036
    rep #$20
.a16
    lda #1
    sta id_counter
@fill:
    pea $5555
    pea $e700
    call $2003
    good
    pla
    and #$ff
    cmp id_counter
    jne failed
    inc id_counter
    lda id_counter
    cmp #$0100
    bcc @fill
    pea $5555
    pea $e800
    jsl fixed_id_client
    jcc failed
    cmp #$030b
    jne failed
    pla
    cmp #$5555
    jne failed
    active $e0ff
    active $e001
    release $e87f
    get $e900, $e97f
    active $ef7f
    release $e97f
    ; A full type E pool does not exhaust type D.
    get $d000, $d001
    ; GS/OS keeps bank-zero language-card RAM visible. Constants must come
    ; from physical bank FF even when the corresponding RAM contains zeros.
    sep #$20
.a8
    lda f:$e0c068
    sta id_state
    lda f:$e0c083
    lda f:$e0c083
    rep #$30
.a16
.i16
    ldx #$1ffe
    lda #0
@clear_lc:
    sta f:$00e000,x
    dex
    dex
    bpl @clear_lc
    get $b000, $b001
    get $b100, $b102
    active $bf02
    release $b001
    get $b900, $b901
    sep #$20
.a8
    lda id_state
    sta f:$e0c068
    rep #$20
.a16
    ; MiscBootInit and full ROM boot begin a new ID lifetime. Repeated
    ; ordinary calls never clear live IDs; the explicit boot calls do.
    call $0103
    good
    missing $1b02
    missing $e001
    missing $d001
    get $3200, $3201
    jsl $fe0000
    good
    missing $3201
    get $3200, $3201
    release $3201
    sep #$20
.a8
    lda id_speed
    sta f:$e0c036
    rep #$20
.a16
    tsc
    cmp id_stack
    jne failed
    rts
id_stack: .word 0
id_counter: .word 0
id_speed: .byte 0

id_state: .byte 0

; Construct the public RAM tool's dispatcher RTL before its fixed ROM fallback.
fixed_id_client:
    phk
    pea @dispatch-1
    jml $fe9d52
@dispatch:
    rtl
