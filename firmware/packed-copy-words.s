; Full interior words for phase-shifted packed copies and logical transfers.
; Edge bytes retain their checked masks. Source captures/disjoint-image proofs
; precede this entry, and long indexed accesses preserve bank-crossing behavior.
.setcpu "65816"
.macpack longbranch
.export packed_copy_word_span
.segment "ROM_COPY_WORDS"
.a16
.i16
packed_copy_word_span:
    lda 79
    sec
    sbc 93
    jmi words_done
    ldx 67
    cpx #$ff
    bne :+
    inc a
:
    and #$fffe
    jeq words_done
    sta 107
    lda 43
    clc
    adc 87
    sta 113
    lda 45
    adc #0
    sta 115
    lda 113
    clc
    adc #1
    sta 121
    lda 115
    adc #0
    sta 123
    lda 59
    clc
    adc 93
    sta 117
    lda 61
    adc #0
    sta 119
    lda 87
    clc
    adc 107
    sta 87
    lda 93
    clc
    adc 107
    sta 93
    lda #0
    ldx 47
    bpl :+
    dec a
:
    sta 109                    ; Uniform source inversion, outside the word loop.
    txa
    and #3
    asl a
    asl a
    asl a
    clc
    adc 63
    tax
    ldy #0
    jmp (word_loops,x)
words_done:
    rtl
word_loops:
    .addr words_0_0,words_0_2,words_0_4,words_0_6
    .addr words_1_0,words_1_2,words_1_4,words_1_6
    .addr words_2_0,words_2_2,words_2_4,words_2_6
    .addr words_3_0,words_3_2,words_3_4,words_3_6
words_0_0:
@loop:
    lda [113],y
    eor 109
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_0_2:
@loop:
    lda [113],y
    asl a
    asl a
    and #$fcfc
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0303
    ora 69
    eor 109
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_0_4:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    and #$f0f0
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0f0f
    ora 69
    eor 109
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_0_6:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    and #$c0c0
    sta 69
    lda [121],y
    lsr a
    lsr a
    and #$3f3f
    ora 69
    eor 109
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_1_0:
@loop:
    lda [113],y
    eor 109
    ora [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_1_2:
@loop:
    lda [113],y
    asl a
    asl a
    and #$fcfc
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0303
    ora 69
    eor 109
    ora [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_1_4:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    and #$f0f0
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0f0f
    ora 69
    eor 109
    ora [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_1_6:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    and #$c0c0
    sta 69
    lda [121],y
    lsr a
    lsr a
    and #$3f3f
    ora 69
    eor 109
    ora [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_2_0:
@loop:
    lda [113],y
    eor 109
    eor [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_2_2:
@loop:
    lda [113],y
    asl a
    asl a
    and #$fcfc
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0303
    ora 69
    eor 109
    eor [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_2_4:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    and #$f0f0
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0f0f
    ora 69
    eor 109
    eor [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_2_6:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    and #$c0c0
    sta 69
    lda [121],y
    lsr a
    lsr a
    and #$3f3f
    ora 69
    eor 109
    eor [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_3_0:
@loop:
    lda [113],y
    eor 109
    eor #$ffff
    and [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_3_2:
@loop:
    lda [113],y
    asl a
    asl a
    and #$fcfc
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0303
    ora 69
    eor 109
    eor #$ffff
    and [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_3_4:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    and #$f0f0
    sta 69
    lda [121],y
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0f0f
    ora 69
    eor 109
    eor #$ffff
    and [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
words_3_6:
@loop:
    lda [113],y
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    and #$c0c0
    sta 69
    lda [121],y
    lsr a
    lsr a
    and #$3f3f
    ora 69
    eor 109
    eor #$ffff
    and [117],y
    sta [117],y
    iny
    iny
    cpy 107
    bcc @loop
    rtl
