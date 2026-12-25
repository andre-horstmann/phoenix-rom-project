.setcpu "65816"

.segment "SLOT5"
.a8
.i8
    ; ProDOS block-device signature at offsets 1, 3 and 5.
    ldy #$20
    ldy #$00
    ldy #$03
    ldy #$00
    bra boot

prodos:
    jmp prodos_driver

smartport:
    lda #$c5
    sta $07f8                 ; MSLOT: most recently accessed slot ROM page.
    ; Preserve the temporary pointer while examining the inline command.
    lda $48
    pha
    lda $49
    pha
    lda 3,s
    sta $48
    lda 4,s
    sta $49
    ldy #1
    lda ($48),y
    bit #$80
    bne bad_command
    and #$3f
    cmp #6
    bcs bad_command
    lda ($48),y
    and #$40
    beq @standard
    lda #5                    ; Command plus four-byte extended parameter pointer.
    bra @advance
@standard:
    lda #3
@advance:
    clc
    adc 3,s
    sta 3,s
    lda 4,s
    adc #0
    sta 4,s
    lda $48
    tax
    lda $49
    tay
    pla
    sta $49
    pla
    sta $48
    cop $81
    rts

 ; Unsupported SmartPort commands must fail explicitly. In particular GS/OS
; probes GetFormatOptions ($0B/$4B); a false success with an untouched output
; buffer is interpreted as a zero-entry list and corrupts memory in Format.
; The inline operands are still skipped on error, and caller scratch restored.
bad_command:
    lda ($48),y
    and #$40
    beq @standard
    lda #5
    bra @advance
@standard:
    lda #3
@advance:
    clc
    adc 3,s
    sta 3,s
    lda 4,s
    adc #0
    sta 4,s
    pla
    sta $49
    pla
    sta $48
    ldx #0
    ldy #0
    lda #1                    ; SmartPort bad command.
    sec
    rts

prodos_driver:
    lda #$c5
    sta $07f8
    cop $82
    rts

boot:
    lda #$50
    sta $43
    lda #1
    sta $42
    stz $44
    lda #8
    sta $45
    stz $46
    stz $47
    jsr prodos
    bcs @return
    ldx #$50
    jmp $0801
@return:
    rts

    .res $fb-(*-prodos+10), $ff
    .byte $80                 ; Extended SmartPort calls; no reserved ID bits.
    .word 0
    .byte $bf, <prodos
