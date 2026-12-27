# amenbreak

a dedicated amen break script for norns.

![inspiration](https://user-images.githubusercontent.com/6550035/208136642-1081aa03-8e32-487a-b282-fd7130da05fc.png)


## Requirements

- norns
- at least 150MB of disk space

## Documentation


![amenbreak](https://user-images.githubusercontent.com/6550035/208138151-5d2cc8a9-bc64-4e12-b92e-87a12f1e9c35.png)

### quickstart

E2 amens, E3 breaks.


### features

- over 200 amen break samples (from [internet archive](https://archive.org/details/amen-breaks-compilation)), loaded into memory for instant playback
- automatic stutter/stretch/delay effects (amen+break)
- overdrive/decimate/degrade control (punch)
- kick drum added to bolster kicks of pre-analyzed samples
- edit mode allows manipulating individual slices/kick volume
- all effects are determined by probabilities with sweet spots controlled by many different [easing functions](https://www.desmos.com/calculator/3mmmijzncm) (thanks to @dewb for pointing this out)
- (with grid) bass engine w/ keyboard+sequencer, looped/one-shot sample player

### controls

there are two modes - performance and editor. 

in performance mode:

- K1 switches to edit mode
- K2 switches parameters
- K3 stops/starts
- E1 changes volume
- E2 changes amen/track
- E3 changes break/punch

in edit mode:

- K1 switches to performance
- K2 select slice
- K3 auditions slice
- E1 changes kick
- E2 zooms
- E3 jogs slice

f*** it: 

- any two keys

## Grid

![image](https://user-images.githubusercontent.com/6550035/212775131-2435bfc7-4a5c-4d07-9afe-a95a236b5d61.png)


the **fx region** of the grid has the following effects in order, left-to-right and top to bottom: stretch, change volume, change pitch, delay, reverse, gate, tape stop, filter, mute

if you are using the sample player you can only sync them if they have `bpm` in the title. for example, `my_sound_bpm120.wav` will process it as a 120-bpm sample. upon loading, *amenbreak* stretches the sample to keep the same pitch but match the current tempo. *note*: this only works when loading, so be careful when using samples and changing tempo.

## MIDI

What you play on the grid goes out as MIDI, and the same MIDI coming in does the same (PARAMETERS > MIDI MAP: *midi in*, *midi out*, *channel*). So a sequencer can record a performance and play it back into amenbreak, and any controller can play it. Mapped by meaning, not by grid position:

| channel | messages | action |
|---|---|---|
| ch | notes 36-67 | slices 1-32 |
| ch | notes 68-73 | patterns: step 1-3, amen, brek, drum (held: slices played meanwhile are recorded into it) |
| ch | notes 74-82 | retrig: short (2-4 steps), mid (5-8), long (9-12), each few / some / many |
| ch | notes 83-91 | fx: stretch, louder, pitch, delay, reverse, gate, tape stop, filter, mute |
| ch | notes 92-95 | beat repeat 1/2, 1/3, 3/8, 2/3 |
| ch | notes 96-99 | bass patterns 1-2, bass octave down / up |
| ch | program change | sample (program 0 = sample 1) |
| ch + 1 | notes | the bass, at their pitch (any note, not only the grid's) |
| ch + 2 | notes 36-75 | the loops on / off, row by row (row 1: 36-43 ... row 5: 68-75) |

Note on presses a key, note off lets go. Only the grid sends: what comes in over MIDI is not sent out again, so playing a recording back doesn't echo. Start and stop come from the clock (MIDI start / stop, or norns' clock source), as before. All parameters can also be mapped to MIDI CCs with norns' PARAMETERS > MAP.

## Install

install with

```
;install https://github.com/schollz/amenbreak
```

### Arch Linux (norns-ease)

amenbreak also runs on a PC with [norns-ease](https://github.com/hjanetzek/norns-ease), norns' Linux port. The helpers that come with the script are built for the norns' Raspberry Pi (ARM), so install them as packages instead (from the AUR):

```
yay -S lua53-cjson supercollider-portedplugins audiowaveform
```

- `lua53-cjson`: JSON for norns' Lua 5.3 (the script's `lib/cjson.so` is ARM)
- `supercollider-portedplugins`: AnalogTape and AnalogVintageDistortion for the engine; the script finds them in the system's SuperCollider extensions and doesn't try to install them itself
- `audiowaveform`: draws the waveforms on the screen

Restart norns after installing them, so SuperCollider loads the plugins. Then put the script into `dust/code/amenbreak` of your norns home (e.g. `git clone` it there). On its first start it downloads the amen breaks and their data (about 140 MB, into `dust/audio/amenbreak` and `dust/data/amenbreak`); load it again when it says so.

With the [grid_labels](https://github.com/hjanetzek/norns-ease/tree/main/mods/grid_labels) mod enabled, a host that shows the grid (e.g. ease-mpe or zynthian) names every key and its group.

https://github.com/schollz/amenbreak

