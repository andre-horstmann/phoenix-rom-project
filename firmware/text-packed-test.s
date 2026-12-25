; Public DrawChar checks against independently generated packed expectations.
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
.macro handle off
    lda off+2
    pha
    lda off
    pha
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    phk
    plb
    pea $6000
    pea $80
    pea $a0
    pea $4501
    call $0204
    pea $7000
    pld
    pea 0
    pea 0
    call $1c04
    pla
    sta 8
    pla
    sta 10
    pea 0
    pea $7400
    call $1804
    pea 0
    pea 0
    call $6704
    pla
    sta 0
    pla
    sta 2
    pea 0
    pea 0
    call $6704
    pla
    sta 4
    pla
    sta 6
    handle 0
    call $c604
    handle 4
    call $c804
    .ifdef OUTLINE_CACHE_TEST
    ldx #font_data_end-font-2
@font_copy:
    lda font,x
    sta f:$020000+font,x
    dex
    dex
    bpl @font_copy
    .endif
    pea 0
    pea font_handle
    call $9404
    pea 0
    call $9a04
    stz 12
    stz 24
text_case:
    lda 12
    clc
    adc #6000
    sta f:$000360
    ldx 12
    lda text_cases,x
    sta loc
    lda text_cases+2,x
    sta loc+8
    clc
    adc #8
    sta loc+12
    lda text_cases+4,x
    sta loc+10
    lda loc
    and #$80
    beq :+
    lda #32
    bra @width
:
    lda #16
@width:
    clc
    adc loc+10
    sta loc+14
    pea 0
    pea loc
    call $1d04
    pea 0
    pea loc+8
    call $1f04
    ldx 12
    lda text_cases+6,x
    ldx #0
    jsr install
    ldx 12
    lda text_cases+8,x
    ldx #4
    jsr install
    ldx 12
    lda text_cases+14,x
    pha
    call $9c04
    ldx 12
    lda text_cases+16,x
    pha
    call $a004
    ldx 12
    lda text_cases+18,x
    pha
    call $a204
    ldx 12
    lda text_cases+22,x
    sta f:$00747c
    lda text_cases+24,x
    sta f:$00748a
    lda text_cases+26,x
    sta f:$007486
    lda text_cases+28,x
    .ifdef OUTLINE_CACHE_TEST
    sta f:$020000+font+20
    .else
    sta f:font+20
    .endif
    lda text_cases+34,x
    pha
    call $9a04
    ldx #62
@reset:
    lda initial,x
    .ifdef OUTLINE_CACHE_TEST
    sta f:$027600,x
    .else
    sta f:$007600,x
    .endif
    dex
    dex
    bpl @reset
    ldx 12
    lda text_cases+10,x
    pha
    lda text_cases+12,x
    pha
    call $3a04
    tsc
    sta 22
    ldx 12
    lda text_cases+30,x
    pha
    call $a404
    tdc
    cmp #$7000
    jne failed
    tsc
    cmp 22
    jne failed
    ldx 12
    lda text_cases+10,x
    clc
    adc text_cases+32,x
    cmp f:$007442
    jne failed
    lda text_cases+12,x
    cmp f:$007440
    jne failed
    lda text_cases+20,x
    sta 18
    ldy #62
@compare:
    lda (18),y
    .ifdef OUTLINE_CACHE_TEST
    tyx
    cmp f:$027600,x
    .else
    cmp $7600,y
    .endif
    jne failed
    dey
    dey
    bpl @compare
    lda 24
    bne patched_complete
    lda 12
    clc
    adc #36
    sta 12
    cmp #text_cases_end-text_cases
    jcc text_case
    jsr clone_tables
    lda #1
    sta 24
    jsr patch_metric
    stz 12
    jmp text_case
patched_complete:
    lda guard_hits
    jeq failed
    ldx 34
    lda guard_entry
    sta f:$004000,x
    lda guard_entry+2
    sta f:$004002,x
    inc 24
    lda 24
    cmp #4
    beq @restore_root
    jsr patch_metric
    stz 12
    jmp text_case
@restore_root:
    lda 26
    sta f:$e103c0
    lda 28
    sta f:$e103c2
    .ifndef OUTLINE_CACHE_TEST
    jsr test_strings
    jsr test_constant_fills
    .endif
    handle 8
    call $1a04
    pea 0
    pea $7400
    call $1b04
    handle 0
    call $6804
    handle 4
    call $6804
    call $0304
    lda #$a5
    sta f:$000300
halt: bra halt
failed:
    sta f:$000362
    lda #$ff
    sta f:$000300
    bra halt
install:
    sta 16
    stx 14
    pea 0
    lda (16)
    pha
    lda 2,x
    pha
    lda 0,x
    pha
    call $1902
    ldx 14
    pea 0
    lda 16
    pha
    lda 2,x
    pha
    lda 0,x
    pha
    pea 0
    lda (16)
    pha
    call $2802
    rts
test_strings:
    ; Compare the three string APIs with public DrawChar calls, including the
    ; complete screen beneath a visible cursor, hidden/obscured states, and a
    ; patched width callback. All glyphs and cursor pixels belong to this test.
    pea 0
    pea string_loc
    call $1d04
    pea 0
    pea string_bounds
    call $1f04
    handle 0
    pea 0
    pea string_bounds
    call $6c04
    handle 4
    pea 0
    pea string_bounds
    call $6c04
    pea 0
    call $9a04
    pea 0
    call $9c04
    pea 0
    call $a004
    pea 3
    call $a204
    lda #0
    sta f:$00747c
    sta f:$00748a
    sta f:$007486
    sta f:font+20
    stz string_case
@case:
    lda string_case
    clc
    adc #8000
    sta f:$000360
    cmp #8008
    bne :+
    jsr clone_tables
    lda #1
    sta 24
    jsr patch_metric
    lda #1
    sta guard_string
:
    stz string_run
@run:
    call $9004
    ldx #31998
    lda #$5a5a
@clear:
    sta f:$e12000,x
    dex
    dex
    bpl @clear
    pea 0
    pea string_cursor
    call $8e04
    lda #15
    sta f:$e11010
    lda string_case
    cmp #4
    beq @far
    lda #12
    bra @mouse
@far:
    lda #100
@mouse:
    sta f:$e11012
    lda #1
    sta f:$006100
    lda #0
    sta f:$e11312
    call $9104
    lda string_case
    cmp #1
    bne :+
    call $9004
:
    lda string_case
    cmp #2
    bne :+
    call $9004
    call $9004
:
    lda string_case
    cmp #3
    bne :+
    call $9204
:
    pea 10
    pea 15
    call $3a04
    lda string_run
    bne @string
    lda string_case
    cmp #5
    jeq @capture
    cmp #6
    jeq @capture
    lda #3
    sta string_left
@chars:
    pea 65
    call $a404
    dec string_left
    bne @chars
    jmp @capture
@string:
    lda string_case
    cmp #5
    beq @empty_c
    cmp #6
    jeq @empty_text
    cmp #8
    beq @pascal
    and #3
    beq @pascal
    cmp #1
    beq @cstring
    pea 0
    pea string_bytes
    pea 3
    call $a704
    jmp @capture
@cstring:
    pea 0
    pea string_bytes
    call $a604
    jmp @capture
@pascal:
    pea 0
    pea string_pascal
    call $a504
    jmp @capture
@empty_c:
    pea 0
    pea string_bytes+3
    call $a604
    jmp @capture
@empty_text:
    pea 0
    pea 0
    pea 0
    call $a704
@capture:
    tdc
    cmp #$7000
    jne failed
    lda string_run
    beq @save
    lda f:$006100
    cmp string_count
    jne failed
    lda f:$e11310
    cmp string_drawn
    jne failed
    lda f:$e11312
    cmp string_obscured
    jne failed
    lda f:$007442
    cmp string_pen
    jne failed
    ldx #31998
@compare:
    lda f:$e12000,x
    cmp f:$028000,x
    jne failed
    dex
    dex
    bpl @compare
    inc string_case
    lda string_case
    cmp #9
    jeq @done
    jmp @case
@save:
    lda f:$006100
    sta string_count
    lda f:$e11310
    sta string_drawn
    lda f:$e11312
    sta string_obscured
    lda f:$007442
    sta string_pen
    ldx #31998
@copy:
    lda f:$e12000,x
    sta f:$028000,x
    dex
    dex
    bpl @copy
    inc string_run
    jmp @run
@done:
    lda guard_hits
    jeq failed
    stz guard_string
    lda 26
    sta f:$e103c0
    lda 28
    sta f:$e103c2
    call $9004
    rts
string_case: .word 0
string_run: .word 0
string_left: .word 0
string_count: .word 0
string_drawn: .word 0
string_obscured: .word 0
string_pen: .word 0
guard_string: .word 0
string_loc: .word $80
    .dword $e12000
    .word 160,0,0,200,640
string_bounds: .word 0,0,200,640
string_pascal: .byte 3
string_bytes: .byte "AAA",0
string_cursor: .word 2,2,$0fff,$f000,$0fff,$f000,0,0
test_constant_fills:
    stz fill_pass
@pass:
    lda fill_pass
    and #3
    asl a
    tax
    lda fill_phase_words,x
    sta fill_expected
    lda fill_pass
    and #3
    eor #$ffff
    inc a
    sta fill_loc+10
    sta fill_bounds+2
    clc
    adc #128
    sta fill_loc+14
    sta fill_bounds+6
    lda fill_pass
    cmp #4
    bcc @contained
    lda #$fff0
    bra @address
@contained:
    lda #$2000
@address:
    sta fill_loc+2
    handle 0
    pea 0
    pea fill_bounds
    call $6c04
    handle 4
    pea 0
    pea fill_bounds
    call $6c04
    pea 0
    pea fill_loc
    call $1d04
    pea 0
    pea fill_bounds
    call $1f04
    lda fill_pass
    clc
    adc #7000
    sta f:$000360
    lda fill_loc+2
    sta 30
    lda fill_loc+4
    sta 32
    ldy #126
    lda #$5a5a
@clear:
    sta [30],y
    dey
    dey
    bpl @clear
    sta f:$021ffe
    sta f:$022080
    sta f:$02ffee
    sta f:$030070
    pea 0
    pea fill_bounds
    pea 0
    pea fill_pattern
    call $5704
    ldy #126
@compare:
    lda [30],y
    cmp fill_expected
    jne failed
    dey
    dey
    bpl @compare
    lda f:$021ffe
    cmp #$5a5a
    jne failed
    lda f:$022080
    cmp #$5a5a
    jne failed
    lda f:$02ffee
    cmp #$5a5a
    jne failed
    lda f:$030070
    cmp #$5a5a
    jne failed
    inc fill_pass
    lda fill_pass
    cmp #8
    jeq @done
    jmp @pass
@done:
    rts
fill_pass: .word 0
fill_expected: .word 0
fill_loc: .word $80
    .dword $022000
    .word 32,0,0,4,128
fill_bounds: .word 0,0,4,128
fill_pattern: .repeat 16
    .word $a53c
    .endrepeat
clone_tables:
    lda f:$e103c0
    sta 26
    sta 30
    lda f:$e103c2
    sta 28
    sta 32
    ldy #62
@tpt:
    lda [30],y
    sta $4800,y
    dey
    dey
    bpl @tpt
    ldy #16
    lda [30],y
    tax
    iny
    iny
    lda [30],y
    sta 32
    stx 30
    ldy #1022
@fpt:
    lda [30],y
    sta $4000,y
    dey
    dey
    bpl @fpt
    lda #$4000
    sta $4810
    stz $4812
    lda #$4800
    sta f:$e103c0
    lda #0
    sta f:$e103c2
    rts
patch_metric:
    lda 24
    dec a
    asl a
    tax
    lda metric_functions,x
    asl a
    asl a
    tax
    stx 34
    lda f:$004000,x
    sta guard_entry
    clc
    adc #1
    sta guard_target
    lda f:$004002,x
    sta guard_entry+2
    adc #0
    sta guard_target+2
    lda #.loword(guard_wrapper-1)
    sta f:$004000,x
    lda #0
    sta f:$004002,x
    sta guard_hits
    rts
; RAM tools receive an extra dispatcher RTL. Remove only that return before
; forwarding to the unchanged Phoenix ROM function, preserving A/X/Y/D/DB/P.
guard_wrapper:
    php
    pha
    lda f:guard_string
    beq :+
    lda f:$006100
    bne guard_bad_count
:
    lda f:guard_hits
    inc a
    sta f:guard_hits
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    jml [guard_target]
guard_bad_count:
    jmp failed
metric_functions: .word $a8,$ac,$96
guard_target: .dword 0
guard_entry: .dword 0
guard_hits: .word 0
loc: .word $80
    .ifdef OUTLINE_CACHE_TEST
    .dword $027600
    .else
    .dword $007600
    .endif
    .word 8,0,0,8,32
font_handle:
    .ifdef OUTLINE_CACHE_TEST
    .dword $020000+font
    .else
    .dword font
    .endif
    .word 0
font:
    .word 6,0,0,3,$0101,3
    .ifdef WIDE_TEXT_TEST
    .word 0,65,65,24,0,0,4,4
    .else
    .word 0,65,65,8,0,0,4,4
    .endif
font_ow:
    .word (font_widths-font_ow)/2
    .ifdef WIDE_TEXT_TEST
    .word 3,1,0,3
    .byte $b5,$6a,$99,$b5,$6a,$99
    .byte $6a,$99,$e1,$6a,$99,$e1
    .byte $99,$e1,$b5,$99,$e1,$b5
    .byte $e1,$b5,$6a,$e1,$b5,$6a
    .word 0,24,48
font_widths: .word 25,25,$ffff
.ifdef OUTLINE_TEXT_TEST
.include "outline-wide-text-packed-fixtures.inc"
.else
.include "wide-text-packed-fixtures.inc"
.endif
    .else
    .word 3,1,0,1
    .byte $b5,$b5,$6a,$6a,$99,$99,$e1,$e1
    .word 0,8,16
font_widths: .word 9,9,$ffff
font_data_end:
    .ifdef OUTLINE_TEXT_TEST
.include "outline-text-packed-fixtures.inc"
    .else
    .ifdef VERTICAL_TEXT_TEST
.include "vertical-text-packed-fixtures.inc"
    .else
    .ifdef PATTERN_TEXT_TEST
.include "pattern-text-packed-fixtures.inc"
    .else
.include "text-packed-fixtures.inc"
    .endif
    .endif
    .endif
    .endif
