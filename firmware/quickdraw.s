.setcpu "65816"
.macpack longbranch
.import init_icon_vector,property_get_port
.import init_rect_vectors
.export initial_palette_320, initial_palette_640
.export init_qd_state, qd_start_up, qd_get_port, qd_set_port, qd_shut_down
.import unsupported_tool, phoenix_font_handle
.import cursor_erase, cursor_restore_vector, dec_busy_flag
.include "handle-return.inc"
; One active QuickDraw application. All six payloads remain real MM handles.
HANDLES = $e112f0
PORT = $e11308
STARTING = $e1130c
BUFFER_SIZE = $e1130e
.segment "TOOLBOX"
.a8
.i8
init_qd_state:
    lda #0
    ldx #31
@clear:
    sta f:HANDLES,x
    dex
    bpl @clear
    lda #.lobyte(phoenix_font_handle)
    sta f:$e1132a
    lda #.hibyte(phoenix_font_handle)
    sta f:$e1132b
    lda #$ff
    sta f:$e1132c
    lda #0
    sta f:$e1132d
    sta f:$e1132f
    inc a
    sta f:$e1132e
    jsr init_rect_vectors
    jsr init_icon_vector
    jsr init_cursor_vector
    rts
.a16
.i16
qd_start_up:
    jml $ff0000+start_impl
qd_shut_down:
    jml $ff0000+shutdown_impl
qd_get_port:
    jml $fe0000+property_get_port
qd_set_port:
    jml $ff0000+set_port_impl

; The System 6 QD startup wrapper calls the ROM 01 base entry directly.
.segment "ROM_QD_START"
    php
    pha
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    jml $ff0000+qd_start_up

.segment "EXT_TOOLBOX"
.a16
.i16
.macro enter
    php
    sei
    cld
    phd
    phx
    phy
    pha                         ; Retain incoming WAP in local word 11.
    tsc
    sec
    sbc #10
    tcs
    tcd
.endmacro
start_impl:
    enter
    lda 11
    jne already_started
    lda f:STARTING
    jne already_started
    lda #1
    sta f:STARTING
    ldx #22
    lda #0
@clear_handles:
    sta f:HANDLES,x
    dex
    dex
    bpl @clear_handles
    stz 5
    ; Reserve the physical SHR screen, without hiding an ownership conflict.
    pea 0
    pea 0
    pea 0
    pea $8000
    lda 23
    pha
    pea $c013
    pea $e1
    pea $2000
    ldx #$0902
    jsl $e10000
    jsr remember_handle
    bcc :+
    lda #$0410
    jmp failed_start
:
    lda #$aa
    ldx #$8018
    jsr allocate
    jcs failed_start
    lda 9
    sta f:PORT
    lda 11
    sta f:PORT+2
    lda #10
    ldx #$0018
    jsr allocate
    jcs failed_start
    ; Infinite initial clip region, encoded as a rectangular region.
    lda #10
    sta [9]
    ldy #2
    lda #$8001
    sta [9],y
    iny
    iny
    sta [9],y
    iny
    iny
    lda #$7fff
    sta [9],y
    iny
    iny
    sta [9],y
    lda #10
    ldx #$0018
    jsr allocate
    jcs failed_start
    lda #10
    sta [9]
    ldy #2
    lda #0
    sta [9],y
    iny
    iny
    sta [9],y
    iny
    iny
    lda #200
    sta [9],y
    iny
    iny
    jsr screen_width
    sta [9],y
    ; Bank-local text work buffers sized for the initial 8-pixel font and
    ; the requested maximum image width, including style/spacing padding.
    lda 25
    bne :+
    lda #160
:
    asl a
    asl a
    asl a
    clc
    adc #128
    jcs @size_error
    sta f:BUFFER_SIZE
    ldx #$8018
    jsr allocate
    jcs failed_start
    lda f:BUFFER_SIZE
    ldx #$8018
    jsr allocate
    jcs failed_start
    jsr initialize_port
    jsr initialize_work
    jsr initialize_screen
    pea 0
    pea 4
    pea 0
    lda 29
    pha
    ldx #$0d01
    jsl $e10000
    jcs failed_start
    lda #0
    sta f:STARTING
    finish_call 8
@size_error:
    lda #$0201
    jmp failed_start
already_started:
    lda #$0401
    finish_call 8
failed_start:
    sta 7
    jsr release_handles
    lda #0
    sta f:STARTING
    lda 7
    finish_call 8

; A=size, X=attributes; all temporaries belong to the caller's native frame.
allocate:
    pea 0
    pea 0
    pea 0
    pha
    lda 23
    pha
    phx
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    jsr remember_handle
    rts
remember_handle:
    ; JSR return takes two bytes over the long result on the caller's stack.
    sta 7
    pla
    sta 9
    pla
    sta 1
    pla
    sta 3
    lda 9
    pha
    lda 7
    bne @error
    ldx 5
    lda 1
    sta f:HANDLES,x
    lda 3
    sta f:HANDLES+2,x
    inx
    inx
    inx
    inx
    stx 5
    lda [1]
    sta 9
    ldy #2
    lda [1],y
    sta 11
    lda #0
    clc
    rts
@error:
    sec
    rts
screen_width:
    lda 27
    and #$80
    beq :+
    lda #640
    rts
:
    lda #320
    rts

initialize_port:
    lda f:PORT
    sta 9
    lda f:PORT+2
    sta 11
    lda 27
    and #$ff
    sta [9]
    ldy #24
    lda f:HANDLES+8
    sta [9],y
    iny
    iny
    lda f:HANDLES+10
    sta [9],y
    iny
    iny
    lda f:HANDLES+12
    sta [9],y
    iny
    iny
    lda f:HANDLES+14
    sta [9],y
initialize_port_core:
    ldy #$a8
    lda #0
@zero:
    cpy #$20
    bcs @store
    cpy #$18
    bcs @next
    cpy #0
    beq @defaults
@store:
    sta [9],y
@next:
    dey
    dey
    bpl @zero
@defaults:
    ldy #2
    lda #$2000
    sta [9],y
    iny
    iny
    lda #$e1
    sta [9],y
    iny
    iny
    lda #160
    sta [9],y
    ldy #12
    lda #200
    sta [9],y
    ldy #20
    sta [9],y
    jsr port_width
    ldy #14
    sta [9],y
    ldy #22
    sta [9],y
    lda #$ffff
    ldy #$20
@back_pattern:
    sta [9],y
    iny
    iny
    cpy #$40
    bcc @back_pattern
    ldy #$6a
@pen_mask:
    sta [9],y
    iny
    iny
    cpy #$72
    bcc @pen_mask
    ; InitPort/OpenPort: black foreground and white background.
    ; The cleared foreground is zero; the background is a full color word.
    ldy #$8e
    sta [9],y
    lda #1
    ldy #$44
    sta [9],y
    iny
    iny
    sta [9],y
    ldy #$74
    lda #.loword(phoenix_font_handle)
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    rts
initialize_work:
    lda f:$e100dc
    ora #1
    sta f:$e112cc
    lda f:$e100de
    and #$7fff
    sta f:$e112ce
    lda 29
    sta 9
    stz 11
    ldy #$2fe
    lda #0
@zero:
    sta [9],y
    dey
    dey
    bpl @zero
    ; Preserve the complete master word. System 6 uses bit $0100 to
    ; retain SHGR during QDShutDown; hardware SCBs still use the low byte.
    ldy #8
    lda 27
    sta [9],y
    iny
    iny
    lda 23
    sta [9],y
    ldy #$24
    lda f:PORT
    sta [9],y
    iny
    iny
    lda f:PORT+2
    sta [9],y
    ldy #$28
    lda 25
    bne :+
    lda #160
:
    sta [9],y
.macro work_handle index, offset
    ldy #offset
    lda f:HANDLES+index*4
    sta [9],y
    iny
    iny
    lda f:HANDLES+index*4+2
    sta [9],y
.endmacro
    work_handle 3, $2a
    work_handle 4, $3c
    work_handle 5, $44
    work_handle 3, $50
    work_handle 2, $60
    work_handle 0, $106
    work_handle 1, $10a
    ldy #$100
    lda #1
    sta [9],y
    ldy #$14e
    lda #.loword(phoenix_font_handle)
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    ; Native cursor state uses the second work page. The public record,
    ; image and mask pointers must follow a later SetCursor operation.
    lda #.loword(phoenix_cursor_320)
    sta 1
    lda #4
    sta 3
    lda 27
    bit #$80
    beq :+
    lda #.loword(phoenix_cursor_640)
    sta 1
    lda #3
    sta 3
:
    ldy #$152
    lda #$8000
    sta [9],y
    ldy #$15e
    lda #14
    sta [9],y
    iny
    iny
    lda 3
    sta [9],y
    ldy #$16a
    lda 27
    and #$ff
    sta [9],y
    ldy #$16c
    lda 1
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    ldy #$170
    lda 1
    clc
    adc #4
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    lda 3
    asl a
    asl a
    sta 3
    asl a
    asl a
    asl a
    sec
    sbc 3
    clc
    adc 1
    adc #4
    ldy #$174
    sta [9],y
    iny
    iny
    lda #$ff
    sta [9],y
    rts

initialize_screen:
    ; System 6's no-clear flag retains the visible image during tool handoff.
    ; Apple-ROM API observations show SCBs/palettes still initialize in the
    ; requested mode. Retaining an old 640-mode SCB misrenders a new 320 port.
    ; A hidden SHR display still needs the complete ordinary initialization.
    lda 27
    bit #$0100
    beq @initialize
    sep #$20
.a8
    lda f:$e0c029
    rep #$20
.a16
    and #$80
    bne @configure
@initialize:
    lda #0
    ldx #$2000
@clear:
    sta f:$e10000,x
    inx
    inx
    cpx #$a000
    bcc @clear
@configure:
    sep #$20
.a8
    lda 27
    ldx #199
@scb:
    sta f:$e19d00,x
    dex
    bpl @scb
    lda f:$00c029
    ora #$80
    sta f:$00c029
    rep #$20
.a16
    lda #.loword(initial_palette_320)
    sta 1
    lda 27
    bit #$80
    beq :+
    lda #.loword(initial_palette_640)
    sta 1
:
    lda #$ff
    sta 3
    ldx #0
@palette:
    txa
    and #31
    tay
    lda [1],y
    sta f:$e19e00,x
    inx
    inx
    cpx #512
    bcc @palette
@keep:
    rts
initial_palette_320:
    .word $000, $777, $841, $72c, $00f, $080, $f70, $d00
    .word $fa9, $ff0, $0e0, $4df, $daf, $78f, $ccc, $fff
initial_palette_640:
    .word $000, $f00, $0f0, $fff, $000, $00f, $ff0, $fff
    .word $000, $f00, $0f0, $fff, $000, $00f, $ff0, $fff
release_handles:
    jsl $ff0000+cursor_erase
    lda f:CURSOR_BACKUP
    ora f:CURSOR_BACKUP+2
    beq :+
    lda f:CURSOR_BACKUP+2
    pha
    lda f:CURSOR_BACKUP
    pha
    ldx #$1002
    jsl $e10000
:
    lda f:CURSOR_HANDLE
    ora f:CURSOR_HANDLE+2
    beq :+
    lda f:CURSOR_HANDLE+2
    pha
    lda f:CURSOR_HANDLE
    pha
    ldx #$1002
    jsl $e10000
:
    lda #20
    sta 5
@next:
    ldx 5
    lda f:HANDLES,x
    ora f:HANDLES+2,x
    beq @advance
    lda f:HANDLES+2,x
    pha
    lda f:HANDLES,x
    pha
    ldx #$1002
    jsl $e10000
    ldx 5
    lda #0
    sta f:HANDLES,x
    sta f:HANDLES+2,x
@advance:
    dec 5
    dec 5
    dec 5
    dec 5
    bpl @next
    rts
shutdown_impl:
    enter
    lda 11
    beq @done
    jsr release_handles
    pea 0
    pea 4
    pea 0
    pea 0
    ldx #$0d01
    jsl $e10000
@done:
    lda #0
    finish_call 0
get_port_impl:
    enter
    lda 11
    sta 9
    stz 11
    lda 9
    jeq @not_started
    ldy #$24
    lda [9],y
    sta 23,s
    iny
    iny
    lda [9],y
    sta 25,s
    lda #0
    finish_call 0
@not_started:
    lda #$0402
    finish_call 0
set_port_impl:
    enter
    lda 11
    beq @not_started
    sta 7
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    jsr select_port
    lda #0
    finish_call 4
@not_started:
    lda #$0402
    finish_call 4

.export qd_get_master_scb
.segment "TOOLBOX"
qd_get_master_scb:
    jml $ff0000+master_scb_impl
.segment "EXT_TOOLBOX"
master_scb_impl:
    enter
    lda 11
    sta 9
    stz 11
    lda 9
    beq @not_started
    ldy #8
    lda [9],y
    sta 23,s
    lda #0
    finish_call 0
@not_started:
    lda #$0402
    finish_call 0

.export qd_set_master_scb
.segment "TOOLBOX"
qd_set_master_scb:
    jml $ff0000+set_master_scb_impl
.segment "EXT_TOOLBOX"
set_master_scb_impl:
    enter
    lda 11
    sta 9
    stz 11
    lda 9
    beq @not_started
    ldy #8
    lda 23,s
    sta [9],y
    lda #0
    finish_call 2
@not_started:
    lda #$0402
    finish_call 2

.export qd_close_port, qd_forget_handle
.segment "TOOLBOX"
qd_close_port:
    jml $ff0000+close_port_impl
.segment "EXT_TOOLBOX"
close_port_impl:
    enter
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    stz 7
    lda #$18
    sta 5
@region:
    ldy 5
    lda [9],y
    sta 1
    iny
    iny
    lda [9],y
    sta 3
    ora 1
    beq @next
    lda 3
    pha
    lda 1
    pha
    ldx #$1002
    jsl $e10000
    bcc @clear
    ldx 7
    bne @next
    sta 7
    bra @next
@clear:
    lda #0
    ldy 5
    sta [9],y
    iny
    iny
    sta [9],y
    lda 5
    cmp #$18
    bne @next
    ; Distinct ports may deliberately share one region between both fields.
    ; Closing that port disposes the handle once.
    ldy #$1c
    lda [9],y
    cmp 1
    bne @next
    iny
    iny
    lda [9],y
    cmp 3
    bne @next
    lda #0
    sta [9],y
    dey
    dey
    sta [9],y
@next:
    lda 5
    clc
    adc #4
    sta 5
    cmp #$20
    bcc @region
    lda 7
    finish_call 4

; MM disposal invalidates startup's ownership cache before a master can be
; reused. D+9/11 is the retiring master; preserve all caller registers/status.
qd_forget_handle:
    php
    pha
    phx
    ldx #20
@next:
    lda f:HANDLES,x
    cmp 9
    bne @advance
    lda f:HANDLES+2,x
    cmp 11
    bne @advance
    lda #0
    sta f:HANDLES,x
    sta f:HANDLES+2,x
@advance:
    dex
    dex
    dex
    dex
    bpl @next
    lda f:CURSOR_HANDLE
    cmp 9
    bne :+
    lda f:CURSOR_HANDLE+2
    cmp 11
    bne :+
    lda #0
    sta f:CURSOR_HANDLE
    sta f:CURSOR_HANDLE+2
:
    lda f:CURSOR_BACKUP
    cmp 9
    bne :+
    lda f:CURSOR_BACKUP+2
    cmp 11
    bne :+
    lda #0
    sta f:CURSOR_BACKUP
    sta f:CURSOR_BACKUP+2
    sta f:CURSOR_DRAWN
:
    plx
    pla
    plp
    rtl


.export qd_open_port, qd_init_port
.segment "TOOLBOX"
qd_open_port:
    jml $ff0000+open_port_impl
qd_init_port:
    jml $ff0000+init_port_impl

.macro qd_rom_entry target
    php
    pha
    cld
    lda 1,s
    sta 4,s
    sep #$20
.a8
    lda 3,s
    sta 6,s
    rep #$20
.a16
    tsc
    clc
    adc #3
    tcs
    pla
    plp
    jml $ff0000+target
.endmacro
.segment "ROM_QD_OPEN"
    qd_rom_entry qd_open_port
.segment "ROM_QD_INIT"
    qd_rom_entry qd_init_port
.segment "ROM_QD_SET_PORT_TAIL"
    jml $ff0000+set_port_mid_adapter
.segment "EXT_TOOLBOX"
open_port_impl:
    enter
    lda 11
    jeq port_not_started
    sta 1
    stz 3
    lda 23,s
    sta 9
    lda 25,s
    sta 11
    jsr allocate_region
    jcs port_finish
    stx 5
    sty 7
    jsr allocate_region
    bcc @ready
    pha
    lda 7
    pha
    lda 5
    pha
    ldx #$1002
    jsl $e10000
    pla
    jmp port_finish
@ready:
    phy
    ldy #$1c
    txa
    sta [9],y
    iny
    iny
    pla
    sta [9],y
    ldy #$18
    lda 5
    sta [9],y
    iny
    iny
    lda 7
    sta [9],y
    jmp reset_default_port
init_port_impl:
    enter
    lda 11
    jeq port_not_started
    sta 1
    stz 3
    lda 23,s
    sta 9
    lda 25,s
    sta 11
reset_default_port:
    ldy #8
    lda [1],y
    and #$ff
    sta [9]
    lda 1
    sta 7                       ; WAP survives the region reset helpers.
    jsr initialize_port_core
    jsr reset_port_regions
    bcs port_finish
    jsr select_port
    lda #0
port_finish:
    finish_call 4
port_not_started:
    lda #$0402
    jmp port_finish

; Returns A=error, X=master low, Y=master high, keeping all D-frame locals.
allocate_region:
    pea 0
    pea 0
    pea 0
    pea 10
    ldy #$0a
    lda [1],y
    pha
    pea $0018
    pea 0
    pea 0
    ldx #$0902
    jsl $e10000
    tax
    pla
    tay
    pla
    pha
    phy
    phx
    pla
    plx
    ply
    cmp #1
    rts

reset_port_regions:
    lda #$18
    sta 5
@next:
    ldy 5
    lda [9],y
    sta 1
    iny
    iny
    lda [9],y
    sta 3
    pea 0
    pea 10
    lda 3
    pha
    lda 1
    pha
    ldx #$1902
    jsl $e10000
    bcs @return
    lda [1]
    pha
    ldy #2
    lda [1],y
    sta 3
    pla
    sta 1
    lda #10
    sta [1]
    lda 5
    cmp #$18
    beq @clip
    ldy #2
    lda #0
    sta [1],y
    iny
    iny
    sta [1],y
    iny
    iny
    lda #200
    sta [1],y
    iny
    iny
    jsr port_width
    sta [1],y
    bra @advance
@clip:
    ldy #2
    lda #$8001
    sta [1],y
    iny
    iny
    sta [1],y
    iny
    iny
    lda #$7fff
    sta [1],y
    iny
    iny
    sta [1],y
@advance:
    lda 5
    clc
    adc #4
    sta 5
    cmp #$20
    bcc @next
    lda #0
    clc
@return:
    rts
select_port:
    lda 7
    sta 1
    stz 3
    ldy #$24
    lda 9
    sta [1],y
    iny
    iny
    lda 11
    sta [1],y
.macro cache_pointer source, dest
    ldy #source
    lda [9],y
    pha
    iny
    iny
    lda [9],y
    ldy #dest+2
    sta [1],y
    pla
    dey
    dey
    sta [1],y
.endmacro
    cache_pointer $1c, $2a
    cache_pointer $1c, $50
    cache_pointer $18, $60
    cache_pointer $74, $14e
    ; RAM tools cache LocInfo and portRect at Work+$0C..$23. They may
    ; temporarily narrow the cached rectangle without changing the GrafPort.
    lda 1
    clc
    adc #12
    sta 5
    stz 7
    ldy #22
@cache_geometry:
    lda [9],y
    sta [5],y
    dey
    dey
    bpl @cache_geometry
    rts
port_width:
    lda [9]
    and #$80
    beq :+
    lda #640
    rts
:
    lda #320
    rts

.export qd_get_cursor_adr
.import phoenix_cursor_320, phoenix_cursor_640
.segment "TOOLBOX"
qd_get_cursor_adr:
    jml $ff0000+cursor_adr_impl
.segment "EXT_TOOLBOX"
cursor_adr_impl:
    enter
    lda 11
    sta 9
    stz 11
    lda 9
    beq @mode320
    ldy #$16c
    lda [9],y
    sta 23,s
    iny
    iny
    lda [9],y
    sta 25,s
    ora 23,s
    bne @current
    ldy #8
    lda [9],y
    and #$80
    beq @mode320
    lda #.loword(phoenix_cursor_640)
    bra @result
@mode320:
    lda #.loword(phoenix_cursor_320)
@result:
    sta 23,s
    lda #$ff
    sta 25,s
@current:
    lda #0
    finish_call 0

CURSOR_DRAWN = $e11310
CURSOR_HANDLE = $e11314
CURSOR_BACKUP = $e11318
.segment "TOOLBOX"
.a8
.i8
init_cursor_vector:
    lda #0
    sta f:$e11624
    sta f:$e11625
    ldx #$13
@clear:
    sta f:CURSOR_DRAWN,x
    dex
    bpl @clear
    ldx #3
@copy:
    lda f:$ff0000+restore_cursor_vector,x
    sta f:$e01fd0,x
    dex
    bpl @copy
    rts
restore_cursor_vector:
    .byte $5c
    .addr cursor_restore_vector
    .byte $ff
.a16
.i16

.segment "EXT_TOOLBOX"
; TS2 SetPort has already saved D, selected QD's direct pages and entered
; busy mode. This fixed mid-entry restores that frame before our service.
set_port_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry set_port_mid_call
set_port_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    jsl $ff0000+qd_set_port
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.import qd_pen_normal
.segment "ROM_QD_PEN_NORMAL_TAIL"
    jml $ff0000+pen_normal_mid_adapter
.segment "EXT_TOOLBOX"
pen_normal_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry pen_normal_mid_call
pen_normal_mid_call:
    enter
    lda 11
    jsl $ff0000+qd_pen_normal
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 0

.import qd_port_property
.segment "ROM_QD_PEN_MASK_TAIL"
    jml $ff0000+pen_mask_mid_adapter
.segment "EXT_TOOLBOX"
pen_mask_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry pen_mask_mid_call
pen_mask_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$3204
    jsl $ff0000+qd_port_property
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.segment "ROM_QD_PEN_STATE_TAIL"
    jml $ff0000+pen_state_mid_adapter
.segment "EXT_TOOLBOX"
pen_state_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry pen_state_mid_call
pen_state_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$2a04
    jsl $ff0000+qd_port_property
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.import qd_port_geometry
.segment "ROM_QD_PORT_SIZE_TAIL"
    jml $ff0000+port_size_mid_adapter
.segment "EXT_TOOLBOX"
port_size_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry port_size_mid_call
port_size_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$2104
    jsl $ff0000+qd_port_geometry
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4
port_move_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry port_move_mid_call
port_move_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$2204
    jsl $ff0000+qd_port_geometry
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.segment "ROM_QD_PORT_MOVE_TAIL"
    jml $ff0000+port_move_mid_adapter

.segment "EXT_TOOLBOX"
port_origin_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry port_origin_mid_call
port_origin_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$2304
    jsl $ff0000+qd_port_geometry
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.segment "ROM_QD_PORT_ORIGIN_TAIL"
    jml $ff0000+port_origin_mid_adapter

.import qd_solid_pattern
.segment "ROM_QD_SOLID_BACK_TAIL"
    jml $ff0000+solid_back_mid_adapter
.segment "ROM_QD_SOLID_PEN_TAIL"
    jml $ff0000+solid_pen_mid_adapter
.segment "EXT_TOOLBOX"
solid_pen_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry solid_pen_mid_call
solid_back_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry solid_back_mid_call
solid_back_mid_call:
    enter
    ldx #$3804
    bra solid_mid_call
solid_pen_mid_call:
    enter
    ldx #$3704
solid_mid_call:
    lda 23
    pha
    lda 11
    jsl $ff0000+qd_solid_pattern
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 2

.import qd_set_port_loc
.segment "ROM_QD_PORT_LOC_TAIL"
    jml $ff0000+port_loc_mid_adapter
.segment "ROM_FAST_DRAW"
port_loc_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry port_loc_mid_call
port_loc_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    jsl $ff0000+qd_set_port_loc
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.import qd_set_port_rect
.segment "ROM_QD_PORT_RECT_TAIL"
    jml $ff0000+port_rect_mid_adapter
.segment "ROM_FAST_DRAW"
port_rect_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry port_rect_mid_call
port_rect_mid_call:
    enter
    lda 25
    pha
    lda 23
    pha
    lda 11
    jsl $ff0000+qd_set_port_rect
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 4

.import qd_pen_visibility
.segment "ROM_QD_HIDE_PEN_TAIL"
    jml $fe0000+hide_pen_mid_adapter
.segment "TOOLBOX"
hide_pen_mid_call:
    jml $fe0000+hide_pen_mid_impl
.segment "ROM_QD_HIDE_PEN_IMPL"
.a16
.i16
; System 6 HidePen has saved D, selected QD's WAP, entered busy mode and
; masked its scanline flags before tail-entering FE:15C6. Consume precisely
; that native frame and its dispatcher RTL; HidePen has no public arguments.
hide_pen_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry hide_pen_mid_call
hide_pen_mid_impl:
    enter
    lda 11
    ldx #$2704
    jsl $ff0000+qd_pen_visibility
    sta 5
    jsl $ff0000+dec_busy_flag
    lda 5
    finish_call 0

.import qd_make_solid_pattern
.segment "ROM_QD_SOLID_PATTERN_TAIL"
    jml $ff0000+make_solid_mid_adapter
.segment "ROM_QD_PROPERTIES"
make_solid_mid_adapter:
    tdc
    tax
    pld
    txa
    qd_rom_entry make_solid_mid_call
make_solid_mid_call:
    enter
    lda 27
    pha
    lda 25
    pha
    lda 23
    pha
    lda 11
    ldx #$3904
    jsl $ff0000+qd_make_solid_pattern
    pha
    jsl $ff0000+dec_busy_flag
    pla
    finish_call 6
