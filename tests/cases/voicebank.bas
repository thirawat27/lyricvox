' A voicebank made here: six syllables sung by the built-in male voice on A3
' are saved as WAV files and put into a folder with VoiceBankAddSample, which
' works out their timing. Then a song is sung with it: every note must come
' out on its own pitch (the samples are all on A3) and as long as the note.
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM d AS STRING, s AS STRING, a AS STRING, k AS LONG, n AS LONG, i AS LONG, t AS STRING
DIM t0 AS DOUBLE, t1 AS DOUBLE, f AS DOUBLE, ln AS DOUBLE
d = "testbank"
s = "a ka sa ma ra i"
VoiceBankWriteList d, s + " ko"
PRINT "missing before:"; " "; VoiceBankMissing$(d)
FOR k = 1 TO 6
    a = Item$(s, k)
    SongNew
    SongSetVoice "male"
    SongScript "t60 vib=0 r:8 A3:4 " + a
    n = SingRender
    SingSaveWav "take_" + a + ".wav"
    PRINT a; ": added "; VoiceBankAddSample(d, a, "take_" + a + ".wav"); ", file there "; _FILEEXISTS(d + "/" + a + ".wav")
NEXT
PRINT "missing after: "; VoiceBankMissing$(d)
PRINT "not a sound: "; VoiceBankAddSample(d, "ko", "nothing.wav"); " "; SongError$

' the timing found in each sample (milliseconds), against what it should be:
' the syllable starts .5 s in, the vowel a little after, a consonant first
t = ReadAll$(d + "/voice.txt")
PRINT LEFT$(t, INSTR(t, CHR$(10)) - 1)
FOR k = 1 TO 6
    a = Item$(s, k)
    i = INSTR(t, CHR$(10) + a + " = ")
    ln = 0: IF i THEN ln = 1
    PRINT a; " line"; ln; " offset "; Within$(Part(t, i, 2), 380, 500); ", vowel "; Within$(Part(t, i, 5) + Part(t, i, 2), 440, 600); ", consonant part "; Within$(Part(t, i, 3) - Part(t, i, 5), 0, 80);
    PRINT ", vowel after the start "; Part(t, i, 5) > 0 OR a = "a" OR a = "i"
NEXT

PRINT "loaded"; VoiceBankLoad(d); VoiceBankCount; " "; VoiceBankName$; " "; VoiceBankAlias$(2)
PRINT "the pitch of ka: "; Within$(VoiceBankPitch("ka"), 215, 225)

' a song with it
SongNew
SongSetVoice d
SongScript "t100 vib=0 l4 C4 ka D4 sa E4 ma G4:2 ra A3 a ~ F4 i D4 ni C5 ko"
n = SingRender
PRINT "rendered"; n; ", missing: "; SingMissing$
FOR i = 1 TO SongNoteCount
    t0 = SongSeconds(SongNoteStart(i)): t1 = SongSeconds(SongNoteStart(i) + SongNoteLength(i))
    f = 440 * 2 ^ ((SongNotePitch(i) - 69) / 12)
    PRINT SongNoteLyric$(i); " "; SongPitchName$(SongNotePitch(i)); ": pitch "; Within$(SingMeasurePitch(t0 + .08, t1 - .08) / f, .99, 1.01); ", sound to the end "; Within$(SingMeasureLevel(t1 - .1, t1 - .02), .02, 10)
NEXT

' VoiceBankAnalyze: a WAV dropped into the folder with no line yet
SongNew
SongSetVoice "male"
SongScript "t60 vib=0 r:8 A3:4 ko"
n = SingRender
SingSaveWav d + "/ko.wav"
PRINT "analyzed"; VoiceBankAnalyze(d); "missing now: "; VoiceBankMissing$(d); "."
SongNew
SongSetVoice d
SongScript "t100 C5:2 ko"
n = SingRender
PRINT "ko: "; Within$(SingMeasurePitch(.1, .5) / 523.2511, .99, 1.01); ", missing: "; SingMissing$; "."
' a voice that is not there
SongNew
SongSetVoice "no such folder"
SongScript "C4 a"
n = SingRender
PRINT n; " "; SongError$
SYSTEM

FUNCTION Item$ (s AS STRING, k AS LONG)
    DIM t AS STRING, i AS LONG, p AS LONG
    t = LTRIM$(s) + " "
    FOR i = 1 TO k - 1
        p = INSTR(t, " ")
        t = LTRIM$(MID$(t, p + 1))
    NEXT
    Item$ = LEFT$(t, INSTR(t, " ") - 1)
END FUNCTION

FUNCTION ReadAll$ (file AS STRING)
    DIM f AS LONG, b AS STRING
    f = FREEFILE
    OPEN file FOR BINARY AS #f
    b = SPACE$(LOF(f))
    GET #f, 1, b
    CLOSE #f
    ReadAll$ = b
END FUNCTION

' Field k of the line of voice.txt that starts at i (1 = the alias).
FUNCTION Part# (t AS STRING, i AS LONG, k AS LONG)
    DIM line1 AS STRING
    IF i = 0 THEN EXIT FUNCTION
    line1 = MID$(t, i + 1, INSTR(i + 1, t, CHR$(10)) - i - 1)
    line1 = MID$(line1, INSTR(line1, "=") + 1)
    Part# = VAL(Item$(line1, k))
END FUNCTION

FUNCTION Within$ (v AS DOUBLE, a AS DOUBLE, b AS DOUBLE)
    IF v >= a AND v <= b THEN Within$ = "ok" ELSE Within$ = "OFF (" + STR$(v) + ")"
END FUNCTION
