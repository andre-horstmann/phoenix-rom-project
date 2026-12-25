.setcpu "65816"
.export idle, unexpected_interrupt, emulation_irq_return
.import init_monitor
.import rom_tool_boot
.import init_system_vectors, emulation_interrupt

PRODOS_COMMAND = $42
PRODOS_UNIT    = $43
PRODOS_BUFFER  = $44
PRODOS_BLOCK   = $46
PRODOS_READ    = 1
SLOT7_DRIVE1   = $70
SLOT7_DRIVER   = $c70a
BOOT_BLOCK     = $0800
BOOT_ENTRY     = BOOT_BLOCK+1
COUT           = $fded

TEXT_40COL = $c00c
TEXT_COLOR = $c022
NEW_VIDEO  = $c029
SLOT_ROM   = $c02d
SHADOW     = $c035
SPEED      = $c036
TEXT_MODE  = $c051
FULLSCREEN = $c052
PAGE_ONE   = $c054

.define PHOENIX_VERSION "2.0"

.macro centered_text text, text_end, row
    .local next
    ldx #0
next:
    lda text,x
    ora #$80
    sta $0400+(row & 7)*$80+(row / 8)*40+(40-(text_end-text))/2,x
    inx
    cpx #(text_end-text)
    bne next
.endmacro

.segment "ROM_TOOL_BOOT"
    jml $ff0000+rom_tool_boot

; The loader format signature is independent of the displayed release version.
.segment "SIGNATURE"
    .asciiz "Sweet16 Phoenix ROM01 v1"

.segment "BOOT"
.a8
.i8
reset:
    sei
    cld
    ldx #$ff
    txs

    ; Display 40-column text on page one with text RAM shadowing enabled.
    lda #$00
    sta TEXT_40COL
    sta NEW_VIDEO
    sta SHADOW
    sta TEXT_MODE
    sta FULLSCREEN
    sta PAGE_ONE
    lda #$f0
    sta TEXT_COLOR
    lda #$80
    sta SPEED

    jsr init_monitor
    jsr init_system_vectors

    ; Center the two-line message with one empty row, and the version at bottom.
    centered_text banner, banner_end, 10
    centered_text prompt, prompt_end, 12
    centered_text version, version_end, 23

    ; Select the built-in slot 7 card and ask its ProDOS driver for block 0.
    lda #$80
    sta SLOT_ROM
    lda #PRODOS_READ
    sta PRODOS_COMMAND
    lda #SLOT7_DRIVE1
    sta PRODOS_UNIT
    lda #<BOOT_BLOCK
    sta PRODOS_BUFFER
    lda #>BOOT_BLOCK
    sta PRODOS_BUFFER+1
    stz PRODOS_BLOCK
    stz PRODOS_BLOCK+1
    lda #$c7
    sta $07f8
    jsr SLOT7_DRIVER
    bcc @loaded
    ; The internal slot 5 firmware serves the 3.5-inch block device.
    lda #$50
    sta PRODOS_UNIT
    jsr $c50a
    bcs idle
@loaded:
    lda BOOT_BLOCK
    cmp #1
    bne invalid_boot_block

    ; Pass the slot in X and a successful status to the boot code.
    ldx PRODOS_UNIT
    lda #0
    clc
    jmp BOOT_ENTRY

invalid_boot_block:
    ldx #0
@next:
    lda boot_error,x
    beq idle
    jsr COUT
    inx
    bra @next

idle:
    bra idle

; Stop until reset if no handler has been installed for this exception.
unexpected_interrupt:
    sei
    bra unexpected_interrupt

banner:
    .byte "Sweet16 Play"
banner_end:
prompt:
    .byte "Insert a disk image and restart"
prompt_end:
version:
    .byte "Phoenix ROM v", PHOENIX_VERSION
version_end:
boot_error:
    .asciiz "UNSUPPORTED BOOT BLOCK"

.segment "IRQ_ENTRY"
native_irq:
    jml $e10010
emulation_irq:
    jml $ff0000+emulation_interrupt
emulation_irq_return:
    pla
    sec
    xce
    rti

.segment "VECTORS"
    .word unexpected_interrupt      ; Native COP ($FFE4)
    .word unexpected_interrupt      ; Native BRK
    .word unexpected_interrupt      ; Native ABORT
    .word unexpected_interrupt      ; Native NMI
    .word $ffff                     ; Reserved
    .word native_irq                ; Native IRQ
    .word $ffff, $ffff              ; Reserved
    .word unexpected_interrupt      ; Emulation COP ($FFF4)
    .word $ffff                     ; Reserved
    .word unexpected_interrupt      ; Emulation ABORT
    .word unexpected_interrupt      ; Emulation NMI
    .word reset                     ; Reset ($FFFC)
    .word emulation_irq             ; Emulation IRQ/BRK

; GS/OS's documented warm-restart sequence enters bank-zero $FA62 after
; selecting ROM reads. Reset the CPU context before reusing Phoenix boot.
.segment "ROM_RESTART"
.a16
.i16
warm_restart:
    sei
    cld
    clc
    xce
    rep #$30
    lda #0
    tcd
    ; The cold-start path clears the boot/program area, including stale
    ; GS/OS low-memory pointers, while executing safely from bank FF.
    ldx #$bffe
@clear_boot_ram:
    sta f:$000000,x
    dex
    dex
    cpx #$0800
    bcs @clear_boot_ram
    sep #$20
.a8
    pha
    plb
    sec
    xce
    jml reset                 ; Bank $00 exposes the slot 7 firmware window.

.segment "ROM_POWERUP"
.a8
.i8
    jml $ff0000+warm_restart
