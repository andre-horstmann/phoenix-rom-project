.setcpu "65816"
.macpack longbranch
.export qd_new_rgn, qd_dispose_rgn
.import dispose_handle, registry_validate, region_size_matches5
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_new_rgn:
    jml $ff0000+new_impl
qd_dispose_rgn:
    jml $ff0000+dispose_handle
.segment "EXT_TOOLBOX"
new_impl:
    event_enter
    lda 1
    beq @inactive
    pea 0
    pea 0
    pea 0
    pea 10
    ldy #$0a
    lda [1],y
    pha
    pea $0018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 17
    pla
    sta 5
    pla
    sta 7
    sta 45,s
    lda 5
    sta 43,s
    lda 17
    jne @finish
    lda [5]
    pha
    ldy #2
    lda [5],y
    sta 7
    pla
    sta 5
    lda #10
    sta [5]
    lda #0
    ldy #8
@clear:
    sta [5],y
    dey
    dey
    bne @clear
    bra @finish
@inactive:
    lda #$0402
@finish:
    event_finish 0

.export qd_rect_rgn, qd_set_rect_rgn, qd_empty_rgn, qd_copy_rgn
.segment "TOOLBOX"
qd_rect_rgn:
    jml $ff0000+rect_impl
qd_set_rect_rgn:
    jml $ff0000+set_rect_impl
qd_empty_rgn:
    jml $ff0000+empty_impl
qd_copy_rgn:
    jml $ff0000+copy_impl
.segment "EXT_TOOLBOX"
rect_impl:
    event_enter
    lda 43,s
    sta 9
    lda 45,s
    sta 11
    ldy #0
@read:
    lda [9],y
    tyx
    sta 17,x
    iny
    iny
    cpy #8
    bcc @read
    lda 47,s
    sta 5
    lda 49,s
    sta 7
    jsr write_rect
    event_finish 8
set_rect_impl:
    event_enter
    lda 43,s
    sta 21
    lda 45,s
    sta 23
    lda 47,s
    sta 17
    lda 49,s
    sta 19
    lda 51,s
    sta 5
    lda 53,s
    sta 7
    jsr write_rect
    event_finish 12
empty_impl:
    event_enter
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    stz 17
    stz 19
    stz 21
    stz 23
    jsr write_rect
    event_finish 4
; The destination can move while shrinking. Dereference it only afterwards.
write_rect:
    lda #10
    jsl $fe0000+region_size_matches5
    bcs @resized
    pea 0
    pea 10
    lda 7
    pha
    lda 5
    pha
    ldx #$1902
    jsl $e10000
    bcs @done
@resized:
    lda [5]
    pha
    ldy #2
    lda [5],y
    sta 7
    pla
    sta 5
    ; Signed comparisons are required for rectangles crossing the origin.
    lda 17
    sec
    sbc 21
    bvc :+
    eor #$8000
:
    bpl @empty
    lda 19
    sec
    sbc 23
    bvc :+
    eor #$8000
:
    bmi @valid
@empty:
    stz 17
    stz 19
    stz 21
    stz 23
@valid:
    lda #10
    sta [5]
    ldy #8
@store:
    tyx
    lda 15,x
    sta [5],y
    dey
    dey
    bne @store
    lda #0
    clc
@done:
    rts
copy_impl:
    event_enter
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    lda 47,s
    sta 9
    lda 49,s
    sta 11
    ora 7
    jeq @invalid
    ; Resolve registered public ROM-01 prefixes directly; foreign masters
    ; retain the active Memory Manager's public size validation.
    ldx #9
    jsl $ff0000+registry_validate
    bcs @public_size
    ldy #8
    lda [9],y
    sta 25
    iny
    iny
    lda [9],y
    sta 29
    ora 25
    jeq @invalid
    bra @size_ready
@public_size:
    pea 0
    pea 0
    lda 11
    pha
    lda 9
    pha
    ldx #$1802
    jsl $e10000
    sta 27
    pla
    sta 25
    pla
    sta 29
    lda 27
    jne @finish
@size_ready:
    lda [9]
    sta 13
    ldy #2
    lda [9],y
    sta 15
    ora 13
    jeq @invalid
    lda [13]
    cmp #10
    bcc @invalid
    bit #1
    bne @invalid
    ldx 29
    bne :+
    cmp 25
    bcc :+
    bne @invalid
:
    sta 25
    jsl $fe0000+region_size_matches5
    bcs @resized
    pea 0
    pha
    lda 7
    pha
    lda 5
    pha
    ldx #$1902
    jsl $e10000
    bcs @finish
@resized:
    ; Resizing can relocate either unlocked payload.
    lda [9]
    sta 13
    ldy #2
    lda [9],y
    sta 15
    lda [5]
    sta 17
    lda [5],y
    sta 19
    lda 15
    pha
    lda 13
    pha
    lda 19
    pha
    lda 17
    pha
    pea 0
    lda 25
    pha
    ldx #$2b02
    jsl $e10000
    bra @finish
@invalid:
    lda #$0206
@finish:
    event_finish 8
