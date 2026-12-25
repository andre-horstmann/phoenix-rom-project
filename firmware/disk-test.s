.setcpu "65816"
.macpack longbranch
.export disk_ready, disk_failed
.import test_native_services

.ifdef SLOT5_TEST
SMARTPORT = $c50d
BOOT_SLOT = $50
.else
SMARTPORT = $c70d
BOOT_SLOT = $70
.endif
HOME = $fc58
COUT = $fded

.segment "BOOT_BLOCK"
    .byte 1                   ; Startup block marker. Entry starts at $0801.
    jcs disk_failed
    cpx #BOOT_SLOT
    jne disk_failed
    lda $07f8
    cmp #($c0+(BOOT_SLOT >> 4))
    jne disk_failed
.ifdef SLOT5_TEST
    lda #$c7
    sta $07f8                 ; Every slot 5 access must refresh MSLOT.
    jsr SMARTPORT
    .byte 0
    .addr controller_parameters
    jcs disk_failed
    lda $0400
    cmp #2
    jne disk_failed
    lda $07f8
    cmp #$c5
    jne disk_failed
    lda #$a5
    sta $48
    lda #$5a
    sta $49
    jsr SMARTPORT
    .byte $41                 ; Extended READ BLOCK, parameter pointer is four bytes.
    .addr extended_parameters
    .byte 0, 0
    jcs disk_failed
    lda $48
    cmp #$a5
    jne disk_failed
    lda $49
    cmp #$5a
    jne disk_failed
    ; Unknown commands must skip their inline operands and fail without
    ; changing the output buffer/scratch, including extended format probes.
    lda #$5a
    sta $0400
    lda #$a5
    sta $0401
    jsr SMARTPORT
    .byte $0b
    .addr controller_parameters
    jcc disk_failed
    cmp #1
    jne disk_failed
    cpx #0
    jne disk_failed
    cpy #0
    jne disk_failed
    jsr SMARTPORT
    .byte $4b
    .addr extended_parameters
    .byte 0, 0
    jcc disk_failed
    cmp #1
    jne disk_failed
    lda $0400
    cmp #$5a
    jne disk_failed
    lda $0401
    cmp #$a5
    jne disk_failed
    lda $48
    cmp #$a5
    jne disk_failed
    lda $49
    cmp #$5a
    jne disk_failed
    jsr SMARTPORT
    .byte $80
    .addr controller_parameters
    jcc disk_failed
    cmp #1
    jne disk_failed
    jsr SMARTPORT
    .byte 1
    .addr invalid_parameters
    jcc disk_failed
    cmp #$28
    jne disk_failed
.endif
    jsr SMARTPORT
    .byte 1                   ; READ BLOCK
    .addr read_parameters
    jcs disk_failed
.ifdef SLOT5_TEST
    ldx #0
@verify_extended:
    lda f:$022000,x            ; Verify both halves of the block in bank $02.
    cmp disk_program,x
    jne disk_failed
    lda f:$022100,x
    cmp disk_program+$100,x
    jne disk_failed
    inx
    bne @verify_extended
.endif
    jmp disk_program

disk_failed:
    jmp disk_failed

read_parameters:
    .byte 3, 1                ; Three parameters, device 1
    .addr disk_program
    .byte 1, 0, 0             ; Block number, little endian
.ifdef SLOT5_TEST
extended_parameters:
    .byte 3, 1
    .addr $2000
    .byte 2, 0
    .dword 1
controller_parameters:
    .byte 3, 0
    .addr $0400
    .byte 0
invalid_parameters:
    .byte 3, 3
    .addr $0400
    .byte 0, 0, 0
.endif

.segment "DISK_PROGRAM"
disk_program:
    jsr test_native_services
    jsr HOME
    ldx #0
@next:
    lda message,x
    beq disk_ready
    jsr COUT
    inx
    bne @next
disk_ready:
    jmp disk_ready

message:
    .byte "PHOENIX DISK BOOT OK", 0
