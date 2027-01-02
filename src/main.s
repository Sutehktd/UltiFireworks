; main.s — BASIC stub, startup, and the frame loop.

        .include "uf.inc"
        .import hw_detect, hw_pal, hw_turbo_ok
        .import ui_refuse
        .import irq_install, irq_remove, wait_frame, hw_latch
        .import video_init, input_init, input_poll
        .import ui_init, ui_frame, ui_want_exit
        .import place_sprite, split_on

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        .word nextln
        .word 10
        .byte $9E
        .byte "2061", 0
nextln: .word 0

        .code
start:
        sei
        cld
        ldx #$FF
        txs
        jsr clear_bss
        jsr hw_detect
        lda hw_pal
        beq @ntsc
        lda #<19656
        sta hw_latch
        lda #>19656
        sta hw_latch+1
        jmp @go
@ntsc:  lda #<17045
        sta hw_latch
        lda #>17045
        sta hw_latch+1
@go:    jsr video_init
        lda hw_turbo_ok
        bne @run
        ; Release builds stop here on a machine without turbo.
        jsr ui_refuse
@halt:  jmp @halt
@run:   jsr input_init
        jsr irq_install
        jsr ui_init
        jsr place_sprite

loop:   jsr wait_frame
        jsr input_poll
        jsr ui_frame
        ; Live play draws in VIC bank 2. Re-select it every frame so a
        ; stray bank change cannot leave the VIC showing the wrong RAM.
        lda split_on
        beq @exit
        lda #$3F
        sta $DD02
        lda $DD00
        and #$FC
        ora #$01
        sta $DD00
@exit:  lda ui_want_exit
        beq loop

        jsr irq_remove
        lda #$37
        sta $01
        lda #0
        sta $D015
        jsr $FF81               ; CINT, documented KERNAL
        jsr $FF84               ; IOINIT
        cli
        rts

        ; ld65 c64 entry: the linker looks for a start address only if we
        ; export it. The BASIC stub SYS 2061 lands on `start` when the
        ; header is 12 bytes at $0801. Confirm at link time.
clear_bss:
        lda #<__BSS_RUN__
        sta $FB
        lda #>__BSS_RUN__
        sta $FC
        lda #<__BSS_SIZE__
        sta $FD
        lda #>__BSS_SIZE__
        sta $FE
        ldy #0
@lp:    lda $FD
        ora $FE
        beq @done
        lda #0
        sta ($FB),y
        inc $FB
        bne :+
        inc $FC
:       lda $FD
        bne :+
        dec $FE
:       dec $FD
        jmp @lp
@done:  rts

        .export start
        .import __BSS_RUN__, __BSS_SIZE__
