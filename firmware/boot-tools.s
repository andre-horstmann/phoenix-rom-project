.setcpu "65816"
.macpack longbranch
.export rom_tool_boot, init_tool_tables, mm_boot_init, misc_boot_init
.import init_handles, init_interrupt_vectors, init_dispatch_vectors
.import read_time_hex, write_time_hex, new_handle, ptr_to_hand, unpack_bytes, dispose_all, dispose_handle
.import set_heartbeat, del_heartbeat, clr_heartbeat, int_source
.import get_irq_enable, get_tick_address, set_vector, get_vector
.import init_user_ids, get_new_id, delete_id, status_id
.import unsupported_tool, set_ts_ptr, init_locator_tables
.import init_scheduler, sch_boot_init, sch_add_task, sch_flush
.import init_desk_manager
.import read_bparam, read_bram, write_bparam, write_bram, init_bram_cache
.import set_wap, get_wap
.import sys_fail_mgr
.import init_misc_state, misc_start_up, misc_shut_down, misc_status
.import em_set_event_mask
.import em_post_event, em_fake_mouse
.import em_start_up, em_shut_down, em_status, em_do_windows, em_reset, em_boot_init
.import qd_region_query
.import em_get_event, em_mouse_query, em_flush_events, em_set_switch
.import fix_multiply, fix_round, divide_word, fix_ratio
.import em_time_query, read_mouse, set_mouse_mode
.import qd_init_cursor
.import qd_draw_char, qd_draw_string, qd_draw_cstring, qd_draw_text
.import qd_move, qd_pen_visibility
.import qd_scroll_rect, qd_paint_pixels
.import qd_pp_to_port
.import qd_pen_normal
.import qd_system_font
.import qd_set_int_use
.import qd_inflate_text_buffer
.import qd_round_rect
.import qd_rectangle
.import qd_region_boolean
.import qd_init_color_table, qd_set_color_table, qd_get_color_table
.import qd_set_color_entry, qd_get_color_entry
.import qd_set_scb, qd_get_scb, qd_set_all_scbs, qd_clear_screen
.import qd_graf_on, qd_graf_off, qd_standard_scb
.import qd_get_address, qd_random_gate
.import dec_to_int, dec_to_long
.import purge_handle, check_handle
.import qd_string_width, qd_cstring_width, qd_text_width
.import qd_get_rom_font
.import qd_char_bounds, qd_char_width
.import qd_port_property
.import qd_get_font_info
.import qd_line
.import qd_render_region
.import qd_solid_pattern, qd_make_solid_pattern
.import qd_rect_math
.import qd_port_geometry, qd_port_clip, qd_offset_rgn
.import qd_set_port_loc, qd_get_port_loc, qd_set_port_rect, qd_get_port_rect
.import qd_rect_rgn, qd_set_rect_rgn, qd_empty_rgn, qd_copy_rgn
.import qd_new_rgn, qd_dispose_rgn
.import qd_show_cursor, qd_hide_cursor, qd_obscure_cursor
.import qd_set_cursor
.import qd_get_cursor_adr
.import qd_open_port, qd_init_port
.import qd_close_port
.import qd_get_master_scb, qd_set_master_scb
.import init_qd_state, qd_start_up, qd_shut_down, qd_get_port, qd_set_port
.import unavailable_tool_version, qd_version, tl_version, wind_status, qd_status
.import int_to_dec, int_to_hex
.import find_handle, mm_start_up, mm_shut_down
.import get_handle_size, hand_to_hand, block_move, total_mem, free_mem, real_free_mem, max_block
.import add_oom, remove_oom
.import init_text_globals, set_text_globals, get_text_globals
.import set_text_device, get_text_device, init_text_device
.import h_unlock, h_lock, h_lock_all, set_purge, set_handle_id, purge_all
.import long_multiply
.import long_divide, multiply, im_boot_init, hex_it
.import hand_to_ptr
.import sane_fpt, sound_fpt, hi_word
.import sys_beep
.import realloc_handle
.import fw_entry, compact_mem, set_handle_size

TOOL_TABLE = $e103c0
USER_TABLE = $e103c4
WORK_TABLE = $e103c8
USER_WORK = $e103cc
WORK_AREAS = $e11280

.segment "TOOLBOX"
; Private native-mode compatibility entry used by START.GS.OS. Boot only
; the tool sets actually supplied by Phoenix, preserving the bootstrap's
; previously registered heartbeat tasks, tick count and hardware enables.
.a8
.i8
rom_tool_boot:
    php
    sei
    cld
    rep #$30
.a16
.i16
    pha
    phx
    phy
    phd
    phb
    lda #0
    tcd
    sep #$30
.a8
.i8
    pha
    plb
    jsl $ff0000+init_bram_cache
    jsr init_tool_tables
    jsr init_dispatch_vectors
    jsr init_handles
    jsr init_user_ids
    jsr init_misc_state
    jsr init_scheduler
    jsr init_desk_manager
    jsr init_qd_state
    jsr init_text_globals
    jsr init_interrupt_vectors
    rep #$30
.a16
.i16
    plb
    pld
    ply
    plx
    pla
    lda #0
    plp
    clc
    rtl

; The public BootInit calls have no parameters or result area. The memory
; manager reset invalidates old allocations; MiscBootInit rebuilds vectors
; and resets the ID registry without deleting previously installed heartbeats.
.a16
.i16
mm_boot_init:
    php
    sei
    cld
    phx
    sep #$30
.a8
.i8
    jsr init_handles
    rep #$30
.a16
.i16
    plx
    plp
    lda #0
    clc
    rtl
misc_boot_init:
    php
    sei
    cld
    phx
    sep #$30
.a8
.i8
    jsr init_interrupt_vectors
    jsr init_user_ids
    jsr init_misc_state
    rep #$30
.a16
.i16
    plx
    plp
    lda #0
    clc
    rtl

.a8
.i8
init_tool_tables:
    jsr init_locator_tables
    lda #<rom_tpt
    sta f:TOOL_TABLE
    lda #>rom_tpt
    sta f:TOOL_TABLE+1
    lda #$ff
    sta f:TOOL_TABLE+2
    lda #0
    sta f:TOOL_TABLE+3
    ldx #3
@clear_users:
    sta f:USER_TABLE,x
    sta f:USER_WORK,x
    dex
    bpl @clear_users
    ldx #59
@clear_work:
    sta f:WORK_AREAS,x
    dex
    bpl @clear_work
    ; WAPT slot zero is reserved; only TPT/FPT have a count in slot zero.
    lda #<WORK_AREAS
    sta f:WORK_TABLE
    lda #>WORK_AREAS
    sta f:WORK_TABLE+1
    lda #$e1
    sta f:WORK_TABLE+2
    lda #0
    sta f:WORK_TABLE+3
    rts

; Public Toolbox Reference v2, Appendix A: TPT pointers are ordinary
; addresses; FPT entries are four-byte routine addresses MINUS ONE.
; This is a sparse implementation. Holes trap; no missing ROM tool is
; advertised as initialized and no application StartUp is claimed here.
rom_tpt:
    .dword 15
    .dword $ff0000+locator_fpt, $ff0000+memory_fpt, $fe0000+misc_fpt
    .dword $ff0000+quickdraw_fpt, 0, $ff0000+event_fpt, $ff0000+scheduler_fpt
    .dword $fe0000+sound_fpt, 0, $fe0000+sane_fpt, $ff0000+integer_fpt
    .dword $ff0000+text_fpt, 0, $ff0000+window_fpt
locator_fpt:
    .dword $0e
    .repeat $0d, index
        .if index+1 = 1
            .dword $ff0000+rom_tool_boot-1
        .elseif index+1 = $04
            .dword $ff0000+tl_version-1
        .elseif index+1 = $0a
            .dword $ff0000+set_ts_ptr-1
        .elseif index+1 = $0c
            .dword $ff0000+get_wap-1
        .elseif index+1 = $0d
            .dword $ff0000+set_wap-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat
memory_fpt:
    .dword $31
    .repeat $30, index
        .if index+1 = 1
            .dword $ff0000+mm_boot_init-1
        .elseif index+1 = $02
            .dword $ff0000+mm_start_up-1
        .elseif index+1 = $03
            .dword $ff0000+mm_shut_down-1
        .elseif index+1 = $09
            .dword $ff0000+new_handle-1
        .elseif index+1 = $0a
            .dword $ff0000+realloc_handle-1
        .elseif index+1 = $0c
            .dword $ff0000+add_oom-1
        .elseif index+1 = $0d
            .dword $ff0000+remove_oom-1
        .elseif index+1 = $10
            .dword $ff0000+dispose_handle-1
        .elseif index+1 = $11
            .dword $ff0000+dispose_all-1
        .elseif index+1 = $12
            .dword $ff0000+purge_handle-1
        .elseif index+1 = $13
            .dword $ff0000+purge_all-1
        .elseif index+1 = $18
            .dword $ff0000+get_handle_size-1
        .elseif index+1 = $19
            .dword $ff0000+set_handle_size-1
        .elseif index+1 = $1a
            .dword $ff0000+find_handle-1
        .elseif index+1 = $1b
            .dword $ff0000+free_mem-1
        .elseif index+1 = $1c
            .dword $ff0000+max_block-1
        .elseif index+1 = $1d
            .dword $ff0000+total_mem-1
        .elseif index+1 = $1e
            .dword $ff0000+check_handle-1
        .elseif index+1 = $1f
            .dword $ff0000+compact_mem-1
        .elseif index+1 = $20
            .dword $ff0000+h_lock-1
        .elseif index+1 = $21 .or index+1 = $23 .or index+1 = $25
            .dword $ff0000+h_lock_all-1
        .elseif index+1 = $22
            .dword $ff0000+h_unlock-1
        .elseif index+1 = $24
            .dword $ff0000+set_purge-1
        .elseif index+1 = $28
            .dword $ff0000+ptr_to_hand-1
        .elseif index+1 = $29
            .dword $ff0000+hand_to_ptr-1
        .elseif index+1 = $2a
            .dword $ff0000+hand_to_hand-1
        .elseif index+1 = $2b
            .dword $ff0000+block_move-1
        .elseif index+1 = $2f
            .dword $ff0000+real_free_mem-1
        .elseif index+1 = $30
            .dword $ff0000+set_handle_id-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat
.segment "ROM_MISC_FPT"
misc_fpt:
    .dword $34
    .repeat $33, index
        .if index+1 = 1
            .dword $ff0000+misc_boot_init-1
        .elseif index+1 = 2
            .dword $ff0000+misc_start_up-1
        .elseif index+1 = 3
            .dword $ff0000+misc_shut_down-1
        .elseif index+1 = 6
            .dword $ff0000+misc_status-1
        .elseif index+1 = $2c
            .dword $ff0000+sys_beep-1
        .elseif index+1 = $09
            .dword $ff0000+write_bram-1
        .elseif index+1 = $0b
            .dword $ff0000+write_bparam-1
        .elseif index+1 = $0a
            .dword $ff0000+read_bram-1
        .elseif index+1 = $0c
            .dword $ff0000+read_bparam-1
        .elseif index+1 = $0d
            .dword $ff0000+read_time_hex-1
        .elseif index+1 = $0e
            .dword $ff0000+write_time_hex-1
        .elseif index+1 = $10
            .dword $ff0000+set_vector-1
        .elseif index+1 = $11
            .dword $ff0000+get_vector-1
        .elseif index+1 = $12
            .dword $ff0000+set_heartbeat-1
        .elseif index+1 = $13
            .dword $ff0000+del_heartbeat-1
        .elseif index+1 = $14
            .dword $ff0000+clr_heartbeat-1
        .elseif index+1 = $15
            .dword $ff0000+sys_fail_mgr-1
        .elseif index+1 = $16
            .dword $ff0000+get_tick_address-1
        .elseif index+1 = $20
            .dword $ff0000+get_new_id-1
        .elseif index+1 = $21
            .dword $ff0000+delete_id-1
        .elseif index+1 = $22
            .dword $ff0000+status_id-1
        .elseif index+1 = $23
            .dword $ff0000+int_source-1
        .elseif index+1 = $24
            .dword $ff0000+fw_entry-1
        .elseif index+1 = $19
            .dword $ff0000+set_mouse_mode-1
        .elseif index+1 = $17 .or index+1 = $33
            .dword $ff0000+read_mouse-1
        .elseif index+1 = $25
            .dword $ff0000+em_time_query-1
        .elseif index+1 = $27
            .dword $ff0000+unpack_bytes-1
        .elseif index+1 = $29
            .dword $ff0000+get_irq_enable-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

.segment "TOOLBOX"
scheduler_fpt:
    .dword $0b
    .repeat $0a, index
        .if index+1 = 1
            .dword $ff0000+sch_boot_init-1
        .elseif index+1 = $09
            .dword $ff0000+sch_add_task-1
        .elseif index+1 = $0a
            .dword $ff0000+sch_flush-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

integer_fpt:
    .dword $2b
    .repeat $2a, index
        .if index+1 = $01
            .dword $ff0000+im_boot_init-1
        .elseif index+1 = $09
            .dword $ff0000+multiply-1
        .elseif index+1 = $0a .or index+1 = $0b
            .dword $ff0000+divide_word-1
        .elseif index+1 = $13
            .dword $ff0000+fix_round-1
        .elseif index+1 = $0e
            .dword $ff0000+fix_ratio-1
        .elseif index+1 = $0f
            .dword $ff0000+fix_multiply-1
        .elseif index+1 = $0c
            .dword $ff0000+long_multiply-1
        .elseif index+1 = $0d
            .dword $ff0000+long_divide-1
        .elseif index+1 = $2a
            .dword $ff0000+hex_it-1
        .elseif index+1 = $28
            .dword $ff0000+dec_to_int-1
        .elseif index+1 = $29
            .dword $ff0000+dec_to_long-1
        .elseif index+1 = $22 .or index+1 = $23
            .dword $ff0000+int_to_hex-1
        .elseif index+1 = $18 .or index+1 = $19
            .dword $ff0000+hi_word-1
        .elseif index+1 = $26
            .dword $ff0000+int_to_dec-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

quickdraw_fpt:
    .dword $d9
    .repeat $d8, index
        .if index+1 = 2
            .dword $ff0000+qd_start_up-1
        .elseif index+1 = 3
            .dword $ff0000+qd_shut_down-1
        .elseif index+1 = 9
            .dword $ff0000+qd_get_address-1
        .elseif index+1 = $0a
            .dword $ff0000+qd_graf_on-1
        .elseif index+1 = $0b
            .dword $ff0000+qd_graf_off-1
        .elseif index+1 = $0c
            .dword $ff0000+qd_standard_scb-1
        .elseif index+1 = $0d
            .dword $ff0000+qd_init_color_table-1
        .elseif index+1 = $0e
            .dword $ff0000+qd_set_color_table-1
        .elseif index+1 = $0f
            .dword $ff0000+qd_get_color_table-1
        .elseif index+1 = $10
            .dword $ff0000+qd_set_color_entry-1
        .elseif index+1 = $11
            .dword $ff0000+qd_get_color_entry-1
        .elseif index+1 = $12
            .dword $ff0000+qd_set_scb-1
        .elseif index+1 = $13
            .dword $ff0000+qd_get_scb-1
        .elseif index+1 = $14
            .dword $ff0000+qd_set_all_scbs-1
        .elseif index+1 = $15
            .dword $ff0000+qd_clear_screen-1
        .elseif index+1 = $16
            .dword $ff0000+qd_set_master_scb-1
        .elseif index+1 = $17
            .dword $ff0000+qd_get_master_scb-1
        .elseif index+1 = $18
            .dword $ff0000+qd_open_port-1
        .elseif index+1 = $19
            .dword $ff0000+qd_init_port-1
        .elseif index+1 = $1a
            .dword $ff0000+qd_close_port-1
        .elseif index+1 = $1b
            .dword $ff0000+qd_set_port-1
        .elseif index+1 = $1c
            .dword $ff0000+qd_get_port-1
        .elseif index+1 = $1d
            .dword $ff0000+qd_set_port_loc-1
        .elseif index+1 = $1e
            .dword $ff0000+qd_get_port_loc-1
        .elseif index+1 = $1f
            .dword $ff0000+qd_set_port_rect-1
        .elseif index+1 = $20
            .dword $ff0000+qd_get_port_rect-1
        .elseif index+1 >= $21 .and index+1 <= $23
            .dword $ff0000+qd_port_geometry-1
        .elseif (index+1 >= $24 .and index+1 <= $26) .or index+1 = $b4 .or index+1 = $b5
            .dword $ff0000+qd_port_clip-1
        .elseif index+1 = $6f
            .dword $ff0000+qd_offset_rgn-1
        .elseif index+1 = $86 .or index+1 = $87
            .dword $ff0000+qd_random_gate-1
        .elseif (index+1 >= $4a .and index+1 <= $52) .or (index+1 >= $80 .and index+1 <= $85)
            .dword $ff0000+qd_rect_math-1
        .elseif index+1 >= $7a .and index+1 <= $7d
            .dword $ff0000+qd_render_region-1
        .elseif index+1 >= $c6 .and index+1 <= $c9
            .dword $ff0000+qd_port_property-1
        .elseif index+1 = $3c .or index+1 = $3d
            .dword $ff0000+qd_line-1
        .elseif index+1 = $3a
            .dword $ff0000+qd_port_property-1
        .elseif index+1 = $3b
            .dword $ff0000+qd_move-1
        .elseif index+1 = $27 .or index+1 = $28
            .dword $ff0000+qd_pen_visibility-1
        .elseif index+1 = $37 .or index+1 = $38
            .dword $ff0000+qd_solid_pattern-1
        .elseif index+1 = $39
            .dword $ff0000+qd_make_solid_pattern-1
        .elseif index+1 = $36
            .dword $ff0000+qd_pen_normal-1
        .elseif index+1 >= $5d .and index+1 <= $61
            .dword $ff0000+qd_round_rect-1
        .elseif index+1 >= $53 .and index+1 <= $57
            .dword $ff0000+qd_rectangle-1
        .elseif index+1 = $67
            .dword $ff0000+qd_new_rgn-1
        .elseif index+1 = $68
            .dword $ff0000+qd_dispose_rgn-1
        .elseif index+1 = $69
            .dword $ff0000+qd_copy_rgn-1
        .elseif index+1 = $6a
            .dword $ff0000+qd_empty_rgn-1
        .elseif index+1 = $6b
            .dword $ff0000+qd_set_rect_rgn-1
        .elseif index+1 = $6c
            .dword $ff0000+qd_rect_rgn-1
        .elseif index+1 >= $71 .and index+1 <= $74
            .dword $ff0000+qd_region_boolean-1
        .elseif index+1 = $75 .or index+1 = $78
            .dword $ff0000+qd_region_query-1
        .elseif index+1 = $8e
            .dword $ff0000+qd_set_cursor-1
        .elseif index+1 = $8f
            .dword $ff0000+qd_get_cursor_adr-1
        .elseif index+1 = $90
            .dword $ff0000+qd_hide_cursor-1
        .elseif index+1 = $91
            .dword $ff0000+qd_show_cursor-1
        .elseif index+1 = $92
            .dword $ff0000+qd_obscure_cursor-1
        .elseif index+1 = $29 .or index+1 = $2a .or index+1 = $2b .or index+1 = $2c .or index+1 = $2d .or index+1 = $2e .or index+1 = $2f .or index+1 = $30 .or index+1 = $31 .or index+1 = $32 .or index+1 = $33 .or index+1 = $34 .or index+1 = $35 .or index+1 = $3e .or index+1 = $3f .or index+1 = $40 .or index+1 = $41 .or index+1 = $42 .or index+1 = $43 .or index+1 = $44 .or index+1 = $45 .or index+1 = $46 .or index+1 = $47 .or index+1 = $48 .or index+1 = $49 .or index+1 = $94 .or index+1 = $95 .or index+1 = $98 .or index+1 = $99 .or index+1 = $9a .or index+1 = $9b .or index+1 = $9c .or index+1 = $9d .or index+1 = $9e .or index+1 = $9f .or index+1 = $a0 .or index+1 = $a1 .or index+1 = $a2 .or index+1 = $a3 .or index+1 = $d0 .or index+1 = $d1 .or index+1 = $d2 .or index+1 = $d3 .or index+1 = $d4 .or index+1 = $d5
            .dword $ff0000+qd_port_property-1
        .elseif index+1 = $ca
            .dword $ff0000+qd_init_cursor-1
        .elseif index+1 = $7e
            .dword $ff0000+qd_scroll_rect-1
        .elseif index+1 = $7f
            .dword $ff0000+qd_paint_pixels-1
        .elseif index+1 = $b2 .or index+1 = $b3
            .dword $ff0000+qd_system_font-1
        .elseif index+1 = $b6
            .dword $ff0000+qd_set_int_use-1
        .elseif index+1 = $d7
            .dword $ff0000+qd_inflate_text_buffer-1
        .elseif index+1 = $d6
            .dword $ff0000+qd_pp_to_port-1
        .elseif index+1 = $d8
            .dword $ff0000+qd_get_rom_font-1
        .elseif index+1 = $a4
            .dword $ff0000+qd_draw_char-1
        .elseif index+1 = $a5
            .dword $ff0000+qd_draw_string-1
        .elseif index+1 = $a6
            .dword $ff0000+qd_draw_cstring-1
        .elseif index+1 = $a7
            .dword $ff0000+qd_draw_text-1
        .elseif index+1 = $a8
            .dword $ff0000+qd_char_width-1
        .elseif index+1 = $a9
            .dword $ff0000+qd_string_width-1
        .elseif index+1 = $aa
            .dword $ff0000+qd_cstring_width-1
        .elseif index+1 = $ab
            .dword $ff0000+qd_text_width-1
        .elseif index+1 = $ac
            .dword $ff0000+qd_char_bounds-1
        .elseif index+1 = $96
            .dword $ff0000+qd_get_font_info-1
        .elseif index+1 = 4
            .dword $ff0000+qd_version-1
        .elseif index+1 = 6
            .dword $ff0000+qd_status-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

; Only the status query is implemented; other window operations stop.
window_fpt:
    .dword 7
    .repeat 6, index
        .if index+1 = 4
            .dword $ff0000+unavailable_tool_version-1
        .elseif index+1 = 6
            .dword $ff0000+wind_status-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

text_fpt:
    .dword $16
    .repeat $15, index
        .if index+1 >= 9 .and index+1 <= $0b
            .dword $ff0000+set_text_globals-1
        .elseif index+1 >= $0c .and index+1 <= $0e
            .dword $ff0000+get_text_globals-1
        .elseif index+1 >= $0f .and index+1 <= $11
            .dword $ff0000+set_text_device-1
        .elseif index+1 = $15
            .dword $ff0000+init_text_device-1
        .elseif index+1 >= $12 .and index+1 <= $14
            .dword $ff0000+get_text_device-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat

event_fpt:
    .dword $1a
    .repeat $19, index
        .if index+1 = 1
            .dword $ff0000+em_boot_init-1
        .elseif index+1 = 2
            .dword $ff0000+em_start_up-1
        .elseif index+1 = 3
            .dword $ff0000+em_shut_down-1
        .elseif index+1 = 4
            .dword $ff0000+tl_version-1
        .elseif index+1 = 5
            .dword $ff0000+em_reset-1
        .elseif index+1 = 6
            .dword $ff0000+em_status-1
        .elseif index+1 = $0a .or index+1 = $0b .or index+1 = $16 .or index+1 = $17
            .dword $ff0000+em_get_event-1
        .elseif index+1 >= $0c .and index+1 <= $0f
            .dword $ff0000+em_mouse_query-1
        .elseif index+1 = $13
            .dword $ff0000+em_set_switch-1
        .elseif index+1 = $15
            .dword $ff0000+em_flush_events-1
        .elseif index+1 >= $10 .and index+1 <= $12
            .dword $ff0000+em_time_query-1
        .elseif index+1 = $14
            .dword $ff0000+em_post_event-1
        .elseif index+1 = $18
            .dword $ff0000+em_set_event_mask-1
        .elseif index+1 = $19
            .dword $ff0000+em_fake_mouse-1
        .elseif index+1 = 9
            .dword $ff0000+em_do_windows-1
        .else
            .dword $ff0000+unsupported_tool-1
        .endif
    .endrepeat
