; firework.s — milestone test burst.
; 8.8 positions, gravity, drawn as coloured stars on the text sky.
; FW_MAX is the current buffer, not a show limit.

        .include "uf.inc"
        .export fw_init, fw_burst, fw_step, fw_active
        .import cur_row, cur_col, cur_colr, put_sc

        .bss
fw_active: .res 1
fx:     .res FW_MAX
fy:     .res FW_MAX
fvx:    .res FW_MAX          ; signed pixels per frame, small
fvy:    .res FW_MAX
flife:  .res FW_MAX
fcol:   .res FW_MAX
fcount: .res 1
seed:   .res 1
slot:   .res 1
burst_row: .res 1
livecnt: .res 1

        .code

fw_init:
        lda #0
        sta fw_active
        sta fcount
        lda #$A5
        sta seed
        rts

rand:   lda seed
        asl
        bcc :+
        eor #$1D
:       sta seed
        rts

; Launch a burst centred near A=column, Y=row. Uses the live pointer if A=$FF.
fw_burst:
        sta slot
        sty burst_row
        lda #0
        sta fcount
        ldx #0
@mk:    cpx #FW_MAX
        bcs @done
        jsr rand
        and #7
        sec
        sbc #3
        sta fvx,x
        jsr rand
        and #7
        sec
        sbc #5
        sta fvy,x
        lda slot
        sta fx,x
        lda burst_row
        sta fy,x
        jsr rand
        and #15
        clc
        adc #12
        sta flife,x
        jsr rand
        and #7
        tay
        lda colors,y
        sta fcol,x
        inc fcount
        inx
        jmp @mk
@done:  lda #1
        sta fw_active
        rts

fw_step:
        lda fw_active
        beq @r
        ldx #0
        lda #0
        sta livecnt
@lp:    cpx fcount
        bcs @fin
        lda flife,x
        beq @nx
        ; erase previous cell if it is inside the sky
        jsr plot_erase
        lda fx,x
        clc
        adc fvx,x
        sta fx,x
        lda fvy,x
        clc
        adc #1                  ; gravity
        sta fvy,x
        lda fy,x
        clc
        adc fvy,x
        sta fy,x
        dec flife,x
        beq @nx
        jsr plot_draw
        inc livecnt
@nx:    inx
        jmp @lp
@fin:   lda livecnt
        bne @r
        sta fw_active
@r:     rts

; Sky is rows 2..14. Rows 15..16 are the placeholder skyline and must
; not be erased when a particle falls through them.
in_sky: ; C=0 if fx/fy of X are on the sky rows 2..14, cols 0..39
        lda fx,x
        cmp #40
        bcs @no
        lda fy,x
        cmp #2
        bcc @no
        cmp #15
        bcs @no
        clc
        rts
@no:    sec
        rts

plot_erase:
        jsr in_sky
        bcs @r
        lda fy,x
        sta cur_row
        lda fx,x
        sta cur_col
        lda #0
        sta cur_colr
        lda #$20
        jsr put_sc
@r:     rts

plot_draw:
        jsr in_sky
        bcs @r
        lda fy,x
        sta cur_row
        lda fx,x
        sta cur_col
        lda fcol,x
        sta cur_colr
        lda #$2A                ; '*'
        jsr put_sc
@r:     rts

        .rodata
colors: .byte 1, 7, 2, 8, 3, 4, 5, 10
