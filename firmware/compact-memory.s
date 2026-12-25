.setcpu "65816"
.import invalidate_alloc_hint,compact_select_cached,compact_copy_backward,compact_select_batched,alloc_scan_batch
.macpack longbranch
.include "handle-layout.inc"
.export compact_mem
.include "handle-registry.inc"
SRC = 5
DST = 1
SCAN = 9
CHOSEN = 13
ADDRESS = 17
BANK = 19
CEILING = 21
FLOOR = 23
FULL_FLOOR = 25
SIZE = 27
ATTR = 31
BANKMAP = 33
FRAME_BYTES = 49
LIST_COUNT = 51
LIST_CURSOR = 53
LIST_ARRAY = 55
LOCALS = 50
FAST_LOCALS = 438
NEXT_HANDLE = $e11004
.segment "TOOLBOX"
.a16
.i16
; Pack movable records upward within ordinary fast banks. Keep stable master
; pointers and pinned records; do not purge or cross bank/protected boundaries.
compact_mem:
    jml $fe0000+compact_mem_impl

.segment "ROM_COMPACT_ENTER"
compact_mem_impl:
    jsl $ff0000+invalidate_alloc_hint
    php
    sei
    cld
    phd
    phb
    phx
    phy
    ; A bounded per-call selection cache is optional on ordinary application
    ; stacks. Reserved/small stacks retain the original catalog scan.
    tsc
    ldx #LOCALS
    cmp #$1000
    bcc @frame
    cmp #$c000
    bcs @frame
    ; The expanded frame and nested calls must stay clear of the caller's
    ; complete direct page. Saved D is at 6,S before local allocation.
    cmp 6,s
    bcc @mapping
    lda 6,s
    clc
    adc #255
    bcs @frame
    tay
    tsc
    sec
    sbc #FAST_LOCALS+40
    tax
    tya
    pha
    txa
    cmp 1,s
    pla
    ldx #LOCALS
    bcc @frame
@mapping:
    sep #$20
.a8
    lda f:$e0c068
    and #$b0
    rep #$20
.a16
    bne @frame
    sep #$20
.a8
    lda f:$e0c018
    and #$80
    rep #$20
.a16
    bne @frame
    ldx #FAST_LOCALS
@frame:
    tsc
    sec
    sbc #LOCALS
    cpx #FAST_LOCALS
    bne :+
    sec
    sbc #FAST_LOCALS-LOCALS
:
    tcs
    tcd
    stx FRAME_BYTES
    jml $ff0000+compact_body
.segment "ROM_SCROLL"
compact_body:
    lda f:$e100cb
    and #$ff
    jne @return              ; Interrupt/debug no-move flag.
    jsl $e10064
    ; Compaction never moves between banks. Build the occupied-bank set
    ; once rather than rescanning the registry for every empty RAM bank.
    ldx #14
    lda #0
@zero_map:
    sta BANKMAP,x
    dex
    dex
    bpl @zero_map
    lda #$ffff
    sta BANK                  ; Repeated payload banks need no duplicate bit work.
    first_record SCAN
@mark_bank:
    lda SCAN
    ora SCAN+2
    jeq @map_ready
    jsl $fe0000+alloc_scan_batch
    txa
    tay
    ldx SCAN
    phb
    lda SCAN+2
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
@mark_record:
    lda a:MM_SIZE,x
    ora a:MM_SIZE_HIGH,x
    beq @map_next
    lda a:MM_ATTRIBUTES,x
    and #$c002
    bne @map_next
    lda a:$0002,x
    cmp #2
    bcc @map_next
    cmp #$80
    bcs @map_next
    cmp BANK
    beq @map_next
    sta BANK
    phx
    phy
    pha
    and #15
    tay
    lda #1
@mask:
    cpy #0
    beq @mask_ready
    asl a
    dey
    bra @mask
@mask_ready:
    sta ATTR
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    asl a
    tax
    lda BANKMAP,x
    ora ATTR
    sta BANKMAP,x
    ply
    plx
@map_next:
    dey
    beq @map_boundary
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @mark_record
@map_boundary:
    stx SCAN
    plb
    next_record SCAN
    jmp @mark_bank
@map_ready:
    lda #2
    sta BANK
@bank:
    lda BANK
    and #15
    tay
    lda #1
@bank_mask:
    cpy #0
    beq @bank_mask_ready
    asl a
    dey
    bra @bank_mask
@bank_mask_ready:
    sta ATTR
    lda BANK
    lsr a
    lsr a
    lsr a
    lsr a
    asl a
    tax
    lda BANKMAP,x
    and ATTR
    jeq @next_bank
    lda FRAME_BYTES
    cmp #FAST_LOCALS
    bne :+
    stz LIST_COUNT
    stz LIST_CURSOR
:
    stz CEILING              ; Zero denotes the exclusive bank end $10000.
    stz FLOOR
    lda #1
    sta FULL_FLOOR
@select:
    stz CHOSEN
    stz CHOSEN+2
    lda FRAME_BYTES
    cmp #FAST_LOCALS
    bne :+
    jsl $fe0000+compact_select_cached
    jmp @selected
:
    jsl $fe0000+compact_select_batched
@selected:
    lda CHOSEN
    ora CHOSEN+2
    jeq @occupied_next
    lda ADDRESS
    sta FLOOR
    stz FULL_FLOOR
    ldy #MM_ATTRIBUTES
    lda [CHOSEN],y
    sta ATTR
    and #$c002               ; Locked, fixed, or an exact-address reservation.
    jne @pinned
    ldy #MM_SIZE
    lda [CHOSEN],y
    sta SIZE
    iny
    iny
    lda [CHOSEN],y
    sta SIZE+2
    beq @short
    lda CEILING
    jne @pinned              ; Whole-bank blocks cannot share a bank.
    stz DST
    bra @destination
@short:
    lda CEILING
    sec
    sbc SIZE
    sta DST
    lda CEILING
    beq @align               ; Borrow from $10000 is intentional.
    jcc @pinned
@align:
    lda DST
    and #$fff0
    sta DST
    lda ATTR
    bit #4
    beq @destination
    lda DST
    and #$ff00
    sta DST
@destination:
    lda DST
    cmp ADDRESS
    jcc @pinned              ; Never move downward or overwrite lower records.
    beq @placed
    lda BANK
    sta DST+2
    sta SRC+2
    lda ADDRESS
    sta SRC
    jsl $fe0000+compact_copy_backward
    lda DST
    sta [CHOSEN]             ; Commit the relocated data pointer after copying.
@placed:
    lda DST
    sta CEILING
    bra @continue
@pinned:
    lda ADDRESS
    sta CEILING
@continue:
    lda FLOOR
    jne @select
@occupied_next:
    ; Selection visited every live/pinned interval in this occupied bank.
    ; Its final ceiling bounds a genuinely empty prefix. Publish it only for
    ; the normal starting heap bank; MM mutations retain their usual guards.
    lda BANK
    cmp f:$e11000
    bne @next_bank
    lda CEILING
    beq @next_bank
    sta f:$e11034
    lda BANK
    sta f:$e11032
    lda #1
    sta f:$e11030
@next_bank:
    inc BANK
    lda BANK
    cmp #$80
    jcc @bank
    jsl $e10068
@return:
    tsc
    clc
    adc FRAME_BYTES
    tcs
    ply
    plx
    plb
    pld
    sep #$20
.a8
    lda 1,s
    and #$fe
    sta 1,s
    rep #$20
.a16
    lda #0
    plp
    rtl
