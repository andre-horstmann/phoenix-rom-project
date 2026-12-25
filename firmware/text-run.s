; Reuse one private glyph frame only within a fully guarded Phoenix string.
.setcpu "65816"
.macpack longbranch
.export text_run_next,text_run_clip,text_run_metrics,text_run_cache_metrics,text_run_cursor
.import char_begin,draw_char_return,prepare_simple_clip,text_clip_proof,cursor_draw_current
.include "graphics-frame.inc"
.include "tool-context.inc"
.segment "ROM_TEXT_RUN"
.a16
.i16
text_run_next:
    ldx 133                    ; Paused DrawString event frame, still in bank zero.
    lda 139
    cmp #$20
    bne @advance
    ldy #$84
    lda [9],y
    clc
    adc f:$000017,x
    sta f:$000017,x
    bcc @advance
    ldy #$42
    lda [9],y
    inc a
    sta [9],y
@advance:
    lda f:$000005,x
    inc a
    sta f:$000005,x
    bne :+
    lda f:$000007,x
    inc a
    sta f:$000007,x
:
    lda f:$000009,x
    dec a
    sta f:$000009,x
    beq @done
    lda f:$000005,x
    sta 1
    lda f:$000007,x
    sta 3
    lda [1]
    and #$ff
    sta 139
    sta f:$000011,x
    lda f:$00000d,x
    cmp #$a604
    bne @next
    lda 139
    beq @done
@next:
    lda #1
    sta 51
    lda #$a404
    sta f:TOOL_LAST_SELECTOR
    jml $ff0000+char_begin
@done:
    stz 127
    jml $ff0000+draw_char_return

; Cache the effective rectangular clip, independent of this glyph's bounds.
; Complex regions keep per-character validation. All extra words belong to
; this DrawString stack call; no mutable GrafPort/font data is cached globally.
text_run_clip:
    lda 149
    jne @done
    dec 149
    lda 127
    jeq @done
    jsl $fe0000+text_clip_proof
    jcc @done
    lda 27
    pha
    lda 29
    pha
    lda 31
    pha
    lda 33
    pha
    ldy #16
    lda [9],y
    sta 27
    iny
    iny
    lda [9],y
    sta 29
    iny
    iny
    lda [9],y
    sta 31
    iny
    iny
    lda [9],y
    sta 33
    clip_edge 8,27,1
    clip_edge 10,29,1
    clip_edge 12,31,0
    clip_edge 14,33,0
    jsl $ff0000+prepare_simple_clip
    lda 27
    sta 141
    lda 29
    sta 143
    lda 31
    sta 145
    lda 33
    sta 147
    lda #1
    sta 149
    pla
    sta 33
    pla
    sta 31
    pla
    sta 29
    pla
    sta 27
@done:
    rtl

; Bank zero and ordinary RAM are disjoint from the canonical E1 SHR image.
; The auxiliary bank and all unusual mappings keep live per-glyph clipping.
tr_metadata_bank:
    cmp #0
    beq @yes
    cmp #2
    bcc @no
    cmp #$80
    bcs @no
@yes:
    sec
    rts
@no:
    clc
    rts

text_run_cache_metrics:
    lda 37
    cmp #$ff                   ; Authored ROM font data itself is immutable.
    bne @done
    ldy #$76
    lda [9],y
    cmp #$ff
    beq @safe
    jsr tr_metadata_bank
    bcc @done
@safe:
    lda 35
    sta 151
    lda 37
    sta 153
    lda 95
    clc
    adc 5                      ; Location array + count = offset/width table.
    sta 161
    lda 97
    adc #0
    sta 163
    lda 1
    sta 165
    lda 3
    sta 167
    lda 27
    sta 197
    lda 31
    sta 199
    lda #1
    sta 177
@done:
    rtl

; All other static text fields survive the row renderers. Restore only the
; pointer/index scratch that the packed sampler reuses, plus the unclipped Y.
text_run_metrics:
    lda 149
    cmp #1
    bne @no
    lda 177
    cmp #1
    bne @no
    lda 151
    sta 35
    lda 153
    sta 37
    lda 161
    sta 95
    lda 163
    sta 97
    lda 165
    sta 1
    lda 167
    sta 3
    lda 197
    sta 27
    lda 199
    sta 31
    ldy #$42
    lda [9],y
    sta 51
    sec
    rtl
@no:
    clc
    rtl

; The canonical string guard already proved its active QD work page. Keep
; polling pending ADB input at each glyph; an unchanged/hidden cursor needs
; no second work-table lookup or private 64-byte rendering frame.
text_run_cursor:
    ldx 131
    cpx #$ffff
    bne @ordinary
    sep #$20
.a8
    lda f:$e0c027
    and #$80
    rep #$20
.a16
    bne @ordinary
    ldx 125
    lda f:$e11310
    beq @hidden
    txa
    cmp f:$e11328
    bne @ordinary
    lda f:$e11324
    cmp f:$e11010
    bne @ordinary
    lda f:$e11326
    cmp f:$e11012
    bne @ordinary
    lda f:$000100,x
    bne @ordinary
    lda f:$e11312
    bne @ordinary
    bra @done
@hidden:
    lda f:$000100,x
    bne @done
    lda f:$e11312
    beq @ordinary
@done:
    lda #0
    clc
    rtl
@ordinary:
    jml $ff0000+cursor_draw_current
