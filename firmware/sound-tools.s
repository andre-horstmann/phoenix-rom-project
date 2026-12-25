; Independent Sound Tools base. System patches which depend on an Apple ROM
; body use the Phoenix base service instead; unrelated RAM replacements live on.
.setcpu "65816"
.macpack longbranch
.export sound_fpt, sound_bridge
.import unsupported_tool, bridge_heap_query, sane_fp_bridge
.include "event-frame.inc"
.segment "ROM_SOUND_GATE"
.a16
.i16
sound_service:
    jml $fe0000+sound_impl
.segment "ROM_SOUND"
sound_fpt:
    .dword $15
    .repeat $14, function
        .if function+1 <= 6 .or function+1 >= 9
            .dword $ff0000+sound_service-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat
; Dispatcher locals: FPT1/3, target-minus-one5/7, selector9, slot11.
; Only TS2's explicit native-ROM startup, version, stop and PCM wrappers bridge.
; The version tail identifies the base-ROM dependency, and the current function
; must be the original nearby entry with its matching native wrapper prologue.
sound_bridge:
    lda 9
    cmp #$2f02
    bne :+
    jml $fe0000+bridge_heap_query
:
    lda 9
    and #$ff
    cmp #$0a
    bne :+
    jml $fe0000+sane_fp_bridge
:
    lda 9
    cmp #$0208
    beq @check
    cmp #$0408
    beq @check
    cmp #$0f08
    beq @check
    cmp #$0e08
    jne @done
@check:
    lda [1]
    cmp #5
    jcc @done
    lda 7
    cmp #$80
    jcs @done
    ldy #18
    lda [1],y
    pha
    ldy #16
    lda [1],y
    inc a
    tax
    pla
    sta 3
    stx 1
    ldy #8
    lda [1],y
    cmp #$555c                   ; JML $FF:3E55: native Sound base exit.
    jne @done
    iny
    iny
    lda [1],y
    cmp #$ff3e
    jne @done
    lda 3
    cmp 7
    jne @done
    lda 9
    cmp #$0e08
    jeq @pcm
    cmp #$0f08
    beq @stop
    cmp #$0408
    bne @startup
    lda 5
    inc a
    cmp 1
    jne @done
    jmp @base
@startup:
    lda 5
    inc a
    clc
    adc #36
    cmp 1
    jne @done
    lda 5
    inc a
    sta 1
    lda [1]
    cmp #$a3aa                   ; TAX / LDA 7,S in TS2's startup adapter.
    jne @done
    ldy #2
    lda [1],y
    cmp #$4807
    jne @done
    jmp @base
@stop:
    lda 5
    inc a
    sec
    sbc 1
    cmp #$400
    jcs @done
    lda 5
    inc a
    sta 1
    lda [1]
    cmp #$8b0b                   ; PHD / PHB in the TS2 stop adapter.
    jne @done
    ldy #2
    lda [1],y
    cmp #$7808                   ; PHP / SEI before native-DOC processing.
    jne @done
    ldy #71
    lda [1],y
    cmp #$f0bf                   ; Indexed load of the ROM oscillator table.
    jne @done
    iny
    iny
    lda [1],y
    cmp #$ff40
    jne @done
    jmp @base
@pcm:
    lda 5
    inc a
    sec
    sbc 1
    cmp #$400
    jcs @done
    lda 5
    inc a
    sta 1
    lda [1]
    cmp #$080b
    jne @done
    ldy #38
    lda [1],y
    cmp #$f0bf
    jne @done
    iny
    iny
    lda [1],y
    cmp #$ff40
    jne @done
@base:
    lda #.loword(sound_service-1)
    sta 5
    lda #$ff
    sta 7
@done:
    rtl

sound_impl:
    event_enter
    lda 35
    xba
    and #$ff
    asl a
    tax
    jmp (sound_select,x)
sound_select:
    .addr sound_bad,sound_boot,sound_startup,sound_shutdown,sound_version
    .addr sound_reset,sound_status,sound_bad,sound_bad,sound_write_ram
    .addr sound_read_ram,sound_table,sound_get_volume,sound_set_volume
    .addr sound_start,sound_stop,sound_all_status,sound_generator_status
    .addr sound_master_vector,sound_user_vector,sound_done_status
sound_bad:
    jml $ff0000+unsupported_tool
sound_ok:
    lda #0
    event_finish 0
sound_version:
    lda #$0303
    sta 43,s
    bra sound_ok
sound_status:
    lda 1
    beq :+
    lda #$ffff
:
    sta 43,s
    bra sound_ok
sound_boot:
    jsr sound_halt
    lda #0
    jsr sound_publish
    bra sound_ok
sound_reset:
    jsr sound_halt
    bra sound_ok
sound_startup:
    lda 1
    jne @started
    lda 43,s
    jeq @invalid
    cmp #$bf01
    jcs @invalid
    bit #$ff
    jne @invalid
    sta 5
    stz 7
    pea 0
    pea 0
    pea 0
    pea 256
    pea $9008
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 17
    pla
    sta 13
    pla
    sta 15
    lda 17
    jne @finish
    lda #0
    ldy #254
@clear:
    sta [5],y
    dey
    dey
    bpl @clear
    ldy #12
    lda 13
    sta [5],y
    iny
    iny
    lda 15
    sta [5],y
    lda 5
    sta 1
    stz 3
    lda #$a55a
    ldy #10
    sta [1],y
    jsr sound_heap
    jsr sound_build_tables
    jsr sound_halt
    lda f:$e1002d
    ldy #2
    sta [1],y
    lda f:$e1002f
    and #$ff
    ldy #4
    sta [1],y
    lda 1
    jsr sound_publish
    lda #.loword(sound_irq)
    sta f:$e1002d
    sep #$20
.a8
    lda #$fe
    sta f:$e1002f
    lda #$5c
    sta f:$e1002c
    rep #$20
.a16
    lda #0
    bra @finish
@started:
    lda #$0818
    bra @finish
@invalid:
    lda #$0812
@finish:
    event_finish 2
sound_shutdown:
    jsr sound_halt
    lda 1
    jeq @publish
    lda f:$e1002d
    cmp #.loword(sound_irq)
    bne @handle
    lda f:$e1002f
    and #$ff
    cmp #$fe
    bne @handle
    ldy #2
    lda [1],y
    sta f:$e1002d
    ldy #4
    lda [1],y
    sep #$20
.a8
    sta f:$e1002f
    rep #$20
.a16
@handle:
    ldy #12
    lda [1],y
    sta 13
    iny
    iny
    lda [1],y
    sta 15
    ldy #254
    lda #0
@clear:
    sta [1],y
    dey
    dey
    bpl @clear
    lda 13
    ora 15
    beq @publish
    lda 15
    pha
    lda 13
    pha
    ldx #$1002
    jsl $e10000
@publish:
    lda #0
    jsr sound_publish
    jmp sound_ok
sound_publish:
    pea 0
    pea 8
    pea 0
    pha
    ldx #$0d01
    jsl $e10000
    rts
sound_heap:
    ldy #12
    lda [1],y
    sta 27
    iny
    iny
    lda [1],y
    sta 29
    ldy #2
    lda [27],y
    tax
    lda [27]
    sta 27
    stx 29
    rts
sound_table:
    lda 1
    beq @inactive
    jsr sound_heap
    lda 27
    sta 43,s
    lda 29
    sta 45,s
    lda #0
    event_finish 0
@inactive:
    lda #$0812
    event_finish 0
sound_build_tables:
    ldy #254
    lda #0
@clear:
    sta [27],y
    dey
    dey
    bpl @clear
    ldy #38
@functions:
    tyx
    lda f:$fe0000+sound_table_template,x
    sta [27],y
    dey
    dey
    bpl @functions
    lda 27
    clc
    adc #40
    ldy #24
    sta [27],y
    lda 29
    ldy #26
    sta [27],y
    lda 27
    clc
    adc #56
    ldy #28
    sta [27],y
    lda 29
    ldy #30
    sta [27],y
    lda 27
    clc
    adc #88
    ldy #32
    sta [27],y
    lda 29
    ldy #34
    sta [27],y
    ldx #0
@osc:
    txa
    clc
    adc #40
    tay
    txa
    asl a
    sep #$20
.a8
    sta [27],y
    rep #$20
.a16
    inx
    cpx #15
    bcc @osc
    ldx #0
@gen:
    txa
    clc
    adc #56
    tay
    txa
    lsr a
    cpx #30
    bcc :+
    lda #$ff
:
    sep #$20
.a8
    sta [27],y
    rep #$20
.a16
    inx
    cpx #32
    bcc @gen
    stz 15
@address:
    lda 15
    inc a
    asl a
    asl a
    asl a
    asl a
    clc
    adc 1
    sta 17
    lda 15
    asl a
    asl a
    clc
    adc #88
    tay
    lda 17
    sta [27],y
    iny
    iny
    lda #0
    sta [27],y
    inc 15
    lda 15
    cmp #15
    bcc @address
    rts
sound_write_ram:
    stz 15
    bra sound_ram_block
sound_read_ram:
    lda #1
    sta 15
sound_ram_block:
    lda 43,s
    sta 13
    clc
    adc 45,s
    bcc @valid
    cmp #0
    jne @range
@valid:
    lda 47,s
    sta 5
    lda 49,s
    sta 7
    lda 13
    jeq @done
    sep #$20
.a8
    lda f:$e0c03c
    and #$0f
    ora #$60
    sta f:$e0c03c
    rep #$20
.a16
    lda 45,s
    sta f:$e0c03e
    ldy #0
    lda 15
    bne @read
    sep #$20
.a8
@write_byte:
    lda [5],y
    sta f:$e0c03d
    iny
    cpy 13
    bcc @write_byte
    bra @rep
.a16
@read:
    sep #$20
.a8
    lda f:$e0c03d              ; Prime the DOC read pipeline once.
@read_byte:
    lda f:$e0c03d
    sta [5],y
    iny
    cpy 13
    bcc @read_byte
@rep:
    rep #$20
.a16
@done:
    lda #0
    event_finish 8
@range:
    lda #$0811
    event_finish 8
sound_get_volume:
    lda 43,s
    cmp #15
    bcs @system
    asl a
    clc
    adc #$40
    tax
    jsr sound_doc_read
    bra @result
@system:
    lda f:$e0c03c
    and #$0f
    asl a
    asl a
    asl a
    asl a
@result:
    sta 45,s
    lda #0
    event_finish 2
sound_set_volume:
    lda 43,s
    cmp #15
    bcs @system
    sta 15
    asl a
    clc
    adc #$40
    tax
    lda 45,s
    jsr sound_doc_write
    inx
    lda 45,s
    jsr sound_doc_write
    lda 1
    beq @done
    jsr sound_heap
    lda 15
    asl a
    clc
    adc #160
    tay
    lda 45,s
    and #$ff
    sta [27],y
    bra @done
@system:
    lda 45,s
    and #$ff
    lsr a
    lsr a
    lsr a
    lsr a
    sta 13
    sep #$20
.a8
    lda f:$e0c03c
    and #$f0
    ora 13
    sta f:$e0c03c
    rep #$20
.a16
@done:
    lda #0
    event_finish 4
sound_start:
    lda 1
    jeq @inactive
    lda 47,s
    and #$0f
    cmp #1
    jne @mode
    lda 47,s
    bit #$f0
    jne @mode
    xba
    and #$0f
    cmp #15
    jcs @generator
    sta 15
    jsr sound_record
    lda 43,s
    sta 5
    lda 45,s
    sta 7
    and #$ff
    ora 5
    jeq @range
    jsr sound_check_buffer
    jcs @finish
    ldy 17
    lda 47,s
    xba
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0f
    ora #$0100
    sta [1],y
    iny
    iny
    lda 5
    sta [1],y
    iny
    iny
    lda 7
    sta [1],y
    jsr sound_load_wave
    bcs @finish
    jsr sound_fill
    lda #0
    bra @finish
@inactive:
    lda #$0812
    bra @finish
@mode:
    lda #$0814
    bra @finish
@generator:
    lda #$0813
    bra @finish
@range:
    lda #$0811
@finish:
    event_finish 6
sound_record:
    lda 15
    inc a
    asl a
    asl a
    asl a
    asl a
    sta 17
    rts
sound_load_wave:
    ; 5/7 is the caller's immutable parameter block. The page counter is
    ; zero only for a 65536-page first block, distinguished by flag bit 1.
    lda 17
    clc
    adc #6
    tay
    lda [5]
    sta [1],y
    sta 9
    iny
    iny
    sty 25
    ldy #2
    lda [5],y
    ldy 25
    sta [1],y
    sta 11
    ldy #4
    lda [5],y
    sta 13
    lda 17
    clc
    adc #10
    tay
    lda 13
    sta [1],y
    lda 17
    clc
    adc #15
    tay
    sep #$20
.a8
    lda #1
    ldx 13
    bne :+
    lda #3
:
    sta [1],y
    rep #$20
.a16
    jsr sound_check_buffer
    bcs @range
@valid:
    lda 17
    clc
    adc #12
    tay
    lda 21
    sta [1],y
    iny
    iny
    lda 25
    sep #$20
.a8
    sta [1],y
    rep #$20
.a16
    jsr sound_heap
    lda 15
    asl a
    clc
    adc #160
    sta 25
    ldy #16
    lda [5],y
    and #$ff
    ldy 25
    sta [27],y
    lda 15
    tax
    lda #1
@mask:
    cpx #0
    beq @busy
    asl a
    dex
    bra @mask
@busy:
    ora [1]
    sta [1]
    ldy 17
    lda [1],y
    and #$7fff
    sta [1],y
    lda #0
    clc
    rts
@range:
    lda #$0811
    sec
    rts
sound_check_buffer:
    ldy #8
    lda [5],y
    and #$ff00
    sta 21
    ldy #10
    lda [5],y
    and #7
    sta 25
    tax
    lda #1
@pages:
    cpx #0
    beq @buffer
    asl a
    dex
    bra @pages
@buffer:
    xba
    sta 31
    dec a
    eor #$ffff
    and 21
    sta 21                    ; DOC tables align to their configured size.
    lda 31
    asl a
    bcc @end
    lda 21
    bne @range
    bra @valid
@end:
    clc
    adc 21
    bcc @valid
    cmp #0
    bne @range
@valid:
    lda #0
    clc
    rts
@range:
    lda #$0811
    sec
    rts
sound_fill:
    lda 17
    clc
    adc #6
    tay
    lda [1],y
    sta 9
    iny
    iny
    lda [1],y
    sta 11
    iny
    iny
    lda [1],y
    sta 13
    iny
    iny
    lda [1],y
    sta 21
    iny
    iny
    lda [1],y
    and #7
    tax
    sta 25
    lda #1
@buffer_pages:
    cpx #0
    beq @buffer_ready
    asl a
    dex
    bra @buffer_pages
@buffer_ready:
    sta 19
    xba
    sta 31
    lda 13
    beq @page_count
    cmp 19
    bcs @page_count
    sta 19
@page_count:
    lda 19
    xba
    sta 23
    sep #$20
.a8
    lda f:$e0c03c
    and #$0f
    ora #$60
    sta f:$e0c03c
    rep #$20
.a16
    lda 21
    sta f:$e0c03e
    sep #$20
.a8
    ldy #0
@sample:
    lda [9],y
    sta f:$e0c03d
    iny
    cpy 23
    bcc @sample
    cpy 31
    beq @full
    lda #0
    sta f:$e0c03d              ; Stop at a partial final DOC buffer.
@full:
    rep #$20
.a16
    lda 9
    clc
    adc 23
    sta 9
    lda 11
    adc #0
    sta 11
    lda 17
    clc
    adc #6
    tay
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
    iny
    iny
    lda 13
    sec
    sbc 19
    sta 13
    sta [1],y
    lda 17
    clc
    adc #15
    tay
    sep #$20
.a8
    lda #1
    sta [1],y
    rep #$20
.a16
    lda 13
    bne @program
    ldy #12
    lda [5],y
    sta 25
    iny
    iny
    lda [5],y
    and #$ff
    ora 25
    bne @program
    ldy 17
    lda [1],y
    ora #$8000
    sta [1],y
@program:
    ldy #6
    lda [5],y
    sta 25
    lda 15
    asl a
    tax
    lda 25
    jsr sound_doc_write
    txa
    clc
    adc #$20
    tax
    lda 25
    xba
    jsr sound_doc_write
    lda 15
    asl a
    clc
    adc #$80
    tax
    lda 21
    xba
    jsr sound_doc_write
    lda 17
    clc
    adc #14
    tay
    lda [1],y
    and #7
    sta 25
    asl a
    asl a
    asl a
    ora 25
    sta 25
    lda 15
    asl a
    clc
    adc #$c0
    tax
    lda 25
    jsr sound_doc_write
    jsr sound_heap
    lda 15
    asl a
    clc
    adc #160
    tay
    lda [27],y
    sta 25
    lda 15
    asl a
    clc
    adc #$40
    tax
    lda 25
    jsr sound_doc_write
    ldy 17
    lda [1],y
    and #$0f
    asl a
    asl a
    asl a
    asl a
    ora #$0a                  ; One-shot PCM with an end-of-buffer interrupt.
    sta 25
    lda 15
    asl a
    clc
    adc #$a0
    tax
    lda 25
    jsr sound_doc_write
    rts
sound_stop:
    lda 43,s
    and #$7fff
    sta 13
    lda 1
    beq :+
    lda 13
    eor #$ffff
    and [1]
    sta [1]
:
    stz 15
@next:
    lsr 13
    bcc @skip
    lda 15
    asl a
    clc
    adc #$a0
    tax
    lda #1
    jsr sound_doc_write
    inx
    lda #1
    jsr sound_doc_write
    lda 1
    beq @skip
    jsr sound_record
    ldy 17
    lda #0
    sta [1],y
    lda 17
    clc
    adc #14
    tay
    lda #0
    sta [1],y
@skip:
    inc 15
    lda 15
    cmp #15
    bcc @next
    lda #0
    event_finish 2
sound_all_status:
    lda 1
    beq :+
    lda [1]
:
    sta 43,s
    jmp sound_ok
sound_generator_status:
    jsr sound_query_record
    bcs @error
    ldy 17
    lda [1],y
    sta 45,s
    lda #0
@error:
    event_finish 2
sound_done_status:
    jsr sound_query_record
    bcs @error
    lda 17
    clc
    adc #15
    tay
    lda [1],y
    and #1
    beq @done
    lda #0
    bra @result
@done:
    lda #$ffff
@result:
    sta 45,s
    lda #0
@error:
    event_finish 2
sound_query_record:
    lda 45,s                     ; JSR adds two bytes to the public argument.
    cmp #15
    bcs @bad
    sta 15
    lda 1
    beq @inactive
    jsr sound_record
    clc
    rts
@bad:
    lda #$0813
    sec
    rts
@inactive:
    lda #$0812
    sec
    rts
sound_master_vector:
    lda 43,s
    sta f:$e1002d
    lda 45,s
    sep #$20
.a8
    sta f:$e1002f
    lda #$5c
    sta f:$e1002c
    rep #$20
.a16
    lda #0
    event_finish 4
sound_user_vector:
    lda 1
    beq @inactive
    ldy #6
    lda [1],y
    sta 47,s
    lda 43,s
    sta [1],y
    iny
    iny
    lda [1],y
    sta 49,s
    lda 45,s
    sta [1],y
    lda #0
    event_finish 4
@inactive:
    lda #$0812
    event_finish 4
; The public interrupt manager calls clients in native 8-bit mode. The
; ordinary event frame in the body protects X/Y/D and owns all refill scratch.
sound_irq:
    php
    rep #$30
    jsl $fe0000+sound_irq_body
    bcs @unclaimed
    plp
    clc
    rtl
@unclaimed:
    plp
    sec
    rtl
sound_irq_body:
    event_enter
    lda f:$e103c8
    sta 5
    lda f:$e103ca
    sta 7
    ora 5
    jeq @unclaimed
    ldy #32
    lda [5],y
    sta 1
    iny
    iny
    lda [5],y
    sta 3
    ora 1
    jeq @unclaimed
    lda 3
    jne @unclaimed
    ldy #10
    lda [1],y
    cmp #$a55a
    jne @unclaimed
    ldx #$e0
    jsr sound_doc_read
    bit #$80
    jne @unclaimed
    lsr a
    cmp #30
    jcs @claimed
    sta 25
    lsr a
    sta 15
    jsr sound_record
    lda 17
    clc
    adc #15
    tay
    lda [1],y
    and #1
    jeq @claimed
    ; An old queued IRQ must not advance a replacement sound still playing.
    lda 25
    clc
    adc #$a0
    tax
    jsr sound_doc_read
    bit #1
    jeq @claimed
    lda 17
    clc
    adc #2
    tay
    lda [1],y
    sta 5
    iny
    iny
    lda [1],y
    sta 7
    lda 17
    clc
    adc #10
    tay
    lda [1],y
    bne @fill
    lda 17
    clc
    adc #15
    tay
    lda [1],y
    bit #2
    bne @fill
    ldy #12
    lda [5],y
    sta 9
    iny
    iny
    lda [5],y
    and #$ff
    sta 11
    ora 9
    beq @done
    lda 9
    sta 5
    lda 11
    sta 7
    lda 17
    clc
    adc #2
    tay
    lda 5
    sta [1],y
    iny
    iny
    lda 7
    sta [1],y
    jsr sound_load_wave
    bcs @done
@fill:
    jsr sound_fill
    bra @claimed
@done:
    lda 17
    clc
    adc #15
    tay
    sep #$20
.a8
    lda #0
    sta [1],y
    rep #$20
.a16
@claimed:
    lda #0
    event_finish 0
@unclaimed:
    lda #1
    event_finish 0
sound_halt:
    sep #$20
.a8
    lda f:$e0c03c
    and #$0f
    ora #$20
    sta f:$e0c03c
    lda #$a0
    sta f:$e0c03e
    lda #0
    sta f:$e0c03f
    ldy #32
    lda #1
@oscillator:
    sta f:$e0c03d
    dey
    bne @oscillator
    rep #$20
.a16
    lda #$3e
    ldx #$e1
    jsr sound_doc_write
    rts
sound_doc_write:
    pha
    sep #$20
.a8
    lda f:$e0c03c
    and #$0f
    sta f:$e0c03c
    rep #$20
.a16
    txa
    sta f:$e0c03e
    pla
    sep #$20
.a8
    sta f:$e0c03d
    rep #$20
.a16
    rts
sound_doc_read:
    sep #$20
.a8
    lda f:$e0c03c
    and #$0f
    sta f:$e0c03c
    rep #$20
.a16
    txa
    sta f:$e0c03e
    sep #$20
.a8
    lda f:$e0c03d
    lda f:$e0c03d
    rep #$20
.a16
    and #$ff
    rts
.segment "ROM_SOUND_TABLE"
sound_table_template:
    .dword $fe0000+sound_ll_read_register,$fe0000+sound_ll_write_register
    .dword $fe0000+sound_ll_read_ram,$fe0000+sound_ll_write_ram
    .dword $fe0000+sound_ll_read_next,$fe0000+sound_ll_write_next
    .dword 0,0,0,$fe0000+sound_ll_disable_increment
.segment "ROM_SOUND"
; Low-level entries retain the caller's A high byte and M/X state. Read
; entries replace only AL; X supplies the address and is retained unchanged.
sound_ll_read_register:
    php
    rep #$20
    pha
    sep #$20
.a8
    lda #$20
    bra sound_ll_read
.a16
sound_ll_read_ram:
    php
    rep #$20
    pha
    sep #$20
.a8
    lda #$60
sound_ll_read:
    sta 1,s                      ; Temporary access-mode flags in saved AL.
    lda f:$e0c03c
    and #$0f
    ora 1,s
    sta f:$e0c03c
    rep #$20
.a16
    txa
    sta f:$e0c03e
    sep #$20
.a8
    lda f:$e0c03d
    lda f:$e0c03d
    sta 1,s
    rep #$20
.a16
    pla
    plp
    rtl
sound_ll_write_register:
    php
    rep #$20
    pha
    sep #$20
.a8
    lda #$20
    bra sound_ll_write
.a16
sound_ll_write_ram:
    php
    rep #$20
    pha
    sep #$20
.a8
    lda #$60
sound_ll_write:
    pha
    lda f:$e0c03c
    and #$0f
    ora 1,s
    sta f:$e0c03c
    pla
    rep #$20
.a16
    txa
    sta f:$e0c03e
    sep #$20
.a8
    lda 1,s
    sta f:$e0c03d
    rep #$20
.a16
    pla
    plp
    rtl
sound_ll_read_next:
    php
    rep #$20
    pha
    sep #$20
.a8
    lda f:$e0c03d
    sta 1,s
    rep #$20
.a16
    pla
    plp
    rtl
sound_ll_write_next:
    sta f:$e0c03d
    rtl
sound_ll_disable_increment:
    php
    pha
    lda f:$e0c03c
    and #$df
    sta f:$e0c03c
    pla
    plp
    rtl
.a16

; Frequent completion polling has a leaf path, but still resolves the active
; public TPT/FPT and WAP on every call. Any replacement keeps generic dispatch.
.export sound_poll_dispatch
.import tool_dispatch_general
.segment "ROM_SOUND_QUERY"
.a16
.i16
sound_poll_dispatch:
    php
    sei
    cld
    phd
    phx
    phy
    phb
    tsc
    sec
    sbc #6
    tcs
    tcd
    lda f:$e103c0
    sta 1
    lda f:$e103c2
    sta 3
    ora 1
    jeq poll_fallback
    lda [1]
    cmp #9
    jcc poll_fallback
    ldy #32
    lda [1],y
    tax
    iny
    iny
    lda [1],y
    sta 3
    stx 1
    ora 1
    jeq poll_fallback
    lda [1]
    cmp #21
    jcc poll_fallback
    ldy #80
    lda [1],y
    cmp #.loword(sound_service-1)
    jne poll_fallback
    iny
    iny
    lda [1],y
    cmp #$ff
    jne poll_fallback
    lda #$1408
    sta f:$e1102c
    lda f:$e103c8
    sta 1
    lda f:$e103ca
    sta 3
    ora 1
    beq @inactive_wap
    ldy #32
    lda [1],y
    tax
    iny
    iny
    lda [1],y
    sta 8,s                  ; Generic dispatch returns the WAP high word in Y.
    txa
    bra @wap
@inactive_wap:
    lda #0
    sta 8,s
@wap:
    sta 1
    stz 3                    ; Sound Tools' work area is a bank-zero page.
    lda 18,s
    cmp #15
    bcs @bad_generator
    pha
    lda 1
    beq @inactive
    pla
    asl a
    asl a
    asl a
    asl a
    clc
    adc #31
    tay
    lda [1],y
    and #1
    beq @done
    lda #0
    bra @result
@done:
    lda #$ffff
@result:
    sta 20,s
    lda #0
    bra @finish
@inactive:
    pla
    lda #$0812
    bra @finish
@bad_generator:
    lda #$0813
@finish:
    sta 5,s
    sep #$20
.a8
    lda 17,s
    sta 19,s
    rep #$20
.a16
    lda 15,s
    sta 17,s
    sep #$20
.a8
    lda 14,s
    and #$f6
    sta 16,s
    lda 7,s
    pha
    plb
    rep #$20
.a16
    lda 5,s
    beq :+
    sep #$20
.a8
    lda 16,s
    ora #1
    sta 16,s
    rep #$20
.a16
:
    lda 8,s
    tay
    lda 10,s
    tax
    lda 12,s
    tcd
    lda 5,s
    sta 14,s
    tsc
    clc
    adc #13
    tcs
    pla
    plp
    rtl
poll_fallback:
    tsc
    clc
    adc #6
    tcs
    plb
    ply
    plx
    pld
    plp
    jml $ff0000+tool_dispatch_general
