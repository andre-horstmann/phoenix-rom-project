; Native mouse/keyboard firmware state, outside all master and WAP tables.
MOUSE_X = $e11010
MOUSE_Y = $e11012
MIN_X = $e11014
MAX_X = $e11016
MIN_Y = $e11018
MAX_Y = $e1101a
MOUSE_MODE = $e1101c
MOUSE_BUTTONS = $e1101e       ; Bits 0/1: current buttons down.
MOUSE_LAST = $e11020
MOUSE_STATUS = $e11022
MOUSE_MODIFIERS = $e11024
TICKS = $e100dc               ; Shared counter owned by heartbeat.s.
