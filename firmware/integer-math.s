.setcpu "65816"
.macpack longbranch
.export long_divide, multiply, im_boot_init, hex_it
.include "handle-return.inc"
.segment "TOOLBOX"
.a16
.i16
; Integer Math has no boot-time state or work area (IMBootInit, $010B).
im_boot_init:
    lda #0
    clc
    rtl
hex_it:
    jml $ff0000+hex_it_impl
long_divide:
    jml $ff0000+divide_impl
multiply:
    jml $ff0000+multiply_impl
.segment "EXT_TOOLBOX"
; Unsigned 32/32 division. Stack results are quotient followed by remainder.
; Locals: divisor 1/3, dividend/quotient 5/7, remainder 9/11.
divide_impl:
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 23,s
    sta 1
    lda 25,s
    sta 3
    lda 27,s
    sta 5
    lda 29,s
    sta 7
    stz 9
    stz 11
    lda 1
    ora 3
    jeq @zero
    lda 7
    cmp 3
    bcc @smaller
    bne @power
    lda 5
    cmp 1
    bcc @smaller
@power:
    lda 3
    bne @long
    lda 1
    dec a
    sta 9
    and 1
    bne @not_power
    lda 5
    and 9
    sta 9
@power_shift:
    lsr 1
    beq @ok
    lsr 7
    ror 5
    bra @power_shift
@not_power:
    stz 9
    lda 7
    bne @long
    ldx #16
@word_bit:
    asl 5
    rol 9
    bcs @word_subtract
    lda 9
    cmp 1
    bcc @word_next
@word_subtract:
    lda 9
    sec
    sbc 1
    sta 9
    inc 5
@word_next:
    dex
    bne @word_bit
@ok:
    lda #0
    jmp @results
@smaller:
    lda 5
    sta 9
    lda 7
    sta 11
    stz 5
    stz 7
    bra @ok
@long:
    ldx #32
@bit:
    asl 5
    rol 7
    rol 9
    rol 11
    bcs @subtract             ; The remainder can temporarily have 33 bits.
    lda 11
    cmp 3
    bcc @next
    bne @subtract
    lda 9
    cmp 1
    bcc @next
@subtract:
    lda 9
    sec
    sbc 1
    sta 9
    lda 11
    sbc 3
    sta 11
    inc 5                     ; The shifted quotient's low bit is zero.
@next:
    dex
    bne @bit
    lda #0
    bra @results
@zero:
    lda #$0b01               ; ROM 01: quotient = numerator, remainder = zero.
@results:
    pha
    lda 5
    sta 33,s
    lda 7
    sta 35,s
    lda 9
    sta 37,s
    lda 11
    sta 39,s
    pla
    finish_call 8

; Unsigned 16 x 16 -> 32-bit product, no shared arithmetic scratch.
multiply_impl:
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 25,s
    sta 1
    stz 3
    lda 23,s
    sta 5
    stz 7
    stz 9
    ldx #16
@bit:
    lsr 5
    bcc @shift
    lda 7
    clc
    adc 1
    sta 7
    lda 9
    adc 3
    sta 9
@shift:
    asl 1
    rol 3
    dex
    bne @bit
    lda 7
    sta 27,s
    lda 9
    sta 29,s
    lda #0
    finish_call 4

.export fix_multiply
.include "event-frame.inc"
.segment "TOOLBOX"
fix_multiply:
    jml $ff0000+fix_multiply_impl
.segment "EXT_TOOLBOX"
; Signed 16.16 multiplication: retain exactly bits16..47 of the 64-bit
; product, including discarded-low-bit truncation for negative products.
fix_multiply_impl:
    event_enter
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    lda 47,s
    sta 1
    lda 49,s
    sta 3
    eor 7
    and #$8000
    sta 25
    lda 3
    bpl @first_abs
    lda 1
    eor #$ffff
    clc
    adc #1
    sta 1
    lda 3
    eor #$ffff
    adc #0
    sta 3
@first_abs:
    lda 7
    bpl @second_abs
    lda 5
    eor #$ffff
    clc
    adc #1
    sta 5
    lda 7
    eor #$ffff
    adc #0
    sta 7
@second_abs:
    lda 1
    sta 9
    lda 3
    sta 11
    stz 13
    stz 15
    stz 17
    stz 19
    stz 21
    stz 23
    ; Integer 16.16 factors have sixteen known zero low product bits. Skip
    ; those bit iterations while retaining exactly the same 64-bit product.
    lda 5
    bne @first_integer
    lda 7
    sta 5
    stz 7
    lda 11
    sta 13
    lda 9
    sta 11
    stz 9
    bra @ready
@first_integer:
    lda 1
    bne @ready
    lda 5
    sta 11
    lda 7
    sta 13
    stz 9
    lda 3
    sta 5
    stz 7
@ready:
    lda 5
    ora 7
    beq @computed
@bit:
    lsr 7
    ror 5
    bcc @shift
    lda 17
    clc
    adc 9
    sta 17
    lda 19
    adc 11
    sta 19
    lda 21
    adc 13
    sta 21
    lda 23
    adc 15
    sta 23
@shift:
    lda 5
    ora 7
    beq @computed
    asl 9
    rol 11
    rol 13
    rol 15
    bra @bit
@computed:
    lda 25
    beq @result
    lda 17
    eor #$ffff
    clc
    adc #1
    sta 17
    lda 19
    eor #$ffff
    adc #0
    sta 19
    lda 21
    eor #$ffff
    adc #0
    sta 21
@result:
    lda 19
    sta 51,s
    lda 21
    sta 53,s
    lda #0
    event_finish 8

.export fix_round
.segment "TOOLBOX"
fix_round:
    jml $ff0000+fix_round_impl
.segment "EXT_TOOLBOX"
fix_round_impl:
    event_enter
    lda 45,s
    sta 5
    lda 43,s
    bpl @rounded
    lda 5
    cmp #$7fff
    beq @rounded
    inc 5
@rounded:
    lda 5
    sta 47,s
    lda #0
    event_finish 4

.export divide_word
.segment "TOOLBOX"
divide_word:
    jml $ff0000+divide_word_impl
.segment "EXT_TOOLBOX"
divide_word_impl:
    event_enter
    lda 43,s
    sta 1
    jeq @zero
    lda 45,s
    sta 3
    stz 9
    stz 11
    lda 35
    cmp #$0a0b
    bne @unsigned
    lda 3
    and #$8000
    sta 11
    lda 3
    eor 1
    and #$8000
    sta 9
    lda 1
    bpl :+
    eor #$ffff
    inc a
    sta 1
:
    lda 3
    bpl @unsigned
    eor #$ffff
    inc a
    sta 3
@unsigned:
    stz 5
    ldx #16
@bit:
    asl 3
    rol 5
    bcs @subtract
    lda 5
    cmp 1
    bcc @next
@subtract:
    lda 5
    sec
    sbc 1
    sta 5
    inc 3
@next:
    dex
    bne @bit
    lda 9
    beq :+
    lda 3
    eor #$ffff
    inc a
    sta 3
:
    lda 11
    beq :+
    lda 5
    eor #$ffff
    inc a
    sta 5
:
    lda 3
    sta 47,s
    lda 5
    sta 49,s
    lda #0
    bra @done
@zero:
    ; ROM 01 leaves the quotient result space untouched on divide by zero.
    lda #0
    sta 49,s
    lda #$0b01
@done:
    event_finish 4

; Hexit($2A0B): four ASCII hexadecimal bytes in the reserved stack result.
hex_it_impl:
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 23,s
    sta 1
    ldy #3
@digit:
    lda 1
    and #$000f
    tax
    sep #$20
.a8
    lda f:$ff0000+hex_digits,x
    tyx
    sta 5,x
    rep #$20
.a16
    lsr 1
    lsr 1
    lsr 1
    lsr 1
    dey
    bpl @digit
    lda 5
    sta 25,s
    lda 7
    sta 27,s
    lda #0
    finish_call 2
hex_digits: .byte "0123456789ABCDEF"

.export long_multiply
.segment "TOOLBOX"
long_multiply:
    jml $fe0000+long_multiply_impl
.segment "ROM_LONG_MULTIPLY"
; Unsigned 32 x 32 ->64. The low half also represents signed multiplication
; modulo 2^32. All partial products and saved context belong to this call.
long_multiply_impl:
    event_enter
    lda 43
    sta 9
    lda 45
    sta 11
    lda 47
    sta 1
    lda 49
    sta 3
    stz 5
    stz 7
    stz 13
    stz 15
    stz 17
    stz 19
@bit:
    lda 9
    ora 11
    beq @result
    lsr 11
    ror 9
    bcc @shift
    clc
    lda 13
    adc 1
    sta 13
    lda 15
    adc 3
    sta 15
    lda 17
    adc 5
    sta 17
    lda 19
    adc 7
    sta 19
@shift:
    asl 1
    rol 3
    rol 5
    rol 7
    bra @bit
@result:
    lda 13
    sta 51
    lda 15
    sta 53
    lda 17
    sta 55
    lda 19
    sta 57
    lda #0
    event_finish 8

; HiWord/LoWord extract a stack value without dereferencing the input.
.export hi_word
.segment "ROM_INTEGER_WORD_GATE"
hi_word:
    jml $fe0000+hi_word_impl
.segment "ROM_INTEGER_WORD"
hi_word_impl:
    event_enter
    lda 35
    cmp #$190b
    beq @low
    lda 45,s
    bra @result
@low:
    lda 43,s
@result:
    sta 47,s
    lda #0
    event_finish 4

.export fix_ratio
.segment "ROM_FIX_RATIO_GATE"
fix_ratio:
    jml $fe0000+fix_ratio_impl
.segment "ROM_FIX_RATIO"
; Signed integer ratio as 16.16. The fractional result truncates toward zero, as observed through the API.
fix_ratio_impl:
    event_enter
    lda 43,s
    sta 1
    lda 45,s
    sta 3
    eor 1
    and #$8000
    sta 9
    lda 1
    bpl :+
    eor #$ffff
    inc a
    sta 1
:
    lda 3
    bpl :+
    eor #$ffff
    inc a
    sta 3
:
    stz 5
    stz 7
    lda 1
    jeq @overflow
    ldx #32
@bit:
    asl 5
    rol 3
    rol 7
    lda 7
    cmp 1
    bcc @next
    sec
    sbc 1
    sta 7
    inc 5
@next:
    dex
    bne @bit
@sign:
    lda 3
    cmp #$8000
    bcc @negative
    bne @overflow
    lda 5
    bne @overflow
    lda 9
    beq @overflow
@negative:
    lda 9
    beq @store
    lda 5
    eor #$ffff
    clc
    adc #1
    sta 5
    lda 3
    eor #$ffff
    adc #0
    sta 3
@store:
    lda 5
    sta 47,s
    lda 3
    sta 49,s
    lda #0
    event_finish 4
@overflow:
    lda #$ffff
    sta 5
    lda #$7fff
    sta 3
    lda 9
    beq @store
    stz 5
    lda #$8000
    sta 3
    bra @store
