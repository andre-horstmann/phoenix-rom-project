# ROM API status — version 2.0

Generated from the linked ROM tables with `make api-status`.

This is the initial ROM dispatch inventory. An entry with a handler
may implement only a subset or a status query. It is not evidence of
complete Apple Toolbox semantics. GS/OS can install additional or
replacement RAM toolsets through the public Tool Locator.

A selector is written as `$functiontool`, for example `$0902`.

| Toolset | ROM slots with handlers | Unsupported ROM slots | Unavailable version queries |
|---|---:|---:|---:|
| $01 Tool Locator | 5 | 8 | 0 |
| $02 Memory Manager | 31 | 17 | 0 |
| $03 Miscellaneous Tools | 29 | 22 | 0 |
| $04 QuickDraw II | 163 | 53 | 0 |
| $05 Desk Manager | No initial ROM table | — | — |
| $06 Event Manager | 23 | 2 | 0 |
| $07 Scheduler | 3 | 7 | 0 |
| $08 Sound Tools | 18 | 2 | 0 |
| $09 ADB Tools | No initial ROM table | — | — |
| $0A SANE | 6 | 4 | 1 |
| $0B Integer Math | 17 | 25 | 0 |
| $0C Text Tools | 13 | 8 | 0 |
| $0D Serial I/O | No initial ROM table | — | — |
| $0E Window Manager | 1 | 4 | 1 |

Toolsets numbered $0F and above have no slot in the initial ROM TPT.
This includes disk-supplied managers used by GS/OS. A missing initial
ROM table does not mean the corresponding System 6 RAM tool cannot run.

Unsupported version/status calls normally return `funcNotFoundErr`
($0002). Other unknown parameter frames can enter a diagnostic stop.
Unadvertised function numbers are also unsupported. See
[known incompatibilities](INCOMPATIBILITIES.md) for behavioral limits.

## $01 Tool Locator

Unsupported selectors: `$0201`, `$0301`, `$0501`, `$0601`, `$0701`, `$0801`, `$0901`, `$0B01`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0101 | `rom_tool_boot` | ROM handler; scope is partial |
| $0201 | `unsupported_tool` | Unsupported ROM slot |
| $0301 | `unsupported_tool` | Unsupported ROM slot |
| $0401 | `tl_version` | ROM handler; scope is partial |
| $0501 | `unsupported_tool` | Unsupported ROM slot |
| $0601 | `unsupported_tool` | Unsupported ROM slot |
| $0701 | `unsupported_tool` | Unsupported ROM slot |
| $0801 | `unsupported_tool` | Unsupported ROM slot |
| $0901 | `unsupported_tool` | Unsupported ROM slot |
| $0A01 | `set_ts_ptr` | ROM handler; scope is partial |
| $0B01 | `unsupported_tool` | Unsupported ROM slot |
| $0C01 | `get_wap` | ROM handler; scope is partial |
| $0D01 | `set_wap` | ROM handler; scope is partial |

## $02 Memory Manager

Unsupported selectors: `$0402`, `$0502`, `$0602`, `$0702`, `$0802`, `$0B02`, `$0E02`, `$0F02`, `$1402`, `$1502`, `$1602`, `$1702`, `$2602`, `$2702`, `$2C02`, `$2D02`, `$2E02`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0102 | `mm_boot_init` | ROM handler; scope is partial |
| $0202 | `mm_start_up` | ROM handler; scope is partial |
| $0302 | `mm_shut_down` | ROM handler; scope is partial |
| $0402 | `unsupported_tool` | Unsupported ROM slot |
| $0502 | `unsupported_tool` | Unsupported ROM slot |
| $0602 | `unsupported_tool` | Unsupported ROM slot |
| $0702 | `unsupported_tool` | Unsupported ROM slot |
| $0802 | `unsupported_tool` | Unsupported ROM slot |
| $0902 | `new_handle` | ROM handler; scope is partial |
| $0A02 | `realloc_handle` | ROM handler; scope is partial |
| $0B02 | `unsupported_tool` | Unsupported ROM slot |
| $0C02 | `add_oom` | ROM handler; scope is partial |
| $0D02 | `remove_oom` | ROM handler; scope is partial |
| $0E02 | `unsupported_tool` | Unsupported ROM slot |
| $0F02 | `unsupported_tool` | Unsupported ROM slot |
| $1002 | `dispose_handle` | ROM handler; scope is partial |
| $1102 | `dispose_all` | ROM handler; scope is partial |
| $1202 | `purge_handle` | ROM handler; scope is partial |
| $1302 | `purge_all` | ROM handler; scope is partial |
| $1402 | `unsupported_tool` | Unsupported ROM slot |
| $1502 | `unsupported_tool` | Unsupported ROM slot |
| $1602 | `unsupported_tool` | Unsupported ROM slot |
| $1702 | `unsupported_tool` | Unsupported ROM slot |
| $1802 | `get_handle_size` | ROM handler; scope is partial |
| $1902 | `set_handle_size` | ROM handler; scope is partial |
| $1A02 | `find_handle` | ROM handler; scope is partial |
| $1B02 | `free_mem`, `real_free_mem` | ROM handler; scope is partial |
| $1C02 | `max_block` | ROM handler; scope is partial |
| $1D02 | `total_mem` | ROM handler; scope is partial |
| $1E02 | `check_handle` | ROM handler; scope is partial |
| $1F02 | `compact_mem` | ROM handler; scope is partial |
| $2002 | `h_lock` | ROM handler; scope is partial |
| $2102 | `h_lock_all` | ROM handler; scope is partial |
| $2202 | `h_unlock` | ROM handler; scope is partial |
| $2302 | `h_lock_all` | ROM handler; scope is partial |
| $2402 | `set_purge` | ROM handler; scope is partial |
| $2502 | `h_lock_all` | ROM handler; scope is partial |
| $2602 | `unsupported_tool` | Unsupported ROM slot |
| $2702 | `unsupported_tool` | Unsupported ROM slot |
| $2802 | `ptr_to_hand` | ROM handler; scope is partial |
| $2902 | `hand_to_ptr` | ROM handler; scope is partial |
| $2A02 | `hand_to_hand` | ROM handler; scope is partial |
| $2B02 | `block_move` | ROM handler; scope is partial |
| $2C02 | `unsupported_tool` | Unsupported ROM slot |
| $2D02 | `unsupported_tool` | Unsupported ROM slot |
| $2E02 | `unsupported_tool` | Unsupported ROM slot |
| $2F02 | `free_mem`, `real_free_mem` | ROM handler; scope is partial |
| $3002 | `set_handle_id` | ROM handler; scope is partial |

## $03 Miscellaneous Tools

Unsupported selectors: `$0403`, `$0503`, `$0703`, `$0803`, `$0F03`, `$1803`, `$1A03`, `$1B03`, `$1C03`, `$1D03`, `$1E03`, `$1F03`, `$2603`, `$2803`, `$2A03`, `$2B03`, `$2D03`, `$2E03`, `$2F03`, `$3003`, `$3103`, `$3203`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0103 | `misc_boot_init` | ROM handler; scope is partial |
| $0203 | `misc_start_up` | ROM handler; scope is partial |
| $0303 | `misc_shut_down` | ROM handler; scope is partial |
| $0403 | `unsupported_tool` | Unsupported ROM slot |
| $0503 | `unsupported_tool` | Unsupported ROM slot |
| $0603 | `misc_status` | ROM handler; scope is partial |
| $0703 | `unsupported_tool` | Unsupported ROM slot |
| $0803 | `unsupported_tool` | Unsupported ROM slot |
| $0903 | `write_bram` | ROM handler; scope is partial |
| $0A03 | `read_bram` | ROM handler; scope is partial |
| $0B03 | `write_bparam` | ROM handler; scope is partial |
| $0C03 | `read_bparam` | ROM handler; scope is partial |
| $0D03 | `read_time_hex` | ROM handler; scope is partial |
| $0E03 | `write_time_hex` | ROM handler; scope is partial |
| $0F03 | `unsupported_tool` | Unsupported ROM slot |
| $1003 | `set_vector` | ROM handler; scope is partial |
| $1103 | `get_vector` | ROM handler; scope is partial |
| $1203 | `set_heartbeat` | ROM handler; scope is partial |
| $1303 | `del_heartbeat` | ROM handler; scope is partial |
| $1403 | `clr_heartbeat` | ROM handler; scope is partial |
| $1503 | `sys_fail_mgr` | ROM handler; scope is partial |
| $1603 | `get_tick_address` | ROM handler; scope is partial |
| $1703 | `read_mouse` | ROM handler; scope is partial |
| $1803 | `unsupported_tool` | Unsupported ROM slot |
| $1903 | `set_mouse_mode` | ROM handler; scope is partial |
| $1A03 | `unsupported_tool` | Unsupported ROM slot |
| $1B03 | `unsupported_tool` | Unsupported ROM slot |
| $1C03 | `unsupported_tool` | Unsupported ROM slot |
| $1D03 | `unsupported_tool` | Unsupported ROM slot |
| $1E03 | `unsupported_tool` | Unsupported ROM slot |
| $1F03 | `unsupported_tool` | Unsupported ROM slot |
| $2003 | `get_new_id` | ROM handler; scope is partial |
| $2103 | `delete_id` | ROM handler; scope is partial |
| $2203 | `status_id` | ROM handler; scope is partial |
| $2303 | `int_source` | ROM handler; scope is partial |
| $2403 | `fw_entry` | ROM handler; scope is partial |
| $2503 | `em_time_query` | ROM handler; scope is partial |
| $2603 | `unsupported_tool` | Unsupported ROM slot |
| $2703 | `unpack_bytes` | ROM handler; scope is partial |
| $2803 | `unsupported_tool` | Unsupported ROM slot |
| $2903 | `get_irq_enable` | ROM handler; scope is partial |
| $2A03 | `unsupported_tool` | Unsupported ROM slot |
| $2B03 | `unsupported_tool` | Unsupported ROM slot |
| $2C03 | `sys_beep` | ROM handler; scope is partial |
| $2D03 | `unsupported_tool` | Unsupported ROM slot |
| $2E03 | `unsupported_tool` | Unsupported ROM slot |
| $2F03 | `unsupported_tool` | Unsupported ROM slot |
| $3003 | `unsupported_tool` | Unsupported ROM slot |
| $3103 | `unsupported_tool` | Unsupported ROM slot |
| $3203 | `unsupported_tool` | Unsupported ROM slot |
| $3303 | `read_mouse` | ROM handler; scope is partial |

## $04 QuickDraw II

Unsupported selectors: `$0104`, `$0504`, `$0704`, `$0804`, `$5804`, `$5904`, `$5A04`, `$5B04`, `$5C04`, `$6204`, `$6304`, `$6404`, `$6504`, `$6604`, `$6D04`, `$6E04`, `$7004`, `$7604`, `$7704`, `$7904`, `$8804`, `$8904`, `$8A04`, `$8B04`, `$8C04`, `$8D04`, `$9304`, `$9704`, `$AD04`, `$AE04`, `$AF04`, `$B004`, `$B104`, `$B704`, `$B804`, `$B904`, `$BA04`, `$BB04`, `$BC04`, `$BD04`, `$BE04`, `$BF04`, `$C004`, `$C104`, `$C204`, `$C304`, `$C404`, `$C504`, `$CB04`, `$CC04`, `$CD04`, `$CE04`, `$CF04`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0104 | `unsupported_tool` | Unsupported ROM slot |
| $0204 | `qd_start_up` | ROM handler; scope is partial |
| $0304 | `qd_shut_down` | ROM handler; scope is partial |
| $0404 | `qd_version` | ROM handler; scope is partial |
| $0504 | `unsupported_tool` | Unsupported ROM slot |
| $0604 | `qd_status` | ROM handler; scope is partial |
| $0704 | `unsupported_tool` | Unsupported ROM slot |
| $0804 | `unsupported_tool` | Unsupported ROM slot |
| $0904 | `qd_get_address` | ROM handler; scope is partial |
| $0A04 | `qd_graf_on` | ROM handler; scope is partial |
| $0B04 | `qd_graf_off` | ROM handler; scope is partial |
| $0C04 | `qd_standard_scb` | ROM handler; scope is partial |
| $0D04 | `qd_init_color_table` | ROM handler; scope is partial |
| $0E04 | `qd_set_color_table` | ROM handler; scope is partial |
| $0F04 | `qd_get_color_table` | ROM handler; scope is partial |
| $1004 | `qd_set_color_entry` | ROM handler; scope is partial |
| $1104 | `qd_get_color_entry` | ROM handler; scope is partial |
| $1204 | `qd_set_scb` | ROM handler; scope is partial |
| $1304 | `qd_get_scb` | ROM handler; scope is partial |
| $1404 | `qd_set_all_scbs` | ROM handler; scope is partial |
| $1504 | `qd_clear_screen` | ROM handler; scope is partial |
| $1604 | `qd_set_master_scb` | ROM handler; scope is partial |
| $1704 | `qd_get_master_scb` | ROM handler; scope is partial |
| $1804 | `qd_open_port` | ROM handler; scope is partial |
| $1904 | `qd_init_port` | ROM handler; scope is partial |
| $1A04 | `qd_close_port` | ROM handler; scope is partial |
| $1B04 | `qd_set_port` | ROM handler; scope is partial |
| $1C04 | `qd_get_port` | ROM handler; scope is partial |
| $1D04 | `qd_set_port_loc` | ROM handler; scope is partial |
| $1E04 | `qd_get_port_loc` | ROM handler; scope is partial |
| $1F04 | `qd_set_port_rect` | ROM handler; scope is partial |
| $2004 | `qd_get_port_rect` | ROM handler; scope is partial |
| $2104 | `qd_port_geometry` | ROM handler; scope is partial |
| $2204 | `qd_port_geometry` | ROM handler; scope is partial |
| $2304 | `qd_port_geometry` | ROM handler; scope is partial |
| $2404 | `qd_port_clip` | ROM handler; scope is partial |
| $2504 | `qd_port_clip` | ROM handler; scope is partial |
| $2604 | `qd_port_clip` | ROM handler; scope is partial |
| $2704 | `qd_pen_visibility` | ROM handler; scope is partial |
| $2804 | `qd_pen_visibility` | ROM handler; scope is partial |
| $2904 | `qd_port_property` | ROM handler; scope is partial |
| $2A04 | `qd_port_property` | ROM handler; scope is partial |
| $2B04 | `qd_port_property` | ROM handler; scope is partial |
| $2C04 | `qd_port_property` | ROM handler; scope is partial |
| $2D04 | `qd_port_property` | ROM handler; scope is partial |
| $2E04 | `qd_port_property` | ROM handler; scope is partial |
| $2F04 | `qd_port_property` | ROM handler; scope is partial |
| $3004 | `qd_port_property` | ROM handler; scope is partial |
| $3104 | `qd_port_property` | ROM handler; scope is partial |
| $3204 | `qd_port_property` | ROM handler; scope is partial |
| $3304 | `qd_port_property` | ROM handler; scope is partial |
| $3404 | `qd_port_property` | ROM handler; scope is partial |
| $3504 | `qd_port_property` | ROM handler; scope is partial |
| $3604 | `qd_pen_normal` | ROM handler; scope is partial |
| $3704 | `qd_solid_pattern` | ROM handler; scope is partial |
| $3804 | `qd_solid_pattern` | ROM handler; scope is partial |
| $3904 | `qd_make_solid_pattern` | ROM handler; scope is partial |
| $3A04 | `qd_port_property` | ROM handler; scope is partial |
| $3B04 | `qd_move` | ROM handler; scope is partial |
| $3C04 | `qd_line` | ROM handler; scope is partial |
| $3D04 | `qd_line` | ROM handler; scope is partial |
| $3E04 | `qd_port_property` | ROM handler; scope is partial |
| $3F04 | `qd_port_property` | ROM handler; scope is partial |
| $4004 | `qd_port_property` | ROM handler; scope is partial |
| $4104 | `qd_port_property` | ROM handler; scope is partial |
| $4204 | `qd_port_property` | ROM handler; scope is partial |
| $4304 | `qd_port_property` | ROM handler; scope is partial |
| $4404 | `qd_port_property` | ROM handler; scope is partial |
| $4504 | `qd_port_property` | ROM handler; scope is partial |
| $4604 | `qd_port_property` | ROM handler; scope is partial |
| $4704 | `qd_port_property` | ROM handler; scope is partial |
| $4804 | `qd_port_property` | ROM handler; scope is partial |
| $4904 | `qd_port_property` | ROM handler; scope is partial |
| $4A04 | `qd_rect_math` | ROM handler; scope is partial |
| $4B04 | `qd_rect_math` | ROM handler; scope is partial |
| $4C04 | `qd_rect_math` | ROM handler; scope is partial |
| $4D04 | `qd_rect_math` | ROM handler; scope is partial |
| $4E04 | `qd_rect_math` | ROM handler; scope is partial |
| $4F04 | `qd_rect_math` | ROM handler; scope is partial |
| $5004 | `qd_rect_math` | ROM handler; scope is partial |
| $5104 | `qd_rect_math` | ROM handler; scope is partial |
| $5204 | `qd_rect_math` | ROM handler; scope is partial |
| $5304 | `qd_rectangle` | ROM handler; scope is partial |
| $5404 | `qd_rectangle` | ROM handler; scope is partial |
| $5504 | `qd_rectangle` | ROM handler; scope is partial |
| $5604 | `qd_rectangle` | ROM handler; scope is partial |
| $5704 | `qd_rectangle` | ROM handler; scope is partial |
| $5804 | `unsupported_tool` | Unsupported ROM slot |
| $5904 | `unsupported_tool` | Unsupported ROM slot |
| $5A04 | `unsupported_tool` | Unsupported ROM slot |
| $5B04 | `unsupported_tool` | Unsupported ROM slot |
| $5C04 | `unsupported_tool` | Unsupported ROM slot |
| $5D04 | `qd_round_rect` | ROM handler; scope is partial |
| $5E04 | `qd_round_rect` | ROM handler; scope is partial |
| $5F04 | `qd_round_rect` | ROM handler; scope is partial |
| $6004 | `qd_round_rect` | ROM handler; scope is partial |
| $6104 | `qd_round_rect` | ROM handler; scope is partial |
| $6204 | `unsupported_tool` | Unsupported ROM slot |
| $6304 | `unsupported_tool` | Unsupported ROM slot |
| $6404 | `unsupported_tool` | Unsupported ROM slot |
| $6504 | `unsupported_tool` | Unsupported ROM slot |
| $6604 | `unsupported_tool` | Unsupported ROM slot |
| $6704 | `qd_new_rgn` | ROM handler; scope is partial |
| $6804 | `qd_dispose_rgn` | ROM handler; scope is partial |
| $6904 | `qd_copy_rgn` | ROM handler; scope is partial |
| $6A04 | `qd_empty_rgn` | ROM handler; scope is partial |
| $6B04 | `qd_set_rect_rgn` | ROM handler; scope is partial |
| $6C04 | `qd_rect_rgn` | ROM handler; scope is partial |
| $6D04 | `unsupported_tool` | Unsupported ROM slot |
| $6E04 | `unsupported_tool` | Unsupported ROM slot |
| $6F04 | `qd_offset_rgn` | ROM handler; scope is partial |
| $7004 | `unsupported_tool` | Unsupported ROM slot |
| $7104 | `qd_region_boolean` | ROM handler; scope is partial |
| $7204 | `qd_region_boolean` | ROM handler; scope is partial |
| $7304 | `qd_region_boolean` | ROM handler; scope is partial |
| $7404 | `qd_region_boolean` | ROM handler; scope is partial |
| $7504 | `qd_region_query` | ROM handler; scope is partial |
| $7604 | `unsupported_tool` | Unsupported ROM slot |
| $7704 | `unsupported_tool` | Unsupported ROM slot |
| $7804 | `qd_region_query` | ROM handler; scope is partial |
| $7904 | `unsupported_tool` | Unsupported ROM slot |
| $7A04 | `qd_render_region` | ROM handler; scope is partial |
| $7B04 | `qd_render_region` | ROM handler; scope is partial |
| $7C04 | `qd_render_region` | ROM handler; scope is partial |
| $7D04 | `qd_render_region` | ROM handler; scope is partial |
| $7E04 | `qd_scroll_rect` | ROM handler; scope is partial |
| $7F04 | `qd_paint_pixels` | ROM handler; scope is partial |
| $8004 | `qd_rect_math` | ROM handler; scope is partial |
| $8104 | `qd_rect_math` | ROM handler; scope is partial |
| $8204 | `qd_rect_math` | ROM handler; scope is partial |
| $8304 | `qd_rect_math` | ROM handler; scope is partial |
| $8404 | `qd_rect_math` | ROM handler; scope is partial |
| $8504 | `qd_rect_math` | ROM handler; scope is partial |
| $8604 | `qd_random_gate` | ROM handler; scope is partial |
| $8704 | `qd_random_gate` | ROM handler; scope is partial |
| $8804 | `unsupported_tool` | Unsupported ROM slot |
| $8904 | `unsupported_tool` | Unsupported ROM slot |
| $8A04 | `unsupported_tool` | Unsupported ROM slot |
| $8B04 | `unsupported_tool` | Unsupported ROM slot |
| $8C04 | `unsupported_tool` | Unsupported ROM slot |
| $8D04 | `unsupported_tool` | Unsupported ROM slot |
| $8E04 | `qd_set_cursor` | ROM handler; scope is partial |
| $8F04 | `qd_get_cursor_adr` | ROM handler; scope is partial |
| $9004 | `qd_hide_cursor` | ROM handler; scope is partial |
| $9104 | `qd_show_cursor` | ROM handler; scope is partial |
| $9204 | `qd_obscure_cursor` | ROM handler; scope is partial |
| $9304 | `unsupported_tool` | Unsupported ROM slot |
| $9404 | `qd_port_property` | ROM handler; scope is partial |
| $9504 | `qd_port_property` | ROM handler; scope is partial |
| $9604 | `qd_get_font_info` | ROM handler; scope is partial |
| $9704 | `unsupported_tool` | Unsupported ROM slot |
| $9804 | `qd_port_property` | ROM handler; scope is partial |
| $9904 | `qd_port_property` | ROM handler; scope is partial |
| $9A04 | `qd_port_property` | ROM handler; scope is partial |
| $9B04 | `qd_port_property` | ROM handler; scope is partial |
| $9C04 | `qd_port_property` | ROM handler; scope is partial |
| $9D04 | `qd_port_property` | ROM handler; scope is partial |
| $9E04 | `qd_port_property` | ROM handler; scope is partial |
| $9F04 | `qd_port_property` | ROM handler; scope is partial |
| $A004 | `qd_port_property` | ROM handler; scope is partial |
| $A104 | `qd_port_property` | ROM handler; scope is partial |
| $A204 | `qd_port_property` | ROM handler; scope is partial |
| $A304 | `qd_port_property` | ROM handler; scope is partial |
| $A404 | `qd_draw_char` | ROM handler; scope is partial |
| $A504 | `qd_draw_cstring`, `qd_draw_string`, `qd_draw_text` | ROM handler; scope is partial |
| $A604 | `qd_draw_cstring`, `qd_draw_string`, `qd_draw_text` | ROM handler; scope is partial |
| $A704 | `qd_draw_cstring`, `qd_draw_string`, `qd_draw_text` | ROM handler; scope is partial |
| $A804 | `qd_char_width` | ROM handler; scope is partial |
| $A904 | `qd_string_width` | ROM handler; scope is partial |
| $AA04 | `qd_cstring_width` | ROM handler; scope is partial |
| $AB04 | `qd_text_width` | ROM handler; scope is partial |
| $AC04 | `qd_char_bounds` | ROM handler; scope is partial |
| $AD04 | `unsupported_tool` | Unsupported ROM slot |
| $AE04 | `unsupported_tool` | Unsupported ROM slot |
| $AF04 | `unsupported_tool` | Unsupported ROM slot |
| $B004 | `unsupported_tool` | Unsupported ROM slot |
| $B104 | `unsupported_tool` | Unsupported ROM slot |
| $B204 | `qd_system_font` | ROM handler; scope is partial |
| $B304 | `qd_system_font` | ROM handler; scope is partial |
| $B404 | `qd_port_clip` | ROM handler; scope is partial |
| $B504 | `qd_port_clip` | ROM handler; scope is partial |
| $B604 | `qd_set_int_use` | ROM handler; scope is partial |
| $B704 | `unsupported_tool` | Unsupported ROM slot |
| $B804 | `unsupported_tool` | Unsupported ROM slot |
| $B904 | `unsupported_tool` | Unsupported ROM slot |
| $BA04 | `unsupported_tool` | Unsupported ROM slot |
| $BB04 | `unsupported_tool` | Unsupported ROM slot |
| $BC04 | `unsupported_tool` | Unsupported ROM slot |
| $BD04 | `unsupported_tool` | Unsupported ROM slot |
| $BE04 | `unsupported_tool` | Unsupported ROM slot |
| $BF04 | `unsupported_tool` | Unsupported ROM slot |
| $C004 | `unsupported_tool` | Unsupported ROM slot |
| $C104 | `unsupported_tool` | Unsupported ROM slot |
| $C204 | `unsupported_tool` | Unsupported ROM slot |
| $C304 | `unsupported_tool` | Unsupported ROM slot |
| $C404 | `unsupported_tool` | Unsupported ROM slot |
| $C504 | `unsupported_tool` | Unsupported ROM slot |
| $C604 | `qd_port_property` | ROM handler; scope is partial |
| $C704 | `qd_port_property` | ROM handler; scope is partial |
| $C804 | `qd_port_property` | ROM handler; scope is partial |
| $C904 | `qd_port_property` | ROM handler; scope is partial |
| $CA04 | `qd_init_cursor` | ROM handler; scope is partial |
| $CB04 | `unsupported_tool` | Unsupported ROM slot |
| $CC04 | `unsupported_tool` | Unsupported ROM slot |
| $CD04 | `unsupported_tool` | Unsupported ROM slot |
| $CE04 | `unsupported_tool` | Unsupported ROM slot |
| $CF04 | `unsupported_tool` | Unsupported ROM slot |
| $D004 | `qd_port_property` | ROM handler; scope is partial |
| $D104 | `qd_port_property` | ROM handler; scope is partial |
| $D204 | `qd_port_property` | ROM handler; scope is partial |
| $D304 | `qd_port_property` | ROM handler; scope is partial |
| $D404 | `qd_port_property` | ROM handler; scope is partial |
| $D504 | `qd_port_property` | ROM handler; scope is partial |
| $D604 | `qd_pp_to_port` | ROM handler; scope is partial |
| $D704 | `qd_inflate_text_buffer` | ROM handler; scope is partial |
| $D804 | `qd_get_rom_font` | ROM handler; scope is partial |

## $06 Event Manager

Unsupported selectors: `$0706`, `$0806`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0106 | `em_boot_init` | ROM handler; scope is partial |
| $0206 | `em_start_up` | ROM handler; scope is partial |
| $0306 | `em_shut_down` | ROM handler; scope is partial |
| $0406 | `tl_version` | ROM handler; scope is partial |
| $0506 | `em_reset` | ROM handler; scope is partial |
| $0606 | `em_status` | ROM handler; scope is partial |
| $0706 | `unsupported_tool` | Unsupported ROM slot |
| $0806 | `unsupported_tool` | Unsupported ROM slot |
| $0906 | `em_do_windows` | ROM handler; scope is partial |
| $0A06 | `em_get_event` | ROM handler; scope is partial |
| $0B06 | `em_get_event` | ROM handler; scope is partial |
| $0C06 | `em_mouse_query` | ROM handler; scope is partial |
| $0D06 | `em_mouse_query` | ROM handler; scope is partial |
| $0E06 | `em_mouse_query` | ROM handler; scope is partial |
| $0F06 | `em_mouse_query` | ROM handler; scope is partial |
| $1006 | `em_time_query` | ROM handler; scope is partial |
| $1106 | `em_time_query` | ROM handler; scope is partial |
| $1206 | `em_time_query` | ROM handler; scope is partial |
| $1306 | `em_set_switch` | ROM handler; scope is partial |
| $1406 | `em_post_event` | ROM handler; scope is partial |
| $1506 | `em_flush_events` | ROM handler; scope is partial |
| $1606 | `em_get_event` | ROM handler; scope is partial |
| $1706 | `em_get_event` | ROM handler; scope is partial |
| $1806 | `em_set_event_mask` | ROM handler; scope is partial |
| $1906 | `em_fake_mouse` | ROM handler; scope is partial |

## $07 Scheduler

Unsupported selectors: `$0207`, `$0307`, `$0407`, `$0507`, `$0607`, `$0707`, `$0807`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0107 | `sch_boot_init` | ROM handler; scope is partial |
| $0207 | `unsupported_tool` | Unsupported ROM slot |
| $0307 | `unsupported_tool` | Unsupported ROM slot |
| $0407 | `unsupported_tool` | Unsupported ROM slot |
| $0507 | `unsupported_tool` | Unsupported ROM slot |
| $0607 | `unsupported_tool` | Unsupported ROM slot |
| $0707 | `unsupported_tool` | Unsupported ROM slot |
| $0807 | `unsupported_tool` | Unsupported ROM slot |
| $0907 | `sch_add_task` | ROM handler; scope is partial |
| $0A07 | `sch_flush` | ROM handler; scope is partial |

## $08 Sound Tools

Unsupported selectors: `$0708`, `$0808`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $0108 | `sound_service` | ROM handler; scope is partial |
| $0208 | `sound_service` | ROM handler; scope is partial |
| $0308 | `sound_service` | ROM handler; scope is partial |
| $0408 | `sound_service` | ROM handler; scope is partial |
| $0508 | `sound_service` | ROM handler; scope is partial |
| $0608 | `sound_service` | ROM handler; scope is partial |
| $0708 | `unsupported_tool` | Unsupported ROM slot |
| $0808 | `unsupported_tool` | Unsupported ROM slot |
| $0908 | `sound_service` | ROM handler; scope is partial |
| $0A08 | `sound_service` | ROM handler; scope is partial |
| $0B08 | `sound_service` | ROM handler; scope is partial |
| $0C08 | `sound_service` | ROM handler; scope is partial |
| $0D08 | `sound_service` | ROM handler; scope is partial |
| $0E08 | `sound_service` | ROM handler; scope is partial |
| $0F08 | `sound_service` | ROM handler; scope is partial |
| $1008 | `sound_service` | ROM handler; scope is partial |
| $1108 | `sound_service` | ROM handler; scope is partial |
| $1208 | `sound_service` | ROM handler; scope is partial |
| $1308 | `sound_service` | ROM handler; scope is partial |
| $1408 | `sound_service` | ROM handler; scope is partial |

## $0A SANE

Unsupported selectors: `$070A`, `$080A`, `$0A0A`, `$0B0A`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $010A | `sane_service` | ROM handler; scope is partial |
| $020A | `sane_service` | ROM handler; scope is partial |
| $030A | `sane_service` | ROM handler; scope is partial |
| $040A | `unavailable_tool_version` | Version unavailable |
| $050A | `sane_service` | ROM handler; scope is partial |
| $060A | `qd_status` | ROM handler; scope is partial |
| $070A | `unsupported_tool` | Unsupported ROM slot |
| $080A | `unsupported_tool` | Unsupported ROM slot |
| $090A | `sane_fp_gate` | ROM handler; scope is partial |
| $0A0A | `unsupported_tool` | Unsupported ROM slot |
| $0B0A | `unsupported_tool` | Unsupported ROM slot |

## $0B Integer Math

Unsupported selectors: `$020B`, `$030B`, `$040B`, `$050B`, `$060B`, `$070B`, `$080B`, `$100B`, `$110B`, `$120B`, `$140B`, `$150B`, `$160B`, `$170B`, `$1A0B`, `$1B0B`, `$1C0B`, `$1D0B`, `$1E0B`, `$1F0B`, `$200B`, `$210B`, `$240B`, `$250B`, `$270B`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $010B | `im_boot_init` | ROM handler; scope is partial |
| $020B | `unsupported_tool` | Unsupported ROM slot |
| $030B | `unsupported_tool` | Unsupported ROM slot |
| $040B | `unsupported_tool` | Unsupported ROM slot |
| $050B | `unsupported_tool` | Unsupported ROM slot |
| $060B | `unsupported_tool` | Unsupported ROM slot |
| $070B | `unsupported_tool` | Unsupported ROM slot |
| $080B | `unsupported_tool` | Unsupported ROM slot |
| $090B | `multiply` | ROM handler; scope is partial |
| $0A0B | `divide_word` | ROM handler; scope is partial |
| $0B0B | `divide_word` | ROM handler; scope is partial |
| $0C0B | `long_multiply` | ROM handler; scope is partial |
| $0D0B | `long_divide` | ROM handler; scope is partial |
| $0E0B | `fix_ratio` | ROM handler; scope is partial |
| $0F0B | `fix_multiply` | ROM handler; scope is partial |
| $100B | `unsupported_tool` | Unsupported ROM slot |
| $110B | `unsupported_tool` | Unsupported ROM slot |
| $120B | `unsupported_tool` | Unsupported ROM slot |
| $130B | `fix_round` | ROM handler; scope is partial |
| $140B | `unsupported_tool` | Unsupported ROM slot |
| $150B | `unsupported_tool` | Unsupported ROM slot |
| $160B | `unsupported_tool` | Unsupported ROM slot |
| $170B | `unsupported_tool` | Unsupported ROM slot |
| $180B | `hi_word` | ROM handler; scope is partial |
| $190B | `hi_word` | ROM handler; scope is partial |
| $1A0B | `unsupported_tool` | Unsupported ROM slot |
| $1B0B | `unsupported_tool` | Unsupported ROM slot |
| $1C0B | `unsupported_tool` | Unsupported ROM slot |
| $1D0B | `unsupported_tool` | Unsupported ROM slot |
| $1E0B | `unsupported_tool` | Unsupported ROM slot |
| $1F0B | `unsupported_tool` | Unsupported ROM slot |
| $200B | `unsupported_tool` | Unsupported ROM slot |
| $210B | `unsupported_tool` | Unsupported ROM slot |
| $220B | `int_to_hex` | ROM handler; scope is partial |
| $230B | `int_to_hex` | ROM handler; scope is partial |
| $240B | `unsupported_tool` | Unsupported ROM slot |
| $250B | `unsupported_tool` | Unsupported ROM slot |
| $260B | `int_to_dec` | ROM handler; scope is partial |
| $270B | `unsupported_tool` | Unsupported ROM slot |
| $280B | `dec_to_int`, `dec_to_long` | ROM handler; scope is partial |
| $290B | `dec_to_int`, `dec_to_long` | ROM handler; scope is partial |
| $2A0B | `hex_it` | ROM handler; scope is partial |

## $0C Text Tools

Unsupported selectors: `$010C`, `$020C`, `$030C`, `$040C`, `$050C`, `$060C`, `$070C`, `$080C`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $010C | `unsupported_tool` | Unsupported ROM slot |
| $020C | `unsupported_tool` | Unsupported ROM slot |
| $030C | `unsupported_tool` | Unsupported ROM slot |
| $040C | `unsupported_tool` | Unsupported ROM slot |
| $050C | `unsupported_tool` | Unsupported ROM slot |
| $060C | `unsupported_tool` | Unsupported ROM slot |
| $070C | `unsupported_tool` | Unsupported ROM slot |
| $080C | `unsupported_tool` | Unsupported ROM slot |
| $090C | `set_text_globals` | ROM handler; scope is partial |
| $0A0C | `set_text_globals` | ROM handler; scope is partial |
| $0B0C | `set_text_globals` | ROM handler; scope is partial |
| $0C0C | `get_text_globals` | ROM handler; scope is partial |
| $0D0C | `get_text_globals` | ROM handler; scope is partial |
| $0E0C | `get_text_globals` | ROM handler; scope is partial |
| $0F0C | `set_text_device` | ROM handler; scope is partial |
| $100C | `set_text_device` | ROM handler; scope is partial |
| $110C | `set_text_device` | ROM handler; scope is partial |
| $120C | `get_text_device` | ROM handler; scope is partial |
| $130C | `get_text_device` | ROM handler; scope is partial |
| $140C | `get_text_device` | ROM handler; scope is partial |
| $150C | `init_text_device` | ROM handler; scope is partial |

## $0E Window Manager

Unsupported selectors: `$010E`, `$020E`, `$030E`, `$050E`.

| Selector | Linked handler | Initial ROM status |
|---|---|---|
| $010E | `unsupported_tool` | Unsupported ROM slot |
| $020E | `unsupported_tool` | Unsupported ROM slot |
| $030E | `unsupported_tool` | Unsupported ROM slot |
| $040E | `unavailable_tool_version` | Version unavailable |
| $050E | `unsupported_tool` | Unsupported ROM slot |
| $060E | `wind_status` | ROM handler; scope is partial |
