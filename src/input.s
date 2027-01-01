; input.s — 1351 mouse and joystick in either port, plus the keyboard.
; Both ports are polled once per frame. POT settling uses CIA2 timer B so
; the wait does not shrink when turbo is on. Keyboard scanning is separate
; from the port reads: columns are driven only during the matrix scan.

        .include "uf.inc"
        .export input_init, input_poll, input_key
        .export ptr_x, ptr_y, click_edge, rclick_edge
        .export port_dev, key_code, typing
        .export place_sprite
        .import menu_nav

        .bss
spr_msb:     .res 1          ; IRQ-safe sprite X high bit; do not use $FE here
ptr_x:       .res 2          ; 0..319
ptr_y:       .res 1          ; 0..199
click_edge:  .res 1
rclick_edge: .res 1
key_code:    .res 1
typing:      .res 1
port_dev:    .res 2          ; classification per port
potx:        .res 2
poty:        .res 2
oldx:        .res 2
oldy:        .res 2
seen:        .res 2          ; first POT sample discarded
joy:         .res 2          ; raw active-low port bits
joy_prev:    .res 2
btn_prev:    .res 1
rbtn_prev:   .res 1
up_pend:     .res 2          ; deferred up / right-button
mouse_sc:    .res 2
joy_sc:      .res 2
key_prev:    .res 1
key_hold:    .res 1
shift_on:    .res 1
dc00_save:   .res 1
rawd:        .res 1
porti:       .res 1
key_bits:    .res 1
joyforce:    .res 1          ; port-1 bits held low, forced high during key scan
key_mask:    .res 1
joy_bits:    .res 1
rbtn_now:    .res 1

        .code

input_init:
        lda #160
        sta ptr_x
        lda #0
        sta ptr_x+1
        lda #100
        sta ptr_y
        lda #0
        sta click_edge
        sta rclick_edge
        sta key_code
        sta typing
        sta port_dev
        sta port_dev+1
        sta seen
        sta seen+1
        sta mouse_sc
        sta mouse_sc+1
        sta joy_sc
        sta joy_sc+1
        sta key_prev
        sta btn_prev
        sta rbtn_prev
        sta up_pend
        sta up_pend+1
        ; Sprite 0: pointer. Data copied by video_init.
        lda #1
        sta $D015
        lda #7                  ; yellow
        sta $D027
        lda #0
        sta $D01C               ; hires sprite
        sta $D017
        sta $D01D
        rts

; CIA2 timer B, about 700 us. Independent of CPU speed.
; Wait for the one-shot start bit to clear. The interrupt flag can be
; missed if anything reads $DD0D, and a one-shot that has already stopped
; would otherwise spin forever. That hang showed up on NTSC in VICE.
sid_settle:
        lda #<700
        sta $DD06
        lda #>700
        sta $DD07
        lda #%00011001          ; start, force load, one-shot
        sta $DD0F
        ldy #0
@w:     lda $DD0F
        and #$01
        beq @done
        dey
        bne @w
@done:  rts

; Read both POT pairs and both digital ports. Leaves CIA restored.
read_ports:
        lda $DC00
        sta dc00_save

        lda #$7F                ; port 1 pots
        sta $DC00
        jsr sid_settle
        lda $D419
        sta potx
        lda $D41A
        sta poty

        lda #$BF                ; port 2 pots
        sta $DC00
        jsr sid_settle
        lda $D419
        sta potx+1
        lda $D41A
        sta poty+1

        lda #$FF                ; no key columns: joystick bits only
        sta $DC00
        lda $DC01
        sta joy                 ; port 1
        lda $DC00
        sta joy+1               ; port 2

        lda dc00_save
        sta $DC00
        rts

; 7-bit wrapped delta, new in A, old in Y. Returns signed delta in A.
; C=1 if the jump is too large to be a mouse step.
pot_delta:
        sta rawd
        sty key_bits
        sec
        sbc key_bits
        and #$7F
        cmp #$40
        bcc @pos
        ora #$80                ; negative
        cmp #$C4                ; < -60
        bcc @bad
        clc
        rts
@pos:   cmp #61
        bcs @bad
        clc
        rts
@bad:   sec
        rts

; Apply mouse delta for port X (0 or 1) if classified as mouse or still unknown
; and the pots moved.
apply_mouse:
        stx porti
        lda seen,x
        bne :+
        lda potx,x
        sta oldx,x
        lda poty,x
        sta oldy,x
        lda #1
        sta seen,x
        rts
:       lda port_dev,x
        cmp #DEV_JOY
        beq @joyport
        lda potx,x
        ldy oldx,x
        jsr pot_delta
        bcs @yd
        pha
        lda rawd
        sta oldx,x
        pla
        beq @yd
        ; any real mouse step classifies the port
        pha
        lda #DEV_MOUSE
        sta port_dev,x
        pla
        jsr add_x
@yd:    ldx porti
        lda poty,x
        ldy oldy,x
        jsr pot_delta
        bcs @done
        pha
        lda rawd
        ldx porti
        sta oldy,x
        pla
        beq @done
        ; mouse Y is inverted
        eor #$FF
        clc
        adc #1
        jsr add_y
        ldx porti
        lda #DEV_MOUSE
        sta port_dev,x
@done:  rts
@joyport:
        ; Keep the reference fresh so a later reclassify does not jump.
        lda potx,x
        sta oldx,x
        lda poty,x
        sta oldy,x
        rts

add_x:  ; signed A
        cmp #$80
        bcs @neg
        clc
        adc ptr_x
        sta ptr_x
        lda ptr_x+1
        adc #0
        sta ptr_x+1
        jmp clamp_x
@neg:   clc
        adc ptr_x
        sta ptr_x
        lda ptr_x+1
        adc #$FF
        sta ptr_x+1
clamp_x:
        lda ptr_x+1
        bmi @zero
        beq @lo
        lda ptr_x
        cmp #<320
        bcc @ok
        lda #<319
        sta ptr_x
        lda #1
        sta ptr_x+1
@ok:    rts
@lo:    rts
@zero:  lda #0
        sta ptr_x
        sta ptr_x+1
        rts

add_y:  cmp #$80
        bcs @neg
        clc
        adc ptr_y
        bcs @max
        cmp #200
        bcc @st
@max:   lda #199
@st:    sta ptr_y
        rts
@neg:   clc
        adc ptr_y
        bcs @st2
        lda #0
@st2:   sta ptr_y
        rts

; Joystick motion for port X. 3 pixels per frame.
apply_joy:
        stx porti
        lda port_dev,x
        cmp #DEV_MOUSE
        beq @r
        lda joy,x
        sta joy_bits
        ; directions are active low
        lda joy_bits
        and #$0E                ; down, left, right (not up yet)
        cmp #$0E
        beq @uponly
        ; a direction identifies a joystick when the port is not a mouse
        lda port_dev,x
        bne @move
        lda #DEV_JOY
        sta port_dev,x
@move:  lda joy_bits
        lsr                     ; up
        bcs @dn
        ; up is joystick-up only after classification; handled by caller
@dn:    lda joy_bits
        lsr
        lsr                     ; down -> C
        bcs @lf
        lda #3
        jsr add_y
@lf:    ldx porti
        lda joy,x
        lsr
        lsr
        lsr                     ; left
        bcs @rt
        lda #$FD
        jsr add_x
@rt:    ldx porti
        lda joy,x
        lsr
        lsr
        lsr
        lsr                     ; right
        bcs @r
        lda #3
        jsr add_x
@r:     rts
@uponly:
        rts

; Up: on a mouse, this is the right button. On an unclassified port, defer.
handle_up:
        ldx #0
@lp:    lda joy,x
        and #$01
        bne @rel                ; released
        ; pressed
        lda port_dev,x
        cmp #DEV_MOUSE
        beq @rbtn
        cmp #DEV_JOY
        beq @jup
        lda #1
        sta up_pend,x
        jmp @nx
@jup:   lda #$FD
        jsr add_y
        jmp @nx
@rbtn:  jmp @nx
@rel:   lda up_pend,x
        beq @nx
        lda #0
        sta up_pend,x
        lda port_dev,x
        cmp #DEV_MOUSE
        beq @nx
        ; released with no mouse motion: treat as joystick up
        lda #DEV_JOY
        sta port_dev,x
        lda #$FD
        jsr add_y
@nx:    inx
        cpx #2
        bne @lp
        rts

buttons:
        lda #0
        sta click_edge
        sta rclick_edge
        ; fire = bit 4, active low, either port
        lda joy
        and joy+1
        and #$10
        beq @down
        lda #0
        sta btn_prev
        jmp @rb
@down:  lda btn_prev
        bne @rb
        lda #1
        sta btn_prev
        sta click_edge
@rb:    ; right button: up bit on a port classified as mouse
        lda #0
        sta rbtn_now
        ldx #0
@p:     lda port_dev,x
        cmp #DEV_MOUSE
        bne @n
        lda joy,x
        and #$01
        bne @n
        lda #1
        sta rbtn_now
@n:     inx
        cpx #2
        bne @p
        lda rbtn_now
        beq @rup
        lda rbtn_prev
        bne @out
        lda #1
        sta rbtn_prev
        sta rclick_edge
        rts
@rup:   lda #0
        sta rbtn_prev
@out:   rts

; Keyboard matrix. Returns ASCII in A, 0 if none. Edge-triggered with repeat.
scan_key:
        lda #0
        sta shift_on
        ; Port 1 fire and directions share CIA1 port B with the keyboard
        ; rows. A mouse click otherwise reads as F1 (column 0, row 4).
        ; Sample the port here: the earlier joystick read can land just
        ; before the button goes down, and one false F1 opens the Help menu.
        lda $DC00
        pha
        lda #$FF
        sta $DC00
        lda $DC01
        eor #$FF
        and #$1F
        sta joyforce
        pla
        sta $DC00
        ; shift keys: left shift row 1 col 7, right shift row 6 col 4
        lda #%11111101
        sta $DC00
        lda $DC01
        ora joyforce
        and #$80
        bne :+
        lda #1
        sta shift_on
:       lda #%10111111
        sta $DC00
        lda $DC01
        ora joyforce
        and #$10
        bne :+
        lda #1
        sta shift_on
:
        ldx #0                  ; column
        lda #$FE
        sta key_mask
@col:   lda key_mask
        sta $DC00
        lda $DC01
        ora joyforce
        sta key_bits
        ldy #0
@row:   lda key_bits
        and rowbit,y
        bne @nk
        ; pressed
        txa
        asl
        asl
        asl
        sta rawd
        tya
        clc
        adc rawd
        tax
        lda shift_on
        beq @un
        lda keytab_s,x
        jmp @got
@un:    lda keytab,x
        jmp @got
@nk:    iny
        cpy #8
        bne @row
        sec
        rol key_mask
        inx
        cpx #8
        bne @col
        lda #$FF
        sta $DC00
        lda #0
        rts
@got:   pha
        lda #$FF
        sta $DC00
        pla
        rts

input_key:
        lda key_code
        rts

input_poll:
        lda #0
        sta key_code
        jsr read_ports

        lda typing
        bne @keys               ; pointer frozen while a text field is active

        ldx #0
        jsr apply_mouse
        ldx #1
        jsr apply_mouse
        jsr handle_up
        ldx #0
        jsr apply_joy
        ldx #1
        jsr apply_joy
        jsr buttons

        ; Cursor keys nudge the pointer, except while a menu owns them.
        lda menu_nav
        beq :+
        jmp @keys
:       jsr scan_key
        pha
        cmp #$11                ; down
        bne :+
        lda #8
        jsr add_y
:       pla
        pha
        cmp #$91                ; up
        bne :+
        lda #$F8
        jsr add_y
:       pla
        pha
        cmp #$1D                ; right
        bne :+
        lda #8
        jsr add_x
:       pla
        cmp #$9D                ; left
        bne @keep
        lda #$F8
        jsr add_x
@keep:  ; fall through to key edge, but scan again below
        jmp @edge

@keys:  jsr scan_key
@edge:  ; A = current key from the last scan. Re-scan for a stable value.
        jsr scan_key
        cmp key_prev
        beq @held
        sta key_prev
        lda #0
        sta key_hold
        lda key_prev
        sta key_code
        rts
@held:  lda key_prev
        beq @none
        inc key_hold
        lda key_hold
        cmp #20
        bcc @none
        cmp #24
        bcs @rep
        rts
@rep:   lda #16
        sta key_hold
        lda key_prev
        sta key_code
@none:  rts

place_sprite:
        lda ptr_x
        clc
        adc #24
        sta $D000
        lda ptr_x+1
        adc #0
        and #1
        sta spr_msb
        lda $D010
        and #$FE
        ora spr_msb
        sta $D010
        lda ptr_y
        clc
        adc #50
        sta $D001
        rts

        .rodata
rowbit: .byte $01,$02,$04,$08,$10,$20,$40,$80

; Unshifted matrix, column-major, 8 rows each. 0 = no character.
; Cursor codes use PETSCII-style values so the UI can test them:
; $11 down, $91 up, $1D right, $9D left, $0D return, $14 del, $03 stop, $85 F1.
keytab:
        ; col 0
        .byte $14, $0D, $1D, $87, $85, $86, $88, $11
        ; col 1
        .byte '3', 'W', 'A', '4', 'Z', 'S', 'E', 0
        ; col 2
        .byte '5', 'R', 'D', '6', 'C', 'F', 'T', 'X'
        ; col 3
        .byte '7', 'Y', 'G', '8', 'B', 'H', 'U', 'V'
        ; col 4
        .byte '9', 'I', 'J', '0', 'M', 'K', 'O', 'N'
        ; col 5
        .byte '+', 'P', 'L', '-', '.', ':', '@', ','
        ; col 6
        .byte $5C, '*', ';', $13, 0, '=', '^', '/'
        ; col 7
        .byte '1', '_', 0, '2', ' ', 0, 'Q', $03

keytab_s:
        ; shifted: letters stay letters (UI is uppercase); digits become symbols we ignore
        .byte $14, $0D, $9D, $87, $85, $86, $88, $91
        .byte '3', 'W', 'A', '4', 'Z', 'S', 'E', 0
        .byte '5', 'R', 'D', '6', 'C', 'F', 'T', 'X'
        .byte '7', 'Y', 'G', '8', 'B', 'H', 'U', 'V'
        .byte '9', 'I', 'J', '0', 'M', 'K', 'O', 'N'
        .byte '+', 'P', 'L', '-', '.', ':', '@', ','
        .byte $5C, '*', ';', $13, 0, '=', '^', '/'
        .byte '1', '_', 0, '2', ' ', 0, 'Q', $03
