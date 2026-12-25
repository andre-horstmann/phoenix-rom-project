; Font-buffer capacity and native System 6 growth callback.
.setcpu "65816"
.macpack longbranch
.export qd_inflate_text_buffer, native_text_resize, qd_system_font, qd_set_int_use
.import phoenix_font_handle
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_set_int_use:
    jml $fe0000+set_int_use
qd_system_font:
    jml $fe0000+system_font
qd_inflate_text_buffer:
    jml $fe0000+inflate_public
.segment "ROM_TEXT_BUFFER_TAIL"
    jml $fe0000+inflate_native
.segment "ROM_TEXT_BUFFERS"
inflate_public:
    event_enter
    lda 1
    jeq @inactive
    ldy #$50
    lda 45,s
    sta [1],y
    ldy #$56
    lda 43,s
    sta [1],y
    phd
    lda 1
    tcd
    jsl $fe0000+inflate_native
    pld
    event_finish 4
@inactive:
    lda #$0402
    event_finish 4
; Native caller has put requested glyph width at WAP+50 and height at +56.
; Stride includes horizontal image capacity and room for text decorations.
inflate_native:
    tdc
    event_enter
    ldy #$50
    lda [1],y
    sta 5
    ldy #$4a
    lda [1],y
    cmp 5
    bcs :+
    lda 5
:
    sta 5
    ldy #$56
    lda [1],y
    jmi inflate_overflow
    sta 7
    asl a
    jcs inflate_overflow
    clc
    adc 7
    jcs inflate_overflow
    adc #40
    jcs inflate_overflow
    sta 7
    ldy #$104
    lda [1],y
    cmp 7
    bcs :+
    lda 7
:
    sta 7
    ldy #$28
    lda [1],y
    clc
    adc 7
    jcs inflate_overflow
    adc #3
    jcs inflate_overflow
    lsr a
    lsr a
    sta 9
    ldy #$48
    lda [1],y
    cmp 9
    bcs :+
    lda 9
:
    sta 9
    ldy #$50
    lda 5
    sta [1],y
    ldy #$54
    lda 9
    sta [1],y
    ldy #$56
    lda 7
    sta [1],y
    phd
    lda 1
    tcd
    ldx #$0100
    jsl $e01fac
    pld
    event_finish 0
inflate_overflow:
    lda #$0201
    event_finish 0
; The native text buffer is the real locked handle at WAP+44. The handle
; at +3C belongs to clipping and must retain its independent role. Publish
; dimensions after successful growth, then clear and cache the text payload.
native_text_resize:
    tdc
    event_enter
    ldy #$50
    lda [1],y
    clc
    adc #8
    jcs resize_overflow
    sta 5
    ldy #$54
    lda [1],y
    sta 7
    stz 9
    stz 11
    stz 13
@multiply:
    lda 5
    beq @size
    lsr 5
    bcc @shift
    lda 11
    clc
    adc 7
    sta 11
    lda 13
    adc 9
    sta 13
@shift:
    asl 7
    rol 9
    bra @multiply
@size:
    asl 11
    rol 13
    lda 11
    clc
    adc #128
    sta 11
    lda 13
    adc #0
    jne resize_overflow
    lda #$44
    sta 19
@buffer:
    ldy 19
    lda [1],y
    sta 15
    iny
    iny
    lda [1],y
    sta 17
    ; Reuse an already large enough live bitmap. Inflating capacity must
    ; not shrink a buffer reserved by the RAM Font Manager, then repeatedly
    ; unlock/grow/relock it on later glyphs. Purged buffers still resize.
    lda [15]
    ldy #2
    ora [15],y
    beq @need_resize
    ldy #10
    lda [15],y
    bne @commit
    ldy #8
    lda [15],y
    cmp 11
    bcs @commit
@need_resize:
    ldy #4
    lda [15],y
    and #$8000
    sta 21
    beq @resize
    lda 17
    pha
    lda 15
    pha
    ldx #$2202
    jsl $e10000
    cmp #0
    jne resize_finish
@resize:
    pea 0
    lda 11
    pha
    lda 17
    pha
    lda 15
    pha
    ldx #$1902
    jsl $e10000
    sta 23
    lda 21
    beq @locked
    lda 17
    pha
    lda 15
    pha
    ldx #$2002
    jsl $e10000
@locked:
    lda 23
    jne resize_finish
@commit:
    ldy #$50
    lda [1],y
    ldy #$4a
    sta [1],y
    ldy #$54
    lda [1],y
    ldy #$48
    sta [1],y
    ldy #$56
    lda [1],y
    ldy #$104
    sta [1],y
    ; Native renderers address the text bitmap through AE/B0. Work+40 is
    ; text state, not a cached pointer. Every resizing entry clears the bitmap.
    lda [15]
    sta 25
    ldy #$ae
    sta [1],y
    ldy #2
    lda [15],y
    sta 27
    ldy #$b0
    sta [1],y
    ldy #0
    lda #0
@clear:
    sta [25],y
    iny
    iny
    cpy 11
    bcc @clear
    lda #0
resize_finish:
    event_finish 0
resize_overflow:
    lda #$0201
    event_finish 0

; System font is independent of the currently selected port/font.
SYS_FONT = $e1132a
.segment "ROM_TEXT_BUFFERS"
system_font:
    event_enter
    lda 35
    cmp #$b204
    beq @set
    lda f:SYS_FONT
    sta 43,s
    lda f:SYS_FONT+2
    sta 45,s
    lda #0
    event_finish 0
@set:
    lda 43,s
    sta f:SYS_FONT
    lda 45,s
    sta f:SYS_FONT+2
    lda #0
    event_finish 4

; Phoenix's cursor renderer is synchronous and does not claim scanline IRQs.
; Remember the caller's permission; FALSE therefore leaves the hardware IRQ
; fully available to the application, without changing its SCBs or mask.
set_int_use:
    event_enter
    lda 43,s
    beq :+
    lda #1
:
    sta f:$e1132e
    lda #0
    event_finish 2
