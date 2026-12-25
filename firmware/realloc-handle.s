; Reallocate a NIL master without allocating another master or losing its ID
; and metadata on an unsuccessful placement search.
.setcpu "65816"
.macpack longbranch
.export realloc_handle
.import validate_handle_long, reserve_master_page
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
realloc_handle:
    jml $fe0000+realloc_impl
.segment "ROM_REALLOC_HANDLE"
realloc_impl:
    event_enter
    lda 43
    sta 9
    lda 45
    sta 11
    jsl $ff0000+validate_handle_long
    jcc @resident
    cmp #$0202
    jne @finish
    lda 53
    jeq @bad_owner
    ; Placement-only NewHandle frame: no extra master reservation is needed.
    pea 0
    pea 0
    lda 57
    pha
    lda 55
    pha
    lda 53
    pha
    lda 51
    pha
    lda 49
    pha
    lda 47
    pha
    jsl $ff0000+reserve_master_page
    sta 19
    pla
    sta 5
    pla
    sta 7
    lda 19
    jne @finish
    lda 5
    sta [9]
    ldy #2
    lda 7
    sta [9],y
    ldy #4
    lda 51
    sta [9],y
    ldy #6
    lda 53
    sta [9],y
    ldy #8
    lda 55
    sta [9],y
    ldy #10
    lda 57
    sta [9],y
    ora 55
    beq @empty
    lda #0
    ldy #12
    sta [9],y
    ldy #14
    sta [9],y
    bra @success
@empty:
    lda #1
    ldy #12
    sta [9],y
    lda 49
    and #$ff
    ldy #14
    sta [9],y
@success:
    lda #0
    bra @finish
@bad_owner:
    lda #$0207
    bra @finish
@resident:
    lda #$0203
@finish:
    event_finish 16
