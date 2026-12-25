.setcpu "65816"
.macpack longbranch
.export failed
.import test_heartbeat, test_boot_tools, test_firmware_environment, test_user_ids, test_fixed_handles, test_tool_locator, test_busy_flag, test_os_bootstrap, test_compact_memory, test_integer_math, test_handle_properties, test_find_handle, test_decimal_conversion, test_bram_setup
.segment "CODE"
.a8
.i8
; Standalone service regression, entered in emulation mode at $0800.
start:
    lda #$12
    sta $6000
    lda #$34
    sta $6001
    lda #0
    sta $3c
    sta $42
    lda #$60
    sta $3d
    lda #1
    sta $3e
    lda #$60
    sta $3f
    lda #$62
    sta $43
    sec
    jsr $c311
    lda f:$016200
    cmp #$12
    jne failed
    lda f:$016201
    cmp #$34
    jne failed
    ; Copy back in the opposite direction, with both endpoints unaligned.
    lda #1
    sta $3c
    sta $3e
    lda #$62
    sta $3d
    sta $3f
    lda #$03
    sta $42
    lda #$61
    sta $43
    clc
    jsr $c311
    lda $6103
    cmp #$34
    jne failed
    clc
    xce
    rep #$30
.a16
.i16
    jsr $fe1f
    jcs failed
    cmp #$007f
    jne failed
    cpx #0
    jne failed
    cpy #1
    jne failed
    tsc
    sta saved_stack
    ; NewHandle(16, owner $3101, locked/no-cross/no-special-memory, NULL).
    pea 0
    pea 0
    pea 0
    pea 16
    pea $3101
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    pla
    sta $80
    pla
    sta $82
    lda [$80]
    sta $84
    ldy #2
    lda [$80],y
    sta $86
    ; PtrToHand copies bytes into the allocated block.
    pea 0
    pea pattern
    lda $82
    pha
    lda $80
    pha
    pea 0
    pea 16
    ldx #$2802
    jsl $e10000
    jcs failed
    ldy #14
@verify:
    lda [$84],y
    cmp pattern,y
    jne failed
    dey
    dey
    bpl @verify
    ; Oversized copies fail without changing stack depth or the allocation.
    pea 0
    pea pattern
    lda $82
    pha
    lda $80
    pha
    pea 0
    pea 17
    ldx #$2802
    jsl $e10000
    jcc failed
    cmp #$0201
    jne failed
    tsc
    cmp saved_stack
    jne failed
    ; A zero-size allocation owns a unique, NIL master until disposal.
    pea 0
    pea 0
    pea 0
    pea 0
    pea $3101
    pea $8018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    jcs failed
    cmp #0
    jne failed
    pla
    sta $88
    pla
    sta $8a
    lda [$88]
    jne failed
    ldy #2
    lda [$88],y
    jne failed
    lda $8a
    pha
    lda $88
    pha
    ldx #$1002
    jsl $e10000
    jcs failed
    tsc
    cmp saved_stack
    jne failed
    ; ReadTimeHex writes eight bytes above the long return address.
    pea 0
    pea 0
    pea 0
    pea 0
    ldx #$0d03
    jsl $e10000
    jcs failed
    pla
    sta $0308
    pla
    sta $030a
    pla
    sta $030c
    pla
    sta $030e
    tsc
    cmp saved_stack
    jne failed
    ; Save the default heartbeat vector before testing a replacement IRQ client.
    lda f:$e10031
    sta $0098
    lda f:$e10033
    and #$ff
    sta $009a
    ; Use the default IRQ manager, with a real vertical-blank source.
    lda #irq_handler
    sta f:$e10031
    sep #$20
.a8
    lda #0
    sta f:$e10033
    lda #0
    sta f:$00c036
    lda #7
    sta f:$e100cb
    lda #8
    sta f:$00c041
    rep #$30
.a16
    lda #$cafe
    ldx #$1234
    ldy #$5678
    cli
@wait_irq:
    bit $0320
    bpl @wait_irq
    sei
    cmp #$cafe
    jne failed
    cpx #$1234
    jne failed
    cpy #$5678
    jne failed
    sep #$20
.a8
    lda #0
    sta f:$00c041
    lda f:$00c036
    bmi failed
    lda $0321
    cmp #$80
    jne failed
    lda $0322
    cmp #8
    jne failed
    lda f:$e100cb
    cmp #7
    jne failed
    lda #0
    sta f:$e100cb
    rep #$30
.a16
.i16
    jsr test_heartbeat
    jsr test_boot_tools
    jsr test_firmware_environment
    jsr test_user_ids
    jsr test_fixed_handles
    jsr test_tool_locator
    jsr test_busy_flag
    jsr test_os_bootstrap
    jsr test_compact_memory
    jsr test_integer_math
    jsr test_handle_properties
    jsr test_find_handle
    jsr test_decimal_conversion
    jsr test_bram_setup
    sep #$20
.a8
    lda #$a5
    sta $0300
passed:
    bra passed
failed:
    sep #$20
.a8
    lda #$ff
    sta f:$000300
@halt:
    bra @halt
irq_handler:
.i8
    lda f:$e100cb
    sta $0322
    lda $c036
    and #$80
    sta $0321
    clc
    rtl
pattern: .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
saved_stack: .word 0
