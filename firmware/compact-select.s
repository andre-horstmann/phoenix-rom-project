; Bounded top-64 selection cache. All state belongs to this CompactMem call.
; Ordinary stack mappings are proved before allocating the larger frame.
.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.include "handle-registry.inc"
.import alloc_scan_batch,scan_bank_run
.export compact_select_cached
SCAN=9
CHOSEN=13
ADDRESS=17
BANK=19
FLOOR=23
FULL_FLOOR=25
COUNT=51
CURSOR=53
ARRAY=55
.segment "ROM_COMPACT_SELECT"
.a16
.i16
compact_select_cached:
@take:
    ldx CURSOR
    cpx COUNT
    jcc @entry
    stz COUNT
    stz CURSOR
    first_record SCAN
@batch:
    lda SCAN
    ora SCAN+2
    jeq @filled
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
@record:
    lda a:$0002,x
    cmp BANK
    bne @skip_bank
    lda a:MM_SIZE,x
    ora a:MM_SIZE_HIGH,x
    beq @next
    lda a:$0000,x
    pha
    lda FULL_FLOOR
    bne @accept
    pla
    cmp FLOOR
    bcs @next
    bra @insert
@accept:
    pla
@insert:
    sta ADDRESS
    stx SCAN
    phx
    jsr insert_record
    plx
@next:
    dey
    beq @boundary
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @record
@skip_bank:
    lda BANK
    jsl $fe0000+scan_bank_run
    jcs @record
@boundary:
    stx SCAN
    plb
    next_record SCAN
    jmp @batch
@filled:
    lda COUNT
    beq @none
    ldx #0
@entry:
    lda ARRAY,x
    sta ADDRESS
    txa
    clc
    adc #6
    sta CURSOR
    lda FULL_FLOOR
    bne @chosen
    lda ADDRESS
    cmp FLOOR
    jcs @take                 ; Match original strict floor for duplicate starts.
@chosen:
    lda ARRAY+2,x
    sta CHOSEN
    lda ARRAY+4,x
    sta CHOSEN+2
@none:
    rtl

; Insert by descending original payload address. Equal addresses prefer the
; later catalog record, exactly as the uncached global maximum selection.
insert_record:
    ; Registry allocation order commonly already follows descending payloads.
    ; Reject below a full cache, or append below its current minimum, before
    ; searching/shifting. Equal starts still insert before the older record.
    ldx COUNT
    beq @search
    lda ARRAY-6,x
    cmp ADDRESS
    bcc @search
    beq @search
    cpx #384
    beq @done
    bra @position
@search:
    ldx #0
@find:
    cpx COUNT
    beq @position
    lda ADDRESS
    cmp ARRAY,x
    bcs @position
    txa
    clc
    adc #6
    tax
    bra @find
@position:
    cpx #384
    beq @done
    phx
    lda COUNT
    cmp #384
    beq @full
    clc
    adc #6
    sta COUNT
@full:
    lda COUNT
    sec
    sbc #6
    tax
@shift:
    txa
    cmp 1,s
    beq @write
    lda ARRAY-6,x
    sta ARRAY,x
    lda ARRAY-4,x
    sta ARRAY+2,x
    lda ARRAY-2,x
    sta ARRAY+4,x
    txa
    sec
    sbc #6
    tax
    bra @shift
@write:
    pla
    tax
    lda ADDRESS
    sta ARRAY,x
    lda SCAN
    sta ARRAY+2,x
    lda SCAN+2
    sta ARRAY+4,x
@done:
    rts

.export compact_copy_backward
.segment "ROM_COMPACT_COPY"
SRC=5
DST=1
SIZE=27
compact_copy_backward:
    ; The packer proves contained, same-bank upward moves in banks 2..7F.
    ; Immutable MVP variants preserve overlapping bytes and exact bank ends.
    phb
    lda SIZE
    dec a
    clc
    adc DST
    tay
    lda SIZE
    dec a
    clc
    adc SRC
    sta SRC
    lda BANK
    cmp #66
    bcs @upper
    asl a
    tax
    lda SIZE
    dec a
    jsr (compact_mvp0-4,x)
    bra @done
@upper:
    asl a
    tax
    lda SIZE
    dec a
    jsr (compact_mvp1-132,x)
@done:
    plb
    rtl
.segment "ROM_COMPACT_MVP0"
compact_mvp0:
    .repeat 64,bank
        .addr .ident(.sprintf("compact_mvp_%02x",bank+2))
    .endrepeat
    .repeat 64,bank
.ident(.sprintf("compact_mvp_%02x",bank+2)):
        ldx SRC
        mvp #(bank+2),#(bank+2)
        rts
    .endrepeat
.segment "ROM_COMPACT_MVP1"
compact_mvp1:
    .repeat 62,bank
        .addr .ident(.sprintf("compact_mvp_%02x",bank+66))
    .endrepeat
    .repeat 62,bank
.ident(.sprintf("compact_mvp_%02x",bank+66)):
        ldx SRC
        mvp #(bank+66),#(bank+66)
        rts
    .endrepeat

.export compact_select_batched
.segment "ROM_COMPACT_SELECT"
compact_select_batched:
    first_record SCAN
@batch:
    lda SCAN
    ora SCAN+2
    jeq @done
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
@record:
    lda a:$0002,x
    cmp BANK
    bne @next
    lda a:MM_SIZE,x
    ora a:MM_SIZE_HIGH,x
    beq @next
    lda FULL_FLOOR
    bne @candidate
    lda a:$0000,x
    cmp FLOOR
    bcs @next
@candidate:
    lda CHOSEN
    ora CHOSEN+2
    beq @choose
    lda a:$0000,x
    cmp ADDRESS
    bcc @next
@choose:
    lda a:$0000,x
    sta ADDRESS
    stx CHOSEN
    lda SCAN+2
    sta CHOSEN+2
@next:
    dey
    beq @boundary
    txa
    clc
    adc #MM_RECORD_SIZE
    tax
    bra @record
@boundary:
    stx SCAN
    plb
    next_record SCAN
    jmp @batch
@done:
    rtl
