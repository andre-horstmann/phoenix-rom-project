.import registry_first, registry_next, registry_validate, registry_allocate, registry_cancel
REGISTRY_COUNT = $e11330
REGISTRY_TABLE = $e11340
REGISTRY_LIMIT = $e11400
REGISTRY_PAGE_SIZE = MM_MASTER_PAGE_SIZE
REGISTRY_RECORDS_PER_PAGE = MM_MASTER_PAGE_SIZE/MM_RECORD_SIZE
.macro first_record cursor
    lda f:$e11004
    cmp #$1100
    beq :+
    lda #$1100
    sta cursor
    lda #$e1
    sta cursor+2
    bra :++
:
    phx
    ldx #cursor
    jsl $ff0000+registry_first
    plx
:
.endmacro
.macro next_record cursor, inline_dynamic
    lda cursor+2
    cmp #$e1
    bne :+++
    lda cursor
    cmp #$1340
    bcc :+
    cmp #$1700
    bcc :+++
:
    clc
    adc #MM_RECORD_SIZE
    cmp #$1200
    bne :+
    lda #$1700
:
    cmp f:$e11004
    bcs :+
    sta cursor
    .ifnblank inline_dynamic
        bra :+++
    .else
        bra :++
    .endif
:
    .ifnblank inline_dynamic
        ; Hot placement scans already own a valid issued cursor. Advance
        ; inside its cached dynamic page without a JSL/register-save frame.
        lda cursor+2
        cmp f:$e11334
        bne :+
        lda cursor
        cmp f:$e11336
        bcc :+
        cmp f:$e11338
        bcs :+
        clc
        adc #MM_RECORD_SIZE
        sta cursor
        bra :++
:
    .endif
    phx
    ldx #cursor
    jsl $ff0000+registry_next
    plx
:
.endmacro
