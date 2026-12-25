' Sings a song file into a WAV file, from the command line. It reads a project
' saved by the studio (.lvx), a script in the text format, and songs of other
' programs: MIDI (.mid), UTAU (.ust) and MusicXML.
'
'   sing_file song.lvx song.wav
'   sing_file tune.txt              (writes tune.wav)
'   sing_file tune.mid tune.srt     (.lrc, .srt, .txt: the lyrics with their times)
'   sing_file tune.ust tune.mid     (.mid: a MIDI file, .lvx: a project)
'$IMPORT:'lyricvox_files'
$CONSOLE:ONLY
DIM src AS STRING, dest AS STRING, p AS LONG, ok AS LONG

src = COMMAND$(1): dest = COMMAND$(2)
IF src = "" THEN PRINT "usage: sing_file <song> [out.wav]": SYSTEM 1
IF dest = "" THEN
    p = _INSTRREV(src, ".")
    IF p > _INSTRREV(src, "/") AND p > _INSTRREV(src, "\") THEN dest = LEFT$(src, p - 1) + ".wav" ELSE dest = src + ".wav"
END IF
IF NOT SongImport(src) THEN PRINT SongError$: SYSTEM 1
IF SongError$ <> "" THEN PRINT "warning: "; SongError$
IF SongImportReport$ <> "" THEN PRINT "left out: "; SongImportReport$
PRINT SongNoteCount; "notes,"; CLNG(SongLength * 10) / 10; "seconds, voice "; SongVoice$
SELECT CASE LCASE$(RIGHT$(dest, 4))
    CASE ".lrc", ".srt", ".txt": ok = SongSaveLyrics(dest)
    CASE ".mid": SongSaveMidi dest: ok = (SongError$ = "")
    CASE ".lvx": SongSaveFile dest: ok = (SongError$ = "")
    CASE ELSE
        ' several tracks have a place between left and right
        IF SongTrackCount > 1 THEN ok = SingToStereoWav(dest) ELSE ok = SingToWav(dest)
END SELECT
IF NOT ok THEN PRINT SongError$: SYSTEM 1
IF SingMissing$ <> "" THEN PRINT "not in the voicebank (sung with a vowel): "; SingMissing$
PRINT "wrote "; dest
SYSTEM
