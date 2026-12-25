.setcpu "65816"
.macpack longbranch
.export test_firmware_environment
.import failed
.segment "CODE"
.a16
.i16
.macro trial state, speed, width
    ; Establish guard bytes, then disable LC writes before calling the entry.
    sep #$20
.a8
    lda f:$e0c083
    lda f:$e0c083
    lda #$a5
    sta f:$e1da49
    lda #$5a
    sta f:$e1da4c
    lda #0
    sta f:$e1effe
    lda f:$e0c082
    lda #state
    sta f:$e0c068
    lda #speed
    sta f:$e0c036
    lda #3
    pha
    plb
    rep #$30
.a16
.i16
    tsc
    sta f:env_stack
    lda #$90
    tcd
    ldx #$1234
    ldy #$5678
    lda #$77
    .if width = 8
        sep #$30
.a8
.i8
    .endif
    sed
    sec
    jsl $ff1c06
    sta f:env_result
    php
    sep #$20
.a8
    pla
    sta f:env_status
    rep #$30
.a16
.i16
    .if width = 8
        cpx #$34
        jne failed
        cpy #$78
        jne failed
    .else
        cpx #$1234
        jne failed
        cpy #$5678
        jne failed
    .endif
    tsc
    cmp f:env_stack
    jne failed
    tdc
    cmp #$90
    jne failed
    lda f:env_result
    and #$ff
    cmp #state
    jne failed
    lda f:env_status
    and #$3d
    .if width = 8
        cmp #$3d
    .else
        cmp #$0d
    .endif
    jne failed
    cld
    sep #$20
.a8
    phb
    pla
    cmp #3
    jne failed
    lda #0
    pha
    plb
    lda f:$e0c068
    cmp #state
    jne failed
    lda f:$e0c036
    cmp #speed
    jne failed
    ; Write with ROM reads still selected. The subsequent C083 access only
    ; changes read visibility; it cannot repair a previously discarded write.
    lda #$5a
    sta f:$e1effe
    lda f:$e0c083
    lda f:$e0c083
    lda f:$e1effe
    cmp #$5a
    jne failed
    lda f:$e1da4a
    cmp #state
    jne failed
    lda f:$e1da4b
    cmp #speed
    jne failed
    lda f:$e1da49
    cmp #$a5
    jne failed
    lda f:$e1da4c
    cmp #$5a
    jne failed
    lda #0
    sta f:$e1effe
    lda #$0c
    sta f:$e0c068
    rep #$30
.a16
.i16
    lda #0
    tcd
.endmacro

test_firmware_environment:
    sep #$20
.a8
    lda f:$e0c068
    sta env_original_state
    lda f:$e0c036
    sta env_original_speed
    rep #$20
.a16
    pea 0
    pea env_heartbeat
    ldx #$1203
    jsl $e10000
    jcs failed
    trial $0c, $00, 8
    trial $0d, $84, 16
    trial $08, $9f, 8
    trial $4c, $04, 16
    ; Environment capture must not remove the bootstrap's heartbeat task.
    pea 0
    pea env_heartbeat
    ldx #$1203
    jsl $e10000
    jcc failed
    cmp #$0303
    jne failed
    lda env_heartbeat+4
    cmp #1
    jne failed
    pea 0
    pea env_heartbeat
    ldx #$1303
    jsl $e10000
    jcs failed
    sep #$20
.a8
    lda env_original_state
    sta f:$e0c068
    lda env_original_speed
    sta f:$e0c036
    rep #$30
.a16
.i16
    rts

env_original_state: .byte 0
env_original_speed: .byte 0
env_stack: .word 0
env_result: .word 0
env_status: .word 0
env_heartbeat:
    .dword 0
    .word 1, $a55a
    rtl
