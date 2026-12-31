' Edge cases: seeds, mistakes in scripts and project files, WAV files with odd
' headers, voicebanks with odd numbers and names, folders that are not there.
' Every sound file is made here.
'$IMPORT:'lyricvox'
'$IMPORT:'lyricvox_files'
$CONSOLE:ONLY
DIM i AS LONG, k AS LONG, n AS LONG, ok AS LONG, t AS STRING, s AS STRING, nl AS STRING, d AS STRING
DIM pcm AS STRING, fmt AS STRING, bad AS LONG, x AS SINGLE, tm AS DOUBLE
nl = CHR$(10)

PRINT "-- seeds"
FOR k = 1 TO 6
    n = VAL(MID$("1          -1         -1000      -123456    2147483600 -2147483648", (k - 1) * 11 + 1, 11))
    SongNew
    SongSetSeed n
    SongScript "t60 vib=0 port=0 A3:1 a"
    SingPlan
    t = SongText$
    ok = SongFromText(t)
    PRINT n; " in tune "; ABS(SingCurve(3) - 57) < .3; ", saved and read "; SongSeed = n
NEXT

PRINT "-- scripts"
Script "C4:5 D4 E4 la li"
Script "H4 l5 o12 r:9 C4 la"
Script "t5 C4 a tempo=5000 D4 a"
Script "C4 D4 12 桜ら la"
Script "C4 D4 E4 C-ka la-la"
Script "C4 [k.7] A Bb"
' lengths and numbers that are not right
Script "C4:4+ D4:+4 E4:4... F4:4x8t G4:2.+8 l4... l8+ r:4+ C4 a a"
Script "C4:99999999999t D4:2147483647t+1t seed=99999999999 r:2147483000t E4 F4 a"
PRINT "seed"; SongSeed
PRINT SongPitchNumber(" 4"); SongPitchNumber(" "); SongPitchNumber("C4")

PRINT "-- project files"
Project "# my song" + nl + nl + "  # by me" + nl + "lyricvox 1" + nl + "tempo 0 90" + nl + "note 0 480 C4 ka" + nl
Project "lyricvox 1" + nl + "tempo 0 0" + nl + "note 0 480 C4 a" + nl
Project "lyricvox 1" + nl + "tempo 0 100" + nl + "tempo 480 -5" + nl + "note 0 480 C4 a" + nl
Project "lyricvox 1" + nl + "note 0" + nl + "note 0 480 60 a" + nl
Project "lyricvox 1" + nl + "note 0 x C4 a" + nl
Project "lyricvox 1" + nl + "note 0 480 C4" + nl
Project "lyricvox 1" + nl + "seed 99999999999" + nl + "note 0 480 C4 a" + nl
Project "lyricvox 1" + nl + "tempo 99999999999 90" + nl + "note 0 480 C4 a" + nl
Project "lyricvox 1" + nl + "note 99999999999 480 C4 a" + nl
Project "lyricvox 1" + nl + "note 0 99999999999 C4 a" + nl
Project "lyricvox 1" + nl + "note 2147483647 480 C4 a" + nl
' a pitch that is not one, and pitches without a name
Project "lyricvox 1" + nl + "note 0 480 Czz a" + nl + "note 480 480 C4:4 a" + nl + "note 960 480 D4 a" + nl
SongNew
n = SongAddNote(0, 480, 480, "a"): n = SongAddNote(480, 480, -3, "a"): n = SongAddNote(960, 480, 127, "a")
PRINT SongFromText(SongText$); SongNoteCount; SongNotePitch(1); SongNotePitch(2); SongNotePitch(3); " ["; SongError$; "]"
' seconds are counted from tick 0, wherever the first tempo stands
Times "tempo 1920 90"
Times "tempo 0 5" + nl + "tempo 480 100" + nl + "tempo 960 50"
Times "tempo -960 200" + nl + "tempo -480 60" + nl + "tempo 480 120"
Times "tempo -480 60" + nl + "tempo 0 90"
' a title and a voice of more than one line
SongNew
SongSetTitle "one" + nl + "two" + CHR$(9) + "three" + CHR$(13) + nl + "note 0 480 C4 x"
SongSetVoice "a" + nl + "bank"
t = SongText$
PRINT SongFromText(t); " ["; SongTitle$; "] ["; SongVoice$; "]"; SongNoteCount; (SongText$ = t); " ["; SongError$; "]"
SongNew
n = SongAddNote(0, 480, 60, "ka n")
n = SongAddNote(480, 480, 60, "a" + CHR$(9) + "b")
n = SongAddNote(2000000003, 480, 60, "a_b")
n = SongAddNote(2000000483, 480, 60, "")
SongSaveFile "edges.lvx"
PRINT "["; SongError$; "]"; SongLoad("edges.lvx"); " ["; SongNoteLyric$(1); "] ["; SongNoteLyric$(2); "] ["; SongNoteLyric$(3); "] ["; SongNoteLyric$(4); "]"; SongNoteStart(3)

PRINT "-- numbers too long for VAL"
t = "&H11111111111111111"
Project "lyricvox 1" + nl + "seed " + t + nl + "gender " + t + nl + "note 0 480 C4 a vel=" + t + nl
Script "seed=" + t + " tempo=" + t + " vel=" + t + " pan=" + t + " C4 a"
n = FREEFILE
OPEN "long.musicxml" FOR OUTPUT AS #n
PRINT #n, "<score-partwise><part id='P1'><measure><attributes><divisions>" + t + "</divisions></attributes><note><pitch><step>C</step><octave>" + t + "</octave></pitch><duration>1</duration></note></measure></part></score-partwise>"
CLOSE #n
PRINT SongImport("long.musicxml")
IF NOT _DIREXISTS("longbank") THEN MKDIR "longbank"
OPEN "longbank/voice.txt" FOR OUTPUT AS #n: PRINT #n, "a = a.wav " + t + " 1 1 1 1": CLOSE #n
PRINT VoiceBankLoad("longbank"); SongError$

PRINT "-- sorting"
' equal notes keep their order
SongNew
FOR i = 1 TO 1000
    n = SongAddNote((i * 7919) MOD 101, 10, 60 + (i * 31) MOD 3, LTRIM$(STR$(i)))
NEXT
SongSort
bad = 0
FOR i = 2 TO 1000
    IF SongNoteStart(i - 1) > SongNoteStart(i) THEN bad = bad + 1
    IF SongNoteStart(i - 1) = SongNoteStart(i) THEN
        IF SongNotePitch(i - 1) > SongNotePitch(i) THEN bad = bad + 1
        IF SongNotePitch(i - 1) = SongNotePitch(i) AND VAL(SongNoteLyric$(i - 1)) >= VAL(SongNoteLyric$(i)) THEN bad = bad + 1
    END IF
NEXT
PRINT "out of order:"; bad

PRINT "-- long lyrics"
t = ""
FOR i = 1 TO 90: t = t + "ka": NEXT
SongNew
n = SongAddNote(0, 480, 60, t)
n = SongAddNote(480, 480, 60, "~")
PRINT "sung "; SingRender > 0; " ["; SongError$; "]"

' thirty thousand words: the time grows with their number, not with its square
t = ""
FOR i = 1 TO 3000: t = t + "la  ki ~ [k.a] sa-ku ra ka-ta-na mi so do ": NEXT
SongNew
FOR i = 1 TO 39000: n = SongAddNote(i * 480, 480, 60, ""): NEXT
tm = TIMER(.001)
n = SongLyrics(t, 1)
PRINT "words: "; SingSyllables(t); n; " "; SongNoteLyric$(4); " "; SongNoteLyric$(5); " "; SongNoteLyric$(38999); " "; SongNoteLyric$(39000); ", quick: "; TIMER(.001) - tm < 10

PRINT "-- longer than four hours"
FOR i = 1 TO 2
    SongNew
    n = SongAddNote(0, 480, 60, "a"): n = SongAddNote(VAL(MID$("-9999999901999999999", i * 10 - 9, 10)), 480, 60, "a")
    PRINT SingToWav("edges.wav"); " "; SongError$; SingSampleCount
    SingPlan: PRINT SongError$; SingCurve(.2)
NEXT

PRINT "-- a voice that is not there"
SongNew
SongScript "voice=femal C4 a"
PRINT SingToWav("edges.wav"); " "; SongError$
SongSetVoice "female"
PRINT SingToWav("edges.wav"); " ["; SongError$; "]"

PRINT "-- WAV files"
' half a second of 220 Hz, 16-bit mono
FOR i = 0 TO 22049
    pcm = pcm + MKI$(CLNG(16000 * SIN(6.283185307179586# * 220 * i / 44100)))
NEXT
fmt = "fmt " + MKL$(16) + MKI$(1) + MKI$(1) + MKL$(44100) + MKL$(88200) + MKI$(2) + MKI$(16)
Wav "good", 0, fmt + "data" + MKL$(LEN(pcm)) + pcm
Wav "data size 0, not finished", 36 - 44 - LEN(pcm), fmt + "data" + MKL$(0) + pcm
Wav "data size -1", 0, fmt + "data" + MKL$(-1) + pcm
Wav "cut short", 0, fmt + "data" + MKL$(LEN(pcm)) + LEFT$(pcm, 20000)
Wav "chunk of 2 GB before the data", 0, fmt + "junk" + MKL$(2147483647) + "data" + MKL$(LEN(pcm)) + pcm
Wav "short fmt", 0, "fmt " + MKL$(4) + MKI$(1) + MKI$(1) + "data" + MKL$(LEN(pcm)) + pcm
Wav "fmt at the end", 0, "junk" + MKL$(20) + SPACE$(20) + "fmt " + MKL$(16)
s = LEFT$(pcm, 0)
FOR i = 0 TO 22049
    x = .5 * SIN(6.283185307179586# * 220 * i / 44100)
    ' &H7FC00000 is not a number, &H7F800000 is infinite
    IF i = 9000 THEN
        s = s + MKL$(&H7FC00000&)
    ELSEIF i = 9001 THEN
        s = s + MKL$(&H7F800000&)
    ELSE
        s = s + MKS$(x)
    END IF
NEXT
Wav "float with NaN and infinity", 0, "fmt " + MKL$(16) + MKI$(3) + MKI$(1) + MKL$(44100) + MKL$(176400) + MKI$(4) + MKI$(32) + "data" + MKL$(LEN(s)) + s

PRINT "-- names that differ in capitals"
WriteAll "low.wav", Riff$(0, fmt + "data" + MKL$(LEN(pcm)) + pcm)
s = ""
FOR i = 0 TO 22049
    s = s + MKI$(CLNG(16000 * SIN(6.283185307179586# * 440 * i / 44100)))
NEXT
WriteAll "high.wav", Riff$(0, fmt + "data" + MKL$(LEN(s)) + s)
d = "edgebank"
PRINT SingAlias$("แก"); " "; SingAlias$("เก"); VoiceBankAddSample(d, "ke", "low.wav"); VoiceBankAddSample(d, "kE", "high.wav"); VoiceBankLoad(d); VoiceBankCount
PRINT "ke"; CLNG(VoiceBankPitch("ke")); "kE"; CLNG(VoiceBankPitch("kE")); " "; _FILEEXISTS(d + "/ke.wav"); _FILEEXISTS(d + "/kE_.wav")
' a bank made before: kE.wav is the recording of kE
d = "oldbank"
MKDIR d
WriteAll d + "/kE.wav", ReadAll$("high.wav")
WriteAll d + "/voice.txt", "name = Old" + nl + "kE = kE.wav 0 50 0 20 10" + nl
PRINT VoiceBankLoad(d); " "; VoiceBankName$; CLNG(VoiceBankPitch("kE"));
PRINT VoiceBankAddSample(d, "ke", "low.wav"); VoiceBankLoad(d);
PRINT "ke"; CLNG(VoiceBankPitch("ke")); "kE"; CLNG(VoiceBankPitch("kE"))
' recordings put into the folder by hand, with the new name and the old one
WriteAll d + "/no.wav", ReadAll$("low.wav")
WriteAll d + "/nO_.wav", ReadAll$("high.wav")
WriteAll d + "/mE.wav", ReadAll$("high.wav")
VoiceBankWriteList d, "no nO mE ra"
PRINT "analyzed"; VoiceBankAnalyze(d); "["; SongError$; "]"; VoiceBankLoad(d); "no"; CLNG(VoiceBankPitch("no")); "nO"; CLNG(VoiceBankPitch("nO")); "mE"; CLNG(VoiceBankPitch("mE"))

PRINT "-- numbers outside the file"
FOR k = 1 TO 6
    s = LTRIM$(RTRIM$(MID$("-20 100 0 50 10        900 100 0 50 10        0 99999999 0 50 10     0 -50 -7 20 10         1E+12 1E+12 1E+12 0 0  0 50 0 -1E+12 1E+300   ", (k - 1) * 23 + 1, 23)))
    WriteAll d + "/voice.txt", "kE = kE.wav " + s + nl
    ok = VoiceBankLoad(d)
    SongNew
    SongSetVoice d
    n = SongAddNote(0, 480, 60, "kE")
    PRINT s; ": "; SingRender > 0; " missing ["; SingMissing$; "] ["; SongError$; "]"
NEXT

PRINT "-- what cannot be written or read"
SongSaveFile "no_dir/x.lvx": PRINT SongError$
PRINT SingToWav("no_dir/x.wav"); " "; SongError$
VoiceBankWriteList "no_dir/bank", "ka": PRINT SongError$
PRINT VoiceBankAddSample("no_dir/bank", "ka", "low.wav"); " "; SongError$
PRINT VoiceBankAddSample("edgebank", "k?a", "low.wav"); " "; SongError$
PRINT VoiceBankAddSample("edgebank", "k a", "low.wav"); " "; SongError$
PRINT VoiceBankAddSample("edgebank", "../ka", "low.wav"); " "; SongError$
WriteAll "edgebank/voice.txt", "name = Empty" + nl
PRINT VoiceBankLoad("edgebank"); " "; SongError$
SongNew
SongSetVoice "edgebank"
SongScript "C4 a"
FOR k = 1 TO 2
    n = SingRender: PRINT SongError$ ' (the second time too)
NEXT
SYSTEM

SUB Script (t AS STRING)
    DIM i AS LONG
    SongNew
    SongScript t
    PRINT t; " ->"; SongNoteCount; "at"; SongTempoBpm(0); "bpm:";
    FOR i = 1 TO SongNoteCount: PRINT " "; SongPitchName$(SongNotePitch(i)); "="; SongNoteLyric$(i);: NEXT
    PRINT " ["; SongError$; "]"
END SUB

SUB Project (t AS STRING)
    DIM ok AS LONG
    ok = SongFromText(t)
    PRINT ok; SongNoteCount; SongTempoCount; SongTempoBpm(0); " ["; SongError$; "]"
END SUB

' A project with these lines of tempo: the seconds at ticks 0, 480 and 960.
SUB Times (tempos AS STRING)
    DIM ok AS LONG
    ok = SongFromText("lyricvox 1" + CHR$(10) + tempos + CHR$(10) + "note 0 480 C4 a")
    PRINT ok; SongTempoCount; SongTempoBpm(0); CLNG(SongSeconds(0) * 1000); CLNG(SongSeconds(480) * 1000); CLNG(SongSeconds(960) * 1000); SongTick(0); CLNG(SongLength * 1000)
END SUB

' A WAV file as a string; dif is added to the size in its header.
FUNCTION Riff$ (dif AS LONG, chunks AS STRING)
    Riff$ = "RIFF" + MKL$(4 + LEN(chunks) + dif) + "WAVE" + chunks
END FUNCTION

' Is the WAV read, and does it keep its pitch?
SUB Wav (what AS STRING, dif AS LONG, chunks AS STRING)
    DIM ok AS LONG, hz AS DOUBLE
    WriteAll "edges.wav", Riff$(dif, chunks)
    ok = VoiceBankAddSample("wavbank", "a", "edges.wav")
    PRINT what; ":"; ok;
    IF ok THEN
        ok = VoiceBankLoad("wavbank")
        hz = VoiceBankPitch("a")
        PRINT CLNG(hz)
    ELSE
        PRINT " "; SongError$
    END IF
END SUB

SUB WriteAll (file AS STRING, b AS STRING)
    DIM f AS LONG
    f = FREEFILE
    OPEN file FOR OUTPUT AS #f: CLOSE #f
    OPEN file FOR BINARY AS #f
    PUT #f, 1, b
    CLOSE #f
END SUB

FUNCTION ReadAll$ (file AS STRING)
    DIM f AS LONG, b AS STRING
    f = FREEFILE
    OPEN file FOR BINARY AS #f
    b = SPACE$(LOF(f))
    GET #f, 1, b
    CLOSE #f
    ReadAll$ = b
END FUNCTION
