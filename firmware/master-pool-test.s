.setcpu "65816"
.macpack longbranch
.import test_compatibility
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro take
    good
    pla
    sta $c0
    pla
    sta $c2
.endmacro
.macro handle
    lda $c2
    pha
    lda $c0
    pha
.endmacro
.macro empty owner
    pea 0
    pea 0
    pea 0
    pea 0
    pea owner
    pea 0
    pea 0
    pea 0
    call $0902
.endmacro
.macro stage n
    lda #n
    sta f:$000360
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    tsc
    sta saved_stack
    call $0102
    good
    lda $0302
    jne constrained
    jsr test_scan_order
    jsr test_free_cursor
    jsr test_free_interval
    jsr test_metadata
    jsr test_tool_exits
    jsr test_sizes_and_copies
    jsr test_dispose_bridges
    jsr test_window_status
    jsr test_compatibility
    stage 1
    stz allocated
@fill:
    empty $4101
    take
    ldx allocated
    txa
    asl a
    asl a
    tax
    lda $c0
    sta $4000,x
    lda $c2
    sta $4002,x
    lda [$c0]
    jne failed
    ldy #2
    lda [$c0],y
    jne failed
    inc allocated
    lda allocated
    cmp #600
    jcc @fill
    stage 2
    ; A cached dynamic page must accept the last issued master, excluding the
    ; aligned but unissued slot immediately after it inside the backing page.
    handle
    call $1e02
    good
    lda $c2
    pha
    lda $c0
    clc
    adc #32
    pha
    call $1e02
    jcc failed
    cmp #$0206
    jne failed
    ; Default WAPT queries must remain independent of the populated catalog.
    pea $ffff
    pea $ffff
    pea 0
    pea $0c
    call $0c01
    good
    pla
    jne failed
    pla
    jne failed
    pea $ffff
    call $060e
    good
    pla
    jne failed
    ; Internal backing pages participate in exact-address collision checks.
    pea 0
    pea 0
    pea 0
    pea 16
    pea $4501
    pea $4013
    lda f:$e11342
    pha
    lda f:$e11340
    pha
    call $0902
    jcc failed
    cmp #$0201
    jne failed
    pla
    jne failed
    pla
    jne failed
    lda f:$e11330
    cmp #3
    jne failed
    lda f:$e11004
    cmp #$2000
    jne failed
    ; Resize/copy/lookup a handle from the first dynamic page.
    lda $4140
    sta $c0
    lda $4142
    sta $c2
    cmp #$e1
    jeq failed
    ; Owner and purge metadata also work on a dynamically allocated master.
    pea 0
    pea $4501
    handle
    call $3002
    good
    pla
    cmp #$4101
    jne failed
    pea 0
    pea $4101
    handle
    call $3002
    good
    pla
    cmp #$4501
    jne failed
    pea $ffff
    handle
    call $2402
    good
    pea 0
    handle
    call $2402
    good
    pea 0
    pea 16
    handle
    call $1902
    good
    pea 0
    pea pattern
    handle
    pea 0
    pea 16
    call $2802
    good
    jsr verify
    pea $ffff
    pea $ffff
    handle
    call $1802
    good
    pla
    cmp #16
    jne failed
    pla
    jne failed
    lda $c0
    sta copy_source
    lda $c2
    sta copy_source+2
    lda $4144
    sta $c0
    sta copy_target
    lda $4146
    sta $c2
    sta copy_target+2
    pea 0
    pea 16
    handle
    call $1902
    good
    lda copy_source+2
    pha
    lda copy_source
    pha
    handle
    pea 0
    pea 16
    call $2a02
    good
    jsr verify
    lda copy_source
    sta $c0
    lda copy_source+2
    sta $c2
    jsr verify
    pea 0
    pea 0
    lda $c6
    pha
    lda $c4
    clc
    adc #15
    pha
    call $1a02
    good
    pla
    cmp $c0
    jne failed
    pla
    cmp $c2
    jne failed
    stage 3
    handle
    call $2002
    good
    pea 1
    pea 0
    handle
    call $1902
    jcc failed
    cmp #$0204
    jne failed
    handle
    call $2202
    good
    pea 0
    pea 32
    handle
    call $1902
    good
    jsr verify
    call $1f02
    good
    jsr verify
    ; MMStartUp must find code whose master itself lives in the second page.
    lda $c0
    sta $cc
    lda $c2
    sta $ce
    lda $4540
    sta $c0
    lda $4542
    sta $c2
    pea 0
    pea 64
    handle
    call $1902
    good
    pea 0
    pea owner_thunk
    handle
    pea 0
    pea owner_thunk_end-owner_thunk
    call $2802
    good
    lda [$c0]
    sta $c4
    ldy #2
    lda [$c0],y
    sta $c6
    phk
    per @owner_return-1
    jml [$00c4]
@owner_return:
    good
    lda f:$000380
    cmp #$4101
    jne failed
    lda $cc
    sta $c0
    lda $ce
    sta $c2
    ; Bad alignment and private descriptors are not public handles.
    lda $c2
    pha
    lda $c0
    inc a
    pha
    call $1002
    jcc failed
    cmp #$0206
    jne failed
    pea $e1
    pea $1340
    call $1002
    jcc failed
    cmp #$0206
    jne failed
    stage 4
    pea $ffff
    call $1102
    good
    lda f:$e11330
    cmp #3
    jne failed
    jsr verify
    pea $4101
    call $1102
    good
    lda f:$e11330
    cmp #3
    jne failed
    ; Reuse holes across both old and new storage without allocating a new page.
    stz allocated
@legacy:
    empty $4201
    take
    inc allocated
    lda allocated
    cmp #80
    bcc @legacy
    empty $4201
    take
    lda $c0
    cmp $4140
    jne failed
    lda $c2
    cmp $4142
    jne failed
    lda f:$e11330
    cmp #3
    jne failed
    pea $4201
    call $1102
    good
    stage 5
    jmp passed

; Keep all Fast-RAM payload space allocated, except one 8-KiB bank-4 gap
; in fixture 1. Pool growth must not consume that gap and then publish a
; failing user allocation. Fixture 2 leaves no gap at all.
constrained:
    ; Isolate a six-bank automatic heap on either RAM size. Reserving every
    ; physical 8-MiB bank would itself grow the master catalog before this
    ; fixture reaches its intended first-page rollback boundary.
    lda #7
    sta f:$e11000
    stage 10
    stz allocated
    lda #2
    sta bank
@bank:
    lda bank
    cmp #4
    bne @reserve
    lda $0302
    cmp #1
    beq @next_bank
@reserve:
    pea 0
    pea 0
    pea 1
    pea 0
    pea $4301
    pea $c019
    lda bank
    pha
    pea 0
    call $0902
    take
    inc allocated
@next_bank:
    inc bank
    lda f:$e11000
    cmp bank
    bcs @bank
    lda $0302
    cmp #1
    bne @fill_records
    pea 0
    pea 0
    pea 0
    pea $e000
    pea $4301
    pea $c013
    pea 4
    pea $2000
    call $0902
    take
    inc allocated
@fill_records:
    empty $4301
    take
    inc allocated
    lda allocated
    cmp #80
    bcc @fill_records
    lda #$cafe
    sta f:$042000
    lda #$beef
    sta f:$04fffe
    stage 11
    pea 0
    pea 0
    pea 0
    lda $0302
    cmp #2
    beq @empty_request
    lda #$2000
    bra @request_size
@empty_request:
    lda #0
@request_size:
    pha
    pea $4401
    pea $8019
    pea 4
    pea 0
    call $0902
    jcc failed
    cmp #$0201
    jne failed
    pla
    jne failed
    pla
    jne failed
    lda f:$e11330
    jne failed
    lda f:$e11004
    cmp #$2000
    jne failed
    lda f:$042000
    cmp #$cafe
    jne failed
    lda f:$04fffe
    cmp #$beef
    jne failed
    ; Free one existing master and prove a canceled pool did not stay reserved.
    pea $e1
    pea $1fe0
    call $1002
    good
    lda $0302
    cmp #1
    bne @empty_retry
    pea 0
    pea 0
    pea 0
    pea $2000
    pea $4401
    pea $8019
    pea 4
    pea 0
    call $0902
    take
    lda [$c0]
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    bra @retry_done
@empty_retry:
    empty $4401
    take
@retry_done:
    lda $c0
    cmp #$1fe0
    jne failed
    lda $c2
    cmp #$e1
    jne failed
    lda f:$e11330
    jne failed
    stage 12
passed:
    tsc
    cmp saved_stack
    jne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@stop:
    bra @stop
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
@fail:
    bra @fail
.a16
verify:
    lda [$c0]
    sta $c4
    ldy #2
    lda [$c0],y
    sta $c6
    ldy #14
@word:
    lda [$c4],y
    cmp pattern,y
    jne failed
    dey
    dey
    bpl @word
    rts
owner_thunk:
    pea 0
    call $0202
    php
    pha
    lda 4,s
    sta f:$000380
    pla
    plp
    tax
    pla
    txa
    rtl
owner_thunk_end:
pattern: .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
saved_stack: .word 0
allocated: .word 0
bank: .word 0

; Metadata and public RAM-tool exit regressions, before pool stress fixtures.
.macro mid value, old
    pea 0
    pea value
    handle
    call $3002
    good
    pla
    cmp #old
    jne failed
.endmacro
.macro mnew owner, attrs
    pea 0
    pea 0
    pea 0
    pea 16
    pea owner
    pea attrs
    pea 0
    pea 0
    call $0902
    take
.endmacro
.macro mlevel level
    pea level
    handle
    call $2402
    good
.endmacro

test_metadata:
    stage $30
    tsc
    sta metadata_stack
    ; An allocated empty master can change/query owner without a payload.
    empty $4101
    take
    mid 0, $4101
    mid $ffff, $4101
    mid 0, $ffff
    mid $5101, $ffff
    pea $4101
    call $1102
    good
    mid 0, $5101             ; Former owner's DisposeAll cannot dispose it.
    mlevel $ffff
    ldy #4
    lda [$c0],y
    cmp #$0300
    jne failed
    pea $5101
    call $1102
    good
    pea $beef
    pea 0
    handle
    call $3002
    jcc failed
    cmp #$0206
    jne failed
    pla
    jne failed
    pea $beef
    pea $ffff
    pea 0
    pea 0
    call $3002
    jcc failed
    cmp #$0206
    jne failed
    pla
    jne failed
    ; Metadata changes under foreign D/DB preserve the payload and attributes.
    mnew $4101, $8008
    lda [$c0]
    sta metadata_payload
    ldy #2
    lda [$c0],y
    sta metadata_payload+2
    lda metadata_payload
    sta $c4
    lda metadata_payload+2
    sta $c6
    lda #$abcd
    sta [$c4]
    pea 0
    pea $5201
    handle
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    call $3002
    good
    pla
    cmp #$4101
    jne failed
    tdc
    cmp #$240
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
    mlevel 5
    ldy #4
    lda [$c0],y
    cmp #$8108
    jne failed
    lda [$c4]
    cmp #$abcd
    jne failed
    handle
    call $2202
    good
    ; Purging releases the resident range while retaining the master and owner.
    pea $5201
    call $1302
    good
    lda [$c0]
    ldy #2
    ora [$c0],y
    jne failed
    mid 0, $5201
    lda $c0
    sta metadata_master
    lda $c2
    sta metadata_master+2
    pea 0
    pea 0
    pea 0
    pea 16
    pea $5301
    pea $401b
    lda metadata_payload+2
    pha
    lda metadata_payload
    pha
    call $0902
    take
    handle
    call $1002
    good
    lda metadata_master
    sta $c0
    lda metadata_master+2
    sta $c2
    pea 0
    pea 16
    handle
    call $1902
    good
    lda [$c0]
    ldy #2
    ora [$c0],y
    jeq failed
    mid 0, $5201
    pea 0
    call $1302
    jcc failed
    cmp #$0207
    jne failed
    ; A purged whole-bank handle can regrow in its original fixed bank.
    pea 0
    pea 0
    pea 1
    pea 0
    pea $5401
    pea $0109
    pea 4
    pea 0
    call $0902
    take
    pea $5401
    call $1302
    good
    pea 0
    pea 16
    handle
    call $1902
    good
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    ; A locked/unpurgeable block does not prevent purging eligible siblings.
    call $0102
    good
    mnew $4101, $8108
    lda $c0
    sta metadata_locked
    lda $c2
    sta metadata_locked+2
    lda [$c0]
    sta metadata_payload
    mnew $4101, $0008
    mnew $4101, $0108
    pea $4101
    call $1302
    jcc failed
    cmp #$0204
    jne failed
    lda [$c0]
    ldy #2
    ora [$c0],y
    jne failed
    lda metadata_locked
    sta $c4
    lda metadata_locked+2
    sta $c6
    lda [$c4]
    cmp metadata_payload
    jne failed
    ; AUX zero matches every auxiliary ID of the same base owner only.
    call $0102
    good
    mnew $4101, $0108
    lda $c0
    sta metadata_locked
    lda $c2
    sta metadata_locked+2
    mnew $4201, $0108
    lda $c0
    sta metadata_master
    lda $c2
    sta metadata_master+2
    mnew $4102, $0108
    pea $4001
    call $1302
    good
    lda [$c0]
    ldy #2
    ora [$c0],y
    jeq failed
    lda metadata_locked
    sta $c4
    lda metadata_locked+2
    sta $c6
    lda [$c4]
    ldy #2
    ora [$c4],y
    jne failed
    lda metadata_master
    sta $c4
    lda metadata_master+2
    sta $c6
    lda [$c4]
    ldy #2
    ora [$c4],y
    jne failed
    ; Register a direct-owner RAM accessor like the System 6 MM patch.
    ; User registration and a nearly matching implementation remain untouched.
    empty $5501
    take
    pea $8000
    pea 2
    pea 0
    pea owner_patch_fpt
    call $0a01
    good
    lda owner_patch+4
    cmp #6
    jne failed
    lda #1
    sta owner_patch+18       ; Different error-return instruction operand.
    pea 0
    pea 2
    pea 0
    pea owner_patch_fpt
    call $0a01
    good
    lda owner_patch+4
    cmp #6
    jne failed
    stz owner_patch+18
    pea 0
    pea 2
    pea 0
    pea owner_patch_fpt
    call $0a01
    good
    lda owner_patch+4
    cmp #6
    jne failed
    mid 0, $5501
    mid $5601, $5501
    mid 0, $5601
    ; Restore ROM roots before invalidating the allocator-owned RAM tables.
    jsl $fe0000
    good
    tsc
    cmp metadata_stack
    jne failed
    rts

; Invoke ROM-01's MM prologue with the same three RTLs as the RAM patch.
mm_patch_client:
    phk
    pea @dispatch-1
    jsl $e11688
    jmp failed               ; The complete operation returns to the caller.
@dispatch:
    rtl

test_tool_exits:
    stage $31
    tsc
    sta metadata_stack
    stz strip_index
@case:
    ldx strip_index
    lda strip_counts,x
    sta strip_bytes
    pea $beef                ; Result/sentinel must remain above stripped args.
    tax
    beq @call
    sep #$20
.a8
    lda #$5a
@args:
    pha
    dex
    bne @args
    rep #$20
.a16
@call:
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    jsl strip_success
    jcs failed
    cmp #0
    jne failed
    php
    sep #$20
.a8
    pla
    and #$0c
    cmp #$0c
    jne failed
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
    tdc
    cmp #$240
    jne failed
    lda #0
    tcd
    pla
    cmp #$beef
    jne failed
    tsc
    cmp metadata_stack
    jne failed
    inc strip_index
    inc strip_index
    lda strip_index
    cmp #strip_counts_end-strip_counts
    jcc @case
    ; Busy stripping decrements once, preserves error and removes eight bytes.
    sep #$20
.a8
    lda #1
    sta f:$e100ff
    rep #$20
.a16
    stz strip_callback_seen
    pea 0                    ; SchAddTask Boolean result.
    pea 0
    pea strip_callback
    call $0907
    good
    pla
    cmp #$ff
    jne failed
    pea $beef
    pea 1
    pea 2
    pea 3
    pea 4
    jsl busy_strip_error
    jcc failed
    cmp #$1234
    jne failed
    pla
    cmp #$beef
    jne failed
    sep #$20
.a8
    lda f:$e100ff
    jne failed
    rep #$20
.a16
    lda strip_callback_seen
    cmp #1
    jne failed
    ; The fixed ROM 01 exit consumes the same public eight-byte frame.
    pea $beef
    pea 1
    pea 2
    pea 3
    pea 4
    jsl fixed_strip_error
    jcc failed
    cmp #$0301
    jne failed
    pla
    cmp #$beef
    jne failed
    mnew $4501, $0108
    pea $4501
    ldx #$1302
    jsl mm_patch_client
    good
    lda [$c0]
    ldy #2
    ora [$c0],y
    jne failed
    mid 0, $4501
    mnew $4502, $8108
    pea $4502
    ldx #$1302
    jsl mm_patch_client
    jcc failed
    cmp #$0204
    jne failed
    lda [$c0]
    ldy #2
    ora [$c0],y
    jeq failed
    pea 0
    ldx #$1302
    jsl mm_patch_client
    jcc failed
    cmp #$0207
    jne failed
    call $0102
    good
    tsc
    cmp metadata_stack
    jne failed
    rts
strip_success:
    phk
    pea @dispatch-1
    lda f:strip_bytes
    tay
    ldx #0
    jml $e10184
@dispatch:
    rtl
busy_strip_error:
    phk
    pea @dispatch-1
    ldx #$1234
    ldy #8
    jml $e10180
@dispatch:
    rtl
fixed_strip_error:
    phk
    pea @dispatch-1
    ldx #$0301
    ldy #2                   ; Fixed eight-byte exit must not use this as length.
    jml $feffdd
@dispatch:
    rtl
strip_counts: .word 0,1,2,4,8,14,255,256
strip_counts_end:
metadata_stack: .word 0
metadata_master: .dword 0
metadata_payload: .dword 0
metadata_locked: .dword 0
strip_index: .word 0
strip_bytes: .word 0

; A minimal direct owner query/update using the public RAM tool's stack ABI.
owner_patch:
    phd
    tsc
    tcd
    ldy #6                  ; Legacy ROM-01 private owner field offset.
    lda [9],y
    sta 15                  ; Previous ID stack result.
    lda 13                  ; New ID parameter.
    beq @query
    sta [9],y
@query:
    pld
    ldx #0
    ldy #6
    jml $e10184
owner_patch_boot:
    rtl
owner_patch_fpt:
    .dword $31, owner_patch_boot-1
    .repeat $2e
        .dword 0
    .endrepeat
    .dword owner_patch-1

strip_callback:
    lda #1
    sta f:strip_callback_seen
    ldx #$dead
    ldy #$beef
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    lda #$abcd
    rtl
strip_callback_seen: .word 0

.macro size_is low, high
    pea $ffff
    pea $ffff
    handle
    call $1802
    good
    pla
    cmp #low
    jne failed
    pla
    cmp #high
    jne failed
.endmacro
.macro transfer low, high
    lda copy_source+2
    pha
    lda copy_source
    pha
    lda copy_target+2
    pha
    lda copy_target
    pha
    pea high
    pea low
    call $2a02
.endmacro
.macro save_master where
    lda $c0
    sta where
    lda $c2
    sta where+2
.endmacro
.macro load_master where
    lda where
    sta $c0
    lda where+2
    sta $c2
.endmacro

test_sizes_and_copies:
    stage $32
    tsc
    sta copy_stack
    empty $6101
    take
    size_is 0, 0
    pea $ffff
    pea $ffff
    pea 0
    pea 0
    call $1802
    jcc failed
    cmp #$0206
    jne failed
    pla
    jne failed
    pla
    jne failed
    ; Keep a guard above the source so aliases remain inside its RAM bank.
    mnew $6101, $0008
    mnew $6101, $0008
    save_master copy_source
    size_is 16, 0
    pea 0
    pea pattern
    handle
    pea 0
    pea 16
    call $2802
    good
    mnew $6201, $0008
    save_master copy_target
    jsr remember_target
    lda #$5a5a
    ldy #0
@seed:
    sta [$c4],y
    iny
    iny
    cpy #16
    bcc @seed
    ; A zero-length copy leaves the destination unchanged.
    transfer 0, 0
    good
    lda [$c4]
    cmp #$5a5a
    jne failed
    transfer 7, 0
    good
    lda [$c4]
    cmp #$0100
    jne failed
    ldy #4
    lda [$c4],y
    cmp #$0504
    jne failed
    ldy #6
    lda [$c4],y
    cmp #$5a06
    jne failed
    ldy #14
    lda [$c4],y
    cmp #$5a5a
    jne failed
    ; Bounds failures must be atomic, and preserve both handles' sizes.
    transfer 17, 0
    jcc failed
    cmp #$0201
    jne failed
    ldy #6
    lda [$c4],y
    cmp #$5a06
    jne failed
    size_is 16, 0
    transfer 16, 0
    good
    jsr verify
    ; The source and destination masters remain stable under foreign D/DB.
    lda copy_source+2
    pha
    lda copy_source
    pha
    lda copy_target+2
    pha
    lda copy_target
    pha
    pea 0
    pea 16
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    call $2a02
    good
    cpx #$2a02
    jne failed
    tdc
    cmp #$240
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
    jsr verify
    ; Aliased public pointers need backward and forward memmove semantics.
    load_master copy_source
    lda [$c0]
    sta $c4
    ldy #2
    lda [$c0],y
    sta $c6
    load_master copy_target
    lda $c4
    clc
    adc #2
    sta [$c0]
    ldy #2
    lda $c6
    sta [$c0],y
    transfer 8, 0
    good
    ldy #2
    lda [$c4],y
    cmp #$0100
    jne failed
    ldy #8
    lda [$c4],y
    cmp #$0706
    jne failed
    ; Restore the source pattern and copy in the opposite direction.
    load_master copy_source
    pea 0
    pea pattern
    handle
    pea 0
    pea 16
    call $2802
    good
    lda copy_target+2
    pha
    lda copy_target
    pha
    handle
    pea 0
    pea 8
    call $2a02
    good
    lda [$c4]
    cmp #$0302
    jne failed
    ldy #6
    lda [$c4],y
    cmp #$0908
    jne failed
    load_master copy_target
    lda copy_original
    sta [$c0]
    ldy #2
    lda copy_original+2
    sta [$c0],y
    ; Valid empty sources/destinations and invalid masters fail without writes.
    load_master copy_source
    pea 0
    pea 0
    handle
    call $1902
    good
    size_is 0, 0
    transfer 0, 0
    jcc failed
    cmp #$0202
    jne failed
    size_is 0, 0
    pea 0
    pea 0
    lda copy_target+2
    pha
    lda copy_target
    pha
    pea 0
    pea 1
    call $2a02
    jcc failed
    cmp #$0206
    jne failed
    ; The ROM-01 patched resize bridge grows, preserves content and errors.
    load_master copy_target
    pea 0
    pea 32
    handle
    ldx #$1902
    jsl mm_patch_client
    good
    size_is 32, 0
    jsr verify
    handle
    call $2002
    good
    pea 1
    pea 0
    handle
    ldx #$1902
    jsl mm_patch_client
    jcc failed
    cmp #$0204
    jne failed
    size_is 32, 0
    call $0102
    good
    ; Full 64-KiB copies exercise low-word rollover and logical purged sizes.
    pea 0
    pea 0
    pea 1
    pea 0
    pea $6101
    pea $0109
    pea 4
    pea 0
    call $0902
    take
    save_master copy_source
    size_is 0, 1
    pea 0
    pea 0
    pea 1
    pea 0
    pea $6201
    pea $0109
    pea 5
    pea 0
    call $0902
    take
    save_master copy_target
    ldx #0
@full_seed:
    txa
    eor #$a55a
    sta f:$040000,x
    inx
    inx
    bne @full_seed
    transfer 0, 1
    good
    ldx #0
@full_verify:
    txa
    eor #$a55a
    cmp f:$050000,x
    jne failed
    inx
    inx
    bne @full_verify
    ; Self-copy remains valid at full-bank length.
    lda copy_source+2
    pha
    lda copy_source
    pha
    lda copy_source+2
    pha
    lda copy_source
    pha
    pea 1
    pea 0
    call $2a02
    good
    pea $6101
    call $1302
    good
    load_master copy_source
    size_is 0, 1
    transfer 1, 0
    jcc failed
    cmp #$0202
    jne failed
    load_master copy_target
    size_is 0, 1
    call $0102
    good
    tsc
    cmp copy_stack
    jne failed
    rts
remember_target:
    lda [$c0]
    sta $c4
    sta copy_original
    ldy #2
    lda [$c0],y
    sta $c6
    sta copy_original+2
    rts
copy_source: .dword 0
copy_target: .dword 0
copy_original: .dword 0
copy_stack: .word 0

; Public RAM MM prologue disposal: two extra RTL frames above the caller.
test_dispose_bridges:
    stage $33
    tsc
    sta disposal_stack
    pea 0
    pea 0
    pea 0
    pea 16
    pea $6101
    pea $c01b
    pea 4
    pea $6000
    call $0902
    take
    save_master disposed_master
    lda #$a55a
    sta f:$046000
    handle
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    ldx #$1002
    jsl mm_patch_client
    good
    cpx #$1002
    jne failed
    tdc
    cmp #$240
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
    ; Data is retained; the exact resident range and the master are reusable.
    lda f:$046000
    cmp #$a55a
    jne failed
    pea 0
    pea 0
    pea 0
    pea 16
    pea $6201
    pea $401b
    pea 4
    pea $6000
    call $0902
    take
    lda $c0
    cmp disposed_master
    jne failed
    lda $c2
    cmp disposed_master+2
    jne failed
    handle
    ldx #$1002
    jsl mm_patch_client
    good
    handle
    ldx #$1002
    jsl mm_patch_client
    good                     ; Historical disposed slots are idempotent.
    pea 0
    pea 0
    ldx #$1002
    jsl mm_patch_client
    jcc failed
    cmp #$0206
    jne failed
    empty $6101
    take
    handle
    ldx #$1002
    jsl mm_patch_client
    good
    mnew $6101, $0108
    pea $6101
    call $1302
    good
    handle
    ldx #$1002
    jsl mm_patch_client
    good                     ; Purged masters must release their retained state.
    empty $6201
    take
    lda $c0
    cmp disposed_master
    jne failed
    call $0102
    good
    ; DisposeAll strips one owner word, supports AUX wildcard and ignores pins.
    mnew $6a01, $c018
    save_master disposed_master
    mnew $6b01, $8018
    save_master disposed_second
    mnew $6a02, $8018
    save_master disposed_survivor
    pea $6001
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    ldx #$1102
    jsl mm_patch_client
    good
    cpx #$1102
    jne failed
    tdc
    cmp #$240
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
    load_master disposed_master
    jsr expect_disposed
    load_master disposed_second
    jsr expect_disposed
    load_master disposed_survivor
    size_is 16, 0
    pea 0
    ldx #$1102
    jsl mm_patch_client
    jcc failed
    cmp #$0207
    jne failed
    size_is 16, 0
    pea $6a02
    ldx #$1102
    jsl mm_patch_client
    good
    jsr expect_disposed
    call $0102
    good
    tsc
    cmp disposal_stack
    jne failed
    rts
expect_disposed:
    pea $ffff
    pea $ffff
    handle
    call $1802
    jcc failed
    cmp #$0206
    jne failed
    pla
    jne failed
    pla
    jne failed
    rts

test_window_status:
    stage $34
    tsc
    sta disposal_stack
    ; No Window Manager StartUp has occurred. A status query returns NIL.
    pea $ffff
    call $060e
    good
    pla
    jne failed
    ; The largest default WAPT slot must not alias the master-page catalog.
    lda f:$e11330
    sta window_pool_count
    pea 0
    pea $0e
    pea 0
    pea $2400
    call $0d01
    good
    pea $ffff
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    sed
    call $060e
    good
    cpx #$060e
    jne failed
    cpy #0
    jne failed
    pla
    cmp #$2400
    jne failed
    tdc
    cmp #$240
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
    lda f:$e11330
    cmp window_pool_count
    jne failed
    pea 0
    pea $0e
    pea 0
    pea 0
    call $0d01
    good
    pea $ffff
    call $060e
    good
    pla
    jne failed
    tsc
    cmp disposal_stack
    jne failed
    rts
disposal_stack: .word 0
disposed_master: .dword 0
disposed_second: .dword 0
disposed_survivor: .dword 0
window_pool_count: .word 0

; A live block below the cached free interval can grow upward. Subsequent
; allocations must honor that new end, also after the first cached-size fit.
test_free_interval:
    stage $37
    pea 0
    pea 0
    pea 0
    pea $20
    pea $4501
    pea $0003
    pea 4
    pea $1000
    call $0902
    take
    save_master interval_low
    pea 0
    pea 0
    pea 0
    pea $8000
    pea $4501
    pea $0001
    pea 4
    pea 0
    call $0902
    take
    lda [$c0]
    cmp #$8000
    jne failed
    jsr interval_take
    lda [$c0]
    cmp #$7fe0
    jne failed
    load_master interval_low
    pea 0
    pea $6fc0
    handle
    call $1902
    good
    lda [$c0]
    cmp #$1000
    jne failed
    jsr interval_take
    lda [$c0]
    cmp #$7fc0
    jne failed
    jsr interval_take
    lda [$c0]
    cmp #$0fe0
    jne failed
    ; A fixed reservation within the gap must invalidate its free proof.
    pea 0
    pea 0
    pea 0
    pea $20
    pea $4501
    pea $0003
    pea 4
    pea $0fa0
    call $0902
    take
    jsr interval_take
    lda [$c0]
    cmp #$0fc0
    jne failed
    jsr interval_take
    lda [$c0]
    cmp #$0f80
    jne failed
    call $0102
    good
    rts
interval_take:
    pea 0
    pea 0
    pea 0
    pea $20
    pea $4501
    pea $0001
    pea 4
    pea 0
    call $0902
    take
    rts
interval_low: .dword 0

; A downward collision can cross a previously visited lower allocation. The
; search must revisit that range; continuing the scan would overlap live RAM.
test_scan_order:
    stage $38
    stz scan_order
@order:
    lda scan_order
    beq :+
    lda #$f000
    bra @first
:
    lda #$d000
@first:
    sta scan_address
    jsr scan_fixed
    lda scan_order
    beq :+
    lda #$d000
    bra @second
:
    lda #$f000
@second:
    sta scan_address
    jsr scan_fixed
    lda #$a55a
    sta f:$04d000
    lda #$5aa5
    sta f:$04f000
    pea 0
    pea 0
    pea 0
    lda scan_order
    beq :+
    lda #$1801
    bra @size
:
    lda #$1800
@size:
    pha
    pea $4501
    lda scan_order
    beq :+
    lda #5
    bra @attributes
:
    lda #1
@attributes:
    pha
    pea 4
    pea 0
    call $0902
    take
    lda [$c0]
    ldx scan_order
    beq :+
    cmp #$b700
    bra @result
:
    cmp #$b800
@result:
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    lda f:$04d000
    cmp #$a55a
    jne failed
    lda f:$04f000
    cmp #$5aa5
    jne failed
    call $0102
    good
    inc scan_order
    lda scan_order
    cmp #2
    jcc @order
    rts
scan_fixed:
    pea 0
    pea 0
    pea 0
    pea $1000
    pea $4501
    pea 3
    pea 4
    lda scan_address
    pha
    call $0902
    take
    rts
scan_address: .word 0
scan_order: .word 0

; Free-master scans resume in original registry order. A new disposal before
; that frontier must invalidate it, including disposal of a just-reused slot.
test_free_cursor:
    stage $39
    ldx #0
@allocate:
    phx
    empty $4501
    take
    plx
    lda $c0
    sta cursor_masters,x
    lda $c2
    sta cursor_masters+2,x
    inx
    inx
    inx
    inx
    cpx #20
    bcc @allocate
    load_master cursor_masters
    handle
    call $1002
    good
    load_master cursor_masters+8
    handle
    call $1002
    good
    load_master cursor_masters+16
    handle
    call $1002
    good
    empty $4501
    take
    lda $c0
    cmp cursor_masters
    jne failed
    load_master cursor_masters+4
    handle
    call $1002
    good
    empty $4501
    take
    lda $c0
    cmp cursor_masters+4
    jne failed
    empty $4501
    take
    lda $c0
    cmp cursor_masters+8
    jne failed
    load_master cursor_masters
    handle
    call $1002
    good
    empty $4501
    take
    lda $c0
    cmp cursor_masters
    jne failed
    empty $4501
    take
    lda $c0
    cmp cursor_masters+16
    jne failed
    call $0102
    good
    rts
cursor_masters: .res 20,0
