; Regression cases for the Finder menu service dependencies.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro invoke n
    ldx #n
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro call n
    invoke n
    good
.endmacro
.macro handle
    lda 2
    pha
    lda 0
    pha
.endmacro
.macro realloc size, owner, attrs, location, bank
    lda f:$000360
    inc a
    sta f:$000360
    pea .hiword(size)
    pea .loword(size)
    pea owner
    pea attrs
    pea bank
    pea location
    handle
    invoke $0a02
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
    tsc
    sta 4
    jsr test_qd_stack_bridge
    pea 0
    call $150c
    pea 1
    call $150c
    pea 2
    call $150c
    pea 3
    invoke $150c
    jcc failed
    cmp #$0c01
    jne failed
    jsr test_sane_lifecycle
    jsr test_rom_convenience
    jsr test_native_text_init
    jsr test_write_time
    jsr test_hi_word
    jsr test_hex_output
    jsr test_mouse_read
    jsr test_native_oom
    lda #10000
    sta f:$000360
    call $0102
    stz 6
@empty:
    pea 0
    pea 0
    pea 0
    pea 0
    pea $3101
    pea 0
    pea 0
    pea 0
    call $0902
    pla
    sta 0
    pla
    sta 2
    inc 6
    lda 6
    cmp #80
    bcc @empty
    lda f:$e11004
    cmp #$2000
    jne failed
    ; All-lock operations cover allocated NIL masters, preserve unrelated
    ; owners/attributes, and use exact or AUX-zero wildcard ID matching.
    lda #$4101
    sta f:$e11106
    lda #$4123
    sta f:$e11104
    lda #$3201
    sta f:$e11126
    lda #$8123
    sta f:$e11124
    pea $3101
    call $2102
    ldy #4
    lda [0],y
    cmp #$8000
    jne failed
    lda f:$e11104
    cmp #$4123
    jne failed
    pea 0
    invoke $2302
    jcc failed
    cmp #$0207
    jne failed
    ldy #4
    lda [0],y
    cmp #$8000
    jne failed
    pea $3001
    call $2302
    ldy #4
    lda [0],y
    jne failed
    lda f:$e11124
    cmp #$0123
    jne failed
    lda f:$e11104
    cmp #$4123
    jne failed
    pea $ffff
    pea $3001
    call $2502
    ldy #4
    lda [0],y
    cmp #$0300
    jne failed
    lda f:$e11124
    cmp #$0323
    jne failed
    lda f:$e11104
    cmp #$4123
    jne failed
    pea 1
    pea 0
    invoke $2502
    jcc failed
    cmp #$0207
    jne failed
    pea 0
    pea $3001
    call $2502
    lda #$3101
    sta f:$e11106
    sta f:$e11126
    lda #0
    sta f:$e11104
    sta f:$e11124
    sep #$20
.a8
    lda #1
    sta f:$e100cb
    rep #$20
.a16
    ; Reallocation must work at exhausted legacy capacity without a new master.
    realloc 16,$3201,$0319,0,4
    good
    lda f:$e11004
    cmp #$2000
    jne failed
    lda [0]
    cmp #$fff0
    jne failed
    ldy #2
    lda [0],y
    cmp #4
    jne failed
    ldy #6
    lda [0],y
    cmp #$3201
    jne failed
    ; A resident block is rejected without changing data, owner or attributes.
    lda #$beef
    sta f:$04fff0
    realloc 24,$3301,0,0,0
    jcc failed
    cmp #$0203
    jne failed
    lda f:$04fff0
    cmp #$beef
    jne failed
    handle
    call $1202
    ; Invalid attributes and IDs must leave the purged master unchanged.
    realloc 16,$3301,$0019,0,$0100
    jcc failed
    cmp #$0208
    jne failed
    lda [0]
    jne failed
    realloc 16,$3301,$0200,0,0
    good
    handle
    call $1202
    realloc 16,0,$0018,0,0
    jcc failed
    cmp #$0207
    jne failed
    lda [0]
    jne failed
    realloc $10001,$3301,$0018,0,0
    jcc failed
    cmp #$0201
    jne failed
    lda [0]
    jne failed
    realloc 0,$3401,0,0,4
    good
    ldy #6
    lda [0],y
    cmp #$3401
    jne failed
    realloc 24,$3501,$0013,$5000,5
    good
    lda [0]
    cmp #$5000
    jne failed
    lda #$1234
    sta f:$055000
    lda #$5678
    sta f:$055002
    handle
    pea 0
    pea copy_bytes
    pea 0
    pea 4
    call $2902
    lda copy_bytes
    cmp #$1234
    jne failed
    lda copy_bytes+2
    cmp #$5678
    jne failed
    handle
    pea 5
    pea $5001
    pea 0
    pea 3
    call $2902
    lda f:$055001
    cmp #$1234
    jne failed
    lda f:$055003
    and #$ff
    cmp #$78
    jne failed
    handle
    pea 0
    pea copy_bytes
    pea 0
    pea 25
    invoke $2902
    jcc failed
    cmp #$0201
    jne failed
    handle
    call $1002
    realloc 8,$3501,$0018,0,0
    jcc failed
    cmp #$0206
    jne failed
    sep #$20
.a8
    lda #0
    sta f:$e100cb
    rep #$20
.a16
    call $0102
    jsr test_max_block
    call $2c03
    lda #10100
    sta f:$000360
    stz 6
@multiply:
    pea 0
    pea 0
    pea 0
    pea 0
    ldx 6
    lda products+2,x
    pha
    lda products,x
    pha
    lda products+6,x
    pha
    lda products+4,x
    pha
    call $0c0b
    ldy #0
@word:
    pla
    ldx 6
    cmp products+8,x
    jne failed
    inc 6
    inc 6
    iny
    iny
    cpy #8
    bcc @word
    lda 6
    clc
    adc #8
    sta 6
    cmp #products_end-products
    bcc @multiply
    lda #10200
    sta f:$000360
    pea $6000
    pea $0080
    pea $00a0
    pea $4501
    call $0204
    pea 0
    pea 0
    call $b304
    pla
    sta 0
    pla
    sta 2
    pea 0
    pea 0
    call $9504
    pla
    sta 12
    pla
    sta 14
    pea 0
    pea 0
    pea 0
    pea 0
    pea $4501
    pea 0
    pea 0
    pea 0
    call $0902
    pla
    sta 8
    pla
    sta 10
    lda 10
    pha
    lda 8
    pha
    call $b204
    pea 0
    pea 0
    call $b304
    pla
    cmp 8
    jne failed
    pla
    cmp 10
    jne failed
    pea 0
    pea 0
    call $9504
    pla
    cmp 12
    jne failed
    pla
    cmp 14
    jne failed
    handle
    call $b204
    pea 0
    call $b604
    lda f:$e1132e
    jne failed
    pea $ffff
    call $b604
    lda f:$e1132e
    cmp #1
    jne failed
    pea 23
    call $d204
    pea 0
    call $d304
    pla
    cmp #23
    jne failed
    lda #10300
    sta f:$000360
    lda #$a55a
    sta f:$006040
    lda #$beef
    sta f:$006042
    pea 40
    pea 24
    call $d704
    lda f:$006040
    cmp #$a55a
    jne failed
    lda f:$006042
    cmp #$beef
    jne failed
    ; The native text buffer stays locked, grows, and has a valid cleared cache.
    lda f:$006044
    sta 16
    lda f:$006046
    sta 18
    lda f:$00603c
    cmp 16
    jeq failed
    lda f:$006048
    sta 20
    lda f:$00604a
    sta 22
    lda [16]
    sta 24
    cmp f:$0060ae
    jne failed
    ldy #2
    lda [16],y
    sta 26
    cmp f:$0060b0
    jne failed
    ldy #126
@clear_check:
    lda [24],y
    jne failed
    dey
    dey
    bpl @clear_check
    ldy #4
    lda [16],y
    bit #$8000
    jeq failed
    pea 0
    pea 0
    lda 18
    pha
    lda 16
    pha
    call $1802
    pla
    cmp #1329
    jcc failed
    pla
    jne failed
    ; Retain larger capacity supplied by a RAM font tool; only the used
    ; bitmap is cleared. The guard beyond that bitmap must survive.
    lda 18
    pha
    lda 16
    pha
    call $2202
    pea 0
    pea 8192
    lda 18
    pha
    lda 16
    pha
    call $1902
    lda 18
    pha
    lda 16
    pha
    call $2002
    lda [16]
    sta 24
    ldy #2
    lda [16],y
    sta 26
    ldy #8190
    lda #$beef
    sta [24],y
    pea 8
    pea 8
    call $d704
    pea 0
    pea 0
    lda 18
    pha
    lda 16
    pha
    call $1802
    pla
    cmp #8192
    jne failed
    pla
    jne failed
    ldy #8190
    lda [24],y
    cmp #$beef
    jne failed
    ldy #4
    lda [16],y
    bit #$8000
    jeq failed
    lda f:$006048
    cmp 20
    jne failed
    lda f:$00604a
    cmp 22
    jne failed
    pea 0
    pea 0
    call $1c04
    pla
    sta 28
    pla
    sta 30
    ldy #$72
    lda [28],y
    sta 26
    lda f:$e100ff
    and #$ff
    sta 24
    jsl native_hide_stub
    good
    ldy #$72
    lda [28],y
    inc a
    cmp 26
    jne failed
    lda f:$e100ff
    and #$ff
    cmp 24
    jne failed
    call $2804
    ldy #$72
    lda [28],y
    cmp 26
    jne failed
    lda f:$006100
    sta 24
    phd
    pea $6000
    pld
    jsl $e01e98
    jsl $e01e9c
    pld
    lda f:$006100
    cmp 24
    jne failed
    ; The RAM QD cleanup uses a bank-FE short return, then an RTL.
    pea 0
    pea 0
    pea 0
    pea 64
    pea $4101
    pea $8018
    pea 0
    pea 0
    call $0902
    pla
    sta f:$0061b0
    sta helper_handle
    pla
    sta f:$0061b2
    sta helper_handle+2
    phd
    pea $6000
    pld
    jsl native_cursor_cleanup_stub
    good
    tdc
    cmp #$6000
    jne failed
    pld
    lda f:$0061b0
    ora f:$0061b2
    ora f:$e11314
    ora f:$e11316
    ora f:$e11318
    ora f:$e1131a
    jne failed
    lda helper_handle+2
    pha
    lda helper_handle
    pha
    invoke $1e02
    jcc failed
    cmp #$0206
    jne failed
    tsc
    cmp 4
    jne failed
    ; System 6 disconnects Loader with the shared empty FPT. A random count
    ; here causes a false BootInit jump through the adjacent OS flags.
    lda f:$e100ba
    jne failed
    pea 0
    pea $11
    pea $e1
    pea $00ba
    call $0a01
    lda f:$e103c0
    sta 28
    lda f:$e103c2
    sta 30
    ldy #$44
    lda [28],y
    cmp #$00ba
    jne failed
    iny
    iny
    lda [28],y
    cmp #$00e1
    jne failed
    tsc
    cmp 4
    jne failed
    lda #$a5
    sta f:$000300
@done:
    bra @done
failed:
    sta f:$000362
    lda #$ff
    sta f:$000300
@failed:
    bra @failed
.macro query_max count
    lda f:$e11004
    sta max_cursor
    lda f:$e11030
    sta max_hint
    lda f:$e11032
    sta max_hint+2
    lda f:$e11034
    sta max_hint+4
    pea 0
    pea 0
    call $1c02
    pla
    cmp #.loword(count)
    jne failed
    pla
    cmp #.hiword(count)
    jne failed
    lda f:$e11004
    cmp max_cursor
    jne failed
    lda f:$e11030
    cmp max_hint
    jne failed
    lda f:$e11032
    cmp max_hint+2
    jne failed
    lda f:$e11034
    cmp max_hint+4
    jne failed
.endmacro
.macro max_alloc address, attrs
    pea 0
    pea 0
    pea 0
    pea $1000
    pea $3101
    pea attrs
    pea 2
    pea address
    call $0902
    pla
    pla
.endmacro
test_max_block:
    lda #10150
    sta f:$000360
    query_max $10000
    lda f:$e11000
    sta max_ram_limit
    lda #2
    sta f:$e11000
    max_alloc $2000,$000b
    lda #$a55a
    sta f:$022000
    lda #$5aa5
    sta f:$022ffe
    lda #10151
    sta f:$000360
    query_max $d000
    max_alloc $f000,$000b
    lda #10152
    sta f:$000360
    query_max $c000
    max_alloc $7000,$030b
    lda #10153
    sta f:$000360
    query_max $b400            ; Bank 1 beats the fragmented fast bank.
    lda f:$022000
    cmp #$a55a
    jne failed
    lda f:$022ffe
    cmp #$5aa5
    jne failed
    pea $3101
    call $1102
    query_max $10000
    lda max_ram_limit
    sta f:$e11000
    rts
max_cursor: .word 0
max_hint: .res 6
max_ram_limit: .word 0
native_hide_stub:
    jsl $e10064
    phk
    pea .loword(native_hide_dispatch-1)
    phd
    pea $6000
    pld
    jml $fe15c6
native_hide_dispatch:
    rtl
copy_bytes: .dword 0
products:
    .word $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
    .word $0000,$0000,$ffff,$ffff,$0000,$0000,$0000,$0000
    .word $0001,$0000,$ffff,$ffff,$ffff,$ffff,$0000,$0000
    .word $ffff,$0000,$ffff,$0000,$0001,$fffe,$0000,$0000
    .word $0000,$0001,$0000,$0001,$0000,$0000,$0001,$0000
    .word $ffff,$ffff,$ffff,$ffff,$0001,$0000,$fffe,$ffff
    .word $0000,$8000,$0002,$0000,$0000,$0000,$0001,$0000
    .word $0000,$8000,$0000,$8000,$0000,$0000,$0000,$4000
    .word $5678,$1234,$def0,$9abc,$2080,$242d,$ea4e,$0b00
    .word $ffff,$7fff,$ffff,$7fff,$0001,$0000,$ffff,$3fff
    .word $5555,$5555,$aaaa,$aaaa,$1c72,$71c7,$8e38,$38e3
products_end:

test_hi_word:
    lda #181
    sta f:$000360
    tsc
    sta hi_word_stack
    stz hi_word_index
@case:
    ldx hi_word_index
    pea $a55a
    lda hi_word_vectors+4,x
    pha
    lda hi_word_vectors+2,x
    pha
    lda hi_word_vectors,x
    tax
    sed
    jsl $e10000
    php
    cld
    cmp #0
    jne failed
    sep #$20
.a8
    pla
    and #1
    jne failed
    rep #$20
.a16
    pla
    ldx hi_word_index
    cmp hi_word_vectors+6,x
    jne failed
    tsc
    cmp hi_word_stack
    jne failed
    txa
    clc
    adc #8
    sta hi_word_index
    cmp #hi_word_vectors_end-hi_word_vectors
    bcc @case
    rts
hi_word_stack: .word 0
hi_word_index: .word 0
hi_word_vectors:
    .word $180b,0,0,0
    .word $180b,0,$ffff,$ffff
    .word $180b,$ffff,0,0
    .word $180b,$5678,$1234,$1234
    .word $180b,$8000,$8000,$8000
    .word $180b,$ffff,$ffff,$ffff
    .word $190b,0,0,0
    .word $190b,0,$ffff,0
    .word $190b,$ffff,0,$ffff
    .word $190b,$5678,$1234,$5678
    .word $190b,$8000,$8000,$8000
    .word $190b,$ffff,$ffff,$ffff
hi_word_vectors_end:

; The reference ROM emits uppercase zero-padded hex and retains low digits
; on overflow. Verify both widths, untouched bytes and a cross-bank target.
test_hex_output:
    tsc
    sta hex_stack
    stz hex_index
@case:
    ldx #14
    lda #$aaaa
@fill:
    sta f:$02fffd,x
    dex
    dex
    bpl @fill
    ldx hex_index
    lda hex_vectors,x
    cmp #$230b
    bne :+
    lda hex_vectors+4,x
    pha
:
    lda hex_vectors+2,x
    pha
    pea 2
    pea $fffd
    lda hex_vectors+6,x
    pha
    lda hex_vectors,x
    tax
    sed
    jsl $e10000
    php
    cld
    sta hex_error
    sep #$20
.a8
    pla
    and #1
    sta hex_carry
    rep #$20
.a16
    ldx hex_index
    lda hex_error
    cmp hex_vectors+8,x
    jne failed
    cmp #1
    lda #0
    rol a
    and #$ff
    cmp hex_carry
    jne failed
    ldy #0
@bytes:
    tyx
    lda f:$02fffd,x
    phy
    tya
    clc
    adc hex_index
    tax
    lda hex_vectors+10,x
    sta hex_expected
    ply
    tyx
    lda f:$02fffd,x
    cmp hex_expected
    jne failed
    iny
    iny
    cpy #16
    bcc @bytes
    tsc
    cmp hex_stack
    jne failed
    lda hex_index
    clc
    adc #26
    sta hex_index
    cmp #hex_vectors_end-hex_vectors
    jcc @case
    rts
hex_stack: .word 0
hex_index: .word 0
hex_error: .word 0
hex_carry: .word 0
hex_expected: .word 0
hex_vectors:
    .word $220b,$0000,$0000,8,$0000
    .byte $30,$30,$30,$30,$30,$30,$30,$30,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $220b,$0001,$0000,8,$0000
    .byte $30,$30,$30,$30,$30,$30,$30,$31,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $220b,$0abc,$0000,8,$0000
    .byte $30,$30,$30,$30,$30,$41,$42,$43,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $220b,$ffff,$0000,4,$0000
    .byte $46,$46,$46,$46,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $220b,$abcd,$0000,2,$0b04
    .byte $43,$44,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $230b,$cdef,$89ab,8,$0000
    .byte $38,$39,$41,$42,$43,$44,$45,$46,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $230b,$cdef,$89ab,12,$0000
    .byte $30,$30,$30,$30,$38,$39,$41,$42,$43,$44,$45,$46,$aa,$aa,$aa,$aa
    .word $230b,$ba98,$fedc,3,$0b04
    .byte $41,$39,$38,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $220b,$0000,$0000,0,$0000
    .byte $aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
    .word $230b,$0001,$0000,0,$0b04
    .byte $aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa,$aa
hex_vectors_end:

; The raw read must work with no Event Manager WAP. Consuming its physical
; latch leaves EM's prior edge state intact for the next Event Manager poll.
test_mouse_read:
    pea 0
    pea 0
    pea $0a
    call $1603
    pla
    cmp #$00e1
    jne failed
    pla
    cmp #$00e1
    jne failed
    lda f:$e100e1
    ora f:$e100e3
    ora f:$e100e5
    jne failed
    pea $fff1
    call $1903
    lda f:$e1101c
    cmp #1
    jne failed
    lda #0
    sta f:$e11014
    sta f:$e11018
    sta f:$e11020
    sta f:$e11022
    sta f:$e1101e
    lda #639
    sta f:$e11016
    lda #199
    sta f:$e1101a
    lda #1
    sta f:$e1101c
    lda #10
    sta f:$00047c
    lda #20
    sta f:$0004fc
    lda #0
    sta f:$00057c
    sta f:$0005fc
    pea 0
    pea 0
    pea 0
    call $3303
    pla
    cmp #$2001
    jne failed
    pla
    cmp #20
    jne failed
    pla
    cmp #10
    jne failed
    pea 0
    pea 0
    pea 0
    call $1703
    pla
    cmp #1
    jne failed
    pla
    pla
    lda #1
    sta f:$e11020
    pea 0
    pea 0
    pea 0
    call $3303
    pla
    cmp #$8001
    jne failed
    pla
    pla
    pea 0
    pea 0
    pea 0
    ldx #$3303
    jsl native_mouse_stub
    good
    pla
    cmp #$c001
    jne failed
    pla
    pla
    lda #0
    sta f:$e11020
    pea 0
    pea 0
    pea 0
    call $3303
    pla
    cmp #$4001
    jne failed
    pla
    pla
    lda f:$e1101e
    jne failed
    rts
native_mouse_stub:
    phk
    pea .loword(native_mouse_dispatch-1)
    jml $fe9964
native_mouse_dispatch:
    rtl

; Warm GS/OS boot uses these native MM entries before ordinary allocation.
test_native_oom:
    tsc
    sta hex_stack
    pea $4101
    ldx #$0302
    jsl native_oom_stub
    good
    tsc
    cmp hex_stack
    jne failed
    pea 0
    pea native_oom_header
    ldx #$0c02
    jsl native_oom_stub
    good
    lda f:$e112c0
    cmp #native_oom_header
    jne failed
    pea 0
    pea native_oom_header
    ldx #$0d02
    jsl native_oom_stub
    good
    lda f:$e112c0
    ora f:$e112c2
    jne failed
    tsc
    cmp hex_stack
    jne failed
    rts
native_oom_stub:
    phk
    pea .loword(native_oom_dispatch-1)
    jsl $e11688
    jmp failed
native_oom_dispatch:
    rtl
native_oom_header:
    .dword 0
    .word 0,$a55a
    rtl

; A callback's out pointer still targets the original GS/OS stack. Switching
; a void RAM tool must retain that mutation and protect the direct-page page.
test_qd_stack_bridge:
    tsc
    sta bridge_test_stack
    pea 0
    pea 0
    pea 0
    pea $1000
    pea $3101
    pea $c003
    pea 0
    pea $4000
    call $0902
    pla
    sta bridge_test_master
    pla
    sta bridge_test_master+2
    pea 0
    pea 4
    pea 0
    pea bridge_test_fpt
    call $0a01
    lda #$a55a
    ldx #$fe
@page:
    sta f:$00bd00,x
    dex
    dex
    bpl @page
    lda #$4ff0
    sta f:$00bd48
    sep #$20
.a8
    lda #1
    sta f:$e100bc
    rep #$20
.a16
    lda #$8000
    sta f:$e100be
    lda #$bff0
    tcs
    pea 0
    pea $bff8
    ldx #$5404
    jsl $e10000
    good
    tsc
    cmp #$bff0
    jne failed
    lda bridge_test_stack
    tcs
    lda bridge_actual_stack
    cmp #$4000
    jcc failed
    cmp #$4ff0
    jcs failed
    lda f:$00bff8
    cmp #$beef
    jne failed
    lda f:$e11038
    jne failed
    ldx #$fe
@check_page:
    lda f:$00bd00,x
    cpx #$48
    beq @saved_app
    cmp #$a55a
    jne failed
    bra @next_word
@saved_app:
    cmp #$4ff0
    jne failed
@next_word:
    dex
    dex
    bpl @check_page
    ; A movable block does not prove a stable stack, so decline the bridge.
    lda bridge_test_master+2
    pha
    lda bridge_test_master
    pha
    call $2202
    lda #$bff0
    tcs
    pea 0
    pea $bff8
    ldx #$5404
    jsl $e10000
    good
    tsc
    cmp #$bff0
    jne failed
    lda bridge_test_stack
    tcs
    lda bridge_actual_stack
    cmp #$be00
    jcc failed
    lda f:$e11038
    jne failed
    sep #$20
.a8
    lda #$ff
    sta f:$e100bc
    rep #$20
.a16
    lda #0
    sta f:$e100be
    jsl $fe0000
    good
    rts
bridge_test_stack: .word 0
bridge_actual_stack: .word 0
bridge_test_master: .dword 0
bridge_test_callee:
    tsc
    sta bridge_actual_stack
    lda #$beef
    sta f:$00bff8
    ldx #0
    ldy #4
    jml $e10184
bridge_test_boot_init:
    lda #0
    clc
    rtl
bridge_test_fpt:
    .dword $55
    .repeat $54, i
        .if i+1 = 1
            .dword bridge_test_boot_init-1
        .elseif i+1 = $54
            .dword bridge_test_callee-1
        .else
            .dword 0
        .endif
    .endrepeat

; Native Text Tools has its own records and an extra dispatcher return.
; In particular, the default slot-zero console must not enter private MM code.
test_native_text_init:
    tsc
    sta hex_stack
    lda #$0022
    sta f:$e115b1
    lda #0
    sta f:$e115bb
    sta f:$e115bd
    ; With LC RAM selected, an absolute monitor table read sees RAM bytes,
    ; not bank FF. Poison that mapping and protect the resulting bad target.
    lda f:$00c068
    and #$ff
    sta text_lc_state
    sep #$20
.a8
    lda f:$00c083
    lda f:$00c083
    rep #$20
.a16
    ldx #$0ffe
    lda #$a0a0
@poison:
    sta f:$00d000,x
    dex
    dex
    bpl @poison
    ldx #$2fe
    lda #$a55a
@guard:
    sta f:$00a000,x
    dex
    dex
    bpl @guard
    pea 2
    jsl native_text_init_stub
    good
    lda text_lc_state
    sep #$20
.a8
    sta f:$00c068
    rep #$20
.a16
    ldx #$2fe
@intact:
    lda f:$00a000,x
    cmp #$a55a
    jne failed
    dex
    dex
    bpl @intact
    tdc
    cmp #$7000
    jne failed
    tsc
    cmp hex_stack
    jne failed
    lda #$0100
    sta f:$e115b1
    pea 2
    jsl native_text_init_stub
    jcc failed
    cmp #$0c01
    jne failed
    tsc
    cmp hex_stack
    jne failed
    rts
native_text_init_stub:
    phk
    pea .loword(native_text_init_dispatch-1)
    jml $fea8cc
native_text_init_dispatch:
    jmp failed                 ; The adapter must remove this extra return.

text_lc_state: .word 0

; Convenience calls supply both return frames to the live public dispatcher.
test_rom_convenience:
    tsc
    sta hex_stack
    lda f:$e100ff
    and #$ff
    sta helper_busy
    jsl $e10064
    jsl busy_zero_stub
    good
    lda f:$e100ff
    and #$ff
    cmp helper_busy
    jne failed
    tdc
    cmp #$7000
    jne failed
    pea 0
    pea 0
    pea 0
    pea 32
    pea $4101
    pea $8018
    pea 0
    pea 0
    jsl $fe1108
    good
    pla
    sta helper_handle
    pla
    sta helper_handle+2
    pha
    lda helper_handle
    pha
    jsl $fe1110
    good
    lda helper_handle+2
    pha
    lda helper_handle
    pha
    invoke $1e02
    jcc failed
    cmp #$0206
    jne failed
    pea $4101
    call $0302
    call $030a
    pea 0
    pea 0
    pea 7
    jsl $fe111f
    good
    pla
    sta helper_vector
    pla
    sta helper_vector+2
    pea 7
    pea $0001
    pea $2345
    jsl $fe111a
    good
    pea 0
    pea 0
    pea 7
    jsl $fe111f
    good
    pla
    cmp #$2345
    jne failed
    pla
    cmp #1
    jne failed
    pea 7
    lda helper_vector+2
    pha
    lda helper_vector
    pha
    jsl $fe111a
    good
    tsc
    cmp hex_stack
    jne failed
    rts
helper_handle: .dword 0
helper_vector: .dword 0

native_cursor_cleanup_stub:
    phk
    per @return-1
    pea $004f
    jml $fe3cad
@return:
    rtl

helper_busy: .word 0
busy_zero_stub:
    phk
    pea .loword(@dispatch-1)
    phd
    jml $feff3f
@dispatch:
    rtl

; Calendar writes use the emulated RTC. Public Toolbox dispatch clears
; decimal mode; LC RAM mapping must not redirect the ROM calendar tables.
test_write_time:
    tsc
    sta time_stack
    jsr time_read
    ldx #6
@save:
    lda time_actual,x
    sta time_saved,x
    dex
    dex
    bpl @save
    lda f:$00c068
    and #$ff
    sta time_lc_state
    sep #$20
.a8
    lda f:$00c083
    lda f:$00c083
    rep #$20
.a16
    stz time_index
@case:
    lda time_index
    clc
    adc #11000
    sta f:$000360
    ldx time_index
    lda time_vectors,x
    pha
    lda time_vectors+2,x
    pha
    lda time_vectors+4,x
    pha
    sed
    call $0e03
    php
    sep #$20
.a8
    pla
    and #8
    cmp #0
    rep #$20
.a16
    jne failed
    cld
    jsr time_read
    ldx time_index
    lda time_actual
    cmp time_vectors+4,x
    jne failed
    lda time_actual+2
    cmp time_vectors+2,x
    jne failed
    lda time_actual+4
    cmp time_vectors,x
    jne failed
    lda time_actual+6
    cmp time_vectors+6,x
    jne failed
    txa
    clc
    adc #8
    sta time_index
    cmp #time_vectors_end-time_vectors
    bcc @case
    ; Invalid month cannot modify an already established RTC value.
    pea $0c00
    pea $7e00
    pea 0
    call $0e03
    jsr time_read
    lda time_actual
    cmp #$3b2d
    jne failed
    lda time_actual+2
    cmp #$7e04
    jne failed
    lda time_actual+4
    cmp #$0b17
    jne failed
    lda time_saved+4
    pha
    lda time_saved+2
    pha
    lda time_saved
    pha
    call $0e03
    lda time_lc_state
    sep #$20
.a8
    sta f:$00c068
    rep #$20
.a16
    tsc
    cmp time_stack
    jne failed
    rts
time_read:
    pea 0
    pea 0
    pea 0
    pea 0
    call $0d03
    pla
    sta time_actual
    pla
    sta time_actual+2
    pla
    sta time_actual+4
    pla
    sta time_actual+6
    rts
time_stack: .word 0
time_index: .word 0
time_lc_state: .word 0
time_saved: .res 8
time_actual: .res 8
time_vectors:
    .word $0000,$0400,$0000,$0600 ; 1904-01-01 Friday.
    .word $011c,$6417,$3b3b,$0300 ; 2000-02-29 Tuesday, 23:59:59.
    .word $0b1e,$7c0c,$2238,$0300 ; 2024-12-31 Tuesday, 12:34:56.
    .word $0b17,$7e04,$3b2d,$0500 ; 2026-12-24 Thursday, 04:59:45.
time_vectors_end:

; The SANE lifecycle owns only its caller-provided page, never a new handle.
; A version query still reports unavailable arithmetic support.
test_sane_lifecycle:
    tsc
    sta sane_stack
    pea 0
    call $060a
    pla
    jne failed
    ldx #$102
    lda #$a55a
@fill:
    sta f:$0064fe,x
    dex
    dex
    bpl @fill
    pea $6500
    call $020a
    ldx #$fe
@zero:
    lda f:$006500,x
    jne failed
    dex
    dex
    bpl @zero
    lda f:$0064fe
    cmp #$a55a
    jne failed
    lda f:$006600
    cmp #$a55a
    jne failed
    pea 0
    call $060a
    pla
    cmp #$ffff
    jne failed
    pea 0
    pea 0
    pea 0
    pea $0a
    call $0c01
    pla
    cmp #$6500
    jne failed
    pla
    jne failed
    pea $a55a
    invoke $040a
    jcc failed
    cmp #2
    jne failed
    pla
    cmp #$a55a
    jne failed
    call $030a
    pea $ffff
    call $060a
    pla
    jne failed
    tsc
    cmp sane_stack
    jne failed
    rts
sane_stack: .word 0
