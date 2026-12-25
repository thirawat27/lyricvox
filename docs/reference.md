# lyricvox reference

The package has three modules, so that a program that only sings does not carry the rest:

| | |
|---|---|
| `'$IMPORT:'lyricvox'` | everything below that is not in the next two |
| `'$IMPORT:'lyricvox_files'` | [songs of other programs](#songs-of-other-programs) and lyrics with their times |
| `'$IMPORT:'lyricvox_edit'` | [changing many notes, harmony, chords, checking a song](#changing-many-notes) |

The last two bring `lyricvox` with them. Names that start with `lv` belong to the internals and may
change.

Times are in **ticks**, with 480 ticks to a quarter note. Pitches are MIDI note numbers: 60 is
C4 (middle C) and 69 is A4 (440 Hz). Seconds are counted from tick 0. Functions that can fail
return -1 when they succeed, and 0 otherwise, with `SongError$` giving the reason.

## The song

| | |
|---|---|
| `SongNew` | empty song: 120 bpm, voice `female`, seed 1, no title |
| `n = SongAddNote(start, length, pitch, lyric$)` | adds a note, gives its number |
| `SongDeleteNote i` | removes note i (the ones after it move down) |
| `SongNoteCount` | how many notes |
| `SongNoteStart(i)`, `SongNoteLength(i)`, `SongNotePitch(i)`, `SongNoteLyric$(i)` | a note |
| `SongSetNote i, start, length, pitch` | moves and resizes note i |
| `SongSetLyric i, lyric$` | |
| `SongNoteParam(i, name$)`, `SongSetParam i, name$, value` | the settings of a note, below |
| `SongSort` | puts the notes in order of start |
| `n = SongLyrics(text$, first)` | splits text into syllables and gives them to the notes from `first` on |
| `SongTempo bpm` | one tempo for the whole song |
| `SongTempoAt tick, bpm` | a tempo change |
| `SongTempoBpm(tick)`, `SongTempoCount`, `SongTempoTick(k)` | the tempo map |
| `SongSeconds(tick)`, `SongTick(seconds)` | time conversion through the tempo map |
| `SongLength` | seconds to the end of the last note |
| `SongSetTitle t$`, `SongTitle$` | |
| `SongSetVoice v$`, `SongVoice$` | `"female"`, `"male"`, `"child"`, or the folder of a voicebank |
| `SongSetSeed n`, `SongSeed` | the seed for the small random changes; the same seed gives the same samples |
| `SongError$` | why the last script, load, save, render or voicebank call went wrong; `""` if it did not |
| `SongPitchName$(60)` = `"C4"`, `SongPitchNumber("Bb3")` = 58 | -1 for a name that is not a note |

Note settings:

| name | default | |
|---|---|---|
| `vel` | 100 | loudness, 0..127 (the gain is (vel/100)^1.2) |
| `vib` | -1 | vibrato depth in cents (up to 200). With -1, notes longer than 0.4 s get 20 cents and shorter notes get none |
| `rate` | 5.5 | vibrato speed in Hz (0.5..12) |
| `delay` | 0.3 | how much of the note passes before the vibrato starts (0..1); the vibrato then grows over 0.25 s |
| `port` | 60 | the glide from the note before, in ms (0..1000), centred on the beat. Used only when the notes touch (gap < 30 ms). The tone of a Thai syllable glides over the same time, at least 50 ms |
| `bend` | 0 | the note starts this many cents away (±2400) and glides to its pitch over `port` ms (at least 50) |

A track has one voice. A note that starts while another of its track is still sung ends that one for
good, also when the new note is the shorter of the two: the rest of the long note is silent.
`SongLength` still counts to the end of the long note. `SongSplitChords` (of `lyricvox_edit`) moves such
notes to tracks of their own.

`ok = SongSetCurve(i, name$, points$)` draws a curve along note i, and `SongCurve$(i, name$)` gives it
back. The name is `"loud"` (percent, 0..200) or `"tune"` (cents away from the pitch, ±2400). The points
are `"place:value"` with the place in percent of the note: `"0:50,60:100,100:20"`. `""` takes the curve
away.

## Tracks, settings and backing music

A new song has one track. All of this is off, or as it was, until it is asked for: a song of one track
without settings sounds the same, sample for sample, as in versions without tracks.

| | |
|---|---|
| `n = SongAddTrack(title$, [voice$])` | a new track, up to 32; notes and scripts that follow go into it. Without a voice it sings with the voice of the song. 0 when there is no room |
| `SongDeleteTrack t` | removes a track and its notes; the tracks after it move down |
| `SongTrackCount`, `SongTrackNow` | how many tracks, and the one that is written to |
| `SongUseTrack t` | chooses the track that `SongAddNote` and `SongScript` write to, and that `SingCurve` shows |
| `SongTrackName$(t)`, `SongSetTrackName t, title$`, `SongTrackNumber(title$)` | names; the number is 0 when no track has the name |
| `SongTrackVoice$(t)`, `SongSetTrackVoice t, voice$` | the voice of a track: a built-in one or the folder of a voicebank. Track 1 has the voice of the song |
| `SongNoteTrack(i)`, `SongSetNoteTrack i, t` | the track of a note |
| `SongTrackSet t, name$, value`, `SongTrackGet(t, name$)` | a setting of a track |
| `SongSet name$, value`, `SongGet(name$)` | a setting of the whole song |
| `ok = SongSetBacking(file$, [volume], [seconds])` | a WAV file under the song: volume 0..200 percent, and the second of the song at which it starts (below 0 its start is left out). `""` takes it away |
| `SongBacking$`, `SongBackingVolume`, `SongBackingStart` | the backing file |

| setting | of | default | |
|---|---|---|---|
| `volume` | track | 100 | 0..200 percent. For the song it is that of `VoiceSet` |
| `pan` | track | 0 | -100 left .. 100 right |
| `mute`, `solo` | track | 0 | 1: the track is silent; only the solo tracks sing |
| `gender`, `breath`, `tone` | track | -1, -2, -1 | as in `VoiceSet`, for this track; the default is that of the song |
| `reverb`, `room` | both | 0, 50 | how much of a hall is heard, and how big it is, 0..100 |
| `echo`, `echotime`, `echoback` | both | 0, 350, 35 | how much echo, 0..100; after how many ms, 20..2000; how much of it comes again, 0..90 |
| `chorus` | both | 0 | 0..100: as if several sang |
| `low`, `mid`, `high` | both | 0 | -24..24 dB |
| `fadein`, `fadeout` | song | 0 | seconds, 0..60 |
| `metronome` | song | 0 | loudness of a click on every beat, 0..100 |
| `countin` | song | 0 | bars of clicks before the song, 0..8 |

## Bars, sections and parts of a song

| | |
|---|---|
| `SongMeter beats, unit` | the time signature of the whole song: `SongMeter 3, 4`. A new song has 4/4 |
| `SongMeterAt tick, beats, unit` | a change of it; it starts a new bar |
| `SongMeterBeats(tick)`, `SongMeterUnit(tick)` | 6 and 8 for 6/8 |
| `SongMeterCount`, `SongMeterTick(k)` | the changes |
| `SongBar(tick)`, `SongBarTick(bar)` | the bar (from 1) of a tick, and the tick where a bar starts |
| `SongSection tick, title$` | names the part that starts there; `""` takes the name away |
| `SongSectionCount`, `SongSectionName$(k)`, `SongSectionTick(k)`, `SongSectionEnd(k)` | the sections |

## Changing many notes

These are in the module `lyricvox_edit`. The ones with `a` and `b` work on the notes that start from tick
`a` on and before tick `b`, in every track or only in `track`.

| | |
|---|---|
| `SongTranspose a, b, semitones, [track]` | |
| `SongQuantize a, b, grid, [track]` | puts starts and ends on the grid (120 ticks: a sixteenth) |
| `SongQuantizeNote i, grid` | the same for one note |
| `n = SongCopyRange(a, b, at, [track])` | copies the notes to tick `at`, gives how many |
| `n = SongDeleteRange(a, b, [track])` | |
| `SongRepeat a, b, [times]` | sings the part again right behind itself; what follows moves back |
| `SongInsertTime tick, length` | opens a gap in all tracks |
| `SongDynamics a, b, vel1, vel2, [track]` | the loudness goes evenly from one to the other |
| `n = SongHarmony(t, interval, [key$], [voice$])` | a new track that sings along with track t: 3 is a third above, -3 a third below, 8 an octave. The key is `"C"`, `"Bb"`, `"F#m"`; without it `SongKey$` is used. 0 when it cannot |
| `n = SongSplitChords(t)` | notes that sound together go to new tracks, the highest ones stay; gives how many tracks were added |
| `SongKey$` | the key the notes fit best, a guess |
| `SongCheck$` | what may not sound as it was meant, a line for each problem; `""` when nothing was found |

## Song text: script and project

| | |
|---|---|
| `SongScript text$` | adds the notes of a script to the song (see the README for the format) |
| `SongText$` | the song as project text |
| `SongSaveFile file$` | writes the project file (UTF-8) |
| `ok = SongLoad(file$)` | reads a project file **or** a script file into a new song |
| `ok = SongFromText(t$)` | the same, from a string |

Script words: `t<bpm>`, `l<len>`, `o<octave>`, `>`, `<`, notes `C4`, `F#4:8`, `Bb3:2+8`, `E:4.`,
`G:480t`, rests `r` and `r:<len>`, `|`, `key=value` settings (`voice title seed tempo vel vib
rate delay port bend gender breath volume tone`, and those of the next table) and `#` comments. Any other word is lyrics. Lengths are
`1 2 4 8 16 32 64` with up to two dots, triplets `3 6 12 24`, ticks `480t` (a whole number), and sums with `+`.
Mistakes are collected in `SongError$`, and the rest of the script is still read: an unknown
setting, a note, length or octave written wrong (`C4:5`, `C4:4+`, `C4:4...`, `H4`, `l5`), a tempo
outside 10..1000, a seed or a number of ticks over 2147483647 (also of all notes together),
kanji and numbers in the lyrics, lyrics without notes.

| word | |
|---|---|
| `track=Low_voice` | the notes and lyrics that follow go to a new track with this name, from tick 0; the name of a track that is there, or its number (`track=1`), goes on behind its notes. `voice=` then sets the voice of the track |
| `pan=-30 reverb=20 echo=10 mute=1` ... | a setting of the track that is written to (`SongTrackSet`): `pan reverb room echo echotime echoback chorus low mid high mute solo`. In the tracks after the first `gender breath volume tone` are of the track as well |
| `loud=0:50,100:120`, `tune=0:-100,20:0` | curves of the notes that follow; `loud=` ends it |
| `meter=3/4`, `section=Chorus` | from here on |

Project file:

```
lyricvox 1
title My song
voice female
seed 1
gender 1.1            (only when not 1; also breath, tone, volume)
tempo 0 120
tempo 1920 90
note 0 480 C4 สวัส
note 480 480 D4 ดี vel=90 vib=30
note 960 960 E4 _     (_ = no lyric)
```

Lines that are only written when the song has them:

```
meter 0 3/4                time signature from a tick on
section 1920 Chorus
set reverb 25              a setting of the song
backing 80 1.5 band.wav    volume, the second it starts at, the file
track 2 Low voice
trackvoice 2 male
trackset 2 pan -30         a setting of a track
note 0 480 C4 ลา loud=0:50,100:120 track=2
```

A backing file without a folder is looked for beside the project too.

A note line holds its start, length, pitch name and lyric, followed by the settings that differ
from the defaults. Lines starting with `#` are comments; they and empty lines may also stand before
the first line. A space inside a lyric is written as a no-break space (U+00A0). A tempo outside
10..1000, a note line without a start, a length and a pitch, and a line with a number that does not
fit in 32 bits are left out and reported. The first tempo counts from tick 0, whatever its tick is.
Line ends and other control characters in the title and the voice are written as spaces.

## Songs of other programs

These are in the module `lyricvox_files`.

| | |
|---|---|
| `ok = SongImport(file$)` | reads a song of any kind below, told apart by what is in the file |
| `ok = SongLoadMidi(file$)`, `SongLoadUst(file$)`, `SongLoadMusicXml(file$)` | one kind each. The song from before stays when the file cannot be read |
| `SongImportReport$` | what the last import left out, `""` when nothing |
| `SongSaveMidi file$` | a Standard MIDI File, format 1, with tempos, time signatures, sections as markers and lyrics (UTF-8) |
| `SongLyricsText$(format$, [track])` | the lyrics with the times they are sung at in the WAV file: `"lrc"`, `"elrc"` (LRC with a time for each syllable), `"srt"` or `"txt"` (no times). A line ends at a rest, at a new section, or at a bar once it is long |
| `ok = SongSaveLyrics(file$, [track])` | writes them; the name ends in `.lrc`, `.srt` or `.txt` |

- **MIDI**: formats 0 and 1 with ticks a quarter. Every channel of a track becomes a track; channel 10
  (drums) is left out. Lyrics have to be UTF-8.
- **UST**: the text project of UTAU, UTF-8 or Shift-JIS: notes, tempo, lyrics (of `a か` the last part),
  `Intensity` and the depth and speed of `VBR`. Pitch bends are left out.
- **MusicXML**: uncompressed `score-partwise` files. The first verse is read, repeats are sung once.
  Compressed `.mxl` files have to be saved as `.musicxml` first.

## Lyrics

| | |
|---|---|
| `SingSplit$(text$)` | syllables separated by spaces: `"สวัสดี"` gives `"ส วัส ดี"` and `"きって"` gives `"きっ て"` |
| `SingSyllables(text$)` | how many |
| `SingPhonemes$(syllable$)` | `"ครับ"` gives `"kh r a p"`, `"しゃ"` gives `"sh a"`, and `"ん"` gives `"N"` |
| `SingTone(syllable$)` | the tone of a Thai syllable by its spelling: 0 mid, 1 low, 2 falling, 3 high, 4 rising; 0 for other languages |
| `SingLanguage$(text$)` | `"th"`, `"ja"`, `"romaji"` or `""` |
| `SingRomaji$(kana$)` | `"しんや"` gives `"shin'ya"` |
| `SingAlias$(syllable$)` | the name of the syllable in a voicebank: `"し"` gives `"shi"` and `"ครับ"` gives `"khrap"` |

Hyphens and spaces split syllables by hand. A word containing a hyphen is not split any further.
`~` and `ー` hold the vowel before. `[k.a:.N]` gives phonemes directly.

Thai tones: with the voice setting `tone` above 0 (it is 1 by default) the pitch slides into a note,
and out of it, by the tone of its syllable. The sizes below are in semitones for `tone` 1. The slide
in takes the first 30% of the note, at most 0.17 s, and the slide out 0.7 of that time at its end.

| tone | starts at | ends at |
|---|---|---|
| mid | 0 | 0 |
| low | +0.5 | -0.6 |
| falling | +1.4 | -1.2 |
| high | -0.6 | +0.4 |
| rising | -2.2 | 0 |

A syllable that is only a consonant of the high or mid class gives its class to the note after it when
the notes touch and that note starts with ง ญ น ม ย ร ล ว: `ข นม` is sung low, rising. `SingTone` looks at
one syllable alone, so `SingTone("นม")` is still 0.

Phonemes:

| | |
|---|---|
| vowels | `a i u e o` and Thai `E` (แ), `O` (อ), `M` (อึ), `7` (เออ); a long vowel is written with `:`, as in `a:` |
| stops | `p t k` and the aspirated `ph th kh`, `b d g`, `?` (glottal) |
| affricates | `c` (จ), `ch`, `ts`, `dj` |
| fricatives | `s sh f z h` |
| nasals | `m n N` (ง and ん) |
| approximants | `r l w y` |
| other | `Q`, the stop of a small っ (silence) |

A syllable of several sounds is sung on one note. The consonants before the vowel are sung just
before the beat, and the vowel lands on it. A final consonant comes at the end of the note.

## Singing

| | |
|---|---|
| `n = SingRender` | renders the song, gives the number of samples (44100 a second, mono); 0 for a song of more than four hours |
| `ok = SingToWav(file$)` | renders and writes a WAV file (44.1 kHz, 16-bit PCM, mono). When the voice of the song cannot be read, the file is written with the built-in voice, but the result is 0 and `SongError$` says why |
| `SingSaveWav file$` | writes the last render |
| `SingSaveWavFrom file$, seconds, [toSeconds]` | writes the last render from a time on, or a part of it (the studio plays this) |
| `ok = SingToStereoWav(file$)` | renders and writes the mix with a left and a right side |
| `SingSaveStereoWav file$, [seconds], [toSeconds]` | writes the last render that way, or a part of it |
| `ok = SingTrackToWav(t, file$)` | one track alone with its effects, in stereo, for mixing in another program; all of them start together |
| `SingSampleSide(n, side)` | a sample of the left (1) or right (2) side |
| `SingSample(n)`, `SingSampleCount` | the samples of the last render, -1..1 |
| `SingLead` | the seconds of sound before tick 0 (room for the first consonant) |
| `SingSampleAt(tick)` | the sample index of a tick |
| `SingPlan` | plans the timing and pitch without rendering |
| `SingCurve(seconds)` | the pitch sung at a time, as a MIDI number with fractions (after `SingPlan` or `SingRender`) |
| `SingMissing$` | the lyrics the voicebank had no sample for in the last render |
| `SingMeasurePitch(t0, t1)` | the pitch (Hz) of the last render between two times (normalized autocorrelation); 0 when unvoiced |
| `SingMeasureLevel(t0, t1)` | its RMS level |

A render's peak is normalized to 0.9 × `volume`/100 of full scale.

## The built-in voices

| | |
|---|---|
| `VoiceList$` | `"female male child"` |
| `VoiceSet name$, value`, `VoiceGet(name$)` | `"gender"` 0.7..1.4 scales every formant (1 = the voice as it is); `"breath"` 0..1 (-1 = the voice's own); `"volume"` 0..100; `"tone"` 0..2 is how far the tones of Thai syllables move the pitch (1 by default, 0 = not at all) |
| `VoiceFormants$(vowel$, voice$)` | the first three formant targets in Hz, as `"F1 F2 F3"` |

The male voice uses these vowel targets (Hz). The female and child voices scale them by about
1.15 and 1.28 and get higher F4 and F5, a longer open phase and more breath:

| | a | i | u | e | o | E | O | M | 7 |
|---|---|---|---|---|---|---|---|---|---|
| F1 | 780 | 310 | 350 | 430 | 460 | 650 | 620 | 365 | 480 |
| F2 | 1400 | 2200 | 800 | 2020 | 820 | 1750 | 970 | 1420 | 1420 |
| F3 | 2600 | 3000 | 2400 | 2640 | 2650 | 2500 | 2600 | 2400 | 2500 |

When a note is high, F1 is raised to stay above 1.1 × f0, as singers open the mouth.

## Voicebanks

| | |
|---|---|
| `ok = VoiceBankLoad(folder$)` | reads `voice.txt` (the WAV files are read when they are sung) |
| `VoiceBankName$`, `VoiceBankCount`, `VoiceBankAlias$(i)` | the loaded bank |
| `VoiceBankPitch(alias$)` | the measured pitch of a sample (Hz), once it was sung |
| `VoiceBankNeeded$` | the aliases the song's lyrics need |
| `VoiceBankMissing$(folder$)` | the aliases the song and `reclist.txt` need that the folder does not have |
| `VoiceBankWriteList folder$, aliases$` | writes `reclist.txt`, the syllables to record |
| `ok = VoiceBankAddSample(folder$, alias$, wav$)` | copies a recording in as `<alias>.wav`, analyses it, writes its line. An alias cannot be empty, start with `#`, or have spaces or any of `\ / : * ? " < > \| =` |
| `n = VoiceBankAnalyze(folder$)` | writes the lines of `reclist.txt` aliases that have a WAV file but no line yet |

**Capital letters.** `kE` (แก) and `ke` (เก) are different sounds, but Windows and macOS take
`kE.wav` and `ke.wav` for the same file. The file of an alias therefore has a `_` after each
capital letter: `kE_.wav`, `kaN_.wav`. Name recordings you put into the folder yourself the same
way. Banks made with the plain names still work, because `voice.txt` says which file belongs to
which alias, and a file that a line uses is not overwritten by another alias.

`voice.txt`:

```
# lyricvox voicebank
name = My voice
# alias = file offset consonant length preutterance overlap   (milliseconds)
ka = ka.wav 465 65 1035 35 14
```

Each field means the following:

- **offset**: where the sound starts in the file. (Numbers below 0 or past the end of the file are
  brought back to its start or end.)
- **consonant**: from the offset, the part that keeps its own length (the consonant and the start
  of the vowel).
- **length**: how much of the file is used from the offset. 0 means to the end.
- **preutterance**: from the offset, where the vowel starts. That point lands on the beat of the
  note.
- **overlap**: from the offset, how long the sound fades in over the note before it.

A sample is looked up by the lyric as written, then by `SingAlias$`, then in lower case. If none
of these exist, the bank's sample of the vowel is used (`a i u e o`).

The analysis measures RMS in 5 ms frames to find where the sound starts. It finds the vowel where
the sound first becomes periodic (normalized autocorrelation > 0.7 for three frames). Voiced
consonants such as `m n r` are periodic too, so they can get a short preutterance. Check those
lines and change them by hand if a syllable comes in late.

Singing uses TD-PSOLA. Pitch marks are placed on the periods of the sample, Hann-windowed grains
two periods long are overlap-added at the period of the note's pitch curve (with vibrato and
glides), the consonant part plays at its own speed, and the vowel is stretched or shortened to
fit the note. Notes that touch are crossfaded.

Input WAV files can be PCM 8, 16, 24 or 32-bit, float32, or WAVE_FORMAT_EXTENSIBLE. Several
channels are mixed down, and any sample rate is resampled to 44100 Hz. A file whose recorder was
stopped before it wrote the sizes is read to its end.

**There is no recording**: QBNex has no audio input. Record with another program; the studio's
Bank page imports WAV files, and so does dropping them on its window.

## The studio

`studio [song] [--bank folder] [--tracks] [--light] [--shot picture.ppm]`

The window is made with [formkit](https://github.com/thirawat27/formkit); install both packages to
compile it: `qbit install lyricvox formkit`. The song can be a project, a script, MIDI, UST or MusicXML
file. `--bank` opens the Bank page with that folder and `--tracks` the Tracks page; `--light` shows
light colours (View in the menu changes and keeps them).

| | |
|---|---|
| click, drag on the grid | a new note, longer |
| drag a note, its right end | moves all chosen notes, changes their length |
| right click | deletes a note |
| Shift+drag, Ctrl+click, Ctrl+A, Esc | chooses the notes in a box, one more, the whole track, none |
| double click, Enter, F2; Tab | types a lyric; goes on to the next note |
| Ctrl+L | a line of lyrics for the notes from the chosen one on |
| Up, Down, Shift+Up, Shift+Down | a semitone, an octave |
| Left, Right | a step of the grid (Snap) |
| Del, Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+D | delete, copy, cut, paste at the red line, once more behind them |
| Ctrl+Z, Ctrl+Y or Ctrl+Shift+Z | undo, redo (60 steps) |
| Ctrl+Q | puts the notes on the grid |
| Space, Home | plays from the red line or stops; back to the start |
| click, drag on the bar numbers | moves the red line, marks a part for Loop |
| Ctrl+T, Ctrl+M, Ctrl+K | tempo, time signature, name of a section at the red line |
| Ctrl+N, Ctrl+O, Ctrl+S, Ctrl+Shift+S, Ctrl+E | new, open, save, save as, export |
| wheel, Shift+wheel, Ctrl+wheel, + and - | up and down, sideways, zoom |
| F1 | all of this in the window |

Loop plays the marked part, or the chosen notes, or the whole song over and over. Export looks at the
end of the name: `.wav` (stereo when the sides differ), `.mid`, `.lrc`, `.srt`, `.txt`. Files that are
dropped on the window are opened; a WAV file goes into the voicebank, or behind the song while the
Tracks page is open.

The studio asks before unsaved work is lost. Every minute it keeps a copy of unsaved work, and offers it
at the next start when the program was not closed properly. That copy, the language, the colours and the
last eight songs are in the folder `lyricvox-studio` in `%APPDATA%`, or in `$XDG_CONFIG_HOME` or
`~/.config` on other systems. `LYRICVOX_STUDIO_HOME` names another folder.

`--shot` draws the window once, saves it as a PPM picture and ends; it works with
`QBNEX_HEADLESS=1`. When `LYRICVOX_STUDIO_LOG=file` is set, the studio writes its last status
line and the song into that file when it closes, so that scripted runs (`QBNEX_INPUT_SCRIPT`)
can be checked. `LYRICVOX_STUDIO_SHOT=file` gets a picture of the window at that time, and
`LYRICVOX_STUDIO_AUTOSAVE` is the number of seconds between two copies of unsaved work.

To play a song, the studio renders it from the cursor into `lyricvox-play.wav` in the temp folder
and plays that file with `_SNDOPEN`.
