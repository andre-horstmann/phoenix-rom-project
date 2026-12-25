.setcpu "65816"
.macpack longbranch
.export init_user_ids, get_new_id, delete_id, status_id

; Sixteen type rows of 256 bits. Main ID zero is never issued; AUX is a
; caller-owned subdivision, so all AUX values share a type's main-ID pool.
ID_BITMAP = $e11400            ; $E1:1400-15FF, after the WAPT.
ROW = 1
MAIN = 3
MASK = 5
TAG = 7
ERROR = 9
LOCALS = 10
ARG = 21
RESULT = 23

.macro enter
    php
    sei                       ; Claim/test/free is atomic against IRQ clients.
    cld
    phd
    phx
    phy
    tsc
    sec
    sbc #LOCALS
    tcs
    tcd
    lda ARG,s
    sta TAG
.endmacro

.segment "TOOLBOX"
.a8
.i8
init_user_ids:
    ; Reset still runs in emulation mode, so clear both pages with 8-bit X.
    lda #0
    ldx #0
@clear:
    sta f:ID_BITMAP,x
    sta f:ID_BITMAP+$100,x
    inx
    bne @clear
    rts

.a16
.i16
get_new_id:
    enter
    lda TAG
    and #$f000
    bne :+
    lda #$0301                ; Type zero is reserved to the Memory Manager.
    jmp finish
:
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    sta ROW                   ; type * 32 bytes
    lda #1
    sta MAIN
@find:
    jsr bit_address
    sep #$20
.a8
    lda f:ID_BITMAP,x
    bit MASK
    bne @used
    ora MASK
    sta f:ID_BITMAP,x
    rep #$20
.a16
    lda TAG
    and #$ff00                ; Preserve TYPE/AUX, ignore caller's MAIN bits.
    ora MAIN
    sta RESULT,s
    lda #0
    jmp finish
@used:
    rep #$20
.a16
    inc MAIN
    lda MAIN
    cmp #$0100
    bcc @find
unavailable:
    lda #$030b
    jmp finish

.a16
.i16
delete_id:
    enter
    jsr locate_id
    bcs @done                 ; Deleting a missing/invalid ID is harmless.
    lda MASK
    eor #$ffff
    sta MASK
    sep #$20
.a8
    lda f:ID_BITMAP,x
    and MASK
    sta f:ID_BITMAP,x
    rep #$20
.a16
@done:
    lda #0
    jmp finish

status_id:
    enter
    jsr locate_id
    jcs unavailable
    sep #$20
.a8
    lda f:ID_BITMAP,x
    bit MASK
    rep #$20
.a16
    jeq unavailable
    lda #0
    jmp finish

; Resolve TYPE/MAIN only. AUX never changes membership or deletion.
locate_id:
    lda TAG
    and #$f000
    beq @invalid
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    sta ROW
    lda TAG
    and #$00ff
    beq @invalid
    sta MAIN
    jsr bit_address
    clc
    rts
@invalid:
    sec
    rts

; X = row byte offset + main/8; MASK = 1 << (main & 7).
bit_address:
    lda MAIN
    and #7
    asl a
    tax
    lda f:$ff0000+bit_masks,x
    sta MASK
    lda MAIN
    lsr a
    lsr a
    lsr a
    clc
    adc ROW
    tax
    rts
bit_masks:
    .word 1,2,4,8,16,32,64,128

; All three APIs consume a word; only GetNewID has a result word above it.
; Frame: locals(10), Y(2), X(2), D(2), P(1), RTL(3), argument(2), [result(2)].
; Load the error before restoring P, so an IRQ cannot change return A.
finish:
    sta ERROR,s
    sep #$20
.a8
    lda 20,s
    sta 22,s
    rep #$20
.a16
    lda 18,s
    sta 20,s
    sep #$20
.a8
    lda 17,s
    and #$fe
    sta 19,s
    rep #$20
.a16
    lda ERROR,s
    beq :+
    sep #$20
.a8
    lda 19,s
    ora #1
    sta 19,s
    rep #$20
.a16
:
    lda 11,s
    tay
    lda 13,s
    tax
    lda 15,s
    tcd
    lda ERROR,s
    sta 17,s
    tsc
    clc
    adc #16
    tcs
    pla
    plp
    rtl

; System 6's RAM GetNewID patch forwards ordinary types to ROM 01 here.
; Convert its public two-RTL frame to Phoenix's private one-RTL service.
.segment "ROM_NEW_ID"
.a16
.i16
    php
    cld                      ; Preserve status, but never adjust SP in decimal mode.
    sep #$20
    lda 1,s
    sta 4,s
    rep #$20
    tsc
    clc
    adc #3
    tcs
    plp
    jml $ff0000+get_new_id
