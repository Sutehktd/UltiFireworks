; reu.s — REU presence, size, and one-byte DMA.
; Presence: $DF02/$DF03 read back. Size: aliasing across 256 banks of 64 KB.
; The tested byte at each bank's $FFFF is saved and restored.

        .export reu_detect, reu_banks, reu_present
        .export reu_save, reu_restore

        REU = $DF00

        .bss
reu_banks:   .res 2          ; 64 KB banks; 0 = none, 256 = 16 MB
reu_present: .res 1
probe:       .res 1
saved:       .res 256        ; original byte of each bank at $FFFF
banki:       .res 1

        .code

; Set up a 1-byte transfer of `probe` <-> bank X, offset $FFFF.
pb:     stx REU+6
        lda #<probe
        sta REU+2
        lda #>probe
        sta REU+3
        lda #$FF
        sta REU+4
        sta REU+5
        lda #1
        sta REU+7
        lda #0
        sta REU+8
        sta REU+10
        rts

stash1: jsr pb
        lda #$90
        sta REU+1
        rts

fetch1: jsr pb
        lda #$91
        sta REU+1
        rts

; reu_detect: C=0 if an REU answered. reu_banks set. Contents restored.
reu_detect:
        lda #0
        sta reu_banks
        sta reu_banks+1
        sta reu_present
        lda #$5A
        sta REU+2
        lda #$A5
        sta REU+3
        lda REU+2
        cmp #$5A
        bne @fail
        lda REU+3
        cmp #$A5
        bne @fail

        ; Save bank 0's test byte, round-trip $C3, restore.
        ldx #0
        jsr fetch1
        lda probe
        sta saved
        lda #$C3
        sta probe
        ldx #0
        jsr stash1
        lda #0
        sta probe
        ldx #0
        jsr fetch1
        lda probe
        cmp #$C3
        bne @restore0
        jmp @sized
@fail:  jmp @no
@sized:
        ; Size: write bank index to each bank, see what aliases into bank 0.
        ldx #0
@save:  stx banki
        jsr fetch1
        ldx banki
        lda probe
        sta saved,x
        inx
        bne @save

        ldx #0
@wr:    stx probe
        stx banki
        jsr stash1
        ldx banki
        inx
        bne @wr

        ldx #0
        jsr fetch1
        lda probe
        beq @full
        eor #$FF
        clc
        adc #1
        sta reu_banks
        jmp @rest
@full:  lda #1
        sta reu_banks+1
@rest:  ldx #0
@rb:    stx banki
        lda saved,x
        sta probe
        jsr stash1
        ldx banki
        inx
        bne @rb
        lda #1
        sta reu_present
        clc
        rts

@restore0:
        lda saved
        sta probe
        ldx #0
        jsr stash1
@no:    sec
        rts

; Placeholders kept so later milestones can stash without reshaping callers.
reu_save:
reu_restore:
        rts
