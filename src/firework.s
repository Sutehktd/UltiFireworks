; firework.s — firework engine.
; Rockets, shells, trails, salutes, and ground pieces share one particle
; pool. The pool is sized from free RAM for a 64 MHz machine. When an REU
; is present, extra particles spill into it. Density falls when a frame
; runs long, and every firework type stays available.

        .include "uf.inc"
        .export fw_init, fw_launch, fw_step, fw_render, fw_active, fw_clock
        .export fw_type, fw_size, fw_speed, fw_color, fw_trail
        .export fw_count, fw_cap, fw_fps, fw_density, fw_name, fw_late
        .export fw_next_type, fw_prev_type, fw_apply_type
        .import bm_spark, bm_restore, bm_refresh, plot_x, plot_y, plot_col, horizon
        .import hw_pal, reu_present, reu_banks
        .import frame_count
        .import __BSS_RUN__, __BSS_SIZE__

        .bss
fw_active:  .res 1
fw_type:    .res 1
fw_size:    .res 1
fw_speed:   .res 1
fw_color:   .res 1
fw_trail:   .res 1
fw_count:   .res 2
fw_cap:     .res 2
fw_fps:     .res 1
fw_density: .res 1
fw_late:    .res 1
ram_cap:    .res 2
reu_cap:    .res 2
pool:       .res 2
seed:       .res 1
slot:       .res 2
idx:        .res 2
scan_i:     .res 2
live:       .res 2
last_fr:    .res 1
elapsed:    .res 1
late:       .res 1
step_n:     .res 2          ; particle slots to update this frame
page:       .res 1
page_end:   .res 1
cur_page:   .res 1
hold_y:     .res 1
angkeep:    .res 1
prod_lo:    .res 1
prod_hi:    .res 1
frac:       .res 1
tmp:        .res 1
tmp2:       .res 1
ang:        .res 1
spd:        .res 1
bx:         .res 1
by:         .res 1
ncol:       .res 1
life0:      .res 1
palm_n:     .res 1
palm_arm:   .res 1
grav:       .res 1
shape:      .res 1
emit_n:     .res 1
emit_i:     .res 1
boom:       .res 1
py:         .res 1          ; field index: slot when bases are live, else 0
bases_ok:   .res 1
reu_i:      .res 2
spill:      .res 16
free_n:     .res 1
free_ov:    .res 1
free_lo:    .res 256
free_hi:    .res 256
cur_i:      .res 2

; Emitter: ground pieces and Roman candles.
em_on:      .res 16
em_type:    .res 16
em_x:       .res 16
em_y:       .res 16
em_t:       .res 16
em_ph:      .res 16
em_col:     .res 16

        .code

fw_init:
        lda #0
        sta fw_active
        sta fw_count
        sta fw_count+1
        sta fw_type
        sta boom
        sta grav
        sta fw_late
        lda #8
        sta fw_size
        sta fw_density
        lda #6
        sta fw_speed
        lda #4
        sta fw_trail
        lda #7
        sta fw_color
        lda #$A5
        sta seed
        lda #0
        sta free_n
        sta free_ov
        lda #16
        sta emit_n
        ldx #0
@e:     lda #0
        sta em_on,x
        inx
        cpx emit_n
        bne @e
        jsr pool_init
        rts

; Size the RAM pool from the gap between BSS and the dirty lists at $7C00.
pool_init:
        lda #<__BSS_RUN__
        clc
        adc #<__BSS_SIZE__
        sta pool
        lda #>__BSS_RUN__
        adc #>__BSS_SIZE__
        sta pool+1
        ; free = $7C00 - pool
        lda #<$7C00
        sec
        sbc pool
        sta tmp
        lda #>$7C00
        sbc pool+1
        sta tmp2
        ; cap = free / 16
        ldx #4
@d:     lsr tmp2
        ror tmp
        dex
        bne @d
        lda tmp
        sta ram_cap
        lda tmp2
        sta ram_cap+1
        lda ram_cap
        sta fw_cap
        lda ram_cap+1
        sta fw_cap+1
        ; REU holds more particles past the RAM pool when one is present.
        ; No REU is required: the RAM pool is the whole engine in that case.
        lda #0
        sta reu_cap
        sta reu_cap+1
        lda reu_present
        beq @done
        ; Each particle is 16 bytes, so one 64 KB bank holds 4096 slots.
        ; Slot indexes are 16-bit. 16 or more banks already exceed that,
        ; and the combined pool is clamped to 65535 below.
        lda reu_banks+1
        bne @huge
        lda reu_banks
        beq @done
        cmp #16
        bcs @huge
        sta reu_cap+1
        lda #0
        sta reu_cap
        ldx #4
@sh:    asl reu_cap+1
        dex
        bne @sh
        jmp @add
@huge:  lda #$FF
        sta reu_cap
        sta reu_cap+1
@add:   lda fw_cap
        clc
        adc reu_cap
        sta fw_cap
        lda fw_cap+1
        adc reu_cap+1
        sta fw_cap+1
        bcc @done
        ; Particle indexes are 16-bit, so the pool stops at 65535 slots.
        lda #$FF
        sta fw_cap
        sta fw_cap+1
@done:  rts

rand:   lda seed
        asl
        bcc :+
        eor #$1D
:       sta seed
        rts

; A = type, X = multicolor x, Y = target y. Type $FF keeps the selection.
fw_launch:
        cmp #$FF
        beq :+
        sta fw_type
:               stx bx
        sty by
        lda fw_type
        jsr is_ground
        bcc @ground
        ; aerial: one rocket
        jsr spawn_rocket
        jmp @snd
@ground:
        jsr start_emitter
@snd:   jsr boom_on
        lda #1
        sta fw_active
        lda frame_count
        sta last_fr
        rts

fw_apply_type:
type_defaults:
        tax
        lda t_color,x
        sta fw_color
        rts

spawn_rocket:
        jsr alloc
        bcs @no
        jsr use_slot
        lda bx
        ldy py
        sta (p_px),y
        lda #0
        sta (p_pxf),y
        lda #166
        sta (p_py),y
        lda #0
        sta (p_pyf),y
        sta (p_vx),y
        sta (p_vxf),y
        ; rise speed from fw_speed, negative
        lda fw_speed
        lsr
        clc
        adc #2
        eor #$FF
        clc
        adc #1
        sta (p_vy),y
        lda #0
        sta (p_vyf),y
        lda #80
        sta (p_life),y
        lda #1
        sta (p_col),y
        lda #F_ROCKET
        sta (p_fl),y
        lda by
        sta (p_aim),y
@no:    rts

start_emitter:
        ldx #0
@f:     lda em_on,x
        beq @got
        inx
        cpx emit_n
        bne @f
        rts
@got:   lda #1
        sta em_on,x
        lda fw_type
        sta em_type,x
        lda bx
        sta em_x,x
        lda #164
        sta em_y,x
        lda fw_size
        asl
        asl
        clc
        adc #20
        sta em_t,x
        lda #0
        sta em_ph,x
        lda fw_color
        sta em_col,x
        lda fw_type
        tax
        lda t_grav,x
        sta grav
        rts

; Reuse a dead slot, otherwise grow the high-water mark. C=1 if full.
alloc:
        lda free_n
        beq @nofree
        dec free_n
        ldx free_n
        lda free_lo,x
        sta slot
        lda free_hi,x
        sta slot+1
        clc
        rts
@nofree:
        lda free_ov
        beq @grow
        lda #0
        sta free_ov
        sta scan_i
        sta scan_i+1
@scan:  lda scan_i+1
        cmp fw_count+1
        bcc @chk
        bne @grow
        lda scan_i
        cmp fw_count
        bcs @grow
@chk:   lda scan_i
        sta slot
        lda scan_i+1
        sta slot+1
        jsr use_slot
        ldy py
        lda (p_life),y
        beq @use
        inc scan_i
        bne @scan
        inc scan_i+1
        jmp @scan
@grow:  lda fw_count+1
        cmp fw_cap+1
        bcc @ok
        bne @no
        lda fw_count
        cmp fw_cap
        bcc @ok
@no:    sec
        rts
@ok:    lda fw_count
        sta slot
        lda fw_count+1
        sta slot+1
        inc fw_count
        bne :+
        inc fw_count+1
:       clc
        rts
@use:   clc
        rts

; slot just died. Remember it so the next alloc does not scan the pool.
release:
        lda free_n
        cmp #255
        bcs @ov
        ldx free_n
        lda slot
        sta free_lo,x
        lda slot+1
        sta free_hi,x
        inc free_n
        rts
@ov:    lda #1
        sta free_ov
        rts

; C=1 when every allocated slot is still in RAM. The index may be past
; 255: those slots are reached by paging the field pointers, not by bind.
ram_fast:
        lda fw_count+1
        cmp ram_cap+1
        bcc @yes
        bne @no
        lda fw_count
        cmp ram_cap
        bcc @yes
        beq @yes                ; slots 0..count-1 are still in RAM
@no:    clc
        rts
@yes:   sec
        rts

; RAM slots, including those past 255, use (pointer),y after the field
; pointers are aimed at the slot's 256-slot page. REU spill slots bind.
use_slot:
        lda slot+1
        cmp ram_cap+1
        bcc @ram
        bne @slow
        lda slot
        cmp ram_cap
        bcs @slow
@ram:   lda bases_ok
        beq @page
        lda slot+1
        cmp cur_page
        beq @py
@page:  lda slot+1
        jsr set_page
@py:    lda slot
        sta py
        rts
@slow:  lda #0
        sta bases_ok
        sta py
        jmp bind

set_bases:
        lda #0
        jmp set_page

; A = page. Field pointers then address pool + page*256, stride ram_cap.
set_page:
        sta cur_page
        lda pool
        sta p_px
        lda pool+1
        clc
        adc cur_page
        sta p_px+1
        ldx #0
@f:     lda p_px,x
        clc
        adc ram_cap
        sta p_px+2,x
        lda p_px+1,x
        adc ram_cap+1
        sta p_px+3,x
        inx
        inx
        cpx #24                 ; include the aim field
        bne @f
        lda #1
        sta bases_ok
        rts

; page_end = slots to scan on this page. 0 means a full page of 256.
; Uses step_n as the exclusive end index.
page_limit:
        lda page
        cmp step_n+1
        bcc @full
        lda step_n
        sta page_end
        rts
@full:  lda #0
        sta page_end
        rts

; C=0 when this page has no slots inside step_n.
page_needed:
        lda page
        cmp step_n+1
        bcc @yes
        bne @no
        lda step_n
        beq @no
@yes:   sec
        rts
@no:    clc
        rts

; Point the field pointers at slot. RAM slots only; REU slots use spill.
bind:
        lda slot+1
        cmp ram_cap+1
        bcc @ram
        bne @reu
        lda slot
        cmp ram_cap
        bcc @ram
@reu:   jsr reu_fetch
        rts
@ram:   lda pool
        clc
        adc slot
        sta p_px
        lda pool+1
        adc slot+1
        sta p_px+1
        ldx #0
@f:     lda p_px,x
        clc
        adc ram_cap
        sta p_px+2,x
        lda p_px+1,x
        adc ram_cap+1
        sta p_px+3,x
        inx
        inx
        cpx #24                 ; include the aim field
        bne @f
        rts

; C=0 when this type stays on the ground.
is_ground:
        cmp #T_ROMAN
        bcc @no
        cmp #T_HELI
        bcc @yes
@no:    sec
        rts
@yes:   clc
        rts

; REU spill record: 16 bytes at (slot-ram_cap)*16, packed from bank 0.
reu_fetch:
        jsr reu_addr
        lda #<spill
        sta $DF02
        lda #>spill
        sta $DF03
        lda #16
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$91
        sta $DF01
        ; bind pointers at the spill buffer, stride 1
        lda #<spill
        sta p_px
        lda #>spill
        sta p_px+1
        ldx #0
@f:     lda p_px,x
        clc
        adc #1
        sta p_px+2,x
        lda p_px+1,x
        adc #0
        sta p_px+3,x
        inx
        inx
        cpx #24                 ; include the aim field
        bne @f
        rts

reu_stash:
        jsr reu_addr
        lda #<spill
        sta $DF02
        lda #>spill
        sta $DF03
        lda #16
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$90
        sta $DF01
        rts

reu_addr:
        lda slot
        sec
        sbc ram_cap
        sta reu_i
        lda slot+1
        sbc ram_cap+1
        sta reu_i+1
        ; byte offset = index * 16
        ldx #4
@s:     asl reu_i
        rol reu_i+1
        dex
        bne @s
        lda reu_i
        sta $DF04
        lda reu_i+1
        sta $DF05
        ; bank = index/4096. The 16-bit offset keeps index*16 modulo 65536.
        lda slot
        sec
        sbc ram_cap
        sta tmp
        lda slot+1
        sbc ram_cap+1
        lsr
        lsr
        lsr
        lsr
        sta $DF06
        rts

; Drop the setup stall that happens while the bitmap stage is built.
fw_clock:
        lda frame_count
        sta last_fr
        rts

fw_step:
        lda fw_active
        bne @run
        ; Recover density while the stage is idle and frames are on time.
        lda frame_count
        sec
        sbc last_fr
        sta elapsed
        lda frame_count
        sta last_fr
        lda elapsed
        cmp #2
        bcs @idle
        lda fw_density
        cmp #8
        bcs @idle
        inc fw_density
@idle:  rts
@run:   lda frame_count
        sec
        sbc last_fr
        sta elapsed
        bne :+
        lda #1
        sta elapsed
:               lda frame_count
        sta last_fr
        lda #0
        sta fw_late
        lda elapsed
        cmp #2
        bcc :+
        lda #1
        sta fw_late
:       jsr step_emitters
        lda #0
        sta live
        sta live+1
        sta idx
        sta idx+1
        jsr ram_fast
        bcs :+
        jmp @lp
:       ; Update only the slots that existed at the start of the frame.
        ; A burst may allocate more, and those sparks move on the next frame.
        lda fw_count
        sta step_n
        lda fw_count+1
        sta step_n+1
        lda #0
        sta page
@fpage: jsr page_needed
        bcs :+
        jmp @fin
:       jsr page_limit
        lda page
        jsr set_page
        ldy #0
@flp:   lda (p_life),y
        bne @fstep
        ; Dead slots keep Y. Reloading idx here would repeat a hole forever.
        jmp @fnext
@fstep: sty py
        sty slot
        sty idx
        sty hold_y
        lda page
        sta slot+1
        sta idx+1
        jsr step_or_hold
        ; burst_now rebinds the slot. Aim the page back only if that happened.
        lda bases_ok
        beq @repage
        lda cur_page
        cmp page
        beq @paged
@repage:
        lda page
        jsr set_page
@paged: ldy hold_y
        lda (p_life),y
        beq @fdead
        inc live
        bne @fnext
        inc live+1
        jmp @fnext
@fdead: sty slot
        lda page
        sta slot+1
        jsr release
        lda page
        jsr set_page
        ldy hold_y
@fnext: iny
        lda page_end
        beq @fwrap
        cpy page_end
        bne @flp
        jmp @fmore
@fwrap: cpy #0
        bne @flp
@fmore: inc page
        jmp @fpage
@lp:    lda idx+1
        cmp fw_count+1
        bcc @one
        bne @fin
        lda idx
        cmp fw_count
        bcs @fin
@one:   lda idx
        sta slot
        lda idx+1
        sta slot+1
        jsr use_slot
        ldy py
        lda (p_life),y
        beq @nx
        jsr step_or_hold
        ldy py
        lda (p_life),y
        beq @dead
        inc live
        bne @nx
        inc live+1
        jmp @nx
@dead:  jsr release
@nx:    lda slot+1
        cmp ram_cap+1
        bcc @nr
        bne @st
        lda slot
        cmp ram_cap
        bcc @nr
@st:    jsr reu_stash
@nr:    inc idx
        bne @lp
        inc idx+1
        jmp @lp
@fin:   lda live
        ora live+1
        bne @on
        jsr emit_busy
        bne @on
        lda fw_active
        beq @on
        lda #0
        sta fw_active
        jsr bm_refresh
@on:    jsr scale_density
        jsr boom_off
        rts

emit_busy:
        ldx #0
@l:     lda em_on,x
        bne @y
        inx
        cpx emit_n
        bne @l
        lda #0
        rts
@y:     lda #1
        rts

; Under load, sparks take turns moving. Rockets still climb every frame
; so the burst keeps its cue. A held spark still ages and stays drawable.
step_or_hold:
        lda elapsed
        cmp #3
        bcc step_one
        ldy py
        lda (p_fl),y
        cmp #F_ROCKET
        beq step_one
        lda py
        eor frame_count
        and #1
        beq step_one
        lda (p_life),y
        beq @r
        sec
        sbc #1
        sta (p_life),y
@r:     rts

step_one:
        ldy py
        lda (p_fl),y
        cmp #F_ROCKET
        bne @spark
        jsr move_one
        ldy py
        lda (p_py),y
        cmp (p_aim),y
        bcs @trail
        ; burst
        lda (p_px),y
        sta bx
        lda (p_py),y
        sta by
        lda #0
        sta (p_life),y
        jsr burst_now
        rts
@trail: jsr maybe_trail
        rts
@spark: jsr move_one
        ; Gravity is a fraction of a pixel per frame. Adding it to the
        ; integer velocity threw a slow shell off the stage in a few frames.
        ldy py
        lda grav
        beq @nograv
        asl
        asl
        asl
        asl
        asl
        clc
        adc (p_vyf),y
        sta (p_vyf),y
        lda (p_vy),y
        adc #0
        sta (p_vy),y
@nograv:
        ; Sparks that leave the stage die now, so their slots come back
        ; before the next burst instead of coasting off the bitmap.
        lda (p_py),y
        cmp #STAGE_TOP
        bcc @gone
        cmp #STAGE_BOT
        bcs @gone
        lda (p_px),y
        cmp #160
        bcs @gone
        ; Trails fade in place. Letting them shed more trails fills the
        ; pool during the climb and starves the burst.
        lda (p_fl),y
        cmp #F_TRAIL
        beq @age
        jsr maybe_trail
@age:   ldy py
        lda (p_life),y
        beq :+
        sec
        sbc #1
        sta (p_life),y
:       rts
@gone:  lda #0
        sta (p_life),y
        rts

move_one:
        ldy py
        lda (p_pxf),y
        clc
        adc (p_vxf),y
        sta (p_pxf),y
        lda (p_px),y
        adc (p_vx),y
        sta (p_px),y
        lda (p_pyf),y
        clc
        adc (p_vyf),y
        sta (p_pyf),y
        lda (p_py),y
        adc (p_vy),y
        sta (p_py),y
        rts

maybe_trail:
        lda fw_trail
        beq @r
        lda fw_density
        cmp #3
        bcc @r
        ; A late frame drops new trail sparks so the burst itself stays visible.
        lda elapsed
        cmp #2
        bcs @r
        jsr rand
        and #3
        bne @r
        ; alloc rebinds the slot pointers, so keep the parent first.
        ldy py
        lda (p_px),y
        sta bx
        lda (p_py),y
        sta by
        lda (p_col),y
        sta ncol
        jsr alloc
        bcs @r
        jsr use_slot
        ldy py
        lda bx
        sta (p_px),y
        lda by
        sta (p_py),y
        lda #0
        sta (p_pxf),y
        sta (p_pyf),y
        sta (p_vx),y
        sta (p_vxf),y
        sta (p_vy),y
        sta (p_vyf),y
        lda fw_trail
        sta (p_life),y
        lda ncol
        sta (p_col),y
        lda #F_TRAIL
        sta (p_fl),y
        ; rebind parent
        lda idx
        sta slot
        lda idx+1
        sta slot+1
        jsr use_slot
@r:     rts

step_emitters:
        lda #0
        sta emit_i
@l:     ldx emit_i
        cpx emit_n
        bcs @d
        lda em_on,x
        beq @n
        jsr emit_one
@n:     inc emit_i
        jmp @l
@d:     rts

emit_one:
        ldx emit_i
        dec em_t,x
        bne :+
        lda #0
        sta em_on,x
        rts
:       lda em_type,x
        cmp #T_ROMAN
        beq @roman
        cmp #T_SPINNER
        beq @spin
        cmp #T_SERPENT
        beq @serp
        ; fountain, jet, salute shot: spray upward
        jsr rand
        and #7
        sec
        sbc #3
        sta tmp
        lda em_type,x
        cmp #T_JET
        bne :+
        lda tmp
        cmp #$80
        ror                 ; narrower jet
        sta tmp
:       jsr emit_spark
        rts
@roman: lda em_t,x
        and #7
        bne @r
        jsr rand
        and #3
        sec
        sbc #1
        sta tmp
        jsr emit_spark
        ; slower, longer stars
        rts
@spin:  inc em_ph,x
        lda em_ph,x
        and #31
        sta ang
        jsr emit_dir
        rts
@serp:  lda em_ph,x
        clc
        adc #1
        sta em_ph,x
        and #16
        beq :+
        inc em_x,x
        jmp @sp
:       dec em_x,x
@sp:    jsr rand
        and #3
        sec
        sbc #1
        sta tmp
        jsr emit_spark
@r:     rts

; tmp = signed x velocity, upward y.
emit_spark:
        jsr alloc
        bcs @r
        jsr use_slot
        ldx emit_i
        ldy py
        lda em_x,x
        sta (p_px),y
        jsr emit_base
        ldy py
        sta (p_py),y
        lda #0
        sta (p_pxf),y
        sta (p_pyf),y
        sta (p_vxf),y
        sta (p_vyf),y
        lda tmp
        sta (p_vx),y
        ; Rise above the local roof, then fall back. A full shell speed
        ; throws fountain sparks off the top of the stage.
        lda fw_speed
        lsr
        lsr
        clc
        adc #2
        eor #$FF
        clc
        adc #1
        sta (p_vy),y
        lda #28
        sta (p_life),y
        ldx emit_i
        lda em_col,x
        sta (p_col),y
        lda #F_SPARK
        sta (p_fl),y
@r:     rts

emit_dir:
        jsr alloc
        bcs @r
        jsr use_slot
        ldx ang
        lda sintab,x
        jsr scale_spd
        ldy py
        sta (p_vx),y
        ldx ang
        lda costab,x
        jsr scale_spd
        ldy py
        sta (p_vy),y
        lda #0
        sta (p_vxf),y
        sta (p_vyf),y
        sta (p_pxf),y
        sta (p_pyf),y
        ldx emit_i
        lda em_x,x
        sta (p_px),y
        jsr emit_base
        ldy py
        sta (p_py),y
        lda #16
        sta (p_life),y
        ldx emit_i
        lda em_col,x
        sta (p_col),y
        lda #F_SPARK
        sta (p_fl),y
@r:     rts

; A = first drawable y above the skyline under this emitter.
emit_base:
        ldx emit_i
        lda em_x,x
        cmp #160
        bcc :+
        lda #159
:       tax
        lda horizon,x
        beq @floor
        sec
        sbc #1
        cmp #STAGE_BOT
        bcc :+
        lda #STAGE_BOT-1
:       cmp #STAGE_TOP
        bcs @ok
@floor: lda #STAGE_BOT-1
@ok:    rts

; A = signed direction * speed / 32, result in A.
scale_spd:
        sta tmp2
        lda fw_speed
        sta spd
        lda #0
        sta tmp
        lda tmp2
        bpl :+
        eor #$FF
        clc
        adc #1
:       ; multiply by speed, take high-ish
        sta tmp
        lda #0
        ldx spd
@m:     clc
        adc tmp
        dex
        bne @m
        lsr
        lsr
        lsr
        lsr
        lsr
        sta tmp
        lda tmp2
        bpl :+
        lda tmp
        eor #$FF
        clc
        adc #1
        rts
:       lda tmp
        rts

burst_now:
        lda fw_type
        tax
        lda t_shape,x
        sta shape
        lda t_grav,x
        sta grav
        lda t_life,x
        sta life0
        ; count = base * size/8 * density/8, at least 6
        lda t_count,x
        sta ncol
        jsr scaled_count
        lda fw_type
        cmp #6
        beq @butter
        cmp #7
        beq @oval
        cmp #8
        beq @melon
        cmp #9
        beq @blossom
        cmp #10
        beq @spiral
        cmp #18
        beq @heli
        cmp #19
        beq @bee
        cmp #21
        beq @chute
        lda shape
        cmp #SH_RING
        beq @ring
        cmp #SH_STAR
        beq @star
        cmp #SH_PALM
        beq @palm
        cmp #SH_WILLOW
        beq @willow
        cmp #SH_SYMBOL
        beq @symbol
        cmp #SH_SALUTE
        beq @salute
        cmp #SH_CRACKLE
        beq @crackle
        jmp @round
@butter:
        jsr burst_butterfly
        rts
@oval:  jsr burst_oval
        rts
@melon: jsr burst_melon
        rts
@blossom:
        jsr burst_blossom
        rts
@spiral:
        jsr burst_spiral
        rts
@heli:  jsr burst_heli
        rts
@bee:   jsr burst_bee
        rts
@chute: jsr burst_chute
        rts
@ring:  jsr burst_ring
        rts
@star:  jsr burst_star
        rts
@palm:  jsr burst_palm
        rts
@willow: jsr burst_willow
        rts
@symbol: jsr burst_symbol
        rts
@salute: jsr burst_salute
        rts
@crackle: jsr burst_round
        jsr burst_salute
        rts
@round: jsr burst_round
        rts

; ncol = base * size / 8 * density / 8. The products need 16 bits.
; A burst count is stored in one byte, and the size-12 table stays under 255.
scaled_count:
        lda #0
        sta tmp
        sta tmp2
        ldx fw_size
        beq @sized
@m:     lda tmp
        clc
        adc ncol
        sta tmp
        lda tmp2
        adc #0
        sta tmp2
        dex
        bne @m
        ldx #3
@s1:    lsr tmp2
        ror tmp
        dex
        bne @s1
@sized: lda tmp2
        beq :+
        lda #255
        sta tmp
:       lda tmp
        sta ncol
        lda #0
        sta tmp
        sta tmp2
        ldx fw_density
        beq @densed
        lda ncol
        beq @densed
@d:     lda tmp
        clc
        adc ncol
        sta tmp
        lda tmp2
        adc #0
        sta tmp2
        dex
        bne @d
        ldx #3
@s2:    lsr tmp2
        ror tmp
        dex
        bne @s2
@densed:
        lda tmp2
        beq :+
        lda #255
        sta tmp
:       lda tmp
        sta ncol
        cmp #6
        bcs :+
        lda #6
        sta ncol
:       rts

; Shell speed in pixels per frame. The toolbar value is 1..12. Quarter
; it, with a floor of 1, so a burst opens across its lifetime instead of
; leaving the stage in a few frames.
shell_speed:
        lda fw_speed
        lsr
        lsr
        bne :+
        lda #1
:       sta spd
        rts

burst_round:
        lda #0
        sta ang
@l:     lda ncol
        beq @d
        jsr rand
        and #31
        sta ang
        jsr shell_speed
        jsr rand
        and #1
        clc
        adc spd
        sta spd
        jsr spawn_dir
        dec ncol
        jmp @l
@d:     rts

burst_ring:
        lda #0
        sta ang
@l:     lda ncol
        beq @d
        lda ang
        and #31
        sta ang
        jsr shell_speed
        lda spd
        clc
        adc #1
        sta spd
        jsr spawn_dir
        lda ang
        clc
        adc #2
        sta ang
        dec ncol
        jmp @l
@d:     rts

burst_star:
        lda #0
        sta ang
@l:     lda ncol
        beq @d
        lda ang
        and #31
        tax
        sta tmp
        jsr shell_speed
        lda starmod,x
        lsr
        clc
        adc spd
        sta spd
        lda tmp
        tax
        jsr spawn_dir
        inc ang
        dec ncol
        jmp @l
@d:     rts

burst_palm:
        ; spawn_dir reuses tmp, so the fan index lives in palm_arm.
        ; Angles 28,30,0,2,4,6,8. Angle 0 is straight up.
        lda #0
        sta palm_arm
@l:     lda ncol
        beq @d
        lda palm_arm
        and #7
        asl
        clc
        adc #28
        and #31
        sta ang
        jsr shell_speed
        lda palm_arm
        and #3
        clc
        adc spd
        sta spd
        jsr spawn_dir
        inc palm_arm
        dec ncol
        jmp @l
@d:     rts

burst_willow:
        lda life0
        clc
        adc #12
        sta life0
        lda #2
        sta grav
        jsr burst_round
        rts

burst_salute:
        lda #10
        sta ncol
        lda #10
        sta life0
        lda #1
        sta grav
        jsr burst_ring
        rts

; Two side lobes, narrower vertically.
burst_butterfly:
        lda #0
        sta ang
@l:     lda ncol
        beq @d
        lda ang
        and #31
        sta ang
        jsr shell_speed
        lda spd
        clc
        adc #1
        sta spd
        jsr spawn_dir
        ldy py
        lda (p_vx),y
        asl
        sta (p_vx),y
        lda (p_vy),y
        cmp #$80
        ror
        sta (p_vy),y
        lda ang
        clc
        adc #2
        sta ang
        dec ncol
        jmp @l
@d:     rts

burst_oval:
        lda #0
        sta ang
@l:     lda ncol
        beq @d
        jsr rand
        and #31
        sta ang
        jsr shell_speed
        lda spd
        clc
        adc #1
        sta spd
        jsr spawn_dir
        ldy py
        lda (p_vx),y
        asl
        sta (p_vx),y
        dec ncol
        jmp @l
@d:     rts

burst_melon:
        jsr burst_ring
        lda #6
        sta ncol
        jsr burst_round
        rts

burst_blossom:
        jsr burst_ring
        lda fw_speed
        lsr
        sta spd
        lda #8
        sta ncol
        jsr burst_ring
        rts

burst_spiral:
        lda #0
        sta ang
        lda #1
        sta spd
@l:     lda ncol
        beq @d
        jsr spawn_dir
        inc ang
        inc spd
        dec ncol
        jmp @l
@d:     rts

burst_heli:
        jsr burst_ring
        rts

burst_bee:
        lda #8
        sta ncol
        lda #10
        sta life0
        jsr burst_round
        jsr burst_salute
        rts

burst_chute:
        ldx #0
@l:     lda chute_x,x
        cmp #$80
        beq @d
        sta tmp
        lda chute_y,x
        sta tmp2
        stx spd
        jsr spawn_symbol
        ldx spd
        inx
        jmp @l
@d:     rts

burst_symbol:
        ldx #0
@l:     lda heart_x,x
        cmp #$80
        beq @d
        sta tmp
        lda heart_y,x
        sta tmp2
        stx spd
        jsr spawn_symbol
        ldx spd
        inx
        jmp @l
@d:     rts

spawn_symbol:
        jsr alloc
        bcs @r
        jsr use_slot
        ldy py
        ; Symbol offsets are a few pixels. Double them so a heart or
        ; parachute reads at multicolor size.
        lda tmp
        asl
        sta tmp
        lda tmp2
        asl
        sta tmp2
        lda bx
        clc
        adc tmp
        sta (p_px),y
        lda by
        clc
        adc tmp2
        sta (p_py),y
        lda #0
        sta (p_pxf),y
        sta (p_pyf),y
        sta (p_vxf),y
        sta (p_vx),y
        sta (p_vyf),y
        lda #1
        sta (p_vy),y
        lda #28
        sta (p_life),y
        lda fw_color
        sta (p_col),y
        lda #F_SPARK
        sta (p_fl),y
@r:     rts

spawn_dir:
        jsr alloc
        bcs @r
        jsr use_slot
        ldx ang
        lda sintab,x
        sta tmp2
        lda spd
        jsr scale_dir
        ldy py
        sta (p_vx),y
        lda tmp
        sta (p_vxf),y
        ldx ang
        lda costab,x
        sta tmp2
        lda spd
        jsr scale_dir
        ldy py
        sta (p_vy),y
        lda tmp
        sta (p_vyf),y
        sta (p_pxf),y
        sta (p_pyf),y
        lda bx
        sta (p_px),y
        lda by
        sta (p_py),y
        lda life0
        sta (p_life),y
        lda fw_color
        sta (p_col),y
        lda #F_SPARK
        sta (p_fl),y
@r:     rts

; tmp2 = signed dir, A = speed. Returns the signed integer part of
; (dir*speed)/32 in A, and the 8-bit fraction in tmp.
scale_dir:
        sta spd
        lda tmp2
        sta angkeep
        bpl :+
        eor #$FF
        clc
        adc #1
:       sta tmp2
        lda #0
        sta prod_lo
        sta prod_hi
        ldx spd
        beq @split
@m:     lda prod_lo
        clc
        adc tmp2
        sta prod_lo
        lda prod_hi
        adc #0
        sta prod_hi
        dex
        bne @m
@split: ; integer = product / 32, fraction = remainder * 8
        lda prod_lo
        and #31
        asl
        asl
        asl
        sta frac
        lda prod_lo
        sta tmp
        lda prod_hi
        sta tmp2
        ldx #5
@sh:    lsr tmp2
        ror tmp
        dex
        bne @sh
        lda angkeep
        bpl @pos
        ; Negate the 16-bit fixed value so a leftward spark keeps its fraction.
        lda #0
        sec
        sbc frac
        sta tmp2
        lda #0
        sbc tmp
        pha
        lda tmp2
        sta tmp
        pla
        rts
@pos:   lda tmp
        pha
        lda frac
        sta tmp
        pla
        rts

fw_render:
        jsr bm_restore
        lda fw_active
        bne :+
        rts
:               lda #0
        sta idx
        sta idx+1
        jsr ram_fast
        bcs :+
        jmp @lp
:       lda fw_count
        sta step_n
        lda fw_count+1
        sta step_n+1
        lda #0
        sta page
@fpage: jsr page_needed
        bcs :+
        jmp @d
:
        jsr page_limit
        lda page
        jsr set_page
        ldy #0
@flp:   lda (p_life),y
        beq @fnx
        lda (p_px),y
        sta plot_x
        lda (p_py),y
        sta plot_y
        lda (p_fl),y
        cmp #F_ROCKET
        bne @fcol
        lda #1
        sta plot_col
        jmp @fdraw
@fcol:  lda (p_col),y
        sta plot_col
@fdraw: sty hold_y
        jsr bm_spark
        ldy hold_y
@fnx:   iny
        lda page_end
        beq @fwrap
        cpy page_end
        bne @flp
        jmp @fmore
@fwrap: cpy #0
        bne @flp
@fmore: inc page
        jmp @fpage
@lp:    lda idx+1
        cmp fw_count+1
        bcc @one
        bne @d
        lda idx
        cmp fw_count
        bcs @d
@one:   lda idx
        sta slot
        lda idx+1
        sta slot+1
        jsr use_slot
        ldy py
        lda (p_life),y
        beq @nx
        lda (p_px),y
        sta plot_x
        lda (p_py),y
        sta plot_y
        lda (p_fl),y
        cmp #F_ROCKET
        bne @col
        lda #1                  ; white rocket head
        sta plot_col
        jsr bm_spark
        jmp @nx
@col:   lda (p_col),y
        sta plot_col
        jsr bm_spark
@nx:    lda slot+1
        cmp ram_cap+1
        bcc @nr
        bne @st
        lda slot
        cmp ram_cap
        bcc @nr
@st:    jsr reu_stash
@nr:    inc idx
        bne @lp
        inc idx+1
        jmp @lp
@d:     rts

scale_density:
        lda elapsed
        cmp #3
        bcc @ok
        lda fw_density
        cmp #3
        bcc @fps
        dec fw_density
        jmp @fps
@ok:    lda elapsed
        cmp #2
        bcs @fps
        lda fw_density
        cmp #8
        bcs @fps
        inc fw_density
@fps:   lda hw_pal
        beq @ntsc
        lda #50
        jmp @div
@ntsc:  lda #60
@div:   ldx elapsed
        beq @one
        ; fps ~= rate / elapsed, elapsed is small
        sta tmp
        lda #0
        sta fw_fps
@s:     lda tmp
        sec
        sbc elapsed
        bcc @done
        sta tmp
        inc fw_fps
        jmp @s
@one:   sta fw_fps
@done:  rts

boom_on:
        lda #$0F
        sta $D418
        lda #0
        sta $D40F
        lda #$08
        sta $D413
        lda #$F8
        sta $D414
        lda #$81
        sta $D412
        lda #6
        sta boom
        rts

boom_off:
        lda boom
        beq @r
        dec boom
        bne @r
        lda #$80
        sta $D412
@r:     rts

fw_next_type:
        lda fw_type
        clc
        adc #1
        cmp #FW_TYPES
        bcc :+
        lda #0
:               sta fw_type
        jmp fw_apply_type

fw_prev_type:
        lda fw_type
        bne :+
        lda #FW_TYPES
:       sec
        sbc #1
        sta fw_type
        jmp fw_apply_type

; A = type, returns name pointer in A/Y.
fw_name:
        asl
        tax
        lda names,x
        pha
        lda names+1,x
        tay
        pla
        rts

        .segment "ZEROPAGE"
p_px:   .res 2
p_pxf:  .res 2
p_py:   .res 2
p_pyf:  .res 2
p_vx:   .res 2
p_vxf:  .res 2
p_vy:   .res 2
p_vyf:  .res 2
p_life: .res 2
p_col:  .res 2
p_fl:   .res 2
p_aim:  .res 2

        .rodata
F_SPARK  = 1
F_ROCKET = 2
F_TRAIL  = 3

T_ROMAN    = 13
T_FOUNTAIN = 14
T_JET      = 15
T_SPINNER  = 16
T_SERPENT  = 17
T_HELI     = 18

SH_ROUND  = 0
SH_RING   = 1
SH_STAR   = 2
SH_PALM   = 3
SH_WILLOW = 4
SH_SYMBOL = 5
SH_SALUTE = 6
SH_CRACKLE= 7

; FW_TYPES lives in uf.inc so other modules can compare against it.

; peony, chrys, willow, ring, star, palm, butterfly, oval, watermelon,
; blossom, spiral, crackle, salute, roman, fountain, jet, spinner, serpent,
; helicopter, rumblebee, heart, parachute
t_shape: .byte 0,0,4,1,2,3,0,0,0,0,1,7,6,0,0,0,0,0,1,7,5,5
; Base spark counts for a size-8 shell at full density, sized for 64 MHz.
; Size and late-frame density scale these. The pool itself has no fixed cap.
t_count: .byte 120,160,112,128,112,96,112,104,120,128,112,96,36,16,12,8,12,8,56,40,1,1
t_life:  .byte 40,48,56,42,42,50,40,40,42,42,44,32,14,36,34,28,28,30,42,28,48,48
t_grav:  .byte 1,1,2,1,1,1,1,1,1,1,1,1,0,1,1,1,1,1,1,1,1,1
t_color: .byte 7,2,7,3,1,8,4,10,5,14,7,1,1,7,8,15,10,13,7,2,2,1

names:  .word n0,n1,n2,n3,n4,n5,n6,n7,n8,n9,n10,n11,n12,n13,n14,n15,n16,n17,n18,n19,n20,n21
n0:  .byte "Peony",0
n1:  .byte "Chrysanthemum",0
n2:  .byte "Willow",0
n3:  .byte "Ring",0
n4:  .byte "Star",0
n5:  .byte "Palm",0
n6:  .byte "Butterfly",0
n7:  .byte "Oval",0
n8:  .byte "Watermelon",0
n9:  .byte "Blossom",0
n10: .byte "Spiral",0
n11: .byte "Crackle",0
n12: .byte "Salute",0
n13: .byte "Roman Candle",0
n14: .byte "Fountain",0
n15: .byte "Silver Jet",0
n16: .byte "Spinner",0
n17: .byte "Serpent",0
n18: .byte "Helicopter",0
n19: .byte "Rumblebee",0
n20: .byte "Heart",0
n21: .byte "Parachute",0

; signed direction, 32 steps, amplitude 32
sintab: .byte 0,6,12,18,23,27,30,32,32,30,27,23,18,12,6,0
        .byte 0,$FA,$F4,$EE,$E9,$E5,$E2,$E0,$E0,$E2,$E5,$E9,$EE,$F4,$FA,0
costab: .byte $E0,$E2,$E5,$E9,$EE,$F4,$FA,0,6,12,18,23,27,30,32,32
        .byte 30,27,23,18,12,6,0,$FA,$F4,$EE,$E9,$E5,$E2,$E0,$E0,$E2

starmod: .byte 4,2,1,2,4,2,1,2,4,2,1,2,4,2,1,2
         .byte 4,2,1,2,4,2,1,2,4,2,1,2,4,2,1,2

heart_x: .byte $FE,$FF,0,1,2, $FD,$FE,2,3, $FC,$FD,3,4, $FD,3, $FE,2, $FF,1, 0, $80
heart_y: .byte $FE,$FD,$FD,$FD,$FE, $FF,$FF,$FF,$FF, 0,0,0,0, 1,1, 2,2, 3,3, 4, 0

chute_x: .byte $FD,$FE,$FF,0,1,2,3, $FE,2, $FF,1, 0, $80
chute_y: .byte $FF,$FE,$FE,$FE,$FE,$FE,$FF, 0,0, 1,1, 3, 0
