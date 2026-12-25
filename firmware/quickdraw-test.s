.setcpu "65816"
.macpack longbranch
.import test_event_manager, test_scroll_movement
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro stage n
    lda #n
    sta f:$000360
.endmacro
.macro start_qd
    pea $6000
    pea $0080
    pea $00a0
    pea $4501
    call $0204
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    tsc
    sta saved_stack
    stage 1
    pea $ffff
    call $0604
    good
    pla
    jne failed
    pea 0
    pea 0
    call $1b02
    good
    pla
    sta free_before
    pla
    sta free_before+2
    ; Startup must retain System 6 master flags without putting them in
    ; a port's pixel mode or the hardware scanline control bytes.
    pea $6000
    pea $c180
    pea $00a0
    pea $4501
    call $0204
    good
    stage 2
    pea 0
    call $1704
    good
    pla
    cmp #$c180
    jne failed
    jsr test_master_flags
    pea 0
    call $0604
    good
    pla
    cmp #$ffff
    jne failed
    start_qd
    jcc failed
    cmp #$0401
    jne failed
    pea 0
    pea 0
    call $1c04
    good
    pla
    sta $c0
    sta saved_port
    pla
    sta $c2
    sta saved_port+2
    lda [$c0]
    cmp #$80
    jne failed
    ldy #2
    lda [$c0],y
    cmp #$2000
    jne failed
    iny
    iny
    lda [$c0],y
    cmp #$e1
    jne failed
    iny
    iny
    lda [$c0],y
    cmp #160
    jne failed
    ldy #12
    lda [$c0],y
    cmp #200
    jne failed
    iny
    iny
    lda [$c0],y
    cmp #640
    jne failed
    ldy #$74
    lda [$c0],y
    sta $c4
    iny
    iny
    lda [$c0],y
    sta $c6
    lda [$c4]
    sta $c8
    ldy #2
    lda [$c4],y
    sta $ca
    lda [$c8]
    cmp #6
    jne failed
    ldy #6
    lda [$c8],y
    cmp #8
    jne failed
    lda f:$e19d00
    cmp #$8080
    jne failed
    lda f:$e19e00
    jne failed
    lda f:$e19e06
    cmp #$fff
    jne failed
    stage 3
    pea 2
    pea $1234
    call $1b04
    good
    pea 0
    pea 0
    call $1c04
    good
    pla
    cmp #$1234
    jne failed
    pla
    cmp #2
    jne failed
    lda saved_port+2
    pha
    lda saved_port
    pha
    call $1b04
    good
    stage 5
    pea 0
    pea 0
    call $1b02
    good
    pla
    sta port_free_before
    pla
    sta port_free_before+2
    pea 0
    pea test_port
    call $1804
    good
    pea 0
    pea 0
    call $1c04
    good
    pla
    cmp #test_port
    jne failed
    pla
    jne failed
    lda test_port+$18
    sta port_clip
    lda test_port+$1a
    sta port_clip+2
    lda test_port+$1c
    sta port_vis
    lda test_port+$1e
    sta port_vis+2
    lda test_port+$44
    cmp #1
    jne failed
    lda test_port+$8c
    jne failed
    lda test_port+$8e
    cmp #$ffff
    jne failed
    ; InitPort resets fields and reuses both existing region handles.
    lda #$1234
    sta test_port+$40
    sta test_port+$48
    sta test_port+$8c
    sta test_port+$8e
    pea 0
    call $1604
    good
    pea 0
    pea test_port
    call $1904
    good
    lda test_port
    jne failed
    lda test_port+$0e
    cmp #320
    jne failed
    lda test_port+$40
    ora test_port+$48
    ora test_port+$8c
    jne failed
    lda test_port+$8e
    cmp #$ffff
    jne failed
    lda test_port+$18
    cmp port_clip
    jne failed
    lda test_port+$1a
    cmp port_clip+2
    jne failed
    lda test_port+$1c
    cmp port_vis
    jne failed
    lda test_port+$1e
    cmp port_vis+2
    jne failed
    lda port_vis
    sta $c4
    lda port_vis+2
    sta $c6
    lda [$c4]
    sta $c8
    ldy #2
    lda [$c4],y
    sta $ca
    ldy #8
    lda [$c8],y
    cmp #320
    jne failed
    pea $80
    call $1604
    good
    lda saved_port+2
    pha
    lda saved_port
    pha
    call $1b04
    good
    ; Changing the master affects new defaults, not an existing port.
    lda saved_port
    sta $c0
    lda saved_port+2
    sta $c2
    lda [$c0]
    cmp #$80
    jne failed
    pea 0
    pea test_port
    call $1a04
    good
    lda test_port+$18
    ora test_port+$1a
    ora test_port+$1c
    ora test_port+$1e
    jne failed
    pea 0
    pea 0
    call $1b02
    good
    pla
    cmp port_free_before
    jne failed
    pla
    cmp port_free_before+2
    jne failed
    stage 6
    pea 0
    pea 0
    call $8f04
    good
    pla
    sta $c4
    pla
    sta $c6
    lda [$c4]
    cmp #14
    jne failed
    ldy #2
    lda [$c4],y
    cmp #3
    jne failed
    pea 0
    pea test_cursor
    call $8e04
    good
    pea 0
    pea 0
    call $8f04
    good
    pla
    sta $c4
    sta saved_cursor
    pla
    sta $c6
    sta saved_cursor+2
    ldy #0
@cursor_copy:
    lda [$c4],y
    cmp test_cursor,y
    jne failed
    iny
    iny
    cpy #24
    bcc @cursor_copy
    lda #$aaaa
    sta test_cursor+4
    ldy #4
    lda [$c4],y
    cmp #$00f0
    jne failed
    ; Oversized records leave the current cursor unchanged.
    pea 0
    pea oversized_cursor
    call $8e04
    jcc failed
    cmp #$0201
    jne failed
    pea 0
    pea 0
    call $8f04
    good
    pla
    cmp saved_cursor
    jne failed
    pla
    cmp saved_cursor+2
    jne failed
    ; A second replacement frees its previous record.
    pea 0
    pea test_cursor
    call $8e04
    good
    ; TS2's tail entry has P, old D, dispatcher RTL, caller RTL and arguments.
    sep #$20
.a8
    lda f:$e100ff
    sta saved_busy
    rep #$20
.a16
    jsl $e10064
    pea 0
    pea test_cursor
    phk
    pea .loword(after_cursor_tail-1)
    phk
    pea .loword(unexpected_cursor_tail-1)
    phd
    php
    lda #$6100
    tcd
    jml $fe3d9f
unexpected_cursor_tail:
    jmp failed
after_cursor_tail:
    good
    tdc
    jne failed
    sep #$20
.a8
    lda f:$e100ff
    cmp saved_busy
    jne failed
    rep #$20
.a16
    jsr test_word_divide
    jsr test_busy_exits
    jsr test_fix_round
    jsr test_fix_multiply
    jsr test_decimal_input
    jsr test_qd_properties
    jsr test_rectangles
    jsr test_pixel_copy
    jsr test_paint_pixels
    jsr test_scroll_zero
    jsr test_scroll_movement
    jsr test_char_extra
    jsr test_text_render
    jsr test_control_font
    jsr test_icon_render
    jsr test_geometry
    jsr test_rect_math
    jsr test_port_clip
    jsr test_region_fill
    jsr test_lines
    jsr test_special_rect
    jsr test_cursor_render
    jsr test_event_manager
    call $0304
    good
    pea $ffff
    call $0604
    good
    pla
    jne failed
    pea 0
    pea 0
    call $1b02
    good
    pla
    cmp free_before
    jne failed
    pla
    cmp free_before+2
    jne failed
    stage 4
    ; An existing owner of SHR memory must survive a failed startup.
    pea 0
    pea 0
    pea 0
    pea $8000
    pea $4601
    pea $c013
    pea $e1
    pea $2000
    call $0902
    good
    pla
    sta reserved
    pla
    sta reserved+2
    lda #$a55a
    sta f:$e12000
    start_qd
    jcc failed
    cmp #$0410
    jne failed
    lda f:$e12000
    cmp #$a55a
    jne failed
    pea $ffff
    call $0604
    good
    pla
    jne failed
    lda reserved+2
    pha
    lda reserved
    pha
    call $1002
    good
    ; The fixed ROM entry must retain WAP A while removing its extra RTL.
    pea $6000
    pea $0080
    pea $00a0
    pea $4501
    phk
    pea .loword(after_fixed-1)
    lda #0
    ldx #$0204
    jsl $fe0a91
    jmp failed
after_fixed:
    good
    call $0304
    good
    tsc
    cmp saved_stack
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
    lda #$ff
    sta f:$000300
@done: bra @done
.a16
saved_stack: .word 0
saved_port: .dword 0
free_before: .dword 0
reserved: .dword 0

port_clip: .dword 0
port_vis: .dword 0
port_free_before: .dword 0
test_port: .res $aa

saved_cursor: .dword 0
saved_busy: .byte 0
test_cursor:
    .word 2, 2
    .word $00f0, 0, $0f00, 0
    .word $ffff, 0, $ffff, 0
    .word 1, 1
oversized_cursor:
    .word $ffff, $ffff

; Pixel assertions include both partially covered byte edges and restoration.
test_cursor_render:
    stage 7
    pea 0
    pea black_cursor
    call $8e04
    good
    lda #10
    sta f:$e11010
    lda #20
    sta f:$e11012
    lda #$5a5a
    sta f:$e12c80
    sta f:$e12c82
    sta f:$e12c84
    call $9104
    good
    lda f:$e12c82
    cmp #$0050
    jne failed
    lda f:$e12c84
    cmp #$5a0a
    jne failed
    lda f:$e12c80
    cmp #$5a5a
    jne failed
    ; Draw outside a live cursor, then copy pixels from underneath it.
    ; The copy must sample the background, not the visible cursor glyph.
    pea 0
    pea cursor_screen
    call $1d04
    good
    pea 0
    pea cursor_screen_bounds
    call $1f04
    good
    pea 0
    pea cursor_screen_bounds
    call $2604
    good
    pea 0
    call $3704
    good
    lda #$5a5a
    sta f:$e12c98
    sta f:$e12c9a
    pea 0
    pea cursor_outside_rect
    call $5404
    good
    lda f:$e12c98
    cmp #$005a
    jne failed
    lda f:$e12c82
    cmp #$0050
    jne failed
    lda #$a55a
    sta f:$e15ee4
    pea 0
    pea cursor_screen
    pea 0
    pea cursor_source_rect
    pea 400
    pea 100
    pea 0
    call $d604
    good
    lda f:$e15ee4
    cmp #$5a5a
    jne failed
    ; A real overlap must update the saved background before re-drawing.
    pea 0
    pea cursor_overlap_rect
    call $5404
    good
    call $9004
    good
    lda f:$e12c82
    cmp #$5a00
    jne failed
    lda f:$e12c98
    cmp #$005a
    jne failed
    lda #$5a5a
    sta f:$e12c82
    call $9104
    good
    call $9004
    good
    lda f:$e12c82
    cmp #$5a5a
    jne failed
    lda f:$e12c84
    cmp #$5a5a
    jne failed
    call $9004
    good
    call $9104
    good
    lda f:$e12c82
    cmp #$5a5a
    jne failed
    call $9104
    good
    lda f:$e12c82
    cmp #$0050
    jne failed
    call $9204
    good
    lda f:$e12c82
    cmp #$5a5a
    jne failed
    ; Obscure preserves the visibility count. Mouse movement unhides it.
    lda f:$006100
    jne failed
    lda #0
    sta f:$e11312
    call $9104
    good
    ; Replacing a visible record restores the old rectangle immediately.
    pea 0
    pea blank_cursor
    call $8e04
    good
    lda f:$e12c82
    cmp #$5a5a
    jne failed
    call $9004
    good
    rts
cursor_screen:
    .word $80
    .dword $e12000
    .word 160,0,0,200,640
cursor_screen_bounds: .word 0,0,200,640
cursor_outside_rect: .word 20,100,21,104
cursor_source_rect: .word 20,8,21,16
cursor_overlap_rect: .word 20,8,21,12
black_cursor:
    .word 1,2,$ffff,0,$ffff,0,0,0
blank_cursor:
    .word 1,2,0,0,0,0,0,0

test_qd_properties:
    stage 8
    pea 0
    pea font_info
    call $9604
    good
    lda font_info
    cmp #7
    jne failed
    lda font_info+2
    cmp #1
    jne failed
    lda font_info+4
    cmp #8
    jne failed
    stage 81
    pea $abcd
    pea $0057
    call $a804
    good
    pla
    cmp #8
    jne failed
    stage 88
    ; Unscii 8 normal advances: A=7, B=7, C=7 pixels.
    pea $abcd
    pea 0
    pea width_pascal
    call $a904
    good
    pla
    cmp #21
    jne failed
    pea $abcd
    pea 0
    pea width_cstring
    call $aa04
    good
    pla
    cmp #21
    jne failed
    pea $abcd
    pea 0
    pea width_cstring
    pea 2
    call $ab04
    good
    pla
    cmp #14
    jne failed
    stage 82
    pea $1234
    pea $abcd
    call $d104
    good
    pla
    jne failed
    pla
    jne failed
    stage 83
    pea $4321
    call $9a04
    good
    pea 0
    call $9b04
    good
    pla
    cmp #$4321
    jne failed
    pea 0
    call $9a04
    good
    pea 0
    pea 0
    call $6704
    good
    pla
    sta region_a
    pla
    sta region_a+2
    pea 0
    pea 0
    call $6704
    good
    pla
    sta region_b
    pla
    sta region_b+2
    stage 84
    lda region_a+2
    pha
    lda region_a
    pha
    pea $fffe
    pea $fffd
    pea 100
    pea 50
    call $6b04
    good
    lda region_a+2
    pha
    lda region_a
    pha
    lda region_b+2
    pha
    lda region_b
    pha
    call $6904
    good
    stage 85
    lda region_b
    sta $c0
    lda region_b+2
    sta $c2
    lda [$c0]
    pha
    ldy #2
    lda [$c0],y
    sta $c2
    pla
    sta $c0
    ldy #0
@rect_check:
    lda [$c0],y
    cmp expected_region,y
    jne failed
    iny
    iny
    cpy #10
    bcc @rect_check
    stage 86
    lda region_a+2
    pha
    lda region_a
    pha
    pea 0
    pea 0
    pea 40
    pea 30
    call $6b04
    good
    lda region_b+2
    pha
    lda region_b
    pha
    pea 5
    pea 5
    pea 15
    pea 10
    call $6b04
    good
    lda region_a+2
    pha
    lda region_a
    pha
    lda region_b+2
    pha
    lda region_b
    pha
    lda region_a+2
    pha
    lda region_a
    pha
    call $7304
    good
    lda region_a
    sta $c0
    lda region_a+2
    sta $c2
    jsr dereference_test_region
    ldy #0
@hole:
    lda [$c0],y
    cmp expected_hole,y
    jne failed
    iny
    iny
    cpy #44
    bcc @hole
    ; Intersection with the excluded rectangle is empty, even with aliasing.
    stage 87
    lda region_a+2
    pha
    lda region_a
    pha
    lda region_b+2
    pha
    lda region_b
    pha
    lda region_b+2
    pha
    lda region_b
    pha
    call $7104
    good
    lda region_b
    sta $c0
    lda region_b+2
    sta $c2
    jsr dereference_test_region
    lda [$c0]
    cmp #10
    jne failed
    ldy #8
@empty:
    lda [$c0],y
    jne failed
    dey
    dey
    bne @empty
    lda region_a+2
    pha
    lda region_a
    pha
    call $6804
    good
    lda region_b+2
    pha
    lda region_b
    pha
    call $6804
    good
    rts
font_info: .res 8
region_a: .dword 0
region_b: .dword 0
expected_region: .word 10,$fffd,$fffe,50,100

dereference_test_region:
    lda [$c0]
    pha
    ldy #2
    lda [$c0],y
    sta $c2
    pla
    sta $c0
    rts
expected_hole:
    .word 44,0,0,30,40
    .word 0,0,40,$3fff,5,5,15,$3fff
    .word 10,5,15,$3fff,30,0,40,$3fff,$3fff

test_rectangles:
    stage 9
    lda saved_port+2
    pha
    lda saved_port
    pha
    call $1b04
    good
    pea 1
    pea 1
    call $2c04
    good
    lda #$5a5a
    ldx #638
@screen:
    sta f:$e132c0,x
    dex
    dex
    bpl @screen
    pea 0
    pea test_rectangle
    pea 0
    pea white_pattern
    call $5704
    good
    lda f:$e132c2
    cmp #$ff5a
    jne failed
    lda f:$e132c4
    cmp #$5aff
    jne failed
    lda f:$e13362
    cmp #$ff5a
    jne failed
    pea 0
    pea test_rectangle
    call $5304
    good
    lda f:$e132c2
    cmp #$005a
    jne failed
    lda f:$e132c4
    cmp #$5a00
    jne failed
    lda f:$e13362
    cmp #$3f5a
    jne failed
    lda f:$e13364
    cmp #$5afc
    jne failed
    pea 0
    pea test_rectangle
    call $5604
    good
    lda f:$e13362
    cmp #$c05a
    jne failed
    lda f:$e13364
    cmp #$5a03
    jne failed
    rts
test_rectangle: .word 30,12,34,20
white_pattern: .repeat 16
    .word $ffff
.endrepeat

width_pascal: .byte 3,"ABC"
width_cstring: .byte "ABC",0

test_decimal_input:
    stage 10
    pea $abcd
    pea 0
    pea decimal_600
    pea 3
    pea 0
    call $280b
    good
    pla
    cmp #600
    jne failed
    pea $abcd
    pea 0
    pea decimal_min
    pea 6
    pea 1
    call $280b
    good
    pla
    cmp #$8000
    jne failed
    pea $abcd
    pea $abcd
    pea 0
    pea decimal_max
    pea 10
    pea 0
    call $290b
    good
    pla
    cmp #$ffff
    jne failed
    pla
    cmp #$ffff
    jne failed
    pea $abcd
    pea 0
    pea decimal_min
    pea 6
    pea 0
    call $280b
    jcc failed
    cmp #$0b02
    jne failed
    pla
    pea $abcd
    pea 0
    pea decimal_max
    pea 10
    pea 0
    call $280b
    jcc failed
    cmp #$0b03
    jne failed
    pla
    rts
decimal_600: .byte "600"
decimal_min: .byte "-32768"
decimal_max: .byte "4294967295"

test_pixel_copy:
    stage 11
    lda #$aaaa
    ldx #318
@screen:
    sta f:$e13900,x
    dex
    dex
    bpl @screen
    pea 0
    pea copy_source_info
    pea 0
    pea copy_source_rect
    pea 3
    pea 40
    pea 0
    call $d604
    good
    lda f:$e13900
    cmp #$bea9
    jne failed
    lda f:$e13902
    cmp #$aa6a
    jne failed
    lda f:$e139a0
    cmp #$41aa
    jne failed
    lda f:$e139a2
    cmp #$aaaa
    jne failed
    ; The packed snapshot protects an overlapping rightward screen copy.
    pea 0
    pea overlapping_info
    pea 0
    pea overlapping_rect
    pea 1
    pea 40
    pea 0
    call $d604
    good
    lda f:$e13900
    cmp #$6faa
    jne failed
    lda f:$e13902
    cmp #$aa9a
    jne failed
    lda #0
    sta copy_source_info
    pea 0
    pea copy_source_info
    pea 0
    pea copy_source_rect
    pea 3
    pea 40
    pea 0
    call $d604
    jcc failed
    cmp #$0420
    jne failed
    lda #$80
    sta copy_source_info
    lda f:$e13900
    cmp #$6faa
    jne failed
    rts
copy_source_info:
    .word $80
    .dword copy_source_pixels
    .word 2,0,0,2,8
copy_source_pixels: .byte $1b,$e4,$e4,$1b
copy_source_rect: .word 0,1,2,7
overlapping_info:
    .word $80
    .dword $e13900
    .word 160,0,0,1,12
overlapping_rect: .word 0,0,1,9

test_text_render:
    stage 12
    pea 0
    pea 0
    call $9504
    good
    pla
    sta previous_font
    pla
    sta previous_font+2
    pea 0
    pea test_font_handle
    call $9404
    good
    pea 0
    call $a004
    good
    pea 3
    call $a204
    good
    pea 4
    call $9c04
    good
    pea 100
    pea 60
    call $3a04
    good
    lda #$ffff
    sta f:$e143b8
    sta f:$e143ba
    sta f:$e14458
    sta f:$e1445a
    sta f:$e144f8
    sta f:$e144fa
    pea 65
    call $a404
    good
    lda f:$e143b8
    cmp #$33ff
    jne failed
    lda f:$e14458
    cmp #$03ff
    jne failed
    lda f:$e144f8
    cmp #$33ff
    jne failed
    pea 0
    pea measured_pen
    call $2904
    good
    lda measured_pen
    cmp #60
    jne failed
    lda measured_pen+2
    cmp #103
    jne failed
    pea 0
    pea test_draw_string
    call $a504
    good
    pea 0
    pea measured_pen
    call $2904
    good
    lda measured_pen+2
    cmp #109
    jne failed
    lda previous_font+2
    pha
    lda previous_font
    pha
    call $9404
    good
    pea $ffff
    call $a004
    good
    pea 0
    call $a204
    good
    pea 0
    call $9c04
    good
    rts
previous_font: .dword 0
measured_pen: .res 4
test_draw_string: .byte 2,"AA"
test_font_handle: .dword test_font
    .word 0
test_font:
    .word 6,0,0,3,$0101,3
test_mac_font:
    .word 0,65,65,3,0,0,3,3
test_ow_offset:
    .word (test_widths-test_ow_offset)/2
    .word 3,0,0,1
    .byte $bc,0,$f4,0,$bc,0
    .word 0,3,6
test_widths:
    .word 3,3,$ffff

test_icon_render:
    stage 13
    ldx #$fe
@save:
    lda f:$006000,x
    sta saved_icon_work,x
    dex
    dex
    bpl @save
    lda #70
    sta f:$006000
    lda #8
    sta f:$006002
    lda #71
    sta f:$006004
    lda #12
    sta f:$006006
    lda #icon_image
    sta f:$0060ee
    lda #icon_mask
    sta f:$0060ea
    lda #0
    sta f:$0060f0
    sta f:$0060ec
    lda #1
    sta f:$0060d2
    lda #$8000
    sta f:$0060fe
    lda #$f000
    sta f:$0060e4
    lda #$aaaa
    sta f:$e14bc2
    phd
    pea $6000
    pld
    jsl $e01eb0
    pld
    good
    lda f:$e14bc2
    cmp #$aa1a
    jne failed
    lda #$f001
    sta f:$0060e4
    phd
    pea $6000
    pld
    jsl $e01eb0
    pld
    good
    lda f:$e14bc2
    cmp #$aa0a
    jne failed
    ; Native wrappers narrow Work.portRect for internal erases and fills.
    ; Drawing must respect that temporary rectangle even for an infinite shape.
    stage 19
    call $3604
    good
    lda #80
    sta f:$00601c
    sta f:$0060a6
    lda #100
    sta f:$00601e
    lda #0
    sta f:$0060a8
    lda #81
    sta f:$006020
    sta f:$0060aa
    lda #104
    sta f:$006022
    lda #640
    sta f:$0060ac
    lda #1
    sta f:$006038
    lda #$30
    sta f:$00603a
    lda #$aaaa
    sta f:$e15218
    sta f:$e1521a
    phd
    pea $6000
    pld
    jsl $e01ea0
    pld
    jcc failed
    cmp #0
    jne failed
    lda f:$e15218
    cmp #$00aa
    jne failed
    lda f:$e1521a
    cmp #$aaaa
    jne failed
    lda #3
    sta f:$006038
    lda #$5604
    sta f:$e1102c
    phd
    pea $6000
    pld
    lda #$33
    jsl $e01ea0
    pld
    jcc failed
    cmp #0
    jne failed
    lda f:$e15218
    cmp #$ffaa
    jne failed
    lda f:$e1521a
    cmp #$aaaa
    jne failed
    ldx #$fe
@restore:
    lda saved_icon_work,x
    sta f:$006000,x
    dex
    dex
    bpl @restore
    rts
saved_icon_work: .res 256
icon_image: .byte $1b
icon_mask: .byte $f0

test_geometry:
    stage 14
    pea 10
    pea 20
    call $2304
    good
    pea 0
    pea geometry_rect
    call $2004
    good
    lda geometry_rect
    cmp #20
    jne failed
    lda geometry_rect+2
    cmp #10
    jne failed
    lda geometry_rect+4
    cmp #220
    jne failed
    lda geometry_rect+6
    cmp #650
    jne failed
    pea 0
    pea 0
    call $2304
    good
    pea 100
    pea 80
    call $2104
    good
    pea 5
    pea 7
    call $2204
    good
    pea 0
    pea geometry_rect
    call $2004
    good
    lda geometry_rect
    cmp #7
    jne failed
    lda geometry_rect+2
    cmp #5
    jne failed
    lda geometry_rect+4
    cmp #87
    jne failed
    lda geometry_rect+6
    cmp #105
    jne failed
    pea 0
    pea 0
    call $2204
    good
    pea 640
    pea 200
    call $2104
    good
    rts
geometry_rect: .res 8

test_rect_math:
    stage 15
    pea 0
    pea math_rect
    pea $fffc
    pea $fffd
    pea 10
    pea 12
    call $4a04
    good
    lda math_rect
    cmp #$fffd
    jne failed
    lda math_rect+2
    cmp #$fffc
    jne failed
    pea 0
    pea math_rect
    pea $ffff
    pea $fffe
    call $4c04
    good
    lda math_rect
    cmp #$fffb
    jne failed
    lda math_rect+2
    cmp #$fffb
    jne failed
    lda math_rect+4
    cmp #14
    jne failed
    lda math_rect+6
    cmp #11
    jne failed
    ; Rectangle union and intersection support a destination alias.
    pea $eeee
    pea 0
    pea math_rect
    pea 0
    pea math_other
    pea 0
    pea math_rect
    call $4d04
    good
    pla
    cmp #$ffff
    jne failed
    lda math_rect
    jne failed
    lda math_rect+6
    cmp #5
    jne failed
    pea 0
    pea math_rect
    pea 0
    pea math_other
    pea 0
    pea math_rect
    call $4e04
    good
    pea $eeee
    pea 0
    pea math_point
    pea 0
    pea math_rect
    call $4f04
    good
    pla
    cmp #$ffff
    jne failed
    lda #5
    sta math_point+2
    pea $eeee
    pea 0
    pea math_point
    pea 0
    pea math_rect
    call $4f04
    good
    pla
    jne failed
    pea $eeee
    pea 0
    pea math_rect
    call $5204
    good
    pla
    cmp #$ffff
    jne failed
    rts
math_rect: .res 8
math_other: .word 0,0,5,5
math_point: .word 0,0

test_port_clip:
    stage 20
    pea 0
    pea 0
    call $6704
    good
    pla
    sta clip_saved
    pla
    sta clip_saved+2
    lda clip_saved+2
    pha
    lda clip_saved
    pha
    call $2504
    good
    pea 0
    pea clip_rectangle
    call $2604
    good
    pea 0
    pea 0
    call $6704
    good
    pla
    sta clip_query
    pla
    sta clip_query+2
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $2504
    good
    pea $eeee
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $7804
    good
    pla
    jne failed
    pea $eeee
    pea 0
    pea clip_inside
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $7504
    good
    pla
    cmp #$ffff
    jne failed
    pea $eeee
    pea 0
    pea clip_outside
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $7504
    good
    pla
    jne failed
    pea 0
    pea 0
    call $c904
    good
    pla
    sta original_vis
    pla
    sta original_vis+2
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $c804
    good
    pea 0
    pea 0
    call $c904
    good
    pla
    cmp clip_query
    jne failed
    cmp f:$006050
    jne failed
    pla
    cmp clip_query+2
    jne failed
    lda original_vis+2
    pha
    lda original_vis
    pha
    call $c804
    good
    pea 0
    pea 0
    call $c704
    good
    pla
    sta original_clip
    pla
    sta original_clip+2
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $c604
    good
    pea 0
    pea 0
    call $c704
    good
    pla
    cmp clip_query
    jne failed
    cmp f:$006060
    jne failed
    pla
    cmp clip_query+2
    jne failed
    lda original_clip+2
    pha
    lda original_clip
    pha
    call $c604
    good
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $6a04
    good
    pea $eeee
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $7804
    good
    pla
    cmp #$ffff
    jne failed
    lda clip_saved+2
    pha
    lda clip_saved
    pha
    call $2404
    good
    lda clip_saved+2
    pha
    lda clip_saved
    pha
    call $6804
    good
    lda clip_query+2
    pha
    lda clip_query
    pha
    call $6804
    good
    ; Solid patterns replicate the port's two-bit or four-bit color.
    pea 2
    call $3704
    good
    pea 0
    pea solid_pattern
    call $3104
    good
    ldx #30
@solid:
    lda solid_pattern,x
    cmp #$aaaa
    jne failed
    dex
    dex
    bpl @solid
    call $3604
    good
    rts
clip_saved: .dword 0
clip_query: .dword 0
clip_rectangle: .word 0,0,2,4
clip_inside: .word 0,0
clip_outside: .word 2,4
solid_pattern: .res 32

test_fix_multiply:
    stage 21
    stz fixed_vector_offset
@vector:
    ldx fixed_vector_offset
    pea 0
    pea 0
    lda fixed_vectors+2,x
    pha
    lda fixed_vectors,x
    pha
    lda fixed_vectors+6,x
    pha
    lda fixed_vectors+4,x
    pha
    call $0f0b
    good
    ldx fixed_vector_offset
    pla
    cmp fixed_vectors+8,x
    jne failed
    pla
    cmp fixed_vectors+10,x
    jne failed
    txa
    clc
    adc #12
    sta fixed_vector_offset
    cmp #fixed_vectors_end-fixed_vectors
    bcc @vector
    rts
fixed_vector_offset: .word 0
fixed_vectors:
    .dword $00000000,$ffffffff,$00000000
    .dword $00010000,$00010000,$00010000
    .dword $00018000,$00018000,$00024000
    .dword $fffe8000,$00018000,$fffdc000
    .dword $ffffffff,$00000001,$ffffffff
    .dword $80000000,$00010000,$80000000
    .dword $7fffffff,$7fffffff,$ffff0000
    .dword $80000000,$80000000,$00000000
    .dword $ffff0000,$ffff0000,$00010000
    .dword $01800000,$00000bf4,$0011ee00
fixed_vectors_end:

test_fix_round:
    stage 22
    stz fixed_vector_offset
@vector:
    ldx fixed_vector_offset
    pea $eeee
    lda round_vectors+2,x
    pha
    lda round_vectors,x
    pha
    call $130b
    good
    ldx fixed_vector_offset
    pla
    cmp round_vectors+4,x
    jne failed
    txa
    clc
    adc #6
    sta fixed_vector_offset
    cmp #round_vectors_end-round_vectors
    bcc @vector
    rts
round_vectors:
    .dword $00000000
    .word $0000
    .dword $00007fff
    .word $0000
    .dword $00008000
    .word $0001
    .dword $0000ffff
    .word $0001
    .dword $00010000
    .word $0001
    .dword $00018000
    .word $0002
    .dword $ffff0000
    .word $ffff
    .dword $ffff7fff
    .word $ffff
    .dword $ffff8000
    .word $0000
    .dword $ffff8001
    .word $0000
    .dword $ffffffff
    .word $0000
    .dword $7fff7fff
    .word $7fff
    .dword $7fff8000
    .word $7fff
    .dword $7fffffff
    .word $7fff
    .dword $80000000
    .word $8000
    .dword $80008000
    .word $8001
round_vectors_end:

test_busy_exits:
    stage 23
    tsc
    sta busy_exit_stack
    jsl $e10064
    pea $beef
    .repeat 6
        pea $cccc
    .endrepeat
    phk
    pea .loword(after_busy12-1)
    phk
    pea .loword(busy_exit_continuation-1)
    phd
    pea $6000
    pld
    jml $feff55
after_busy12:
    good
    cpx #0
    jne failed
    cpy #12
    jne failed
    pla
    cmp #$beef
    jne failed
    tdc
    jne failed
    tsc
    cmp busy_exit_stack
    jne failed
    jsl $e10064
    pea $beef
    .repeat 5
        pea $cccc
    .endrepeat
    phk
    pea .loword(after_busy10-1)
    phk
    pea .loword(busy_exit_continuation-1)
    phd
    pea $6000
    pld
    jml $feff4a
after_busy10:
    good
    cpy #10
    jne failed
    pla
    cmp #$beef
    jne failed
    tsc
    cmp busy_exit_stack
    jne failed
    jsl $e10064
    pea $beef
    pea $cccc
    phk
    pea .loword(after_busy2-1)
    phk
    pea .loword(busy_exit_continuation-1)
    phd
    pea $6000
    pld
    jml $feff60
after_busy2:
    good
    cpy #2
    jne failed
    pla
    cmp #$beef
    jne failed
    tsc
    cmp busy_exit_stack
    jne failed
    lda f:$e100ff
    and #$ff
    jne failed
    ; The non-busy exit must preserve an existing busy nesting level.
    jsl $e10064
    pea $beef
    .repeat 6
        pea $cccc
    .endrepeat
    phk
    pea .loword(after_strip12-1)
    phk
    pea .loword(busy_exit_continuation-1)
    phd
    pea $6000
    pld
    jml $feffa2
after_strip12:
    good
    cpy #12
    jne failed
    pla
    cmp #$beef
    jne failed
    tsc
    cmp busy_exit_stack
    jne failed
    lda f:$e100ff
    and #$ff
    cmp #1
    jne failed
    jsl $e10068
    rts
busy_exit_continuation:
    rtl
busy_exit_stack: .word 0

original_vis: .dword 0
original_clip: .dword 0

test_region_fill:
    stage 24
    pea 0
    pea 0
    call $6704
    good
    pla
    sta fill_region_a
    pla
    sta fill_region_a+2
    pea 0
    pea 0
    call $6704
    good
    pla
    sta fill_region_b
    pla
    sta fill_region_b+2
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    pea 100
    pea 90
    pea 108
    pea 94
    call $6b04
    good
    lda fill_region_b+2
    pha
    lda fill_region_b
    pha
    pea 102
    pea 91
    pea 106
    pea 93
    call $6b04
    good
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    lda fill_region_b+2
    pha
    lda fill_region_b
    pha
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    call $7304
    good
    lda #$aaaa
    sta f:$e15859
    sta f:$e158f9
    sta f:$e15999
    sta f:$e15a39
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    pea 0
    pea white_region_pattern
    call $7d04
    good
    lda f:$e15859
    cmp #$ffff
    jne failed
    lda f:$e158f9
    cmp #$affa
    jne failed
    lda f:$e15999
    cmp #$affa
    jne failed
    lda f:$e15a39
    cmp #$ffff
    jne failed
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    call $7c04
    good
    lda f:$e15859
    jne failed
    lda f:$e158f9
    cmp #$a00a
    jne failed
    lda fill_region_a+2
    pha
    lda fill_region_a
    pha
    call $6804
    good
    lda fill_region_b+2
    pha
    lda fill_region_b
    pha
    call $6804
    good
    rts
fill_region_a: .dword 0
fill_region_b: .dword 0
white_region_pattern:
    .repeat 16
        .word $ffff
    .endrepeat

test_word_divide:
    stage 25
    stz fixed_vector_offset
@vector:
    ldx fixed_vector_offset
    pea $aaaa
    pea $bbbb
    lda word_div_vectors+2,x
    pha
    lda word_div_vectors+4,x
    pha
    lda word_div_vectors,x
    tax
    jsl $e10000
    bcs @error
    cmp #0
    jne failed
    ldx fixed_vector_offset
    lda word_div_vectors+10,x
    jne failed
    bra @results
@error:
    cmp #$0b01
    jne failed
    ldx fixed_vector_offset
    cmp word_div_vectors+10,x
    jne failed
@results:
    pla
    cmp word_div_vectors+6,x
    jne failed
    pla
    cmp word_div_vectors+8,x
    jne failed
    txa
    clc
    adc #12
    sta fixed_vector_offset
    cmp #word_div_vectors_end-word_div_vectors
    bcc @vector
    rts
word_div_vectors:
    .word $0b0b,70,3,23,1,0
    .word $0b0b,$ffff,3,$5555,0,0
    .word $0b0b,$ffff,$ffff,1,0,0
    .word $0b0b,1,0,$bbbb,0,$0b01
    .word $0b0b,0,0,$bbbb,0,$0b01
    .word $0a0b,$ffba,3,$ffe9,$ffff,0
    .word $0a0b,70,$fffd,$ffe9,1,0
    .word $0a0b,$8000,$ffff,$8000,0,0
    .word $0a0b,$8000,1,$8000,0,0
word_div_vectors_end:

test_lines:
    stage 27
    pea 0
    pea line_port
    call $1804
    good
    pea 0
    pea line_locinfo
    call $1d04
    good
    pea 0
    pea line_bounds
    call $1f04
    good
    stz line_vector_offset
@vector:
    ldx #30
    lda #$ffff
@clear:
    sta line_pixels,x
    dex
    dex
    bpl @clear
    ldx line_vector_offset
    lda line_vectors+2,x
    pha
    lda line_vectors,x
    pha
    call $2c04
    good
    ldx line_vector_offset
    lda line_vectors+4,x
    pha
    call $3704
    good
    ldx line_vector_offset
    lda line_vectors+6,x
    pha
    call $2e04
    good
    ldx line_vector_offset
    lda line_vectors+8,x
    pha
    lda line_vectors+10,x
    pha
    call $3a04
    good
    ldx line_vector_offset
    lda line_vectors+12,x
    pha
    lda line_vectors+14,x
    pha
    lda line_vectors+16,x
    tax
    jsl $e10000
    good
    lda line_vector_offset
    clc
    adc #18
    tay
    ldx #0
@pixels:
    lda line_pixels,x
    cmp line_vectors,y
    jne failed
    inx
    inx
    iny
    iny
    cpx #32
    bcc @pixels
    pea 0
    pea line_pen
    call $2904
    good
    ldx line_vector_offset
    lda line_vectors+14,x
    sta line_expected_y
    lda line_vectors+12,x
    sta line_expected_x
    lda line_vectors+16,x
    cmp #$3d04
    bne @endpoint
    lda line_expected_y
    clc
    adc line_vectors+10,x
    sta line_expected_y
    lda line_expected_x
    clc
    adc line_vectors+8,x
    sta line_expected_x
@endpoint:
    lda line_pen
    cmp line_expected_y
    jne failed
    lda line_pen+2
    cmp line_expected_x
    jne failed
    cpx #300
    bne @next_vector
    pea 1
    pea 1
    call $3c04
    good
    ldx #30
@erased:
    lda line_pixels,x
    cmp #$ffff
    jne failed
    dex
    dex
    bpl @erased
@next_vector:
    ldx line_vector_offset
    txa
    clc
    adc #50
    sta line_vector_offset
    cmp #line_vectors_end-line_vectors
    jcc @vector
    ; Hidden drawing advances the pen without changing pixels.
    call $2704
    good
    ldx #30
    lda #$ffff
@blank:
    sta line_pixels,x
    dex
    dex
    bpl @blank
    pea 1
    pea 1
    call $3a04
    good
    pea 4
    pea 3
    call $3c04
    good
    ldx #30
@hidden:
    lda line_pixels,x
    cmp #$ffff
    jne failed
    dex
    dex
    bpl @hidden
    call $2804
    good
    call $3604
    good
    pea 0
    pea line_clip
    call $2604
    good
    pea 1
    pea 1
    call $3a04
    good
    pea 4
    pea 1
    call $3c04
    good
    lda line_pixels+4
    cmp #$ffc3
    jne failed
    lda line_pixels+6
    cmp #$ffff
    jne failed
    lda saved_port+2
    pha
    lda saved_port
    pha
    call $1b04
    good
    pea 0
    pea line_port
    call $1a04
    good
    rts
line_port: .res $aa
line_pixels: .res 32
line_pen: .res 4
line_expected_y: .word 0
line_expected_x: .word 0
line_vector_offset: .word 0
line_locinfo:
    .word $80
    .dword line_pixels
    .word 4,0,0,8,16
line_bounds: .word 0,0,8,16
line_clip: .word 0,0,8,3
; Synthetic pixel goldens observed with ROM 01 and System 6.0.1. Each
; vector is H,W,color,mode,startX,startY,endX,endY,selector,32 packed bytes.
line_vectors:
    .word 1,1,0,0,1,1,4,1,$3c04
    .byte $ff,$ff,$ff,$ff,$c0,$3f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,1,4,3,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$3f,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,4,3,1,1,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$3f,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,2,2,2,2,$3c04
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 2,2,0,0,1,1,4,3,$3c04
    .byte $ff,$ff,$ff,$ff,$c3,$ff,$ff,$ff,$c0,$ff,$ff,$ff,$f0,$0f,$ff,$ff
    .byte $fc,$0f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 2,2,0,0,4,3,1,1,$3c04
    .byte $ff,$ff,$ff,$ff,$c3,$ff,$ff,$ff,$c0,$ff,$ff,$ff,$f0,$0f,$ff,$ff
    .byte $fc,$0f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 2,2,3,2,1,1,4,3,$3c04
    .byte $ff,$ff,$ff,$ff,$c3,$ff,$ff,$ff,$c0,$ff,$ff,$ff,$f0,$0f,$ff,$ff
    .byte $fc,$0f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,3,4,1,$3c04
    .byte $ff,$ff,$ff,$ff,$ff,$3f,$ff,$ff,$fc,$ff,$ff,$ff,$c3,$ff,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,4,1,1,3,$3c04
    .byte $ff,$ff,$ff,$ff,$ff,$3f,$ff,$ff,$fc,$ff,$ff,$ff,$c3,$ff,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,1,3,4,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$ff,$ff,$ff
    .byte $fc,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,3,4,1,1,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$ff,$ff,$ff
    .byte $fc,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,3,1,1,4,$3c04
    .byte $ff,$ff,$ff,$ff,$fc,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$cf,$ff,$ff,$ff
    .byte $cf,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,4,3,1,$3c04
    .byte $ff,$ff,$ff,$ff,$fc,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$cf,$ff,$ff,$ff
    .byte $cf,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,1,4,4,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$ff,$ff,$ff
    .byte $ff,$3f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,4,4,1,1,$3c04
    .byte $ff,$ff,$ff,$ff,$cf,$ff,$ff,$ff,$f3,$ff,$ff,$ff,$fc,$ff,$ff,$ff
    .byte $ff,$3f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .word 1,1,0,0,1,1,3,0,$3d04
    .byte $ff,$ff,$ff,$ff,$c0,$3f,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
    .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
line_vectors_end:

test_special_rect:
    stage 28
    pea 3
    pea 2
    call $2c04
    good
    pea 3
    call $3704
    good
    pea 2
    call $2e04
    good
    lda #3
    sta f:$006038
    ldx #6
@rect:
    lda special_rect,x
    sta f:$0060a6,x
    dex
    dex
    bpl @rect
    ldx #30
    lda #$a5a5
@pattern:
    sta f:$00610e,x
    dex
    dex
    bpl @pattern
    lda #0
    sta f:$e164d9
    sta f:$e16579
    sta f:$e16619
    sta f:$e166b9
    pea 0
    pea special_rect
    pea 2
    pea 1
    jsl special_ram_stub
    good
    lda f:$e164d9
    cmp #$2222
    jne failed
    lda f:$e16579
    cmp #$1221
    jne failed
    lda f:$e16619
    cmp #$1221
    jne failed
    lda f:$e166b9
    cmp #$2222
    jne failed
    lda f:$006038
    cmp #3
    jne failed
    ldx #30
@preserved_pattern:
    lda f:$00610e,x
    cmp #$a5a5
    jne failed
    dex
    dex
    bpl @preserved_pattern
    pea 0
    pea special_pen_size
    call $2d04
    good
    lda special_pen_size
    cmp #2
    jne failed
    lda special_pen_size+2
    cmp #3
    jne failed
    pea 0
    call $2f04
    good
    pla
    cmp #2
    jne failed
    ; Every four-bit color must survive SpecialRect's 640-mode expansion.
    ; Test an aligned interior byte and the independently colored frame.
    ldx #6
@wide_rect:
    lda special_color_rect,x
    sta f:$0060a6,x
    dex
    dex
    bpl @wide_rect
    stz special_color
@colors:
    pea 0
    pea special_color_rect
    pea 15
    lda special_color
    pha
    jsl special_ram_stub
    good
    lda special_color
    asl a
    asl a
    asl a
    asl a
    ora special_color
    and #$ff
    sta special_expected
    lda f:$e16619
    and #$ff
    cmp special_expected
    jne failed
    lda f:$e164d9
    and #$ff
    cmp #$ff
    jne failed
    inc special_color
    lda special_color
    cmp #16
    bcc @colors
    ldx #6
@restore_rect:
    lda special_rect,x
    sta f:$0060a6,x
    dex
    dex
    bpl @restore_rect
    call $3604
    good
    stage 283
    ; Native FrameRect must retain the temporary cached clipping rectangle.
    lda #0
    sta f:$006038
    lda #110
    sta f:$00601c
    lda #102
    sta f:$00601e
    lda #114
    sta f:$006020
    lda #106
    sta f:$006022
    lda #$ffff
    sta f:$e164d9
    sta f:$e16579
    sta f:$e16619
    sta f:$e166b9
    jsl cached_frame_stub
    good
    lda f:$e164d9
    cmp #$0ff0
    jne failed
    lda f:$e16579
    cmp #$ffff
    jne failed
    lda f:$e16619
    cmp #$ffff
    jne failed
    lda f:$e166b9
    cmp #$0ff0
    jne failed
    lda #0
    sta f:$00601c
    sta f:$00601e
    lda #200
    sta f:$006020
    lda #640
    sta f:$006022
    rts
cached_frame_stub:
    phd
    pea $6000
    pld
    lda #$5304
    sta f:$e1102c
    lda #$30
    sta $3a
    jsl $e01ea0
    pld
    cmp #1
    rtl
special_ram_stub:
    lda #$0c12
    sta f:$e1102c
    phk
    pea .loword(special_dispatch_rtl-1)
    phd
    pea $6000
    pld
    lda #$20
    jsl $e01ea0
    pld
    ldx #0
    ldy #8
    jml $e10184
special_dispatch_rtl:
    rtl
special_rect: .word 110,100,114,108
special_color_rect: .word 110,96,116,112
special_color: .res 2
special_expected: .res 2
special_pen_size: .res 4

test_paint_pixels:
    stage 29
    lda saved_port+2
    pha
    lda saved_port
    pha
    call $1b04
    good
    pea 0
    pea 0
    call $1c04
    good
    pla
    sta paint_saved_port
    pla
    sta paint_saved_port+2
    ldx #6
    lda #$aaaa
@clear:
    sta paint_output,x
    dex
    dex
    bpl @clear
    pea 0
    pea paint_parameters
    call $7f04
    good
    lda paint_output
    cmp #$bea9
    jne failed
    lda paint_output+2
    cmp #$aa6a
    jne failed
    lda paint_output+4
    cmp #$41aa
    jne failed
    lda paint_output+6
    cmp #$aaaa
    jne failed
    stage 291
    ; The native two-return bridge draws identically and balances busy state.
    ldx #6
    lda #$aaaa
@clear_native:
    sta paint_output,x
    dex
    dex
    bpl @clear_native
    pea 0
    pea paint_parameters
    jsl paint_native_stub
    good
    lda paint_output
    cmp #$bea9
    jne failed
    lda paint_output+2
    cmp #$aa6a
    jne failed
    lda f:$e100fe
    and #$ff00
    jne failed
    stage 292
    ; The explicit mask constrains destination pixels independently of the port.
    pea 0
    pea 0
    call $6704
    good
    pla
    sta paint_parameters+18
    pla
    sta paint_parameters+20
    lda paint_parameters+20
    pha
    lda paint_parameters+18
    pha
    pea 0
    pea paint_clip_rect
    call $6c04
    good
    ldx #6
    lda #$aaaa
@clear_mask:
    sta paint_output,x
    dex
    dex
    bpl @clear_mask
    pea 0
    pea paint_parameters
    call $7f04
    good
    lda paint_output
    cmp #$beaa
    jne failed
    lda paint_output+2
    cmp #$aaaa
    jne failed
    lda paint_output+4
    cmp #$aaaa
    jne failed
    lda paint_parameters+20
    pha
    lda paint_parameters+18
    pha
    call $6804
    good
    stz paint_parameters+18
    stz paint_parameters+20
    lda #0
    sta paint_destination
    pea 0
    pea paint_parameters
    call $7f04
    jcc failed
    cmp #$0420
    jne failed
    lda #$80
    sta paint_destination
    pea 0
    pea 0
    call $1c04
    good
    pla
    cmp paint_saved_port
    jne failed
    pla
    cmp paint_saved_port+2
    jne failed
    rts
paint_native_stub:
    jsl $e10064
    phk
    pea .loword(paint_dispatch_rtl-1)
    phd
    pea $6000
    pld
    jml $fe3685
paint_dispatch_rtl:
    rtl
paint_saved_port: .dword 0
paint_parameters:
    .dword copy_source_info,paint_destination,copy_source_rect,paint_point
    .word 0
    .dword 0
paint_point: .word 0,3
paint_destination:
    .word $80
    .dword paint_output
    .word 4,0,0,2,16
paint_output: .res 8
paint_clip_rect: .word 0,4,1,8

; Independently constructed low-ascent font catches scratch aliasing in text.
test_control_font:
    stage 294
    pea 0
    pea 0
    call $9504
    good
    pla
    sta control_previous_font
    pla
    sta control_previous_font+2
    pea 0
    pea control_font_handle
    call $9404
    good
    pea 4
    call $9804
    good
    pea 0
    call $a004
    good
    pea $ffff
    call $a204
    good
    pea 0
    call $9c04
    good
    pea 120
    pea 120
    call $3a04
    good
    lda #$ffff
    sta f:$e16b1e
    sta f:$e16c5e
    sta f:$e16cfe
    sta f:$e1701e
    sta f:$e170be
    pea 65
    call $a404
    good
    lda f:$e16b1e
    cmp #$ff03
    jne failed
    lda f:$e16c5e
    cmp #$ff03
    jne failed
    lda f:$e16cfe
    cmp #$ff03
    jne failed
    lda f:$e1701e
    cmp #$ff03
    jne failed
    lda f:$e170be
    cmp #$ffff
    jne failed
    lda control_previous_font+2
    pha
    lda control_previous_font
    pha
    call $9404
    good
    pea 0
    call $9804
    good
    pea $ffff
    call $a004
    good
    pea 0
    call $a204
    good
    rts
control_previous_font: .dword 0
control_font_handle: .dword control_font
control_font:
    .word 6,0,0,9,$0101,9
    .word 0,65,65,3,0,$fff7,3,9
control_font_ow:
    .word (control_font_widths-control_font_ow)/2
    .word 0,9,0,1
    .repeat 9
        .byte $fc,0
    .endrepeat
    .word 0,3,6
control_font_widths: .word 3,3,$ffff

test_scroll_zero:
    stage 295
    pea 0
    pea 0
    call $6704
    good
    pla
    sta scroll_update
    pla
    sta scroll_update+2
    lda scroll_update+2
    pha
    lda scroll_update
    pha
    pea 0
    pea paint_clip_rect
    call $6c04
    good
    pea 0
    pea paint_clip_rect
    pea 0
    pea 0
    lda scroll_update+2
    pha
    lda scroll_update
    pha
    call $7e04
    good
    pea 0
    lda scroll_update+2
    pha
    lda scroll_update
    pha
    call $7804
    good
    pla
    cmp #$ffff
    jne failed
    ; Native dispatch has the same stack and busy contract, including NIL.
    pea 0
    pea paint_clip_rect
    pea 0
    pea 0
    pea 0
    pea 0
    jsl scroll_native_stub
    good
    lda f:$e100fe
    and #$ff00
    jne failed
    lda scroll_update+2
    pha
    lda scroll_update
    pha
    call $6804
    good
    rts
scroll_native_stub:
    jsl $e10064
    phk
    pea .loword(scroll_dispatch_rtl-1)
    phd
    pea $6000
    pld
    jml $fe3489
scroll_dispatch_rtl:
    rtl
scroll_update: .dword 0

test_char_extra:
    stage 296
    pea 2
    pea $8000
    call $d404
    good
    pea 0
    pea 0
    call $d504
    good
    pla
    cmp #$8000
    jne failed
    pla
    cmp #2
    jne failed
    pea 0
    pea $0057
    call $a804
    good
    pla
    cmp #10
    jne failed
    pea 0
    pea 0
    call $d404
    good
    rts

; Public master flags must round-trip, while setting them must leave the
; live display mode and physical SCBs alone. Finish with the ordinary 640 mode.
test_master_flags:
    lda f:$e0c029
    and #$ff
    sta master_video
    lda f:$e19d00
    and #$ff
    sta master_line
    stz master_index
@case:
    ldx master_index
    lda master_vectors,x
    pha
    call $1604
    good
    pea $a55a
    call $1704
    good
    pla
    ldx master_index
    cmp master_vectors,x
    jne failed
    lda f:$e0c029
    and #$ff
    cmp master_video
    jne failed
    lda f:$e19d00
    and #$ff
    cmp master_line
    jne failed
    inc master_index
    inc master_index
    lda master_index
    cmp #master_vectors_end-master_vectors
    bcc @case
    rts
master_video: .word 0
master_line: .word 0
master_index: .word 0
master_vectors: .word $c180,$0180,$ff00,$0080
master_vectors_end:
