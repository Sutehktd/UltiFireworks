; UltiFireworks shared equates and imports.
; Legal 6502/6510 only. Screen codes, not PETSCII, are written to $0400.

SCREEN   = $0400
COLRAM   = $D800
VIC      = $D000
CIA1     = $DC00
CIA2     = $DD00
SID      = $D400

; KERNAL jump table (documented entries only)
SETLFS   = $FFBA
SETNAM   = $FFBD
OPEN     = $FFC0
CLOSE    = $FFC3
CHKIN    = $FFC6
CHKOUT   = $FFC9
CLRCHN   = $FFCC
CHRIN    = $FFCF
CHROUT   = $FFD2
READST   = $FFB7
LISTEN   = $FFB1
UNLSN    = $FFAE
SECOND   = $FF93

; Pointer sprite sits in the cassette buffer; pointer byte at $07F8.
SPRDATA  = $0340
SPRPTR   = $07F8

; Particle pool for the milestone test burst. This is the current working
; set, not a product cap: the engine milestone allocates from free RAM.
FW_MAX   = 64

; Port classification
DEV_NONE = 0
DEV_MOUSE= 1
DEV_JOY  = 2

; Run mode
MODE_REDUCED = 0
MODE_FULL    = 1

; UI screens
SCR_HOME = 0
SCR_EDIT = 1
SCR_LIVE = 2
SCR_HW   = 3
SCR_HELP = 4
SCR_TEXT = 5
SCR_STUB = 6
SCR_MSG  = 7
