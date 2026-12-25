.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.export set_handle_size
.import validate_handle_long, alloc_hint_grow, registry_note_free,resize_collision
.include "handle-return.inc"
.include "handle-registry.inc"
.segment "TOOLBOX"
.a16
.i16
set_handle_size:
    jml $ff0000+resize_impl
.segment "EXT_TOOLBOX"
resize_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    jsl $ff0000+validate_handle_long
    bcc @validated
    cmp #$0202
    jne @finish
@validated:
    lda 27,s
    ora 29,s
    jeq @empty
    lda 29,s
    beq @size_valid
    cmp #1
    jne @memory
    lda 27,s
    jne @memory
@size_valid:
    ldy #MM_SIZE_HIGH
    lda 29,s
    cmp [9],y
    jcc @commit
    bne @grow
    ldy #MM_SIZE
    lda 27,s
    cmp [9],y
    jcc @commit
    jeq @commit
@grow:
    lda [9]
    sta 1
    ldy #2
    lda [9],y
    sta 3
    ldy #12
    lda [9],y
    and #1
    beq @live
    lda [9],y
    bit #4
    beq @empty_bank
    xba
    and #$ff
    bra @bank_ready
@empty_bank:
    ldy #14
    lda [9],y
@bank_ready:
    sta 3
    jmp @allocate           ; A zero-size handle has no payload to pin/copy.
@live:
    lda 1
    clc
    adc 27,s
    sta 23,s                 ; Exclusive desired end; input handle is in 9/11.
    lda 29,s
    adc #0
    sta 25,s
    cmp #2
    jcs @cannot_fit
    cmp #1
    bne @special_bounds
    lda 23,s
    jne @cannot_fit
@special_bounds:
    lda 3
    cmp #2
    bcc @special
    cmp #$e0
    bcc @scan_begin
@special:
    lda 25,s
    jne @cannot_fit
    lda 23,s
    cmp #$c001
    jcs @cannot_fit
@scan_begin:
    lda 3
    cmp #2
    bcc @general_scan
    cmp #$80
    bcs @general_scan
    jsl $fe0000+resize_collision
    jcc @grow_commit
    jmp @cannot_fit
@general_scan:
    first_record 5
@scan:
    lda 5
    ora 7
    jeq @grow_commit
    lda 5
    cmp 9
    bne @other
    lda 7
    cmp 11
    beq @next
@other:
    ldy #MM_SIZE
    lda [5],y
    iny
    iny
    ora [5],y
    beq @next
    lda 3
    cmp #$e0
    bcc :+
    and #1
:
    pha
    ldy #2
    lda [5],y
    cmp #$e0
    bcc :+
    and #1
:
    cmp 1,s
    beq @same_bank
    pla
    bra @next
@same_bank:
    pla
    lda 25
    bne @record_end
    lda [5]
    cmp 23
    bcs @next
@record_end:
    ldy #MM_SIZE_HIGH
    lda [5],y
    bne @cannot_fit
    ldy #MM_SIZE
    lda [5],y
    clc
    adc [5]
    bcs @cannot_fit
    cmp 1
    bcc @next
    beq @next
    bra @cannot_fit
@next:
    next_record 5
    jmp @scan
@cannot_fit:
    ldy #MM_ATTRIBUTES
    lda [9],y
    and #$c002
    jne @locked
@allocate:
    lda f:$e100cb
    and #$ff
    jne @memory              ; Do not allocate/move payloads in IRQ context.
    ; Movable growth uses a temporary allocation. Preserve the original
    ; handle and payload on failure; commit only after copying the old data.
    lda 29,s
    sta 7
    lda 27,s
    sta 5
    pea 0
    pea 0
    lda 7
    pha
    lda 5
    pha
    ldy #MM_OWNER
    lda [9],y
    pha
    ldy #MM_ATTRIBUTES
    lda [9],y
    pha
    lda 3
    pha
    lda 1
    pha
    ldx #$0902
    jsl $e10000
    bcs @allocation_failed
    pla
    sta 5
    pla
    sta 7
    ldy #MM_SIZE
    lda [9],y
    sta 23
    lda [5]
    sta 27
    ldy #2
    lda [5],y
    sta 29
    lda 23
    beq @copy_done
    and #$fffe
    pha
    ldy #0
    cmp #0
    beq @copy_tail
@copy:
    lda [1],y
    sta [27],y
    iny
    iny
    tya
    cmp 1,s
    bcc @copy
@copy_tail:
    pla
    cpy 23
    beq @copy_done
    sep #$20
.a8
    lda [1],y
    sta [27],y
    rep #$20
.a16
@copy_done:
    ldy #0
@transfer:
    lda [5],y
    sta [9],y
    iny
    iny
    cpy #16
    bcc @transfer
    lda #0
    ldy #14
@free_temp:
    sta [5],y
    dey
    dey
    bpl @free_temp
    ldx 5
    ldy 7
    jsl $fe0000+registry_note_free
    bra @finish
@allocation_failed:
    sta 5
    pla
    pla
    lda 5
    bra @finish
@empty:
    ldy #12
    lda [9],y
    and #1
    beq :+
    lda [9],y
    bit #4
    beq @clear_payload
    xba
    and #$ff
    ldy #14
    sta [9],y
    bra @clear_payload
:
    ldy #MM_ATTRIBUTES
    lda [9],y
    and #$c002
    jne @locked              ; Emptying changes the address of a pinned block.
    ldy #2
    lda [9],y
    ldy #14
    sta [9],y                ; Keep the fixed-bank hint for later regrowth.
@clear_payload:
    lda #0
    sta [9]
    ldy #2
    sta [9],y
    ldy #MM_SIZE
    sta [9],y
    ldy #MM_SIZE_HIGH
    sta [9],y
    lda #1
    ldy #12
    sta [9],y                ; Allocated-empty, distinct from a free record.
    lda #0
    bra @finish
@grow_commit:
    jsl $fe0000+alloc_hint_grow
@commit:
    lda 27,s
    ldy #MM_SIZE
    sta [9],y
    lda 29,s
    ldy #MM_SIZE_HIGH
    sta [9],y
    lda #0
    bra @finish
@locked:
    lda #$0204
    bra @finish
@memory:
    lda #$0201
@finish:
    finish_call 8
