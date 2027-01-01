; irq.s — raster IRQ for the frame flag and sprite update, CIA1 timer for
; the music clock. Music runs from the CIA so cue timing does not depend on
; how long a frame takes to draw. The player itself arrives in a later
; milestone; the tick is already counted here.

        .include "uf.inc"
        .export irq_install, irq_remove, frame_flag, frame_count, music_tick
        .export wait_frame
        .import place_sprite

        .bss
frame_flag:  .res 1
frame_count: .res 2
music_tick:  .res 2
old_irq:     .res 2
old_01:      .res 1

        .code

irq_install:
        sei
        lda $0314
        sta old_irq
        lda $0315
        sta old_irq+1

        ; CIA1 timer A: music clock at the video rate.
        lda #$7F
        sta $DC0D
        lda $DC0D
        lda hw_latch
        sta $DC04
        lda hw_latch+1
        sta $DC05
        lda #%10000001          ; enable timer A IRQ
        sta $DC0D
        lda #%00010001          ; start, force load, continuous
        sta $DC0E

        ; VIC raster IRQ at line 250 (lower border).
        lda $D011
        and #$7F
        sta $D011
        lda #250
        sta $D012
        lda $D01A
        ora #$01
        sta $D01A
        lda $D019
        sta $D019

        lda #<nmi_stub
        sta $FFFA
        lda #>nmi_stub
        sta $FFFB
        lda #<irq_handler
        sta $FFFE
        lda #>irq_handler
        sta $FFFF
        ; KERNAL out, I/O in, so the CPU fetches our RAM vectors.
        lda $01
        sta old_01
        lda #$35
        sta $01
        cli
        rts

irq_remove:
        sei
        lda #$37
        sta $01
        lda old_irq
        sta $0314
        lda old_irq+1
        sta $0315
        lda #0
        sta $D01A
        lda #$7F
        sta $DC0D
        lda $DC0D
        ; Restore the KERNAL CIA timer (~60 Hz) so BASIC keeps time.
        lda #37
        sta $DC04
        lda #64
        sta $DC05
        lda #$81
        sta $DC0D
        cli
        rts

irq_handler:
        pha
        txa
        pha
        tya
        pha

        lda $D019
        and #$01
        beq @cia
        sta $D019
        jsr place_sprite
        lda #1
        sta frame_flag
        inc frame_count
        bne @cia
        inc frame_count+1

@cia:   lda $DC0D
        and #$01
        beq @out
        inc music_tick
        bne @out
        inc music_tick+1
@out:   pla
        tay
        pla
        tax
        pla
        rti

nmi_stub:
        rti

wait_frame:
        lda #0
        sta frame_flag
@w:     lda frame_flag
        beq @w
        rts

        .data
; Filled by main after PAL/NTSC detection. NTSC 17045, PAL 19656.
hw_latch: .word 17045
        .export hw_latch
