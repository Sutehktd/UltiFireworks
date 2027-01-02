; ui.s — home screen, pull-down menus, stub dialogs, help line, text entry.
; Every menu command from the design spec is listed. Unimplemented commands
; open a dialog that says so. Text is typed on the keyboard only.

        .include "uf.inc"
        .export ui_init, ui_frame, ui_want_exit, menu_nav, ui_refuse
        .import cls, print_at, put_sc, hline, fill_rect
        .import cur_row, cur_col, cur_colr, ascii_sc
        .import ptr_x, ptr_y, click_edge, rclick_edge, key_code, typing
        .import port_dev, input_key
        .import hw_pal, hw_mhz, hw_turbo_ok, hw_debug, hw_reu_kb, hw_turbo_kind, hw_uci
        .import hw_detect
        .import fw_launch, fw_step, fw_render, fw_active, fw_init, fw_clock
        .import fw_type, fw_size, fw_speed, fw_trail, fw_count, fw_fps
        .import fw_name, fw_next_type, fw_prev_type, fw_apply_type
        .import fw_color
        .import bm_enter, bm_leave, split_on, bm_keep_colors
        .import reu_present

        .bss
ui_want_exit: .res 1
help_kind:    .res 1
screen_id:    .res 1
menu_open:    .res 1          ; $FF = none, else menu index
menu_item:    .res 1
dlg_on:       .res 1
msg_on:       .res 1
cell_r:       .res 1
cell_c:       .res 1
help_p:       .res 2
stub_title:   .res 2
text_len:     .res 1
text_buf:     .res 29
home_sel:     .res 1
tmp:          .res 1
num:          .res 2
menu_nav:     .res 1
last_r:       .res 1
last_c:       .res 1
stub_menu:    .res 1
stub_item:    .res 1

        .code

ui_init:
        lda #0
        sta ui_want_exit
        lda #$FF
        sta help_kind
        lda #0
        sta menu_open
        lda #$FF
        sta menu_open
        sta menu_item
        lda #0
        sta dlg_on
        sta typing
        sta text_len
        lda #0
        sta msg_on
        lda #SCR_HOME
        sta screen_id
        jsr fw_init
        jsr draw_home
        rts

; ---------------------------------------------------------------- frame
ui_frame:
        jsr sync_stage
        jsr ptr_cell
        jsr hover_menu
        lda menu_open
        cmp #$FF
        beq :+
        lda #1
        sta menu_nav
        jmp @nav
:       lda #0
        sta menu_nav
@nav:   jsr handle_keys
        lda click_edge
        beq :+
        jsr handle_click
:       lda rclick_edge
        beq :+
        jsr handle_cancel
:               lda screen_id
        cmp #SCR_LIVE
        bne :+
        jsr fw_step
        lda split_on
        beq :+
        jsr fw_render
        ; The menu bar is drawn when live play starts. Redrawing it every
        ; frame costs more than a 1 MHz frame and tears the top row.
:       jsr draw_help
        rts

; Bitmap stage while live play is unobstructed. Menus and dialogs switch
; back to crisp text, then the stage returns.
sync_stage:
        lda screen_id
        cmp #SCR_LIVE
        bne @text
        lda menu_open
        cmp #$FF
        bne @text
        lda dlg_on
        ora msg_on
        bne @text
        lda split_on
        bne @r
        jsr bm_enter
        jsr fw_clock
        jsr draw_live
        rts
@text:  lda split_on
        beq @r
        jsr bm_leave
        jsr draw_current
@r:     rts

ptr_cell:
        lda ptr_x+1
        lsr
        lda ptr_x
        ror
        lsr
        lsr
        sta cell_c
        lda ptr_y
        lsr
        lsr
        lsr
        sta cell_r
        rts

; ---------------------------------------------------------------- keys
handle_keys:
        lda key_code
        bne :+
        rts
:       cmp #$03                ; RUN/STOP
        bne :+
        jmp handle_cancel
:       lda typing
        beq @nav
        jmp type_key
@nav:   lda key_code
        cmp #$0D
        bne :+
        jmp activate
:       cmp #$85                ; F1
        bne :+
        lda #6
        jmp open_menu
:       cmp #'F'
        bne :+
        lda #0
        jmp open_menu
:       lda menu_open
        cmp #$FF
        beq @out
        lda key_code
        cmp #$11                ; down
        beq menu_down
        cmp #$91                ; up
        beq menu_up
        cmp #$1D                ; right
        beq menu_right
        cmp #$9D                ; left
        beq menu_left
@out:   rts

menu_down:
        ldx menu_open
        lda menu_item
        clc
        adc #1
        cmp menu_n,x
        bcc :+
        lda #0
:       sta menu_item
        jmp draw_dropdown
menu_up:
        lda menu_item
        bne :+
        ldx menu_open
        lda menu_n,x
:       sec
        sbc #1
        sta menu_item
        jmp draw_dropdown
menu_right:
        lda menu_open
        clc
        adc #1
        cmp #7
        bcc :+
        lda #0
:       jmp open_menu
menu_left:
        lda menu_open
        bne :+
        lda #7
:       sec
        sbc #1
        jmp open_menu

; If the pointer is over an open menu item, select that item.
hover_pick:
        lda cell_r
        beq @r
        sec
        sbc #1
        cmp item_count
        bcs @r
        sta tmp
        lda cell_c
        cmp menu_x
        bcc @r
        lda menu_x
        clc
        adc #28
        cmp cell_c
        bcc @r
        beq @r
        lda tmp
        sta menu_item
@r:     rts

; Highlight the item under the pointer when the pointer moves.
hover_menu:
        lda menu_open
        cmp #$FF
        beq @save
        lda cell_r
        cmp last_r
        bne @chk
        lda cell_c
        cmp last_c
        beq @save
@chk:   lda cell_r
        beq @save
        sec
        sbc #1
        cmp item_count
        bcs @save
        sta tmp
        lda cell_c
        cmp menu_x
        bcc @save
        lda menu_x
        clc
        adc #28
        cmp cell_c
        bcc @save
        beq @save
        lda tmp
        cmp menu_item
        beq @save
        sta menu_item
        jsr draw_dropdown
@save:  lda cell_r
        sta last_r
        lda cell_c
        sta last_c
        rts

handle_cancel:
        lda typing
        beq :+
        lda #0
        sta typing
        lda #SCR_HOME
        sta screen_id
        jsr draw_current
        rts
:       lda dlg_on
        beq :+
        lda #0
        sta dlg_on
        jsr draw_current
        rts
:       lda msg_on
        beq :+
        lda #0
        sta msg_on
        jsr draw_current
        rts
:       lda menu_open
        cmp #$FF
        beq @home
        lda #$FF
        sta menu_open
        jsr draw_current
        rts
@home:  lda screen_id
        cmp #SCR_HOME
        beq @r
        lda #SCR_HOME
        sta screen_id
        jsr draw_current
@r:     rts

activate:
        lda dlg_on
        bne close_dlg
        lda msg_on
        bne close_msg
        lda menu_open
        cmp #$FF
        beq @screen
        ; Prefer the item under the pointer when it is over the menu.
        jsr hover_pick
        jmp run_item
@screen:
        lda screen_id
        cmp #SCR_HOME
        bne :+
        jmp home_activate
:       rts

close_dlg:
        lda #0
        sta dlg_on
        jmp draw_current
close_msg:
        lda #0
        sta msg_on
        jmp draw_current

; ---------------------------------------------------------------- click
handle_click:
        lda dlg_on
        beq :+
        jmp click_dlg
:       lda msg_on
        beq :+
        jmp close_msg
:
        lda cell_r
        bne @notbar
        jmp click_bar
@notbar:
        lda menu_open
        cmp #$FF
        beq @body
        jmp click_menu
@body:  lda screen_id
        cmp #SCR_HOME
        bne :+
        jmp click_home
:       cmp #SCR_LIVE
        bne :+
        jmp live_click
:       cmp #SCR_GALLERY
        bne :+
        jmp click_gallery
:       cmp #SCR_HW
        bne :+
        jmp click_hw
:       rts

click_hw:
        lda cell_r
        cmp #15
        bne @r
        lda cell_c
        cmp #2
        bcc @r
        cmp #18
        bcs @r
        jsr hw_detect
        jmp draw_hw
@r:     rts

click_bar:
        ; titles: File 1, Edit 7, Add 13, Design 18, View 26, Play 32, Help 37
        lda cell_c
        ldx #0
@f:     cmp bar_col,x
        bcc @next
        cmp bar_end,x
        bcs @next
        txa
        jmp open_menu
@next:  inx
        cpx #7
        bne @f
        rts

open_menu:
        sta menu_open
        lda #0
        sta menu_item
        jsr draw_current
        jsr draw_dropdown
        rts

click_menu:
        lda cell_c
        cmp menu_x
        bcc @close
        lda menu_x
        clc
        adc #28
        cmp cell_c
        bcc @close
        beq @close
        lda cell_r
        sec
        sbc #1
        cmp item_count
        bcs @close
        sta menu_item
        jmp run_item
@close: lda #$FF
        sta menu_open
        jsr draw_current
        rts

click_dlg:
        ; OK button around row 16, cols 16-20
        lda cell_r
        cmp #16
        bne @c
        lda cell_c
        cmp #15
        bcc @c
        cmp #22
        bcs @c
        jmp close_dlg
@c:     jmp close_dlg

; ---------------------------------------------------------------- menus
run_item:
        lda menu_open
        sta stub_menu
        lda menu_item
        sta stub_item
        lda menu_open
        jsr item_action         ; A = action id
        sta tmp
        lda #$FF
        sta menu_open
        lda tmp
        cmp #ACT_EXIT
        bne :+
        lda #1
        sta ui_want_exit
        rts
:       cmp #ACT_HOME
        bne :+
        lda #SCR_HOME
        sta screen_id
        jmp draw_current
:       cmp #ACT_LIVE
        bne :+
        lda #SCR_LIVE
        sta screen_id
        jsr draw_current
        rts
:       cmp #ACT_HW
        bne :+
        lda #SCR_HW
        sta screen_id
        jmp draw_current
:       cmp #ACT_HELP
        bne :+
        lda #SCR_HELP
        sta screen_id
        jmp draw_current
:       cmp #ACT_TEXT
        bne :+
        lda #SCR_TEXT
        sta screen_id
        lda #0
        sta text_len
        sta text_buf
        lda #1
        sta typing
        jmp draw_current
:       cmp #ACT_BURST
        bne :+
        lda #SCR_LIVE
        sta screen_id
        jsr draw_current
        lda #$FF
        ldx #80
        ldy #48
        jsr fw_launch
        rts
:       cmp #ACT_GALLERY
        bne :+
        lda #SCR_GALLERY
        sta screen_id
        lda #0
        sta gal_page
        jmp draw_current
:       ; stub: remember the item label
        lda stub_item
        sta tmp
        lda stub_menu
        jsr label_ptr
        sta stub_title
        sty stub_title+1
        jsr draw_current
        lda #1
        sta dlg_on
        jsr draw_stub
        rts

; A = menu index. Uses menu_item. Returns action in A.
item_action:
        sta tmp
        ; action table is flat: walk menus
        ldx #0
        lda #0
        sta $FB
@walk:  cpx tmp
        beq @hit
        lda menu_n,x
        clc
        adc $FB
        sta $FB
        inx
        jmp @walk
@hit:   lda $FB
        clc
        adc menu_item
        tax
        lda actions,x
        rts

; ---------------------------------------------------------------- home
home_activate:
        ; RETURN launches the highlighted home button, default New Show stub
        lda #$FF
        sta menu_open
        lda #ACT_STUB
        ; treat as New Show
        lda #SCR_STUB
        jsr set_stub_new
        rts

click_home:
        ; buttons on rows 18-20
        lda cell_r
        cmp #18
        bcc @livefire
        cmp #21
        bcs @r
        ; left column cols 4-16, right cols 22-36
        lda cell_c
        cmp #4
        bcc @r
        cmp #17
        bcc @left
        cmp #22
        bcc @r
        cmp #37
        bcs @r
        ; right button
        lda cell_r
        cmp #18
        bne :+
        lda #ACT_STUB
        jsr open_named_open
        rts
:       cmp #19
        bne :+
        lda #SCR_LIVE
        sta screen_id
        jsr draw_current
        rts
:       lda #SCR_HW
        sta screen_id
        jmp draw_current
@left:  lda cell_r
        cmp #18
        bne :+
        jsr set_stub_new
        rts
:       cmp #19
        bne :+
        jsr open_named_tmpl
        rts
:       jsr open_named_recent
@r:     rts
@livefire:
        rts

set_stub_new:
        lda #<s_new
        sta stub_title
        lda #>s_new
        sta stub_title+1
        jmp show_stub
open_named_open:
        lda #<s_open
        sta stub_title
        lda #>s_open
        sta stub_title+1
        jmp show_stub
open_named_tmpl:
        lda #<s_tmpl
        sta stub_title
        lda #>s_tmpl
        sta stub_title+1
        jmp show_stub
open_named_recent:
        lda #<s_recent
        sta stub_title
        lda #>s_recent
        sta stub_title+1
        jmp show_stub
show_stub:
        lda #1
        sta dlg_on
        jsr draw_current
        jsr draw_stub
        rts

live_click:
        lda cell_r
        cmp #21
        beq live_type_click
        cmp #22
        beq live_param_click
        lda cell_r
        cmp #1
        bcc @r
        cmp #21
        bcs @r
        ; Pointer x is 0..319. The stage is 160 multicolor pixels.
        lda ptr_x+1
        lsr
        lda ptr_x
        ror
        tax
        lda ptr_y
        tay
        lda #$FF
        jsr fw_launch
@r:     rts

live_type_click:
        lda cell_c
        cmp #2
        bcs :+
        rts
:       cmp #5
        bcs :+
        jsr fw_prev_type
        jmp draw_live
:       cmp #20
        bcc @r
        cmp #27
        bcs :+
        jsr fw_next_type
        jmp draw_live
:       cmp #28
        bcc @r
        cmp #36
        bcs @r
        lda #SCR_GALLERY
        sta screen_id
        lda #0
        sta gal_page
        jsr draw_current
@r:     rts

live_param_click:
        lda cell_c
        cmp #6
        bcs :+
        lda fw_size
        beq @d
        dec fw_size
        jmp @d
:       cmp #12
        bcs :+
        lda fw_size
        cmp #12
        bcs @d
        inc fw_size
        jmp @d
:       cmp #22
        bcs :+
        lda fw_speed
        beq @d
        dec fw_speed
        jmp @d
:       cmp #28
        bcs :+
        lda fw_speed
        cmp #12
        bcs @d
        inc fw_speed
        jmp @d
:               cmp #34
        bcs :+
        lda fw_trail
        cmp #8
        bcs @d
        inc fw_trail
        jmp @d
:       lda fw_color
        clc
        adc #1
        and #15
        bne :+
        lda #1
:       sta fw_color
@d:     jsr draw_live
        rts

click_gallery:
        lda cell_r
        cmp #22
        bne @item
        lda cell_c
        cmp #4
        bcc @r
        cmp #12
        bcs :+
        lda gal_page
        beq @r
        dec gal_page
        jmp draw_gallery
:       cmp #20
        bcc @r
        cmp #28
        bcs @r
        lda gal_page
        cmp #1
        bcs @r
        inc gal_page
        jmp draw_gallery
@item:  lda cell_r
        cmp #3
        bcc @r
        cmp #14
        bcs @r
        sec
        sbc #3
        sta tmp
        lda gal_page
        beq :+
        lda tmp
        clc
        adc #11
        sta tmp
:       lda tmp
        cmp #FW_TYPES
        bcs @r
        sta fw_type
        jsr fw_apply_type
        lda #SCR_LIVE
        sta screen_id
        jsr draw_current
@r:     rts

; ---------------------------------------------------------------- text
type_key:
        lda key_code
        cmp #$0D
        bne :+
        lda #0
        sta typing
        jsr draw_current
        rts
:       cmp #$14
        bne :+
        lda text_len
        beq @r
        dec text_len
        ldx text_len
        lda #0
        sta text_buf,x
        jsr draw_current
        rts
:       cmp #' '
        bcc @r
        cmp #'Z'+1
        bcs @r
        ldx text_len
        cpx #28
        bcs @r
        sta text_buf,x
        inc text_len
        ldx text_len
        lda #0
        sta text_buf,x
        jsr draw_current
@r:     rts

; ---------------------------------------------------------------- draw
draw_current:
        lda #$FF
        sta help_kind
        lda screen_id
        cmp #SCR_HOME
        bne :+
        jmp draw_home
:       cmp #SCR_LIVE
        bne :+
        jmp draw_live
:       cmp #SCR_GALLERY
        bne :+
        jmp draw_gallery
:       cmp #SCR_HW
        bne :+
        jmp draw_hw
:       cmp #SCR_HELP
        bne :+
        jmp draw_help_scr
:       cmp #SCR_TEXT
        bne :+
        jmp draw_text
:       jmp draw_home

draw_bar:
        lda #0
        sta cur_row
        sta cur_col
        lda #6
        sta cur_colr
        lda #$A0
        ldx #40
        jsr hline
        lda #0
        sta cur_col
        lda #0
        sta cur_row
        lda #1
        sta cur_colr
        lda #<s_bar
        ldy #>s_bar
        jsr print_at
        rts

draw_status:
        lda #23
        sta cur_row
        lda #0
        sta cur_col
        lda #0
        sta cur_colr
        lda #$A0
        ldx #40
        jsr hline
        lda #23
        sta cur_row
        lda #1
        sta cur_col
        lda #1
        sta cur_colr
.ifdef DEBUG_VICE
        lda hw_debug
        beq :+
        lda #<s_debug
        ldy #>s_debug
        jmp @m
.endif
:       lda #<s_turbo
        ldy #>s_turbo
@m:     jsr print_at
        lda #23
        sta cur_row
        lda #16
        sta cur_col
        lda hw_mhz
        jsr print_dec
        lda #<s_mhz
        ldy #>s_mhz
        jsr print_at
        lda hw_pal
        beq :+
        lda #<s_pal
        ldy #>s_pal
        jmp @v
:       lda #<s_ntsc
        ldy #>s_ntsc
@v:     jsr print_at
        lda #23
        sta cur_row
        lda #30
        sta cur_col
        lda reu_present
        beq :+
        lda #<s_reu
        ldy #>s_reu
        jsr print_at
:       rts

print_dec:
        ; A = 0..99 printed at cursor
        sta tmp
        lda #0
        sta $FB
        lda tmp
@d:     cmp #10
        bcc @one
        sec
        sbc #10
        inc $FB
        jmp @d
@one:   sta tmp
        lda $FB
        beq @o
        clc
        adc #'0'
        jsr ascii_put
@o:     lda tmp
        clc
        adc #'0'
        jsr ascii_put
        rts
ascii_put:
        stx $F8
        jsr ascii_sc
        jsr put_sc
        ldx $F8
        rts

draw_help:
        ; Reprint in place and pad with spaces. Clearing the row first
        ; left a blank help line on any frame the raster caught mid-draw.
        ; Skip the redraw when the line has not changed: at 1 MHz the
        ; reprint costs most of a frame.
        lda typing
        beq :+
        lda #1
        jmp @kind
:       lda menu_open
        cmp #$FF
        beq :+
        lda #2
        jmp @kind
:       lda screen_id
        cmp #SCR_LIVE
        bne :+
        lda #3
        jmp @kind
:       lda #0
@kind:  cmp help_kind
        beq @same
        sta help_kind
        jmp @draw
@same:  rts
@draw:  lda #24
        sta cur_row
        lda #0
        sta cur_col
        lda #7
        sta cur_colr
        lda help_kind
        bne :+
        lda #<s_homehelp
        ldy #>s_homehelp
        jmp @p
:       cmp #1
        bne :+
        lda #<s_typehelp
        ldy #>s_typehelp
        jmp @p
:       cmp #2
        bne :+
        lda #<s_menuhelp
        ldy #>s_menuhelp
        jmp @p
:       lda #<s_livehint
        ldy #>s_livehint
@p:     jsr print_at
@pad:   lda cur_col
        cmp #40
        bcs @done
        lda #$20
        jsr put_sc
        jmp @pad
@done:  rts

draw_home:
        jsr cls
        jsr draw_bar
        jsr draw_sky
        lda #3
        sta cur_row
        lda #13
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_title
        ldy #>s_title
        jsr print_at

        jsr btn_new
        jsr draw_status
        lda msg_on
        beq :+
        jsr draw_msg
:       lda menu_open
        cmp #$FF
        beq :+
        jsr draw_dropdown
:       lda dlg_on
        beq :+
        jsr draw_stub
:       rts

btn_new:
        lda #18
        sta cur_row
        lda #4
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_bnew
        ldy #>s_bnew
        jsr print_at
        lda #18
        sta cur_row
        lda #22
        sta cur_col
        lda #<s_bopen
        ldy #>s_bopen
        jsr print_at
        lda #19
        sta cur_row
        lda #4
        sta cur_col
        lda #<s_btmpl
        ldy #>s_btmpl
        jsr print_at
        lda #19
        sta cur_row
        lda #22
        sta cur_col
        lda #<s_blive
        ldy #>s_blive
        jsr print_at
        lda #20
        sta cur_row
        lda #4
        sta cur_col
        lda #<s_brec
        ldy #>s_brec
        jsr print_at
        lda #20
        sta cur_row
        lda #22
        sta cur_col
        lda #<s_bset
        ldy #>s_bset
        jsr print_at
        rts

draw_sky:
        ; stars
        ldx #0
@st:    lda star_r,x
        beq @city
        sta cur_row
        lda star_c,x
        sta cur_col
        lda #15
        sta cur_colr
        lda #$2E
        jsr put_sc
        inx
        jmp @st
@city:  lda #15
        sta cur_row
        lda #0
        sta cur_col
        lda #11
        sta cur_colr
@c:     lda cur_col
        cmp #40
        bcs @g
        lda #$A0
        jsr put_sc
        jmp @c
@g:     lda #16
        sta cur_row
        lda #0
        sta cur_col
        lda #12
        sta cur_colr
        lda #$A0
        ldx #40
        jsr hline
        rts

draw_dropdown:
        lda menu_open
        cmp #$FF
        bne :+
        rts
:       tax
        lda bar_col,x
        sta menu_x
        cmp #13
        bcc :+
        lda #12
        sta menu_x
:       lda menu_n,x
        sta item_count
        lda #0
        sta tmp
@rows:  lda tmp
        cmp item_count
        bcs @done
        lda #1
        clc
        adc tmp
        sta cur_row
        lda menu_x
        sta cur_col
        lda tmp
        cmp menu_item
        bne :+
        lda #7
        jmp @col
:       lda #1
@col:   sta cur_colr
        lda #$A0
        ldx #28
        jsr hline
        lda #1
        clc
        adc tmp
        sta cur_row
        lda menu_x
        clc
        adc #1
        sta cur_col
        lda menu_open
        jsr label_ptr
        jsr print_at
        inc tmp
        jmp @rows
@done:  rts

; A = menu index. menu item in tmp. Returns label pointer in A/Y.
label_ptr:
        sta $F7
        ldx #0
        lda #0
        sta $F8
@w:     cpx $F7
        beq @h
        lda menu_n,x
        clc
        adc $F8
        sta $F8
        inx
        jmp @w
@h:     lda $F8
        clc
        adc tmp
        asl
        tax
        lda labels,x
        pha
        lda labels+1,x
        tay
        pla
        rts

draw_live:
        lda split_on
        bne @split
        jsr cls
        jsr draw_bar
        jsr draw_sky
        lda #18
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_livehint
        ldy #>s_livehint
        jsr print_at
        jsr draw_status
        rts
@split: lda #$FF
        sta help_kind
        jsr bm_keep_colors
        jsr draw_bar
        lda #21
        sta cur_row
        lda #0
        sta cur_col
        lda #0
        sta cur_colr
        lda #$20
        ldx #40
        jsr hline
        lda #21
        sta cur_row
        lda #1
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_prev
        ldy #>s_prev
        jsr print_at
        lda fw_type
        jsr fw_name
        jsr print_at
        lda #21
        sta cur_row
        lda #22
        sta cur_col
        lda #<s_next
        ldy #>s_next
        jsr print_at
        lda #21
        sta cur_row
        lda #28
        sta cur_col
        lda #<s_types
        ldy #>s_types
        jsr print_at
        lda #22
        sta cur_row
        lda #0
        sta cur_col
        lda #0
        sta cur_colr
        lda #$20
        ldx #40
        jsr hline
        lda #22
        sta cur_row
        lda #1
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_size
        ldy #>s_size
        jsr print_at
        lda fw_size
        jsr print_dec
        lda #<s_spd
        ldy #>s_spd
        jsr print_at
        lda fw_speed
        jsr print_dec
        lda #<s_trl
        ldy #>s_trl
        jsr print_at
        lda fw_trail
        jsr print_dec
        lda #<s_col
        ldy #>s_col
        jsr print_at
        lda fw_color
        jsr print_dec
        jsr draw_status
        rts

draw_gallery:
        jsr cls
        jsr draw_bar
        lda #1
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_galtitle
        ldy #>s_galtitle
        jsr print_at
        lda #0
        sta tmp
@row:   lda tmp
        cmp #11
        bcs @nav
        lda gal_page
        beq :+
        lda tmp
        clc
        adc #11
        jmp @id
:       lda tmp
@id:    cmp #FW_TYPES
        bcs @nav
        sta stub_item
        lda tmp
        clc
        adc #3
        sta cur_row
        lda #4
        sta cur_col
        lda stub_item
        cmp fw_type
        bne :+
        lda #7
        jmp @c
:       lda #1
@c:     sta cur_colr
        lda stub_item
        jsr fw_name
        jsr print_at
        inc tmp
        jmp @row
@nav:   lda #22
        sta cur_row
        lda #4
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_gprev
        ldy #>s_gprev
        jsr print_at
        lda #22
        sta cur_row
        lda #20
        sta cur_col
        lda #<s_gnext
        ldy #>s_gnext
        jsr print_at
        jsr draw_status
        rts

draw_hw:
        jsr cls
        jsr draw_bar
        lda #2
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_hwtitle
        ldy #>s_hwtitle
        jsr print_at
        lda #4
        sta cur_row
        lda #2
        sta cur_col
        lda #1
        sta cur_colr
.ifdef DEBUG_VICE
        lda hw_debug
        beq :+
        lda #<s_debug
        ldy #>s_debug
        jmp @m
.endif
:       lda #<s_turbo
        ldy #>s_turbo
@m:     jsr print_at
        lda #6
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_speed
        ldy #>s_speed
        jsr print_at
        lda hw_mhz
        jsr print_dec_hw
        lda #8
        sta cur_row
        lda #2
        sta cur_col
        lda hw_pal
        beq :+
        lda #<s_ispal
        ldy #>s_ispal
        jmp @v
:       lda #<s_isntsc
        ldy #>s_isntsc
@v:     jsr print_at
        lda #10
        sta cur_row
        lda #2
        sta cur_col
        lda reu_present
        beq :+
        lda #<s_reuyes
        ldy #>s_reuyes
        jsr print_at
        lda hw_reu_kb
        sta num
        lda hw_reu_kb+1
        sta num+1
        jsr print_u16
        lda #<s_kb
        ldy #>s_kb
        jmp @r
:       lda #<s_reuno
        ldy #>s_reuno
@r:     jsr print_at
        lda #12
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_ports
        ldy #>s_ports
        jsr print_at
        lda port_dev
        jsr port_name
        lda #13
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_port2
        ldy #>s_port2
        jsr print_at
        lda port_dev+1
        jsr port_name
        lda #15
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_detect
        ldy #>s_detect
        jsr print_at
        lda #18
        sta cur_row
        lda #2
        sta cur_col
        lda #3
        sta cur_colr
        lda #<s_back
        ldy #>s_back
        jsr print_at
        jsr draw_status
        rts

print_dec_hw:
        jmp print_dec

; Print num/num+1 as unsigned decimal, no leading zeroes.
print_u16:
        lda #0
        sta tmp
        ldx #0
@digit:
        lda #0
        sta $FB
@sub:   lda num+1
        cmp pow10h,x
        bcc @emit
        bne @go
        lda num
        cmp pow10l,x
        bcc @emit
@go:    lda num
        sec
        sbc pow10l,x
        sta num
        lda num+1
        sbc pow10h,x
        sta num+1
        inc $FB
        jmp @sub
@emit:  lda $FB
        bne @show
        lda tmp
        beq @next
@show:  lda #1
        sta tmp
        lda $FB
        clc
        adc #'0'
        jsr ascii_put
@next:  inx
        cpx #4
        bne @digit
        lda num
        clc
        adc #'0'
        jsr ascii_put
        rts

pow10l: .byte <10000, <1000, <100, <10
pow10h: .byte >10000, >1000, >100, >10

port_name:
        cmp #DEV_MOUSE
        bne :+
        lda #<s_mouse
        ldy #>s_mouse
        jmp print_at
:       cmp #DEV_JOY
        bne :+
        lda #<s_joy
        ldy #>s_joy
        jmp print_at
:       lda #<s_auto
        ldy #>s_auto
        jmp print_at

draw_help_scr:
        jsr cls
        jsr draw_bar
        lda #2
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_ctrls
        ldy #>s_ctrls
        jsr print_at
        lda #5
        sta cur_row
        lda #2
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_c1
        ldy #>s_c1
        jsr print_at
        lda #7
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_c2
        ldy #>s_c2
        jsr print_at
        lda #9
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_c3
        ldy #>s_c3
        jsr print_at
        lda #11
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_c4
        ldy #>s_c4
        jsr print_at
        lda #20
        sta cur_row
        lda #2
        sta cur_col
        lda #<s_back
        ldy #>s_back
        jsr print_at
        jsr draw_status
        rts

draw_text:
        jsr cls
        jsr draw_bar
        lda #4
        sta cur_row
        lda #2
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_banner
        ldy #>s_banner
        jsr print_at
        lda #8
        sta cur_row
        lda #2
        sta cur_col
        lda #1
        sta cur_colr
        lda #<text_buf
        ldy #>text_buf
        jsr print_at
        lda #12
        sta cur_row
        lda #2
        sta cur_col
        lda #3
        sta cur_colr
        lda #<s_typehelp
        ldy #>s_typehelp
        jsr print_at
        jsr draw_status
        rts

draw_stub:
        lda #6
        sta cur_row
        lda #4
        sta cur_col
        lda #1
        sta cur_colr
        lda #$A0
        ldx #32
        ldy #10
        jsr fill_rect
        lda #7
        sta cur_row
        lda #6
        sta cur_col
        lda #7
        sta cur_colr
        lda stub_title
        ldy stub_title+1
        bne :+
        lda #<s_stub
        ldy #>s_stub
:       jsr print_at
        lda #10
        sta cur_row
        lda #6
        sta cur_col
        lda #1
        sta cur_colr
        lda #<s_notyet
        ldy #>s_notyet
        jsr print_at
        lda #13
        sta cur_row
        lda #6
        sta cur_col
        lda #<s_ok
        ldy #>s_ok
        jsr print_at
        rts

draw_msg:
        rts

; Shown by the release build when measured speed is below 8 MHz.
; The program does not continue into the editor or live play.
ui_refuse:
        jsr cls
        lda #2
        sta cur_row
        lda #7
        sta cur_col
        lda #7
        sta cur_colr
        lda #<s_need1
        ldy #>s_need1
        jsr print_at
        lda #5
        jsr refuse_line
        lda #<s_need2
        ldy #>s_need2
        jsr print_at
        lda #6
        jsr refuse_line
        lda #<s_need3
        ldy #>s_need3
        jsr print_at
        lda #8
        jsr refuse_line
        lda #<s_need4
        ldy #>s_need4
        jsr print_at
        lda #9
        jsr refuse_line
        lda #<s_need5
        ldy #>s_need5
        jsr print_at
        lda #10
        jsr refuse_line
        lda #<s_need6
        ldy #>s_need6
        jsr print_at
        lda #12
        jsr refuse_line
        lda #<s_need7
        ldy #>s_need7
        jsr print_at
        lda #13
        jsr refuse_line
        lda #<s_need8
        ldy #>s_need8
        jsr print_at
        lda #15
        jsr refuse_line
        lda #<s_need9
        ldy #>s_need9
        jsr print_at
        lda #17
        jsr refuse_line
        lda #<s_need10
        ldy #>s_need10
        jsr print_at
        lda hw_mhz
        jsr print_dec
        lda #<s_mhz
        ldy #>s_mhz
        jsr print_at
        lda #19
        jsr refuse_line
        lda #<s_need11
        ldy #>s_need11
        jsr print_at
        rts

refuse_line:
        sta cur_row
        lda #3
        sta cur_col
        lda #1
        sta cur_colr
        rts

        .bss
menu_x:     .res 1
item_count: .res 1
gal_page:   .res 1

        .rodata
ACT_STUB = 0
ACT_EXIT = 1
ACT_HOME = 2
ACT_LIVE = 3
ACT_HW   = 4
ACT_HELP = 5
ACT_TEXT = 6
ACT_BURST= 7
ACT_GALLERY = 8

; Hit boxes include the spaces around each title so the pointer tip
; does not have to land on a letter.
bar_col: .byte 0, 6, 12, 17, 25, 31, 37
bar_end: .byte 6, 12, 17, 25, 31, 37, 40
menu_n:  .byte 10, 8, 8, 5, 6, 6, 4

; File Edit Add Design View Play Help — actions in menu order
actions:
        ; File: New, Template, Open, Recent, Save, Save As, Export, Delete, Settings, Exit
        .byte ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_HW, ACT_EXIT
        ; Edit
        .byte ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB
        ; Add: Firework, Banner, Music, Stop, Scene, Marker, Volley, Finale
        .byte ACT_GALLERY, ACT_TEXT, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB
        ; Design
        .byte ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB
        ; View
        .byte ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_STUB, ACT_HW
        ; Play: From Start, From Here, Loop, Live, Record, Test Burst
        .byte ACT_STUB, ACT_STUB, ACT_STUB, ACT_LIVE, ACT_STUB, ACT_BURST
        ; Help
        .byte ACT_HELP, ACT_HELP, ACT_STUB, ACT_HELP

s_bar:    .byte " File Edit Add Design View Play Help", 0
s_title:  .byte "ULTIFIREWORKS", 0
s_bnew:   .byte "[ New Show ]", 0
s_bopen:  .byte "[ Open Show ]", 0
s_btmpl:  .byte "[ Templates ]", 0
s_blive:  .byte "[ Live Play ]", 0
s_brec:   .byte "[ Recent ]", 0
s_bset:   .byte "[ Settings ]", 0
s_turbo:  .byte "TURBO", 0
.ifdef DEBUG_VICE
s_debug:  .byte "DEBUG VICE", 0
.endif
s_mhz:    .byte " MHZ ", 0
s_pal:    .byte "PAL", 0
s_ntsc:   .byte "NTSC", 0
s_reu:    .byte "REU", 0
s_homehelp: .byte "Click a menu. Fire selects. F1 Help.", 0
s_menuhelp: .byte "Click an item. RUN/STOP closes the menu.", 0
s_typehelp: .byte "Type, RETURN accepts, RUN/STOP cancels.", 0
s_livehint: .byte "Click the sky or press fire.", 0
s_prev:     .byte "< ", 0
s_next:     .byte " >", 0
s_types:    .byte "[Types]", 0
s_size:     .byte "- Size ", 0
s_spd:      .byte " +  - Speed ", 0
s_trl:      .byte " +  Trail ", 0
s_col:      .byte "  Col ", 0
s_galtitle: .byte "Choose a firework", 0
s_gprev:    .byte "[ Previous ]", 0
s_gnext:    .byte "[ Next ]", 0
s_hwtitle:  .byte "Settings: Hardware", 0
s_speed:    .byte "CPU MHz: ", 0
s_ispal:    .byte "Video: PAL", 0
s_isntsc:   .byte "Video: NTSC", 0
s_reuyes:   .byte "REU: ", 0
s_kb:       .byte " KB", 0
s_reuno:    .byte "REU: none", 0
s_ports:    .byte "Port 1:", 0
s_port2:    .byte "Port 2:", 0
s_mouse:    .byte " mouse", 0
s_joy:      .byte " joystick", 0
s_auto:     .byte " auto", 0
s_back:     .byte "RUN/STOP returns home.", 0
s_ctrls:    .byte "Help: Controls", 0
s_c1:       .byte "Mouse or joystick in either port.", 0
s_c2:       .byte "Both may be used at the same time.", 0
s_c3:       .byte "Keyboard types text. No on-screen keys.", 0
s_c4:       .byte "F opens File. F1 opens Help.", 0
s_banner:   .byte "Banner text (keyboard):", 0
s_stub:     .byte "Not implemented yet", 0
s_notyet:   .byte "This command is listed, not built.", 0
s_ok:       .byte "[ OK ]  [ Cancel ]", 0
s_new:      .byte "New Show", 0
s_open:     .byte "Open Show", 0
s_tmpl:     .byte "Templates", 0
s_recent:   .byte "Recent Shows", 0
s_detect:   .byte "[ Detect Again ]", 0
s_need1:    .byte "ULTIFIREWORKS NEEDS TURBO", 0
s_need2:    .byte "This program needs a C64 Ultimate", 0
s_need3:    .byte "or Ultimate 64 with turbo on.", 0
s_need4:    .byte "C64 Ultimate: open the Ultimate", 0
s_need5:    .byte "menu, set CPU speed above 1 MHz,", 0
s_need6:    .byte "then load UltiFireworks again.", 0
s_need7:    .byte "Ultimate 64: turn turbo on and", 0
s_need8:    .byte "choose a speed of at least 8 MHz.", 0
s_need9:    .byte "An REU is optional.", 0
s_need10:   .byte "Measured speed:", 0
s_need11:   .byte "Reset the machine after enabling turbo.", 0

star_r: .byte 2,2,4,5,6,3,7,4,8,6,0
star_c: .byte 3,18,9,28,14,33,6,22,36,11,0

; Menu item labels, stored for the dropdown. Order matches actions.
; Drawn by label_at in a later fix if the first drawer is incomplete.
labels:
        .word l_new, l_tmpl, l_open, l_recent, l_save, l_saveas, l_export, l_delete, l_settings, l_exit
        .word l_undo, l_redo, l_cut, l_copy, l_paste, l_dup, l_edel, l_range
        .word l_fw, l_banner, l_music, l_stopm, l_scene, l_marker, l_volley, l_finale
        .word l_tl, l_dfw, l_dsc, l_dbn, l_dmu
        .word l_vtl, l_vel, l_zin, l_zout, l_snap, l_vset
        .word l_pstart, l_phere, l_ploop, l_plive, l_prec, l_burst
        .word l_explain, l_ctrls, l_tour, l_about

l_new:     .byte "New Show",0
l_tmpl:    .byte "New from Template",0
l_open:    .byte "Open",0
l_recent:  .byte "Open Recent",0
l_save:    .byte "Save",0
l_saveas:  .byte "Save As",0
l_export:  .byte "Export Greeting Card",0
l_delete:  .byte "Delete Show",0
l_settings:.byte "Settings",0
l_exit:    .byte "Exit",0
l_undo:    .byte "Undo",0
l_redo:    .byte "Redo",0
l_cut:     .byte "Cut",0
l_copy:    .byte "Copy",0
l_paste:   .byte "Paste",0
l_dup:     .byte "Duplicate",0
l_edel:    .byte "Delete",0
l_range:   .byte "Select Range",0
l_fw:      .byte "Firework",0
l_banner:  .byte "Banner",0
l_music:   .byte "Music",0
l_stopm:   .byte "Stop Music",0
l_scene:   .byte "Scene Change",0
l_marker:  .byte "Marker",0
l_volley:  .byte "Volley",0
l_finale:  .byte "Finale",0
l_tl:      .byte "Timeline",0
l_dfw:     .byte "Fireworks",0
l_dsc:     .byte "Scenes",0
l_dbn:     .byte "Banners",0
l_dmu:     .byte "Music",0
l_vtl:     .byte "Timeline",0
l_vel:     .byte "Event List",0
l_zin:     .byte "Zoom In",0
l_zout:    .byte "Zoom Out",0
l_snap:    .byte "Snap",0
l_vset:    .byte "Settings",0
l_pstart:  .byte "From Start",0
l_phere:   .byte "From Here",0
l_ploop:   .byte "Loop Section",0
l_plive:   .byte "Live Play",0
l_prec:    .byte "Record Live Show",0
l_burst:   .byte "Test Burst",0
l_explain: .byte "Explain This Screen",0
l_ctrls:   .byte "Controls",0
l_tour:    .byte "First-Time Tour",0
l_about:   .byte "About",0
