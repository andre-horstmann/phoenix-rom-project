; Region rows are XOR changes in horizontal coverage, terminated by $3fff.
; Sweep the two ordered Y streams; combine their current horizontal bitmaps.
; Inputs remain untouched until a complete temporary result is available.
.setcpu "65816"
.macpack longbranch
.import registry_validate
.import dec_busy_flag, rectangle_boolean, region_sweep_layout, region_uniform_byte, region_toggle_range
.export emit_word_long
.export rect_resolve
.export qd_region_boolean
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
qd_region_boolean:
    jml $ff0000+boolean_impl
.segment "ROM_QD_REGION_TAIL"
    jml $ff0000+boolean_rom_helper
.segment "ROM_QD_INTERSECTION_TAIL"
    jml $ff0000+boolean_rom_helper
.segment "EXT_TOOLBOX"
boolean_rom_helper:
    ; The RAM wrapper has a synthesized near return, helper RTL and saved D
    ; above the public two-return tool frame. Complete the operation here:
    ; its native-MM lock encoding and private ROM continuation do not apply
    ; to Phoenix's handles or to this independent region implementation.
    tdc
    tay
    lda 6,s
    tcd
    tsc
    clc
    adc #10
    tcs
    tya
    event_enter
    ; TS2 locked both sources for its own stream pointers. The public
    ; implementation resolves/captures them itself; release those temporary
    ; locks first so an aliased destination can grow and relocate. Waiting
    ; until afterwards makes the native DiffRgn return $0204 and retain the
    ; stale region used by Window Manager's exposed-background repaint.
    lda 51
    sta 5
    lda 53
    sta 7
    jsr unlock_source
    lda 47
    sta 5
    lda 49
    sta 7
    jsr unlock_source
    lda 53
    pha
    lda 51
    pha
    lda 49
    pha
    lda 47
    pha
    lda 45
    pha
    lda 43
    pha
    lda 1
    jsl $ff0000+qd_region_boolean
    sta 17
    jsl $ff0000+dec_busy_flag
    lda 17
    event_finish 12

unlock_source:
    ldy #4
    lda [5],y
    and #$7fff
    sta [5],y
    rts

.macro boolean_enter
    php
    sei
    cld
    phd
    phx
    phy
    pha
    tsc
    sec
    sbc #142
    tcs
    tcd
.endmacro
.macro boolean_finish
    sta 143
    sep #$20
.a8
    lda 154,s
    sta 166,s
    rep #$20
.a16
    lda 152,s
    sta 164,s
    sep #$20
.a8
    lda 151,s
    and #$fe
    sta 163,s
    rep #$20
.a16
    lda 143
    beq :+
    sep #$20
.a8
    lda 163,s
    ora #1
    sta 163,s
    rep #$20
.a16
:
    lda 145,s
    tay
    lda 147,s
    tax
    lda 149,s
    tcd
    lda 143,s
    sta 161,s
    tsc
    clc
    adc #160
    tcs
    pla
    plp
    rtl
.endmacro
boolean_impl:
    boolean_enter
    lda 143
    sta 125
    lda 147
    xba
    and #$ff
    sec
    sbc #$71
    sta 57                      ; 0 intersection, 1 union, 2 difference, 3 xor.
    stz 21
    stz 23
    stz 29
    stz 31
    stz 133
    stz 139
    lda 155,s
    sta 9
    lda 157,s
    sta 11
    lda 159,s
    sta 5
    lda 161,s
    sta 7
    lda 163,s
    sta 1
    lda 165,s
    sta 3
    lda 125
    jeq inactive
    ; Keep the established intersection/strip handling for unbounded ports.
    lda 57
    beq @intersect
    cmp #2
    bne @rect_pair
@intersect:
    jsl $ff0000+rectangle_intersection
    lda 115
    bne @rect_done
@rect_pair:
    ; Other bounded rectangle pairs need no bitmap/output allocations.
    jsl $ff0000+rectangle_boolean
@rect_done:
    lda 115
    beq general_sweep
    lda 119
    jmp boolean_done
general_sweep:
    jsl $fe0000+region_sweep_layout
    bcc heap_sweep
    tsc
    sec
    sbc 135
    tcs
    inc a
    sta 25
    stz 27
    lda 127
    asl a
    asl a
    clc
    adc 25
    sta 33
    stz 35
    jmp clear_sweep
heap_sweep:
    stz 133
    stz 139
    lda #4096
    sta 127
    stz 129
    lda #12288
    sta 131
    jsl $ff0000+output_capacity
    jcs boolean_done
    sta 55
    sta 137
    ; Locked bank-local temporaries cannot be moved by destination resizing.
    lda #16384
    jsr allocate_temp
    jcs boolean_done
    stx 21
    sty 23
    lda 55
    jsr allocate_temp
    jcs boolean_done
    stx 29
    sty 31
    lda [21]
    sta 25
    ldy #2
    lda [21],y
    sta 27
    lda [29]
    sta 33
    lda [29],y
    sta 35
clear_sweep:
    lda 127
    asl a
    asl a
    sec
    sbc #2
    tay
    lda #0
@clear:
    sta [25],y
    dey
    dey
    bpl @clear
    ; The fourth bitmap quarter is private sweep metadata. Track the union
    ; of all parsed input edges, not declared bboxes: malformed streams must
    ; retain the same validation and cannot hide edges outside their bbox.
    ldy 131
    lda #4095
    sta [25],y
    iny
    iny
    lda #0
    sta [25],y
    lda 133
    jne sweep_ready
    ; Resolve the inputs after all allocations, since they may be movable.
    lda 1
    sta 101
    lda 3
    sta 103
    jsr resolve_region
    jcs boolean_done
    lda 101
    sta 13
    lda 103
    sta 15
    lda 107
    sta 45
    lda 111
    sta 41
    lda 113
    sta 121
    lda 5
    sta 101
    lda 7
    sta 103
    jsr resolve_region
    jcs boolean_done
    lda 101
    sta 17
    lda 103
    sta 19
    lda 107
    sta 47
    lda 111
    sta 43
    lda 113
    sta 123
sweep_ready:
    lda 137
    sta 119                     ; Bounded output capacity until final resize.
    lda #10
    sta 37
    sta 39
    sta 55
    stz 49
    stz 51
    stz 73                      ; Previous output has any pixels.
    stz 75                      ; Number of changed output rows.
    lda #$3fff
    sta 59
    sta 61
    lda #$c000
    sta 63
    sta 65
@row:
    ; Compare signed Y values using a biased unsigned comparison.
    lda 41
    eor #$8000
    sta 117
    lda 43
    eor #$8000
    cmp 117
    bcs @take_a
    lda 43
    bra @chosen
@take_a:
    lda 41
@chosen:
    cmp #$3fff
    jeq complete_region
    sta 53
    cmp 41
    bne @check_b
    lda 13
    sta 101
    lda 15
    sta 103
    lda 37
    sta 105
    lda 45
    sta 107
    lda 49
    sta 109
    lda 121
    sta 113
    stz 115
    jsr apply_row
    jcs boolean_done
    lda 105
    sta 37
    lda 109
    sta 49
    lda 111
    sta 41
@check_b:
    lda 53
    cmp 43
    bne @combine
    lda 17
    sta 101
    lda 19
    sta 103
    lda 39
    sta 105
    lda 47
    sta 107
    lda 51
    sta 109
    lda 123
    sta 113
    lda 127
    sta 115
    jsr apply_row
    jcs boolean_done
    lda 105
    sta 39
    lda 109
    sta 51
    lda 111
    sta 43
@combine:
    lda 73
    beq :+
    lda 53
    sta 63                      ; End of the previous nonempty vertical band.
:
    stz 73
    stz 67                      ; Previous delta pixel.
    stz 71                      ; Whether this output row has changes.
    lda 55
    sta 91
    lda 53
    jsr emit_word
    jcs boolean_done
    ldy 131
    lda [25],y
    sta 79                      ; First byte ever touched by either input.
    asl a
    asl a
    asl a
    clc
    adc #$c000
    sta 77                      ; Signed X coordinate of its first pixel.
@byte:
    lda 79
    sec
    sbc 129
    tay
    lda [25],y
    and #$ff
    sta 81
    tya
    clc
    adc 127
    tay
    lda [25],y
    and #$ff
    sta 83
    lda 57
    beq @sect
    cmp #1
    beq @union
    cmp #2
    beq @diff
    lda 81
    eor 83
    bra @result
@sect:
    lda 81
    and 83
    bra @result
@union:
    lda 81
    ora 83
    bra @result
@diff:
    lda 83
    eor #$ff
    and 81
@result:
    sta 85
    lda 79
    sec
    sbc 129
    clc
    adc 127
    clc
    adc 127
    tay
    lda [25],y
    eor 85
    and #$ff
    sta 87
    sep #$20
.a8
    lda 85
    sta [25],y
    rep #$20
.a16
    jsl $fe0000+region_uniform_byte
    bcc @mixed_byte
    cmp #0
    jne boolean_done
    jmp @next_byte
@mixed_byte:
    lda #$80
    sta 89
@bit:
    lda 85
    and 89
    beq @delta
    lda #1
    sta 73
    lda 59
    cmp #$3fff
    bne :+
    lda 53
    sta 59
:
    lda 77
    eor #$8000
    sta 117
    lda 61
    eor #$8000
    cmp 117
    bcc :+
    lda 77
    sta 61
:
    lda 65
    eor #$8000
    cmp 117
    bcc :+
    beq :+
    bra @delta
:
    lda 77
    inc a
    sta 65
@delta:
    lda #0
    sta 69
    lda 87
    and 89
    beq :+
    inc 69
:
    lda 69
    cmp 67
    beq @next_bit
    sta 67
    lda 77
    bmi :+
    cmp #$3fff
    jcs bad_region
:
    jsr emit_word
    jcs boolean_done
    lda #1
    sta 71
@next_bit:
    inc 77
    lsr 89
    bne @bit
@next_byte:
    inc 79
    lda 79
    ldy 131
    iny
    iny
    cmp [25],y
    jcc @byte
    jeq @byte
    lda 67
    jne bad_region              ; Coverage must end before the reserved sentinel.
    lda 71
    beq @unchanged
    lda #$3fff
    jsr emit_word
    jcs boolean_done
    inc 75
    jmp @row
@unchanged:
    lda 91
    sta 55
    jmp @row
complete_region:
    lda 59
    cmp #$3fff
    bne @nonempty
    lda #10
    sta 55
    stz 59
    stz 61
    stz 63
    stz 65
    bra @header
@nonempty:
    lda #$3fff
    jsr emit_word
    jcs boolean_done
    ; Two identical boundary pairs describe a rectangle; use its short form.
    lda 55
    cmp #28
    bne @header
    lda 75
    cmp #2
    bne @header
    ldy #12
    lda [33],y
    ldy #20
    cmp [33],y
    bne @header
    ldy #14
    lda [33],y
    ldy #22
    cmp [33],y
    bne @header
    lda #10
    sta 55
@header:
    lda 55
    sta [33]
    ldy #2
@bounds:
    tyx
    lda 57,x
    sta [33],y
    iny
    iny
    cpy #10
    bcc @bounds
    lda 55
    jsl $fe0000+region_size_matches
    bcs @resized
    pea 0
    lda 55
    pha
    lda 11
    pha
    lda 9
    pha
    ldx #$1902
    jsl $e10000
    jcs boolean_done
@resized:
    lda [9]
    sta 101
    ldy #2
    lda [9],y
    sta 103
    lda 35
    pha
    lda 33
    pha
    lda 103
    pha
    lda 101
    pha
    pea 0
    lda 55
    pha
    ldx #$2b02
    jsl $e10000
boolean_done:
    sta 119
    lda 133
    beq @heap_cleanup
    tsc
    clc
    adc 135
    tcs
    stz 133
    lda 139
    jne heap_sweep              ; No output was published on stack overflow.
@heap_cleanup:
    lda 29
    ora 31
    beq :+
    lda 31
    pha
    lda 29
    pha
    ldx #$1002
    jsl $e10000
:
    lda 21
    ora 23
    beq :+
    lda 23
    pha
    lda 21
    pha
    ldx #$1002
    jsl $e10000
:
    lda 119
    boolean_finish
inactive:
    lda #$0403
    jmp boolean_done
bad_region:
    lda #$0432
    jmp boolean_done

allocate_temp:
    pea 0
    pea 0
    pea 0
    pha
    lda 125
    sta 101
    stz 103
    ldy #$0a
    lda [101],y
    pha
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    sta 119
    pla
    tax
    pla
    tay
    lda 119
    cmp #1
    rts

; Input master101/103. Output pointer101/103, type107, nextY111, extent113.
 .segment "ROM_REGION_RESOLVE"
resolve_region:
    ; Registered Phoenix masters expose the public ROM-01 size prefix.
    ; Foreign masters retain public MM dispatch rather than guessed metadata.
    ldx #101
    jsl $ff0000+registry_validate
    bcs @public_size
    ldy #8
    lda [101],y
    sta 117
    iny
    iny
    lda [101],y
    sta 113
    ora 117
    jeq @invalid
    bra @size_ready
@public_size:
    pea 0
    pea 0
    lda 103
    pha
    lda 101
    pha
    ldx #$1802
    jsl $e10000
    sta 119
    pla
    sta 117
    pla
    sta 113
    lda 119
    jne @return
@size_ready:
    lda [101]
    pha
    ldy #2
    lda [101],y
    sta 103
    pla
    sta 101
    ora 103
    jeq @invalid
    lda [101]
    cmp #10
    jcc @invalid
    bit #1
    jne @invalid
    ldx 113
    bne :+
    cmp 117
    jcs @size_equal
:
    sta 113
    bra @size_ok
@size_equal:
    jne @invalid
    sta 113
@size_ok:
    lda #0
    sta 107
    lda #$3fff
    sta 111
    ldy #2
    lda [101],y
    sta 95
    ldy #6
    lda [101],y
    sec
    sbc 95
    bvc :+
    eor #$8000
:
    jmi @success
    jeq @success
    ldy #4
    lda [101],y
    sta 95
    ldy #8
    lda [101],y
    sec
    sbc 95
    bvc :+
    eor #$8000
:
    jmi @success
    jeq @success
    inc 107
    lda 113
    cmp #10
    beq @rect
    inc 107
    ldy #10
    lda [101],y
    bra @next_y
@rect:
    ldy #2
    lda [101],y
@next_y:
    sta 111
@success:
    lda #0
@return:
    cmp #1
    rts
@invalid:
    lda #$0206
    sec
    rts

.segment "EXT_TOOLBOX"
; Toggle one input's current coverage at Y53; parse bounded, sorted pairs.
apply_row:
    lda 107
    cmp #1
    beq @rect
    lda 105
    clc
    adc #2
    sta 105
    lda #$c000
    sta 99                      ; Previous right edge.
@pair:
    jsr read_coord
    bcs @return
    cmp #$3fff
    beq @row_end
    sta 95
    jsr read_coord
    bcs @return
    sta 93
    jsr toggle_range
    bcs @return
    bra @pair
@row_end:
    jsr read_coord
    bcs @return
    sta 111
    cmp #$3fff
    beq @success
    sec
    sbc 53
    bmi @invalid
    beq @invalid
    ; Keep the cursor on the next Y, rather than its first X coordinate.
    dec 105
    dec 105
    bra @success
@rect:
    ldy #4
    lda [101],y
    sta 95
    ldy #8
    lda [101],y
    sta 93
    lda #$c000
    sta 99
    jsr toggle_range
    bcs @return
    lda 109
    bne @rect_end
    inc 109
    ldy #6
    lda [101],y
    sta 111
    bra @success
@rect_end:
    lda #$3fff
    sta 111
@success:
    lda #0
    clc
@return:
    rts
@invalid:
    lda #$0432
    sec
    rts
read_coord:
    lda 105
    cmp 113
    bcs @invalid
    tay
    lda [101],y
    inc 105
    inc 105
    clc
    rts
@invalid:
    lda #$0432
    sec
    rts
.segment "ROM_FAST_DRAW"
toggle_range:
    ; Biased coordinates provide signed ordering and a compact bit index.
    lda 95
    eor #$8000
    sta 117
    lda 99
    eor #$8000
    cmp 117
    bcc :+
    beq :+
    bra @invalid
:
    lda 93
    eor #$8000
    cmp 117
    bcc @invalid
    beq @invalid
    lda 93
    sta 99
    lda 95
    clc
    adc #$4000
    cmp #32767
    bcs @invalid
    sta 95
    lda 93
    clc
    adc #$4000
    cmp #32767
    bcs @invalid
    sta 93
    ; Include the byte containing the exclusive right edge so a transition
    ; back to zero is emitted even at an exact byte boundary.
    lsr a
    lsr a
    lsr a
    ldy 131
    iny
    iny
    cmp [25],y
    bcc :+
    sta [25],y
:
    lda 95
    lsr a
    lsr a
    lsr a
    ldy 131
    cmp [25],y
    bcs :+
    sta [25],y
:
    jsl $fe0000+region_toggle_range
    rts
@invalid:
    lda #$0432
    sec
    rts
.segment "EXT_TOOLBOX"
emit_word_long:
    jsr emit_word
    rtl
emit_word:
    ldy 55
    cpy 119
    bcs @full
    sta [33],y
    inc 55
    inc 55
    clc
    rts
@full:
    lda 133
    sta 139
    lda #$0433
    sec
    rts

.segment "ROM_QD_ACCEL"
; Inputs are validated and captured before resizing, including destination
; aliases. Carry/119 carry the normal error; 115 indicates a handled call.
rectangle_intersection:
    stz 115
    lda 1
    sta 101
    lda 3
    sta 103
    jsl $ff0000+rect_resolve
    jcs ri_error
    lda 113
    cmp #10
    jne ri_fallback
    lda 107
    sta 75
    ldy #2
@first:
    tyx
    lda [101],y
    sta 57,x
    sta 65,x
    iny
    iny
    cpy #10
    bcc @first
    lda 5
    sta 101
    lda 7
    sta 103
    jsl $ff0000+rect_resolve
    jcs ri_error
    lda 113
    cmp #10
    jne ri_fallback
    ldy #2
@second:
    tyx
    lda [101],y
    sta 117
    eor #$8000
    sta 95
    lda 57,x
    eor #$8000
    cpy #6
    bcc @lower
    cmp 95
    bcc @next
    bra @take
@lower:
    cmp 95
    bcs @next
@take:
    lda 117
    sta 57,x
@next:
    iny
    iny
    cpy #10
    bcc @second
    lda 59
    sec
    sbc 63
    bvc :+
    eor #$8000
:
    bpl @empty
    lda 61
    sec
    sbc 65
    bvc :+
    eor #$8000
:
    bmi @nonempty
@empty:
    lda 57
    cmp #2
    bne @zero
    lda 75
    beq @zero
    jsr ri_original
    jmp ri_store
@zero:
    stz 59
    stz 61
    stz 63
    stz 65
    jmp ri_store
@nonempty:
    lda 57
    cmp #2
    bne ri_store
    ; A minus a rectangle sharing three edges is one exposed strip.
    lda 59
    cmp 67
    bne @horizontal
    lda 63
    cmp 71
    bne @horizontal
    lda 61
    cmp 69
    bne @right
    lda 65
    cmp 73
    beq @zero
    sta 77
    jsr ri_original
    lda 77
    sta 61
    bra ri_store
@right:
    lda 65
    cmp 73
    jne ri_fallback
    lda 61
    sta 77
    jsr ri_original
    lda 77
    sta 65
    bra ri_store
@horizontal:
    lda 61
    cmp 69
    jne ri_fallback
    lda 65
    cmp 73
    jne ri_fallback
    lda 59
    cmp 67
    bne @bottom
    lda 63
    sta 77
    jsr ri_original
    lda 77
    sta 59
    bra ri_store
@bottom:
    lda 63
    cmp 71
    jne ri_fallback
    lda 59
    sta 77
    jsr ri_original
    lda 77
    sta 63
ri_store:
    lda #10
    jsl $fe0000+region_size_matches
    bcs @resized
    pea 0
    pea 10
    lda 11
    pha
    lda 9
    pha
    ldx #$1902
    jsl $e10000
    sta 119
    jcs ri_error
@resized:
    lda [9]
    sta 101
    ldy #2
    lda [9],y
    sta 103
    lda #10
    sta [101]
    ldy #2
@write:
    tyx
    lda 57,x
    sta [101],y
    iny
    iny
    cpy #10
    bcc @write
    stz 119
    jmp ri_error
ri_original:
    ldx #6
@restore:
    lda 67,x
    sta 59,x
    dex
    dex
    bpl @restore
    rts
ri_error:
    inc 115
ri_fallback:
    rtl
.segment "EXT_TOOLBOX"
rect_resolve:
    jsr resolve_region
    rtl

.segment "ROM_FAST_DRAW"
; Each short rectangle expands to at most 28 stream bytes. A conservative
; square of the summed input sizes bounds all pairs of Y/coverage changes;
; large inputs retain the maximal buffer. Two rectangles need at most 60.
output_capacity:
    lda 1
    sta 101
    lda 3
    sta 103
    jsl $ff0000+rect_resolve
    bcs oc_return
    lda 113
    sta 59
    cmp #28
    bcs :+
    lda #28
:
    sta 61
    lda 5
    sta 101
    lda 7
    sta 103
    jsl $ff0000+rect_resolve
    bcs oc_return
    lda 113
    cmp #10
    bne @sizes
    lda 59
    cmp #10
    bne @sizes
    lda #64
    clc
    rtl
@sizes:
    lda 113
    cmp #28
    bcs :+
    lda #28
:
    clc
    adc 61
    bcs @maximum
    cmp #256
    bcs @maximum
    sta 61
    tax
    lda #0
@multiply:
    clc
    adc 61
    dex
    bne @multiply
    inc a
    and #$fffe
    clc
    rtl
@maximum:
    lda #65534
    clc
oc_return:
    rtl

.segment "ROM_REGION_SIZE"
.export region_size_matches
; A=desired 16-bit region size, master9/11. Carry set only for a registered
; resident master already of that exact size. Other handles use normal MM
; resizing, preserving its errors and logical shrink/growth behavior.
region_size_matches:
    pha
    ldx #9
    jsl $ff0000+registry_validate
    bcs @no
    ldy #10
    lda [9],y
    bne @no
    ldy #8
    lda [9],y
    cmp 1,s
    bne @no
    lda [9]
    bne @yes
    ldy #2
    lda [9],y
    beq @no
@yes:
    pla
    sec
    rtl
@no:
    pla
    clc
    rtl

.export region_size_matches5
; Small event-frame callers keep their destination at 5/7. Preserve their
; source pointer at 9/11; PLA/STA retain the match result in Carry.
region_size_matches5:
    pha
    lda 9
    pha
    lda 11
    pha
    lda 5
    sta 9
    lda 7
    sta 11
    lda 5,s
    jsl $fe0000+region_size_matches
    pla
    sta 11
    pla
    sta 9
    pla
    rtl
