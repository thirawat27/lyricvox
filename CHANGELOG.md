# Changelog

All notable changes to lyricvox. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-31

### Added

- Tracks: up to 32, each with a voice, volume, place (`pan`), mute, solo, reverb, echo, chorus and tone controls (`SongAddTrack`, `SongTrackSet`), in scripts with `track=`.
- Mixing in stereo (`SingToStereoWav`, `SingTrackToWav`), a backing WAV file (`SongSetBacking`), a metronome, count-in and fades (`SongSet`).
- Time signatures and sections (`SongMeterAt`, `SongSection`, `SongBar`), and curves of loudness and pitch along a note (`SongSetCurve`).
- Module `lyricvox_files`: reads MIDI, UST and MusicXML files (`SongImport`), writes MIDI files and lyrics with their times (LRC, SRT).
- Module `lyricvox_edit`: transposing, quantizing, copying and repeating parts, harmony, splitting chords, and `SongCheck$`, which lists what may not sound as meant.
- `SingSaveWavFrom` takes a second time, to write a part of the song.
- The studio: a window made with formkit, tracks, choosing many notes, copy and paste, redo, a loop, light colours, import and export, and a copy of unsaved work.
- Examples `karaoke` and `long_song`, a whole song of three minutes with a band. `sing_file` reads songs of other programs and writes lyrics with times.

### Changed

- Faster: a render by about a quarter, `SingPlan` about four times. A three-minute song needs half the memory. Loading and singing with a voicebank of thousands of samples no longer slows down with their number. The samples are the same.
- The studio needs the package formkit: `qbit install lyricvox formkit`.
- The examples `thai_song`, `japanese_song` and `voicebank_demo` are gone; `long_song` takes their place.

### Fixed

- The compile warning about an unused variable in the module.
- A project file: a pitch that is not one (`Czz`, `C4:4`) is reported in `SongError$`; it was sung as the lowest note. A pitch below 0 or above 131 is read back as it was saved.
- A voicebank with a very large preutterance or overlap in `voice.txt` no longer stops the program with error 6.
- A `&H` number that is too long, in a project file, a script, a MusicXML file or `voice.txt`, counts as 0; it stopped the program with error 6.
- A song of more than four hours (a wrong number in a project file) is not rendered, and `SongError$` says so; the program stopped with error 7, out of memory.

### Upgrading

- Programs and project files made for 0.2.0 work as they are. A project that uses the new settings is not fully read by 0.2.0.

## [0.2.0] - 2026-12-23

### Added

- Thai tones: a note slides by the tone of its syllable (`VoiceSet "tone"`, `SingTone`).
- Mistakes in scripts and project files are reported in `SongError$`.

### Changed

- Clearer vowels and consonants of the built-in voices.
- `SongSave` is now `SongSaveFile`: arcadebox has a statement of the old name.
- `SingToWav` gives 0 when the voice cannot be read.

## [0.1.0] - 2026-12-14

First release: the built-in voices, voicebanks, Thai and Japanese lyrics, scripts, project files and the studio.
