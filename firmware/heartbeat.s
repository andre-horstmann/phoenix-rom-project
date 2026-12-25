.setcpu "65816"
.smart
.macpack longbranch
.export init_heartbeat, heartbeat_vbl
.export set_heartbeat, del_heartbeat, clr_heartbeat
.export int_source, get_irq_enable, get_tick_address, set_vector, get_vector

; Firmware-visible queue head used directly by the System 6 TS2 patches.
HEAD = $e100d8
NEXT = $e11204
ACTIVE = $e11208
COUNT = $e1120a
TICKS = $e100dc              ; Shared with the System 6 replacement VBL handler.
KEYBOARD = $e11210
FAULT = $e11212
ENTRY = $e11214

CUR = 1
PREV = 5
TASK = 9
LEFT = 13
FOUND = 15
BEFORE = 17
AUX = 21
ERROR = 23
CYCLE = 25
POWER = 29
SPAN = 31
LOCALS = 32
; Frame: locals, Y (2), X (2), DB (1), D (2), P (1), long return (3).
ARG = LOCALS+12

.macro enter
    php
    sei
    rep #$30
    cld
    phd
    phb
    phx
    phy
    tsc
    sec
    sbc #LOCALS
    tcs
    tcd
.endmacro

; Move the return frame over the Pascal parameters. A holds the error code.
; Restore registers before reusing their saved slots for the error word.
; A is loaded before PLP, so an IRQ after PLP cannot change the return value.
.macro finish bytes
    sta ERROR,s
    sep #$20
    lda LOCALS+11,s
    sta LOCALS+11+bytes,s
    rep #$20
    lda LOCALS+9,s
    sta LOCALS+9+bytes,s
    sep #$20
    lda LOCALS+8,s
    and #$fe
    sta LOCALS+8+bytes,s
    rep #$20
    lda ERROR,s
    beq :+
    sep #$20
    lda LOCALS+8+bytes,s
    ora #1
    sta LOCALS+8+bytes,s
    rep #$20
:
    lda LOCALS+1,s
    tay
    lda LOCALS+3,s
    tax
    sep #$20
    lda LOCALS+5,s
    pha
    plb
    rep #$20
    lda LOCALS+6,s
    tcd
    lda ERROR,s
    sta LOCALS+6+bytes,s
    tsc
    clc
    adc #LOCALS+5+bytes
    tcs
    pla
    plp
    rtl
.endmacro

.segment "TOOLBOX"
.a8
.i8
init_heartbeat:
    lda #0
    ldx #$17
@clear:
    sta f:$e11200,x
    dex
    bpl @clear
    sta f:HEAD
    sta f:HEAD+1
    sta f:HEAD+2
    sta f:HEAD+3
    sta f:TICKS
    sta f:TICKS+1
    sta f:TICKS+2
    sta f:TICKS+3
    rts

.a16
.i16
; The public linked list is authoritative: RAM patches may add/remove nodes
; without updating our cached count. Brent cycle detection bounds validation
; independently of that cache, while preserving TASK's predecessor and tail.
validate_queue:
    lda f:HEAD
    sta CUR
    sta CYCLE
    lda f:HEAD+2
    sta CUR+2
    sta CYCLE+2
    stz PREV
    stz PREV+2
    stz FOUND
    stz BEFORE
    stz BEFORE+2
    stz LEFT
    stz SPAN
    lda #1
    sta POWER
@walk:
    lda CUR
    ora CUR+2
    jeq @end
    lda CUR+2
    and #$ff00
    jne @bad
    ldy #6
    lda [CUR],y
    cmp #$a55a
    jne @bad
    lda CUR
    cmp TASK
    bne @next
    lda CUR+2
    cmp TASK+2
    bne @next
    inc FOUND
    lda PREV
    sta BEFORE
    lda PREV+2
    sta BEFORE+2
@next:
    lda CUR
    sta PREV
    lda CUR+2
    sta PREV+2
    lda [CUR]
    pha
    ldy #2
    lda [CUR],y
    sta CUR+2
    pla
    sta CUR
    inc LEFT
    jeq @bad                 ; A 65536-node queue exceeds the 16-bit limit.
    lda CUR
    ora CUR+2
    beq @end
    lda CUR
    cmp CYCLE
    bne @span
    lda CUR+2
    cmp CYCLE+2
    beq @bad
@span:
    inc SPAN
    lda SPAN
    cmp POWER
    bne @walk
    stz SPAN
    lda CUR
    sta CYCLE
    lda CUR+2
    sta CYCLE+2
    lda POWER
    asl a
    bcc :+
    lda #$ffff
:
    sta POWER
    jmp @walk
@end:
    lda LEFT
    sta f:COUNT
    clc
    rts
@bad:
    lda #$0305
    sec
    rts

set_heartbeat:
    enter
    lda ARG,s
    sta TASK
    lda ARG+2,s
    sta TASK+2
    and #$ff00
    jne @bad_signature
    lda TASK
    ora TASK+2
    jeq @bad_signature
    ldy #6
    lda [TASK],y
    cmp #$a55a
    jne @bad_signature
    jsr validate_queue
    jcs @done
    lda FOUND
    bne @duplicate
    lda f:COUNT
    cmp #$ffff
    beq @damaged
    lda #0
    sta [TASK]
    ldy #2
    sta [TASK],y
    lda PREV
    ora PREV+2
    beq @first
    lda TASK
    sta [PREV]
    ldy #2
    lda TASK+2
    sta [PREV],y
    bra @installed
@first:
    lda TASK
    sta f:HEAD
    lda TASK+2
    sta f:HEAD+2
@installed:
    lda f:COUNT
    inc a
    sta f:COUNT
    lda #0
    bra @done
@duplicate:
    lda #$0303
    bra @done
@bad_signature:
    lda #$0304
    bra @done
@damaged:
    lda #$0305
@done:
    finish 4

.a16
.i16
del_heartbeat:
    enter
    lda ARG,s
    sta TASK
    lda ARG+2,s
    sta TASK+2
    jsr validate_queue
    jcs @done
    lda FOUND
    jeq @not_found
    lda [TASK]
    sta CUR
    ldy #2
    lda [TASK],y
    sta CUR+2
    lda BEFORE
    ora BEFORE+2
    beq @head
    lda CUR
    sta [BEFORE]
    ldy #2
    lda CUR+2
    sta [BEFORE],y
    bra @cursor
@head:
    lda CUR
    sta f:HEAD
    lda CUR+2
    sta f:HEAD+2
@cursor:
    ; A callback may remove itself or a task still waiting in this VBL.
    lda f:ACTIVE
    beq @detach
    lda f:NEXT
    cmp TASK
    bne @detach
    lda f:NEXT+2
    cmp TASK+2
    bne @detach
    lda CUR
    sta f:NEXT
    lda CUR+2
    sta f:NEXT+2
@detach:
    lda #0
    sta [TASK]
    ldy #2
    sta [TASK],y
    lda f:COUNT
    dec a
    sta f:COUNT
    lda #0
    bra @done
@not_found:
    lda #$0306
@done:
    finish 4

.a16
.i16
clr_heartbeat:
    enter
    lda #0
    sta f:HEAD
    sta f:HEAD+2
    sta f:NEXT
    sta f:NEXT+2
    sta f:COUNT
    sta f:FAULT
    finish 0

.a16
.i16
int_source:
    enter
    lda ARG,s
    cmp #16
    jcs @invalid
    and #1
    sta AUX
    lda ARG,s
    and #$fffe
    beq @keyboard
    cmp #8
    jeq @success               ; Documented no-op selectors 8 and 9.
    cmp #2
    beq @vbl
    cmp #4
    beq @quarter
    cmp #10
    beq @adb
    cmp #6
    beq @one_second
    cmp #12
    beq @scan
    lda #1
    bra @vgc
@scan:
    lda #2
    bra @vgc
@one_second:
    lda #4
@vgc:
    sta CUR
    lda #$00c023
    bra @modify
@vbl:
    lda #8
    bra @mega
@quarter:
    lda #$10
@mega:
    sta CUR
    lda #$00c041
    bra @modify
@adb:
    lda #$10
    sta CUR
    lda #$00c027
@modify:
    sta TASK
    stz TASK+2
    lda CUR
    eor #$ffff
    sta PREV
    sep #$20
.a8
    lda [TASK]
    ldx AUX
    bne @disable
    ora CUR
    bra @write
@disable:
    and PREV
@write:
    sta [TASK]
    rep #$20
.a16
    bra @success
@keyboard:
    lda AUX
    bne @keyboard_off
    lda #$80
    sta f:KEYBOARD
    sep #$20
.a8
    lda f:$00c041
    ora #8
    sta f:$00c041              ; Keyboard notification is polled by VBL firmware.
    rep #$20
.a16
    bra @success
@keyboard_off:
    lda #0
    sta f:KEYBOARD
@success:
    lda #0
    bra @done
@invalid:
    lda #$0301
@done:
    finish 2

.a16
.i16
get_irq_enable:
    enter
    lda f:KEYBOARD
    and #$80
    sta CUR
    sep #$20
.a8
    lda f:$00c023
    and #3
    ora CUR
    sta CUR
    lda f:$00c023
    and #4
    asl a
    asl a
    ora CUR
    sta CUR
    lda f:$00c027
    and #$10
    lsr a
    lsr a
    ora CUR
    sta CUR
    lda f:$00c041
    and #$10
    asl a
    ora CUR
    sta CUR
    lda f:$00c041
    and #8
    asl a
    asl a
    asl a
    ora CUR
    rep #$20
.a16
    and #$ff
    sta ARG,s
    lda #0
    finish 0

.a16
.i16
get_tick_address:
    enter
    lda #0
    sta ARG+2,s
    sta ARG+4,s
    lda ARG,s
    cmp #$0a
    bne :+
    lda #$00e1                 ; Public Event Manager journal flag and vector.
    bra @address
:
    cmp #5
    bne @invalid
    lda #.loword(TICKS)
@address:
    sta ARG+2,s
    lda #$e1
    sta ARG+4,s
    lda #0
    bra @done
@invalid:
    lda #$0301
@done:
    finish 2

; Valid public vector reference numbers supported by the bank E1 jump table.
.a16
.i16
vector_address:
    cmp #$1f
    bcc @valid
    cmp #$28
    beq @valid
    cmp #$2a
    bcc @invalid
    cmp #$2d
    bcs @invalid
@valid:
    asl a
    asl a
    inc a                     ; Address operand after the JML opcode.
    sta CUR
    lda #$e1
    sta CUR+2
    clc
    rts
@invalid:
    lda #$0301
    sec
    rts

set_vector:
    enter
    lda ARG+4,s
    jsr vector_address
    bcs @done
    lda ARG+2,s
    and #$ff00
    bne @invalid
    lda ARG,s
    sta [CUR]
    sep #$20
.a8
    ldy #2
    lda ARG+2,s
    sta [CUR],y
    rep #$20
.a16
    dec CUR
    sep #$20
.a8
    lda #$5c
    sta [CUR]
    rep #$20
.a16
    lda #0
    bra @done
@invalid:
    lda #$0301
@done:
    finish 6

.a16
.i16
get_vector:
    enter
    lda ARG,s
    jsr vector_address
    bcs @invalid
    lda [CUR]
    sta ARG+2,s
    ldy #2
    lda [CUR],y
    and #$ff
    sta ARG+4,s
    lda #0
    bra @done
@invalid:
    pha
    lda #0
    sta ARG+4+2,s
    sta ARG+2+2,s
    pla
@done:
    finish 2

; Default public VBL vector. Only the IRQ manager invokes it for an enabled,
; pending VBL; sound/other IRQs never advance task counters or the tick count.
.a8
.i8
heartbeat_vbl:
    enter
.a16
.i16
    lda f:TICKS
    inc a
    sta f:TICKS
    bne :+
    lda f:TICKS+2
    inc a
    sta f:TICKS+2
:
    stz TASK
    stz TASK+2
    jsr validate_queue
    jcs @fault
    lda f:COUNT
    sta LEFT
    lda f:HEAD
    sta CUR
    lda f:HEAD+2
    sta CUR+2
    lda #1
    sta f:ACTIVE
@task:
    lda CUR
    ora CUR+2
    jeq @keyboard
    lda LEFT
    jeq @fault
    dec LEFT
    ldy #6
    lda [CUR],y
    cmp #$a55a
    jne @fault
    lda [CUR]
    sta f:NEXT
    ldy #2
    lda [CUR],y
    sta f:NEXT+2
    ldy #4
    lda [CUR],y
    beq @next
    dec a
    sta [CUR],y
    bne @next
    ; Construct the long callback address; its code follows the eight-byte header.
    lda CUR
    clc
    adc #8
    sta f:ENTRY
    lda CUR+2
    adc #0
    sta f:ENTRY+2
    phb
    phd
    lda #0
    tcd
    sep #$30
.a8
.i8
    pha
    plb
    rep #$20
.a16
    ; Dynamic long call via RTL: real return frame, then target frame minus one.
    phk
    pea @returned-1
    sep #$20
.a8
    lda f:ENTRY+2
    pha
    rep #$20
.a16
    lda f:ENTRY
    dec a
    pha
    sep #$30
.a8
.i8
    rtl
@returned:
    sei
    cld
    rep #$30
.a16
.i16
    pld
    plb
@next:
    lda f:NEXT
    sta CUR
    lda f:NEXT+2
    sta CUR+2
    jmp @task
@keyboard:
    lda #0
    sta f:ACTIVE
    lda f:KEYBOARD
    beq @success
    phb
    phd
    lda #0
    tcd
    sep #$30
.a8
.i8
    pha
    plb
    lda f:$00c000
    bpl @no_key
    jsl $e1003c
@no_key:
    sei
    cld
    rep #$30
.a16
.i16
    pld
    plb
@success:
    lda #0
    finish 0
@fault:
    lda #$0308
    sta f:FAULT
    lda #0
    sta f:ACTIVE
    lda #$0308
    finish 0

; System 6.0.1 TS2 forwards the ROM 01 GetAddr fallback to this fixed entry.
; RAM toolbox targets receive an extra dispatcher RTL. Remove it before
; entering our private implementation, retaining the caller's status byte.
.segment "ROM_GET_ADDR"
.a16
.i16
    php
    sep #$20
    lda 1,s
    sta 4,s
    rep #$20
    tsc
    clc
    adc #3
    tcs
    plp
    jml $ff0000+get_tick_address

; TS2 DelHeartBeat calls the ROM-01 base service through two helper RTLs.
; Adapt the extra frame; the authoritative public queue remains shared.
.segment "ROM_DEL_HEARTBEAT"
.a16
.i16
    php
    sep #$20
    lda 1,s
    sta 4,s
    rep #$20
    tsc
    clc
    adc #3
    tcs
    plp
    jml $ff0000+del_heartbeat

; TS2 SetHeartBeat enters the ROM-01 base here with the same extra helper
; RTL as DelHeartBeat. This entry must remain reserved when placing backends.
.segment "ROM_SET_HEARTBEAT"
.a16
.i16
    php
    sep #$20
    lda 1,s
    sta 4,s
    rep #$20
    tsc
    clc
    adc #3
    tcs
    plp
    jml $ff0000+set_heartbeat
