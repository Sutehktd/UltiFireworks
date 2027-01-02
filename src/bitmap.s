; bitmap.s — multicolor bitmap stage for live play.
; Sky background is black. Each 4x8 cell keeps two firework colors plus a
; white highlight. Dirty bytes are restored from a clean backdrop copy.

        .include "uf.inc"
        .export bm_enter, bm_leave, bm_restore, bm_plot, bm_spark, bm_backdrop, bm_refresh
        .export bm_keep_colors
        .export split_on, plot_x, plot_y, plot_col, horizon
        .import video_text, video_live
        .import fw_late

        .segment "ZEROPAGE"
bm_addr:   .res 2
bm_cell:   .res 2
srcp:      .res 2

        .bss
split_on:  .res 1
bm_ready:  .res 1
dc_n:      .res 1
dc_ov:     .res 1
plot_x:    .res 1
plot_y:    .res 1
plot_col:  .res 1
bm_row:    .res 1
bm_col:    .res 1
bm_slot:   .res 1
bm_bits:   .res 1
bm_mask:   .res 1
dirty_n:   .res 2
dirty_ov:  .res 1
dl_lo:     .res 2          ; pointer to dirty address lists
dl_hi:     .res 2
cell_fl:   .res 1024       ; bit0 c1 used, bit1 c2 used, bit7 foreground
bld_i:     .res 1
save_addr: .res 2
page_n:    .res 1
city_x:    .res 1
city_w:    .res 1
city_h:    .res 1
city_y:    .res 1
star_i:    .res 1
horizon:   .res 160        ; first foreground y for each multicolor x
dc_lo:     .res 256
dc_hi:     .res 256
dirty_bits: .res 1000      ; one bit per bitmap byte, suppresses duplicate dirties
line_lo:   .res 200        ; bitmap address of each scanline, x = 0
line_hi:   .res 200
bit_i:     .res 2
lines_ok:  .res 1
last_cell: .res 2
last_col:  .res 1
last_slot: .res 1

        .code

; Dirty address lists live at $7C00 and $7E00, 512 entries each.
; Restore reads the clean byte back from the backdrop copy.
bm_enter:
        jsr video_live
        lda bm_ready
        bne @on
        ; Blank the display while the colour matrix would otherwise show
        ; as characters, then paint the backdrop.
        ; $D011 bit 7 reads as the current raster high bit, but writes the
        ; raster-compare high bit. Writing the read value back can move the
        ; compare past line 255, and the raster IRQ never fires again.
        lda $D011
        and #$6F
        sta $D011
        ; An interrupt during backdrop setup can stop the raster chain.
        ; Live play then stays in text mode and the frame clock freezes.
        sei
        jsr bm_backdrop
        cli
        lda #1
        sta bm_ready
        lda $D011
        and #$7F
        ora #$10
        sta $D011
@on:    lda #1
        sta split_on
        rts

bm_leave:
        lda #0
        sta split_on
        jsr video_text
        rts

; ---------------------------------------------------------------- backdrop
bm_backdrop:
        ; Clear bitmap and color cells.
        lda #0
        sta dirty_n
        sta dirty_n+1
        sta dc_n
        sta dc_ov
        jsr clear_bits
        jsr build_lines
        lda #<$A000
        sta bm_addr
        lda #>$A000
        sta bm_addr+1
        ldx #$20
        lda #0
        ldy #0
@clr:   sta (bm_addr),y
        iny
        bne @clr
        inc bm_addr+1
        dex
        bne @clr

        ldx #0
@fl:    lda #0
        sta cell_fl,x
        sta cell_fl+$100,x
        sta cell_fl+$200,x
        sta cell_fl+$2E8,x
        lda #11                 ; visible even if a later text draw clears a cell
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne @fl
        ; Colour matrix for stage rows 1-20 only. Rows 0 and 21-24 stay text.
        ; $8028-$8347 is 800 bytes.
        lda #<$8028
        sta bm_addr
        lda #>$8028
        sta bm_addr+1
        lda #$10
        ldy #0
@sky:   sta (bm_addr),y
        inc bm_addr
        bne :+
        inc bm_addr+1
:       lda bm_addr+1
        cmp #>$8348
        bne @sky
        lda bm_addr
        cmp #<$8348
        bne @sky

        jsr draw_stars
        jsr draw_city
        jsr copy_back
        jsr mirror_under
        jsr save_colors
        rts

; Stage colour matrix, rows 1-20, kept at $8400 so a burst can put the
; sky and building colours back. Bitmap restore alone leaves spark colours.
save_colors:
        ldx #0
@c:     lda BSCREEN+40,x
        sta $8400,x
        lda BSCREEN+40+$100,x
        sta $8500,x
        lda BSCREEN+40+$200,x
        sta $8600,x
        inx
        bne @c
        ldx #0
@d:     lda BSCREEN+40+$300,x
        sta $8700,x
        inx
        cpx #32
        bne @d
        rts

restore_colors:
        ldx #0
@c:     lda $8400,x
        sta BSCREEN+40,x
        lda $8500,x
        sta BSCREEN+40+$100,x
        lda $8600,x
        sta BSCREEN+40+$200,x
        inx
        bne @c
        ldx #0
@d:     lda $8700,x
        sta BSCREEN+40+$300,x
        inx
        cpx #32
        bne @d
        rts

; bm_cell points at cell_fl. Put that cell's backdrop colour back.
restore_cell_color:
        lda bm_cell
        sec
        sbc #<cell_fl
        sta srcp
        lda bm_cell+1
        sbc #>cell_fl
        sta srcp+1
        ; Stage cells start at offset 40. Leave text rows alone.
        lda srcp+1
        bne @go
        lda srcp
        cmp #40
        bcc @r
@go:    lda srcp
        cmp #<840
        lda srcp+1
        sbc #>840
        bcs @r
        lda srcp
        sec
        sbc #40
        sta srcp
        lda srcp+1
        sbc #0
        sta srcp+1
        lda srcp
        clc
        adc #<$8400
        sta bm_addr
        lda srcp+1
        adc #>$8400
        sta bm_addr+1
        ldy #0
        lda (bm_addr),y
        pha
        lda bm_cell
        sec
        sbc #<cell_fl
        sta bm_addr
        lda bm_cell+1
        sbc #>cell_fl
        clc
        adc #>BSCREEN
        sta bm_addr+1
        pla
        sta (bm_addr),y
@r:     rts

; $B000-$BFFF of the bitmap is restored from backdrop bytes that sit under
; I/O at $D000-$DFFF. Keep a RAM mirror at $9000 so restore never banks
; I/O out in the middle of a frame.
mirror_under:
        php
        sei
        lda #$34
        sta $01
        ldx #0
@p:     lda $D000,x
        sta $9000,x
        lda $D100,x
        sta $9100,x
        lda $D200,x
        sta $9200,x
        lda $D300,x
        sta $9300,x
        lda $D400,x
        sta $9400,x
        lda $D500,x
        sta $9500,x
        lda $D600,x
        sta $9600,x
        lda $D700,x
        sta $9700,x
        lda $D800,x
        sta $9800,x
        lda $D900,x
        sta $9900,x
        lda $DA00,x
        sta $9A00,x
        lda $DB00,x
        sta $9B00,x
        lda $DC00,x
        sta $9C00,x
        lda $DD00,x
        sta $9D00,x
        lda $DE00,x
        sta $9E00,x
        lda $DF00,x
        sta $9F00,x
        inx
        bne @p
        lda #$35
        sta $01
        plp
        rts

; $C000-$CFFF is RAM, but $D000-$DFFF is I/O while $01=$35.
; The lower 4 KB of the backdrop copy lives under I/O, so map RAM
; for the transfer and keep IRQs off until the VIC registers are back.
; Copy one page at a time so the raster split can run between pages.
; $D000-$DFFF of the backdrop sits under I/O, so each page maps RAM only
; for that page.
copy_back:
        lda #<$A000
        sta bm_addr
        lda #>$A000
        sta bm_addr+1
        lda #<$C000
        sta bm_cell
        lda #>$C000
        sta bm_cell+1
        ldx #$20
@page:  php
        sei
        lda #$34
        sta $01
        ldy #0
@c:     lda (bm_addr),y
        sta (bm_cell),y
        iny
        bne @c
        lda #$35
        sta $01
        plp
        inc bm_addr+1
        inc bm_cell+1
        dex
        bne @page
        rts

copy_back_ram:
        jmp copy_back

; Put the clean backdrop back on the bitmap.
bm_refresh:
        jsr restore_colors
restore_back:
        lda #<$C000
        sta bm_addr
        lda #>$C000
        sta bm_addr+1
        lda #<$A000
        sta bm_cell
        lda #>$A000
        sta bm_cell+1
        lda #$20
        sta page_n
@page:  lda bm_cell+1
        cmp #$B0
        bcc @src
        ; Lower bitmap pages restore from the $9000 mirror, not from under I/O.
        lda bm_addr+1
        sec
        sbc #$40
        sta bm_addr+1
        jsr @copy
        lda bm_addr+1
        clc
        adc #$40
        sta bm_addr+1
        jmp @next
@src:   jsr @copy
@next:  inc bm_addr+1
        inc bm_cell+1
        dec page_n
        bne @page
        rts
@copy:  ldy #0
@ram:   lda (bm_addr),y
        sta (bm_cell),y
        iny
        bne @ram
        rts

draw_stars:
        lda #0
        sta star_i
@s:     ldx star_i
        lda star_x,x
        cmp #$FF
        beq @d
        sta plot_x
        lda star_y,x
        sta plot_y
        lda #15
        sta plot_col
        jsr bm_plot_raw
        inc star_i
        jmp @s
@d:     rts

; Placeholder skyline. Buildings are foreground so sparks pass behind them.
draw_city:
        ldx #0
@h:     lda #168
        sta horizon,x
        inx
        cpx #160
        bne @h

        ldx #0
@b:     lda bld_x,x
        cmp #$FF
        bne :+
        jmp @done
:       sta city_x
        lda bld_w,x
        sta city_w
        lda bld_h,x
        sta city_h
        stx bld_i
@col:   lda city_w
        beq @next
        lda #168
        sec
        sbc city_h
        ldx city_x
        cpx #160
        bcs @skip
        sta horizon,x
        sta city_y
@pix:   lda city_y
        cmp #168
        bcs @skip
        ; Solid buildings are painted as bytes.
        lda city_x
        sta plot_x
        lda city_y
        sta plot_y
        jsr bm_addr_of
        jsr bm_in_bitmap
        bcs @same
        ldy #0
        lda #$55
        sta (bm_addr),y
        lda city_y
        and #7
        bne @same
        ; new cell: dark gray in both multicolor slots
        lda plot_y
        lsr
        lsr
        lsr
        sta bm_row
        lda city_x
        lsr
        lsr
        sta bm_col
        jsr cell_index
        lda bm_cell
        sec
        sbc #<cell_fl
        sta srcp
        lda bm_cell+1
        sbc #>cell_fl
        clc
        adc #$80
        sta srcp+1
        lda #$B0
        ldy #0
        sta (srcp),y
@same:  inc city_y
        jmp @pix
@skip:  inc city_x
        dec city_w
        jmp @col
@next:  ldx bld_i
        inx
        jmp @b
@done:  ; mark foreground cells
        lda #0
        sta bm_row
@fr:    lda bm_row
        cmp #25
        bcs @out
        lda #0
        sta bm_col
@fc:    lda bm_col
        cmp #40
        bcs @fn
        ; cell foreground if its top is at or below the horizon of its left pixel
        lda bm_col
        asl
        asl
        tax
        lda horizon,x
        sta bm_bits
        lda bm_row
        asl
        asl
        asl
        cmp bm_bits
        bcc @fu
        jsr cell_index
        ldy #0
        lda (bm_cell),y
        ora #$80
        sta (bm_cell),y
@fu:    inc bm_col
        jmp @fc
@fn:    inc bm_row
        jmp @fr
@out:   rts

cell_index:
        ; bm_cell = cell_fl + bm_row*40 + bm_col
        ldx bm_row
        lda crow_lo,x
        clc
        adc bm_col
        sta bm_addr
        lda crow_hi,x
        adc #0
        sta bm_addr+1
        lda bm_addr
        clc
        adc #<cell_fl
        sta bm_cell
        lda bm_addr+1
        adc #>cell_fl
        sta bm_cell+1
        rts

; Stage highlight is white. Menu and control rows keep the colours the
; text routines wrote, so this only touches character rows 1-20.
bm_keep_colors:
        ldx #0
        lda #1
@k:     sta COLRAM+40,x
        sta COLRAM+40+$100,x
        sta COLRAM+40+$200,x
        inx
        bne @k
        ldx #0
@t:     sta COLRAM+$328,x
        inx
        cpx #32
        bne @t
        rts

; ---------------------------------------------------------------- restore
; Each dirty entry already holds the clean background byte, so restore
; does not bank out I/O and does not hold off the raster split.
bm_restore:
        lda #$FF
        sta last_col
        lda dirty_ov
        beq @list
        jsr restore_back
        jsr clear_bits
        lda #0
        sta dirty_ov
        sta dirty_n
        sta dirty_n+1
        jmp @cells
@list:  lda dirty_n
        ora dirty_n+1
        beq @cells
        lda dirty_n+1
        bne @wide
        ldx #0
@fast:  cpx dirty_n
        beq @cells
        lda dl_lo_fixed,x
        sta bm_cell
        lda dl_hi_fixed,x
        sta bm_cell+1
        stx bm_row
        jsr restore_one
        ldx bm_row
        inx
        bne @fast
        jmp @cells
@wide:  lda #0
        sta bm_addr
        sta bm_addr+1
@lp:    lda bm_addr
        cmp dirty_n
        bne @one
        lda bm_addr+1
        cmp dirty_n+1
        beq @cells
@one:   ldx bm_addr
        lda bm_addr+1
        bne @hi
        lda dl_lo_fixed,x
        sta bm_cell
        lda dl_hi_fixed,x
        sta bm_cell+1
        jmp @got
@hi:    lda dl_lo_fixed+$100,x
        sta bm_cell
        lda dl_hi_fixed+$100,x
        sta bm_cell+1
@got:   jsr restore_one
@skiprest:
        inc bm_addr
        bne @lp
        inc bm_addr+1
        jmp @lp
@cells: lda #0
        sta dirty_n
        sta dirty_n+1
        ; Clear colour slots only on cells plotted this frame.
        ; A full 1024-cell scan is unnecessary when only plotted cells changed.
        lda dc_ov
        beq @listed
        ldx #0
@all:   lda cell_fl,x
        and #$80
        sta cell_fl,x
        lda cell_fl+$100,x
        and #$80
        sta cell_fl+$100,x
        lda cell_fl+$200,x
        and #$80
        sta cell_fl+$200,x
        lda cell_fl+$2E8,x
        and #$80
        sta cell_fl+$2E8,x
        inx
        bne @all
        jsr restore_colors
        lda #0
        sta dc_ov
        sta dc_n
        rts
@listed:
        ldx #0
@dc:    cpx dc_n
        beq @dcdone
        lda dc_lo,x
        sta bm_cell
        lda dc_hi,x
        sta bm_cell+1
        ldy #0
        lda (bm_cell),y
        and #$80
        sta (bm_cell),y
        jsr restore_cell_color
        inx
        jmp @dc
@dcdone:
        lda #0
        sta dc_n
        rts

        .code

; ---------------------------------------------------------------- plot
; plot_x 0..159, plot_y 0..199, plot_col 0..15.
; Skips foreground. Records the bitmap byte as dirty.
bm_plot:
        jsr clip_stage
        bcs @no
        jmp bm_plot_raw
@no:    rts

; Two multicolor pixels side by side, plus the scanline below so the
; spark stays visible. Address, colour, and masks are computed once.
bm_spark:
        lda plot_y
        cmp #STAGE_TOP
        bcc @out
        cmp #STAGE_BOT
        bcs @out
        ldx plot_x
        cpx #160
        bcs @out
        lda plot_y
        cmp horizon,x
        bcc @go
@out:   rts
@go:    lda lines_ok
        bne :+
        jsr build_lines
:       ldy plot_y
        lda line_lo,y
        sta bm_addr
        lda line_hi,y
        sta bm_addr+1
        lda plot_x
        lsr
        lsr
        sta bm_col
        jsr add_bm_col
        lda plot_y
        lsr
        lsr
        lsr
        sta bm_row
        lda bm_addr
        sta save_addr
        lda bm_addr+1
        sta save_addr+1
        jsr cell_blocked
        bcs @out
        lda save_addr
        sta bm_addr
        lda save_addr+1
        sta bm_addr+1
        jsr choose_fast
        lda save_addr
        sta bm_addr
        lda save_addr+1
        sta bm_addr+1
        jsr spark_line
        ; Second scanline, same colour slot. A late frame keeps the
        ; single line so the rest of the burst still gets drawn.
        lda fw_late
        bne @no
        lda plot_y
        and #7
        cmp #7
        beq @no
        lda plot_y
        clc
        adc #1
        cmp #STAGE_BOT
        bcs @no
        ldx plot_x
        cmp horizon,x
        bcs @no
        inc plot_y
        lda plot_y
        lsr
        lsr
        lsr
        sta bm_row
        jsr cell_blocked
        bcs @back
        ldy plot_y
        lda line_lo,y
        sta bm_addr
        lda line_hi,y
        sta bm_addr+1
        jsr add_bm_col
        jsr spark_line
@back:  dec plot_y
@no:    rts

; C=1 when the cell at bm_row, bm_col overlaps the skyline.
; The bottom scanline is tested, so a roof that starts halfway through a
; cell still blocks the spark. The backdrop flag alone only marks cells
; whose top is already inside the building.
cell_blocked:
        lda bm_col
        asl
        asl
        tax
        lda horizon,x
        sta bm_bits
        lda bm_row
        asl
        asl
        asl
        clc
        adc #7
        cmp bm_bits
        bcc @no
        sec
        rts
@no:    clc
        rts

; Paint plot_x and, when it is on stage, plot_x+1 on the scanline in bm_addr.
spark_line:
        lda plot_x
        and #3
        cmp #3
        beq @split
        and #1
        bne @split
        ; Even x: both pixels sit in this byte.
        lda plot_x
        and #3
        beq @left
        ldx bm_slot
        lda pair_r0-1,x
        sta bm_bits
        lda #$F0
        sta bm_mask
        jmp @onebyte
@left:  ldx bm_slot
        lda pair_l0-1,x
        sta bm_bits
        lda #$0F
        sta bm_mask
@onebyte:
        jsr bm_dirty
        ; Unrolled store: mask the clean bits and paint both pixels.
        ldy #0
        lda (bm_addr),y
        and bm_mask
        ora bm_bits
        sta (bm_addr),y
        rts
@split: jsr spark_one
        lda plot_x
        cmp #159
        bcs @done
        inc plot_x
        ldx plot_x
        lda plot_y
        cmp horizon,x
        bcs @back
        lda bm_addr
        clc
        adc #8
        sta bm_addr
        bcc :+
        inc bm_addr+1
:       jsr spark_one
        lda bm_addr
        sec
        sbc #8
        sta bm_addr
        bcs @back
        dec bm_addr+1
@back:  dec plot_x
@done:  rts

spark_one:
        lda plot_x
        and #3
        tax
        lda bm_slot
        cmp #2
        beq @s2
        cmp #3
        beq @s3
        lda mc1,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
        jmp @st
@s2:    lda mc2,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
        jmp @st
@s3:    lda mc3,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
@st:    jsr bm_dirty
        jmp bm_mc_store

clip_stage:
        lda plot_y
        cmp #STAGE_TOP
        bcc @no
        cmp #STAGE_BOT
        bcs @no
        ldx plot_x
        cpx #160
        bcs @no
        lda plot_y
        cmp horizon,x
        bcs @no
        clc
        rts
@no:    sec
        rts

; Plot without the stage clip. Used to paint the backdrop itself.
bm_plot_raw:
        lda lines_ok
        bne :+
        jsr build_lines
:       ldy plot_y
        lda line_lo,y
        sta bm_addr
        lda line_hi,y
        sta bm_addr+1
        lda plot_x
        lsr
        lsr
        sta bm_col
        jsr add_bm_col
        jsr bm_dirty
        lda bm_addr
        sta save_addr
        lda bm_addr+1
        sta save_addr+1
        lda plot_y
        lsr
        lsr
        lsr
        sta bm_row
        jsr bm_choose
        lda save_addr
        sta bm_addr
        lda save_addr+1
        sta bm_addr+1
        jsr bm_mc_bits
        jsr bm_mc_store
        ; Second scanline so a spark stays visible.
        ; Do not let that extra line paint into a building.
        lda plot_y
        and #7
        cmp #7
        beq @noplot
        lda plot_y
        clc
        adc #1
        cmp #200
        bcs @noplot
        ldx plot_x
        cpx #160
        bcs @noplot
        cmp horizon,x
        bcs @noplot
        inc bm_addr
        bne :+
        inc bm_addr+1
:       jsr bm_dirty
        jsr bm_mc_store
@noplot: rts

build_lines:
        lda #0
        sta bm_row
@y:     lda bm_row
        lsr
        lsr
        lsr
        tax
        ; addr = $A000 + row*320 + (y & 7)
        lda #0
        sta bm_addr
        lda #$A0
        sta bm_addr+1
        cpx #0
        beq @add
@r:     lda bm_addr
        clc
        adc #<320
        sta bm_addr
        lda bm_addr+1
        adc #>320
        sta bm_addr+1
        dex
        bne @r
@add:   lda bm_row
        and #7
        clc
        adc bm_addr
        ldx bm_row
        sta line_lo,x
        lda bm_addr+1
        adc #0
        sta line_hi,x
        inc bm_row
        lda bm_row
        cmp #200
        bne @y
        lda #1
        sta lines_ok
        rts

clear_bits:
        lda #0
        ldx #0
@c:     sta dirty_bits,x
        sta dirty_bits+$100,x
        sta dirty_bits+$200,x
        sta dirty_bits+$2E8,x
        inx
        bne @c
        rts

; Clear the dirty bit for the bitmap address in bm_cell.
clear_one_bit:
        ldy bm_cell+1
        ldx bm_cell
        lda shr3,x
        clc
        adc pgbit_lo-$A0,y
        sta srcp
        lda pgbit_hi-$A0,y
        adc #>dirty_bits
        sta srcp+1
        lda srcp
        clc
        adc #<dirty_bits
        sta srcp
        bcc :+
        inc srcp+1
:       lda bm_cell
        and #7
        tax
        ldy #0
        lda (srcp),y
        and bitnot,x
        sta (srcp),y
        rts

; bm_bits = multicolor pair for plot_x and bm_slot (1, 2, or highlight 3).
bm_mc_bits:
        lda plot_x
        and #3
        tax
        lda bm_slot
        cmp #2
        beq @s2
        cmp #3
        beq @s3
        lda mc1,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
        rts
@s2:    lda mc2,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
        rts
@s3:    lda mc3,x
        sta bm_bits
        lda mcclr,x
        sta bm_mask
        rts

bm_mc_store:
        ldy #0
        lda (bm_addr),y
        and bm_mask
        ora bm_bits
        sta (bm_addr),y
        rts

; Add the character-column offset. Columns 32-39 sit one page above the
; line base, and col8 wraps there, so the high byte has to be raised.
add_bm_col:
        ldx bm_col
        lda bm_addr
        clc
        adc col8,x
        sta bm_addr
        lda bm_addr+1
        adc #0
        sta bm_addr+1
        lda bm_col
        cmp #32
        bcc :+
        inc bm_addr+1
:       rts

; C=0 if bm_addr is inside the bitmap.
bm_in_bitmap:
        lda bm_addr+1
        cmp #$A0
        bcc @bad
        cmp #$C0
        bcs @bad
        clc
        rts
@bad:   sec
        rts

bm_addr_of:
        lda plot_y
        lsr
        lsr
        lsr
        sta bm_row
        tax
        lda plot_x
        lsr
        lsr
        sta bm_col
        tay
        ; addr = row base + col*8 + (y&7)
        lda rowlo,x
        clc
        adc col8,y
        sta bm_addr
        lda rowhi,x
        adc #0
        sta bm_addr+1
        cpy #32
        bcc :+
        inc bm_addr+1
:       lda plot_y
        and #7
        clc
        adc bm_addr
        sta bm_addr
        bcc :+
        inc bm_addr+1
:       rts

bm_dirty:
        ; Skip bytes already on this frame's dirty list.
        ; Bit index = page base + (addr & $FF) >> 3, from lookup tables.
        ldy bm_addr+1
        ldx bm_addr
        lda shr3,x
        clc
        adc pgbit_lo-$A0,y
        sta srcp
        lda pgbit_hi-$A0,y
        adc #>dirty_bits
        sta srcp+1
        lda srcp
        clc
        adc #<dirty_bits
        sta srcp
        bcc :+
        inc srcp+1
:       lda bm_addr
        and #7
        tax
        ldy #0
        lda (srcp),y
        and bitmsk,x
        bne @dup
        lda (srcp),y
        ora bitmsk,x
        sta (srcp),y
        ; 512 entries. dirty_n is the count, so the last valid index is 511.
        lda dirty_n+1
        cmp #2
        bcs @full
        cmp #1
        beq @hi
        ldx dirty_n
        lda bm_addr
        sta dl_lo_fixed,x
        lda bm_addr+1
        sta dl_hi_fixed,x
        inc dirty_n
        rts
@hi:    ldx dirty_n
        lda bm_addr
        sta dl_lo_fixed+$100,x
        lda bm_addr+1
        sta dl_hi_fixed+$100,x
        inc dirty_n
        bne @dup
        inc dirty_n+1
@dup:   rts
@full:  lda #1
        sta dirty_ov
        rts

restore_one:
        lda bm_cell+1
        cmp #$A0
        bcc @no
        cmp #$C0
        bcs @no
        jsr clean_byte
        ldy #0
        sta (bm_cell),y
        jsr clear_one_bit
@no:    rts

; Reuse the last cell colour when several sparks land together.
choose_fast:
        jsr cell_index
        lda bm_cell
        cmp last_cell
        bne @miss
        lda bm_cell+1
        cmp last_cell+1
        bne @miss
        lda plot_col
        cmp last_col
        bne @miss
        lda last_slot
        sta bm_slot
        rts
@miss:  jsr bm_choose
        lda bm_cell
        sta last_cell
        lda bm_cell+1
        sta last_cell+1
        lda plot_col
        sta last_col
        lda bm_slot
        sta last_slot
        rts

; A = clean backdrop byte for the bitmap address in bm_cell.
clean_byte:
        lda bm_cell
        sta srcp
        lda bm_cell+1
        cmp #$B0
        bcs @under
        clc
        adc #$20
        sta srcp+1
        ldy #0
        lda (srcp),y
        rts
@under: lda bm_cell
        sta srcp
        lda bm_cell+1
        sec
        sbc #$20
        sta srcp+1
        ldy #0
        lda (srcp),y
        rts

bm_choose:
        jsr cell_index
        ldy #0
        lda (bm_cell),y
        bmi @fg
        jsr note_cell
        jmp @go
@fg:    lda #3
        sta bm_slot
        rts
@go:    ldy #0
        lda (bm_cell),y
        sta bm_bits
        ; screen matrix pointer
        lda bm_cell
        sec
        sbc #<cell_fl
        sta srcp
        lda bm_cell+1
        sbc #>cell_fl
        sta srcp+1
        lda srcp+1
        clc
        adc #$80
        sta srcp+1
        ; already assigned?
        lda bm_bits
        and #1
        beq @need1
        ldy #0
        lda (srcp),y
        lsr
        lsr
        lsr
        lsr
        cmp plot_col
        bne @need2
        lda #1
        sta bm_slot
        rts
@need2: lda bm_bits
        and #2
        beq @set2
        ldy #0
        lda (srcp),y
        and #$0F
        cmp plot_col
        bne @near
        lda #2
        sta bm_slot
        rts
@need1: ldy #0
        lda (srcp),y
        and #$0F
        sta bm_mask
        lda plot_col
        asl
        asl
        asl
        asl
        ora bm_mask
        sta (srcp),y
        ldy #0
        lda (bm_cell),y
        ora #1
        sta (bm_cell),y
        lda #1
        sta bm_slot
        rts
@set2:  ldy #0
        lda (srcp),y
        and #$F0
        ora plot_col
        sta (srcp),y
        ldy #0
        lda (bm_cell),y
        ora #2
        sta (bm_cell),y
        lda #2
        sta bm_slot
        rts
@near:  ; third color in this cell becomes the highlight
        lda #3
        sta bm_slot
        rts

; Remember cells whose colour slots were assigned this frame.
note_cell:
        ldy #0
        lda (bm_cell),y
        and #$40
        bne @r
        lda (bm_cell),y
        ora #$40
        sta (bm_cell),y
        ldx dc_n
        cpx #$FF
        bcs @ov
        lda bm_cell
        sta dc_lo,x
        lda bm_cell+1
        sta dc_hi,x
        inc dc_n
        rts
@ov:    lda #1
        sta dc_ov
@r:     rts

        .rodata
mcclr:  .byte $3F, $CF, $F3, $FC
mc1:    .byte $40, $10, $04, $01
mc2:    .byte $80, $20, $08, $02
mc3:    .byte $C0, $30, $0C, $03
bitmsk: .byte $01, $02, $04, $08, $10, $20, $40, $80
bitnot: .byte $FE, $FD, $FB, $F7, $EF, $DF, $BF, $7F
; Pair masks for colour slots 1, 2, and 3. Indexed from slot-1.
pair_l0: .byte $50, $A0, $F0
pair_r0: .byte $05, $0A, $0F

star_x: .byte 6, 20, 40, 55, 70, 88, 110, 130, 148, 30, 100, $FF
star_y: .byte 14, 22, 12, 28, 18, 24, 16, 26, 20, 36, 34, 0

; x, width, height — a simple night skyline, original placeholder art.
bld_x:  .byte 0, 12, 28, 44, 62, 78, 96, 112, 128, 144, $FF
bld_w:  .byte 10, 14, 12, 16, 12, 16, 12, 14, 14, 16, 0
bld_h:  .byte 18, 28, 22, 34, 20, 30, 24, 32, 18, 26, 0

; Dirty lists. 512 entries is the restore budget for one frame, not a
; particle cap: if a frame dirties more bytes, later plots still draw and
; the next backdrop restore catches the stage.
dl_lo_fixed = $7C00
dl_hi_fixed = $7E00

; Bitmap row bases and column offsets. Avoids a shift loop on every plot.
rowlo:  .byte $00,$40,$80,$C0,$00,$40,$80,$C0,$00,$40,$80,$C0,$00,$40,$80,$C0
        .byte $00,$40,$80,$C0,$00,$40,$80,$C0,$00
rowhi:  .byte $A0,$A1,$A2,$A3,$A5,$A6,$A7,$A8,$AA,$AB,$AC,$AD,$AF,$B0,$B1,$B2
        .byte $B4,$B5,$B6,$B7,$B9,$BA,$BB,$BC,$BE
; cell_fl row bases, 40 bytes per character row.
crow_lo: .byte $00,$28,$50,$78,$A0,$C8,$F0,$18,$40,$68,$90,$B8,$E0,$08,$30,$58
        .byte $80,$A8,$D0,$F8,$20,$48,$70,$98,$C0
crow_hi: .byte $00,$00,$00,$00,$00,$00,$00,$01,$01,$01,$01,$01,$01,$02,$02,$02
        .byte $02,$02,$02,$02,$03,$03,$03,$03,$03
col8:   .byte 0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120
        .byte 128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248
        .byte 0,8,16,24,32,40,48,56

; Bitmap byte >> 3, and the dirty-bit page base for $A000-$BFFF.
shr3:
        .repeat 256, I
        .byte I/8
        .endrepeat
pgbit_lo:
        .repeat 32, I
        .byte <(I*32)
        .endrepeat
pgbit_hi:
        .repeat 32, I
        .byte >(I*32)
        .endrepeat
