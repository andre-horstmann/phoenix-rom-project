.setcpu "65816"
.macpack longbranch
.export qd_set_cursor
.import dec_busy_flag, cursor_draw
.include "handle-return.inc"
CURSOR_HANDLE = $e11314
.segment "TOOLBOX"
.a16
.i16
qd_set_cursor:
    jml $ff0000+set_cursor_impl

.segment "ROM_QD_CURSOR"
    jml $ff0000+cursor_public_adapter
.segment "ROM_QD_CURSOR_TAIL"
    jml $ff0000+cursor_mid_adapter
.segment "EXT_TOOLBOX"
; Public ROM entry has two RTLs. The TS2 mid-entry additionally has P and
; the old D saved over them, with D pointing to the second QD work page.
cursor_mid_adapter:
    tdc
    tax
    plp
    pld
    cld
    txa
    sec
    sbc #$100
    jmp cursor_strip_tail
cursor_public_adapter:
    php
    pha
    cld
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
    jml $ff0000+qd_set_cursor
cursor_strip_tail:
    php
    pha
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
    ; A standard private wrapper balances the busy increment performed by
    ; TS2's prologue, while keeping its original parameters for the exit.
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #10
    tcs
    tcd
    lda 25
    pha
    lda 23
    pha
    lda 11
    jsl $ff0000+qd_set_cursor
    sta 1
    jsl $ff0000+dec_busy_flag
    lda 1
    finish_call 4

; Native frame: 32 locals, Y33 X35 D37 P39 RTL40..42, cursor pointer43/45.
.macro finish_cursor
    sta 31
    lda 40,s
    sta 44,s
    sep #$20
.a8
    lda 42,s
    sta 46,s
    lda 39,s
    and #$fe
    sta 43,s
    rep #$20
.a16
    lda 31
    beq :+
    sep #$20
.a8
    lda 43,s
    ora #1
    sta 43,s
    rep #$20
.a16
:
    lda 33,s
    tay
    lda 35,s
    tax
    lda 37,s
    tcd
    lda 31,s
    sta 41,s
    tsc
    clc
    adc #40
    tcs
    pla
    plp
    rtl
.endmacro
set_cursor_impl:
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #30
    tcs
    tcd
    lda 31,s                   ; Incoming WAP, retained within the local frame.
    sta 1
    stz 3
    jeq @not_started
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    and #$ff00
    jne @too_large
    lda [5]
    sta 17
    ldy #2
    lda [5],y
    sta 19
    stz 27
    lda 19
    beq @size
    ldx 17
    beq @size
@multiply:
    lda 27
    clc
    adc 19
    jcs @too_large
    cmp #$3ffe
    jcs @too_large
    sta 27
    dex
    bne @multiply
@size:
    lda 27
    asl a
    asl a
    clc
    adc #8
    sta 21
    pea 0
    pea 0
    pea 0
    pha
    ldy #$0a
    lda [1],y
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 31
    pla
    sta 13
    pla
    sta 15
    lda 31
    jne @finish
    lda [13]
    sta 9
    ldy #2
    lda [13],y
    sta 11
    lda 7
    pha
    lda 5
    pha
    lda 11
    pha
    lda 9
    pha
    pea 0
    lda 21
    pha
    ldx #$2b02
    jsl $e10000
    jcs @copy_failed
    phd
    lda 1
    clc
    adc #$100
    tcd
    jsl $e01fd0
    pld
    lda f:CURSOR_HANDLE
    sta 23
    lda f:CURSOR_HANDLE+2
    sta 25
    lda 13
    sta f:CURSOR_HANDLE
    lda 15
    sta f:CURSOR_HANDLE+2
    ; Public cursor record and the image/mask pointers in the QD work area.
    ldy #$16c
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
    lda 9
    clc
    adc #4
    sta 29
    ldy #$170
    sta [1],y
    iny
    iny
    lda 11
    adc #0
    sta [1],y
    sta 7
    lda 27
    asl a
    clc
    adc 29
    ldy #$174
    sta [1],y
    iny
    iny
    lda 7
    adc #0
    sta [1],y
    ldy #$15e
    lda 17
    sta [1],y
    iny
    iny
    lda 19
    sta [1],y
    ldy #8
    lda [1],y
    ldy #$16a
    sta [1],y
    lda 23
    ora 25
    beq @success
    lda 25
    pha
    lda 23
    pha
    ldx #$1002
    jsl $e10000
@success:
    lda 1
    jsl $ff0000+cursor_draw
    bra @finish
@copy_failed:
    sta 31
    lda 15
    pha
    lda 13
    pha
    ldx #$1002
    jsl $e10000
    lda 31
    bra @finish
@not_started:
    lda #$0402
    bra @finish
@too_large:
    lda #$0201
@finish:
    finish_cursor

.export qd_init_cursor
.import cursor_erase, phoenix_cursor_320, phoenix_cursor_640
.include "event-frame.inc"
.segment "TOOLBOX"
qd_init_cursor:
    jml $ff0000+init_cursor_impl
.segment "EXT_TOOLBOX"
init_cursor_impl:
    event_enter
    lda 1
    jeq @inactive
    jsl $ff0000+cursor_erase
    jcs @finish
    ldy #8
    lda [1],y
    and #$80
    beq @320
    lda #.loword(phoenix_cursor_640)
    bra @record
@320:
    lda #.loword(phoenix_cursor_320)
@record:
    sta 5
    lda #$ff
    sta 7
    ldy #$16c
    lda 5
    sta [1],y
    iny
    iny
    lda 7
    sta [1],y
    lda [5]
    sta 9
    ldy #$15e
    sta [1],y
    ldy #2
    lda [5],y
    ldy #$160
    sta [1],y
    asl a
    sta 11
    stz 13
    ldx 9
@image_size:
    lda 13
    clc
    adc 11
    sta 13
    dex
    bne @image_size
    lda 5
    clc
    adc #4
    ldy #$170
    sta [1],y
    clc
    adc 13
    ldy #$174
    sta [1],y
    lda #$ff
    ldy #$172
    sta [1],y
    ldy #$176
    sta [1],y
    ldy #8
    lda [1],y
    ldy #$16a
    sta [1],y
    lda #0
    ldy #$100
    sta [1],y
    sta f:$e11312
    lda f:CURSOR_HANDLE
    ora f:CURSOR_HANDLE+2
    beq :+
    lda f:CURSOR_HANDLE+2
    pha
    lda f:CURSOR_HANDLE
    pha
    ldx #$1002
    jsl $e10000
    jcs @finish
:
    lda 1
    jsl $ff0000+cursor_draw
    bra @finish
@inactive:
    lda #$0403
@finish:
    event_finish 0
