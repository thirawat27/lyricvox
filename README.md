# lyricvox

A singing voice synthesizer for [QBNex](https://github.com/thirawat27/QBNex). Write a melody with
lyrics in Thai or Japanese (kana or romaji) and lyricvox sings it into a WAV file. It has a voice of
its own, made by formant synthesis, so it needs no recordings. It can also sing with a voicebank:
a folder of WAV files that you record, one for each syllable. Everything is QBNex BASIC: one
module, no native library.

[ภาษาไทย](README.th.md)

```basic
'$IMPORT:'lyricvox'
SongNew
SongScript "t100 voice=female l4 C4 D4 E4 สวัสดี G4:2 ครับ | G4 sa E4 ku C4:2 ra"
IF SingToWav("hello.wav") THEN PRINT "done" ELSE PRINT SongError$
```

There are three ways to write a song:

- **the studio** (`examples/studio.bas`): a piano roll in a window. You draw notes with the
  mouse, type lyrics under them, set the vibrato, glide, bend and loudness of each note, play the
  song and export it.
- **a script**: a line of text such as `"t120 l8 C4 D E:4 สวัส ดี"`, from BASIC or from a file.
- **a project file** (`.lvx`): the plain text file the studio saves. Programs can load it too.

## Install

```sh
qbit install lyricvox           # from the registry
qbit install ./lyricvox         # or from a copy of this repository
```

## Showcase

<p align="center"><img src="docs/images/studio.png" width="760" alt="The studio with the melody above in its piano roll"></p>

The melody at the top of this page, opened in the [`studio`](examples/studio.bas).

## Examples

| | |
|---|---|
| [studio](examples/studio.bas) | the editor: a piano roll, lyrics, note settings, playback, WAV export, voicebank tools |
| [thai_song](examples/thai_song.bas) | a short Thai song (new words and tune), sung by the female voice |
| [japanese_song](examples/japanese_song.bas) | a short Japanese song in kana and romaji, sung by the child voice |
| [voicebank_demo](examples/voicebank_demo.bas) | makes a voicebank of 25 syllables, then sings a tune with it |
| [sing_file](examples/sing_file.bas) | `sing_file song.lvx out.wav`: sings a project or script file from the command line |

## The script

```basic
SongScript "t96 l8 o4 E G A:4 A G E E:4. | ฟ้า ใส ใส ลม พัด เบา เบา"
SongScript "t112 voice=child F G A C5 A:4 G:4 | あさのひかり"
```

| word | meaning |
|---|---|
| `t120` | tempo, in beats a minute, from here on |
| `l4`, `l8.` | the length of the notes that follow: `1 2 4 8 16 32 64`, dots, triplets `3 6 12 24` |
| `o5`, `>`, `<` | the octave of notes written without one; one up, one down (`>C` works as well) |
| `C4`, `F#4:8`, `Bb3:2+8`, `E:4.`, `D5:480t` | a note: a capital letter, `#` or `b`, an octave, `:` and a length (lengths add up with `+`; `480t` is ticks) |
| `r`, `r:2` | a rest |
| `\|` | a bar line, only for the eye |
| `vel=90 vib=30 rate=5 delay=.3 port=80 bend=-100` | settings for the notes that follow |
| `voice=male title=My_song seed=3 gender=1.1 breath=.2 volume=90 tone=.5` | settings for the song (`_` is a space in a title) |
| `# ...` | a comment, to the end of the line |
| any other word | lyrics |

The syllables of the lyrics go to the notes in order: the next syllable goes to the next note that
has none. It does not matter where the words stand, so `"C4 D4 E4 สวัสดี"` and
`"สวัสดี C4 D4 E4"` sing the same. Lyrics left over, or a word that is not right (`C4:5`, `l5`,
a tempo outside 10 to 1000), end up in `SongError$`. A song has one voice: a note that starts
while another is still sung ends that one for good.

## Lyrics

**Thai** is split into syllables by its spelling: `สวัสดี` gives `ส วัส ดี`, `ความรัก` gives
`ความ รัก`. Each syllable becomes an initial consonant (clusters such as `คร` and `กล`
included), a vowel that is short or long, and a final consonant: `ครับ` is `kh r a p` and `เพลง`
is `ph l e: N`. The melody sets the pitch, and the tone of each syllable (from its spelling,
`SingTone`) adds a short slide into the note and out of it, up to 2.2 semitones.
`VoiceSet "tone", 0` turns the slides off and 2 doubles them. The vowel length stays. Spelling
does not always show where a syllable ends (`ขนม` is `ข นม`). When the split is wrong, write the
syllables yourself: spaces and hyphens part them (`สวัส-ดี`).

**Japanese** kana is split into morae. A small `ゃ ゅ ょ ぁ ぃ...` or a small `っ` stays with
the kana before it, while `ん` and `ー` are morae of their own. `きって` gives `きっ て`, and
`らーめん` gives `ら ー め ん`. Romaji works the same way: `konnichiwa`, `kitte`, `shin'ya`.
The phonemes are `k a`, `ch i`, `ts u`, `N` for `ん`, and `Q` for a small `っ`, a stop with no
sound at the end of the mora.

On any note, `~` or `ー` holds the vowel of the note before it. `[k.a:.N]` writes the phonemes
exactly, without reading the spelling. `SingSplit$`, `SingPhonemes$` and `SingRomaji$` show
what lyricvox reads.

## The built-in voices

`female`, `male` and `child` are made from formulas, with no recordings. The source is a
Rosenberg glottal pulse with jitter, shimmer, a spectral tilt and breath noise. It goes through a
cascade of five formant resonators (Klatt style) that move smoothly from one phoneme to the next,
with a parallel noise branch for `s`, `sh`, `f` and `h`. Stops are made of a closure, a burst and
an aspiration, and nasals of a low murmur. On top of that come automatic vibrato on long notes,
portamento between notes that touch, bends, and loudness by note velocity. A consonant is sung
before the beat, so the vowel lands on it.

`VoiceSet "gender", 1.1` makes every formant higher or lower. `VoiceSet "breath", .3` changes
how breathy the voice is. `VoiceSet "tone", .5` makes the slides of the Thai tones smaller.

## Voicebanks

A voicebank is a folder with one WAV file for each syllable and a `voice.txt`:

```
# lyricvox voicebank
name = My voice
# alias = file offset consonant length preutterance overlap   (milliseconds)
ka = ka.wav 465 65 1035 35 14
```

`SongSetVoice "myvoice"` sings with it. Each sample is moved to the pitch of the note
(TD-PSOLA: pitch marks, then grains overlapped at the new period). The consonant part keeps its
length and only the vowel is stretched. Notes that touch are crossfaded over the overlap. A lyric
with no sample is sung on its vowel when the bank has it, and `SingMissing$` lists it.

The timing does not have to be written by hand. `VoiceBankAddSample folder, "ka", "take.wav"`
copies a recording into the folder, finds where the sound and the vowel start, and writes the
line. `VoiceBankWriteList` writes the list of syllables to record, and `VoiceBankMissing$`
gives the ones still missing. Capital letters are other sounds (`kE` is แก, `ke` is เก), so a file
name has a `_` after each one: `kE_.wav`. Banks with plain names such as `kE.wav` still work.

**QBNex cannot record sound**, because it has no audio input. Record each syllable with any
recorder on a steady pitch, then import the WAV files in the studio's Bank panel or drop them on
its window. Files can be 8, 16, 24 or 32-bit or float, mono or stereo, at any rate.

## The studio

```sh
qb examples/studio.bas && ./studio song.lvx
```

- Click an empty place to add a note. Drag a note to move it and drag its right end to resize it.
  A right click deletes a note.
- Double-click a note (or press Enter) to type its lyric. Tab moves to the next note. Ctrl+L
  types the lyrics of many notes at once.
- Space plays from the red cursor, which you set by clicking the bar ruler. Ctrl+S saves,
  Ctrl+O opens, Ctrl+E exports a WAV, and Ctrl+Z undoes.
- The mouse wheel scrolls, Shift+wheel scrolls in time, Ctrl+wheel zooms, and F1 shows all keys.
- The orange line is the pitch that will be sung, with its glides and vibrato.

Thai and Japanese lyrics are drawn with the system's fonts. On Windows these are Leelawadee UI or
Tahoma with MS Gothic or Yu Gothic. On macOS they are Tahoma or Ayuthaya with Arial Unicode or
Hiragino. On Linux they are Noto Sans Thai or the TLWG fonts (Garuda, Loma, Waree) with Noto
CJK, Takao, VL Gothic or IPA Gothic. Without such a font the studio shows the romaji of the lyric
instead. QBNex draws no complex script shaping, so the studio places Thai vowel and tone marks
itself.

## Tests

```sh
cd QBNex
cargo run --locked --release -p qbnex-conformance -- --qb "$PWD/qb" --cases ../lyricvox/tests/cases
```

The tests cover Thai and Japanese splitting and phonemes, scripts, project files and tempo
maps. They render songs and measure them: the pitch of every note by autocorrelation and by
zero crossings, vibrato, glides, bends, note timing, loudness, a sample-for-sample identical
result for the same seed, and the WAV header. The voicebank test makes a bank, analyses it,
sings with it and measures the pitch of every note.

## License

MIT
