.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
start:
    clc
    xce
    rep #$30
    sei
    cld
    lda $0302
    cmp #3
    bcc :+
    sbc #3
:
    cmp #2
    beq @redirect
    cmp #1
    beq @custom
    pea $1234
    pea 0
    pea 0
    bra @call
@custom:
    pea $beef
    pea 0
    pea message
@call:
    lda $0302
    cmp #3
    bcc :+
    jsl native_stub
    bra failed
:
    ldx #$1503
    jsl $e10000
    bra failed
@redirect:
    pea 7
    pea 0
    pea replacement
    ldx #$1003
    jsl $e10000
    jcs failed
    pea $4567
    pea 0
    pea message
    bra @call
failed:
    sep #$20
.a8
    lda #$ff
    sta f:$000300
@bad:
    bra @bad
.a16
replacement:
    bcs failed
    lda 4,s
    cmp #message
    bne failed
    lda 6,s
    bne failed
    lda 8,s
    cmp #$4567
    bne failed
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@stopped:
    bra @stopped
message: .byte 19,"First line",13,"Second: "

.a16
.i16
native_stub:
    phk
    pea .loword(native_dispatch-1)
    jml $fe98ff
native_dispatch:
    jmp failed
