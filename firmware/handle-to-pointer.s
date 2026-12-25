; HandToPtr shares BlockMove's overlap-safe 24-bit copying after checking
; the complete source range against a registered resident handle.
.setcpu "65816"
.macpack longbranch
.export hand_to_ptr
.import validate_handle_long, block_move
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
hand_to_ptr:
    jml $fe0000+hand_to_ptr_impl
.segment "ROM_HAND_TO_PTR"
hand_to_ptr_impl:
    event_enter
    lda 51
    sta 9
    lda 53
    sta 11
    jsl $ff0000+validate_handle_long
    bcs @finish
    ldy #10
    lda [9],y
    cmp 45
    bcc @large
    bne @copy
    ldy #8
    lda [9],y
    cmp 43
    bcc @large
@copy:
    ldy #2
    lda [9],y
    pha
    lda [9]
    pha
    lda 49
    pha
    lda 47
    pha
    lda 45
    pha
    lda 43
    pha
    ldx #$2b02
    jsl $ff0000+block_move
    bra @finish
@large:
    lda #$0201
@finish:
    event_finish 12
