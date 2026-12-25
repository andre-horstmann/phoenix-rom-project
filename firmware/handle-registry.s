.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.export registry_first, registry_next, registry_validate, registry_allocate, registry_cancel
.import reserve_master_page, registry_free_order
COUNT = $e11330
TABLE = $e11340
LIMIT = $e11400
LEGACY_NEXT = $e11004
ITER_BANK = $e11334
ITER_START = $e11336
ITER_LAST = $e11338
MAY_HAVE_FREE = $e1133a
FREE_MASTER = $e1133c
FREE_BANK = $e1133e
.segment "EXT_TOOLBOX"
.a16
.i16
; Cursor helpers take X = offset of a long pointer in the caller's direct page.
; Own locals: parent pointer 1/3, cursor 5/7, catalog limit 15; scratch 9..14.
.macro cursor_enter
    phx
    phy
    phd
    tsc
    sec
    sbc #16
    tcs
    tcd
    lda 17,s
    clc
    adc 21,s
    sta 1
    stz 3
    lda [1]
    sta 5
    ldy #2
    lda [1],y
    sta 7
.endmacro
.macro cursor_leave error
    lda 5
    sta [1]
    ldy #2
    lda 7
    sta [1],y
    tsc
    clc
    adc #16
    tcs
    pld
    ply
    plx
    lda #error
    .if error
        sec
    .else
        clc
    .endif
    rtl
.endmacro
registry_first:
    cursor_enter
    jsr first
    cursor_leave 0
first:
    lda f:LEGACY_NEXT
    cmp #$1100
    beq first_catalog
    lda #$1100
    sta 5
    lda #$e1
    sta 7
    rts
first_catalog:
    lda f:COUNT
    beq end_cursor
    lda #$1340
    sta 5
    lda #$e1
    sta 7
    rts
end_cursor:
    stz 5
    stz 7
    rts

registry_next:
    ; Repeated iteration within an issued dynamic page needs no service
    ; frame or catalog scan. Bounds are refreshed only by the slow path.
    pha
    phy
    lda 2,x
    cmp f:ITER_BANK
    bne @slow
    lda 0,x
    cmp f:ITER_START
    bcc @slow
    cmp f:ITER_LAST
    bcs @slow
    clc
    adc #MM_RECORD_SIZE
    sta 0,x
    ply
    pla
    lda #0
    clc
    rtl
@slow:
    ply
    pla
    cursor_enter
    jsr advance_cursor
    cursor_leave 0
advance_cursor:
    ; Free-master scans own an issued cursor, like registry_next. Stay inside
    ; the proven page without locating its descriptor for every live record.
    lda 7
    cmp f:ITER_BANK
    bne @uncached
    lda 5
    cmp f:ITER_START
    bcc @uncached
    cmp f:ITER_LAST
    bcs @uncached
    clc
    adc #MM_RECORD_SIZE
    sta 5
    rts
@uncached:
    lda 7
    cmp #$e1
    jne @page_record
    lda 5
    cmp #$1340
    bcc @legacy
    cmp #$1400
    bcs @legacy
    tax
    lda f:$e1000c,x           ; Descriptor's issued-record count.
    beq @next_catalog
    lda f:$e10002,x
    sta 7
    lda f:$e10000,x
    sta 5
    bra @done
@legacy:
    lda 5
    clc
    adc #MM_RECORD_SIZE
    cmp #$1200
    bne :+
    lda #$1700
:
    sta 5
    cmp f:LEGACY_NEXT
    bcc @done
    jsr first_catalog
    bra @done
@page_record:
    jsr locate_page
    bcs @end
    jsr cache_page
    lda f:$e1000c,x
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc f:$e10000,x
    sta 9
    lda 5
    clc
    adc #MM_RECORD_SIZE
    sta 5
    cmp 9
    bne @done
@next_catalog:
    txa
    clc
    adc #16
    sta 5
    jsr catalog_limit
    cmp 15
    bcs @end
    lda #$e1
    sta 7
    bra @done
@end:
    jsr end_cursor
@done:
    rts

catalog_limit:
    pha
    lda f:COUNT
    asl a
    asl a
    asl a
    asl a
    clc
    adc #$1340
    sta 15
    pla
    rts

; Find the dynamic page containing an issued cursor; X becomes its descriptor.
locate_page:
    jsr catalog_limit
    ldx #$1340
@scan:
    cpx 15
    bcs @bad
    lda f:$e10002,x
    cmp 7
    bne @next
    lda 5
    sec
    sbc f:$e10000,x
    bcc @next
    sta 9
    lda f:$e1000c,x
    asl a
    asl a
    asl a
    asl a
    asl a
    cmp 9
    beq @next
    bcc @next
    clc
    rts
@next:
    txa
    clc
    adc #16
    tax
    bra @scan
@bad:
    sec
    rts

; X is the backing descriptor and D+7 its bank; preserve all cursor fields.
cache_page:
    lda 7
    sta f:ITER_BANK
    lda f:$e10000,x
    sta f:ITER_START
    lda f:$e1000c,x
    dec a
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc f:$e10000,x
    sta f:ITER_LAST
    rts

registry_validate:
    ; Legacy masters have fixed bounds/alignment, so validating them needs
    ; neither a private stack frame nor catalog scratch storage.
    lda 2,x
    cmp #$e1
    bne @slow_validate
    lda 0,x
    cmp #$1100
    bcc @invalid_fast
    cmp f:LEGACY_NEXT
    bcs @invalid_fast
    cmp #$1200
    bcc @aligned_fast
    cmp #$1700
    bcc @invalid_fast
@aligned_fast:
    and #MM_RECORD_SIZE-1
    bne @invalid_fast
    lda #0
    clc
    rtl
@invalid_fast:
    lda #$0206
    sec
    rtl
@slow_validate:
    ; Cache bounds of issued masters, never just the 8-KiB backing extent.
    ; Old bounds remain conservative when allocation extends a page; cancel
    ; and reset invalidate them before an issued range can become smaller.
    lda 2,x
    cmp f:ITER_BANK
    bne @validate_frame
    lda 0,x
    cmp f:ITER_START
    bcc @validate_frame
    cmp f:ITER_LAST
    bcc @cached_alignment
    bne @validate_frame
@cached_alignment:
    sec
    sbc f:ITER_START
    and #MM_RECORD_SIZE-1
    bne @invalid_fast
    lda #0
    clc
    rtl
@validate_frame:
    cursor_enter
    lda 7
    cmp #$e1
    bne @dynamic
    lda 5
    cmp #$1100
    bcc @bad
    cmp f:LEGACY_NEXT
    bcs @bad
    cmp #$1200
    bcc @aligned
    cmp #$1700
    bcc @bad
@aligned:
    and #MM_RECORD_SIZE-1
    bne @bad
    bra @good
@dynamic:
    jsr locate_page
    bcs @bad
    lda 9
    and #MM_RECORD_SIZE-1
    bne @bad
    jsr cache_page
@good:
    cursor_leave 0
@bad:
    cursor_leave $0206

; Allocate one public master. A=reservation flags (1=new high-water slot,
; 2=new backing page), X/Y=long master address, carry clear on success.
; Backing descriptors are locked, private and included in collision scans.
registry_allocate:
    phd
    tsc
    sec
    sbc #16
    tcs
    tcd
    lda f:MAY_HAVE_FREE
    jeq @fresh
    lda f:FREE_BANK
    beq @scan_first
    sta 7
    lda f:FREE_MASTER
    sta 5
    lda #0
    sta f:FREE_BANK
    lda f:MAY_HAVE_FREE
    cmp #2
    beq @single_free
    cmp #3
    beq @single_free
    ; A previous complete prefix scan consumed this master. No disposal or
    ; cancellation has happened since, so resume after it in catalog order.
    jsr advance_cursor
    bra @free
@single_free:
    ldy #MM_SIZE
    lda [5],y
    iny
    iny
    ora [5],y
    ldy #12
    ora [5],y
    bne @scan_first
    lda f:MAY_HAVE_FREE
    cmp #3
    beq @reuse
    lda #0
    sta f:MAY_HAVE_FREE
    bra @reuse
@scan_first:
    jsr first
@free:
    lda 5
    ora 7
    beq @exhausted
    ldy #MM_SIZE
    lda [5],y
    iny
    iny
    ora [5],y
    ldy #12
    ora [5],y
    beq @reuse
    jsr advance_cursor
    bra @free
@reuse:
    lda f:MAY_HAVE_FREE
    beq @reuse_ready
    ; Preserve the scan frontier, not a live/free assertion about this record.
    ; Any disposal or cancellation discards it before new free slots appear.
    lda 5
    sta f:FREE_MASTER
    lda 7
    sta f:FREE_BANK
    lda #1
    sta f:MAY_HAVE_FREE
@reuse_ready:
    stz 15
    jmp @mark
@exhausted:
    lda #0
    sta f:MAY_HAVE_FREE
@fresh:
    lda f:LEGACY_NEXT
    cmp #$2000
    bcs @dynamic
    sta 5
    lda #$e1
    sta 7
    lda 5
    clc
    adc #MM_RECORD_SIZE
    cmp #$1200
    bne :+
    lda #$1700
:
    sta f:LEGACY_NEXT
    lda #1
    sta 15
    jmp @mark
@dynamic:
    jsr catalog_limit
    ldx #$1340
@space:
    cpx 15
    bcs @grow
    lda f:$e1000c,x
    cmp #MM_MASTER_PAGE_SIZE/MM_RECORD_SIZE
    bcc @slot
    txa
    clc
    adc #16
    tax
    bra @space
@slot:
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc f:$e10000,x
    sta 5
    lda f:$e10002,x
    sta 7
    lda f:$e1000c,x
    inc a
    sta f:$e1000c,x
    lda #1
    sta 15
    jmp @mark
@grow:
    cpx #$1400
    jcs @memory
    lda f:$e100cb
    and #$ff
    jne @memory
    pea 0
    pea 0
    pea 0
    pea MM_MASTER_PAGE_SIZE
    pea $ffff
    pea $d018
    pea 0
    pea 0
    jsl $ff0000+reserve_master_page
    jcs @allocation_failed
    pla
    sta 5
    pla
    sta 7
    lda #0
    ldy #MM_MASTER_PAGE_SIZE-2
@clear_page:
    sta [5],y
    dey
    dey
    bpl @clear_page
    lda f:COUNT
    asl a
    asl a
    asl a
    asl a
    clc
    adc #$1340
    tax
    lda 5
    sta f:$e10000,x
    lda 7
    sta f:$e10002,x
    lda #MM_MASTER_PAGE_SIZE
    sta f:$e10008,x
    lda #0
    sta f:$e1000a,x
    sta f:$e1000e,x
    lda #$ffff
    sta f:$e10006,x
    lda #$d018
    sta f:$e10004,x
    lda #1
    sta f:$e1000c,x
    lda f:COUNT
    inc a
    sta f:COUNT
    lda #3
    sta 15
@mark:
    lda 15
    and #1
    beq @clear_prefix
    lda f:MM_HEAP_HEAD
    sta 9
    lda f:MM_HEAP_HEAD+2
    sta 11
    ldy #MM_NEXT
    lda 9
    sta [5],y
    iny
    iny
    lda 11
    sta [5],y
    ldy #MM_PREVIOUS
    lda #0
    sta [5],y
    iny
    iny
    sta [5],y
    lda 9
    ora 11
    beq @publish_head
    ldy #MM_PREVIOUS
    lda 5
    sta [9],y
    iny
    iny
    lda 7
    sta [9],y
@publish_head:
    lda 5
    sta f:MM_HEAP_HEAD
    lda 7
    sta f:MM_HEAP_HEAD+2
@clear_prefix:
    lda #0
    ldy #14
@clear_record:
    sta [5],y
    dey
    dey
    bpl @clear_record
    lda #1
    ldy #12
    sta [5],y                 ; Temporary allocated-empty reservation.
    ldx 5
    ldy 7
    tsc
    clc
    adc #16
    tcs
    lda 15
    pld
    clc
    rtl
@allocation_failed:
    pla
    pla
@memory:
    tsc
    clc
    adc #16
    tcs
    pld
    lda #$0201
    sec
    rtl

; Cancel a reservation if recomputing the payload after pool growth failed.
; A=reservation flags, X/Y=master. Caller holds IRQs masked throughout.
registry_cancel:
    pha
    phd
    tsc
    sec
    sbc #16
    tcs
    tcd
    stx 5
    sty 7
    lda 19,s
    and #1
    beq @clear
    ldy #MM_NEXT
    lda [5],y
    sta f:MM_HEAP_HEAD
    sta 9
    iny
    iny
    lda [5],y
    sta f:MM_HEAP_HEAD+2
    sta 11
    ora 9
    beq @unlinked
    lda #0
    ldy #MM_PREVIOUS
    sta [9],y
    iny
    iny
    sta [9],y
@unlinked:
    lda 7
    cmp #$e1
    bne @dynamic
    lda 5
    sta f:LEGACY_NEXT
    bra @clear
@dynamic:
    jsr locate_page
    bcs @clear
    lda f:$e1000c,x
    dec a
    sta f:$e1000c,x
    lda 19,s
    and #2
    beq @clear
    lda f:COUNT
    dec a
    sta f:COUNT
    lda #0
    ldy #8
@clear_descriptor:
    sta f:$e10000,x
    inx
    inx
    dey
    bne @clear_descriptor
@clear:
    lda #0
    sta f:FREE_BANK
    lda #$ffff
    sta f:ITER_BANK
    lda #1
    sta f:MAY_HAVE_FREE
    lda #0
    ldy #14
@word:
    sta [5],y
    dey
    dey
    bpl @word
    tsc
    clc
    adc #16
    tcs
    pld
    pla
    rtl

; MAY_HAVE_FREE: 0=none, 1=unknown/frontier, 2=sole free, 3=earliest plus holes.
; A frontier proves that every issued record through FREE_MASTER was occupied
; after the last allocation. Later frees preserve that prefix; earlier frees
; replace it with the earliest free slot in catalog order. Every reused slot
; is independently checked before allocation.
.export registry_note_free
.segment "ROM_HANDLE_HINTS"
registry_note_free:
    jml $fe0000+registry_free_order
