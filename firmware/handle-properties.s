.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.export purge_handle, check_handle, max_block
.export purge_payload
.export h_unlock, h_lock, h_lock_all, set_purge, set_handle_id, purge_all, mm_patch_entry
.export adapt_mm_patch, get_handle_size, hand_to_hand, block_move, total_mem, free_mem, real_free_mem
.import add_oom, remove_oom, mm_shut_down, free_mem_batch, alloc_scan_batch
.import validate_handle_long, set_handle_size, dispose_handle, dispose_all,block_move_fast
.include "handle-return.inc"
.include "handle-registry.inc"
.segment "TOOLBOX"
.a16
.i16
max_block:
    jml $fe0000+max_block_impl
check_handle:
    jml $ff0000+check_impl
h_lock_all:
    jml $fe0000+lock_all_impl
h_unlock:
    jml $ff0000+unlock_impl
h_lock:
    jml $ff0000+unlock_impl
set_purge:
    jml $ff0000+purge_impl
free_mem:
real_free_mem:
    jml $ff0000+free_mem_impl
total_mem:
    jml $ff0000+total_mem_impl
block_move:
    jml $ff0000+block_move_impl
hand_to_hand:
    jml $ff0000+copy_handles_impl
get_handle_size:
    jml $ff0000+size_impl
set_handle_id:
    jml $ff0000+id_impl
purge_handle:
    jml $ff0000+purge_one_impl
purge_all:
    jml $ff0000+purge_all_impl
; The System 6 ROM-01 MM patch enters this prologue with its own JSL return,
; the RAM dispatch RTL and the original caller RTL above the parameters.
; Its subsequent routines assume Apple's internal heap layout. Complete the
; supported operation against Phoenix records, consuming the first two RTLs.
mm_patch_entry:
    jml $fe0000+mm_patch_impl
.segment "ROM_MM_EXTRA"
mm_patch_impl:
    cpx #$0302
    beq @supported
    cpx #$0c02
    beq @supported
    cpx #$0d02
    beq @supported
    cpx #$1102
    beq @supported
    cpx #$1002
    beq @supported
    cpx #$1302
    beq @supported
    cpx #$1202
    beq @supported
    cpx #$1902
    beq @supported
    jml $ff0000+unsupported_tool
@supported:
    php
    cld                      ; Stack arithmetic is binary for direct native callers.
    sep #$20
    lda 1,s
    sta 7,s
    rep #$20
    tsc
    clc
    adc #6
    tcs
    plp
    cpx #$0302
    beq @shutdown
    cpx #$0c02
    beq @add_oom
    cpx #$0d02
    beq @remove_oom
    cpx #$1102
    beq @dispose_all
    cpx #$1002
    beq @dispose
    cpx #$1902
    beq @resize
    cpx #$1202
    bne :+
    jml $ff0000+purge_one_impl
:
    jml $ff0000+purge_all_impl
@shutdown:
    jml $ff0000+mm_shut_down
@add_oom:
    jml $ff0000+add_oom
@remove_oom:
    jml $ff0000+remove_oom
@dispose_all:
    jml $ff0000+dispose_all
@dispose:
    jml $ff0000+dispose_handle
@resize:
    jml $ff0000+set_handle_size
.import unsupported_tool
.segment "EXT_TOOLBOX"
; CheckHandle accepts registered live, empty and purged masters without mutation.
check_impl:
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
    cmp #$0202
    bne :+
    lda #0
:
    finish_call 4

unlock_impl:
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
    bcc @valid
    cmp #$0202               ; An allocated zero-size handle is still valid.
    bne @finish
@valid:
    ldy #MM_ATTRIBUTES
    lda 15,s                 ; Saved selector distinguishes Lock from Unlock.
    cmp #$2002
    beq @lock
    lda [9],y
    and #$7fff
    bra @store
@lock:
    lda [9],y
    ora #$8000
@store:
    sta [9],y
    lda #0
@finish:
    finish_call 4

; SetPurge(level, handle): change only bits 8/9, even on an empty handle.
purge_impl:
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
    bcc @valid
    cmp #$0202
    bne @finish
@valid:
    lda 27,s
    and #3
    xba
    sta 5
    ldy #MM_ATTRIBUTES
    lda [9],y
    and #$fcff
    ora 5
    sta [9],y
    lda #0
@finish:
    finish_call 6

; SetHandleID(newID, handle): zero queries without changing the owner.
; Return the original ID in the reserved result word, or zero on error.
id_impl:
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
    lda #0
    sta 29,s
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    jsl $ff0000+validate_handle_long
    bcc @valid
    cmp #$0202
    bne @finish
@valid:
    ldy #MM_OWNER
    lda [9],y
    sta 29,s
    lda 27,s
    beq @success
    sta [9],y
@success:
    lda #0
@finish:
    finish_call 6

; Explicit purging is permitted even when the interrupt-time no-move flag
; is set. Keep each master/owner/attribute record, releasing only its payload.
purge_all_impl:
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
    jeq @bad_id
    and #$0f00
    beq @wildcard
    lda #$ffff
    bra @mask
@wildcard:
    lda #$f0ff
@mask:
    sta 5
    stz 7
    first_record 9
@record:
    lda 9
    ora 11
    beq @done
    lda 11
    cmp #$e1
    bne @owner
    lda 9
    cmp #$1340
    bcc @owner
    cmp #$1400
    bcc @next
@owner:
    ldy #MM_OWNER
    lda [9],y
    and 5
    cmp 23,s
    bne @next
    jsr purge_payload
    bcc @next
    ldx 7
    bne @next
    sta 7
@next:
    next_record 9,1
    jmp @record
@done:
    lda 7
    bra @finish
@bad_id:
    lda #$0207
@finish:
    finish_call 2

purge_one_impl:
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
    bcc @valid
    cmp #$0202
    bne @finish
@valid:
    jsr purge_payload
@finish:
    finish_call 4

purge_payload:
    ldy #MM_SIZE
    lda [9],y
    iny
    iny
    ora [9],y
    beq @success
    ldy #MM_ATTRIBUTES
    lda [9],y
    bit #$c000
    bne @locked
    and #$0300
    beq @unpurgeable
    ; Empty-state flags: bit 0 allocated, bit 2 purged, bit 3 size high;
    ; high byte original bank, word 14 original size low. Future restoration
    ; can recover size/attributes/owner without retaining a payload collision.
    ldy #MM_SIZE_HIGH
    lda [9],y
    asl a
    asl a
    asl a
    ora #5
    sta 1
    ldy #2
    lda [9],y
    xba
    and #$ff00
    ora 1
    ldy #12
    sta [9],y
    ldy #MM_SIZE
    lda [9],y
    ldy #14
    sta [9],y
    lda #0
    sta [9]
    ldy #2
    sta [9],y
    ldy #MM_SIZE
    sta [9],y
    iny
    iny
    sta [9],y
@success:
    lda #0
    clc
    rts
@locked:
    lda #$0204
    sec
    rts
@unpurgeable:
    lda #$0205
    sec
    rts

; Native RAM SetHandleID already uses the public owner field at +6.
; Keep the hook used by SetTSPtr, without rewriting disk or user instructions.
adapt_mm_patch:
    rtl

size_impl:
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
    lda #0
    sta 27,s
    sta 29,s
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    jsl $ff0000+validate_handle_long
    bcc @resident
    cmp #$0202
    bne @finish
    ldy #12
    lda [9],y
    bit #4
    beq @success
    lsr a
    lsr a
    lsr a
    and #1
    sta 29,s
    ldy #14
    lda [9],y
    sta 27,s
    bra @success
@resident:
    ldy #MM_SIZE
    lda [9],y
    sta 27,s
    iny
    iny
    lda [9],y
    sta 29,s
@success:
    lda #0
@finish:
    finish_call 4

; HandToHand(source, destination, count). Resolve both masters and validate
; their resident ranges before any write. A full 64-KiB bank is representable.
copy_handles_impl:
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
    lda 27,s
    sta 9
    lda 29,s
    sta 11
    jsl $ff0000+validate_handle_long
    jcs @finish
.macro capacity
    ldy #MM_SIZE_HIGH
    lda [9],y
    cmp 25,s
    jcc @too_large
    bne :+
    ldy #MM_SIZE
    lda [9],y
    cmp 23,s
    jcc @too_large
:
.endmacro
    capacity
    lda [9]
    sta 5
    ldy #2
    lda [9],y
    sta 7
    lda 31,s
    sta 9
    lda 33,s
    sta 11
    jsl $ff0000+validate_handle_long
    jcs @finish
    capacity
    lda [9]
    sta 1
    ldy #2
    lda [9],y
    sta 3
    lda 23,s
    sta 9
    ora 25,s
    beq @success
    lda 25,s
    sta 11
    jsl $fe0000+block_move_fast
    jcs @success
    ; Distinct allocator ranges do not overlap. Still handle aliases in the
    ; public master pointers correctly, and allow a same-handle no-op copy.
    lda 3
    cmp 7
    bne @forward
    lda 5
    cmp 1
    bcc @forward
    beq @success
    sec
    sbc 1
    cmp 9
    bcs @forward
    ldy 9
    sep #$20
.a8
@backward:
    dey
    lda [1],y
    sta [5],y
    cpy #0
    bne @backward
    rep #$20
.a16
    bra @success
@forward:
    ldy #0
    sep #$20
.a8
@copy:
    lda [1],y
    sta [5],y
    iny
    cpy 9
    bne @copy
    rep #$20
.a16
@success:
    lda #0
    bra @finish
@too_large:
    lda #$0201               ; Defensive range bound, as for PtrToHand.
@finish:
    finish_call 12

; BlockMove(source, destination, count): 32-bit length, 24-bit addressing,
; overlap-safe in either direction, preserving native caller registers/DB.
block_move_impl:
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
    lda 31,s
    sta 1
    lda 33,s
    and #$ff
    sta 3
    lda 27,s
    sta 5
    lda 29,s
    and #$ff
    sta 7
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    ora 9
    jeq @success
    jsl $fe0000+block_move_fast
    jcs @success
    lda 7
    cmp 3
    bcc @forward
    bne @higher
    lda 5
    cmp 1
    bcc @forward
    jeq @success
@higher:
    lda 5
    sec
    sbc 1
    sta 23,s
    lda 7
    sbc 3
    cmp 11
    bcc @back
    bne @forward
    lda 23,s
    cmp 9
    bcs @forward
@back:
    lda 1
    clc
    adc 9
    sta 1
    lda 3
    adc 11
    and #$ff
    sta 3
    lda 5
    clc
    adc 9
    sta 5
    lda 7
    adc 11
    and #$ff
    sta 7
@back_byte:
    lda 1
    bne :+
    dec 3
    lda 3
    and #$ff
    sta 3
:
    dec 1
    lda 5
    bne :+
    dec 7
    lda 7
    and #$ff
    sta 7
:
    dec 5
    sep #$20
.a8
    lda [1]
    sta [5]
    rep #$20
.a16
    jsr @remaining
    bne @back_byte
    bra @success
@forward:
    sep #$20
.a8
    lda [1]
    sta [5]
    rep #$20
.a16
    inc 1
    bne :+
    inc 3
    lda 3
    and #$ff
    sta 3
:
    inc 5
    bne :+
    inc 7
    lda 7
    and #$ff
    sta 7
:
    jsr @remaining
    bne @forward
@success:
    lda #0
    finish_call 12
@remaining:
    lda 9
    bne :+
    dec 11
:
    dec 9
    lda 9
    ora 11
    rts

; Total physical RAM: contiguous fast banks plus the two slow-video banks.
total_mem_impl:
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
    jsr get_ram_limit
@known:
    clc
    adc #3
    sta 25,s
    lda #0
    sta 23,s
    finish_call 0

get_ram_limit:
    lda f:$e11000
    bne @done
    stz 1
    lda #$7f
    sta 3
@probe:
    lda [1]
    tax
    lda #$a55a
    sta [1]
    cmp [1]
    php
    txa
    sta [1]
    plp
    beq @found
    dec 3
    lda 3
    cmp #2
    bcs @probe
@found:
    lda 3
    sta f:$e11000
@done:
    rts

; Free memory in automatic allocation regions, less all live payloads and
; internal master pages. RealFreeMem additionally includes purgeable payloads.
free_mem_impl:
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
    jsr get_ram_limit
    sta 3                     ; Fast-bank capacity plus $14600 low-bank bytes.
    lda #$4600
    sta 1
    first_record 9
@record:
    lda 9
    ora 11
    beq @done
    jsl $fe0000+alloc_scan_batch
    jsl $fe0000+free_mem_batch
    next_record 9,1
    jmp @record
@done:
    lda 1
    sta 23,s
    lda 3
    sta 25,s
    lda #0
    finish_call 0

.segment "ROM_HANDLE_ALL"
.a16
.i16
; All-owner lock/unlock/purge operations share user-ID matching: AUX=0 is
; wildcard, otherwise match exactly. Walk only issued master links, covering
; empty/purged masters and dynamic pages, leaving other attribute bits intact.
lock_all_impl:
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
    beq @bad_id
    and #$0f00
    beq @wildcard
    lda #$ffff
    bra @mask
@wildcard:
    lda #$f0ff
@mask:
    sta 5
    lda 25,s
    and #3
    xba
    sta 7
    lda f:MM_HEAP_HEAD
    sta 9
    lda f:MM_HEAP_HEAD+2
    sta 11
@record:
    lda 9
    ora 11
    beq @done
    ldy #MM_OWNER
    lda [9],y
    and 5
    cmp 23,s
    bne @next
    ldy #MM_ATTRIBUTES
    ldx 15
    cpx #$2502
    beq @purge
    lda [9],y
    and #$7fff
    cpx #$2102
    bne @store
    ora #$8000
    bra @store
@purge:
    lda [9],y
    and #$fcff
    ora 7
@store:
    sta [9],y
@next:
    ldy #MM_NEXT
    lda [9],y
    tax
    iny
    iny
    lda [9],y
    sta 11
    stx 9
    bra @record
@bad_id:
    lda #$0207
    bra @finish
@done:
    lda #0
@finish:
    ldx 15
    cpx #$2502
    bne @lock_finish
    finish_call 4
@lock_finish:
    finish_call 2

.segment "ROM_MAX_BLOCK"
.a16
.i16
.include "event-frame.inc"
.import reserve_master_page
; Ask the allocator's placement-only search, without issuing a master,
; compacting, purging or changing payloads. Phoenix currently allocates at
; most one bank per handle, so the exact ceiling is 65536 bytes. Usually a
; free bank answers the first query; a fragmented heap needs 16 bisections.
max_block_impl:
    event_enter
    lda f:$e11030
    sta 17
    lda f:$e11032
    sta 19
    lda f:$e11034
    sta 21
    lda #0
    sta f:$e11030              ; Search every automatic allocation bank.
    sta 9
    lda #1
    sta 11
    jsr max_candidate
    bne @bisect
    stz 1
    lda #1
    sta 3
    bra @result
@bisect:
    stz 1
    lda #$ffff
    sta 5
@search:
    lda 1
    cmp 5
    bcs @word_result
    clc
    adc 5
    ror a
    adc #0                    ; Ceiling of the 17-bit sum divided by two.
    sta 9
    stz 11
    jsr max_candidate
    beq @fits
    lda 9
    dec a
    sta 5
    bra @search
@fits:
    lda 9
    sta 1
    bra @search
@word_result:
    stz 3
@result:
    lda 17
    sta f:$e11030
    lda 19
    sta f:$e11032
    lda 21
    sta f:$e11034
    lda 1
    sta 43,s
    lda 3
    sta 45,s
    lda #0
    event_finish 0
max_candidate:
    stz 15                    ; Automatic fast RAM, then fixed banks 0 and 1.
@bank:
    lda #0
    sta f:$e11030              ; Every size query starts with a fresh search.
    pea 0
    pea 0
    lda 11
    pha
    lda 9
    pha
    pea 1
    lda 15
    beq @automatic
    pea 1                     ; attrBank, with no compaction or purging.
    dec a
    pha
    bra @location
@automatic:
    pea 0
    pea 0
@location:
    pea 0
    jsl $ff0000+reserve_master_page
    sta 13
    pla
    pla
    lda 13
    beq @return
    lda 11
    bne @failed               ; A full bank cannot fit in protected low RAM.
    inc 15
    lda 15
    cmp #3
    bcc @bank
@failed:
    lda 13
@return:
    rts
