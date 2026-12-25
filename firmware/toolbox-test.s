.setcpu "65816"
.export test_native_services
.import disk_failed

SYSTEM_DISPATCH = $e10000
INTERRUPT_MANAGER = $e10010
INT_ENABLE = $e0c041
OUTPUT_START = $02fffc

.macro expect_word value
    cmp #value
    beq :+
    jmp disk_failed
:
.endmacro

.macro unpack address, length
    pea 0                       ; Result slot
    pea 0
    pea address
    pea length
    pea 0
    pea output_ptr
    pea 0
    pea available
    ldx #$2703
    jsl SYSTEM_DISPATCH
    bcc :+
    jmp disk_failed
:
    pla
.endmacro

.segment "DISK_PROGRAM"
.a16
.i16
test_native_services:
    clc
    xce
    rep #$30
    tsc
    sta saved_stack
    lda #.loword(OUTPUT_START)
    sta output_ptr
    lda #^OUTPUT_START
    sta output_ptr+2

    ; Leave a whole record untouched when it will not fit.
    lda #4
    sta available
    unpack packed_data, packed_end-packed_data
    expect_word packed_resume-packed_data
    lda available
    expect_word 2
    lda output_ptr
    expect_word $fffe
    lda output_ptr+2
    expect_word 2

    ; Resume at the next record. The last record is missing three bytes.
    lda #23
    sta available
    unpack packed_resume, packed_end-packed_resume
    expect_word packed_truncated-packed_resume
    lda available
    expect_word 4
    lda output_ptr
    expect_word $0011
    lda output_ptr+2
    expect_word 3
    tsc
    cmp saved_stack
    beq :+
    jmp disk_failed
:
    sep #$20
.a8
    ldx #0
@bytes:
    lda expanded_data,x
    cmp f:OUTPUT_START,x
    bne @failed
    inx
    cpx #(expanded_end-expanded_data)
    bcc @bytes

    ; Replace the handler address and let a real vertical-blank interrupt fire.
    rep #$20
.a16
    lda #irq_handler
    sta f:INTERRUPT_MANAGER+1
    sep #$20
.a8
    lda #0
    sta f:INTERRUPT_MANAGER+3
    stz irq_seen
    lda #$08
    sta f:INT_ENABLE
    cli
@wait:
    lda irq_seen
    beq @wait
    sei
    sec
    xce
    rts
@failed:
    jmp disk_failed

irq_handler:
    pha
    lda #0
    sta f:INT_ENABLE
    inc irq_seen
    pla
    rti

packed_data:
    .byte $01,$11,$22             ; Two literal bytes
packed_resume:
    .byte $42,$33                 ; Three copies of a byte
    .byte $81,$44,$55,$66,$77     ; Two copies of a four-byte pattern
    .byte $c1,$88                 ; Eight copies of a byte
packed_truncated:
    .byte $80,$99
packed_end:
expanded_data:
    .byte $11,$22,$33,$33,$33,$44,$55,$66,$77,$44,$55,$66,$77
    .repeat 8
        .byte $88
    .endrepeat
expanded_end:
saved_stack: .word 0
output_ptr:  .dword 0
available:   .word 0
irq_seen:    .byte 0
