' The script format, the notes it makes, tempo and time, and project files.
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM i AS LONG, n AS LONG, t AS STRING, ok AS LONG
SongNew
SongScript "t120 l4 C4 สวัสดี E4 G4:2 | r:8 A3:8. ka >C:16 ki <B3:4+8 ~ Bb3:8 ku F#4:2. ke title=Little_song"
PRINT "notes"; SongNoteCount; " error: "; SongError$; " title: "; SongTitle$
FOR i = 1 TO SongNoteCount
    PRINT SongNoteStart(i); SongNoteLength(i); " "; SongPitchName$(SongNotePitch(i)); SongNotePitch(i); " "; SongNoteLyric$(i)
NEXT
' seconds at 120 beats a minute: a quarter note is half a second
PRINT Ms(SongSeconds(480)); Ms(SongSeconds(1920)); Ms(SongLength); SongTick(1.25#)
' lyrics before or after the notes go to the notes in order
SongNew
SongScript "สวัสดี C4 D4 E4"
PRINT SongNoteLyric$(1); " "; SongNoteLyric$(2); " "; SongNoteLyric$(3)
SongNew
SongScript "C4 D4 E4 sa-ku-ra"
PRINT SongNoteLyric$(1); " "; SongNoteLyric$(2); " "; SongNoteLyric$(3)
' lines, comments, defaults, settings
SongNew
t = "# a comment" + CHR$(10) + "t90 voice=male vel=80 vib=30 port=100 bend=-50 o5 l8" + CHR$(10) + "C D E:4 # more" + CHR$(10) + "t180 vel=100 vib=0 bend=0 F:2 ha na ra"
SongScript t
PRINT SongVoice$; SongNoteCount; SongTempoCount; SongTempoBpm(0); SongTempoBpm(960); SongTempoTick(2)
FOR i = 1 TO SongNoteCount
    PRINT SongPitchName$(SongNotePitch(i)); SongNoteParam(i, "vel"); SongNoteParam(i, "vib"); SongNoteParam(i, "port"); SongNoteParam(i, "bend"); " "; SongNoteLyric$(i)
NEXT
' a tempo change: 960 ticks at 90, then 180
PRINT Ms(SongSeconds(960)); Ms(SongSeconds(1440)); SongTick(SongSeconds(1200))
' mistakes are reported, not fatal
SongNew
SongScript "C4 la la la speed=3"
PRINT SongNoteCount; " "; SongError$
' pitch names
PRINT SongPitchNumber("C4"); SongPitchNumber("A4"); SongPitchNumber("Bb3"); SongPitchNumber("F#5"); SongPitchNumber("H4"); SongPitchNumber("C-1")
PRINT SongPitchName$(0); " "; SongPitchName$(61); " "; SongPitchName$(127)
' the project file: save, load, and the same text again
SongNew
SongScript "t100 seed=7 C4:4 ดี D4:8 か E4:2 ~ gender=1.1"
SongSetParam 2, "vib", 40
SongSetParam 2, "rate", 6
SongTempoAt 960, 140
SongSaveFile "test.lvx"
t = SongText$
PRINT t;
ok = SongLoad("test.lvx")
PRINT "loaded"; ok; SongNoteCount; SongSeed; VoiceGet("gender"); (SongText$ = t)
' a script in a file loads too
i = FREEFILE
OPEN "test.txt" FOR OUTPUT AS #i
PRINT #i, "t60 l2 A3 ら A4 ら"
CLOSE #i
ok = SongLoad("test.txt")
PRINT "script file"; ok; SongNoteCount; Ms(SongLength)
ok = SongLoad("no such file.lvx")
PRINT ok; " "; SongError$
' editing notes
SongNew
n = SongAddNote(960, 480, 64, "b")
n = SongAddNote(0, 480, 60, "a")
SongSort
PRINT SongNoteLyric$(1); SongNoteLyric$(2);
SongSetNote 1, 0, 240, 62
SongSetLyric 1, " x "
SongDeleteNote 2
PRINT SongNoteCount; SongNoteLength(1); SongNotePitch(1); SongNoteLyric$(1)
n = SongLyrics("たのしい", 1)
PRINT n; SongNoteLyric$(1)
SYSTEM

FUNCTION Ms& (s AS DOUBLE)
    Ms& = CLNG(s * 1000)
END FUNCTION
