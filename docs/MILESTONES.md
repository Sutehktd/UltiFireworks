# Milestones

## Milestone 1 — UI shell foundation (done)

Buildable ca65/ld65 project, BASIC stub at `$0801`, and a `.d64` when `c1541` is present.

- Startup detection of PAL/NTSC, measured CPU speed, reversible turbo-register probes, Ultimate command-interface ID, and REU presence/size. The program requires measured turbo of at least 8 MHz. Without it, the release build shows how to enable turbo on a C64 Ultimate or Ultimate 64 and does not continue. An REU is optional.
- 1351 mouse and joystick in either port, both usable together, driving one sprite pointer. Keyboard for menus, shortcuts, and text. No on-screen keyboard.
- Home screen and the spec menu bar: File, Edit, Add, Design, View, Play, Help. Unimplemented commands open a labeled stub dialog.
- Raster IRQ for the frame and pointer, CIA1 timer reserved as the music clock, placeholder starfield, and a test burst from Add > Firework, Play > Test Burst, or Play > Live Play.
- Disk calls, when used, go through documented KERNAL jump-table entries and drop to 1 MHz around the transfer.

VICE cannot emulate Ultimate turbo. `make debug` builds a clearly labeled debug-only program that skips the turbo check for VICE testing. That override is absent from the release build. Real frame rates are checked on Ultimate hardware.

## Milestone 2 — Firework engine

Replace the test burst with the real firework types: mortars, shells, trails, salutes, and ground pieces. Particle storage comes from free RAM, and from the REU when one is present. The pool is sized for a 64 MHz machine and has no fixed particle cap. Density falls when a frame runs late, and every firework type stays available.

## Milestone 3 — Timeline editor

A visible timeline and event list. Add, change, move, and delete fireworks, banners, scene changes, and markers. Undo and redo. Playback from the start or from the playhead.

## Milestone 4 — Scenes

The six original scene types and the five new scenes, with a scene picker. Decoded scenes can be cached in the REU when one is present, with small animations as frame time allows.

## Milestone 5 — Music

Built-in songs on the CIA music clock, started and stopped from the timeline. Explosion sounds stay separate from the music player. `.sid` import stays later, as the spec says.

## Milestone 6 — Save and load

Show files on devices 8–11, directory listing, save, save as, and delete with confirmation. JiffyDOS and the stock KERNAL. Prompt for the show disk when the program and the show are on different disks.

## Milestone 7 — Greeting-card export

File > Export Greeting Card writes a standalone PRG that plays the show without UltiFireworks. The recipient needs a C64 Ultimate or Ultimate 64 with turbo enabled. An REU is optional. The recipient loads and runs that program.
