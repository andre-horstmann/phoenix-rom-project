.setcpu "65816"
.macpack longbranch
.export test_compatibility
.include "handle-return.inc"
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
.macro stage n
    lda #n
    sta f:$000360
.endmacro
.macro oom n, p
    pea 0
    pea p
    call n
.endmacro
test_compatibility:
    tsc
    sta saved_stack
    stage 51
    ; Missing disk-tool queries leave their result area and stack intact.
    pea $a55a
    call $04fa
    jcc failed
    cmp #2
    jne failed
    pla
    cmp #$a55a
    jne failed
    ; Version queries must honor the writable System 6 QuickDraw vector.
    lda f:$e01f14
    sta saved_vector
    lda f:$e01f16
    sta saved_vector+2
    lda #(.lobyte(version_patch) << 8) | $5c
    sta f:$e01f14
    lda #.hibyte(version_patch)
    sta f:$e01f16
    pea 0
    call $0404
    good
    pla
    cmp #$0342
    jne failed
    lda saved_vector
    sta f:$e01f14
    lda saved_vector+2
    sta f:$e01f16
    stage 52
    call $0303
    good
    pea $ffff
    call $0603
    good
    pla
    jne failed
    call $0203
    good
    pea 0
    call $0603
    good
    pla
    cmp #1
    jne failed
    ; Each of the three text streams retains independent masks/devices.
    pea $55aa
    pea $cc11
    call $090c
    good
    pea 0
    pea 0
    call $0c0c
    good
    pla
    cmp #$11
    jne failed
    pla
    cmp #$aa
    jne failed
    pea 0
    pea 0
    call $0d0c
    good
    pla
    cmp #$80
    jne failed
    pla
    cmp #$ff
    jne failed
    pea 2
    pea $12
    pea $3456
    call $0f0c
    good
    pea 0
    pea 0
    pea 0
    call $120c
    good
    pla
    cmp #$3456
    jne failed
    pla
    cmp #$12
    jne failed
    pla
    cmp #2
    jne failed
    pea 3
    pea 0
    pea 0
    call $0f0c
    jcc failed
    cmp #$0c01
    jne failed
    pea 0
    pea 0
    pea 0
    call $120c
    good
    pla
    cmp #$3456
    jne failed
    pla
    cmp #$12
    jne failed
    pla
    cmp #2
    jne failed
    pea 0
    pea 0
    pea 3
    call $0f0c
    good
    pea $ff
    pea $80
    call $090c
    good
    stage 53
    oom $0c02, node_a
    good
    oom $0c02, node_b
    good
    lda node_b
    cmp #node_a
    jne failed
    lda node_b+2
    jne failed
    oom $0c02, node_b       ; Duplicate insertion must not create a cycle.
    good
    oom $0d02, node_a
    good
    lda node_b
    ora node_b+2
    jne failed
    oom $0d02, node_a
    jcc failed
    cmp #$0380
    jne failed
    oom $0c02, invalid_node
    jcc failed
    cmp #$0381
    jne failed
    oom $0d02, node_b
    good
    stage 54
    ; Vector 2 must execute its first continuation and retain the second RTL.
    stz continuations
    pea 0
    pea 0
    phk
    pea .loword(after_two-1)
    phk
    pea .loword(first_continuation-1)
    ldx #$1d02
    jml $e10004
first_continuation:
    inc continuations
    rtl
after_two:
    good
    pla
    jne failed
    pla
    sta total_high
    cmp #10
    jcc failed
    lda continuations
    cmp #1
    jne failed
    ; The System 6 ROM-01 MM prologue adapter consumes its 7-byte header.
    pea 0
    pea 0
    phk
    pea .loword(after_mm-1)
    phk
    pea .loword(unexpected_continuation-1)
    jsl mm_prologue
unexpected_continuation:
    jmp failed
after_mm:
    good
    pla
    jne failed
    pla
    cmp total_high
    jne failed
    stage 55
    ; Byte copies cross bank boundaries and implement memmove overlap.
    lda #$bbaa
    sta f:$02fffe
    lda #$ddcc
    sta f:$030000
    pea 2
    pea $fffe
    pea 3
    pea $0700
    pea 0
    pea 4
    call $2b02
    good
    lda f:$030700
    cmp #$bbaa
    jne failed
    lda f:$030702
    cmp #$ddcc
    jne failed
    pea 3
    pea $0700
    pea 3
    pea $0701
    pea 0
    pea 3
    call $2b02
    good
    lda f:$030700
    cmp #$aaaa
    jne failed
    lda f:$030702
    cmp #$ccbb
    jne failed
    ; Fixed ROM Int2Dec accepts the RAM tool's two-return ABI.
    pea 123
    pea 0
    pea decimal
    pea 3
    pea 0
    phk
    pea .loword(after_decimal-1)
    jsl $fed04c
    jmp failed
after_decimal:
    good
    lda decimal
    cmp #$3231
    jne failed
    lda decimal+1
    cmp #$3332
    jne failed
    stage 56
    stz release_stage
    jsr test_oom_retry
    lda #1
    sta release_stage
    jsr test_oom_retry
    jmp oom_tests_done

test_oom_retry:
    stz oom_calls
    stz oom_bad
    jsr alloc_oom_payload
    good
    pla
    sta oom_handle
    pla
    sta oom_handle+2
    lda #$beef
    sta f:$030900
    oom $0c02, recovery_node
    good
    jsr alloc_oom_payload
    good
    pla
    sta oom_handle
    pla
    sta oom_handle+2
    lda oom_calls
    dec a
    cmp release_stage
    jne failed
    lda oom_bad
    jne failed
    lda f:$030900
    cmp #$beef
    jne failed
    oom $0d02, recovery_node
    good
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1002
    good
    rts
alloc_oom_payload:
    ; Keep the JSR return above the allocation's arguments: the routine is
    ; called without arguments and tail-dispatches after copying its return.
    pla
    sta alloc_return
    pea 0
    pea 0
    pea 0
    pea 16
    pea $4501
    pea $4013
    pea 3
    pea $0900
    call $0902
    ; Recreate the local JSR return while leaving the long result on stack.
    ldx alloc_return
    phx
    rts
recovery_node:
    .dword 0
    .word 0, $a55a
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    inc oom_calls
    lda 23,s
    cmp #2
    bcc :+
    inc oom_bad
:
    lda 25,s
    cmp #16
    beq :+
    inc oom_bad
:
    lda 27,s
    beq :+
    inc oom_bad
:
    lda #0
    sta 29,s
    sta 31,s
    lda 23,s
    cmp release_stage
    bne @return
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1002
    bcc :+
    inc oom_bad
:
    lda #16
    sta 29,s
@return:
    lda #0
    finish_call 6
release_stage: .word 0
oom_calls: .word 0
oom_bad: .word 0
oom_handle: .dword 0
alloc_return: .word 0
oom_tests_done:
    stage 57
    jsr alloc_oom_payload
    good
    pla
    sta oom_handle
    pla
    sta oom_handle+2
    lda #(.lobyte(after_identity) << 8) | $5c
    sta f:$030904
    lda #.hibyte(after_identity)
    sta f:$030906
    pea 0
    sep #$20
.a8
    lda #3
    pha
    rep #$20
.a16
    pea $0903
    phk
    pea .loword(first_continuation-1)
    ldx #$0202
    jml $e10004
after_identity:
    good
    pla
    cmp #$4501
    jne failed
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1002
    good
    stage 58
    stz bank0_count
@bank0_allocate:
    pea 0
    pea 0
    pea 0
    pea $100
    pea $4501
    pea $c005
    pea 0
    pea 0
    call $0902
    good
    lda bank0_count
    asl a
    asl a
    tax
    pla
    sta bank0_handles,x
    sta $c0
    pla
    sta bank0_handles+2,x
    sta $c2
    lda bank0_count
    xba
    clc
    adc #$800
    cmp [$c0]
    jne failed
    inc bank0_count
    lda bank0_count
    cmp #2
    bne @bank0_allocate
    lda bank0_handles+2
    pha
    lda bank0_handles
    pha
    call $1002
    good
    lda bank0_handles+6
    pha
    lda bank0_handles+4
    pha
    call $1002
    good
    jmp identity_tests_done
bank0_count: .word 0
bank0_handles: .res 8
identity_tests_done:
    stage 59
    pea 0
    pea heartbeat_node
    phk
    pea .loword(after_fixed_set-1)
    jsl $fe9691
    jmp failed
after_fixed_set:
    good
    oom $1203, heartbeat_node
    jcc failed
    cmp #$0303
    jne failed
    pea 0
    pea heartbeat_node
    phk
    pea .loword(after_fixed_del-1)
    jsl $fe97a9
    jmp failed
after_fixed_del:
    good
    oom $1303, heartbeat_node
    jcc failed
    cmp #$0306
    jne failed

    stage 60
    pea $beef
    pea $1111
    pea $2222
    pea $3333
    phk
    pea .loword(after_strip6-1)
    phk
    pea .loword(first_continuation-1)
    ldx #$dead
    jml $feffcd
after_strip6:
    good
    cpx #0
    jne failed
    cpy #6
    jne failed
    pla
    cmp #$beef
    jne failed
    stage 61
    pea 0
    pea 0
    pea 0
    pea 16
    pea $4501
    pea 0
    pea 0
    pea 0
    call $0902
    good
    pla
    sta oom_handle
    pla
    sta oom_handle+2
    ; A live master and a purged master remain valid, with no result space.
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1e02
    good
    pea 3
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $2402
    good
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1202
    good
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1e02
    good
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1002
    good
    ; A disposed slot, null, interior master and foreign bank are invalid.
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1e02
    jcc failed
    cmp #$0206
    jne failed
    pea 0
    pea 0
    call $1e02
    jcc failed
    cmp #$0206
    jne failed
    pea 0
    pea 0
    pea 0
    pea 0
    pea $4501
    pea 0
    pea 0
    pea 0
    call $0902
    good
    pla
    sta oom_handle
    pla
    sta oom_handle+2
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1e02
    good
    lda oom_handle+2
    pha
    lda oom_handle
    inc a
    pha
    call $1e02
    jcc failed
    cmp #$0206
    jne failed
    lda oom_handle+2
    inc a
    pha
    lda oom_handle
    pha
    call $1e02
    jcc failed
    cmp #$0206
    jne failed
    lda oom_handle+2
    pha
    lda oom_handle
    pha
    call $1002
    good
    stage 62
    pea $beef
    pea $aaaa
    pea $5555
    pea $0000
    call $2a0b
    good
    pla
    cmp #$3030
    jne failed
    pla
    cmp #$3030
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $0001
    call $2a0b
    good
    pla
    cmp #$3030
    jne failed
    pla
    cmp #$3130
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $1234
    call $2a0b
    good
    pla
    cmp #$3231
    jne failed
    pla
    cmp #$3433
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $abcd
    call $2a0b
    good
    pla
    cmp #$4241
    jne failed
    pla
    cmp #$4443
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $ffff
    call $2a0b
    good
    pla
    cmp #$4646
    jne failed
    pla
    cmp #$4646
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $8000
    call $2a0b
    good
    pla
    cmp #$3038
    jne failed
    pla
    cmp #$3030
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea $aaaa
    pea $5555
    pea $00f0
    call $2a0b
    good
    pla
    cmp #$3030
    jne failed
    pla
    cmp #$3046
    jne failed
    pla
    cmp #$beef
    jne failed
    stage 63
    pea 0
    pea 0
    pea 0
    pea $0100
    pea $4a01
    pea $4002
    pea 4
    pea $f000
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    pea 0
    pea 0
    pea 0
    pea $2000
    pea $4a01
    pea $4001
    pea 4
    pea $0000
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    pea 0
    pea 0
    pea 0
    pea $d000
    pea $4a01
    pea $4002
    pea 4
    pea $0000
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    pea 0
    pea 0
    pea 0
    pea $0100
    pea $4a01
    pea $4001
    pea 4
    pea $0000
    call $0902
    good
    pla
    sta $c0
    pla
    sta $c2
    ; The lower area is full: the hinted search must retry the whole bank
    ; and recover the free upper gap, rather than reporting false exhaustion.
    lda [$c0]
    cmp #$ff00
    jne failed
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    pea $4a01
    call $1102
    good
    tsc
    cmp saved_stack
    jne failed
    rts
mm_prologue:
    sep #$30
.a8
.i8
    lda #0
    pha
    ldx #$1d
    jml $ff01a7
.a16
.i16
version_patch:
    lda #$0342
    rtl
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
@halt: bra @halt
.a16
saved_stack: .word 0
saved_vector: .dword 0
continuations: .word 0
total_high: .word 0
decimal: .res 4
node_a: .dword 0
    .word 0, $a55a
node_b: .dword 0
    .word 0, $a55a
invalid_node: .dword 0
    .word 1, $a55a

heartbeat_node: .dword 0
    .word 0, $a55a
    rtl
