.setcpu "65816"
.macpack longbranch
.export qd_get_address
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_get_address:
    jml $ff0000+address_impl
.segment "EXT_TOOLBOX"
address_impl:
    event_enter
    lda 43,s
    cmp #1
    beq @screen
    cmp #2
    beq @320
    cmp #3
    beq @640
    lda #0
    sta 45,s
    sta 47,s
    bra @done
@screen:
    lda #.loword(screen_table)
    bra @store
@320:
    lda #.loword(con_table_320)
    bra @store
@640:
    lda #.loword(con_table_640)
@store:
    sta 45,s
    lda #$fe
    sta 47,s
@done:
    lda #0
    event_finish 2
.segment "ROM_QD_TABLES"
screen_table:
    .repeat 200, line
        .word $2000+160*line
    .endrepeat
con_table_320:
    .repeat 256, value
        .repeat 4, pair
            .byte ((value >> (7-pair*2)) & 1)*$f0 + ((value >> (6-pair*2)) & 1)*$0f
        .endrepeat
    .endrepeat
con_table_640:
    .repeat 256, value
        .repeat 2, half
            .byte ((value >> (7-half*4)) & 1)*$c0 + ((value >> (6-half*4)) & 1)*$30 + ((value >> (5-half*4)) & 1)*$0c + ((value >> (4-half*4)) & 1)*$03
        .endrepeat
    .endrepeat

.export qd_set_scb, qd_get_scb, qd_set_all_scbs, qd_clear_screen
.export qd_graf_on, qd_graf_off, qd_standard_scb
.import cursor_erase, cursor_draw_current
.segment "TOOLBOX"
qd_set_scb:
    jml $ff0000+set_scb_impl
qd_get_scb:
    jml $ff0000+get_scb_impl
qd_set_all_scbs:
    jml $ff0000+all_scb_impl
qd_clear_screen:
    jml $ff0000+clear_impl
qd_graf_on:
    jml $ff0000+graf_on_impl
qd_graf_off:
    jml $ff0000+graf_off_impl
qd_standard_scb:
    jml $ff0000+standard_impl
.segment "EXT_TOOLBOX"
set_scb_impl:
    event_enter
    lda 45,s
    cmp #200
    bcs @invalid
    tax
    lda 43,s
    sep #$20
.a8
    sta f:$e19d00,x
    rep #$20
.a16
    lda #0
    bra @finish
@invalid:
    lda #$0452
@finish:
    event_finish 4
get_scb_impl:
    event_enter
    lda 43,s
    cmp #200
    bcs @invalid
    tax
    lda f:$e19d00,x
    and #$ff
    sta 45,s
    lda #0
    bra @finish
@invalid:
    lda #$0452
@finish:
    event_finish 2
all_scb_impl:
    event_enter
    lda 43,s
    ldx #199
    sep #$20
.a8
@loop:
    sta f:$e19d00,x
    dex
    bpl @loop
    rep #$20
.a16
    lda #0
    event_finish 2
clear_impl:
    event_enter
    jsl $ff0000+cursor_erase
    bcs @finish
    lda 43,s
    ldx #31998
@loop:
    sta f:$e12000,x
    dex
    dex
    bpl @loop
    jsl $ff0000+cursor_draw_current
@finish:
    event_finish 2
graf_on_impl:
    event_enter
    sep #$20
.a8
    lda f:$e0c029
    ora #$80
    bra graf_store
graf_off_impl:
    event_enter
    sep #$20
.a8
    lda f:$e0c029
    and #$7f
graf_store:
    sta f:$e0c029
    rep #$20
.a16
    lda #0
    event_finish 0
standard_impl:
    event_enter
    lda #0
    sta 43,s
    event_finish 0

.export qd_init_color_table, qd_set_color_table, qd_get_color_table
.export qd_set_color_entry, qd_get_color_entry
.import initial_palette_320, initial_palette_640
.segment "TOOLBOX"
qd_init_color_table:
    jml $ff0000+init_colors_impl
qd_set_color_table:
    jml $ff0000+set_colors_impl
qd_get_color_table:
    jml $ff0000+get_colors_impl
qd_set_color_entry:
    jml $ff0000+set_entry_impl
qd_get_color_entry:
    jml $ff0000+get_entry_impl
.segment "EXT_TOOLBOX"
init_colors_impl:
    event_enter
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    lda 1
    beq @inactive
    ldy #8
    lda [1],y
    and #$80
    beq @320
    lda #.loword(initial_palette_640)
    bra @source
@320:
    lda #.loword(initial_palette_320)
@source:
    sta 9
    lda #$ff
    sta 11
    ldy #30
@copy:
    lda [9],y
    sta [5],y
    dey
    dey
    bpl @copy
    lda #0
    bra @finish
@inactive:
    lda #$0402
@finish:
    event_finish 4
set_colors_impl:
    event_enter
    stz 13
    bra colors_common
get_colors_impl:
    event_enter
    lda #1
    sta 13
colors_common:
    lda 47,s
    cmp #16
    bcs @invalid
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc #$9e00
    sta 9
    lda #$e1
    sta 11
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    ldy #30
    lda 13
    bne @get
@set:
    lda [5],y
    sta [9],y
    dey
    dey
    bpl @set
    bra @done
@get:
    lda [9],y
    sta [5],y
    dey
    dey
    bpl @get
@done:
    lda #0
    bra @finish
@invalid:
    lda #$0450
@finish:
    event_finish 6
set_entry_impl:
    event_enter
    lda 47,s
    sta 13
    lda 45,s
    sta 15
    jsr entry_address
    bcs @finish
    lda 43,s
    sta [9]
    lda #0
@finish:
    event_finish 6
get_entry_impl:
    event_enter
    lda 45,s
    sta 13
    lda 43,s
    sta 15
    jsr entry_address
    bcs @finish
    lda [9]
    sta 47,s
    lda #0
@finish:
    event_finish 4
entry_address:
    lda 13
    cmp #16
    bcs @bad_table
    asl a
    asl a
    asl a
    asl a
    asl a
    sta 9
    lda 15
    cmp #16
    bcs @bad_entry
    asl a
    clc
    adc 9
    clc
    adc #$9e00
    sta 9
    lda #$e1
    sta 11
    clc
    rts
@bad_table:
    lda #$0450
    sec
    rts
@bad_entry:
    lda #$0451
    sec
    rts
