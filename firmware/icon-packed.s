; Normal/selected icons preserve partial component masks by byte.
.setcpu "65816"
.macpack longbranch
.export icon_packed_draw
.import clip_span, clip_span_validated, span_validate_clip, multiply32_long
.segment "ROM_ICON_PACKED"
.a16
.i16
icon_packed_draw:
    ; Only bank-contained ordinary fast-RAM sources and slow/main/aux
    ; destinations. Unproven aliases/oversized sources retain pixel drawing.
    lda 61
    cmp #2
    bcc @destination
    and #$fffe
    cmp #$e0
    jne ip_fallback
@destination:
    lda 45
    cmp #2
    jcc ip_fallback
    cmp #$80
    jcs ip_fallback
    lda 7
    cmp #2
    jcc ip_fallback
    cmp #$80
    jcs ip_fallback
    lda 31
    sec
    sbc 55
    ldx 39
    jsl $ff0000+multiply32_long
    lda 119
    jne ip_fallback
    lda 117
    clc
    adc #1                      ; The packed shifter may read one padding byte.
    jcs ip_fallback
    sta 107
    clc
    adc 43
    jcs ip_fallback
    lda 107
    clc
    adc 5
    jcs ip_fallback
    lda 37
    and #$00f8
    bne ip_fallback

    lda 49
    eor #6
    dec a
    sta 117
    lda 33
    sec
    sbc 25
    clc
    adc 117
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    cmp 39
    bcc :+
    jne ip_fallback
:
    lda 37
    and #7
    sta 81
    lda 35
    bmi @no_mapping
    lda 37
    and #$ff00
    beq @no_mapping
    cmp #$f000
    beq @no_mapping
    lda 37
    xba
    and #$0f
    jsr ip_repeat_nibble
    sta 19                      ; Foreground bits for zero source components.
    lda 37
    xba
    lsr a
    lsr a
    lsr a
    lsr a
    jsr ip_repeat_nibble
    sta 23                      ; Background bits for set source components.
    lda 81
    ora #$8000
    sta 81
@no_mapping:
    lda 49
    eor #6
    dec a
    sta 117
    lda 117
    sta 37
    lda 127
    bne @simple_clip
    jsl $ff0000+span_validate_clip
    lda #0
    rol a
    bra @clip_ready
@simple_clip:
    lda #1
@clip_ready:
    pha
    jmp ip_row
ip_fallback:
    clc
    rtl
ip_row:
    lda 29
    sta 57
ip_run:
    lda 33
    sta 35
    lda 127
    beq @complex_clip
    jsr ip_aligned_run
    jcc ip_byte
    jmp ip_next_run
@complex_clip:
    lda 1,s
    beq :+
    jsl $ff0000+clip_span_validated
    bra @span_ready
:
    jsl $ff0000+clip_span
@span_ready:
    lda 99
    eor #$8000
    sta 117
    lda 33
    eor #$8000
    cmp 117
    bcc :+
    lda 99
    sta 35
:
    lda 101
    bne ip_byte
    lda 35
    sta 57
    jmp ip_next_run
ip_byte:
    lda 57
    sec
    sbc 21
    pha
    and 37
    sta 67
    tax
    lda 57
    sec
    sbc 67
    sta 69
    clc
    adc 37
    inc a
    cmp 35
    bmi :+
    lda 35
:
    sta 3
    sec
    sbc 21
    and 37
    tay
    lda 49
    cmp #4
    beq @320
    lda f:$fe0000+ip_left640,x
    and #$ff
    sta 15
    tyx
    lda f:$fe0000+ip_right640,x
    bra @mask
@320:
    lda f:$fe0000+ip_left320,x
    and #$ff
    sta 15
    tyx
    lda f:$fe0000+ip_right320,x
@mask:
    and 15
    sta 15
    pla
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    sta 1
    lda 69
    sec
    sbc 25
    pha
    and 37
    asl a
    ldx 49
    cpx #2
    beq :+
    asl a
:
    sta 109
    pla
    cmp #$8000                  ; Signed floor division for a zero prefix.
    ror a
    ldx 49
    cpx #4
    beq :+
    cmp #$8000
    ror a
:
    tay
    cpy #$ffff
    beq @prefix_data
    lda [43],y
    xba
    bra @data_window
@prefix_data:
    lda [43]
    and #$ff
@data_window:
    sta 69
    lda 81
    bit #6
    beq @selection
    lda 81
    bit #2
    beq :+
    lda #$3333                ; Open icons use logical gray, independent of mode.
    sta 69
:
    lda 81
    bit #4
    beq @selection
    tya
    eor 55                    ; Offline pattern: FF0F / 0FFF, source-byte phase.
    and #1
    beq :+
    lda #$0fff
    bra @gray_ready
:
    lda #$ff0f
@gray_ready:
    and 69
    sta 69
@selection:
    lda 81
    bit #1
    beq @normal_data
    lda 69
    jsr ip_select_nibbles
    bra @phase_data
@normal_data:
    lda 69
@phase_data:
    sta 69
    lda 81
    bpl @unmapped
    lda 69
    and 23
    sta 107
    lda 69
    eor #$ffff
    and 19
    ora 107
    bra @mapped
@unmapped:
    lda 69
@mapped:
    ldx 109
    beq @data_ready
@data_shift:
    asl a
    dex
    bne @data_shift
@data_ready:
    xba
    and #$ff
    sta 69
    cpy #$ffff
    beq @prefix_mask
    lda [5],y
    xba
    bra @mask_window
@prefix_mask:
    lda [5]
    and #$ff
@mask_window:
    ldx 109
    beq @mask_ready
@mask_shift:
    asl a
    dex
    bne @mask_shift
@mask_ready:
    xba
    and 15
    sta 75
    beq ip_next_byte
    lda 69
    and 75
    sta 69
    ldy 1
    lda 75
    eor #$ffff
    and [59],y
    ora 69
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
ip_next_byte:
    lda 3
    sta 57
    cmp 35
    jmi ip_byte
ip_next_run:
    lda 57
    cmp 33
    jmi ip_run
    lda 59
    clc
    adc 17
    sta 59
    bcc :+
    inc 61
:
    lda 43
    clc
    adc 39
    sta 43
    bcc :+
    inc 45
:
    lda 5
    clc
    adc 39
    sta 5
    bcc :+
    inc 7
:
    inc 55
    lda 55
    cmp 31
    jmi ip_row
    pla
    lda #0
    sec
    rtl
ip_left640: .byte $ff,$3f,$0f,$03
ip_right640: .byte $ff,$c0,$f0,$fc
ip_left320: .byte $ff,$0f
ip_right320: .byte $ff,$f0
ip_selected:
    .repeat 256, value
        .byte ((value & $f0) = 0)*$f0 | ((value & $0f) = 0)*$0f
    .endrepeat
    .byte 0

ip_repeat_nibble:
    and #$0f
    sta 107
    asl a
    asl a
    asl a
    asl a
    ora 107
    sta 107
    xba
    ora 107
    rts
ip_select_nibbles:
    sta 107
    and #$ff
    tax
    lda f:$fe0000+ip_selected,x
    and #$ff
    pha
    lda 107
    xba
    and #$ff
    tax
    lda f:$fe0000+ip_selected,x
    and #$ff
    xba
    sta 107
    pla
    ora 107
    rts

; Whole-byte, phase-matched simple spans need no per-pixel window shifter.
; Keep gray and partial boundary spans in the existing byte renderer.
; Source bank/stride proofs above also cover these two-byte reads. Odd tails
; write one byte only. Word destinations must stay below the low-bank I/O window.
ip_aligned_run:
    lda 81
    bit #6
    jne @no
    lda 57
    sec
    sbc 21
    and 37
    jne @no
    lda 35
    sec
    sbc 57
    and 37
    jne @no
    lda 57
    sec
    sbc 25
    jvs @no
    jmi @no
    pha
    and 37
    beq :+
    pla
    jmp @no
:
    pla
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    sta 111                    ; Source byte offset.
    lda 35
    sec
    sbc 57
    lsr a
    ldx 49
    cpx #4
    beq :+
    lsr a
:
    sta 113                    ; Remaining destination bytes.
    cmp #2
    jcc @no
    lda 57
    sec
    sbc 21
    lsr a
    cpx #4
    beq :+
    lsr a
:
    sta 1                      ; Destination byte offset.
    ; RMW may also store an unchanged masked byte. Prove ordinary RAM first,
    ; including the existing odd-tail read's padding byte. I/O and bank-crossing
    ; rows retain the byte renderer rather than gaining additional writes.
    clc
    adc 59
    jcs @no
    clc
    adc 113
    jcs @no
    cmp #$c000
    jcs @no
@word:
    lda #$ffff
    ldx 113
    cpx #2
    bcs :+
    lda #$ff
:
    sta 119
    ldy 111
    lda [5],y
    and 119
    sta 75
    jeq @next
    lda [43],y
    sta 69
    lda 81
    bmi @mapped
    bit #1
    beq @data
    lda 69
    jsr ip_select_nibbles
    bra @data_ready
@mapped:
    lda 81
    bit #1
    beq :+
    lda 69
    jsr ip_select_nibbles
    sta 69
:
    lda 69
    and 23
    sta 71
    lda 69
    eor #$ffff
    and 19
    ora 71
    bra @data_ready
@data:
    lda 69
@data_ready:
    and 75
    sta 69
    ldy 1
    lda 75
    cmp #$ffff
    beq @full
    eor #$ffff
    and [59],y
    ora 69
    bra @store
@full:
    lda 69
@store:
    ldx 119
    cpx #$ff
    bne :+
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    bra @next
:
    sta [59],y
@next:
    lda 113
    cmp #3
    bcc @done
    dec a
    dec a
    sta 113
    inc 111
    inc 111
    inc 1
    inc 1
    jmp @word
@done:
    lda 35
    sta 57
    sec
    rts
@no:
    clc
    rts
