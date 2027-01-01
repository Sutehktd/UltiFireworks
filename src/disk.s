; disk.s — documented KERNAL calls only, always through iec_call so turbo
; drops to 1 MHz for the transfer and is restored afterwards.
; JiffyDOS replaces the KERNAL ROM but keeps this jump table.

        .include "uf.inc"
        .export iec_call, iec_target, disk_status
        .import turbo_save, turbo_slow, turbo_restore

        .bss
iec_target: .res 2
iec_a:      .res 1
iec_x:      .res 1
iec_y:      .res 1
iec_p:      .res 1
sprsav:     .res 1
st_byte:    .res 1

        .code

; Call the KERNAL routine whose address is in iec_target.
; A/X/Y in, A/X/Y and C out. KERNAL is mapped for the call.
iec_call:
        sta iec_a
        stx iec_x
        sty iec_y
        php
        pla
        sta iec_p

        sei
        lda $D015
        sta sprsav
        lda #0
        sta $D015

        jsr turbo_save
        jsr turbo_slow

        lda $01
        pha
        lda #$37                ; KERNAL + I/O for the jump table
        sta $01

        lda iec_p
        pha
        lda iec_a
        ldx iec_x
        ldy iec_y
        plp
        jsr @go

        php
        sta iec_a
        stx iec_x
        sty iec_y
        pla
        sta iec_p

        pla
        sta $01

        jsr turbo_restore
        lda sprsav
        sta $D015
        cli

        lda iec_p
        pha
        lda iec_a
        ldx iec_x
        ldy iec_y
        plp
        rts
@go:    jmp (iec_target)

; Read the drive status byte channel into A (first status digit pair as
; the raw first byte is enough to prove the path). C=1 on failure.
; Uses logical file 15, secondary 15, device in hw_bootdev.
disk_status:
        .import hw_bootdev
        lda #<OPEN
        sta iec_target
        lda #>OPEN
        sta iec_target+1
        lda #0
        jsr SETNAM_wrap
        lda #15
        ldx hw_bootdev
        ldy #15
        jsr setlfs_wrap
        jsr iec_call
        bcs @fail

        lda #15
        jsr chkin_wrap
        bcs @close
        lda #<CHRIN
        sta iec_target
        lda #>CHRIN
        sta iec_target+1
        jsr iec_call
        sta st_byte
        jsr clrchn_wrap
@close: lda #15
        jsr close_wrap
        lda st_byte
        clc
        rts
@fail:  sec
        rts

SETNAM_wrap:
        ; A = name length already 0
        ldx #0
        ldy #0
        lda #<SETNAM
        sta iec_target
        lda #>SETNAM
        sta iec_target+1
        lda #0
        jmp iec_call

setlfs_wrap:
        sta $F0                 ; not used; keep A/X/Y
        pha
        lda #<SETLFS
        sta iec_target
        lda #>SETLFS
        sta iec_target+1
        pla
        jmp iec_call

chkin_wrap:
        tax
        lda #<CHKIN
        sta iec_target
        lda #>CHKIN
        sta iec_target+1
        jmp iec_call

clrchn_wrap:
        lda #<CLRCHN
        sta iec_target
        lda #>CLRCHN
        sta iec_target+1
        jmp iec_call

close_wrap:
        pha
        lda #<CLOSE
        sta iec_target
        lda #>CLOSE
        sta iec_target+1
        pla
        jmp iec_call
