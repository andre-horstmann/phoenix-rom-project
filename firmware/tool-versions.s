.setcpu "65816"
.export unavailable_tool_version, qd_version, tl_version, wind_status, qd_status, init_qd_version_slot
.segment "TOOLBOX"
.a16
.i16
; ROM 01 base versions for QuickDraw II and Tool Locator. Disk patches may
; replace either FPT entry.
; This query does not initialize or claim the remaining drawing operations.
tl_version:
    jml $fe0000+tl_version_impl
.segment "ROM_VERSION_TAIL"
tl_version_impl:
    php
    rep #$20
    lda #$0200
    sta 5,s
    plp
    lda #0
    clc
    rtl

.segment "TOOLBOX"
; The native dispatcher supplies Window Manager's bank-zero DP work-area
; address in A. WindStatus returns that word (zero when not started), with
; no error. A RAM Window Manager may replace this base status entry; drawing,
; StartUp and System 6's update-in-progress handling are not supplied here.
qd_status:
    php
    rep #$20
    cmp #0
    beq :+
    lda #$ffff
:
    sta 5,s
    plp
    lda #0
    clc
    rtl
wind_status:
    php
    rep #$20
    sta 5,s
    plp
    lda #0
    clc
    rtl

; QDVersion is a ROM accessor to the writable QuickDraw vector. System 6
; installs its own version routine here along with the other QD patches.
.a8
.i8
init_qd_version_slot:
    ldx #3
@copy:
    lda f:$ff0000+qd_version_vector,x
    sta f:$e01f14,x
    dex
    bpl @copy
    rts
qd_version_vector:
    .byte $5c
    .addr qd_base_version
    .byte $ff
.a16
.i16
qd_base_version:
    lda #$0200
    rtl
qd_version:
    php
    rep #$20
    jsl $e01f14
    sta 5,s
    plp
    lda #0
    clc
    rtl

; Window Manager is supplied by disk; the base status query alone does not
; advertise an installed Window Manager. Let LoadOneTool load its disk tool.
unavailable_tool_version:
    lda #$0002                  ; Tool Locator funcNotFoundErr (ROM 01 query)
    sec
    rtl

.export init_misc_state, misc_start_up, misc_shut_down, misc_status
MISC_ACTIVE = $e112ee
.a8
.i8
init_misc_state:
    lda #1
    sta f:MISC_ACTIVE
    lda #0
    sta f:MISC_ACTIVE+1
    rts
.a16
.i16
misc_start_up:
    php
    rep #$20
    lda #1
    sta f:MISC_ACTIVE
    plp
    lda #0
    clc
    rtl
misc_shut_down:
    php
    rep #$20
    lda #0
    sta f:MISC_ACTIVE
    plp
    lda #0
    clc
    rtl
misc_status:
    php
    rep #$20
    lda f:MISC_ACTIVE
    sta 5,s
    plp
    lda #0
    clc
    rtl
