.setcpu "65816"
.macpack longbranch
.include "handle-layout.inc"
.import resolve_tool_caller,alloc_scan_batch
.export find_handle, mm_start_up
.include "handle-return.inc"
.include "handle-registry.inc"
.segment "TOOLBOX"
.a16
.i16
find_handle:
    jml $ff0000+find_impl
mm_start_up:
    jml $ff0000+startup_impl
.segment "EXT_TOOLBOX"
; Find the allocated payload containing Location, using [start, start+size).
; Empty/disposed masters and the private-state gap never match.
find_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 23,s
    sta 1
    lda 25,s
    sta 3
    jsr lookup
    lda 9
    sta 27,s
    lda 11
    sta 29,s
    lda #0
    finish_call 4

; MMStartUp returns the existing owner of the calling code's allocation.
; The private dispatcher leaves the application's RTL address at 20..22.
startup_impl:
    php
    sei
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #12
    tcs
    tcd
    lda 20,s
    sta 1
    lda 22,s
    and #$ff
    sta 3
    jsl $ff0000+resolve_tool_caller
    jsr lookup
    lda 9
    ora 11
    jeq @missing
    ldy #MM_OWNER
    lda [9],y
    sta 23,s
    lda #0
    bra @finish
@missing:
    lda #0
    sta 23,s
    lda #$0207
@finish:
    finish_call 0

lookup:
    first_record 9
@scan:
    lda 9
    ora 11
    jeq @miss
    lda 11
    cmp #$e1
    bne @batch
    lda 9
    cmp #$1340
    bcc @batch
    cmp #$1400
    bcs @batch
    next_record 9
    bra @scan
@batch:
    jsl $fe0000+alloc_scan_batch
@payload:
    ldy #2
    lda [9],y
    cmp 3
    bne @next
    ldy #MM_SIZE
    lda [9],y
    iny
    iny
    ora [9],y
    beq @next
    lda 1
    sec
    sbc [9]
    bcc @next
    sta 5
    ldy #MM_SIZE_HIGH
    lda [9],y
    bne @found               ; A full-bank allocation contains every offset.
    ldy #MM_SIZE
    lda 5
    cmp [9],y
    bcc @found
@next:
    dex
    beq @boundary
    lda 9
    clc
    adc #MM_RECORD_SIZE
    sta 9
    bra @payload
@boundary:
    next_record 9
    jmp @scan
@miss:
    stz 9
    stz 11
@found:
    rts
