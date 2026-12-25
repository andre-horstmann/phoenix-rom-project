; Actual host motion and button edges, without GetNextEvent in the busy loops.
.setcpu "65816"
.macpack longbranch
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro phase n
    lda #n
    sta f:$000370
    sta f:$000360
    lda f:$000372
    clc
    adc #8
    sta deadline
.endmacro
.macro await_vbl
    .local waiting
    cli
waiting:
    lda f:$000372
    cmp deadline
    bcc waiting
    sei
.endmacro
start:
    clc
    xce
    rep #$30
    sei
    cld
    pea $7000
    pld
    tsc
    sta saved_s
    pea $6200
    pea $80
    pea 160
    pea $4501
    call $0204
    pea $6800
    pea 20
    pea 0
    pea 640
    pea 0
    pea 200
    pea $4501
    call $0206
    pea 0
    call $1504
    call $9104
    sep #$20
.a8
    lda #8
    sta f:$e0c041
    rep #$20
.a16
    phase 1
    await_vbl
    lda #100
    cmp f:$e11324
    jne failed
    lda #70
    cmp f:$e11326
    jne failed
    ; One white pixel immediately to the left of the black arrow tip.
    lda f:$e14bd8
    and #3
    cmp #3
    jne failed
    lda f:$e14bd9
    and #$c0
    jne failed
    lda #1
    sta wanted
    jsr event
    phase 2
    await_vbl
    lda #2
    sta wanted
    jsr event
    phase 3
@draw:
    pea 0
    pea small_rect
    call $5404
    lda f:$000372
    cmp deadline
    bcc @draw
    lda #150
    cmp f:$e11324
    jne failed
    lda #90
    cmp f:$e11326
    jne failed
    lda #1
    sta wanted
    jsr event
    phase 4
@draw_up:
    pea 0
    pea small_rect
    call $5404
    lda f:$000372
    cmp deadline
    bcc @draw_up
    lda #2
    sta wanted
    jsr event
    call $9004
    lda f:$e15865
    jne failed                 ; Previous cursor rows restore the black background.
    tsc
    cmp saved_s
    jne failed
    call $0306
    call $0304
    sep #$20
.a8
    lda #$a5
    sta f:$000300
@done: bra @done
.a16
event:
    pea 0
    lda wanted
    tax
    lda #1
@mask:
    asl a
    dex
    bne @mask
    pha
    pea 0
    pea record
    call $0a06
    pla
    jeq failed
    lda record
    cmp wanted
    jne failed
    rts
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$5a
    sta f:$000300
@halt: bra @halt
.a16
saved_s: .word 0
deadline: .word 0
wanted: .word 0
small_rect: .word 2,2,4,20
record: .res 16
