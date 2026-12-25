; Prove a bank-contained image cannot overwrite cached text metadata.
.setcpu "65816"
.macpack longbranch
.export text_clip_proof
.import multiply32_long
.segment "ROM_TEXT_PROOF"
.a16
.i16
text_clip_proof:
    ldy #4
    lda [9],y
    cmp #$e1
    beq @destination
    cmp #2
    jcc proof_no
    cmp #$80
    jcs proof_no
@destination:
    sta 105
    ldy #2
    lda [9],y
    sta 101
    ldy #6
    lda [9],y
    jeq proof_no
    cmp #161
    jcs proof_no
    sta 107
    ldy #10
    lda [9],y
    sta 109
    ldy #14
    lda [9],y
    sec
    sbc 109
    jvs proof_no
    jmi proof_no
    cmp #641
    jcs proof_no
    sta 109
    lda [9]
    bit #$80
    beq @width320
    lda 109
    clc
    adc #3
    lsr a
    lsr a
    bra @width
@width320:
    lda 109
    cmp #321
    jcs proof_no
    inc a
    lsr a
@width:
    cmp 107
    bcc :+
    jne proof_no
:
    ldy #8
    lda [9],y
    sta 109
    ldy #12
    lda [9],y
    sec
    sbc 109
    jvs proof_no
    jmi proof_no
    jeq proof_no
    cmp #257
    jcs proof_no
    ldx 107
    jsl $ff0000+multiply32_long
    lda 119
    jne proof_no
    lda 117
    clc
    adc 101
    jcs proof_no
    sta 103
    lda 105
    cmp #$e1
    bne @ranges
    lda 101
    cmp #$2000
    jcc proof_no
    lda 103
    cmp #$a001
    jcs proof_no
    lda #1                     ; Conservative main/aux shadow equivalence.
    sta 105
@ranges:
    lda 9
    ldx 11
    ldy #$aa
    jsr disjoint
    jcc proof_no
    lda 87
    ldx 89
    ldy #10
    jsr disjoint
    jcc proof_no
    lda 91
    ldx 93
    ldy #10
    jsr disjoint
    jcc proof_no
    ldy #$18
    jsr port_handle
    jcc proof_no
    ldy #$1c
    jsr port_handle
    jcc proof_no
    ldy #$74
    jsr port_handle
    jcc proof_no
    sec
    rtl
proof_no:
    clc
    rtl
port_handle:
    lda [9],y
    sta 113
    iny
    iny
    lda [9],y
    tax
    lda 113
    ldy #4
    ; Fall through to the shared half-open interval proof.
disjoint:
    sta 107
    sty 109
    clc
    adc 109
    bcs @no
    sta 109
    txa
    cmp #$ff
    beq @yes
    cmp #$e0
    beq @shadow
    cmp #$e1
    beq @shadow
    cmp #$80
    bcs @no
    bra @bank
@shadow:
    and #1
@bank:
    cmp 105
    bne @yes
    lda 109
    cmp 101
    bcc @yes
    beq @yes
    lda 107
    cmp 103
    bcs @yes
@no:
    clc
    rts
@yes:
    sec
    rts
