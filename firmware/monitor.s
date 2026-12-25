.setcpu "65816"
.export init_monitor, init_text_monitor

WNDLFT = $20
WNDWDTH = $21
WNDTOP = $22
WNDBTM = $23
CH = $24
CV = $25
BASL = $28
SCROLL_DEST = $2a
TEXT_MASK = $32
CSW = $36
KSW = $38

KBD = $c000
KBDSTRB = $c010
TEXT_PAGE = $0400
SPACE = $a0

; Legacy monitor title used by software to identify the Apple II family.
; TITLE at $FB09 is a documented data interface, not executable ROM code.
.segment "TITLE"
.repeat 8, i
    .byte .strat("Apple ][", i) | $80
.endrepeat

.segment "HOME"
    jmp clear_window


.segment "INIT"
    jmp init_monitor

.segment "ID_MODEL"
    .byte $06
.segment "ID_COMPAT"
    .byte $e0

.segment "RDKEY"
    jmp (KSW)

.segment "COUT"
    jmp (CSW)

.segment "SETNORM"
    lda #$ff
    sta TEXT_MASK
    rts

.segment "IDROUTINE"
    php
    sep #$30
    lda #$7f
    xba
    lda #0
    xba
    ldx #0
    ldy #1
    plp
    clc
    rts

.segment "SETKBD"
    jmp reset_input

.segment "SETVID"
    jmp reset_output

.segment "MONITOR"
.a8
.i8
init_monitor:
    stz WNDLFT
    stz WNDTOP
    lda #40
    sta WNDWDTH
    lda #24
    sta WNDBTM
    lda #$ff
    sta TEXT_MASK
    jsr reset_output
    jsr reset_input
    jmp clear_window

reset_output:
    lda #<text_output
    sta CSW
    lda #>text_output
    sta CSW+1
    rts
reset_input:
    lda #<keyboard_input
    sta KSW
    lda #>keyboard_input
    sta KSW+1
    rts

clear_window:
    php
    cld
    pha
    phx
    phy
    ldx WNDTOP
@row:
    jsr set_row_base
    jsr clear_row
    inx
    cpx WNDBTM
    bcc @row
    stz CH
    ldx WNDTOP
    stx CV
    jsr set_row_base
    ply
    plx
    pla
    plp
    rts

text_output:
    php
    cld
    pha
    phx
    phy
    and #$7f
    cmp #$20
    bcc @control
    ora #$80
    and TEXT_MASK
    pha
    ldx CV
    jsr set_row_base
    pla
    ldy CH
    sta (BASL),y
    inc CH
    lda CH
    cmp WNDWDTH
    bcc @done
@return:
    stz CH
@line_feed:
    ldx CV
    inx
    cpx WNDBTM
    bcc @update_row
    jsr scroll_window
    ldx WNDBTM
    dex
    bra @update_row

@control:
    cmp #$0d
    beq @return
    cmp #$0a
    beq @line_feed
    cmp #$08
    bne @done
    lda CH
    bne @move_left
    ldx CV
    cpx WNDTOP
    beq @done
    lda WNDWDTH
    dec a
    sta CH
    dex
@update_row:
    stx CV
    jsr set_row_base
    bra @done
@move_left:
    dec CH
@done:
    ply
    plx
    pla
    plp
    rts

keyboard_input:
    phx
    phy
    php
    cld
    ldx CV
    jsr set_row_base
    plp
    ldy CH
    lda (BASL),y
    pha
    and #$7f
    sta (BASL),y
@wait:
    bit KBD
    bpl @wait
    pla
    sta (BASL),y
    ply
    plx
    lda KBD
    sta KBDSTRB
    rts

scroll_window:
    lda SCROLL_DEST
    pha
    lda SCROLL_DEST+1
    pha
    ldx WNDTOP
    jsr set_row_base
@next_row:
    inx
    cpx WNDBTM
    bcs @bottom
    lda BASL
    sta SCROLL_DEST
    lda BASL+1
    sta SCROLL_DEST+1
    jsr set_row_base
    ldy WNDWDTH
@copy:
    dey
    lda (BASL),y
    sta (SCROLL_DEST),y
    tya
    bne @copy
    bra @next_row
@bottom:
    jsr clear_row
    pla
    sta SCROLL_DEST+1
    pla
    sta SCROLL_DEST
    rts

clear_row:
    lda #SPACE
    ldy WNDWDTH
@cell:
    dey
    sta (BASL),y
    bne @cell
    rts

set_row_base:
    clc
    lda f:$ff0000+row_low,x
    adc WNDLFT
    sta BASL
    lda f:$ff0000+row_high,x
    adc #0
    sta BASL+1
    rts

; Text rows are interleaved in three groups of eight on page one.
row_low:
    .repeat 24, row
        .byte <(TEXT_PAGE + (row .mod 8)*$80 + (row / 8)*40)
    .endrepeat
row_high:
    .repeat 24, row
        .byte >(TEXT_PAGE + (row .mod 8)*$80 + (row / 8)*40)
    .endrepeat

.segment "AUXMOVE"
.a8
.i8
; Apple IIe AUXMOVE: inclusive A1..A2 to A4, carry selects main -> aux.
; Page zero and the stack must stay in main memory, as required by the API.
move_aux:
    php
    sei
    pha
    phy
    lda $c013
    pha
    lda $c014
    pha
    sta $c002
    sta $c004
    bcc @from_aux
    sta $c005
    bra @copy_start
@from_aux:
    sta $c003
@copy_start:
    ldy #0
@copy:
    lda ($3c),y
    sta ($42),y
    lda $3c
    cmp $3e
    bne @advance
    lda $3d
    cmp $3f
    beq @done
@advance:
    inc $3c
    bne :+
    inc $3d
:
    inc $42
    bne @copy
    inc $43
    bra @copy
@done:
    inc $3c
    bne :+
    inc $3d
:
    inc $42
    bne :+
    inc $43
:
    pla
    bmi :+
    sta $c004
    bra @restore_read
:
    sta $c005
@restore_read:
    pla
    bmi :+
    sta $c002
    bra @return
:
    sta $c003
@return:
    ply
    pla
    plp
    rts

; Native Text Tools adapter for Phoenix's built-in BASIC text device.
; A selects input (keyboard vectors) or output/error (monitor window).
.segment "TOOLBOX"
.a16
.i16
init_text_monitor:
    php
    sei
    cld
    pha
    phx
    phy
    phd
    phb
    tax
    lda #0
    tcd
    sep #$30
.a8
.i8
    pha
    plb
    cpx #0
    beq @keyboard
    jsr init_monitor
    bra @done
@keyboard:
    jsr reset_input
@done:
    rep #$30
.a16
.i16
    plb
    pld
    ply
    plx
    pla
    plp
    rtl
