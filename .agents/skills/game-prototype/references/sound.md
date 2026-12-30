# Sound with Strudel

`scripts/strudel.mjs` renders a [Strudel](https://strudel.cc) file to a mono
WAV, or to an OGG with `ffmpeg`, with `node-web-audio-api`. The user can paste
the same file in strudel.cc to
hear and change it, and give it back. `just sounds NAME` renders every file of
`art/sound/` of the game to its `assets/`. The first run installs Strudel from npm in
`scripts/node_modules`, under its own license, AGPL-3.0.

```sh
node scripts/strudel.mjs TUNE.strudel OUT.ogg --cycles 8 --loop
```

A cycle lasts `60 / setcpm` seconds. An effect is one cycle, so `setcpm` sets
its length. A file of music starts with `// music CYCLES`, and becomes an OGG
that starts over with no seam: what still sounds at its end is mixed into its
start.

## Limits

- Only the synths work: `sine`, `square`, `sawtooth`, `triangle`, `supersaw`,
  `white`, `pink`, `brown` and `z_*`. `bd`, `hh` and the banks are samples to
  download, each with its own license: make drums from a sine and noise.
- Effects are clips: 16 at most, each of 10 seconds and 1 MiB at most, and the
  phone follows the last 8 sounds.
- Music is apart from them: `Sound.play_music` takes one OGG (Vorbis) of 8 MiB
  at most and loops it. `pause_music`, `resume_music` and `stop_music` rule it.
- Effects that pile up tire: let them wait for one another. Keep the time when the
  next one may sound, and drop those before it: 150 ms after any effect, and 300
  to 500 ms for one that repeats, such as the shot of many units.

## Recipes

Three are files of [assets/sound](../assets/sound), to copy to the `art/sound/` of the game:

| File | What | Loud, dB |
|---|---|---|
| `jump` | one note that goes up, `.penv(-14).pdecay(.13)`, and air | -15 |
| `pickup` | two notes, the second one higher and longer | -7 |
| `button` | a short knock with a snap | -16 |

The numbers are of the loudest 0.1 s as the ear hears it (A weighting), above 450
Hz, at the same peak: `pickup` wants a lower volume in the game than the others.

A clip does not loop, and its rate is fixed when it starts.

| Sound | How |
|---|---|
| Blow, kick, something heavy | `sine` low, `.penv(24).pdecay(.06)`, `.decay(.3).sustain(0)` |
| Powder, earth, a brake | `pink` or `brown` with `.lpf(1500)`, a short `.decay` |
| Snap at the start | `white` with `.hpf(2500).decay(.025)` |
| Stones that fall | `white` with `.bpf(2600).decay(.035)` on some steps |
| Metal | `sine` with `.fm(2.5).fmh(1.41)`, notes out of tune |
| Old console | `square`, no filter, `.penv(-24)` for a shot |

Tones that are not in tune (`fm`) sound of metal and machines: for creatures and
stone use noise through a filter, and a voice with `vowel`. A phone hardly plays
what is below 450 Hz, so check the level above it, also at the rates of the
game.

Every note needs `.decay(X).sustain(0)`, or it lasts its whole step. Change the
pitch of each play a little (0.9 to 1.1) in the game, so that it does not tire.

## Check

The program fails on a syntax error, on a sound that is not there and on
silence. To see a sound, draw its spectrum:

```sh
ffmpeg -i shot.wav -lavfi showspectrumpic=s=800x400:stop=12000 shot.png
```
