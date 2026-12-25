.setcpu "65816"
.macpack longbranch
.export test_bram_setup
.import failed
.segment "CODE"
.a16
.i16
.macro call selector
    ldx #selector
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro

test_bram_setup:
    tsc
    sta bram_stack
    ; Save the RTC image; other service fixtures expect all bytes unchanged.
    pea 3
    pea $7000
    call $0a03
    good
    ldy #0
@seed:
    tyx
    lda settings,x
    and #$ff
    pha
    tya
    clc
    adc #$18
    tax
    pla
    jsr rtc_write
    iny
    cpy #$1e
    bcc @seed
    sep #$20
.a8
    lda #$80
    sta f:$e0c02d
    lda #4
    sta f:$e0c036
    lda #$61
    sta f:$e0c029
    lda #$60
    sta f:$e0c03c
    rep #$20
.a16
    lda #$240
    tcd
    sep #$20
.a8
    lda #3
    pha
    plb
    rep #$20
.a16
    lda #$abcd
    ldx #$1234
    ldy #$5678
    sep #$30
.a8
.i8
    sed
    cli
    clc
    jsl $e10094
    php
    rep #$30
.a16
.i16
    cmp #$abcd
    jne failed
    cpx #$34
    jne failed
    cpy #$78
    jne failed
    tdc
    cmp #$240
    jne failed
    sep #$20
.a8
    pla
    and #$3d
    cmp #$38
    jne failed
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    rep #$20
.a16
    sei
    cld
    lda #0
    tcd
    lda f:$e0c021
    and #$80
    jne failed
    lda f:$e0c022
    and #$ff
    cmp #$f0
    jne failed
    lda f:$e0c034
    and #15
    cmp #1
    jne failed
    lda f:$e0c029
    and #$e1
    cmp #$41
    jne failed
    lda f:$e0c02b
    and #$f8
    cmp #8
    jne failed
    lda f:$e0c036
    and #$9f
    cmp #$84
    jne failed
    lda f:$e0c02d
    and #$f6
    jne failed
    lda f:$e0c03c
    and #$7f
    cmp #$65
    jne failed
    ; Carry set must preserve a caller-selected slot configuration.
    sep #$20
.a8
    lda #$80
    sta f:$e0c02d
    rep #$20
.a16
    sec
    jsl $e10094
    lda f:$e0c02d
    and #$f6
    cmp #$80
    jne failed
    ; Hz and monochrome have independent register effects.
    lda #1
    ldx #$1d
    jsr rtc_write
    sec
    jsl $e10094
    lda f:$e0c029
    and #$20
    jne failed
    lda f:$e0c02b
    and #$18
    cmp #$18
    jne failed
    lda #1
    ldx #$18
    jsr rtc_write
    lda #0
    ldx #$1d
    jsr rtc_write
    sec
    jsl $e10094
    lda f:$e0c029
    and #$20
    cmp #$20
    jne failed
    lda f:$e0c02b
    and #$18
    cmp #8
    jne failed
    ; Verify preference-controlled ADB modes/config through the hardware.
    sep #$20
.a8
    lda #$0a
    sta f:$e0c026
    lda f:$e0c026
    and #$5c
    cmp #$10
    jne failed
    lda #$0b
    sta f:$e0c026
    lda f:$e0c026
    cmp #$32
    jne failed
    lda f:$e0c026
    jne failed
    lda f:$e0c026
    cmp #$23
    jne failed
    rep #$20
.a16
    ; A valid explicit slow preference survives setup. An invalid integrity
    ; word falls back to fast without rewriting the parameter image.
    pea 0
    pea $20
    call $0b03
    good
    sec
    jsl $e10094
    lda f:$e0c036
    and #$80
    jne failed
    pea 1
    pea $20
    call $0b03
    good
    sec
    jsl $e10094
    lda f:$e0c036
    and #$80
    cmp #$80
    jne failed
    pea 0
    pea $20
    call $0b03
    good
    pea 0
    pea $fe
    call $0c03
    good
    pla
    eor #1
    ldx #$fe
    jsr rtc_write
    sec
    jsl $e10094
    lda f:$e0c036
    and #$80
    cmp #$80
    jne failed
    pea 0
    pea $20
    call $0c03
    good
    pla
    jne failed
    lda f:$e102e0              ; System 6's cached ReadBParam source.
    and #$ff
    jne failed
    pea 2
    pea $34
    call $0b03
    good
    lda f:$e102f4
    and #$ff
    cmp #2
    jne failed
    ; Reload the initialized mirror from now-valid persistent settings.
    ; The first edit of an invalid battery has committed effective defaults,
    ; and later initialization must retain the explicit date choice.
    jsl $feb000
    lda f:$e102f4
    and #$ff
    cmp #2
    jne failed
    lda f:$e10312
    and #$ff
    cmp #$ff
    jne failed
    ; Version queries report the ROM 01 base, not a patched System-6 version.
    pea 0
    call $0404
    good
    pla
    cmp #$0200
    jne failed
    pea 0
    call $0401
    good
    pla
    cmp #$0200
    jne failed
    ldy #0
@restore:
    tyx
    lda f:$037000,x
    and #$ff
    jsr rtc_write
    iny
    cpy #256
    bcc @restore
    tsc
    cmp bram_stack
    jne failed
    jsr test_empty_handles
    rts

; Test-only RTC write primitive. A=value, X=reference; preserve Y and D/DB.
rtc_write:
    sta $d2
    stx $d0
    txa
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    ora #$38
    sta $d6
    sep #$20
.a8
    lda f:$e0c034
    and #15
    sta $d4
    sta f:$e0c034
    lda $d6
    sta f:$e0c033
    lda $d4
    ora #$a0
    sta f:$e0c034
    lda $d0
    and #$1f
    asl a
    asl a
    sta f:$e0c033
    lda $d4
    ora #$a0
    sta f:$e0c034
    lda $d2
    sta f:$e0c033
    lda $d4
    ora #$a0
    sta f:$e0c034
    lda $d4
    sta f:$e0c034
    rep #$20
.a16
    rts

test_empty_handles:
    call $0102
    good
    lda #80
    sta empty_left
    stz empty_previous
@empty:
    pea 0
    pea 0
    pea 0
    pea 0
    pea $4f01
    pea 0
    pea $32                 ; Deliberately irrelevant location, as in Tool.Setup.
    pea $32
    call $0902
    good
    pla
    sta $c0
    cmp empty_previous
    jeq failed
    sta empty_previous
    pla
    cmp #$e1
    jne failed
    sta $c2
    lda [$c0]
    jne failed
    ldy #2
    lda [$c0],y
    jne failed
    dec empty_left
    jne @empty
    sep #$20
.a8
    lda #1
    sta f:$e100cb
    rep #$20
.a16
    pea 0
    pea 0
    pea 0
    pea 0
    pea $4f01
    pea 0
    pea 0
    pea 0
    call $0902
    jcc failed
    cmp #$0201
    jne failed
    pla
    jne failed
    pla
    jne failed
    sep #$20
.a8
    lda #0
    sta f:$e100cb
    rep #$20
.a16
    pea $4f01
    call $1102
    good
    ; Disposed empty records can be reused and a bank-constrained one can grow.
    pea 0
    pea 0
    pea 0
    pea 0
    pea $3101
    pea $0009
    pea 4
    pea 0
    call $0902
    good
    pla
    cmp #$1100
    jne failed
    sta $c0
    pla
    sta $c2
    pea 0
    pea 16
    lda $c2
    pha
    lda $c0
    pha
    call $1902
    good
    ldy #2
    lda [$c0],y
    cmp #4
    jne failed
    call $0102
    good
    rts
settings:
.byte 0,0,15,0,1,0,5,5,0,0,0,0,0,0,0,0,7,0,0,1,4,2,0,0,0,0,0,0,0,0
bram_stack: .word 0
empty_left: .word 0
empty_previous: .word 0
