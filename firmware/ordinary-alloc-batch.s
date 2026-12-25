; Collision scan of one proved contiguous issued master range in ordinary RAM.
.setcpu "65816"
.include "handle-layout.inc"
.export ordinary_alloc_batch
.import scan_bank_run
.segment "ROM_ALLOC_BATCH"
.a16
.i16
ordinary_alloc_batch:
    phb
    txa
    tay
    ldx 9
    lda 11
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
@record:
    lda a:$0002,x
    cmp 3
    beq @same_bank
    lda 3
    cmp #2
    bcc @alias
    cmp #$80
    bcs @alias
    jsl $fe0000+scan_bank_run
    bcs @record
    jmp @done
@alias:
    lda a:$0002,x
    eor 3
    cmp #$e0
    bne @next
    lda 3
    cmp #2
    bcc @same_bank
    cmp #$e0
    bcc @next
@same_bank:
    lda a:MM_SIZE,x
    ora a:MM_SIZE_HIGH,x
    beq @next
    lda 7
    bne @end
    lda a:$0000,x
    cmp 5
    bcc @end
    cmp 7,s                   ; Parent upper proof after JSL + saved DBR.
    bcs @next
    sta 7,s
    bra @next
@end:
    lda a:MM_SIZE_HIGH,x
    bne @collision
    lda a:MM_SIZE,x
    clc
    adc a:$0000,x
    bcs @collision
    cmp 1
    bcc @below
    bne @collision
@below:
    inc a
    cmp 5,s                  ; choose_payload's call-local lower proof + 1.
    bcc @next
    sta 5,s
@next:
    dey
    beq @done
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @record
@done:
    stx 9
    tyx
    plb
    clc
    rtl
@collision:
    stx 9
    tyx                      ; Remaining batch includes the colliding record.
    plb
    sec
    rtl

.export free_mem_batch
free_mem_batch:
    phb
    txa
    tay
    ldx 9
    lda 11
    sep #$20
.a8
    pha
    plb
    rep #$20
.a16
@record:
    lda a:MM_SIZE,x
    sta 5
    lda a:MM_SIZE_HIGH,x
    sta 7
    ora 5
    beq @next
    lda 19,s
    cmp #$2f02
    bne @bank
    lda a:MM_ATTRIBUTES,x
    bit #$c002
    bne @bank
    and #$0300
    bne @next
@bank:
    lda a:$0002,x
    cmp #2
    bcc @low
    cmp f:$e11000
    bcc @subtract
    beq @subtract
    bra @next
@low:
    cmp #1
    beq :+
    lda #$9a00
    bra :++
:
    lda #$bc00
:
    sta 7
    lda a:$0000,x
    cmp 7
    bcs @next
    clc
    adc 5
    cmp 7
    bcc :+
    lda 7
:
    sec
    sbc a:$0000,x
    sta 5
    stz 7
@subtract:
    lda 1
    sec
    sbc 5
    sta 1
    lda 3
    sbc 7
    sta 3
@next:
    dey
    beq @done
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @record
@done:
    stx 9
    plb
    rtl
