; Synthetic RAM tools verify that only explicit ROM-dependent wrappers bridge.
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
.macro install number, table
    pea 0
    pea number
    pea 0
    pea table
    call $0a01
.endmacro
.macro fp_call
    pea 0
    pea source
    pea 0
    pea dest
    pea $040e
    call $090a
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
    lda #5200
    sta f:$000360
    install 8, sound_patch
    pea 0
    call $0408
    pla
    cmp #$0303
    jne failed
    sep #$20
.a8
    lda #$fe
    sta sound_version+11
    rep #$20
.a16
    pea 0
    call $0408
    pla
    cmp #$a55a
    jne failed
    lda #5201
    sta f:$000360
    pea $6000
    call $020a
    install $0a, sane_patch
    fp_call
    lda dest+6
    cmp #$8000
    jne failed
    lda dest+8
    cmp #$3fff
    jne failed
    sep #$20
.a8
    lda #$fd
    sta sane_fp+79
    rep #$20
.a16
    fp_call
    lda dest
    cmp #$a55a
    jne failed
    tsc
    cmp saved_s
    jne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@done: bra @done
.a16
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$5a
    sta f:$000300
@stop: bra @stop
.a16
saved_s: .word 0
source: .word 1
dest: .res 10
sound_patch:
    .dword 5, boot-1, 0, 0, sound_version-1
sane_patch:
    .dword 10, boot-1
    .res 7*4,0
    .dword sane_fp-1
boot:
    lda #0
    clc
    rtl
sound_version:
    bra @custom
    .res 6,$ea
    .byte $5c,$55,$3e,$ff      ; Unexecuted native dependency marker.
@custom:
    lda #$a55a
    sta 7,s
    lda #0
    clc
    rtl
sane_fp:
    phd
    tcd
    stz $7a
    lda 11,s
    sta 1
    lda 13,s
    sta 3
    lda #$a55a
    sta [1]
    pld
    ldx #0
    ldy #10
    jml $e10184
    .res 76-(*-sane_fp),$ea
    .byte $5c,$b8,$d3,$fe      ; Unexecuted native dependency marker.
