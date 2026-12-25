.setcpu "6502"

HOME = $fc58
RDKEY = $fd0c
COUT = $fded
RESULT = $0300
OUTPUT_HOOK_VALUE = $0301

.macro expect address, value, code
    lda address
    cmp #value
    beq :+
    lda #code
    jmp failed
:
.endmacro

.macro output value
    lda #value
    jsr COUT
.endmacro

.code
    lda #$5a
    sta $0478                   ; Text-page hole
    jsr HOME
    expect $05ac, $a0, $01     ; Boot banner cleared
    expect $0478, $5a, $02
    expect $24, 0, $03
    expect $25, 0, $03

    ldx #$55
    ldy #$66
    sec
    sed
    output $c1
    bcc bad_registers
    cmp #$c1
    bne bad_registers
    cpx #$55
    bne bad_registers
    cpy #$66
    bne bad_registers
    php
    pla
    cld
    and #$08
    bne :+
bad_registers:
    lda #$04
    jmp failed
:
    expect $0400, $c1, $05
    output $8d
    output $c2
    output $88
    output $c3
    output $8a
    output $c4
    expect $0480, $c3, $06
    expect $0501, $c4, $06
    expect $24, 2, $07
    expect $25, 2, $07

    ; Use a narrow window straddling two groups of text rows.
    lda #3
    sta $20
    lda #2
    sta $21
    lda #7
    sta $22
    lda #9
    sta $23
    lda #$5a
    sta $0782
    sta $042d
    jsr HOME
    expect $0782, $5a, $08
    expect $042d, $5a, $08
    expect $0783, $a0, $09
    expect $042b, $a0, $09
    expect $25, 7, $0a
    output $c1
    output $c2
    output $c3
    output $c4
    expect $0783, $c3, $0b
    expect $0784, $c4, $0b
    expect $042b, $a0, $0b
    expect $042c, $a0, $0b
    expect $0782, $5a, $08
    expect $042d, $5a, $08
    output $88
    expect $24, 1, $0c
    expect $25, 7, $0c
    expect $28, $83, $0c
    expect $29, $07, $0c
    lda #$3f
    sta $32
    output $c5
    expect $0784, $05, $0d
    lda #$ff
    sta $32

    ; A caller can redirect both standard I/O vectors.
    ldx #3
@save_vectors:
    lda $36,x
    sta saved_vectors,x
    dex
    bpl @save_vectors
    lda #<test_output
    sta $36
    lda #>test_output
    sta $37
    lda #<test_input
    sta $38
    lda #>test_input
    sta $39
    output $d8
    expect OUTPUT_HOOK_VALUE, $d8, $0e
    jsr RDKEY
    cmp #$d2
    beq :+
    lda #$0f
    jmp failed
:
    ldx #3
@restore_vectors:
    lda saved_vectors,x
    sta $36,x
    dex
    bpl @restore_vectors

    lda #0
    sta $20
    sta $22
    lda #40
    sta $21
    lda #24
    sta $23
    jsr HOME
    ldx #0
@prompt:
    lda prompt,x
    beq @wait_for_a
    jsr COUT
    inx
    bne @prompt
@wait_for_a:
    lda #$40
    sta RESULT
    ldx #$55
    ldy #$66
    jsr RDKEY
    cmp #$e1
    bne bad_key
    cpx #$55
    bne bad_key
    cpy #$66
    bne bad_key
    pha
    expect $0408, $a0, $11
    pla
    jsr COUT
    lda #$41
    sta RESULT
    jsr RDKEY
    cmp #$8d
    bne bad_key
    jsr COUT
    output $cf
    output $cb
    expect $0480, $cf, $12
    expect $0481, $cb, $12
    lda #$a5
    bne failed
bad_key:
    lda #$10
failed:
    sta RESULT
@stop:
    jmp @stop

test_output:
    sta OUTPUT_HOOK_VALUE
    rts

test_input:
    lda #$d2
    rts

prompt:
    .byte "M2 KEY: ", 0
saved_vectors:
    .res 4, 0
