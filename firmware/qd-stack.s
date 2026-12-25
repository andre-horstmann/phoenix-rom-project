; GS/OS has only $BE00..$BFFF for its system stack. Deep drawing callbacks
; can use the application's paused stack, provided its locked MM allocation
; proves at least 3 KiB of headroom. Only void QD/QDAux operations use this bridge:
; output pointers keep referencing their original storage and no caller locals
; are copied back. The callee's actual Pascal cleanup determines restored S.
.setcpu "65816"
.macpack longbranch
.export qd_stack_dispatch
.import tool_dispatch_impl
.include "handle-layout.inc"
FRAME = $e11038
.segment "ROM_QD_STACK"
.a16
.i16
qd_stack_dispatch:
    php
    pha
    ; Test the stack before the selector: ordinary application calls pay
    ; only this bounded check. Avoid arithmetic while caller decimal is set.
    tsc
    cmp #$be3d                  ; Original S >= $BE40, minus PHP/PHA's 3 bytes.
    bcc @ordinary
    cmp #$bffd
    bcs @ordinary
    txa
    and #$ff
    cmp #4
    beq @quickdraw
    cpx #$0c12                  ; QDAux SpecialRect calls native QD vectors.
    beq @candidate
    cpx #$0a12                  ; QDAux WaitCursor is also a void drawing call.
    beq @candidate
    bra @ordinary
@quickdraw:
    cpx #$1804                  ; OpenPort, InitPort, ClosePort, SetPort.
    bcc @ordinary
    cpx #$1b05
    bcc @candidate
    cpx #$5304
    bcc @ordinary
    cpx #$6105
    bcc @candidate
    cpx #$7104
    bcc @ordinary
    cpx #$7405
    bcc @candidate
    cpx #$7a04
    bcc @ordinary
    cpx #$7f05
    bcc @candidate
    cpx #$8e04                  ; SetCursor (GetCursorAdr has a stack result).
    beq @candidate
    cpx #$9004
    bcc @ordinary
    cpx #$9205
    bcc @candidate
    cpx #$9604                  ; GetFontInfo writes through a pointer.
    beq @candidate
    cpx #$a404
    bcc @ordinary
    cpx #$a705
    bcs @ordinary
@candidate:
    lda f:$e100bc
    and #$ff
    cmp #1
    bne @ordinary
    lda f:$e100be
    bpl @ordinary
    bra bridge_setup
@ordinary:
    pla
    plp
    jml $ff0000+tool_dispatch_impl

bridge_setup:
    sei
    cld
    phx
    phy
    phd
    phb
    tsc
    sec
    sbc #32
    tcs
    tcd
    clc
    adc #42
    sta 1                       ; Original S, before PHP/PHA and setup.
    lda f:$00bd48
    sta 3                       ; GS/OS's saved application S.
    cmp #$0c00
    jcc bridge_decline
    cmp #$9a00
    jcs bridge_decline
    lda #$bfff
    sec
    sbc 1
    sta 13                      ; All original Pascal arguments/caller bytes.
    lda f:MM_HEAP_HEAD
    sta 5
    lda f:MM_HEAP_HEAD+2
    sta 7
    lda #4096
    sta 25
@master:
    lda 5
    ora 7
    jeq bridge_decline
    dec 25
    jeq bridge_decline
    ldy #MM_OWNER
    lda [5],y
    beq @next
    ldy #MM_ATTRIBUTES
    lda [5],y
    bit #$8000                  ; A paused stack must remain pinned.
    beq @next
    ldy #2
    lda [5],y
    bne @next                   ; Ordinary bank-zero payload only.
    ldy #MM_SIZE_HIGH
    lda [5],y
    bne @next
    lda [5]
    cmp #$0800
    bcc @next
    cmp 3
    bcs @next
    sta 9
    ldy #MM_SIZE
    clc
    adc [5],y
    bcs @end_ok
    cmp 3
    bcc @next
    beq @next
@end_ok:
    lda 3
    sec
    sbc 9
    cmp #$0c00
    bcs @proven
@next:
    ldy #MM_NEXT+2
    lda [5],y
    tax
    dey
    dey
    lda [5],y
    sta 5
    stx 7
    bra @master
@proven:
    lda 3
    sec
    sbc #24
    sta 17                      ; Metadata occupies +1..+24 above the copy.
    sec
    sbc 13
    sta 15                      ; Synthetic caller S on application stack.
    lda 17
    sta 5
    stz 7
    ldy #1
    lda f:FRAME
    sta [5],y
    ldy #3
    lda 1
    sta [5],y
    ldy #5
    lda 15
    sta [5],y
    ldx 1
    lda f:$000001,x
    ldy #7
    sta [5],y
    lda f:$000003,x
    and #$ff
    ldy #9
    sta [5],y
    lda 1
    inc a
    sta 19
    stz 21
    lda 15
    inc a
    sta 23
    stz 25
    ldy #0
    sep #$20
.a8
@copy:
    lda [19],y
    sta [23],y
    iny
    cpy 13
    bcc @copy
    rep #$20
.a16
    ldx 15
    lda #.loword(bridge_return-1)
    sta f:$000001,x
    sep #$20
.a8
    lda #$fe
    sta f:$000003,x
    rep #$20
.a16
    ; Seed PLA/PLP below the synthetic frame, restoring original entry A/P.
    lda 40,s
    dex
    dex
    sta f:$000000,x
    inx
    inx
    sep #$20
.a8
    lda 42,s
    sta f:$000000,x
    lda 33,s
    pha
    plb
    rep #$20
.a16
    lda 17
    sta f:FRAME
    lda 36,s
    tay
    lda 38,s
    tax
    lda 34,s
    tcd
    lda 15,s
    sec
    sbc #3
    tcs
    pla
    plp
    jml $ff0000+tool_dispatch_impl

bridge_decline:
    tsc
    clc
    adc #32
    tcs
    plb
    pld
    ply
    plx
    pla
    plp
    jml $ff0000+tool_dispatch_impl

bridge_return:
    php
    sei
    cld
    pha
    phx
    phy
    phd
    phb
    tsc
    sec
    sbc #16
    tcs
    tcd
    lda f:FRAME
    sta 1
    stz 3
    ; The void service has removed its own parameters and synthetic RTL.
    tsc
    clc
    adc #26
    ldy #5
    sec
    sbc [1],y
    ldy #3
    clc
    adc [1],y
    sta 5                       ; Original post-call S.
    tax
    dex
    dex
    dex
    dex
    dex
    lda 24,s
    sta f:$000000,x
    sep #$20
.a8
    lda 26,s
    sta f:$000002,x
    rep #$20
.a16
    ldy #7
    lda [1],y
    sta f:$000003,x
    sep #$20
.a8
    ldy #9
    lda [1],y
    sta f:$000005,x
    rep #$20
.a16
    ldy #1
    lda [1],y
    sta f:FRAME
    lda 20,s
    tay
    lda 22,s
    tax
    sep #$20
.a8
    lda 17,s
    pha
    plb
    rep #$20
.a16
    lda 18,s
    tcd
    lda 5,s
    sec
    sbc #6
    tcs
    pla
    plp
    rtl
