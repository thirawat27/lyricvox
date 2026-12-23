# lyricvox reference

`'$IMPORT:'lyricvox'` brings in everything below. Names that start with `lv` belong to the
module's internals and may change.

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

A song has one voice. A note that starts while another is still sung ends that one for good, also
when the new note is the shorter of the two: the rest of the long note is silent. `SongLength`
still counts to the end of the long note.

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
rate delay port bend gender breath volume tone`) and `#` comments. Any other word is lyrics. Lengths are
`1 2 4 8 16 32 64` with up to two dots, triplets `3 6 12 24`, ticks `480t` (a whole number), and sums with `+`.
Mistakes are collected in `SongError$`, and the rest of the script is still read: an unknown
setting, a note, length or octave written wrong (`C4:5`, `C4:4+`, `C4:4...`, `H4`, `l5`), a tempo
outside 10..1000, a seed or a number of ticks over 2147483647 (also of all notes together),
kanji and numbers in the lyrics, lyrics without notes.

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

A note line holds its start, length, pitch name and lyric, followed by the settings that differ
from the defaults. Lines starting with `#` are comments; they and empty lines may also stand before
the first line. A space inside a lyric is written as a no-break space (U+00A0). A tempo outside
10..1000, a note line without a start, a length and a pitch, and a line with a number that does not
fit in 32 bits are left out and reported. The first tempo counts from tick 0, whatever its tick is.
Line ends and other control characters in the title and the voice are written as spaces.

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
| `n = SingRender` | renders the song, gives the number of samples (44100 a second, mono) |
| `ok = SingToWav(file$)` | renders and writes a WAV file (44.1 kHz, 16-bit PCM, mono). When the voice of the song cannot be read, the file is written with the built-in voice, but the result is 0 and `SongError$` says why |
| `SingSaveWav file$` | writes the last render |
| `SingSaveWavFrom file$, seconds` | writes the last render from a time on (the studio plays this) |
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
Bank panel imports WAV files, and so does dropping them on its window.

## The studio

`studio [song.lvx] [--bank folder] [--shot picture.ppm]`

`--shot` draws the window once, saves it as a PPM picture and ends; it works with
`QBNEX_HEADLESS=1`. When `LYRICVOX_STUDIO_LOG=file` is set, the studio writes its last status
line and the song into that file when it closes, so that scripted runs (`QBNEX_INPUT_SCRIPT`)
can be checked.

To play a song, the studio renders it from the cursor into `lyricvox-play.wav` in the temp folder
and plays that file with `_SNDOPEN`.
