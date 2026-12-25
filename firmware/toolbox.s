.setcpu "65816"
.macpack longbranch
.include "tool-context.inc"
.export tool_dispatch, tool_dispatch_impl,tool_dispatch_general
.import sound_poll_dispatch
.import qd_stack_dispatch,rom_tool_transfer_fast
.export rom_tool_transfer
.export init_system_vectors, init_dispatch_vectors, unpack_bytes, unsupported_tool, tool_return
.import init_tool_tables, init_heartbeat, init_handles, init_user_ids
.import init_interrupt_vectors, interrupt_manager
.import sys_fail_mgr, default_sys_fail
.import real_free_mem, sound_bridge
.import mm_patch_entry
.import to_strip, to_busy_strip
.import bram_setup
.import init_scheduler, inc_busy_flag, dec_busy_flag
.import init_qd_state
.import init_misc_state
.import init_qd_version_slot
.import init_desk_manager, init_text_globals
.import init_dispatch_two, tool_dispatch_two

SYSTEM_DISPATCH = $e10000
INTERRUPT_MANAGER = $e10010

.segment "TOOLBOX"
.a8
.i8
init_system_vectors:
    ; RAM.Disk's firmware descriptor: no backing table or reserved RAM disk.
    ; Initialize only at cold boot; Toolbox BootInit must retain this state.
    lda #0
    ldx #8
@ramdisk:
    sta f:$e11643,x
    dex
    bpl @ramdisk
    lda #0
    sta f:TOOL_LAST_SELECTOR
    sta f:TOOL_LAST_SELECTOR+1
    sta f:$e11036
    sta f:$e11037
    ldx #5
@journal:
    sta f:$e100e1,x
    dex
    bpl @journal
    ; System 6 disconnects the Loader with SetTSPtr(...,$E100BA).
    ; This is an empty FPT count, adjacent to (not part of) the OS flags.
    lda #0
    sta f:$e100ba
    sta f:$e100bb
    lda #$ff                  ; No operating system is active during reset.
    sta f:$e100bc
    sta f:$e100bd
    lda #0
    sta f:$e100be
    sta f:$e100bf
    jsr init_dispatch_two
    jsr init_handles
    jsr init_heartbeat
    jsr init_user_ids
    jsr init_scheduler
    jsr init_desk_manager
    jsr init_text_globals
    jsr init_misc_state
    jsr init_qd_version_slot
    jsr init_qd_state
    jsr init_interrupt_vectors
    jsr init_tool_tables
init_dispatch_vectors:
    ldx #3
@copy:
    lda dispatch_vector,x
    sta f:SYSTEM_DISPATCH,x
    lda dispatch_two_vector,x
    sta f:$e10004,x
    lda unsupported_dispatch_vector,x
    sta f:$e10008,x
    sta f:$e1000c,x
    ; OS_Entry is not installed yet. Stop before executing uninitialized RAM.
    sta f:$e100a8,x
    lda strip_vector,x
    sta f:$e10184,x
    lda busy_strip_vector,x
    sta f:$e10180,x
    lda mm_patch_vector,x
    sta f:$e11688,x
    lda system_failure_vector,x
    sta f:$e1001c,x
    lda bram_setup_vector,x
    sta f:$e10094,x
    lda inc_busy_vector,x
    sta f:$e10064,x
    lda dec_busy_vector,x
    sta f:$e10068,x
    lda interrupt_vector,x
    sta f:INTERRUPT_MANAGER,x
    dex
    bpl @copy
    rts

dispatch_two_vector:
    .byte $5c
    .addr tool_dispatch_two
    .byte $ff
strip_vector:
    .byte $5c
    .addr to_strip
    .byte $ff
busy_strip_vector:
    .byte $5c
    .addr to_busy_strip
    .byte $ff
mm_patch_vector:
    .byte $5c
    .addr mm_patch_entry
    .byte $ff

dispatch_vector:
    .byte $5c                  ; JML to the physical ROM in bank $FF
    .addr tool_dispatch
    .byte $ff
unsupported_dispatch_vector:
    .byte $5c
    .addr unsupported_tool
    .byte $ff
inc_busy_vector:
    .byte $5c
    .addr inc_busy_flag
    .byte $ff
dec_busy_vector:
    .byte $5c
    .addr dec_busy_flag
    .byte $ff
system_failure_vector:
    .byte $5c
    .addr default_sys_fail
    .byte $ff
bram_setup_vector:
    .byte $5c
    .addr bram_setup
    .byte $ff
interrupt_vector:
    .byte $5c
    .addr interrupt_manager
    .byte $ff

.a16
.i16
; Resolve the currently active public TPT/FPT, so replacing a ROM tool
; entry really changes dispatch. All lookup scratch belongs to this call.
; Frame: 12 local bytes, saved X(2), D(2), P(1), original RTL address(3).
; Entry and callee use native 16-bit M/X, as required by the Toolbox ABI.
tool_dispatch:
    jml $fe0000+qd_stack_dispatch
tool_dispatch_impl:
    cpx #$1408
    bne tool_dispatch_general
    jml $fe0000+sound_poll_dispatch
tool_dispatch_general:
    php
    cld
    phd
    phx
    tsc
    sec
    sbc #12
    tcs
    tcd
    txa
    sta 9                     ; Original selector, for lookup and diagnostics.
    sta f:TOOL_LAST_SELECTOR
    and #$ff
    jeq tool_dispatch_missing
    pha
    lda f:$e103c0
    sta 1
    lda f:$e103c2
    sta 3
    pla
    cmp [1]
    jcs tool_dispatch_missing
    lda 9
    and #$ff
    asl a
    asl a
    tay
    sty 11                    ; Reuse the already validated tool-slot offset.
    lda [1],y
    tax
    iny
    iny
    lda [1],y
    sta 3
    txa
    sta 1
    ora 3
    jeq tool_dispatch_missing
    lda 9
    xba
    and #$ff
    jeq tool_dispatch_missing
    cmp [1]
    jcs tool_dispatch_missing
    asl a
    asl a
    tay
    lda [1],y
    sta 5                     ; Function address minus one.
    iny
    iny
    lda [1],y
    sta 7
    ora 5
    jeq tool_dispatch_missing
    lda 5
    cmp #.loword(unsupported_tool-1)
    bne @work
    lda 7
    cmp #$ff
    jeq tool_dispatch_missing
@work:
    lda 9
    cmp #$2f02
    beq @base_bridge
    and #$ff
    cmp #8
    beq @base_bridge
    cmp #$0a
    bne :+
@base_bridge:
    jsl $fe0000+sound_bridge
:
    lda f:$e103c8
    sta 1
    lda f:$e103ca
    sta 3
    ora 1
    beq @no_work
    ldy 11
    lda [1],y
    pha
    iny
    iny
    lda [1],y
    sta 3
    pla
    sta 1
    bra @transfer
@no_work:
    stz 1
    stz 3
@transfer:
    lda 7,s
    cmp #$ff
    bne tool_ram_transfer
    jml $fe0000+rom_tool_transfer_fast
rom_tool_transfer:
    ; Phoenix's own ROM services strip their private single-return frame.
    ; Reuse the saved-register slots for P followed by the target RTL frame.
    ; Load D before overwriting its old slot; A/Y carry the tool's WAP.
    lda 13,s
    tax                       ; Function/tool selector must reach RAM tools in X.
    lda 15,s
    tcd
    sep #$20
.a8
    lda 17,s
    and #$f7                  ; Toolbox dispatch clears decimal mode.
    sta 14,s
    lda 7,s
    sta 17,s
    rep #$20
.a16
    lda 5,s
    sta 15,s
    lda 3,s
    tay                        ; WAP low word in A, high word in Y.
    lda 1,s
    sta 12,s
    tsc
    clc
    adc #11
    tcs
    pla
    plp
    rtl
tool_ram_transfer:
    ; Public RAM tool ABI: dispatcher RTL, caller RTL, then parameters.
    ; Keep both return addresses so disk tools read their parameters at +7.
    lda 13,s
    tax
    lda 15,s
    tcd
    sep #$20
.a8
    lda 17,s
    and #$f7
    sta 11,s
    lda 7,s
    sta 14,s
    lda #$ff
    sta 17,s
    rep #$20
.a16
    lda 5,s
    sta 12,s
    lda #.loword(tool_return-1)
    sta 15,s
    lda 3,s
    tay
    lda 1,s
    sta 9,s
    tsc
    clc
    adc #8
    tcs
    pla
    plp
    rtl
tool_dispatch_missing:
    lda 13,s
    tax
    lda 15,s
    tcd
    tsc
    clc
    adc #17
    tcs
    jml $ff0000+unsupported_tool
tool_return:
    rtl

unsupported_tool:
    ; The RAM Tool Locator also shuts down absent SANE during application
    ; cleanup. Its documented no-argument call can return funcNotFoundErr
    ; without guessing a Pascal parameter size or advertising SANE support.
    cpx #$030a
    beq @query_missing
    ; Version and status queries have a result word and no input parameters.
    ; ROM 01 returns funcNotFoundErr for absent disk tools; the loader then
    ; loads them. Keep the reserved result untouched, as the reference does.
    txa
    and #$ff00
    cmp #$0400
    beq @query_missing
    cmp #$0600
    bne @trap
@query_missing:
    lda #2
    sec
    rtl
@trap:
    ; Unknown parameter sizes cannot be removed safely from the stack yet.
    sei
@unsupported:
    bra @unsupported

; Locals use a temporary direct page based at the bottom of this stack frame.
SOURCE = 1                     ; 24-bit current input address (one pad byte)
DEST = 5                       ; 24-bit initial output address (one pad byte)
DEST_REF = 9                   ; Pointer to the caller's destination pointer
SIZE_REF = 13                  ; Pointer to the caller's available output size
INPUT_LEFT = 17
OUTPUT_LEFT = 19
RECORD = 21
RECORD_SIZE = 23
OUTPUT_END = 25
LOCALS = 26

SAVED_P = LOCALS+7
RETURN_PC = SAVED_P+1
RETURN_BANK = RETURN_PC+2
ARG_SIZE_REF = RETURN_BANK+1
ARG_DEST_REF = ARG_SIZE_REF+4
ARG_INPUT_SIZE = ARG_DEST_REF+4
ARG_SOURCE = ARG_INPUT_SIZE+2
ARG_BYTES = 14
RESULT = ARG_SIZE_REF+ARG_BYTES

; UnPackBytes consumes whole PackBytes records and returns input bytes consumed.
; The destination pointer advances by the output count and its size decreases.
unpack_bytes:
    php
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #LOCALS
    tcs
    tcd

    lda ARG_SIZE_REF,s
    sta SIZE_REF
    lda ARG_SIZE_REF+2,s
    sta SIZE_REF+2
    lda ARG_DEST_REF,s
    sta DEST_REF
    lda ARG_DEST_REF+2,s
    sta DEST_REF+2
    lda [SIZE_REF]
    sta OUTPUT_LEFT
    lda [DEST_REF]
    sta DEST
    ldy #2
    lda [DEST_REF],y
    sta DEST+2
    lda ARG_SOURCE,s
    sta SOURCE
    lda ARG_SOURCE+2,s
    sta SOURCE+2
    lda ARG_INPUT_SIZE,s
    sta INPUT_LEFT
    ldx #0                      ; Total output bytes written

@next_record:
    lda INPUT_LEFT
    cmp #2
    bcc @finish
    sep #$20
.a8
    lda [SOURCE]
    sta RECORD
    rep #$20
.a16
    and #$003f
    inc a
    tay                         ; Number of repetitions
    lda #2                      ; Header plus one byte
    sta RECORD_SIZE
    lda RECORD
    and #$00c0
    beq @literal
    cmp #$0080
    bcc @check_sizes             ; Run of single bytes
    bne @fourfold_byte
    lda #5                      ; Header plus a four-byte pattern
    sta RECORD_SIZE
@fourfold_byte:
    tya
    asl a
    asl a
    tay
    bra @check_sizes
@literal:
    tya
    inc a
    sta RECORD_SIZE
@check_sizes:
    lda INPUT_LEFT
    sec
    sbc RECORD_SIZE
    bcc @finish
    pha
    tya
    sta OUTPUT_END
    lda OUTPUT_LEFT
    sec
    sbc OUTPUT_END
    bcc @no_space
    sta OUTPUT_LEFT
    pla
    sta INPUT_LEFT
    txa
    clc
    adc OUTPUT_END
    sta OUTPUT_END

    ldy #1
    sep #$20
.a8
@emit:
    lda [SOURCE],y
    phy
    txy
    sta [DEST],y
    ply
    inx
    cpx OUTPUT_END
    beq @advance
    iny
    cpy RECORD_SIZE
    bcc @emit
    ldy #1
    bra @emit
@advance:
    rep #$20
.a16
    lda SOURCE
    clc
    adc RECORD_SIZE
    sta SOURCE
    bcc @next_record
    inc SOURCE+2
    bra @next_record

@no_space:
    pla
@finish:
    lda OUTPUT_LEFT
    sta [SIZE_REF]
    txa
    clc
    adc DEST
    sta [DEST_REF]
    ldy #2
    lda DEST+2
    adc #0
    sta [DEST_REF],y
    lda ARG_INPUT_SIZE,s
    sec
    sbc INPUT_LEFT
    sta RESULT,s

    ; Move the long return address and saved status past the arguments.
    lda RETURN_PC,s
    sta RETURN_PC+ARG_BYTES,s
    sep #$20
.a8
    lda RETURN_BANK,s
    sta RETURN_BANK+ARG_BYTES,s
    lda SAVED_P,s
    sta SAVED_P+ARG_BYTES,s
    rep #$20
.a16
    tsc
    clc
    adc #LOCALS
    tcs
    ply
    plx
    pld
    tsc
    clc
    adc #ARG_BYTES
    tcs
    plp
    lda #0
    clc
    rtl

; System 6's RealFreeMem RAM replacement walks the ROM-01 linked heap
; at E1:1600 without calling a native ROM prologue. Phoenix has a registered
; master catalog instead. Recognize that particular heap dependency; other
; replacement tools, including application patches, retain their live FPT.
.segment "ROM_MM_QUERY_COMPAT"
.a16
.i16
.export bridge_heap_query
bridge_heap_query:
    lda 7
    cmp #$80
    bcs @done
    lda 5
    cmp #$fff0
    bcs @done
    ldy #10                    ; Function pointers are stored minus one.
    lda [5],y
    cmp #$00af                 ; Long load of the legacy heap-head address.
    bne @done
    iny
    iny
    lda [5],y
    cmp #$e116
    bne @done
    lda #.loword(real_free_mem-1)
    sta 5
    lda #$ff
    sta 7
@done:
    rtl

; Compatibility alert endpoint. Phoenix currently supplies a silent beep;
; the call completes normally and never dispatches through a NIL RAM slot.
.export sys_beep
.segment "TOOLBOX"
.a16
.i16
sys_beep:
    lda #0
    clc
    rtl
