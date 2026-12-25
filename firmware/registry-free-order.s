; Retain the occupied-prefix proof when later frees do not precede it.
.setcpu "65816"
.macpack longbranch
.export registry_free_order
MAY = $e1133a
FREE = $e1133c
BANK = $e1133e
COUNT = $e11330
.segment "ROM_FREE_ORDER"
.a16
.i16
registry_free_order:
    phx
    phy
    phd
    tsc
    sec
    sbc #24
    tcs
    tcd
    lda 29,s
    sta 1
    lda 27,s
    sta 3
    lda f:MAY
    sta 9
    jeq @sole
    lda f:BANK
    jeq @done                  ; No known prefix: retain a complete scan.
    sta 7
    lda f:FREE
    sta 5
    ; Two issued masters in the same proved page have catalog order equal
    ; to their address order. Do not rescan descriptors merely to rank them.
    lda 3
    cmp 7
    bne @rank
    cmp #$e1
    beq @same_page             ; Both validated E1 masters are legacy entries.
    cmp f:$e11334
    bne @rank
    lda 1
    cmp f:$e11336
    bcc @rank
    cmp f:$e11338
    beq :+
    bcs @rank
:
    lda 5
    cmp f:$e11336
    bcc @rank
    cmp f:$e11338
    beq @same_page
    bcs @rank
@same_page:
    lda 1
    sta 11
    lda 5
    sta 13
    bra @ranked
@rank:
    lda 1
    ldx 3
    jsr rank
    jcs @invalidate
    sta 11
    lda 5
    ldx 7
    jsr rank
    jcs @invalidate
    sta 13
@ranked:
    lda 9
    cmp #1
    beq @frontier
    lda 11
    cmp 13
    bcc @earlier
    beq @done                  ; Repeated notification of the same free slot.
    bra @multiple
@frontier:
    lda 11
    cmp 13
    bcc @earlier
    beq @earlier               ; The consumed frontier itself is now free.
    bra @done                  ; Prefix still occupied; keep scanning after it.
@earlier:
    lda 1
    sta f:FREE
    lda 3
    sta f:BANK
@multiple:
    lda #3                     ; Earliest known free plus possible later holes.
    sta f:MAY
    bra @done
@sole:
    lda 1
    sta f:FREE
    lda 3
    sta f:BANK
    lda #2
    sta f:MAY
    bra @done
@invalidate:
    lda #0
    sta f:BANK
    lda #1
    sta f:MAY
@done:
    tsc
    clc
    adc #24
    tcs
    pld
    ply
    plx
    lda #0
    rtl
; A=master low, X=bank -> catalog order, C clear. No physical address-order
; assumption crosses dynamic page descriptors or banks. Legacy masters sort
; before every dynamic page. Inputs have already been publicly validated.
rank:
    sta 17
    stx 19
    cpx #$e1
    beq @legacy
    lda f:COUNT
    asl a
    asl a
    asl a
    asl a
    sta 21
    ldx #0
@page:
    cpx 21
    bcs @bad
    lda f:$e11342,x
    cmp 19
    bne @next
    lda 17
    sec
    sbc f:$e11340,x
    bcc @next
    sta 23
    lda f:$e1134c,x
    asl a
    asl a
    asl a
    asl a
    asl a
    cmp 23
    beq @next
    bcc @next
    lda 23
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    sta 23
    txa
    asl a
    asl a
    asl a
    asl a
    clc
    adc 23
    adc #$2000
    clc
    rts
@next:
    txa
    clc
    adc #16
    tax
    bra @page
@legacy:
    lda 17
    clc
    rts
@bad:
    sec
    rts
