.setcpu "65816"
.export init_desk_manager
.segment "TOOLBOX"
.a8
.i8
; The RAM Desk Manager walks this ROM-owned accessory list. Phoenix supplies
; no built-in accessories: publish a genuinely empty list, never power-on RAM
; or an Apple private address overlapping our master records.
init_desk_manager:
    lda #0
    sta f:$e01d7c
    sta f:$e01d7d
    sta f:$e01d84
    sta f:$e01d85
    sta f:$e01d86
    sta f:$e01d87
    rts
