; Independent full-tail oracle for >64 records per bank, odd overlapping moves,
; pinned barriers, disposal holes and catalog-page transitions.
.setcpu "65816"
.macpack longbranch
.ifdef NATIVE_COMPACT_STACK
TEST_STACK = $bfff
TEST_DP = $bd00
.else
.ifdef OVERLAP_COMPACT_STACK
TEST_STACK = $5fff
TEST_DP = $5e00
.else
TEST_STACK = $5fff
TEST_DP = $7000
.endif
.endif
.ifdef WIDE_COMPACT_TEST
FIRST_SIZE=241
SIZE_STEP=272
SIZE_LIMIT=1057
PER_BANK=12
TOTAL_HANDLES=24
.else
FIRST_SIZE=17
SIZE_STEP=8
SIZE_LIMIT=41
PER_BANK=96
TOTAL_HANDLES=192
.endif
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
    lda #TEST_STACK
    tcs
    pea TEST_DP
    pld
    tsc
    sta 24
    call $0102
    ; Establish dynamic master storage before reserving banks 3/4 for the
    ; independent data oracle. Internal master pages stay in another bank.
    lda #256
    sta 36
@warm:
    pea 0
    pea 0
    pea 0
    pea 0
    pea $6100
    pea 0
    pea 0
    pea 0
    call $0902
    pla
    pla
    dec 36
    bne @warm
    pea $6100
    call $1102
    stz 0
    stz 2
    stz 8
    stz 10
    stz 28
    lda #3
    sta 4
    lda #FIRST_SIZE
    sta 6
allocate:
    lda 0
    clc
    adc #5000
    sta f:$000360
    lda #9
    ldy 8
    cpy #5
    bne :+
    ora #$8000
:
    sta 30
    pea 0
    pea 0
    pea 0
    lda 6
    pha
    pea $6101
    lda 30
    pha
    lda 4
    pha
    pea 0
    call $0902
    pla
    sta 12
    pla
    sta 14
    ldx 28
    lda 12
    sta records,x
    lda 14
    sta records+2,x
    lda [12]
    sta records+4,x
    sta 16
    lda 6
    sta records+6,x
    lda 30
    sta records+8,x
    lda 10
    sta records+10,x           ; Zero marks a hole to dispose after allocation.
    lda 4
    sta 18
    ldy #0
    sep #$20
.a8
@fill:
    tya
    eor 0
    sta [16],y
    iny
    cpy 6
    bcc @fill
    rep #$20
.a16
    lda 6
    clc
    adc #SIZE_STEP
    cmp #SIZE_LIMIT
    bcc :+
    lda #FIRST_SIZE
:
    sta 6
    inc 8
    lda 8
    cmp #11
    bcc :+
    stz 8
:
    inc 10
    lda 10
    cmp #5
    bcc :+
    stz 10
:
    inc 2
    lda 2
    cmp #PER_BANK
    bcc :+
    stz 2
    inc 4
:
    lda 28
    clc
    adc #14
    sta 28
    inc 0
    lda 0
    cmp #TOTAL_HANDLES
    jcc allocate
    stz 28
@dispose:
    ldx 28
    lda records+10,x
    bne @next
    lda records+2,x
    pha
    lda records,x
    pha
    call $1002
@next:
    lda 28
    clc
    adc #14
    sta 28
    cmp #records_end-records
    bcc @dispose
    ; Freeze the entire affected tails, including padding and old hole data.
    ldx #$1ffe
@freeze:
    lda f:$03e000,x
    sta f:$052000,x
    lda f:$04e000,x
    sta f:$062000,x
    dex
    dex
    bpl @freeze
    stz 0
    stz 2
    stz 20
    stz 28
    lda #5
    sta 18
oracle:
    ldx 28
    lda records+10,x
    jeq oracle_next
    lda records+6,x
    sta 6
    lda records+8,x
    bit #$8000
    bne @pinned
    lda 20
    sec
    sbc 6
    and #$fff0
    bra @expected
@pinned:
    lda records+4,x
@expected:
    sta records+12,x
    sta 20
    sec
    sbc #$c000
    sta 16
    ldy #0
    sep #$20
.a8
@paint:
    tya
    eor 0
    sta [16],y
    iny
    cpy 6
    bcc @paint
    rep #$20
.a16
oracle_next:
    inc 2
    lda 2
    cmp #PER_BANK
    bcc :+
    stz 2
    stz 20
    inc 18
:
    lda 28
    clc
    adc #14
    sta 28
    inc 0
    lda 0
    cmp #TOTAL_HANDLES
    jcc oracle
    stz 32
compact:
    call $1f02
    tsc
    cmp 24
    jne failed
    tdc
    cmp #TEST_DP
    jne failed
    lda f:$e100ff
    and #$ff
    jne failed
    stz 2
    stz 28
    lda #3
    sta 4
verify:
    ldx 28
    lda records+10,x
    beq @next
    lda records,x
    sta 12
    lda records+2,x
    sta 14
    lda [12]
    cmp records+12,x
    jne failed
    ldy #2
    lda [12],y
    cmp 4
    jne failed
@next:
    inc 2
    lda 2
    cmp #PER_BANK
    bcc :+
    stz 2
    inc 4
:
    lda 28
    clc
    adc #14
    sta 28
    cmp #records_end-records
    bcc verify
    ldx #$1ffe
@bytes:
    lda f:$03e000,x
    cmp f:$052000,x
    jne failed
    lda f:$04e000,x
    cmp f:$062000,x
    jne failed
    dex
    dex
    bpl @bytes
    inc 32
    lda 32
    cmp #2
    jcc compact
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
records: .res TOTAL_HANDLES*14,0
records_end:
