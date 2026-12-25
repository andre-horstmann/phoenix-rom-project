.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.export validate_handle_long, reserve_master_page,alloc_scan_batch
.export new_handle_impl, invalidate_alloc_hint, invalidate_alloc_proof
.import qd_forget_handle, registry_note_free, ordinary_alloc_batch, block_move_fast
.import init_oom, new_handle_retry
.export new_handle, ptr_to_hand, init_handles, dispose_all, dispose_handle

; 0: no placement hint; $FFFF: placement only; otherwise free lower bound+1.
; The proof interval is [lower bound, HINT_TOP), in ordinary HINT_BANK RAM.
HINT_VALID = $e11030
HINT_BANK = $e11032
HINT_TOP = $e11034
HEAP_BANK = $e11000
HEAP_TOP = $e11002
NEXT_HANDLE = $e11004
HANDLE_FIRST = $1100
HANDLE_GAP = $1200
HANDLE_SECOND = $1700
HANDLE_LIMIT = $2000
HANDLE_BANK = $e1
.include "handle-registry.inc"
; Common native Toolbox return frame: 12 locals, Y/X/D, P, RTL, 12 args.
; Restore the result before PLP, so IRQ clients cannot replace a shared error.
.include "handle-return.inc"

.segment "TOOLBOX"
.a8
.i8
init_handles:
    jsr init_oom
    lda #0
    sta f:MM_HEAP_HEAD
    sta f:MM_HEAP_HEAD+1
    sta f:MM_HEAP_HEAD+2
    sta f:MM_HEAP_HEAD+3
    sta f:HEAP_BANK
    sta f:HEAP_BANK+1
    sta f:HINT_VALID
    sta f:HINT_VALID+1
    sta f:$e11038
    sta f:$e11039
    sta f:$e1133a
    sta f:$e1133b
    sta f:$e1133e
    sta f:$e1133f
    sta f:REGISTRY_COUNT
    sta f:REGISTRY_COUNT+1
    sta f:NEXT_HANDLE
    lda #>HANDLE_FIRST
    sta f:NEXT_HANDLE+1
    lda #$ff
    sta f:$e11334
    sta f:$e11335
    sta f:HEAP_TOP
    sta f:HEAP_TOP+1
    rts

.a16
.i16
new_handle:
    jml $ff0000+new_handle_retry
ptr_to_hand:
    jml $ff0000+ptr_to_hand_impl
dispose_all:
    jml $ff0000+dispose_all_impl
dispose_handle:
    jml $ff0000+dispose_handle_impl
invalidate_alloc_hint:
    php
    pha
    lda #0
    sta f:HINT_VALID
    pla
    plp
    rtl
invalidate_alloc_proof:
    php
    pha
    lda f:HINT_VALID
    beq :+
    lda #$ffff
    sta f:HINT_VALID
:
    pla
    plp
    rtl
validate_handle_long:
    jml $ff0000+validate_handle_impl
reserve_master_page:
    jml $ff0000+reserve_page_impl

.segment "EXT_TOOLBOX"
.macro handle_enter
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
.endmacro
new_handle_impl:
    handle_enter
    jsr choose_payload
    jcs @error
    jsl $ff0000+registry_allocate
    jcs @error
    pha                       ; Transaction flags; D-relative arguments stay fixed.
    stx 35
    sty 37
    bit #2
    beq @ready
    jsr choose_payload         ; New internal page may occupy the first candidate.
    jcc @ready
    sta 1
    pla
    ldx 35
    ldy 37
    jsl $ff0000+registry_cancel
    lda 1
    jmp @error
@ready:
    pla
    lda 35
    sta 9
    lda 37
    sta 11
@commit:
    ; Only metadata changes. In-place registration must preserve loaded code.
    lda 1
    sta [9]
    sta f:HEAP_TOP            ; Last committed address, not a collision cursor.
    ldy #2
    lda 3
    sta [9],y
    ldy #MM_SIZE
    lda 31
    sta [9],y
    ldy #MM_SIZE_HIGH
    lda 33
    sta [9],y
    ldy #MM_OWNER
    lda 29
    sta [9],y
    ldy #MM_ATTRIBUTES
    lda 27
    sta [9],y
    lda 31
    ora 33
    bne @live_state
    lda #1
    ldy #12
    sta [9],y                ; Allocated-empty, never mistaken for a free master.
    lda 25
    and #$ff
    ldy #14
    sta [9],y                ; Preserve the fixed-bank hint for later regrowth.
    bra @result
@live_state:
    lda #0
    ldy #12
    sta [9],y
    ldy #14
    sta [9],y
@result:
    lda #0
    jmp @finish
@error:
    stz 35
    stz 37
@finish:
    finish_call 12

; Private placement-only entry used to reserve a new locked master page.
; It has the NewHandle argument/result frame but does not require a master.
reserve_page_impl:
    handle_enter
    jsr choose_payload
    bcs @error
    lda 1
    sta 35
    lda 3
    sta 37
    lda #0
    bra @finish
@error:
    stz 35
    stz 37
@finish:
    finish_call 12

; Placement is a pure search apart from caching installed RAM. D points at
; the standard handle frame, so nested JSRs and transaction pushes are safe.
choose_payload:
    pea $ffff                 ; Nearest visited interval above the candidate.
    pea 1                     ; Proven free lower bound + 1 for this candidate.
    lda 31
    ora 33
    jeq @empty_prepare
    lda 33
    jeq @size_ok
    cmp #1
    jne @memory_error
    lda 31                  ; A complete 64 KiB bank is also representable.
    jne @memory_error
    bra @size_ok
@empty_prepare:
    stz 1
    stz 3
    lda #HANDLE_BANK
    sta 11
    jmp @success            ; Empty masters do not require a payload or probe.
@size_ok:
    ; Discover contiguous installed fast RAM once, restoring every probe word.
    ; Requested resident ranges themselves are never probed or cleared.
    lda f:HEAP_BANK
    jne @discovered
    lda #$007f
    sta 3
    stz 1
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
    jeq @save_bank
    dec 3
    lda 3
    cmp #2
    jcs @probe
    jmp @memory_error
@save_bank:
    lda 3
    sta f:HEAP_BANK
@discovered:
    lda 27
    and #3
    jeq @automatic
    lda 25
    and #$ff00
    jne @attribute_error
    lda 25
    sta 3
    bra @bank_check
@automatic:
    lda f:HINT_VALID
    beq @first_bank
    lda f:HINT_BANK
    bra @automatic_bank
@first_bank:
    lda f:HEAP_BANK
@automatic_bank:
    sta 3
@bank_check:
    lda 3
    cmp #$e0
    jeq @special
    cmp #$e1
    jeq @special
    cmp #$0080
    jcs @memory_error
    cmp f:HEAP_BANK
    jeq @fast_ok
    jcs @memory_error
@fast_ok:
    cmp #2
    jcs @bank_ready
@special:
    lda 27
    bit #8                    ; No-special-memory conflicts with these banks.
    jne @memory_error
@bank_ready:
    lda 27
    bit #2
    jeq @start_bank
    lda 23
    sta 1                     ; Exact addresses must never be rounded.
    lda 27
    bit #4
    jeq @candidate
    lda 1
    and #$ff
    jne @attribute_error
    jmp @candidate
@start_bank:
    ; Automatic bank-zero placement stays below the native system stack area.
    lda 3
    jeq @bank_zero
    cmp #1
    jeq @bank_one
    cmp #$e0
    jcs @slow_bank
    lda #0                    ; Exclusive top $10000 in ordinary fast banks.
    bra @top
@bank_zero:
    ; Fixed bank-zero blocks (application stacks/direct pages) grow upward.
    ; Movable tool work areas retain the downward allocation policy.
    lda 27
    bit #$4000
    beq :+
    lda #$0800
    sta 1
    jmp @candidate
:
    lda #$9a00
    bra @top
@bank_one:
    lda #$bc00
    bra @top
@slow_bank:
    lda #$c000
@top:
    sta 5
    lda 33
    jeq @small_block
    lda 5
    jne @no_fit               ; Full-bank requests fit only ordinary fast RAM.
    stz 1
    bra @candidate
@small_block:
    lda f:HINT_VALID
    beq @uncached_top
    lda 3
    cmp f:HINT_BANK
    bne @uncached_top
    lda f:HINT_TOP
    sta 5
@uncached_top:
    lda 5
    sec
    sbc 31
    sta 1
    lda 5
    jeq @align                ; Borrow from $10000 is intentional here.
    jcc @no_fit
    lda 1
@align:
    lda 1
    and #$fff0
    sta 1
    lda 27
    bit #4
    jeq @candidate
    lda 1
    and #$ff00
    sta 1
@candidate:
    lda #$ffff
    sta 3,s
    lda #1
    sta 1,s
    lda 33
    jeq @end_small
    lda 1
    jne @no_fit
    stz 5
    lda #1
    sta 7
    bra @bounds
@end_small:
    lda 1
    clc
    adc 31
    sta 5
    lda #0
    adc #0
    sta 7
    jeq @bounds
    lda 5
    jne @no_fit               ; A request may end at $10000, never cross it.
@bounds:
    lda 3
    cmp #2
    jcc @low_bank_bounds
    cmp #$e0
    jcc @scan_start
    lda 1
    cmp #$2000
    jcc @no_fit
    bra @special_end
@low_bank_bounds:
    lda 1
    cmp #$0800
    jcc @no_fit
@special_end:
    lda 3
    bne :+
    lda 27
    and #$4002
    cmp #$4000
    bne :+
    lda 7
    jne @no_fit
    lda 5
    cmp #$9a01
    jcs @no_fit
:
    lda 7
    jne @no_fit
    lda 5
    cmp #$c001
    jcs @no_fit               ; Exclude I/O, ROM and private firmware storage.
@scan_start:
    ; The last complete scan proved this half-open ordinary-RAM interval
    ; empty. Consecutive downward allocations can consume it without another
    ; registry walk. Growth/compaction invalidate the proof before moving data.
    lda f:HINT_VALID
    jeq @full_scan
    cmp #$ffff
    jeq @full_scan
    dec a
    cmp 1
    bcc :+
    jne @full_scan
:
    lda 3
    cmp f:HINT_BANK
    jne @full_scan
    lda 7
    jne @full_scan
    lda 5
    cmp f:HINT_TOP
    jcc @cached_fit
    jne @full_scan
@cached_fit:
    lda f:HINT_VALID
    sta 1,s
    jmp @success
@full_scan:
    first_record 9
    ; Ordinary RAM has no main/aux shadow aliases. Reject other banks before
    ; loading size/state and doing the general shadow-aware collision check.
    jsl $fe0000+alloc_scan_batch
@scan:
    lda 9
    ora 11
    jeq @success
    cpx #0
    beq @batch_record
    jsl $fe0000+ordinary_alloc_batch
    jcs @overlap
    jmp @advance_record
@batch_record:
    cpx #0
    beq @check_size
    ldy #2
    lda [9],y
    cmp 3
    jne @next_record
@check_size:
    cpx #0
    bne @load_size
    ; Only the special/low-bank search is unbatched. Main/aux aliases differ
    ; by exactly E0; ordinary fast-bank payloads cannot collide with them.
    ldy #2
    lda [9],y
    eor 3
    beq @load_size
    cmp #$e0
    jne @next_record
@load_size:
    ldy #MM_SIZE
    lda [9],y
    iny
    iny
    ora [9],y
    jeq @next_record          ; Disposed records no longer occupy data ranges.
    cpx #0
    jne @ordinary_same_bank    ; Issued ordinary-bank batch already matched bank.
    ; Conservatively pair main/aux with their slow-memory shadow aliases.
    lda 3
    cmp #$e0
    bcc :+
    and #1
:
    pha
    ldy #2
    lda [9],y
    cmp #$e0
    bcc :+
    and #1
:
    cmp 1,s
    jeq @same_bank
    pla
    jmp @next_record
@same_bank:
    pla
@ordinary_same_bank:
    lda 7
    jne @record_end
    lda [9]
    cmp 5
    jcs @next_record          ; Existing start >= candidate exclusive end.
@record_end:
    ldy #MM_SIZE_HIGH
    lda [9],y
    jne @overlap              ; Existing full-bank allocation.
    ldy #MM_SIZE
    lda [9],y
    clc
    adc [9]
    jcs @overlap              ; Existing exclusive end is $10000.
    cmp 1
    bcc @below
    bne @overlap
@below:
    inc a                     ; Record end <= candidate start: tighten proof.
    cmp 1,s
    jcc @next_record
    sta 1,s
    jmp @next_record
@overlap:
    lda 27
    bit #2
    jne @memory_error
    lda 33
    jne @no_fit
    lda 3
    jne @downward
    lda 27
    bit #$4000
    jeq @downward
    ldy #MM_SIZE_HIGH
    lda [9],y
    jne @no_fit
    ldy #MM_SIZE
    lda [9],y
    clc
    adc [9]
    jcs @no_fit
    clc
    adc #15
    jcs @no_fit
    and #$fff0
    sta 1
    lda 27
    bit #4
    beq :+
    lda 1
    clc
    adc #$ff
    jcs @no_fit
    and #$ff00
    sta 1
:
    ; Upward bank-zero placement may keep scanning when every visited
    ; interval is either below the new start or starts at/above its new end.
    cpx #0
    jeq @restart_candidate
    lda 1
    clc
    adc 31
    jcs @no_fit
    cmp #$9a01
    jcs @no_fit
    cmp 3,s
    jcc @continue_scan
    jeq @continue_scan
    jmp @candidate
@downward:
    lda [9]
    sec
    sbc 31
    jcc @no_fit
    and #$fff0
    sta 1                     ; Search the next gap below this live record.
    lda 27
    bit #4
    beq :+
    lda 1
    and #$ff00
    sta 1
:
    ; In ordinary RAM, already visited records were above the old candidate
    ; or ended at/below the recorded free lower edge. If the lower candidate
    ; still clears that edge, none can collide with it: keep the cursor.
    ; Crossing the proved edge requires a full restart.
    ; Every relevant interval, including the conservative main/aux shadow
    ; pair, contributed to the same lower bound. If the lower candidate
    ; clears that bound, previously visited records cannot collide with it.
    ; Re-enter normal bounds checks near either special-memory floor.
    lda 3
    cmp #2
    bcc @special_floor
    cmp #$80
    bcc @proof_ready
@special_floor:
    lda 1
    cmp #$2000
    bcc @restart_candidate
@proof_ready:
    cpx #0
    beq @restart_candidate
    lda 1,s
    dec a
    cmp 1
    bcc @continue_scan
    beq @continue_scan
@restart_candidate:
    jmp @candidate
@continue_scan:
    lda 1
    clc
    adc 31
    sta 5
    stz 7
    jmp @next_record
@next_record:
    cpx #0
    beq @advance_record
    dex
    beq @advance_record
    lda 9
    clc
    adc #MM_RECORD_SIZE
    sta 9
    jmp @scan                 ; Resume through the same alias-aware batch scan.
@advance_record:
    next_record 9,1
    jsl $fe0000+alloc_scan_batch
    jmp @scan
@no_fit:
    lda f:HINT_VALID
    beq @no_hint_retry
    lda 3
    cmp f:HINT_BANK
    bne @no_hint_retry
    lda #0
    sta f:HINT_VALID
    lda 27
    and #3
    bne :+
    lda f:HEAP_BANK
    sta 3
:
    jmp @start_bank
@no_hint_retry:
    lda 27
    and #3
    jne @memory_error
    lda 3
    cmp #2
    jeq @memory_error
    dec 3
    jmp @start_bank
@success:
    lda 27
    bit #2
    bne @exact_hint
    lda 3
    cmp #2
    bcc @result
    cmp #$80
    bcs @result
    sta f:HINT_BANK
    lda 1
    sta f:HINT_TOP
    beq @invalidate
    lda 1,s
    bra @hint
@invalidate:
    lda #0
@hint:
    sta f:HINT_VALID
    bra @result
@exact_hint:
    lda 3
    cmp f:HINT_BANK
    bne @result
    jsl $ff0000+invalidate_alloc_proof
@result:
    pla
    pla
    lda #0
    clc
    rts
@attribute_error:
    pla
    pla
    lda #$0208
    sec
    rts
@memory_error:
    pla
    pla
    lda #$0201
    sec
    rts

ptr_to_hand_impl:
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
    sta 9                     ; Master pointer
    lda 29,s
    sta 11
    jsr validate_handle
    jcs @done
    lda 25,s                  ; Length high
    bne @too_large
    ldy #MM_SIZE_HIGH
    lda [9],y
    bne @capacity_ok
    ldy #MM_SIZE
    lda [9],y
    cmp 23,s                  ; Length low
    bcc @too_large
@capacity_ok:
    lda [9]
    sta 5
    ldy #2
    lda [9],y
    sta 7
    lda 31,s
    sta 1
    lda 33,s
    sta 3
    lda 23,s
    sta 9
    ldy #0
    cpy 9
    beq @success
    stz 11
    jsl $fe0000+block_move_fast
    jcs @success
    sep #$20
.a8
@copy:
    lda [1],y
    sta [5],y
    iny
    cpy 9
    bcc @copy
    rep #$20
.a16
@success:
    lda #0
    bra @done
@bad_handle:
    lda #$0206
    bra @done
@too_large:
    lda #$0201
@done:
    finish_call 12

; DisposeAll honors AUX=0 as a wildcard; locked/fixed blocks are also freed.
; Size zero marks a free record. Data is left intact; IDs are not deleted.
dispose_all_impl:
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
    jeq @bad_owner
    and #$0f00
    beq @wildcard
    lda #$ffff
    bra @mask
@wildcard:
    lda #$f0ff
@mask:
    sta 5
    first_record 1
@record:
    lda 1
    ora 3
    jeq @success
    lda 3
    cmp #$e1
    bne @owner
    lda 1
    cmp #$1340
    bcc @owner
    cmp #$1400
    bcc @next                  ; Internal pool descriptors are never user-owned.
@owner:
    lda 1
    sta 9
    lda 3
    sta 11
    jsl $fe0000+alloc_scan_batch
    jsl $fe0000+dispose_owner_scan
    bcc @next
    lda 1
    sta 9
    lda 3
    sta 11
    jsl $ff0000+qd_forget_handle
    ldx 9
    ldy 11
    jsl $fe0000+registry_note_free
    lda #0
    ldy #14
@clear:
    sta [1],y
    dey
    dey
    bpl @clear
@next:
    next_record 1,1
    jmp @record
@bad_owner:
    lda #$0207
    bra @finish
@success:
    lda #0
@finish:
    finish_call 2

; Both public handle regions contain fixed-size records; the private-state gap
; must never pass validation, even when the high-water mark is in pool two.
validate_handle:
    jsr validate_record
    bcs @invalid
    ldy #MM_SIZE
    lda [9],y
    iny
    iny
    ora [9],y
    bne @valid
    ldy #12
    lda [9],y
    and #1
    bne @empty
    bra @invalid
@valid:
    lda #0
    clc
    rts
@empty:
    lda #$0202
    sec
    rts
@invalid:
    lda #$0206
    sec
    rts

validate_record:
    ldx #9
    jsl $ff0000+registry_validate
    rts

dispose_handle_impl:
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
    jsr validate_record
    bcs @finish
    jsl $ff0000+qd_forget_handle
    ldx 9
    ldy 11
    jsl $fe0000+registry_note_free
    lda #0
    ldy #14
@clear:
    sta [9],y
    dey
    dey
    bpl @clear
@finish:
    finish_call 4


validate_handle_impl:
    jsr validate_handle
    rtl

.segment "ROM_HANDLE_HINTS"
.export alloc_hint_grow
; Successful in-place resize: start1/bank3, desired exclusive end23/high25.
; A block above the interval cannot consume free bytes below it. A block
; growing up from below tightens only the proven lower edge; failed or moved
; resizes never enter here. Placement remains available when proof is lost.
alloc_hint_grow:
    lda 3
    cmp f:HINT_BANK
    bne @done
    lda f:HINT_VALID
    beq @done
    cmp #$ffff
    beq @done
    lda 1
    cmp f:HINT_TOP
    bcs @done
    lda 25
    bne @invalidate
    lda 23
    cmp f:HINT_TOP
    bcs @invalidate
    lda f:HINT_VALID
    dec a
    cmp 23
    bcs @done
    lda 23
    inc a
    sta f:HINT_VALID
@done:
    rtl
@invalidate:
    lda #$ffff
    sta f:HINT_VALID
    rtl

; The collision search owns an issued cursor at D+9/11. Return the number
; of records through the end of its contiguous issued range, never through
; the private legacy gap, catalog descriptors or an unissued page slot.
; A/Y/flags clobbered; all cursor/candidate words and registry bounds preserved.
alloc_scan_batch:
    ldx #1
    lda 11
    cmp #$e1
    bne @dynamic
    lda 9
    cmp #$1200
    bcc @first_pool
    cmp #$1700
    bcc @done
    lda f:NEXT_HANDLE
    bra @exclusive_end
@first_pool:
    lda f:NEXT_HANDLE
    cmp #$1200
    bcc @exclusive_end
    lda #$1200
@exclusive_end:
    sec
    sbc 9
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    tax
    rtl
@dynamic:
    cmp f:$e11334
    bne @done
    lda 9
    cmp f:$e11336
    bcc @done
    cmp f:$e11338
    bcc @cached
    bne @done
@cached:
    lda f:$e11338
    sec
    sbc 9
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    inc a
    tax
@done:
    rtl

.segment "ROM_DISPOSE_SCAN"
; Search one complete issued batch, keeping mutations in DisposeAll itself.
; Parent: cursor1/3, owner mask5; original owner argument at23,S.
dispose_owner_scan:
    phb
    txa
    tay
    ldx 1
    lda 3
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
@record:
    lda a:MM_OWNER,x
    and 5
    cmp 27,s
    beq @found
    dey
    beq @done
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @record
@found:
    stx 1
    plb
    sec
    rtl
@done:
    stx 1
    plb
    clc
    rtl
