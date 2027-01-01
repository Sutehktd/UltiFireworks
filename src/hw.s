; hw.s — PAL/NTSC, CPU speed, turbo registers, Ultimate command interface,
; REU, boot device, and full/reduced mode selection.
;
; Turbo registers are read before they are written. A stock C64 leaves
; $D030/$D031 as unused VIC addresses (typically $FF); an arbitrary read is
; never treated as proof of turbo. Writability is a reversible read-back,
; and the original values are restored immediately. Measured speed, not the
; requested index, selects the mode. Full mode needs >= 8 MHz and >= 512 KB.

        .include "uf.inc"
        .export hw_detect, hw_measure
        .export hw_pal, hw_mhz, hw_mode, hw_reu_kb, hw_bootdev
        .export hw_turbo_kind, hw_uci, hw_msg
        .export turbo_save, turbo_slow, turbo_restore
        .import reu_detect, reu_banks, reu_present

        .bss
hw_pal:        .res 1      ; 1 = PAL
hw_mhz:        .res 1      ; measured MHz, clamped to 1..64
hw_mode:       .res 1
hw_reu_kb:     .res 2      ; banks * 64
hw_bootdev:    .res 1
hw_turbo_kind: .res 1      ; 0 none, 1 U64 registers, 2 enable-bit
hw_uci:        .res 1
hw_msg:        .res 1      ; 1 = show the missing-feature notice
orig30:        .res 1
orig31:        .res 1
sav30:         .res 1
sav31:         .res 1
elapsed:       .res 2
blanked:       .res 1

        .code

; ---------------------------------------------------------------- video
; Count raster lines in one frame. PAL has 312 lines, NTSC 262/263.
hw_video:
        lda #0
        sta hw_pal
        ; Sync to raster line 0, then watch the lines above 255.
        ; PAL reaches line 311; NTSC wraps near line 262. Raster registers
        ; are read directly, so CPU speed does not change the result.
@s1:    lda $D011
        bmi @s1
@s2:    lda $D012
        bne @s2
@hi:    lda $D011
        bpl @hi
@chk:   lda $D011
        bpl @ntsc
        lda $D012
        cmp #20
        bcc @chk
        lda #1
        sta hw_pal
@ntsc:  rts

; ---------------------------------------------------------------- speed
; Blank the display, time a fixed CPU loop against CIA2 timer A.
; CIA2 runs at the 1 MHz bus clock, so fewer elapsed ticks means a faster CPU.
; Returns elapsed ticks in elapsed (lo/hi). Interrupts must already be off
; or the caller accepts the short blank.
hw_measure:
        lda $D011
        sta blanked
        and #$EF                ; display off: no badlines
        sta $D011

        lda #$7F
        sta $DD0D               ; CIA2 IRQs off
        lda $DD0D
        lda #$FF
        sta $DD04
        sta $DD05
        lda #%00010001          ; start, force load, continuous
        sta $DD0E

        ldx #80
@o:     ldy #50
@i:     dey
        bne @i
        dex
        bne @o

        lda $DD04
        sta elapsed
        lda $DD05
        sta elapsed+1
        ; elapsed ticks = $FFFF - timer
        lda #$FF
        sec
        sbc elapsed
        sta elapsed
        lda #$FF
        sbc elapsed+1
        sta elapsed+1

        lda blanked
        sta $D011
        rts

; Convert elapsed CIA ticks to a rough MHz figure.
; The loop is about 80*50*5 = 20000 CPU cycles plus overhead (~21000).
; At 1 MHz the CIA sees about 21000 ticks. mhz ~= 21000 / ticks.
; Use 16-bit divide: 21000 / elapsed.
ticks_to_mhz:
        lda elapsed
        ora elapsed+1
        bne :+
        lda #64
        sta hw_mhz
        rts
:       ; If elapsed >= 12000, call it 1 MHz (stock, with margin).
        lda elapsed+1
        cmp #>12000
        bcc @fast
        bne @one
        lda elapsed
        cmp #<12000
        bcc @fast
@one:   lda #1
        sta hw_mhz
        rts
@fast:  ; mhz = 21000 / elapsed, 8-bit result
        lda #<21000
        sta $FB
        lda #>21000
        sta $FC
        lda #0
        sta hw_mhz
@div:   lda $FB
        sec
        sbc elapsed
        sta $FD
        lda $FC
        sbc elapsed+1
        bcc @done
        sta $FC
        lda $FD
        sta $FB
        inc hw_mhz
        bne @div
@done:  lda hw_mhz
        bne :+
        lda #1
        sta hw_mhz
:       cmp #65
        bcc :+
        lda #64
        sta hw_mhz
:       rts

; ---------------------------------------------------------------- UCI
; Command interface present when $DF1D reads $C9 or $49 (bit 7 clear -> $49).
uci_present:
        lda $DF1D
        and #$7F
        cmp #$49
        beq @yes
        lda #0
        sta hw_uci
        clc
        rts
@yes:   lda #1
        sta hw_uci
        sec
        rts

; ---------------------------------------------------------------- turbo
; Reversible write test. C=1 if the register kept the new value.
; Always restores the original byte before returning.
; X = 0 for $D030, 1 for $D031.
probe_reg:
        cpx #0
        bne @r31
        lda $D030
        sta $FD
        eor #$01
        sta $D030
        lda $D030
        cmp $FD
        php
        lda $FD
        sta $D030
        plp
        beq @nw
        sec
        rts
@r31:   lda $D031
        sta $FD
        eor #$0F
        sta $D031
        lda $D031
        cmp $FD
        php
        lda $FD
        sta $D031
        plp
        beq @nw
        sec
        rts
@nw:    clc
        rts

hw_turbo:
        lda #0
        sta hw_turbo_kind
        lda $D030
        sta orig30
        lda $D031
        sta orig31

        jsr uci_present         ; result stored; detection still uses read-back

        ldx #1
        jsr probe_reg
        bcc @try30
        ; $D031 is writable. U64 Turbo Registers mode when $D030 reads $FF.
        lda orig30
        cmp #$FF
        bne @try30
        lda #1
        sta hw_turbo_kind
        lda #15                 ; highest index; speed is measured afterwards
        sta $D031
        rts
@try30: ldx #0
        jsr probe_reg
        bcc @none
        lda #2
        sta hw_turbo_kind
        lda orig30
        ora #$01                ; enable the speed chosen in the Ultimate menu
        sta $D030
        rts
@none:  ; Leave the current speed alone (Off, Manual, or stock).
        lda orig30
        sta $D030
        lda orig31
        sta $D031
        rts

; Drop to 1 MHz for an IEC transfer. Safe if registers are absent ($FF).
turbo_save:
        lda $D030
        sta sav30
        lda $D031
        sta sav31
        rts

turbo_slow:
        lda sav30
        cmp #$FF
        beq :+
        and #$FE
        sta $D030
:       lda sav31
        cmp #$FF
        beq :+
        lda #0
        sta $D031
:       rts

turbo_restore:
        lda sav31
        cmp #$FF
        beq :+
        sta $D031
:       lda sav30
        cmp #$FF
        beq :+
        sta $D030
:       rts

; ---------------------------------------------------------------- REU KB
reu_to_kb:
        lda #0
        sta hw_reu_kb
        sta hw_reu_kb+1
        lda reu_present
        beq @r
        ; 256 banks = 16384 KB
        lda reu_banks+1
        beq :+
        lda #<16384
        sta hw_reu_kb
        lda #>16384
        sta hw_reu_kb+1
        rts
:       ; kb = banks * 64
        lda reu_banks
        sta hw_reu_kb
        lda #0
        sta hw_reu_kb+1
        ldx #6
@s:     asl hw_reu_kb
        rol hw_reu_kb+1
        dex
        bne @s
@r:     rts

; ---------------------------------------------------------------- mode
hw_mode_sel:
        lda #MODE_REDUCED
        sta hw_mode
        lda #0
        sta hw_msg
        lda hw_mhz
        cmp #8
        bcc @slow
        ; turbo ok
        lda hw_reu_kb+1
        cmp #>512
        bcc @needreu
        bne @full
        lda hw_reu_kb
        cmp #<512
        bcc @needreu
@full:  lda #MODE_FULL
        sta hw_mode
        rts
@needreu:
        lda #1                  ; turbo without a sufficient REU
        sta hw_msg
        rts
@slow:  lda reu_present
        beq @r                  ; stock: reduced, no prompt
        lda #1                  ; REU present, turbo missing
        sta hw_msg
@r:     rts

; ---------------------------------------------------------------- entry
hw_detect:
        lda $BA
        sta hw_bootdev
        bne :+
        lda #8
        sta hw_bootdev
:       jsr hw_video
        jsr hw_measure
        jsr ticks_to_mhz
        jsr hw_turbo
        jsr hw_measure
        jsr ticks_to_mhz
        jsr reu_detect
        jsr reu_to_kb
        jsr hw_mode_sel
        rts
