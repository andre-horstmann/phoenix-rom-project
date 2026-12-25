; A bounded glyph-local rolling cache needs nonoverlapping physical ranges.
.setcpu "65816"
.macpack longbranch
.export outline_cache_safe
.segment "ROM_OUTLINE_PROOF"
.a16
.i16
outline_cache_safe:
    sep #$20
.a8
    lda f:$e0c068
    and #$b0
    rep #$20
.a16
    jne oc_unmapped
    sep #$20
.a8
    lda f:$e0c018
    and #$80
    rep #$20
.a16
    jne oc_unmapped
    phd
    tsc
    sec
    sbc #16
    tcs
    tcd
    lda 17,s
    tax
    lda f:$000029,x
    cmp #$ff
    beq @source
    cmp #2
    jcc @no
    cmp #$80
    jcs @no
@source:
    sta 3
    lda f:$00003d,x
    sta 7
    cmp #2
    jcc @no
    cmp #$80
    bcc @dest
    and #$fffe
    cmp #$e0
    jne @no
@dest:
    lda f:$000027,x
    sta 1
    lda f:$00003b,x
    sta 5
    lda f:$000053,x
    sta 9
    lda f:$00003f,x
    clc
    adc f:$000041,x
    jcs @no
    jeq @no
    cmp #257
    jcs @no
    sta 11
    lda f:$000011,x
    sta 13
    lda f:$00001f,x
    sec
    sbc f:$000037,x
    jmi @no
    jeq @no
    cmp #257
    jcs @no
    sta 15
    lda f:$00002b,x
    lsr a
    lsr a
    lsr a
    cmp 9
    jcs @no
    lda f:$000021,x
    sec
    sbc f:$000015,x
    jvs @no
    jmi @no
    clc
    adc #3
    jcs @no
    lsr a
    pha
    lda f:$000031,x
    tax
    pla
    cpx #2
    bne :+
    lsr a
:
    cmp 13
    bcc :+
    jne @no
:
    ldx 11
    lda #4                     ; Include the strike sampler's guarded word read.
@source_extent:
    clc
    adc 9
    jcs @no
    dex
    bne @source_extent
    clc
    adc 1
    jcs @no
    sta 11
    ldx 15
    lda #0
@dest_extent:
    clc
    adc 13
    jcs @no
    dex
    bne @dest_extent
    clc
    adc 5
    jcs @no
    sta 15
    lda 3
    cmp 7
    bne @yes
    lda 1
    cmp 15
    bcs @yes
    lda 5
    cmp 11
    bcc @no
@yes:
    ldx #1
    bra @done
@no:
    ldx #0
@done:
    tsc
    clc
    adc #16
    tcs
    pld
    cpx #1
    rtl

oc_unmapped:
    ldx #0
    cpx #1
    rtl
