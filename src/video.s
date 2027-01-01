; video.s — text screen helpers, lowercase charset, pointer sprite.

        .include "uf.inc"
        .export video_init, cls, put_sc, print_at, hline, fill_rect
        .export ascii_sc, cur_row, cur_col, cur_colr
        .export video_text, video_live, screen_hi, vid_live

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
screen_hi: .res 1          ; $04 text bank 0, $80 live bank 2
vid_live: .res 1
coloff:   .res 1
colhi:    .res 1
blit_x:   .res 1

        .code

video_init:
        lda #0
        sta $D020
        sta $D021
        sta vid_live
        lda #$04
        sta screen_hi
        jsr video_text
        jsr copy_font
        jsr cls
        jsr copy_sprite
        lda #13                 ; $0340 / 64
        sta SPRPTR
        rts

; Bank 0 text mode. Menus, dialogs, and the home screen use this.
video_text:
        lda #0
        sta vid_live
        lda #$04
        sta screen_hi
        lda #$3F                ; CIA2 port A drives the VIC bank bits
        sta $DD02
        lda $DD00
        ora #$03                ; VIC bank 0
        sta $DD00
        lda #$17                ; screen $0400, lowercase charset $1800
        sta $D018
        lda $D016
        and #$EF
        sta $D016
        lda #$1B
        sta $D011
        lda #13
        sta SPRPTR
        rts

; Bank 2 live stage. The raster IRQ splits text rows from the bitmap.
video_live:
        lda #1
        sta vid_live
        lda #$80
        sta screen_hi
        lda #$3F
        sta $DD02
        lda $DD00
        and #$FC
        ora #$01                ; VIC bank 2
        sta $DD00
        lda #$1B
        sta $D011
        lda #$C8
        sta $D016
        lda #$02                ; screen $8000, charset $8800
        sta $D018
        lda #48                 ; $8C00 / 64
        sta SPRPTR2
        rts

; Copy the lowercase ROM font to $8800 so live-play text can be drawn
; into the bitmap. $01=$33 maps the character ROM at $D000.
copy_font:
        lda $01
        pha
        lda #$33
        sta $01
        lda #<$D800
        sta $FB
        lda #>$D800
        sta $FC
        lda #<$8800
        sta $FD
        lda #>$8800
        sta $FE
        ldx #8
        ldy #0
@c:     lda ($FB),y
        sta ($FD),y
        iny
        bne @c
        inc $FC
        inc $FE
        dex
        bne @c
        pla
        sta $01
        rts

cls:    lda #0
        sta $FB
        lda screen_hi
        sta $FC
        lda #<1000
        sta span
        lda #>1000
        sta high
        ldy #0
        ; Live clears: row 0 and rows 21-24 are text, the stage is colour cells.
@s:     lda vid_live
        beq @sp
        lda $FC
        cmp #$83
        bcc @notail
        lda $FB
        cmp #$48
        bcs @sp
        jmp @blk
@notail: lda $FC
        cmp #$80
        bne @blk
        lda $FB
        cmp #40
        bcc @sp
@blk:   lda #$10
        jmp @st
@sp:    lda #$20
@st:    sta ($FB),y
        inc $FB
        bne :+
        inc $FC
:       lda span
        bne :+
        dec high
:       dec span
        lda span
        ora high
        bne @s
        ldx #0
        lda #14
@c:     sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne @c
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
        adc screen_hi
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
        lda vid_live
        beq @text
        ; Live play keeps the menu and the control rows in text mode.
        ; Stage rows are the bitmap, so a character there is not stored
        ; in the colour matrix.
        lda cur_row
        beq @text
        cmp #21
        bcs @text
        inc cur_col
        rts
@text:  jsr cell_addr
        ldy #0
        lda tmpc
        sta ($FB),y
        lda cur_colr
        sta ($FD),y
        inc cur_col
@no:    rts

; Draw one character into the hires bitmap at cur_row/cur_col.
; Uses only $FB-$FE. print_at keeps its string index in idx, and hline
; keeps its count in wide, so this routine must not touch either.
; draw_sky keeps its star index in X, so X is preserved.
blit_glyph:
        stx blit_x
        lda tmpc
        and #$7F
        sta $FB
        lda #0
        sta $FC
        asl $FB
        rol $FC
        asl $FB
        rol $FC
        asl $FB
        rol $FC
        lda $FC
        clc
        adc #$88
        sta $FC
        ; dest = $A000 + row*320 + col*8. row*320 = row*256 + row*64.
        lda cur_row
        sta $FD
        lda #0
        sta $FE
        ldx #6
@s:     asl $FD
        rol $FE
        dex
        bne @s
        lda $FE
        clc
        adc cur_row
        sta $FE
        lda cur_col
        asl
        asl
        asl
        sta coloff
        lda #0
        rol
        sta colhi
        lda coloff
        clc
        adc $FD
        sta $FD
        lda $FE
        adc colhi
        adc #$A0
        sta $FE
        cmp #$C0
        bcs @out
        ldy #0
@g:     lda ($FB),y
        sta ($FD),y
        iny
        cpy #8
        bne @g
@out:   ldx blit_x
        rts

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
        sta SPRDATA2,x
        dex
        bpl @c
        lda #0
        sta SPRDATA+63
        sta SPRDATA2+63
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
