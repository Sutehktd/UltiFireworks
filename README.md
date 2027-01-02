# UltiFireworks

A C64 Ultimate take on Activision's 1985 **The Complete Computer Fireworks Celebration Kit**. Script your own fireworks shows with music, banners, firework types and backdrops, then play them live or share them as greeting cards.

## Highlights

- **Joystick or 1351 mouse**, auto-detected in either port and usable together.
- **Fully menu driven**: pull-down menus and labeled controls, so every option is visible. No hidden key combos.
- **Easy choreography**: a beat-synced timeline editor with drag-and-drop bursts, live tap-in recording, volleys, finales and instant preview.
- **Real C64 keyboard** for all text (banners, file names). No on-screen keyboard.
- **11 scenes in v1**: the six original Activision scenes plus New York Harbor with the Statue of Liberty, Paris at night with the Eiffel Tower, Sydney Harbour, a snowy Christmas village, and a tropical beach.
- **No fixed caps**: limits come only from real hardware (CPU time per frame, RAM, REU, disk).
- **Requires a C64 Ultimate or Ultimate 64 with turbo enabled.** A stock 1 MHz C64 is not supported. An REU is used when present and is optional.
- **JiffyDOS compatible**, unlike the original.
- **Built-in songs first**; `.sid` import is planned for a later release.
- **Standalone greeting-card programs**: export a show as a self-running PRG. The recipient needs a C64 Ultimate or Ultimate 64 with turbo enabled.

## Status

Milestone 2, the firework engine, is in place on top of the UI shell. See [docs/MILESTONES.md](docs/MILESTONES.md) and the design spec in [docs/DESIGN.md](docs/DESIGN.md). Live play draws the stage in multicolor bitmap and launches the selected firework at the pointer. The release build refuses to run unless it measures at least 8 MHz.

Written in 100% 6502 machine language with ca65 and ld65.

## Build

Requires [cc65](https://cc65.github.io/) (`ca65` and `ld65`). `c1541` from VICE is optional and is used to write a `.d64`.

```sh
make
```

That produces the release build:

- `build/ultifireworks.prg` — loads at `$0801` with a BASIC stub (`RUN` or `SYS 2061`)
- `build/ultifireworks.d64` — the same program on a disk image, if `c1541` is installed

VICE cannot emulate Ultimate turbo. `make debug` builds `build/debug/ultifireworks.prg`, which skips the turbo check. That override is debug-only and is not in the release build.

```sh
make clean
```

Build outputs stay out of git.

## Run in VICE

VICE path, with a 16 MB REU and a 1351 mouse in port 1 plus a joystick in port 2. Use the debug build: the release build measures 1 MHz on VICE and stops on the turbo-required screen.

```sh
x64sc -default -reu -reusize 16384 \
  -controlport1device 3 -controlport2device 1 -joydev2 1 -mouse \
  -autostartprgmode 1 -autostart build/debug/ultifireworks.prg
```

Warp mode can speed up screenshots. Real frame rates have to be checked on a C64 Ultimate or Ultimate 64.

NTSC:

```sh
x64sc -default -model ntsc -reu -reusize 16384 \
  -controlport1device 3 -mouse \
  -autostartprgmode 1 -autostart build/debug/ultifireworks.prg
```

Swap the mouse and joystick by exchanging the two `controlport` device numbers.

## Controls

- Move the pointer with a 1351 mouse or a joystick in either port. Both can be connected at once.
- Fire or left click selects. Right mouse button or RUN/STOP cancels.
- `F` opens File. `F1` opens Help. Cursor keys move through an open menu. RETURN activates the highlighted item.
- Text fields use the physical keyboard. There is no on-screen keyboard.

## Credits

The original Complete Computer Fireworks Celebration Kit was programmed by John van Ryzin with music arranged by Stephen Gaboury, published by Activision in 1985. UltiFireworks is an independent, fan-made reimagining and contains no original Activision code or assets.
