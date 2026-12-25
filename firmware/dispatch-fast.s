; Remove the generic RTL target shuffle for verified Phoenix QD entries.
.setcpu "65816"
.macpack longbranch
.export rom_tool_transfer_fast
.import rom_tool_transfer
.import qd_port_property,qd_get_port,qd_set_port,qd_char_width,qd_char_bounds,qd_get_font_info,qd_draw_char,qd_draw_string
.segment "ROM_DISPATCH_FAST"
.a16
.i16
rom_tool_transfer_fast:
    lda 9
    and #$ff
    cmp #4
    jne transfer_fallback
    lda 5
    cmp #.loword(qd_port_property-1)
    jeq transfer_qd_port_property
    cmp #.loword(qd_get_port-1)
    jeq transfer_qd_get_port
    cmp #.loword(qd_set_port-1)
    jeq transfer_qd_set_port
    cmp #.loword(qd_char_width-1)
    jeq transfer_qd_char_width
    cmp #.loword(qd_char_bounds-1)
    jeq transfer_qd_char_bounds
    cmp #.loword(qd_get_font_info-1)
    jeq transfer_qd_get_font_info
    cmp #.loword(qd_draw_char-1)
    jeq transfer_qd_draw_char
    cmp #.loword(qd_draw_string-1)
    jeq transfer_qd_draw_string
transfer_fallback:
    jml $ff0000+rom_tool_transfer
transfer_qd_port_property:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_port_property
transfer_qd_get_port:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_get_port
transfer_qd_set_port:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_set_port
transfer_qd_char_width:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_char_width
transfer_qd_char_bounds:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_char_bounds
transfer_qd_get_font_info:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_get_font_info
transfer_qd_draw_char:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_draw_char
transfer_qd_draw_string:
    lda 1
    sta 11,s
    lda 3
    tay
    tsc
    clc
    adc #10
    tcs
    pla
    plx
    pld
    plp
    cld
    jml $ff0000+qd_draw_string
