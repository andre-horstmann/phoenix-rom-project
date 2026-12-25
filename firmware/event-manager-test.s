.setcpu "65816"
.macpack longbranch
.export test_event_manager
.segment "CODE"
.a16
.i16
.macro call n
    ldx #n
    jsl $e10000
.endmacro
.macro good
    jcs failed
    cmp #0
    jne failed
.endmacro
.macro start_events size
    pea $6800
    pea size
    pea 0
    pea 640
    pea 0
    pea 200
    pea $4501
    call $0206
.endmacro
test_event_manager:
    tsc
    sta saved_stack
    lda #7
    sta f:$000360
    pea $ffff
    call $0606
    good
    pla
    jne failed
    pea 0
    pea 0
    call $1b02
    good
    pla
    sta free_before
    pla
    sta free_before+2
    start_events 0
    good
    pea 0
    call $0606
    good
    pla
    cmp #$ffff
    jne failed
    pea 0
    call $0906
    good
    pla
    cmp #$6800
    jne failed
    lda $6824
    sta queue_handle
    lda $6826
    sta queue_handle+2
    lda $682c
    cmp #21
    jne failed
    lda $6828
    sta $c0
    lda $682a
    sta $c2
    ldy #2
    lda [$c0],y
    cmp #$eeee
    jne failed
    ldy #20
@free_slots:
    lda [$c0],y
    cmp #$ffff
    jne failed
    tya
    clc
    adc #18
    tay
    cpy #378
    bcc @free_slots
    lda $682e
    ora $6830
    jne failed
    lda $6822
    cmp #$ffff
    jne failed
    lda $6860
    cmp #$4501
    jne failed
    start_events 20
    jcc failed
    cmp #$0601
    jne failed
    call $0506
    jcc failed
    cmp #$0602
    jne failed
    lda $6824
    cmp queue_handle
    jne failed
    lda $6826
    cmp queue_handle+2
    jne failed
    ; Posting preserves full application messages, and input messages move
    ; their high word to modifiers. Masked events do not enter the queue.
    pea 0
    pea 12
    pea $1234
    pea $5678
    call $1406
    good
    pla
    jne failed
    lda $682e
    cmp #18
    jne failed
    lda $6830
    cmp #18
    jne failed
    ldy #20
    lda [$c0],y
    cmp #12
    jne failed
    iny
    iny
    lda [$c0],y
    cmp #$5678
    jne failed
    iny
    iny
    lda [$c0],y
    cmp #$1234
    jne failed
    pea 0
    call $1806
    good
    pea 0
    pea 12
    pea 0
    pea 0
    call $1406
    good
    pla
    cmp #1
    jne failed
    lda $6830
    cmp #18
    jne failed
    pea $ffff
    call $1806
    good
    pea 0
    pea 16
    pea 0
    pea 0
    call $1406
    jcc failed
    cmp #$0604
    jne failed
    pla
    ; Primary down, primary up, secondary down, secondary up.
    pea 6
    pea $0300
    pea 100
    pea 80
    pea $8000
    call $1906
    good
    lda f:$e11010
    cmp #100
    jne failed
    lda f:$e11012
    cmp #80
    jne failed
    ldy #38
    lda [$c0],y
    cmp #1
    jne failed
    ldy #52
    lda [$c0],y
    cmp #$1240
    jne failed
    pea 4
    pea 0
    pea 100
    pea 80
    pea $4000
    call $1906
    good
    pea 4
    pea 0
    pea 100
    pea 80
    pea $1000
    call $1906
    good
    pea 4
    pea 0
    pea 100
    pea 80
    pea $0100
    call $1906
    good
    lda $6830
    cmp #90
    jne failed
    ldy #76
    lda [$c0],y
    cmp #1
    jne failed
    ; Fill and wrap. The oldest records are discarded in FIFO order.
    stz post_counter
@fill_queue:
    pea 0
    pea 12
    pea 0
    lda post_counter
    pha
    call $1406
    good
    pla
    jne failed
    inc post_counter
    lda post_counter
    cmp #25
    bcc @fill_queue
    lda #5
    sta expected_message
    lda $682e
    sta event_offset
@check_fifo:
    ldy event_offset
    iny
    iny
    lda [$c0],y
    cmp #12
    jne failed
    iny
    iny
    lda [$c0],y
    cmp expected_message
    jne failed
    inc expected_message
    ldy event_offset
    lda [$c0],y
    sta event_offset
    bne @check_fifo
    lda expected_message
    cmp #25
    jne failed

    lda #16
    sta f:$000360
    ; Availability never consumes; retrieval removes the oldest match.
    pea $eeee
    pea $1000
    pea 0
    pea event_record
    call $1706
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record
    cmp #12
    jne failed
    lda event_record+2
    cmp #5
    jne failed
    pea $eeee
    pea $1000
    pea 0
    pea event_record
    call $1606
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record+2
    cmp #5
    jne failed
    ; Stop-mask leaves the matching event in the queue.
    pea $eeee
    pea $ffff
    pea $1000
    call $1506
    good
    pla
    cmp #12
    jne failed
    pea $eeee
    pea $1000
    pea 0
    call $1506
    good
    pla
    jne failed
    lda $682e
    ora $6830
    jne failed
    pea $eeee
    pea $ffff
    pea 0
    pea event_record
    call $1706
    good
    pla
    jne failed
    lda event_record
    jne failed
    ; Select a middle node without disturbing unmatched FIFO records.
    pea 0
    pea 12
    pea 0
    pea $aaaa
    call $1406
    good
    pla
    pea 0
    pea 13
    pea 0
    pea $bbbb
    call $1406
    good
    pla
    pea 0
    pea 12
    pea 0
    pea $cccc
    call $1406
    good
    pla
    pea 0
    pea $2000
    pea 0
    pea event_record
    call $1606
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record+2
    cmp #$bbbb
    jne failed
    pea 0
    pea $1000
    pea 0
    pea event_record
    call $1606
    good
    pla
    lda event_record+2
    cmp #$aaaa
    jne failed
    pea 0
    pea $1000
    pea 0
    pea event_record
    call $1606
    good
    pla
    lda event_record+2
    cmp #$cccc
    jne failed
    lda $682e
    ora $6830
    jne failed
    jsr test_button_queries
    jsr test_window_events
    jsr test_ticks
    lda #$6800
    ldx #$1002              ; RAM cleanup may leave a different selector in X.
    jsl shutdown_native_stub
    good
    pea $ffff
    call $0606
    good
    pla
    jne failed
    call $0506
    good
    start_events 3640
    jcc failed
    cmp #$0606
    jne failed
    pea $ffff
    call $0606
    good
    pla
    jne failed
    start_events 3639
    good
    lda $682c
    cmp #3640
    jne failed
    pea 0
    pea 0
    lda $6826
    pha
    lda $6824
    pha
    call $1802
    good
    pla
    cmp #65520
    jne failed
    pla
    jne failed
    call $0306
    good
    ; The original ROM entry also accepts its two-return RAM helper frame.
    pea $6800
    pea 1
    pea 0
    pea 640
    pea 0
    pea 200
    pea $4501
    phk
    pea .loword(after_fixed-1)
    lda #0
    ldx #$0206
    jsl $febb6e
    jmp failed
after_fixed:
    good
    lda $682c
    cmp #2
    jne failed
    lda #293
    sta f:$000360
    pea 0
    pea 13
    pea $8000
    pea 7
    jsl post_native_stub
    good
    pla
    jne failed
    pea 0
    pea $2000
    pea 0
    pea event_record
    call $0a06
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record
    cmp #13
    jne failed
    lda event_record+2
    cmp #7
    jne failed
    lda event_record+4
    cmp #$8000
    jne failed
    call $0306
    good
    pea 0
    pea 0
    call $1b02
    good
    pla
    cmp free_before
    jne failed
    pla
    cmp free_before+2
    jne failed
    tsc
    cmp saved_stack
    jne failed
    rts
failed:
    sta f:$000362
    sep #$20
.a8
    lda #$ff
    sta f:$000300
@halt: bra @halt
.a16
saved_stack: .word 0
free_before: .dword 0
queue_handle: .dword 0

post_counter: .word 0
expected_message: .word 0
event_offset: .word 0

event_record: .res 16

test_button_queries:
    lda #17
    sta f:$000360
    pea 4
    pea 0
    pea 100
    pea 80
    pea $8000
    call $1906
    good
    pea 0
    pea 0
    call $0e06
    good
    pla
    jne failed
    pea 0
    pea 2
    pea 0
    pea event_record
    call $1606
    good
    pla
    cmp #$ffff
    jne failed
    pea 0
    pea 0
    call $0e06
    good
    pla
    cmp #$ffff
    jne failed
    pea 4
    pea 0
    pea 100
    pea 80
    pea $4000
    call $1906
    good
    pea 0
    pea 0
    call $0f06
    good
    pla
    jne failed
    lda $682e
    ora $6830
    jne failed
    pea $eeee
    pea 2
    call $0d06
    jcc failed
    cmp #$0605
    jne failed
    pla
    rts
test_ticks:
    lda #18
    sta f:$000360
    pea 0
    pea 0
    pea 5
    call $1603
    good
    pla
    sta $c4
    pla
    sta $c6
    lda [$c4]
    sta saved_ticks
    ldy #2
    lda [$c4],y
    sta saved_ticks+2
    lda #$1234
    sta [$c4]
    lda #$5678
    sta [$c4],y
    pea 0
    pea 0
    call $2503
    good
    pla
    cmp f:$e100dc
    jne failed
    pla
    cmp f:$e100de
    jne failed
    pea 0
    pea 0
    call $1006
    good
    pla
    cmp f:$e100dc
    jne failed
    pla
    cmp f:$e100de
    jne failed
    pea 0
    pea 0
    lda #$6800
    jsl tick_outer
    good
    pla
    cmp f:$e100dc
    jne failed
    pla
    cmp f:$e100de
    jne failed
    lda saved_ticks
    sta [$c4]
    ldy #2
    lda saved_ticks+2
    sta [$c4],y
    rts
tick_outer:
    jsl $fec16c
    rtl

saved_ticks: .dword 0

test_window_events:
    lda #26
    sta f:$000360
    lda #1
    sta $6880
    sta $6882
    lda #new_test_window
    sta $6884
    stz $6886
    lda #old_test_window
    sta $6888
    stz $688a
    stz $688c
    pea 0
    pea $100
    pea 0
    pea event_record
    call $0b06
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record
    cmp #8
    jne failed
    lda event_record+2
    cmp #old_test_window
    jne failed
    lda event_record+14
    and #3
    cmp #2
    jne failed
    lda $6882
    cmp #1
    jne failed
    pea 0
    pea $100
    pea 0
    pea event_record
    call $0a06
    good
    pla
    cmp #$ffff
    jne failed
    lda $6882
    jne failed
    lda $6880
    cmp #1
    jne failed
    pea 0
    pea $100
    pea 0
    pea event_record
    call $0a06
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record+2
    cmp #new_test_window
    jne failed
    lda event_record+14
    and #3
    cmp #3
    jne failed
    lda $6880
    jne failed
    stz $6884
    stz $6888
    call $1306
    good
    ; OS-only queries cannot deliver switch or window events.
    pea $eeee
    pea $200
    pea 0
    pea event_record
    call $1606
    good
    pla
    jne failed
    pea 0
    pea $200
    pea 0
    pea event_record
    call $0b06
    good
    pla
    cmp #$ffff
    jne failed
    lda event_record
    cmp #9
    jne failed
    pea 0
    pea $200
    pea 0
    pea event_record
    call $0a06
    good
    pla
    cmp #$ffff
    jne failed
    pea $eeee
    pea $200
    pea 0
    pea event_record
    call $0b06
    good
    pla
    jne failed
    rts
old_test_window: .word 0,0,0
new_test_window: .word 0,0,$8000

post_native_stub:
    phk
    pea .loword(post_dispatch_rtl-1)
    phd
    pea $6800
    pld
    php
    sei
    jml $fec23e
post_dispatch_rtl:
    rtl

shutdown_native_stub:
    phk
    pea .loword(shutdown_native_dispatch-1)
    jml $febddf
shutdown_native_dispatch:
    jmp failed
