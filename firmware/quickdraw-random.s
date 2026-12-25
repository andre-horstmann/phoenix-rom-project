; QuickDraw's documented Park-Miller recurrence, independently implemented
; with bounded 31-bit modular additions. State is separate from writable ports.
.setcpu "65816"
.macpack longbranch
.export qd_random_gate
.include "event-frame.inc"
SEED = $e112cc                  ; OOM ends at 12C9; Text Tools start at 12D0.
.segment "ROM_QD_RANDOM_GATE"
.a16
.i16
qd_random_gate:
    jml $fe0000+random_impl
.segment "ROM_QD_RANDOM"
random_impl:
    event_enter
    lda 1
    jeq @inactive
    lda 35
    cmp #$8704
    jeq @seed
    lda f:SEED
    sta 13
    lda f:SEED+2
    and #$7fff
    sta 15
    ora 13
    bne :+
    inc 13
:
    ldx #13
    jsr reduce
    lda 13
    ora 15
    bne :+
    inc 13
:
    stz 9
    stz 11
    lda #16807
    sta 17
@bit:
    lsr 17
    bcc @shift
    lda 9
    clc
    adc 13
    sta 9
    lda 11
    adc 15
    sta 11
    ldx #9
    jsr reduce
@shift:
    lda 17
    beq @result
    asl 13
    rol 15
    ldx #13
    jsr reduce
    bra @bit
@result:
    lda 9
    sta f:SEED
    sta 43,s
    lda 11
    sta f:SEED+2
    lda #0
    event_finish 0
@seed:
    lda 43,s
    sta f:SEED
    lda 45,s
    sta f:SEED+2
    lda #0
    event_finish 4
@inactive:
    lda #$0403
    ldx 35
    cpx #$8704
    beq @seed_error
    event_finish 0
@seed_error:
    event_finish 4
; Reduce a 32-bit sum of two residues. 2^31 is congruent to 1 modulo M.
reduce:
    lda 2,x
    bpl @limit
    and #$7fff
    sta 2,x
    inc 0,x
    bne @limit
    inc 2,x
@limit:
    lda 2,x
    cmp #$7fff
    bne @done
    lda 0,x
    cmp #$ffff
    bne @done
    stz 0,x
    stz 2,x
@done:
    rts
