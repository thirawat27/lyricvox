# lyricvox

A singing voice synthesizer for [QBNex](https://github.com/thirawat27/QBNex). Write a melody with
lyrics in Thai or Japanese (kana or romaji) and lyricvox sings it into a WAV file. It has a voice of
its own, made by formant synthesis, so it needs no recordings. It can also sing with a voicebank:
a folder of WAV files that you record, one for each syllable. Everything is QBNex BASIC, with no
native library.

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

Songs of other programs can be read as well: MIDI, UST (UTAU) and MusicXML, with their lyrics.

A program imports what it needs:

| module | |
|---|---|
| `lyricvox` | songs, tracks, lyrics, voices, voicebanks, WAV files |
| `lyricvox_files` | the same, and MIDI, UST and MusicXML files, lyrics with times (LRC, SRT) |
| `lyricvox_edit` | the same as `lyricvox`, and changing many notes, harmony, `SongCheck$` |

## Install

```sh
qbit install lyricvox           # from the registry
qbit install ./lyricvox         # or from a copy of this repository
```

## Showcase

<p align="center"><img src="docs/images/studio.png" width="760" alt="The studio with the melody above in its piano roll"></p>

The melody at the top of this page, opened in the [`studio`](examples/studio.bas). Its window is made
with [formkit](https://github.com/thirawat27/formkit).

<table align="center">
  <tr>
    <td width="50%" align="center"><a href="docs/images/soundboard.png"><img src="docs/images/soundboard.png" width="100%" alt="soundboard"></a><br><b><a href="examples/soundboard.bas">soundboard</a></b><br>Doorbell, robot, ghost and choir at a click</td>
    <td width="50%" align="center"><a href="docs/images/piano.png"><img src="docs/images/piano.png" width="100%" alt="piano"></a><br><b><a href="examples/piano.bas">piano</a></b><br>Every key is a voice; record and save a tune</td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/images/voice_lab.png"><img src="docs/images/voice_lab.png" width="100%" alt="voice_lab"></a><br><b><a href="examples/voice_lab.bas">voice_lab</a></b><br>One song as a giant, an elf, a robot, at a click</td>
    <td width="50%" align="center"><a href="docs/images/composer.png"><img src="docs/images/composer.png" width="100%" alt="composer"></a><br><b><a href="examples/composer.bas">composer</a></b><br>Click the pitches of three singers, hear it at once</td>
  </tr>
</table>

## Examples

| | |
|---|---|
| [soundboard](examples/soundboard.bas) | twelve sung sounds on a board: a doorbell, an alarm, a robot, a ghost, a choir... Change the voice and the pitch, and save them as WAV files. `qbit install lyricvox formkit` |
| [piano](examples/piano.bas) | a piano whose keys sing, for the mouse and the keyboard. It records a tune and sings it as one song. `qbit install lyricvox formkit` |
| [composer](examples/composer.bas) | makes a song by clicking: rows are pitches, and three singers, one over the other, repeat what is drawn. Saves WAV and a project for the studio. `qbit install lyricvox formkit` |
| [voice_lab](examples/voice_lab.bas) | press a button to hear one song as a giant, an elf, a ghost, a robot..., and four sliders to change the voice. `qbit install lyricvox formkit` |
| [long_song](examples/long_song.bas) | a whole English song of three minutes (new words and tune): two verses, a chorus in two voices, a bridge and a band. `qbit install lyricvox arcadebox` |
| [round](examples/round.bas) | one tune in three voices that come in one after the other, as WAV and MIDI |
| [studio](examples/studio.bas) | the editor: a piano roll, lyrics, note settings, tracks, playback, export, voicebank tools. `qbit install lyricvox formkit` |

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
| `track=Low pan=-30 reverb=20` | a new track with this name and its settings (see [Tracks](#tracks-and-the-mix)) |
| `meter=3/4 section=Chorus` | time signature, name of the part that starts here |
| `loud=0:50,100:120 tune=0:-100,20:0` | loudness (percent) and pitch (cents) along the notes that follow |
| `# ...` | a comment, to the end of the line |
| any other word | lyrics |

The syllables of the lyrics go to the notes in order: the next syllable goes to the next note that
has none. It does not matter where the words stand, so `"C4 D4 E4 สวัสดี"` and
`"สวัสดี C4 D4 E4"` sing the same. Lyrics left over, or a word that is not right (`C4:5`, `l5`,
a tempo outside 10 to 1000), end up in `SongError$`. A track has one voice: a note that starts
while another is still sung ends that one for good.

## Tracks and the mix

```basic
'$IMPORT:'lyricvox_files'            ' SongSaveLyrics, SongSaveMidi
'$IMPORT:'lyricvox_edit'             ' SongHarmony, SongRepeat, SongCheck$
DIM n AS LONG
SongNew
SongScript "t100 l4 C4 D4 E4 F4 G4:2 สวัสดี ครับ ลา"
n = SongHarmony(1, -3, "C")          ' a second voice, a third below
SongTrackSet 1, "pan", -30
SongTrackSet n, "pan", 30
SongTrackSet n, "volume", 60
SongSet "reverb", 25
SongRepeat 0, SongBarTick(3)         ' sings the first two bars again
IF SongCheck$ <> "" THEN PRINT SongCheck$
IF NOT SingToStereoWav("two.wav") THEN PRINT SongError$
IF NOT SongSaveLyrics("two.srt") THEN PRINT SongError$
SongSaveMidi "two.mid"
```

A song can have up to 32 tracks, each with its voice, volume, place between left and right, reverb,
echo, chorus and tone controls. `SongSetBacking "band.wav"` puts a recording under them, and
`SongSet "countin", 1` a bar of clicks before them. All of it is off at first. `SongTranspose`,
`SongQuantize`, `SongCopyRange` and `SongRepeat` change many notes at once, `SongSetCurve` draws
loudness and pitch along a note, and `SongImport` reads the songs of other programs. The
[reference](docs/reference.md) has all of them.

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
recorder on a steady pitch, then import the WAV files on the studio's Bank page or drop them on
its window. Files can be 8, 16, 24 or 32-bit or float, mono or stereo, at any rate.

## The studio

```sh
qbit install lyricvox formkit
qb examples/studio.bas && ./studio song.lvx
```

- Click an empty place to add a note. Drag a note to move it and drag its right end to resize it.
  A right click deletes a note.
- Double-click a note (or press Enter) to type its lyric. Tab moves to the next note. Ctrl+L
  types the lyrics of many notes at once.
- Space plays from the red cursor, which you set by clicking the bar ruler. Ctrl+S saves,
  Ctrl+O opens, Ctrl+E exports, and Ctrl+Z undoes.
- Shift+drag chooses the notes in a box. They are moved together, copied (Ctrl+C, Ctrl+V), repeated
  (Ctrl+D) and put on the grid (Ctrl+Q). Ctrl+Y does again what was undone.
- Ctrl+T changes the tempo from the red line on, Ctrl+M the time signature, and Ctrl+K names a
  section. Drag over the bar numbers and press Loop to hear a part again and again.
- The Tracks page has more voices, their volume and place, harmony, a backing file, count-in and
  metronome.
- Open reads projects, MIDI, UST and MusicXML. Export writes WAV, MIDI and lyrics (LRC, SRT).
- Unsaved work is asked about before it is lost, and a copy of it is kept every minute.
- View changes the colours (dark, light).
- The mouse wheel scrolls, Shift+wheel scrolls in time, Ctrl+wheel zooms, and F1 shows all keys.
- The orange line is the pitch that will be sung, with its glides and vibrato.

formkit draws the window and the lyrics with the fonts of the system. Kana are drawn with a font
that has them: MS Gothic, Yu Gothic, Meiryo or MS Mincho on Windows, Arial Unicode or Hiragino on
macOS, and Noto CJK, Takao, VL Gothic or IPA Gothic on Linux. Without such a font the piano roll
shows the romaji of the lyric instead.

## Limits

- It sings Thai and Japanese (kana, romaji). There is no English spelling; write such words in kana,
  romaji or phonemes. Kanji are not read.
- A track sings one note at a time, a song has up to 32 tracks, and pitches are
  MIDI notes 0 to 127.
- A song is rendered as a whole, in memory: about 12 MB for each minute, and up to
  50 MB with tracks and effects. It is not made live while it plays.
- The sound is 44100 Hz, 16-bit. Voicebanks hold one sample for each syllable.
- `.mxl` files, repeats in MusicXML and the pitch bends of UST and MIDI files are not read.
- QBNex cannot record sound.

## Tests

```sh
cd QBNex
cargo run --locked --release -p qbnex-conformance -- --qb "$PWD/qb" --cases ../lyricvox/tests/cases
```

The tests cover Thai and Japanese splitting and phonemes, scripts, project files and tempo
maps. They render songs and measure them: the pitch of every note by autocorrelation and by
zero crossings, vibrato, glides, bends, note timing, loudness, a sample-for-sample identical
result for the same seed, and the WAV header. The voicebank test makes a bank, analyses it,
sings with it and measures the pitch of every note. Other cases read and write MIDI, UST, MusicXML,
LRC and SRT, and measure the mix. One case uses qbtest and arcadebox: `qbit install qbtest arcadebox`.

## License

MIT
