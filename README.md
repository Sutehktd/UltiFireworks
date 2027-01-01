# UltiFireworks

A C64 Ultimate take on Activision's 1985 **The Complete Computer Fireworks Celebration Kit**. Script your own fireworks shows with music, banners, firework types and backdrops, then play them live or share them as greeting cards.

## Highlights

- **Joystick or 1351 mouse**, auto-detected in either port and usable together.
- **Fully menu driven**: pull-down menus and labeled controls, so every option is visible. No hidden key combos.
- **Easy choreography**: a beat-synced timeline editor with drag-and-drop bursts, live tap-in recording, volleys, finales and instant preview.
- **Real C64 keyboard** for all text (banners, file names). No on-screen keyboard.
- **11 scenes in v1**: the six original Activision scenes plus New York Harbor with the Statue of Liberty, Paris at night with the Eiffel Tower, Sydney Harbour, a snowy Christmas village, and a tropical beach.
- **No fixed caps**: limits come only from real hardware (CPU time per frame, RAM, REU, disk).
- **Targets the C64 Ultimate / Ultimate 64 at 64 MHz with a REU**, plus a reduced mode for a stock 1 MHz C64. Both modes share the same show files.
- **JiffyDOS compatible**, unlike the original.
- **Built-in songs first**; `.sid` import is planned for a later release.
- **Standalone greeting-card programs**: export a show as a self-running PRG anyone can load and run.

## Status

Milestone 1, the UI shell, is in place. See [docs/MILESTONES.md](docs/MILESTONES.md) and the design spec in [docs/DESIGN.md](docs/DESIGN.md).

Written in 100% 6502 machine language with ca65 and ld65.

## Build

Requires [cc65](https://cc65.github.io/) (`ca65` and `ld65`). `c1541` from VICE is optional and is used to write a `.d64`.

```sh
make
```

That produces:

- `build/ultifireworks.prg` — loads at `$0801` with a BASIC stub (`RUN` or `SYS 2061`)
- `build/ultifireworks.d64` — the same program on a disk image, if `c1541` is installed

```sh
make clean
```

Build outputs stay out of git.

## Run in VICE

Stock path, with a 16 MB REU and a 1351 mouse in port 1 plus a joystick in port 2:

```sh
x64sc -default -reu -reusize 16384 \
  -controlport1device 3 -controlport2device 1 -joydev2 1 -mouse \
  -autostartprgmode 1 -autostart build/ultifireworks.prg
```

VICE cannot emulate C64 Ultimate turbo. On VICE the program measures 1 MHz, leaves the turbo registers alone, and stays in reduced mode. A stock machine with no REU starts on the home screen with no prompt. An REU without turbo shows a dismissible note that full mode needs Ultimate turbo.

NTSC:

```sh
x64sc -default -model ntsc -reu -reusize 16384 \
  -controlport1device 3 -mouse \
  -autostartprgmode 1 -autostart build/ultifireworks.prg
```

Swap the mouse and joystick by exchanging the two `controlport` device numbers.

## Controls

- Move the pointer with a 1351 mouse or a joystick in either port. Both can be connected at once.
- Fire or left click selects. Right mouse button or RUN/STOP cancels.
- `F` opens File. `F1` opens Help. Cursor keys move through an open menu. RETURN activates the highlighted item.
- Text fields use the physical keyboard. There is no on-screen keyboard.

## Credits

The original Complete Computer Fireworks Celebration Kit was programmed by John van Ryzin with music arranged by Stephen Gaboury, published by Activision in 1985. UltiFireworks is an independent, fan-made reimagining and contains no original Activision code or assets.
