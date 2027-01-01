; irq.s — raster IRQ chain and the CIA1 music clock.
; Live play splits the screen: text menu, multicolor bitmap stage, text
; controls. The music tick stays on CIA1 so cue timing does not depend on
; how long a frame takes to draw.

        .include "uf.inc"
        .export irq_install, irq_remove, frame_flag, frame_count, music_tick
        .export wait_frame
        .import place_sprite
        .import split_on

        .bss
frame_flag:  .res 1
frame_count: .res 2
music_tick:  .res 2
old_irq:     .res 2
old_01:      .res 1
rast_phase:  .res 1
rast_want:   .res 1

        .code

irq_install:
        sei
        lda $0314
        sta old_irq
        lda $0315
        sta old_irq+1

        lda #$7F
        sta $DC0D
        lda $DC0D
        lda hw_latch
        sta $DC04
        lda hw_latch+1
        sta $DC05
        lda #%10000001
        sta $DC0D
        lda #%00010001
        sta $DC0E

        lda $D011
        and #$7F
        sta $D011
        lda #250
        sta $D012
        lda #3
        sta rast_phase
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
        bne @rast
        jmp irq_cia
@rast:  sta $D019
@frame: lda split_on
        beq @doplain
        lda rast_phase
        beq @top
        cmp #1
        beq @stage
        cmp #2
        beq @bottom
@doplain:
        jsr place_sprite
@tick:  lda #1
        sta frame_flag
        inc frame_count
        bne :+
        inc frame_count+1
:       lda split_on
        beq @plain
        jsr mode_text
        lda #49
        sta $D012
        lda #0
        sta rast_phase
        jmp irq_cia
@plain: lda #250
        sta $D012
        lda #3
        sta rast_phase
        jmp irq_cia
@top:   lda #51
        jsr wait_ge
        jsr mode_text
        lda #57
        sta $D012
        lda #1
        sta rast_phase
        jmp irq_cia
@stage: lda #59
        jsr wait_ge
        jsr mode_bitmap
        lda #216
        sta $D012
        lda #2
        sta rast_phase
        jmp irq_cia
@bottom: lda #218
        jsr wait_ge
        jsr mode_text
        lda #250
        sta $D012
        lda #3
        sta rast_phase
        jmp irq_cia

; Wait until the raster is at or past A. Targets are all below line 256.
; If the IRQ is late enough that the raster has wrapped into the next
; frame's upper half, return at once so the handler cannot stall until
; the target line comes around again.
wait_ge:
        sta rast_want
@w:     lda $D011
        bmi @late
        lda $D012
        cmp rast_want
        bcc @w
@late:  rts

irq_cia:
        lda $DC0D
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

; Bank 2 text: screen $8000, charset copied to $8800.
mode_text:
        lda #$3F
        sta $DD02
        lda $DD00
        and #$FC
        ora #$01
        sta $DD00
        lda #$1B
        sta $D011
        lda #$C8
        sta $D016
        lda #$02
        sta $D018
        rts

; Bank 2 multicolor bitmap: matrix $8000, bitmap $A000.
mode_bitmap:
        lda #$3F
        sta $DD02
        lda $DD00
        and #$FC
        ora #$01
        sta $DD00
        lda #$3B
        sta $D011
        lda #$D8
        sta $D016
        lda #$08
        sta $D018
        rts

nmi_stub:
        rti

wait_frame:
        ; If the last loop already missed the frame IRQ, return at once.
        ; Clearing the flag first would wait out a second frame and make a
        ; slightly late loop look twice as slow.
        lda frame_flag
        bne @late
@w:     lda frame_flag
        beq @w
@late:  lda #0
        sta frame_flag
        rts

        .data
hw_latch: .word 17045
        .export hw_latch
