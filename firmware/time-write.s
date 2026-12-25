; Packed calendar input -> 32-bit 1904-epoch RTC seconds, modulo hardware width.
.setcpu "65816"
.macpack longbranch
.export write_time_hex
.include "event-frame.inc"
.segment "TOOLBOX"
.a16
.i16
write_time_hex:
    jml $fe0000+write_time_impl
.segment "ROM_TIME_WRITE"
write_time_impl:
    event_enter
    lda 43,s
    and #$ff
    sta 11                    ; Seconds.
    cmp #60
    jcs @done
    lda 43,s
    xba
    and #$ff
    sta 9                     ; Minutes.
    cmp #60
    jcs @done
    lda 45,s
    and #$ff
    sta 7                     ; Hour.
    cmp #24
    jcs @done
    lda 45,s
    xba
    and #$ff
    sta 1                     ; Year minus 1900.
    cmp #4
    jcc @done
    lda 47,s
    and #$ff
    sta 5                     ; Zero-based day.
    lda 47,s
    xba
    and #$ff
    sta 3                     ; Zero-based month.
    cmp #12
    jcs @done
    tax
    lda f:$fe0000+days_in_month,x
    and #$ff
    cpx #1
    bne @check_day
    sta 25
    lda 1
    and #3
    bne :+
    inc 25
:
    lda 25
@check_day:
    cmp 5
    jcc @done
    jeq @done
    stz 13
    stz 15
    ldx #4
@year:
    cpx 1
    beq @month
    txa
    and #3
    bne :+
    lda #366
    bra :++
:
    lda #365
:
    clc
    adc 13
    sta 13
    lda 15
    adc #0
    sta 15
    inx
    bra @year
@month:
    lda 3
    asl a
    tax
    lda f:$fe0000+month_start,x
    clc
    adc 5
    sta 17
    lda 3
    cmp #2
    bcc :+
    lda 1
    and #3
    bne :+
    inc 17
:
    lda 13
    clc
    adc 17
    sta 13
    lda 15
    adc #0
    sta 15
    lda #24
    jsr scale
    lda 13
    clc
    adc 7
    sta 13
    lda 15
    adc #0
    sta 15
    lda #60
    jsr scale
    lda 13
    clc
    adc 9
    sta 13
    lda 15
    adc #0
    sta 15
    lda #60
    jsr scale
    lda 13
    clc
    adc 11
    sta 13
    lda 15
    adc #0
    sta 15
    sep #$20
.a8
    lda f:$e0c034
    and #$0f
    sta 21
    sta f:$e0c034
    ldx #0
@write:
    lda f:$fe0000+clock_commands,x
    sta f:$e0c033
    lda 21
    ora #$a0
    sta f:$e0c034
    lda 13,x
    sta f:$e0c033
    lda 21
    ora #$a0
    sta f:$e0c034
    lda 21
    sta f:$e0c034
    inx
    cpx #4
    bne @write
    rep #$20
.a16
@done:
    ; The documented interface has no error result. Out-of-range input is
    ; ignored atomically rather than indexing outside calendar tables.
    lda #0
    event_finish 6
; Shift/add multiplication modulo 2^32; A is a small unsigned multiplier.
scale:
    sta 23
    lda 13
    sta 17
    lda 15
    sta 19
    stz 13
    stz 15
@bit:
    lsr 23
    bcc @shift
    lda 13
    clc
    adc 17
    sta 13
    lda 15
    adc 19
    sta 15
@shift:
    asl 17
    rol 19
    lda 23
    bne @bit
    rts
clock_commands: .byte 1,5,9,13
days_in_month: .byte 31,28,31,30,31,30,31,31,30,31,30,31
month_start: .word 0,31,59,90,120,151,181,212,243,273,304,334
