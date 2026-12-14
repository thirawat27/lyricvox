' Sings a song file - a project saved by the studio (.lvx) or a script in
' the text format - into a WAV file, from the command line:
'
'   sing_file song.lvx song.wav
'   sing_file tune.txt              (writes tune.wav)
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM src AS STRING, dest AS STRING, p AS LONG

src = COMMAND$(1): dest = COMMAND$(2)
IF src = "" THEN PRINT "usage: sing_file <song.lvx or script.txt> [out.wav]": SYSTEM 1
IF dest = "" THEN
    p = _INSTRREV(src, ".")
    IF p > _INSTRREV(src, "/") AND p > _INSTRREV(src, "\") THEN dest = LEFT$(src, p - 1) + ".wav" ELSE dest = src + ".wav"
END IF
IF NOT SongLoad(src) THEN PRINT SongError$: SYSTEM 1
IF SongError$ <> "" THEN PRINT "warning: "; SongError$
PRINT SongNoteCount; "notes,"; CLNG(SongLength * 10) / 10; "seconds, voice "; SongVoice$
IF NOT SingToWav(dest) THEN PRINT SongError$: SYSTEM 1
IF SingMissing$ <> "" THEN PRINT "not in the voicebank (sung with a vowel): "; SingMissing$
PRINT "wrote "; dest
SYSTEM
