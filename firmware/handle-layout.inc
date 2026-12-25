; Public ROM-01 handle prefix; bytes 12..15 are Phoenix private state.
MM_ATTRIBUTES = 4
MM_OWNER = 6
MM_SIZE = 8
MM_SIZE_HIGH = 10
MM_STATE = 12
MM_EXTRA = 14

; ROM-01 observers also traverse the next/previous links after the prefix.
; Keep Phoenix state at 12..15 and allocate each real master on 32 bytes.
MM_RECORD_SIZE = 32
MM_MASTER_PAGE_SIZE = $2000
MM_NEXT = 16
MM_PREVIOUS = 20
MM_HEAP_HEAD = $e11600
