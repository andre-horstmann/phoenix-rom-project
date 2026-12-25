.setcpu "65816"
.macpack longbranch
.export set_ts_ptr, init_locator_tables
.import tool_return, adapt_mm_patch

ROOT = $e103c0
OWNED = $e11040                ; Owned system/user TPT roots, cleared by TLBootInit.
; Each locked 2 KiB allocation contains a 256-entry TPT followed by its WAPT.
; Public counts include slot zero; unused backing slots are not advertised.
SRC = 1
DST = 5
OLD_FPT = 9
NEW_FPT = 13
TPT = 17
WAPT = 21
ROOT_INDEX = 25
SLOT = 27
COUNT = 29
INDEX = 31
LOCALS = 32
ARG_FPT = 44
ARG_TOOL = 48
ARG_KIND = 50

.segment "TOOLBOX"
.a8
.i8
init_locator_tables:
    lda #0
    ldx #7
@clear:
    sta f:OWNED,x
    dex
    bpl @clear
    rts

.a16
.i16
set_ts_ptr:
    php
    sei
    cld
    phd
    phb
    phx
    phy
    tsc
    sec
    sbc #LOCALS
    tcs
    tcd
    lda ARG_TOOL,s
    jeq bad_tool
    cmp #$100
    jcs bad_tool             ; Defensive range check; valid numbers are 1..255.
    asl a
    asl a
    sta SLOT
    lda ARG_KIND,s
    and #$8000              ; Also accept system flag 1 (ROM-3 patch convention).
    beq :+
    lda #4
:
    sta ROOT_INDEX
    tax
    lda f:ROOT,x
    sta SRC
    lda f:ROOT+2,x
    sta SRC+2
    lda ARG_FPT,s
    sta NEW_FPT
    lda ARG_FPT+2,s
    sta NEW_FPT+2
    and #$ff00
    jne bad_function
    lda NEW_FPT
    ora NEW_FPT+2
    jeq bad_function
    ; Validate counts before allocating or changing the public roots.
    lda [NEW_FPT]
    cmp #$101
    jcs bad_function
    lda SRC
    ora SRC+2
    beq @no_old
    lda [SRC]
    cmp #$101
    jcs bad_function
    asl a
    asl a
    cmp SLOT
    beq @no_old
    bcc @no_old
    ldy SLOT
    lda [SRC],y
    sta OLD_FPT
    iny
    iny
    lda [SRC],y
    sta OLD_FPT+2
    bra @merge
@no_old:
    stz OLD_FPT
    stz OLD_FPT+2
@merge:
    ; Fill holes in the caller's writable FPT, never in a private FPT copy.
    lda OLD_FPT
    ora OLD_FPT+2
    beq @check_boot
    lda [OLD_FPT]
    cmp #$101
    jcs bad_function
    lda #4
    sta INDEX
@merge_next:
    lda [NEW_FPT]
    asl a
    asl a
    cmp INDEX
    beq @check_boot
    bcc @check_boot
    lda [OLD_FPT]
    asl a
    asl a
    cmp INDEX
    beq @check_boot
    bcc @check_boot
    ldy INDEX
    lda [NEW_FPT],y
    bne @merge_advance
    iny
    iny
    lda [NEW_FPT],y
    bne @merge_advance
    lda [OLD_FPT],y
    sta [NEW_FPT],y
    dey
    dey
    lda [OLD_FPT],y
    sta [NEW_FPT],y
@merge_advance:
    lda INDEX
    clc
    adc #4
    sta INDEX
    bra @merge_next
@check_boot:
    lda [NEW_FPT]
    cmp #2
    bcc @tables             ; A count of zero/one disconnects callable functions.
    ldy #4
    lda [NEW_FPT],y
    pha
    iny
    iny
    lda [NEW_FPT],y
    ora 1,s
    tax
    pla
    txa
    jeq bad_function
@tables:
    ; Match logical table sizes while preserving all existing FPT/WAP entries.
    stz OLD_FPT              ; Old TPT byte length also bounds the old WAPT.
    lda SLOT
    lsr a
    lsr a
    inc a
    sta COUNT
    lda SRC
    ora SRC+2
    beq @read_wapt
    lda [SRC]
    asl a
    asl a
    sta OLD_FPT
    lsr a
    lsr a
    cmp COUNT
    bcc @read_wapt
    sta COUNT
@read_wapt:
    ldx ROOT_INDEX
    lda f:ROOT+8,x
    sta DST
    lda f:ROOT+10,x
    sta DST+2
@owned:
    lda f:OWNED,x
    sta TPT
    lda f:OWNED+2,x
    sta TPT+2
    ora TPT
    beq @allocate
    lda TPT
    cmp SRC
    bne @allocate
    lda TPT+2
    cmp SRC+2
    bne @allocate
    lda TPT
    clc
    adc #$400
    cmp DST
    bne @allocate
    lda TPT+2
    cmp DST+2
    bne @allocate
    lda DST
    sta WAPT
    lda DST+2
    sta WAPT+2
    ; The full backing pair was cleared at allocation. Clear newly exposed
    ; slots too, in case a client deliberately shortened a public count.
    ldy OLD_FPT
    jsr clear_tpt_tail
    ldy OLD_FPT
    lda WAPT
    sta DST
    lda WAPT+2
    sta DST+2
    jsr clear_tail
    jmp @publish
@allocate:
    ; Obtain the pair through the active Memory Manager, one handle per pair.
    ; A failed allocation leaves all roots and the ownership cache unchanged.
    pea 0
    pea 0
    pea 0
    pea $800
    pea $9000
    pea $8018               ; Locked, bank-local, ordinary fast RAM.
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta INDEX
    pla
    sta TPT
    pla
    sta TPT+2
    lda INDEX
    jne finish
    lda TPT
    ora TPT+2
    jeq no_memory
    ldy #2
    lda [TPT],y
    pha
    lda [TPT]
    sta TPT
    pla
    sta TPT+2
    lda TPT
    clc
    adc #$400
    sta WAPT
    lda TPT+2
    sta WAPT+2
    ; Save old WAPT before using DST to clear the complete new allocation.
    lda DST
    pha
    lda DST+2
    pha
    lda TPT
    sta DST
    lda TPT+2
    sta DST+2
    ldy #0
    lda #0
@zero:
    sta [DST],y
    iny
    iny
    cpy #$800
    bcc @zero
    ; Copy the old TPT, including its count. No ROM table is modified.
    lda OLD_FPT
    sta INDEX
    jsr copy_table
    pla
    sta SRC+2
    pla
    sta SRC
    lda WAPT
    sta DST
    lda WAPT+2
    sta DST+2
    lda OLD_FPT
    sta INDEX
    jsr copy_table
@publish:
    lda COUNT
    sta [TPT]
    lda #0
    sta [WAPT]
    ldy #2
    sta [TPT],y
    sta [WAPT],y
    ldy SLOT
    lda NEW_FPT
    sta [TPT],y
    iny
    iny
    lda NEW_FPT+2
    sta [TPT],y
    ldx ROOT_INDEX
    lda WAPT
    sta f:ROOT+8,x
    lda WAPT+2
    sta f:ROOT+10,x
    lda TPT
    sta f:ROOT,x
    sta f:OWNED,x
    lda TPT+2
    sta f:ROOT+2,x
    sta f:OWNED+2,x
    ; Adapt the recognized System 6 ROM-01 owner accessor to Phoenix masters.
    ; This is limited to the system Memory Manager; arbitrary RAM tools retain
    ; their instruction stream and all public FPT entries remain registered.
    lda ROOT_INDEX
    bne @adapted
    lda ARG_TOOL,s
    cmp #2
    bne @adapted
    lda NEW_FPT+2
    tay
    lda NEW_FPT
    jsl $ff0000+adapt_mm_patch
@adapted:
    ; Publish before BootInit, so nested tool calls see the new tables.
    lda [NEW_FPT]
    cmp #2
    bcc @success
    ldy #4
    lda [NEW_FPT],y
    sta OLD_FPT              ; BootInit address minus one for the RTL transfer.
    iny
    iny
    lda [NEW_FPT],y
    sta OLD_FPT+2
    ldy SLOT
    lda [WAPT],y
    sta SRC
    iny
    iny
    lda [WAPT],y
    sta SRC+2
    lda ARG_TOOL,s
    ora #$0100
    tax
    lda LOCALS+6,s
    tcd                     ; BootInit sees the original caller's D and DB.
    sep #$20
.a8
    lda LOCALS+8,s
    and #$f7
    pha
    plp                     ; Caller IRQ mask, native 16-bit M/X, decimal clear.
.a16
    sep #$20
.a8
    lda #$ff
    pha
    rep #$20
.a16
    pea .loword(@boot_return-1)
    ; BootInit also receives both public RTL frames, even though it has no args.
    sep #$20
.a8
    lda #$ff
    pha
    rep #$20
.a16
    pea .loword(tool_return-1)
    sep #$20
.a8
    lda OLD_FPT+2+6,s
    pha
    rep #$20
.a16
    lda OLD_FPT+7,s
    pha
    lda SRC+2+9,s
    tay
    lda SRC+9,s
    rtl
@boot_return:
    ; ROM 01 ignores BootInit's A/carry; it is required to return success.
    rep #$30
    sei
    cld
    tsc
    tcd
@success:
    lda #0
    jmp finish

; Copy only the advertised source slots. Both pointers are bank-local tables.
copy_table:
    lda SRC
    ora SRC+2
    beq @done
    ldy #0
@next:
    cpy INDEX
    bcs @done
    lda [SRC],y
    sta [DST],y
    iny
    iny
    bra @next
@done:
    rts
clear_tpt_tail:
    lda TPT
    sta DST
    lda TPT+2
    sta DST+2
clear_tail:
    lda COUNT
    asl a
    asl a
    sta INDEX
    lda #0
@next:
    cpy INDEX
    bcs @done
    sta [DST],y
    iny
    iny
    bra @next
@done:
    rts
bad_tool:
    lda #1
    bra finish
bad_function:
    lda #2
    bra finish
no_memory:
    lda #$0201
finish:
    sta SRC,s
    sep #$20
.a8
    lda LOCALS+11,s
    sta LOCALS+19,s
    rep #$20
.a16
    lda LOCALS+9,s
    sta LOCALS+17,s
    sep #$20
.a8
    lda LOCALS+8,s
    and #$fe
    sta LOCALS+16,s
    rep #$20
.a16
    lda SRC,s
    beq :+
    sep #$20
.a8
    lda LOCALS+16,s
    ora #1
    sta LOCALS+16,s
    rep #$20
.a16
:
    lda LOCALS+1,s
    tay
    lda LOCALS+3,s
    tax
    sep #$20
.a8
    lda LOCALS+5,s
    pha
    plb
    rep #$20
.a16
    lda LOCALS+6,s
    tcd
    lda SRC,s
    sta LOCALS+14,s
    tsc
    clc
    adc #LOCALS+13
    tcs
    pla
    plp
    rtl
