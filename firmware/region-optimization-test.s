; Independent coordinate-oracle fixtures: region algebra and packed region fills.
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
    pea $0080
    pea $00a0
    pea $4501
    call $0204
    pea $7000
    pld
    pea 0
    pea 0
    call $1c04
    pla
    sta 20
    pla
    sta 22
    stz 12
@new:
    pea 0
    pea 0
    call $6704
    ldx 12
    pla
    sta 0,x
    pla
    sta 2,x
    inx
    inx
    inx
    inx
    stx 12
    cpx #12
    bcc @new
    stz 12
    stz 40
boolean_case:
    lda 12
    clc
    adc #700
    sta f:$000360
    lda 40
    beq :+
    lda f:$000360
    clc
    adc #4000
    sta f:$000360
:
    ldx 12
    lda boolean_cases,x
    ldx #0
    jsr install
    ldx 12
    lda boolean_cases+2,x
    ldx #4
    jsr install
    ldx 12
    lda boolean_cases+4,x
    sta 18
    lda boolean_cases+8,x
    sta 26
    stz 48
    stz 50
    lda 40
    beq :+
    jsr block_alias_growth
    handle 0
    call $2002
    handle 4
    call $2002
:
    lda 40
    cmp #2
    bne :+
    tsc
    sta 58
    lda #$a55a
    sta f:$00bd48
    lda #$bfff
    tcs
:
    lda f:$e100ff
    and #$ff
    sta 44
    tsc
    sta 46
    handle 0
    handle 4
    ldx 26
    lda 2,x
    pha
    lda 0,x
    pha
    lda f:$000360
    inc a
    sta f:$000360
    ldx 12
    lda boolean_cases+6,x
    tax
    lda 40
    beq @public
    jsl native_boolean_stub
    bra @returned
@public:
    jsl $e10000
@returned:
    jcs failed
    cmp #0
    jne failed
    tdc
    cmp #$7000
    jne failed
    tsc
    cmp 46
    jne failed
    lda 40
    cmp #2
    bne :+
    lda 58
    tcs
    lda f:$00bd48
    cmp #$a55a
    jne failed
:
    lda f:$e100ff
    and #$ff
    cmp 44
    jne failed
    jsr compare_region
    lda 40
    beq @unlocked
    ldx #0
@lock_check:
    lda 0,x
    sta 28
    lda 2,x
    sta 30
    ldy #4
    lda [28],y
    bit #$8000
    jne failed
    inx
    inx
    inx
    inx
    cpx #8
    bcc @lock_check
@unlocked:
    lda 48
    ora 50
    beq :+
    handle 48
    call $1002
:
    lda 12
    clc
    adc #10
    sta 12
    cmp #boolean_cases_end-boolean_cases
    jcc boolean_case
    inc 40
    lda 40
    cmp #3
    bcs :+
    stz 12
    jmp boolean_case
:
    pea 0
    pea $7400
    call $1804
    handle 0
    call $c604
    handle 4
    call $c804
    stz 12
graphics_case:
    lda 12
    clc
    adc #2000
    sta f:$000360
    ldx 12
    lda graphics_cases,x
    sta loc
    lda graphics_cases+2,x
    sta loc+8
    clc
    adc #8
    sta loc+12
    lda graphics_cases+4,x
    sta loc+10
    lda loc
    and #$80
    beq :+
    lda #16
    bra @width
:
    lda #8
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
    lda graphics_cases+6,x
    ldx #0
    jsr install
    ldx 12
    lda graphics_cases+8,x
    ldx #4
    jsr install
    ldx 12
    lda graphics_cases+10,x
    ldx #8
    jsr install
    ldx 12
    lda graphics_cases+12,x
    cmp #$fffe
    bcs @icon_modes
    lda graphics_cases+14,x
    and #$3000
    sta 52
    lda graphics_cases+14,x
    and #$cfff
    sta 54
    and #$bfff
    sta f:$007448
    lda 54
    cmp #$4000
    beq @constant_pattern_flag
    stz 54
    bra @set_pen_mask
@constant_pattern_flag:
    lda #1
    sta 54
    bra @set_pen_mask
@icon_modes:
    stz 52
    stz 54
@set_pen_mask:
    ldx #6
@mask_word:
    lda 52
    beq @full_mask
    bit #$1000
    beq :+
    lda #0
    bra @mask_ready
:
    lda pen_mask,x
    bra @mask_ready
@full_mask:
    lda #$ffff
@mask_ready:
    sta f:$00746a,x
    dex
    dex
    bpl @mask_word
    ldx #30
@pixels:
    lda initial,x
    sta f:$007600,x
    lda 54
    beq @ordinary_pattern
    lda constant_pattern,x
    bra @pattern_ready
@ordinary_pattern:
    lda pattern,x
@pattern_ready:
    sta f:$00744a,x
    sta f:$007420,x
    dex
    dex
    bpl @pixels
    ldx 12
    lda graphics_cases+12,x
    sta 26
    .ifdef COPY_SPANS_TEST
    jmp @copy_pixels
    .else
    cmp #$fffe
    jcs @icon
    cmp #$5704
    jeq @fill_rect
    cmp #$5304
    jeq @frame_rect
    handle 8
    lda 26
    cmp #$7d04
    jne @draw
    pea 0
    pea pattern
    jmp @draw
    .endif
    .ifdef COPY_SPANS_TEST
@copy_pixels:
    lda loc
    sta copy_loc
    ldx #6
@copy_bounds:
    lda loc+8,x
    sta copy_loc+8,x
    dex
    dex
    bpl @copy_bounds
    ldx 12
    lda graphics_cases+12,x
    cmp #$ffff
    bne @copy_disjoint
    lda #$7600
    sta copy_loc+2
    stz copy_loc+4
    bra @copy_args
@copy_disjoint:
    lda #$2000
    sta copy_loc+2
    lda #2
    sta copy_loc+4
    ldx #30
@copy_source:
    lda pattern,x
    sta f:$022000,x
    dex
    dex
    bpl @copy_source
@copy_args:
    pea 0
    pea copy_loc
    pea 0
    pea copy_loc+8
    lda loc+10
    ldx 26
    cpx #$fffa
    bcc :+
    cpx #$fffd
    bcs :+
    pha
    txa
    eor #$ffff
    sec
    sbc #2
    clc
    adc 1,s
    sta 1,s
    pla
:
    pha
    lda loc+8
    pha
    ldx 12
    lda graphics_cases+14,x
    pha
    ldx #$d604
    jsl $e10000
    jcs failed
    jmp @graphics_complete
    .else
@icon:
    ldx #6
@save_icon_work:
    lda f:$006000,x
    sta 56,x
    lda loc+8,x
    sta f:$006000,x
    dex
    dex
    bpl @save_icon_work
    lda 26
    cmp #$fffe
    bne :+
    lda f:$006002
    inc a
    sta f:$006002
:
    ldx #30
@icon_data:
    lda initial,x
    sta f:$022000,x
    lda pattern,x
    sta f:$022100,x
    dex
    dex
    bpl @icon_data
    lda #$2000
    sta f:$0060ee
    lda #$2100
    sta f:$0060ea
    lda #2
    sta f:$0060f0
    sta f:$0060ec
    lda #4
    sta f:$0060d2
    .ifdef PALETTE_ICON_TEST
    lda #0
    .else
    lda #$8000
    .endif
    sta f:$0060fe
    ldx 12
    lda graphics_cases+14,x
    sta f:$0060e4
    phd
    pea $6000
    pld
    jsl $e01eb0
    pld
    jcs failed
    cmp #0
    jne failed
    ldx #6
@restore_icon_work:
    lda 56,x
    sta f:$006000,x
    dex
    dex
    bpl @restore_icon_work
    jmp @compared_draw
@frame_rect:
    pea 0
    pea loc+8
    bra @draw
    .endif
@fill_rect:
    pea 0
    pea loc+8
    pea 0
    lda 54
    beq :+
    pea constant_pattern
    bra @draw
:
    pea pattern
@draw:
    ldx 26
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
@compared_draw:
@graphics_complete:
    ldx 12
    lda graphics_cases+16,x
    sta 18
    ldy #30
@compare:
    lda (18),y
    cmp $7600,y
    jne failed
    dey
    dey
    bpl @compare
    lda 12
    clc
    adc #18
    sta 12
    cmp #graphics_cases_end-graphics_cases
    jcc graphics_case
    ; A solid authored 3x3 glyph under the same complex clip/visibility.
    pea 0
    pea font_handle
    call $9404
    pea 0
    call $9c04
    pea 0
    call $a004
    pea 15
    call $a204
    stz 12
font_case:
    lda 12
    clc
    adc #3000
    sta f:$000360
    lda 12
    pha
    call $9a04
    ldx #30
@reset_font:
    lda initial,x
    sta f:$007600,x
    dex
    dex
    bpl @reset_font
    pea 0
    pea 1
    call $3a04
    pea 65
    call $a404
    lda #font_pixels
    ldx 12
    beq :+
    lda #underline_pixels
:
    sta 18
    ldy #30
@font_compare:
    lda (18),y
    cmp $7600,y
    jne failed
    dey
    dey
    bpl @font_compare
    lda 12
    bne font_done
    lda #4
    sta 12
    jmp font_case
font_done:
    pea 0
    pea $7400
    call $1a04
    handle 20
    call $1b04
    handle 0
    call $6804
    handle 4
    call $6804
    handle 8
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
block_alias_growth:
    lda 26
    cmp #8
    beq @done
    tax
    lda 0,x
    sta 28
    lda 2,x
    sta 30
    lda [28]
    sta 32
    ldy #2
    lda [28],y
    sta 34
    ldy #8
    lda [28],y
    clc
    adc #15
    and #$fff0
    clc
    adc 32
    sta 32
    lda 34
    adc #0
    sta 34
    ; A live fixed guard (or an existing collision there) forces growth
    ; beyond the rounded source extent to relocate, reproducing Finder.
    pea 0
    pea 0
    pea 0
    pea 16
    pea $4501
    pea $4013
    lda 34
    pha
    lda 32
    pha
    ldx #$0902
    jsl $e10000
    sta 54
    pla
    sta 48
    pla
    sta 50
    lda 54
    beq @done
    cmp #$0201
    jne failed
@done:
    rts
native_boolean_stub:
    ; ROM helper: near return, helper RTL, saved caller D, dispatcher RTL,
    ; original caller RTL, then the public three-handle parameter block.
    jsl $e10064
    phk
    pea .loword(native_unexpected-1)
    phd
    pea $6000
    pld
    phk
    pea .loword(native_unexpected-1)
    pea 0
    jml $fe5eb2
native_unexpected:
    jmp failed
install:
    pha
    lda f:$000360
    inc a
    sta f:$000360
    pla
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
compare_region:
    ldx 26
    lda 0,x
    sta 28
    lda 2,x
    sta 30
    lda [28]
    sta 32
    ldy #2
    lda [28],y
    sta 34
    lda (18)
    sta 36
    ldy #0
@word:
    lda (18),y
    cmp [32],y
    jne failed
    iny
    iny
    cpy 36
    bcc @word
    rts
loc:
    .word $80
    .dword $007600
    .word 4,0,0,8,16
font_handle: .dword font
    .word 0
font:
    .word 6,0,0,3,$0101,3
    .word 0,65,65,3,0,0,3,3
font_ow:
    .word (font_widths-font_ow)/2
    .word 3,0,0,1
    .byte $fc,0,$fc,0,$fc,0
    .word 0,3,6
font_widths: .word 3,3,$ffff
    .ifdef COPY_SPANS_TEST
.include "copy-spans-fixtures.inc"
    .else
    .ifdef ALIGNED_ICON_TEST
        .ifdef PALETTE_ICON_TEST
.include "aligned-palette-icon-fixtures.inc"
        .else
.include "aligned-icon-fixtures.inc"
        .endif
    .else
    .ifdef PALETTE_ICON_TEST
.include "palette-icon-fixtures.inc"
    .else
.include "region-optimization-fixtures.inc"
    .endif
    .endif
    .endif

    .ifdef COPY_SPANS_TEST
copy_loc: .word 0
    .dword $022000
    .word 4,0,0,8,8
    .endif
