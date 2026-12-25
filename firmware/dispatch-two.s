.setcpu "65816"
.macpack longbranch
.export init_dispatch_two, tool_dispatch_two
.import tool_dispatch, unsupported_tool
DEPTH = $e11218
CONTEXT = $e11220
.segment "TOOLBOX"
.a8
.i8
init_dispatch_two:
    lda #0
    sta f:DEPTH
    sta f:DEPTH+1
    rts
.a16
.i16
tool_dispatch_two:
    jml $ff0000+dispatch_two_impl
.segment "EXT_TOOLBOX"
; Vector 2 receives both caller RTLs already. Save them atomically, turn
; the call into the ordinary dispatcher ABI, then reconstruct both frames
; after the tool has stripped its parameters. No parameter-size table or
; global argument buffer is needed; nested calls have separate contexts.
dispatch_two_impl:
    php
    sei
    cld
    pha
    phx
    phy
    lda f:DEPTH
    cmp #16
    jcs @overflow
    inc a
    sta f:DEPTH
    dec a
    asl a
    tax
    asl a
    sta 5,s
    txa
    clc
    adc 5,s
    tax
    lda 8,s
    sta f:CONTEXT,x
    lda 11,s
    sta f:CONTEXT+3,x
    sep #$20
.a8
    lda 10,s
    sta f:CONTEXT+2,x
    lda 13,s
    sta f:CONTEXT+5,x
    lda #$ff
    sta 13,s
    lda 7,s
    sta 10,s
    rep #$20
.a16
    lda #.loword(dispatch_two_return-1)
    sta 11,s
    lda 1,s
    tay
    lda 3,s
    tax
    tsc
    clc
    adc #9
    tcs
    plp
    jml $ff0000+tool_dispatch
@overflow:
    lda 3,s
    tax
    jml $ff0000+unsupported_tool

dispatch_two_return:
    php
    sei
    cld
    pha
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    lda 17,s
    sta 1,s
    lda 13,s
    sta 5,s
    lda 15,s
    sta 7,s
    sep #$20
.a8
    lda 19,s
    sta 3,s
    rep #$20
.a16
    lda f:DEPTH
    jeq @broken
    dec a
    sta f:DEPTH
    asl a
    tax
    asl a
    sta 9,s
    txa
    clc
    adc 9,s
    tax
    lda f:CONTEXT,x
    sta 14,s
    lda f:CONTEXT+3,x
    sta 17,s
    sep #$20
.a8
    lda f:CONTEXT+2,x
    sta 16,s
    lda f:CONTEXT+5,x
    sta 19,s
    lda 3,s
    sta 13,s
    rep #$20
.a16
    lda 5,s
    tay
    lda 7,s
    tax
    lda 1,s
    sta 11,s
    tsc
    clc
    adc #10
    tcs
    pla
    plp
    rtl
@broken:
    jml $ff0000+unsupported_tool

.export resolve_tool_caller
; D+1/3 contains a private service's caller RTL. Vector 2's continuation
; must not hide the application's identity from MMStartUp. Keep contexts
; private to their depth; nested calls retain their own original caller.
resolve_tool_caller:
    phx
    phy
    lda 1
    cmp #.loword(dispatch_two_return-1)
    bne @done
    lda 3
    cmp #$ff
    bne @done
    lda f:DEPTH
    beq @done
    dec a
    asl a
    tax
    asl a
    sta 5
    txa
    clc
    adc 5
    tax
    lda f:CONTEXT+3,x
    sta 1
    lda f:CONTEXT+5,x
    and #$ff
    sta 3
@done:
    ply
    plx
    rtl
