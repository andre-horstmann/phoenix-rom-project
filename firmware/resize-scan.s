; Ordinary-bank in-place growth: visit issued master batches, bank first.
.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.include "handle-registry.inc"
.export resize_collision
.segment "ROM_RESIZE_SCAN"
.a16
.i16
; Parent D: start1/bank3, iterator5/7, master9/11, requested end23/25.
resize_collision:
    first_record 5
rs_batch:
    lda 5
    ora 7
    jeq rs_clear
    lda 7
    cmp #$e1
    bne @issued
    lda 5
    cmp #$1340
    bcc @issued
    cmp #$1400
    bcs @issued
    ; Public iteration yields a pool descriptor before its first master.
    ; Descriptors are neither occupied payloads nor an issued legacy batch.
    next_record 5
    jmp rs_batch
@issued:
    jsr rs_count
    pha
rs_record:
    ldy #2
    lda [5],y
    cmp 3
    bne rs_next
    lda 5
    cmp 9
    bne @other
    lda 7
    cmp 11
    beq rs_next
@other:
    lda 25
    bne @size
    lda [5]
    cmp 23
    bcs rs_next
@size:
    ldy #MM_SIZE_HIGH
    lda [5],y
    bne rs_conflict
    ldy #MM_SIZE
    lda [5],y
    beq rs_next
    clc
    adc [5]
    bcs rs_conflict
    cmp 1
    bcc rs_next
    beq rs_next
rs_conflict:
    pla
    sec
    rtl
rs_next:
    lda 1,s
    dec a
    sta 1,s
    beq @boundary
    lda 5
    clc
    adc #MM_RECORD_SIZE
    sta 5
    bra rs_record
@boundary:
    pla
    next_record 5
    jmp rs_batch
rs_clear:
    clc
    rtl
rs_count:
    lda 7
    cmp #$e1
    bne @dynamic
    lda 5
    cmp #$1200
    bcs @last_legacy
    lda f:$e11004
    cmp #$1200
    bcc @legacy_end
    lda #$1200
    bra @legacy_end
@last_legacy:
    lda f:$e11004
@legacy_end:
    sec
    sbc 5
    bra @count
@dynamic:
    cmp f:$e11334
    bne @single
    lda 5
    cmp f:$e11336
    bcc @single
    cmp f:$e11338
    beq @issued
    bcs @single
@issued:
    lda f:$e11338
    sec
    sbc 5
    .repeat 5
        lsr a
    .endrepeat
    inc a
    rts
@count:
    .repeat 5
        lsr a
    .endrepeat
    bne :+
@single:
    lda #1
:
    rts
