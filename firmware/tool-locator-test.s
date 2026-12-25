.setcpu "65816"
.macpack longbranch
.export test_tool_locator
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
.macro install kind, number, table
    pea kind
    pea number
    pea 0
    pea table
    call $0a01
.endmacro
.macro wap kind, number, low, high
    pea kind
    pea number
    pea high
    pea low
    call $0d01
.endmacro
.macro getwap kind, number, low, high
    pea $ffff
    pea $ffff
    pea kind
    pea number
    call $0c01
    good
    pla
    cmp #low
    jne failed
    pla
    cmp #high
    jne failed
.endmacro
.macro emptywap kind, number
    getwap kind, number, 0, 0
.endmacro
.macro root pointer, address
    lda f:address
    sta pointer
    lda f:address+2
    sta pointer+2
.endmacro

test_tool_locator:
    lda #1
    sta f:$000360
    jsl $fe0000
    good
    tsc
    sta tl_stack
    getwap 0, 2, 0, 0
    emptywap 0, 0
    emptywap 0, $100
    emptywap 0, $0c
    emptywap $8000, 2
    stz tl_boots
    stz tl_calls
    stz tl_patch+8
    stz tl_patch+10
    root $a0, $e103c0
    lda $a0
    sta tl_rom
    lda $a2
    sta tl_rom+2
    ; Preserve a pre-existing WAP while expanding both system tables.
    lda #$3456
    sta f:$e1128c
    lda #$0012
    sta f:$e1128e
    lda #$90
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    ldy #$5678
    install 0, $11, tl_first
    good
    cpx #$0a01
    jne failed
    cpy #0                    ; Dispatcher supplies this set's WAP high word.
    jne failed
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
    lda #2
    sta f:$000360
    lda tl_boots
    cmp #1
    jne failed
    lda tl_calls
    cmp #1                 ; BootInit called function 2 through the new TPT.
    jne failed
    lda tl_seen_d
    cmp #$90
    jne failed
    lda tl_seen_db
    and #$ff
    cmp #3
    jne failed
    lda tl_seen_wap
    ora tl_seen_wap+2
    jne failed
    lda tl_seen_x
    cmp #$0111
    jne failed
    lda tl_function_x
    cmp #$0211
    jne failed
    lda #3
    sta f:$000360
    root $a0, $e103c0
    root $a4, $e103c8
    lda [$a0]
    cmp #$12
    jne failed
    lda [$a4]
    jne failed
    lda $a0
    clc
    adc #$400
    cmp $a4
    jne failed
    lda $a2
    cmp $a6
    jne failed
    cmp #$ff
    jeq failed
    ldy #$44
    lda [$a0],y
    cmp #tl_first
    jne failed
    ldy #$0c
    lda [$a4],y
    cmp #$3456
    jne failed
    iny
    iny
    lda [$a4],y
    cmp #$0012
    jne failed
    lda #4
    sta f:$000360
    ; Existing ROM TPT remains unchanged.
    lda tl_rom
    sta $a8
    lda tl_rom+2
    sta $aa
    lda [$a8]
    cmp #15
    jne failed
    lda #5
    sta f:$000360
    ; SetWAP publishes opaque 32-bit values without allocating or growing.
    wap 1, $11, $cdef, $89ab
    good
    getwap 0, $11, $cdef, $89ab
    getwap 1, $11, $cdef, $89ab
    ; Full 32-bit WAP and caller D/DB survive the query.
    pea 0
    pea 0
    pea 0
    pea $11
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
    call $0c01
    good
    cpx #$0c01
    jne failed
    cpy #0
    jne failed
    pla
    cmp #$cdef
    jne failed
    pla
    cmp #$89ab
    jne failed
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
    cld
    lda #0
    tcd
    root $a4, $e103c8
    ldy #$44
    lda [$a4],y
    cmp #$cdef
    jne failed
    iny
    iny
    lda [$a4],y
    cmp #$89ab
    jne failed
    wap 0, $11, 0, 0
    good
    getwap 0, $11, 0, 0
    emptywap 0, $12
    ldy #$44
    lda [$a4],y
    iny
    iny
    ora [$a4],y
    jne failed
    wap 0, 0, $1234, $5678
    jcc failed
    cmp #1
    jne failed
    wap 0, $100, $1234, $5678
    jcc failed
    cmp #1
    jne failed
    wap 0, $12, $1234, $5678  ; Beyond the current logical TPT extent.
    jcc failed
    cmp #1
    jne failed
    wap $8000, $11, $1234, $5678 ; No user TPT installed yet.
    jcc failed
    cmp #1
    jne failed
    ; Patch function 3, inherit the zero function-2 slot in the caller's FPT.
    ldy #$44
    lda #$4567
    sta [$a4],y
    iny
    iny
    lda #$0023
    sta [$a4],y
    lda f:$e11004
    sta tl_next
    install 1, $11, tl_patch
    good
    lda f:$e11004
    cmp tl_next            ; Patching reuses the table pair, without allocation.
    jne failed
    lda tl_patch+8
    cmp #.loword(tl_function-1)
    jne failed
    lda tl_patch+10
    jne failed
    lda tl_boots
    cmp #2
    jne failed
    lda tl_seen_wap
    cmp #$4567
    jne failed
    lda tl_seen_wap+2
    cmp #$0023
    jne failed
    call $0311
    good
    lda tl_calls
    cmp #$102
    jne failed
    lda #6
    sta f:$000360
    ; Grow the logical count through the last legal slot; backing stays put.
    install 0, $ff, tl_other
    good
    lda f:$e11004
    cmp tl_next
    jne failed
    root $a8, $e103c0
    lda $a8
    cmp $a0
    jne failed
    lda [$a8]
    cmp #$100
    jne failed
    lda [$a4]
    jne failed
    ldy #$80
    lda [$a8],y
    ora [$a4],y
    jne failed
    lda #7
    sta f:$000360
    ; User roots expand independently, with a separate pair and BootInit.
    install $8000, $ff, tl_other
    good
    root $a8, $e103c4
    root $ac, $e103cc
    lda [$a8]
    cmp #$100
    jne failed
    lda [$ac]
    jne failed
    ldy #$3fc
    lda [$a8],y
    cmp #tl_other
    jne failed
    wap $8001, $ff, $7654, $fedc
    good
    getwap $8000, $ff, $7654, $fedc
    getwap $8001, $ff, $7654, $fedc
    emptywap 0, $20
    emptywap $8000, $11
    root $ac, $e103cc
    ldy #$3fc
    lda [$ac],y
    cmp #$7654
    jne failed
    iny
    iny
    lda [$ac],y
    cmp #$fedc
    jne failed
    ; An empty slot inside a grown table cannot acquire a work area.
    wap 0, $20, $1234, $5678
    jcc failed
    cmp #1
    jne failed
    root $a4, $e103c8
    ldy #$80
    lda [$a4],y
    iny
    iny
    ora [$a4],y
    jne failed
    lda #8
    sta f:$000360
    ; BootInit's error is ignored by ROM 01; SetTSPtr still reports success.
    install 0, $12, tl_bad_boot
    good
    lda #9
    sta f:$000360
    ; A zero-count table disconnects the set and must not call BootInit.
    lda tl_boots
    sta tl_before
    install 0, $11, tl_empty
    good
    lda tl_boots
    cmp tl_before
    jne failed
    getwap 0, $11, $4567, $0023 ; The registered empty FPT retains its WAP.
    lda #10
    sta f:$000360
    ; Invalid tool numbers are rejected defensively, preserving both roots.
    install 0, 0, tl_first
    jcc failed
    cmp #1
    jne failed
    install 0, $100, tl_first
    jcc failed
    cmp #1
    jne failed
    lda f:$e103c0
    cmp $a0
    jne failed
    lda #11
    sta f:$000360
    ; Allocation failure must not publish half a pair or consume another slot.
    ; Start with fresh tables, then fill all 80 records with tiny handles.
    jsl $fe0000
    good
    lda #80
    sta tl_before
@fill:
    pea 0
    pea 0
    pea 0
    pea 16
    pea $3101
    pea $4013
    pea 7
    lda tl_before
    asl a
    asl a
    asl a
    asl a
    clc
    adc #$5000
    pha
    call $0902
    good
    pla
    pla
    dec tl_before
    bne @fill
    root $a0, $e103c0
    root $a4, $e103c8
    sep #$20
.a8
    lda #1
    sta f:$e100cb
    rep #$20
.a16
    install 0, $11, tl_first
    jcc failed
    cmp #$0201
    jne failed
    lda f:$e103c0
    cmp $a0
    jne failed
    lda f:$e103c8
    cmp $a4
    jne failed
    lda f:$e11040
    ora f:$e11042
    jne failed
    lda f:$e11004
    cmp #$2000
    jne failed
    sep #$20
.a8
    lda #0
    sta f:$e100cb
    rep #$20
.a16
    lda #12
    sta f:$000360
    tsc
    cmp tl_stack
    jne failed
    jsl $fe0000
    good
    rts

; All FPT values are addresses minus one, unlike their TPT pointers.
tl_first: .dword 4, tl_boot-1, tl_function-1, tl_function-1
tl_patch: .dword 4, tl_boot-1, 0, tl_replacement-1
tl_other: .dword 2, tl_simple_boot-1
tl_bad_boot: .dword 2, tl_error_boot-1
tl_empty: .dword 0

tl_boot:
    sta f:tl_seen_wap
    tya
    sta f:tl_seen_wap+2
    txa
    sta f:tl_seen_x
    tdc
    sta f:tl_seen_d
    sep #$20
.a8
    phb
    pla
    sta f:tl_seen_db
    rep #$20
.a16
    lda f:tl_boots
    inc a
    sta f:tl_boots
    call $0211
    rtl

tl_function:
    txa
    sta f:tl_function_x
    lda f:tl_calls
    inc a
    sta f:tl_calls
    lda #0
    clc
    rtl

tl_replacement:
    lda f:tl_calls
    clc
    adc #$100
    sta f:tl_calls
    lda #0
    clc
    rtl

tl_simple_boot:
    lda f:tl_boots
    inc a
    sta f:tl_boots
    lda #0
    clc
    rtl

tl_error_boot:
    lda #$71cc
    sec
    rtl

tl_stack: .word 0
tl_rom: .dword 0
tl_boots: .word 0
tl_calls: .word 0
tl_seen_d: .word 0
tl_seen_db: .word 0
tl_seen_x: .word 0
tl_function_x: .word 0
tl_seen_wap: .dword 0
tl_next: .word 0
tl_before: .word 0
