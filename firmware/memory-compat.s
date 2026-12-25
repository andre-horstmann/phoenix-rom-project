.setcpu "65816"
.macpack longbranch
.export mm_native_dispatch
.import add_oom, remove_oom
.import block_move, total_mem, free_mem, real_free_mem, max_block
.import h_lock_all
.import purge_handle
.import hand_to_ptr
.import realloc_handle
.import new_handle, dispose_handle, dispose_all, purge_all, get_handle_size
.import set_handle_size, find_handle, compact_mem, h_lock, h_unlock, set_purge
.import ptr_to_hand, hand_to_hand, set_handle_id, unsupported_tool

; System 6's replacement MM prologue reaches ROM 01 here with native 8-bit
; M/X, X=function byte and one heap-bank byte over its helper/dispatcher RTLs.
; Restore a native private service frame, then dispatch against Phoenix's
; own master registry rather than Apple's linked-heap implementation.
.segment "ROM_MM_PATCH"
.a8
.i8
    php
    rep #$30
.a16
.i16
    cld
    txa
    and #$ff
    xba
    ora #2
    tax
    sep #$20
.a8
    lda 1,s
    and #$cf
    sta 8,s
    rep #$20
.a16
    tsc
    clc
    adc #7
    tcs
    plp
    jml $ff0000+mm_native_dispatch

.segment "TOOLBOX"
.a16
.i16
mm_native_dispatch:
    ; X is the native MM selector; preserve it and the caller's A/Y while
    ; selecting a near ROM target in constant time. RTS consumes only this
    ; synthesized address, leaving the service's original RTL/arguments.
    phx
    pha
    txa
    and #$ff
    cmp #2
    bne @unsupported
    txa
    xba
    and #$ff
    cmp #$31
    bcs @unsupported
    asl a
    tax
    lda f:$ff0000+mm_routes,x
    pha
    lda 5,s
    tax
    lda 1,s
    sta 5,s
    pla
    pla
    rts
@unsupported:
    pla
    plx
    jml $ff0000+unsupported_tool
mm_routes:
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr new_handle-1
    .addr realloc_handle-1
    .addr unsupported_tool-1
    .addr add_oom-1
    .addr remove_oom-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr dispose_handle-1
    .addr dispose_all-1
    .addr purge_handle-1
    .addr purge_all-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr get_handle_size-1
    .addr set_handle_size-1
    .addr find_handle-1
    .addr free_mem-1
    .addr max_block-1
    .addr total_mem-1
    .addr unsupported_tool-1
    .addr compact_mem-1
    .addr h_lock-1
    .addr h_lock_all-1
    .addr h_unlock-1
    .addr h_lock_all-1
    .addr set_purge-1
    .addr h_lock_all-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr ptr_to_hand-1
    .addr hand_to_ptr-1
    .addr hand_to_hand-1
    .addr block_move-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr unsupported_tool-1
    .addr real_free_mem-1
    .addr set_handle_id-1
