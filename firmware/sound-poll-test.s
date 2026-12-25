.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
start:
    clc
    xce
    rep #$30
    sei
    cld
    phk
    plb
    lda #$5fff
    tcs
    pea $7000
    pld
    tsc
    sta saved_s
    lda #7100
    sta f:$000360
    ; Bad generator takes precedence over an inactive work area; errors leave
    ; the caller's result untouched, and both public entry vectors are used.
    pea $beef
    pea 15
    ldx #$1408
    jsl $e10000
    jcc failed
    cmp #$0813
    jne failed
    pla
    cmp #$beef
    jne failed
    pea $beef
    pea 0
    ldx #$1408
    jsl poll_two
    jcc failed
    cmp #$0812
    jne failed
    pla
    cmp #$beef
    jne failed
    ; Start with a zero PCM fixture; test all fifteen completion records.
    pea $6100
    ldx #$0208
    jsl $e10000
    jcs failed
    stz generator
@next:
    lda generator
    inc a
    asl a
    asl a
    asl a
    asl a
    clc
    adc #15
    tax
    lda #1
    sta f:$006100,x
    pea $beef
    lda generator
    pha
    ldy #$abcd
    ldx #$1408
    sed
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    php
    sep #$20
.a8
    pla
    and #$0c
    cmp #4                    ; I preserved, decimal cleared by dispatch.
    jne failed
    rep #$20
.a16
    cpy #0                    ; WAP high word, rather than arbitrary caller Y.
    jne failed
    pla
    jne failed
    lda generator
    inc a
    asl a
    asl a
    asl a
    asl a
    clc
    adc #15
    tax
    lda #0
    sta f:$006100,x
    pea $beef
    lda generator
    pha
    ldx #$1408
    jsl poll_two
    jcs failed
    cmp #0
    jne failed
    pla
    cmp #$ffff
    jne failed
    tdc
    cmp #$7000
    jne failed
    tsc
    cmp saved_s
    jne failed
    inc generator
    lda generator
    cmp #15
    jcc @next
    lda #7101
    sta f:$000360
    ; A custom FPT must remain authoritative even for this hot selector.
    lda f:$e103c0
    sta 1
    lda f:$e103c2
    sta 3
    ldy #32
    lda [1],y
    sta saved_fpt
    iny
    iny
    lda [1],y
    sta saved_fpt+2
    pea 0
    pea 8
    pea 0
    pea custom_fpt
    ldx #$0a01
    jsl $e10000
    jcs failed
    pea $beef
    pea $1234
    ldx #$1408
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    pla
    cmp #$cafe
    jne failed
    pea $beef
    pea $1234
    ldx #$1408
    jsl poll_two
    jcs failed
    cmp #0
    jne failed
    pla
    cmp #$cafe
    jne failed
    pea 0
    pea 8
    lda saved_fpt+2
    pha
    lda saved_fpt
    pha
    ldx #$0a01
    jsl $e10000
    jcs failed
    tsc
    cmp saved_s
    jne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
passed: bra passed
.a16
poll_two:
    jsl $e10004
    rtl
custom_query:
    lda 7,s
    cmp #$1234
    jne failed
    lda #$cafe
    sta 9,s
    ldx #0
    ldy #2
    jml $e10184
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
halt: bra halt
.a16
saved_s: .word 0
generator: .word 0
saved_fpt: .dword 0
custom_fpt:
    .dword 21
    .repeat 19
        .dword 0
    .endrepeat
    .dword custom_query-1
