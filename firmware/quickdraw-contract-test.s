; Public QuickDraw compatibility contracts and native ROM-dependent RAM exits.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro pushhandle label
    lda label+2
    pha
    lda label
    pha
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    pea $7000
    pld
    tsc
    sta saved_s
    lda #5100
    sta f:$000360
    pea $6200
    pea $80
    pea 160
    pea $4501
    call $0204
    pea 0
    pea 1
    call $8704
    stz index
@random:
    pea 0
    call $8604
    pla
    ldx index
    cmp random_words,x
    jne failed
    inc index
    inc index
    lda index
    cmp #random_words_end-random_words
    bcc @random
    stz index
@ratios:
    pea 0
    pea 0
    ldx index
    lda ratios,x
    pha
    lda ratios+2,x
    pha
    call $0e0b
    ldx index
    pla
    cmp ratios+4,x
    jne failed
    pla
    cmp ratios+6,x
    jne failed
    txa
    clc
    adc #8
    sta index
    cmp #ratios_end-ratios
    bcc @ratios
    pea 2
    pea 0
    pea pattern
    call $3904
    lda #$aaaa
    jsr check_pattern
    lda #5101
    sta f:$000360
    ; A copied visible region must not overwrite the independent clip region.
    pea 0
    pea 0
    call $6704
    pla
    sta first
    pla
    sta first+2
    pea 0
    pea 0
    call $6704
    pla
    sta second
    pla
    sta second+2
    pushhandle first
    pea 0
    pea rectangle
    call $6c04
    pushhandle first
    call $b404
    pushhandle second
    call $b504
    lda second
    sta 10
    lda second+2
    sta 12
    ldy #2
    lda [10],y
    pha
    lda [10]
    sta 10
    pla
    sta 12
    lda [10]
    cmp #10
    jne failed
    ldy #2
    ldx #0
@bounds:
    lda [10],y
    cmp rectangle,x
    jne failed
    inx
    inx
    iny
    iny
    cpy #10
    bcc @bounds
    pushhandle second
    call $2504
    ldy #2
    lda [10],y
    cmp #$8001                 ; The independent initial clip is unbounded.
    jne failed
    pushhandle first
    call $6804
    pushhandle second
    call $6804
    ; Native $FE:16BA receives the saved-D, two-RTL RAM wrapper frame.
    lda #5102
    sta f:$000360
    lda f:$e103c0
    sta 10
    lda f:$e103c2
    sta 12
    ldy #16
    lda [10],y
    sta original_fpt
    iny
    iny
    lda [10],y
    sta original_fpt+2
    pea 0
    pea 4
    pea 0
    pea qd_patch
    call $0a01
    lda f:$e100bc
    sta original_busy
    pea 3
    pea 0
    pea pattern
    call $3904
    lda #$ffff
    jsr check_pattern
    lda f:$e100bc
    cmp original_busy
    jne failed
    lda f:$e103c0
    sta 10
    lda f:$e103c2
    sta 12
    ldy #16
    lda original_fpt
    sta [10],y
    iny
    iny
    lda original_fpt+2
    sta [10],y
    call $0304
    tsc
    cmp saved_s
    jne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@done: bra @done
.a16
check_pattern:
    ldx #30
@word:
    cmp pattern,x
    jne failed
    dex
    dex
    bpl @word
    lda guard_before
    cmp #$5aa5
    jne failed
    cmp guard_after
    jne failed
    rts
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$5a
    sta f:$000300
@stop: bra @stop
.a16
saved_s: .word 0
index: .word 0
first: .dword 0
second: .dword 0
original_fpt: .dword 0
original_busy: .word 0
rectangle: .word 2,3,20,40
guard_before: .word $5aa5
pattern: .res 32
guard_after: .word $5aa5
qd_patch:
    .dword $3a
    .dword patch_boot-1
    .res $37*4,0
    .dword solid_wrapper-1
patch_boot:
    lda #0
    rtl
solid_wrapper:
    pha
    jsl $e10064
    pla
    phd
    tcd
    jml $fe16ba
random_words:
    .word $41a7
    .word $3af1
    .word $acd9
    .word $0c2a
    .word $b782
    .word $dac8
    .word $8ed8
    .word $09fe
    .word $2f43
    .word $044d
    .word $9898
    .word $3c55
    .word $128c
    .word $dbe2
    .word $d4b3
    .word $3747
    .word $3917
    .word $4111
    .word $c398
    .word $4954
    .word $2e2f
    .word $2b11
    .word $962d
    .word $8b05
    .word $3258
    .word $66f5
    .word $816b
    .word $9dd6
    .word $7788
    .word $9d07
    .word $6499
    .word $b492
random_words_end:

ratios:
    .word $0008,$000a,$cccc,$0000
    .word $fff8,$000a,$3334,$ffff
    .word $0008,$fff6,$3334,$ffff
    .word $fff8,$fff6,$cccc,$0000
    .word $0001,$0003,$5555,$0000
    .word $0003,$0002,$8000,$0001
    .word $7fff,$0001,$0000,$7fff
    .word $8000,$0001,$0000,$8000
    .word $8000,$ffff,$ffff,$7fff
    .word $0001,$0000,$ffff,$7fff
    .word $ffff,$0000,$0000,$8000
    .word $0000,$0000,$ffff,$7fff
ratios_end:
