; Select a word compositor once per glyph instead of branching per row.
.setcpu "65816"
.export tw_blend
.segment "ROM_TEXT_BLEND"
.a16
.i16
; A=expanded ink, X=coverage, Y=destination byte. Prepared selector37,
; foreground/XOR107, background109. Only bitmap bytes within coverage write.
tw_blend:
    stx 119
    ldx 37
    jmp (blenders,x)
blenders:
    .addr opaque,opaque_inverse,foreground,foreground_inverse
    .addr black,white,black_inverse,white_inverse
opaque:
    and 107
    eor 109
    bra opaque_store
opaque_inverse:
    and 107
    eor 109
    eor #$ffff
opaque_store:
    ldx 119
    cpx #$ffff
    beq word
    and 119
    sta 71
    lda 119
    eor #$ffff
    and [59],y
    ora 71
    bra store
foreground_inverse:
    eor #$ffff
foreground:
    and 119
    beq done
    sta 69
    lda [59],y
    sta 71
    eor 107
    and 69
    eor 71
    bra store
black_inverse:
    eor #$ffff
black:
    and 119
    beq done
    eor #$ffff
    and [59],y
    bra store
white_inverse:
    eor #$ffff
white:
    and 119
    beq done
    ora [59],y
store:
    ldx 119
    cpx #$100
    bcs word
    sep #$20
.a8
    sta [59],y
    rep #$20
.a16
    rts
word:
    sta [59],y
done:
    rts
