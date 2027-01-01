# UltiFireworks — Design Specification

**Author:** Sutehk (Frank Glaush)  
**Status:** Draft for review, January 1, 2027  
**Platform:** Commodore 64 Ultimate / Ultimate 64, with a reduced mode for the stock Commodore 64; entirely in 6502 assembly

UltiFireworks is a new fireworks-show maker inspired by Activision's 1985 *The Complete Computer Fireworks Celebration Kit*. Users choose scenery and music, design fireworks, add personal messages, and arrange everything on a visual timeline or launch fireworks live. Code, artwork, and music will be new; the original program is credited as the inspiration.

## 1. The original program

Activision released the original in 1985. Its manual credits John Van Ryzin with design, Stephen Gaboury with original music and arrangements, Paul Promadhat with additional music programming, and Jim Charne as producer. [M p.15] [L64]

### Feature catalog

| Area | Original features | Source |
|---|---|---|
| Starting and controls | Loaded with `LOAD "*",8,1`; the manual says loading took about a minute using Activision's QuickDrive. A title show played first. The joystick button or CTRL switched between the **Show Screen** and **Design Screen**. A yellow hand pointer was moved with a joystick in port 1 or F1 (up), F3 (left), F5 (right), and F7 (down). | M pp.1–2 |
| Scenes | Six backgrounds: **castle, amusement park, park, ship, bridge, and city skyline**. One scene per show. Lotek64 describes a Ferris wheel and roller coaster in the amusement park and a US Navy ship; later descriptions call it a battleship. Each scene had a large foreground message board. | M pp.1, 11; LG; 8BB |
| Choreography | A numbered sequence of up to **254 frames**, where each frame was one action, such as playing music, showing text, launching a firework, or repeating earlier frames. Three frames were visible at once; gray triangles scrolled the list. Each row had **C** (change), **I** (insert), and **R** (remove). Repeated clicks on C cycled through symbols. | M pp.2–6, 14 |
| Large mortars | **Mortars 1 and 2** were the biggest and highest bursts, rising until the ground was out of view. **COLOR:** ten combinations. **SIZE**, **EMBER** (trail length), and **HEIGHT:** 0–127. **left/right position:** horizontal take-off position, 0 left, 64 center, 127 right. **SHELL:** eight shapes—round, butterfly, blossom, willow, star, oval, watermelon, and palm. | M pp.3–7 |
| Other mortars | **Mortar 3:** smaller explosions or festive displays drifting slowly downward. Types: rumblebee, crackle, helicopter, Roman candle, spinner; symbols: parachute, present, shamrock, pumpkin, wreath, heart, money bag, rose. **Mortar 4:** small high explosions with **SALUTES** set from 0 to 127. Mortars 1–4 could fire simultaneously. | M p.7 |
| Ground fireworks | Stationary **Ground Left** and **Ground Right**, with a **TIMER** duration of 0–127. **Ground Shots 1 and 2:** silver jet, serpent, small salute, and large salute. **Ground Shot 3:** the same fireworks and symbols as Mortar 3. | M p.7 |
| Editing values | Numeric values appeared in a value window, helping users match heights and durations or coordinate explosions with music. Diagonal-up joystick movement changed values faster. | M pp.3–6, 14 |
| Timing and repetition | **FUSE L** delayed by 4/60-second increments; **FUSE S** by 1/60-second increments; combined fuses added together. **WAIT** waited for the current action to finish. **STOP** ended the show. **INSTANT REPLAY** repeated a specified range of earlier frames a chosen number of times. | M pp.4, 8–9 |
| Built-in music | Twenty songs in five groups of four (listed below). Songs loaded one group at a time, so one show could use up to four different built-in songs and change songs at any point. Music events also switched explosion sounds on or off. Lotek64 additionally describes a "Stop Music" choice. | M pp.1, 8, 11–12; CSDb; LG |
| Music Studio import | **STUDIO** listed songs on a Music Studio disk. The user inserted that disk, selected a song, and reinserted the Fireworks disk. One Music Studio song per show. The manual warns that tempos 2, 3, and 4 played slightly faster, the last 30 notes of the longest songs might not play, and explosion sounds were disabled for these songs. | M pp.8, 12 |
| Messages | Up to **28 characters** per text frame; longer messages used several frames. **TIMER** (0–127) set duration, with values under 5 too fast to read. **SCROLL:** 0 for stationary text, 1–127 for right-to-left scrolling. Text entry required the physical keyboard. | M pp.6, 8; LG |
| Playback | **PLAY** played from the beginning. **FROM>** played from the top frame currently shown. **NEXT** reported where playback last stopped. The introduction says shows could repeat indefinitely. | M pp.2, 9, 14 |
| Templates | The introduction advertises **nine greetings**; a later section describes a library of predesigned shows. Users could load these from the program disk and change names, music, and scenery, for birthdays, congratulations, Mother's Day, Father's Day, and other occasions. Lotek64 mentions HOLIDAYS and Invite examples. | M pp.1, 13; LG |
| Disk operations | **SAVE** stored a show under a six-character name on a separate initialized disk; saving to the program disk was prohibited. **LOAD** showed a directory of shows. **DELETE** permanently erased a file after the user typed its exact name. **CLEAR** erased the show in memory after confirmation. **INIT** initialized a disk after warning that it would clear the disk. **LIST** printed all frames and values to a Commodore 1526, MPS801, or compatible printer. | M pp.3, 9–12 |
| Standalone greeting cards | **CREATE** made a disk that played the show without the Fireworks program. The user initialized a disk, tested the show, and entered their name; creation could take several minutes. The package included a blank disk and mailer. The manual also suggested recording the greeting on a VCR. Lotek64 says the creator's name appeared at the start. | M pp.11–14; LG |
| Canceling | Moving the joystick while a selected option flashed, before the second confirming press, canceled actions such as Save, Delete, or Scene. | M p.15 |

**Built-in songs** [M pp.11–12]:

1. Star Spangled (Banner); Stars & Stripes (Forever); 1812 Overture; Happy Birthday
2. God Save The King; Merry Christmas; Washington Post March; Sabre Dance
3. Marine Hymn; Pomp & Circumstance; Anchors Aweigh; Hail To The Chief
4. Dragon Fire; U.S. Air Force; Battle Hymn (of the Republic); Caissons Go Rolling Along
5. William Tell Overture; Sky High; Hanabi; The Blue Danube

**JiffyDOS:** Sutehk's 8-Bit Boyz listing says the original does not work with JiffyDOS or similar fastloaders/custom kernels. The cause was not investigated. [8BB]

### Uncertainties

- The manual advertises 25 types of fireworks but does not give a single list identifying all 25. Its introduction mentions seven special holiday symbols; page 7 lists eight. [M pp.1, 7]
- The 8-Bit Boyz listing mentions sliders for "size, color, speed, and more." The manual documents color, size, trail, height, position, and duration; its only explicit speed control is message scrolling. A separate firework-speed control is unverified. [M pp.6–8; 8BB]
- Later sources say the joystick could launch or control fireworks. [LD; 8BB; YT] The manual describes the joystick only as the editor pointer, and says pressing its button during a show returns to the Design Screen. A separate original live-launch mode is **unverified**. UltiFireworks will provide one.
- C64-Wiki could not be accessed, and Lemon64 returned 403 errors. Lemon64 is cited only from search-result excerpts.

### Why the original was difficult

- Changing an event required repeatedly cycling through small symbols. There was no gallery showing all available fireworks and actions. [M pp.3–5]
- Editing commands were abbreviated to single letters. Lotek64 describes a joystick pointer that jumped erratically through menus, functions hidden behind meaningless letters, and only occasional help text. [LG]
- Many actions required two confirming presses, and moving the joystick between them canceled the action. [M pp.3, 5, 15]
- Only three events were visible. Synchronizing music meant calculating fuse delays, and repeats used frame numbers. [M pp.4–9]
- Music was limited to one loaded group, and importing or saving involved disk swaps, disk initialization, and short names. [M pp.8–13]
- The camera panned between sky and ground. Lotek64 says frequent panning was slow and recommended grouping similar events. Messages were tied to a large fixed signboard. [LG]
- Some users nevertheless enjoyed it: a Lemon64 commenter recalled it fondly, and a forum user remembered it as self-explanatory. [L64; L64F]

## 2. Goals from Sutehk

1. **Control by joystick and Commodore 1351 mouse**, in either control port and usable at the same time. Both drive all menus and editing. Text is typed on the physical C64 keyboard.
2. **Fully menu driven.**
3. **Easy choreography.**
4. **Every option visible and discoverable**, addressing the original program being cantankerous and hiding what it could do.

5. **Confirmed v1 decisions:** full support for the C64 Ultimate and a reduced stock C64 mode ship together in v1; music is built-in only in v1, with .sid import later; standalone greeting-card programs ship in v1; v1 includes all six original scene types and five selected new scenes, for 11 scenes in total.

A new user should be able to create, preview, and save a short show with music, fireworks, and a greeting without a manual.

## 3. Hardware

v1 includes both the full C64 Ultimate mode and a reduced mode for a stock 1 MHz C64 with 64 KB RAM. A single program detects the hardware and selects the mode at startup.

| Configuration | v1 behavior |
|---|---|
| C64 Ultimate, 64 MHz, 16 MB REU, JiffyDOS | Full mode; all features and highest particle budget |
| Older Ultimate 64 with turbo and at least 512 KB REU | Full mode at the highest available speed, such as 48 MHz on the original U64; smaller caches and fewer particles if needed [T] |
| Stock 1 MHz C64, no REU | Reduced mode, including editing, playback, live play, saving, and greeting-card export |
| Turbo without a usable REU, or REU at 1 MHz | Reduced rendering, with storage determined by available RAM and REU. An REU at 1 MHz, such as with an Ultimate II-class cartridge, may cache assets and overlays to reduce disk loading. Turbo without an REU can support more particles as frame time allows, while show data remains limited by main RAM |
| REU smaller than 512 KB | Insufficient for full mode; may be used as a small cache in reduced mode |

Full mode requires both measured turbo of at least 8 MHz and at least 512 KB of REU.

- Write **100% 6502 machine language**, using legal 6510 instructions and ca65, as UltiNode does. Reuse UltiNode's tested input, turbo, REU, and storage routines where practical.
- **JiffyDOS must remain enabled.** Use documented KERNAL jump-table calls, never addresses internal to a particular ROM. Preserve KERNAL work areas during disk calls. Drop to 1 MHz for IEC transfers and restore turbo afterward. Do not distribute JiffyDOS ROMs. Test with both JiffyDOS and the stock KERNAL.
- Detect PAL/NTSC; use elapsed time so shows run at the same speed on both.

### Startup detection

The editor and exported greeting cards use the same detection routine.

1. **Video:** measure raster lines to distinguish PAL and NTSC, and select the corresponding CIA timing.
2. **Initial speed:** run a short fixed loop against a CIA timer with interrupts disabled to measure current CPU speed. This detects manual turbo as well, where software cannot change the speed.
3. **Turbo registers:** read $D030 and $D031 without changing them first. The Ultimate command interface, if enabled, confirms an Ultimate-family machine; use UltiNode's detection in that case. If the command interface is disabled, identify writable turbo registers with a reversible readback test and restore the original values immediately. These VIC addresses are unused on a stock C64, so do not treat an arbitrary reading as proof of turbo. [T]
   - **U64 Turbo Registers:** $D030 reads $FF and $D031 is writable. Request index 15, the highest speed.
   - **Turbo Enable Bit:** $D030 is writable. Enable the speed selected in the Ultimate menu.
   - **No writable registers:** leave the current speed unchanged.
   - Measure CPU speed again after any change. Use measured speed, rather than the requested register value, to select the mode.
4. **REU:** write and read back distinct values in the REU address registers at $DF02–$DF03, then perform a one-byte DMA round trip. Determine size by checking aliasing across the 256 possible 64 KB banks, as UltiNode does. Save and restore tested REU data to preserve existing contents during detection. These registers do not overlap the Ultimate command interface at $DF1B–$DF1F.
5. **Disk and input:** record the boot device and begin polling both control ports.
6. **Select mode:** choose full or reduced mode and initialize the corresponding memory map. Show the detected mode briefly on the home screen. Settings > Hardware displays details, **Detect Again**, and **Preview Stock Mode** for checking a show on the Ultimate.
7. If only one of turbo or a sufficient REU is detected, continue in reduced mode and show a dismissible message explaining how to enable the missing Ultimate feature. A stock C64 starts directly in reduced mode without a settings prompt.

### Full and reduced modes

Sutehk's direction is to **allow as much as the hardware can support in both modes**. There are no separate product limits on events, particles, banners, custom fireworks, scenes, tracks, or undo history. These objects share dynamically allocated memory. The figures below are minimum guarantees or estimates to verify in the engine prototype, not fixed caps.

| Feature | Full mode: C64 Ultimate, 64 MHz, 16 MB REU | Reduced mode: stock C64 |
|---|---|---|
| Editing and live play | All menus, timeline, event list, designers, templates, live play, recording, save/load, greeting export | Same menus and workflows; capacity depends on free RAM |
| Particles | Estimated **600–1,000 simultaneous particles**, scaling with free main RAM and frame time | **At least 64**; more whenever memory and CPU time allow, potentially around 100–150 with short trails |
| Animation | Double-buffered, target 50/60 frames per second | Single-buffered, target 12–25 frames per second |
| Firework effects | Full trails, secondary bursts, strobes, custom shapes | Same firework types and custom shapes; trail length and density adapt to available time |
| Scenes | All 11 built-in scenes cached decoded in REU on the 16 MB target, plus animations and as many imports as memory allows | At least one decoded scene and, when memory permits, preloaded upcoming scenes. Any number of scene changes; load uncached scenes from disk |
| Scene animation and transitions | Window lights, moving rides, reflections; cuts and fades | Static backgrounds by default; allow small background animations if frame time remains |
| Picture import | Limited only by REU and storage | As many as RAM allows; additional imported pictures can remain on disk and load when needed |
| Events | About **750,000** if 15 MB were devoted entirely to 20-byte events; fewer as assets and undo history share that memory | **At least 256**, typically several hundred to about 1,000 depending on other data; absolute ceiling below 1,700 because the 32 KB dynamic pool must also hold working data |
| Banners and custom fireworks | Limited only by REU and storage | Limited only by free RAM; banners and custom definitions share the pool with events |
| Music | Cache all built-in songs and use remaining REU for other data | Current song and, when memory permits, next song. Song sizes are limited by available RAM |
| Undo/redo | Entire editing history until REU needs space | **At least 10 ordinary edit actions**, with additional history stored in free RAM |
| Generators and recording | Continue while memory and storage for the resulting show are available | Continue while memory is available; allocate undo information together with each edit |
| Recovery | Recovery snapshot in REU when space permits; optional disk autosave | Optional disk autosave, off by default; always prompt about unsaved changes |
| Preview | Scrub, step, loop | Play from start or playhead, pause, loop, and seek; seeking reloads assets as needed |

### How dynamic limits are derived

- **Ultimate CPU:** at 64 MHz, a 60 Hz frame provides roughly 1.07 million CPU cycles and a 50 Hz frame about 1.28 million, before VIC contention. If about 700,000 cycles remain for particles and each particle costs roughly 200–350 cycles to restore, update, and draw, the CPU could handle around 2,000–3,500 particles. Main RAM is therefore expected to be the tighter constraint. Older or slower turbo machines reduce particle density automatically.
- **Ultimate main RAM:** the dynamic pool is 22 KB, plus unused portions of overlays. Music, lookup tables, staging buffers, and event windows share this pool, leaving roughly 12–15 KB for particles and dirty lists. A particle uses about 12 bytes; dirty-address lists for two buffers add about 4 bytes for a single pixel or 8 bytes with a short trail. That gives approximately 600–1,000 particles. Particles stay in main RAM because repeatedly moving them to and from the REU adds transfer overhead; the prototype may allow REU overflow if measurements show it is beneficial.
- **Ultimate REU:** reserve only the space actually used by built-in assets, overlays, and music, estimated at under 1 MB for the initial library. The remaining space, roughly 15 MB, is shared by events, custom assets, undo history, and caches. At 20 bytes per event, 15 MB holds 786,432 events, so **about 750,000** is a reasonable planning maximum for an event-only show. A decoded scene uses 18,000 bytes, so the same space could instead hold roughly 870 scenes. These figures cannot all be reached simultaneously.
- **Stock memory:** 32 KB is pooled dynamically. Reserve capacity for 64 particles and their dirty lists, at least 10 ordinary undo actions, and 256 events, plus the active music and current scene mask. Beyond those guarantees, events, banners, custom fireworks, particles, undo history, imported pictures, and preload caches compete for free memory. Preload caches can be discarded to make room for show data.
- **Saving:** the actual show size is also constrained by free disk or USB/SD space and the space needed for a safe backup save. Check this before saving.
- **Particle scaling:** measure time used by each rendered frame. Shorten trails and reduce the number of particles emitted by new bursts when frames run late; allow more particles again when there is spare time. If more bursts are requested than can be drawn, preserve every cue's timing and sound and represent crowded bursts with fewer visible particles. On stock, retain the 64-particle capacity as the minimum target and benchmark it in the engine prototype.
- **Music timing:** music and cue timing always take priority over visual detail.
- **Memory exhaustion:** first evict reloadable caches and optional recovery snapshots. Then discard the oldest undo history beyond the reserved minimum. If an edit still cannot fit, leave the show unchanged and explain how much memory is needed. Compact fragmented heap pages when necessary.

- Stock mode loads editor overlays from the program disk, with a short loading message when switching between major editors.
- Before stock playback, load the first scene and song and preload the next different scene and song. Cache as many upcoming assets as free memory allows. When a later asset must be read from disk, pause behind a loading message, then resume the music at the same musical position. The editor marks changes that will require disk loading.
- If the program and show are on separate disks and only one drive is attached, prompt for the needed disk by name. Keep the current show in RAM during disk swaps.
- Design built-in songs to be compact, with about 3 KB as a planning estimate rather than a fixed limit. Make sure every built-in song can play on stock alongside the guaranteed minimum show capacity.
- The VIC-II still imposes 16 colors, multicolor cell limits, and eight hardware sprites in either mode.

## 4. Interface

### Input rules

- **Either device works in either port.** The program continuously checks both control ports and detects a 1351 mouse or joystick without setup, including devices connected or moved while the program is running. Both devices can be used at the same time.
- Both devices drive one shared pointer during editing. The first device to begin a drag or pick-up owns that gesture until it is dropped or canceled; the other device's input is ignored until then. In live play, both devices can launch fireworks, and two-player mode gives each port its own crosshair.
- Settings > Controls shows the detected device for each port and offers **Detect Again**, sensitivity settings, and a manual override per port. Both ports default to **Auto**.
- The mouse moves freely; the joystick snaps between controls and has a free-pointer option for fine positioning.
- **Mouse:** left-click selects, drag moves items, right-click cancels or opens contextual actions.
- **Joystick:** fire selects. To drag, fire to pick up, move, and fire again to drop. The mouse also supports this click-to-pick and click-to-place method.
- Every dialog has visible confirmation and **Cancel** buttons; every subscreen has **Back**. A one-button joystick must never get trapped.
- **All text entry uses the physical C64 keyboard.** This includes banners, firework and preset names, markers, recipient and sender names, and file names. There is no on-screen keyboard. Select a text field with the mouse or joystick, type, and press RETURN to accept or RUN/STOP to cancel. The help line shows these keys while a field is active.
- Numeric settings remain editable with mouse/joystick sliders and **−** and **+** buttons; exact numbers may also be typed on the physical keyboard. Save dialogs suggest a default file name, and banner templates remain available.
- Keyboard shortcuts are optional and appear beside their menu commands.

### Discoverability

- Label every control with text; icons only supplement labels.
- A bottom help line explains the item under the pointer. **Help > Explain This Screen** labels all areas of the current screen.
- Galleries show all choices, with page numbers and visible previous/next buttons.
- Unavailable commands stay visible but disabled, with an explanation in the help line.
- Sliders show readable values and have **−** and **+** buttons.
- All edits support Undo and Redo. Destructive disk actions require confirmation, with Cancel as the default.

### Home screen and menus

```text
UltiFireworks                     [Help]
----------------------------------------
          *              .    *
             ULTIFIREWORKS

   [ New Show ]       [ Open Show ]
   [ Templates ]      [ Live Play ]
   [ Recent Shows ]   [ Settings ]

----------------------------------------
New Show starts with a scene and music.
```

**New Show** opens a short wizard: scene, music, greeting. Each step can be skipped or revisited, and ends in the timeline. Include Birthday, New Year, Fourth of July, Christmas, Wedding, Congratulations, and Graduation templates.

The same menu bar appears on every editing screen:

```text
File Edit Add Design View Play Help
```

| Menu | Commands |
|---|---|
| File | New Show, New from Template, Open, Open Recent, Save, Save As, Export Greeting Card, Delete Show, Settings, Exit |
| Edit | Undo, Redo, Cut, Copy, Paste, Duplicate, Delete, Select Range |
| Add | Firework, Banner, Music, Stop Music, Scene Change, Marker, Volley, Finale |
| Design | Timeline, Fireworks, Scenes, Banners, Music |
| View | Timeline, Event List, Zoom In, Zoom Out, Snap, Check Stock Compatibility, Settings |
| Play | From Start, From Here, Loop Section, Live Play, Record Live Show |
| Help | Explain This Screen, Controls, First-Time Tour, About |

When a pull-down menu opens, the screen temporarily switches to crisp text mode and restores the previous view when the menu closes.

### Choreography editor

```text
File Edit Add Design View Play Help
----------------------------------------
       *                  .
    *     *       HAPPY BIRTHDAY
       *              .
     __  ______   _____    ____
____|  |_|     |_|     |__|    |___
----------------------------------------
[Play] [Here] [Stop] [Loop]   00:12
    Bar 1     2       3       4
Music  [======= Happy Birthday ========]
Air 1  ..[Willow]....[Star]......[Palm]
Air 2  ......[Round].....[Heart].......
Ground [Fountain]........[Fountain]....
Banner ....[Happy Birthday, Sam].......
Scene  [City skyline...................]
----------------------------------------
[<] Fireworks  Banners  Music  [-] [+]
[Willow] [Star] [Heart] [Add...]
Click a firework, then place it.
```

The mockup is expanded to show the tracks. The actual 25-row screen allocates one row to menus, about ten to the stage, one to transport, ten to a scrollable timeline, and three to the palette and help.

- **Tracks:** start with Music, three aerial firework tracks, Ground, Banner, Scene, and Markers. Users can add tracks while memory remains. Air and ground effects share a fixed view without automatic camera panning.
- **Placement:** drag from the palette to a track, or click an item and then click its destination. Dropping onto the stage sets the burst position at the current playhead. The stage marks the selected event's position.
- **Editing:** drag events to move them and drag their ends to change duration. The inspector also offers exact numeric values, nudging, Preview, Duplicate, and Delete.
- **Synchronization:** snap to bars, beats, half-beats, quarter-beats, markers, or turn snapping off. A timeline cue normally marks the **burst**; the rocket launches early enough to arrive on that beat. The inspector can change the cue to launch time.
- **Event List:** an alternative view of the same events, with plain descriptions such as `00:12.0 Willow Red Center`.
- **Preview:** play from the beginning or playhead, pause, scrub, step by beat, and loop a selected range.
- **Tap entry:** play the music and press a visible **Tap** button to add the selected firework or a marker at that moment.
- **Generators:** volleys (left to right, right to left, center outward, mirrored), repeat every N beats, random show with density and seed, and a finale. Generated events remain individually editable and undo as one action.
- Show length defaults to the music length. Options include a fixed duration, looping, and stopping at the end.
- The timeline shows the event count and available memory rather than a fixed event limit. Warn if a finale exceeds the current rendering budget.
- On the Ultimate, **View > Check Stock Compatibility** lists anything that would be simplified or exceeded on a stock C64 and previews stock quality without changing the show.

### Firework designer

```text
File Edit Add Design View Play Help
----------------------------------------
 [Preset: Golden Willow v] [New]
          .   .
       .   . .   .      [Preview]
     .    .   .    .
          .   .
----------------------------------------
 [Main] [Motion] [Trail] [Sound] [More]

 Shape:   [Willow                   v]
 Launch:  [Aerial] [Ground]
 Color 1: [Yellow v]   Color 2:[Red v]
 Size:    [-] ========---- [+]   8/12
 Speed:   [-] =====------- [+]   5/12
----------------------------------------
 [Use in Show] [Save Preset] [Back]
Choose a preset or change any value.
```

- Gallery: peony, chrysanthemum, ring, willow, star, palm, butterfly, spiral, crackle, Roman candle, fountain, silver jet, ground spinner, salute, and drifting festive symbols. A small pattern editor creates custom bursts or short words made of sparks.
- **Main:** name, shape, aerial/ground, colors, size, speed.
- **Motion:** launch and burst positions, rise speed, spread, gravity, wind, duration.
- **Trail:** rocket trail, ember length, flicker, strobe, color changes.
- **Sound:** launch, whistle, boom, crackle, none, volume.
- **More:** density, repeated salutes and spacing, secondary bursts, variation, Reset to Default.
- Preview updates after changes. Save presets to a personal library. When editing a preset already used in a show, ask whether to update all linked events or make a separate copy.

### Scene picker

```text
File Edit Add Design View Play Help
----------------------------------------
 Choose a scene        Page 1/2 [<>]
 +----------------+ +------------------+
 |      City      | |      Bridge      |
 +----------------+ +------------------+
 +----------------+ +------------------+
 |   Battleship   | |      Castle      |
 +----------------+ +------------------+
 +----------------+ +------------------+
 | Amusement Park | |       Park       |
 +----------------+ +------------------+
 Sky: [Midnight v] Animation: [On v]
 [Use for Show] [Add at Playhead]
 [Import Picture] [Back]
Select a thumbnail to preview it.
```

- **v1 includes 11 scenes:** original artwork recreating the six original scene types—city skyline, bridge, battleship, castle, amusement park, and park—plus the five new scenes Sutehk selected below. The picker shows two pages: page 1 contains the six classic scenes, and page 2 contains the five new scenes.

1. **New York Harbor:** Statue of Liberty with the Manhattan skyline behind it, for the Fourth of July and national celebrations.
2. **Paris at Night:** the Eiffel Tower above rooftops and the Seine, for weddings, anniversaries, and romantic greetings.
3. **Sydney Harbour:** the Opera House and Harbour Bridge, for New Year's Eve countdowns.
4. **Snowy Christmas Village:** snow-covered houses, a church steeple, and a decorated tree, for Christmas and winter holidays.
5. **Tropical Beach:** palm trees, small boats, and a pier, for summer parties, retirements, and beach weddings.

**Possible later scenes:** Birthday Backyard, University Courtyard, and Mountain Lake.

The following options apply to any selected scene:
- Sky choices: midnight, moonlit, starry, dusk. Generate sky variants from the same base scene by changing colors and small details when loading; do not store four full copies. Optional animations: window lights, Ferris wheel, reflections.
- Allow scene changes within a show, using a cut or fade through black. Preload upcoming scenes.
- Import Koala Painter multicolor pictures, preview the conversion, and edit a foreground mask so fireworks pass behind buildings.

### Banner editor

```text
File Edit Add Design View Play Help
----------------------------------------
 +------------------------------------+
 |       Happy Birthday, Sam!         |
 +------------------------------------+
 Text: [Happy Birthday, Sam!          ]
 Template: [Birthday               v]
 Font:     [Large v]  Color: [Yellow v]
 Style:    [Stationary            v]
 Position: [Center v] Panel: [On v]
 Enter:    [Fade v]   Exit:  [Fade v]
 Start: [Bar 2 v] Length: [4 beats v]
----------------------------------------
 [Preview] [Apply] [Cancel]
Select the text field and type.
```

- Banner length is limited only by available memory. Static banners can use multiple lines; long messages can scroll. Warn if a static banner does not fit on the screen.
- Stationary, scroll left, scroll right, typewriter, and sparkle styles. Small, large, and outlined fonts; optional backing panel for readability.
- Drag banners on the stage to position them. Greeting templates provide editable phrases and recipient/sender names.

### Music picker

```text
File Edit Add Design View Play Help
----------------------------------------
 Built-in songs          [No Music]
 > Star-Spangled Banner
   Happy Birthday
   Auld Lang Syne
   We Wish You a Merry Christmas
   William Tell Overture
 [< Previous]       1-5 of 20 [Next >]
----------------------------------------
 [Listen] [Stop] Subtune: [-] 1 [+]
 Tempo: [120 BPM] Meter: [4/4]
 [Tap Tempo] End: [Stop] [Loop]
 Effects: [On v] [Volume...]
----------------------------------------
 [Use for Show] [Add at Playhead][Back]
Listen previews the selected song.
```

- About 20 built-in arrangements of public-domain melodies and original tunes. Built-in music includes beat grids and section markers. Any built-in songs can be combined in one show.
- Place multiple clips on the music track. Starting a new clip stops or fades the previous one.
- **v1 music is built-in only.** Direct .sid import is deferred to a later release, and the v1 picker has no import option.
- A future release may add browsing for single-SID PSID files, with user-set or tapped tempo, or convert SID files into a compressed register stream. The show file format reserves room for this data now (see Section 6). Music Studio import is not planned for v1.
- Volume settings cover music and effects. Settings also includes **Reduced Flashing**.

### Saving, loading, and greetings

- File browser supports devices 8–11 and, when enabled, Ultimate USB/SD storage through the command interface. Show file types, sizes, and free space.
- C64 filenames allow 16 characters: use up to 12 for the name plus `.UFW`, and store a longer title inside the file.
- Show an unsaved-changes indicator. Before New, Open, or Exit, offer Save, Discard, and Cancel.
- Save into alternating generations, verify the new copy, and retain the previous copy as backup. Do not use Commodore DOS replace-save. After an interrupted save, open the latest valid generation.
- In full mode, keep recovery snapshots in REU. Offer optional disk autosave in either mode; REU data does not survive power loss.
- The main release is a D81 like UltiNode (about 800 KB). Also provide a two-disk D64 set containing the same program and assets for stock C64 users with a 1541 (about 165 KB per disk). Both modes use the same show file format.

**Distribution storage budget** (estimates to verify with finished artwork):

| Assets | Estimated compressed size | D81 placement | D64 placement |
|---|---|---|---|
| Program, editor overlays, greeting player, templates | Up to 64 KB | Main disk | Disk 1 |
| 20 built-in songs, up to 3 KB each | Up to 60 KB | Main disk | Disk 1 |
| 11 built-in scenes, up to 8 KB each | Up to 88 KB | Main disk | Disk 2 |
| Optional animation data for 11 scenes, up to 2 KB each, and small picker thumbnails | Up to 28 KB | Main disk | Disk 2; stock mode can skip animation data |

These are distribution estimates for the included library, not limits on user shows. The estimates total about **240 KB**, leaving most of the D81 free. Each D64 holds about 124 KB and 116 KB respectively under these estimates; if the finished assets exceed either disk's capacity, add another D64 rather than removing scenes. Keep user shows on a separate data disk.

A show's event data uses 20 bytes per event: 256 events use 5,120 bytes, and 10,000 events use 200,000 bytes, before metadata and embedded assets. If a show exceeds the space on one disk, offer another storage device or save a multipart show across several disks. Include the space required for the previous backup when checking free space.
- **File > Export Greeting Card** creates a standalone program in v1, as described below. Saving a normal show with embedded custom assets still provides an editable file for sharing.
- Disk errors name the problem and offer Retry and Cancel, for example: "Drive 8 is full. Need 42 more blocks."

### Standalone greeting-card export (v1)

Both full and reduced modes can export greeting cards. The recipient does not need UltiFireworks, an REU, or turbo.

**Export flow**

1. Choose **File > Export Greeting Card**. Offer to save the editable show first and to preview it.
2. Enter the recipient, sender, and optional opening dedication on the physical keyboard. Choose a file name, defaulting to one derived from the show title.
3. Choose whether the opening greeting waits for a button or starts automatically. At the end, either show **Replay** and **Exit** or loop until the recipient stops the show.
4. Choose the destination device and disk. Exporting never initializes or erases a disk automatically, and asks before overwriting an existing file.
5. Check compatibility with both hardware modes and calculate the compressed size. Report missing assets, insufficient disk space, and stock-mode simplifications. If the show does not fit in available stock memory, offer **Export a Stock-Compatible Copy**, listing the changes, or cancel. Leave the original editable show unchanged.
6. Write the files, verify their checksums, and display loading instructions. Offer **Test Export** without losing unsaved work.

**Exported contents**

- The preferred result is **one PRG file**, starting at $0801 with a BASIC stub. The recipient types `LOAD "SAMCARD",8,1` and `RUN`, or uses the equivalent JiffyDOS shortcut.
- The PRG contains a startup loader and decompressor, hardware detection, PAL/NTSC timing, playback renderer, input handling, music and sound-effect player, and opening and ending screens.
- It embeds the complete playback data: compiled timeline events and random seeds, banners, firework definitions, recipient and sender information, and compressed copies of **only the scenes and built-in songs used by the show**. It excludes the editor, templates, and unused assets.
- Deduplicate and compress assets. The exporter calculates whether the packed file, player, and working memory fit before writing.
- If a show is too large for one PRG but otherwise compatible, export a **standalone package**: a main PRG plus companion data files with related names. Tell the user to copy all files together. The main program loads companions from the same device without requiring UltiFireworks. If one is missing, name it and offer Retry.
- The card is playback-only. Later changes are made to the separate editable show.

**Running on the recipient's machine**

- The same exported card runs on a C64 Ultimate and a stock C64. It performs the startup detection in Section 3.
- On an Ultimate, load all assets into the REU before playing, then use turbo, double buffering, full particle counts, and animated scene details.
- On a stock C64, use reduced rendering and hold the current and next scene and song. The exporter uses a single PRG only if its data can be unpacked safely within stock RAM; otherwise it creates a multi-file package. Stock mode pauses music at marked changes when another companion file must be loaded.
- Show the opening greeting with recipient and sender, then play. The recipient can pause or stop with a mouse or joystick in either port, or with RUN/STOP. Moving the pointer reveals a small **Pause / Stop** control; the opening screen explains this.
- **Replay** and **Exit** at the end work with both devices. Exit restores the machine state and returns to BASIC.
- Greeting cards use the same JiffyDOS-compatible disk routines as the editor.

### Live play

```text
 [Willow v] [Record] [Menu]
----------------------------------------
                    +
          .
       .  *  .
          .
     ____  _______   _____   ____
____|    |_|      |_|     |_|    |___
```

- Start a free live session with a chosen scene and music, or launch additional fireworks over an existing show.
- Move the crosshair with joystick or mouse; fire or click launches the selected firework. Optional hold-to-charge increases burst size.
- Keep a compact toolbar visible by default. **Menu > Hide Controls** gives a full-screen view; moving to the top edge restores the toolbar, and the program explains this before hiding it.
- The live menu changes fireworks, scene, music, and banners, and provides Pause and Back to Editor.
- **Record** turns live launches into editable timeline events, either as a new show or appended to an existing one.
- Optional two-player mode lets each port use its own firework. Recording stops adding events only if available memory is exhausted, and tells the user how much memory is needed.

## 5. Enhancements enabled by the Ultimate

The comparison in Section 3 defines both v1 modes. The Ultimate's turbo allows denser, overlapping fireworks and secondary bursts, while its REU stores scenes, animation frames, music, editor overlays, presets, and undo history. Both modes share the same input layer, show format, and core playback code.

## 6. Technical architecture

### Graphics

- This section describes full mode unless noted. Reduced mode uses a single display buffer; see its memory map below.
- Use **multicolor bitmap mode** (160×200, with double-width pixels). Draw particles into the bitmap so hundreds can be visible. Reserve hardware sprites for the pointer, live crosshair, and a few bright flashes.
- Each 8×8 cell has one shared background color and three foreground colors. Keep the sky background black. In sky cells, use two colors for fireworks and one for highlights. If different firework colors overlap, map conflicting particles to the nearest available color or the highlight.
- Keep color RAM fixed for each scene. Double-buffer the bitmap and screen matrix, avoiding the need to copy the single color RAM every frame.
- A foreground mask keeps fireworks behind buildings. Draw banners above the scene.
- Track dirty bytes separately for each buffer. Restore changed bytes from a clean background, update and draw particles, then switch buffers during vertical blank. Reduced mode stores the original byte with each dirty address and restores those bytes directly, avoiding a full background copy. REU DMA stalls the CPU, so do not copy entire screens every frame.
- Use 8.8 fixed-point positions, separate arrays for each particle field, and precomputed direction and fade tables. Store a random seed per event to make previews repeatable.
- Raster splits combine the bitmap stage with standard text-mode menus and timeline controls.

### Proposed memory map

| C64 address | Use |
|---|---|
| $0000–$00FF | Zero page; save and restore KERNAL locations around disk calls |
| $0100–$01FF | Stack |
| $0200–$07FF | KERNAL-compatible work areas and disk buffers |
| $0800–$08FF | BASIC stub launching the machine-language program |
| $0900–$27FF | Resident engine, input, interrupts, storage |
| $2800–$47FF | 8 KB editor overlay, swapped from REU; unused tail joins the dynamic pool |
| $4800–$7FFF | 14 KB dynamic pool for music, particles, dirty lists, and event windows |

Both VIC banks hold a display buffer and a copy of the editor's text screen:

| VIC bank 2: buffer A | VIC bank 3: buffer B | Use |
|---|---|---|
| $8000–$83FF | $C000–$C3FF | Bitmap screen matrix and sprite pointers |
| $8400–$87FF | $C400–$C7FF | UI text screen and sprite pointers |
| $8800–$8BFF | $C800–$CBFF | 128-character UI font |
| $8C00–$8FFF | $CC00–$CFFF | Sprite data; character codes 128–255 are unused |
| $9000–$9FFF | — | 4 KB dynamic pool, lookup tables, and disk staging |
| — | $D000–$DFFF | 4 KB dynamic pool under I/O; prefer less frequently accessed data here |
| $A000–$BFFF | $E000–$FFFF | 8 KB bitmap |

Duplicate UI changes into both VIC banks. The full-mode pool totals 22 KB plus unused overlay space. Use 32-bit counts and handles for show data; allocate particle and dirty-list pages as needed. Before loading a larger overlay, move or evict any dynamic data occupying the space it needs. This map is provisional and must be checked against assembled sizes.

Normally run with RAM and I/O mapped (`$01 = $35`) and custom interrupt vectors. Map the KERNAL in only for disk operations.

### Reduced-mode memory map

Reduced mode uses only VIC bank 2 for display, freeing VIC bank 3 for a shared dynamic pool.

| C64 address | Reduced-mode use |
|---|---|
| $0000–$27FF | Same system areas, BASIC stub, and resident engine as full mode |
| $2800–$47FF | 8 KB editor or export overlay, loaded from disk; unused tail joins the dynamic pool |
| $4800–$7FFF | 14 KB dynamic pool |
| $8000–$8FFF | Display matrix, UI text screen, font, and sprites, as in full mode |
| $9000–$97FF | 2 KB dynamic pool, preferably foreground mask and other frequently accessed data |
| $9800–$9FFF | 2 KB lookup tables and disk staging buffer |
| $A000–$BFFF | 8 KB single display bitmap |
| $C000–$CFFF | 4 KB dynamic pool |
| $D000–$DFFF | 4 KB dynamic pool in RAM under I/O; prefer undo history and less frequently accessed data |
| $E000–$FFFF | 8 KB dynamic pool in RAM under the KERNAL; prefer compressed scene caches and show data not needed during disk calls |

The dynamic pool totals **32 KB**, plus unused overlay space. It holds music, events, particles, dirty lists, foreground masks, banners, custom fireworks, metadata, undo/redo, and preload caches. Allocate in small relocatable pages accessed through handles to reduce fragmentation. Keep particle simulation data in easily accessible RAM.

At startup, reserve enough memory for the guaranteed stock capacity: 256 events × 20 bytes = 5,120 bytes; 64 particles × 12 bytes = 768 bytes, plus roughly 1–2 KB for dirty lists; and 1 KB for at least ten ordinary undo records. Also reserve space for the active music and foreground mask. Release unused reservations to the shared pool only when another reservation replaces them. Store undo as compact inverse changes; a large bulk edit allocates whatever additional history it needs. If that edit cannot fit together with its undo record, reject it before changing the show.

Disk reads go into the staging buffer visible while the KERNAL is mapped, then are copied to their destination. Disable interrupts only briefly when accessing RAM under I/O. Preload scenes into whatever contiguous or paged space is available; if a scene cannot be preloaded, stream and decode it during the scene-change pause. The stock foreground mask stores full-sky and full-foreground cells compactly and detailed masks for boundary cells, using more memory when available and a coarser representation only under memory pressure. Both memory maps are provisional and must be checked against assembled sizes.

Exported greeting cards use their own playback-only layout, replacing editor overlays and undo history with embedded or streamed card data and additional playback capacity.

### REU map

Use the REU as **one dynamic pool**, divided into 4 KB pages (4,096 pages in 16 MB). Built-in assets, overlays, the current show, imported pictures, undo history, recovery snapshots, and caches share it. Reloadable caches are evicted first when user data needs space. The following are initial planning estimates, not fixed partitions:

| Use | Initial estimated allocation |
|---|---|
| Editor overlays, presets, and resident support data | About 256 KB |
| 11 built-in scenes, masks, and animation frames | About 238 KB |
| 20 built-in songs | About 60 KB |
| Other startup data and allocator overhead | Remainder of an initial budget of under 1 MB |
| Current show, imported assets, custom fireworks, undo/redo, recovery, and additional caches | About 15 MB, allocated on demand |

A full scene is 18,000 bytes: 8,000-byte bitmap, two 1,000-byte color maps, and an 8,000-byte foreground mask. All **11 built-in scenes use 198,000 bytes (about 193 KB)**. Allowing about 4 KB of animation data per scene adds 44 KB, for about **238 KB** total. Store only the changing regions of animated scenes, and generate sky variants on demand.

The 16 MB target caches all 11 scenes at startup. With a smaller REU, use the same allocator over the detected capacity and cache only what fits. An REU on a 1 MHz machine also expands storage for events, assets, and undo history, even though rendering remains limited by CPU speed. Stock mode without an REU uses its main-RAM pool.

When storing paged data, split transfers at page boundaries as needed. The REU's 24-bit address space already covers the full 16 MB; use 32-bit offsets and lengths in the program so all REU data and file sizes can be addressed.

### Input detection

- Poll both ports once per video frame, independent of turbo speed. Select each port's POT pair through CIA1 $DC00 bits 6–7, allow the SID to settle using a timer rather than a CPU-speed-dependent loop, and read $D419 and $D41A. Read digital buttons and directions from $DC01 for port 1 and $DC00 for port 2, then restore CIA state.
- The C64 has no device-identification signal for these controllers, so classify ports from observed activity:
  - An unclassified port listens for both kinds of input. Fire (bit 4) is the primary select button for either device.
  - Consistent modulo-128 changes in POT values identify a 1351 mouse. Filter jitter and invalid jumps.
  - Digital left, right, or down without mouse movement identifies a joystick.
  - Digital up is also the 1351 right button. On an unclassified port, defer this signal until release or until mouse movement identifies the port: apply joystick-up on release if there was no mouse movement, or right-click if there was. After classification, respond immediately.
- Keep sampling both ports after classification to support hot-plugging. A joystick port becomes a mouse port when consistent mouse movement appears. A mouse port becomes a joystick port when repeated joystick-only directions appear without mouse movement. Cancel any gesture owned by a port whose classification changes.
- Removal cannot always be detected because an empty port can resemble an idle device. Retain the last classification until new activity or **Detect Again**. Manual overrides handle unusual adapters or ambiguous readings.
- Separate keyboard scanning from port 1 because they share CIA lines, as UltiNode does. Suspend pointer actions while typing in a text field to avoid interference, and restore them when text entry ends.

### Interrupts, timing, and audio

- **Raster IRQ chain:** lower-border interrupt switches to a completed back buffer, updates sprites, and increments the frame counter. Other raster interrupts change between text and bitmap regions.
- **CIA timer:** advances the music clock and runs the music player at its required rate, independently of rendering.
- **Main loop:** input, due events, particle simulation, rendering. Lock out interrupts only around short REU register sequences so interrupt handlers cannot corrupt a DMA transfer.
- Pause playback and music during disk operations, and restore interrupts afterward.
- Detect and control turbo through $D031 or $D030 using UltiNode's existing approach. Respect Off and Manual settings, and restore the original speed on exit. [T]
- Built-in music uses a three-voice SID player. Sound effects briefly borrow one voice and then restore it.
- Built-in music supports seeking using note and section data. All v1 shows use this player.
- A later release may add imported PSID playback. Imported code writes directly to the SID, so sound effects and seeking would need separate handling.

### Show file format

Both modes read and write the same format. Save one SEQ file per show, or a multipart set when the show does not fit on one disk. Use little-endian values and versioned chunks.

| Header bytes | Contents |
|---|---|
| 0–3 | Magic `UFW1` |
| 4–5 | Format version |
| 6–7 | Flags; an advisory flag records which mode last saved the show and does not restrict opening |
| 8–11 | Total file length |
| 12–15 | Save generation |
| 16–19 | CRC-32 of everything following the header |
| 20–23 | Chunk count (32-bit) |
| 24–27 | Part number for a multipart show; 1 for a single file |
| 28–31 | Total parts; 1 for a single file |

Each chunk contains a four-byte tag, 32-bit payload length, 16-bit flags indicating whether the chunk is required, the payload, and a CRC-16. Readers skip unknown optional chunks and reject unknown required chunks.

| Chunk | Contents |
|---|---|
| META | Title, author, recipient, sender, random seed, show length, loop setting, and 32-bit data counts and memory requirements. This chunk comes first so either mode can check available memory before loading the whole show |
| SCNS | Scene references or embedded pictures, sky variants, foreground masks |
| FIRE | Firework definitions |
| EVNT | Events sorted by launch/scheduling time |
| TEXT | Banner text and styles |
| MUSC | Music entries with a source type, stable built-in song ID, tempo map, and fallback built-in song or silence. v1 writes only source type 0, built-in music |
| SIDM | Reserved for a later release: embedded imported SID data or converted register streams linked to MUSC entries. Not written by v1 |
| MARK | Named timeline markers |
| TRKS | Timeline track definitions |
| LINK | Multipart identification: a common show identifier and logical total length, linking all parts of a multipart show |

Each event is 20 bytes:

| Bytes | Field |
|---|---|
| 0–3 | Start time in milliseconds |
| 4–7 | Duration in milliseconds |
| 8 | Event type |
| 9 | Flags, including launch-time versus burst-time cue |
| 10–13 | 32-bit reference to firework, banner, music, or scene |
| 14–17 | 32-bit track ID |
| 18–19 | X and Y position; the horizontal coordinate is a multicolor pixel (0–159) |

Use 32-bit IDs, record counts, and offsets throughout all chunks, and prefix variable-length strings and asset data with 32-bit lengths. Asset IDs of $FFFFFFFF mean no reference. These widths can address far more records than 16 MB of REU can hold, while 32-bit millisecond times cover about 49 days. Disk filenames remain subject to the Commodore 16-character limit. For multipart shows, keep each logical asset or event sequence in separate chunks within each part, or split it across repeated chunks of the same type; readers concatenate repeated collection chunks in order.

Sort a playback index by the time each action must actually begin, including early launches for burst-aligned cues. Events retain absolute times if the user changes tempo; the editor asks whether to rescale them.

Validate sizes, checksums, and references before replacing the current show. When memory cannot hold both the current and incoming show, perform a streaming validation pass first and retain the current show's saved file so it can be restored if needed. Embed custom assets by default; built-in assets can be referenced by stable IDs. Editable show files are uncompressed in v1; exported greeting cards compress their playback data. A chunk flag reserves room for future compression of editable shows.

### Compatibility between modes and future versions

- Full and reduced modes use one versioned format. Store authored positions, times, colors, densities, and random seeds. Rendering fewer particles never rewrites those values.
- A stock-created show opens on the Ultimate with the same cues, rendered at full quality using its saved firework settings.
- An Ultimate show that fits in available stock memory can be opened and edited on stock. Stock mode simplifies only rendering: particle counts, trails, and scene animation. Saving preserves the original effect settings.
- Before opening a show that does not fit in stock memory, inspect META and chunk lengths without replacing the current show, after freeing reloadable caches. Imported pictures that remain available on disk can be streamed instead of kept in RAM. If the show still does not fit, offer **Cancel** or **Open Compatible Copy**, with a preview of the proposed changes. The copy keeps as many events and definitions as fit in the available memory, preferring earlier events and retaining referenced definitions. If the active scene at the start would otherwise be lost, retain the initial scene. Events referring to omitted custom fireworks use the nearest built-in preset; omitted banners are removed and their events discarded.
- A compatible copy is marked unsaved and saved under a new name unless the user explicitly confirms overwriting the original.
- Preserve unknown optional chunks when saving. If stock mode cannot hold them, open read-only and play the supported data; do not overwrite the original and discard data. Full mode stores preserved chunks in REU.
- **Future .sid import:** later versions store imported music in optional **SIDM** chunks and set the corresponding MUSC source type. Every imported entry must specify a built-in fallback song or silence. v1 plays that fallback, shows a notice, and preserves SIDM when resaving if it fits. Any future change without a safe fallback must use a required chunk, causing older versions to refuse the file clearly.
- Additive extensions retain the same major format version. Reject an unsupported major version or unknown required chunk with a clear message.

## 7. Milestones and acceptance

1. **Engine prototype:** startup detection, one scene, several fireworks, and music; benchmark both the Ultimate and a stock 1 MHz C64 from the start.
2. **Shared UI:** home screen, menus, automatic detection of both input devices in either port, physical-keyboard text entry, scene and music pickers.
3. **Editor:** timeline, event list, firework designer, banners, undo/redo, and interchangeable show files for both modes.
4. **Live play and sharing, completing v1:** live mode, recording, templates, and standalone greeting-card export in both modes.
5. **Later release:** .sid import and optional conversion tools.

Acceptance checks:

- Create, edit, preview, save, and reopen a show using only a joystick for menus and editing; repeat using only a mouse. Type all text on the physical C64 keyboard in both tests.
- Repeat input tests with the devices in reversed ports, use both together, and disconnect or swap devices while the program is running.
- Load and save with JiffyDOS and stock KERNAL, on PAL and NTSC, including recovery from an interrupted save.
- Run a long finale without losing synchronization or crashing, in both modes. Verify that stock mode supports at least 256 events, 64 particles, and ten undo steps simultaneously, and exceeds those guarantees when resources are free. Test dynamic particle scaling, memory exhaustion, compaction, and multipart saves in both modes.
- Open and preview all 11 built-in scenes in both modes, and verify the D81 and D64 storage budgets.
- Open, edit, and resave shows in both directions between modes. Verify that original settings survive and that oversized shows produce only an explicitly approved compatible copy.
- Export and run greeting cards from both modes, including multi-file cards, on a stock C64 without UltiFireworks and on the Ultimate.
- Test in an emulator matching Sutehk's setup—64 MHz, 16 MB REU, JiffyDOS—and in a stock C64 emulator, then on the actual C64 Ultimate and, if available, a stock C64.

## 8. Open questions for Sutehk

None.

## Sources

- **M:** Activision, *The Complete Computer Fireworks Celebration Kit*, Commodore 64 manual, 1985. [Internet Archive scan](https://archive.org/details/TheCompleteComputerFireworksCelebrationKit). Page numbers are those printed in the manual.
- **LD:** Bryan Lunduke, [1985's C64 "Computer Fireworks Celebration Kit" from Activision](https://lunduke.substack.com/p/1985s-c64-computer-fireworks-celebration), 2022.
- **LG:** Tim Schürmann, "The Complete Computer Fireworks Celebration Kit: Durchgeknallter Pyromane," [*Lotek64* #24](https://csdb.dk/getinternalfile.php/180649/Lotek64_24.pdf), December 2007, pp. 14–15.
- **CSDb:** [C. C. Fireworks Celebration Kit music entry](https://csdb.dk/sid/?id=1399), listing 20 songs.
- **L64:** [Lemon64 game page](https://www.lemon64.com/game/complete-computer-fireworks-celebration-kit).
- **L64F:** [Lemon64 forum discussion about the manual](https://www.lemon64.com/forum/viewtopic.php?t=35265).
- **8BB:** Sutehk, [8-Bit Boyz listing](https://8bitboyz.com/download/activision-complete-computer-fireworks-celebration-kit-commodore/).
- **YT:** [Computer Fireworks Celebration Kit (C64) ACTiViSiON, 1985](https://www.youtube.com/watch?v=brsn7a7HTr0), video description.
- **T:** [Ultimate Documentation: Turbo mode settings](https://1541u-documentation.readthedocs.io/en/latest/config/turbo_mode.html).
- Existing project conventions: UltiNode `README.md` and `docs/REQUIREMENTS-ultimate-settings.md`.
