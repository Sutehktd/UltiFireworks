; video.s — text screen helpers, lowercase charset, pointer sprite.

        .include "uf.inc"
        .export video_init, cls, put_sc, print_at, hline, fill_rect
        .export ascii_sc, cur_row, cur_col, cur_colr

        .bss
cur_row:  .res 1
cur_col:  .res 1
cur_colr: .res 1
strp:     .res 2
tmpc:     .res 1
span:     .res 1
high:     .res 1
row0:     .res 1
idx:      .res 1
wide:     .res 1

        .code

video_init:
        lda #0
        sta $D020
        sta $D021
        lda #$17                ; screen $0400, lowercase charset $1800
        sta $D018
        lda $D016
        and #$EF
        sta $D016
        lda #$1B
        sta $D011
        jsr cls
        jsr copy_sprite
        lda #13                 ; $0340 / 64
        sta SPRPTR
        rts

cls:    ldx #0
        lda #$20
@s:     sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #14
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        lda #$20
        inx
        bne @s
        rts

; $FB/$FC = screen address, $FD/$FE = colour address, from cur_row/cur_col.
cell_addr:
        lda #0
        sta $FC
        lda cur_row
        asl
        rol $FC
        asl
        rol $FC
        asl
        rol $FC
        asl
        rol $FC
        asl
        rol $FC                 ; row * 32
        sta $FB
        lda cur_row
        asl
        asl
        asl                     ; row * 8
        clc
        adc $FB
        sta $FB
        lda $FC
        adc #0
        sta $FC
        lda $FB
        clc
        adc cur_col
        sta $FB
        lda $FC
        adc #0
        sta $FC
        lda $FB
        sta $FD
        lda $FC
        clc
        adc #$D8
        sta $FE
        lda $FC
        clc
        adc #$04
        sta $FC
        rts

; A = screen code. Writes char and cur_colr, advances column.
put_sc: sta tmpc
        lda cur_col
        cmp #40
        bcs @no
        lda cur_row
        cmp #25
        bcs @no
        jsr cell_addr
        ldy #0
        lda tmpc
        sta ($FB),y
        lda cur_colr
        sta ($FD),y
        inc cur_col
@no:    rts

ascii_sc:
        cmp #'A'
        bcc @low
        cmp #'Z'+1
        bcs @low
        rts
@low:   cmp #'a'
        bcc @punct
        cmp #'z'+1
        bcs @punct
        sec
        sbc #$60
        rts
@punct: cmp #'['
        bne :+
        lda #$1B
        rts
:       cmp #']'
        bne :+
        lda #$1D
        rts
:       rts

; A/Y = string pointer. Prints at cur_row/cur_col in cur_colr.
print_at:
        sta $F9
        sty $FA
        ldy #0
        sty idx
@lp:    ldy idx
        lda ($F9),y
        beq @done
        jsr ascii_sc
        jsr put_sc
        inc idx
        bne @lp
@done:  rts

; A = screen code, X = count.
hline:  sta tmpc
        stx wide
@lp:    lda wide
        beq @d
        lda tmpc
        jsr put_sc
        dec wide
        jmp @lp
@d:     rts

; A = screen code, X = width, Y = height. Uses cur_row/cur_col.
fill_rect:
        sta tmpc
        stx $F6
        sty high
        lda cur_row
        sta row0
        lda cur_col
        sta $F7
@row:   lda high
        beq @done
        lda $F7
        sta cur_col
        ldx $F6
        lda tmpc
        jsr hline
        inc cur_row
        dec high
        jmp @row
@done:  lda row0
        sta cur_row
        lda $F7
        sta cur_col
        rts

copy_sprite:
        ldx #62
@c:     lda arrow,x
        sta SPRDATA,x
        dex
        bpl @c
        lda #0
        sta SPRDATA+63
        rts

        .rodata
arrow:
        .byte %10000000,%00000000,%00000000
        .byte %11000000,%00000000,%00000000
        .byte %11100000,%00000000,%00000000
        .byte %11110000,%00000000,%00000000
        .byte %11111000,%00000000,%00000000
        .byte %11111100,%00000000,%00000000
        .byte %11111110,%00000000,%00000000
        .byte %11111111,%00000000,%00000000
        .byte %11111111,%10000000,%00000000
        .byte %11111100,%00000000,%00000000
        .byte %11001100,%00000000,%00000000
        .byte %11000110,%00000000,%00000000
        .byte %10000110,%00000000,%00000000
        .byte %00000011,%00000000,%00000000
        .byte %00000011,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
        .byte %00000000,%00000000,%00000000
