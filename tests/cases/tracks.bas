' Tracks, settings, time signatures, sections, curves, and the project file that
' holds them; the script words for them; changing many notes; harmony; checks.
'$IMPORT:'lyricvox_edit'
$CONSOLE:ONLY
DIM i AS LONG, n AS LONG, ok AS LONG, t AS STRING, nl AS STRING
nl = CHR$(10)

PRINT "-- a script with tracks"
SongNew
SongScript "t100 meter=3/4 section=Verse l4 C4 D4 E4 สวัสดี track=Low voice=male pan=-40 reverb=20 gender=.9 l4 A3 B3 C4 ra ra ra track=1 F4 la"
PRINT SongTrackCount; SongTrackName$(2); " "; SongTrackVoice$(1); " "; SongTrackVoice$(2); SongTrackGet(2, "pan"); SongTrackGet(2, "reverb"); VoiceGet("gender"); SongError$
Notes
SongUseTrack 1
SongScript "G4 ka"
PRINT "track 1 goes on at"; SongNoteStart(SongNoteCount); "track"; SongNoteTrack(SongNoteCount)
SongNew
SongScript "C4 la la la track=Two D4 track= E4 meter=5/7 loud=0:x"
PRINT SongError$

PRINT "-- the project file"
SongNew
SongScript "t100 l4 C4 D4 loud=0:50,100:120 E4 tune=0:-100,20:0 loud= F4 a a a a"
SongSetTrackName 1, "Lead"
n = SongAddTrack("เสียง ต่ำ", "male")
SongTrackSet n, "pan", -30.5
SongTrackSet n, "gender", .85
SongTrackSet n, "volume", 999
i = SongAddNote(0, 960, 48, "ลา")
SongMeterAt 0, 6, 8
SongMeterAt 2880, 3, 4
SongSection 0, "Verse 1"
SongSection 2880, "ท่อนฮุก"
SongSet "reverb", 25
SongSet "countin", 2.9
SongSet "tone", .5
PRINT SongSetBacking("no such band.wav", 80, -1.5); " "; SongError$
t = SongText$
PRINT t;
PRINT SongFromText(t); (SongText$ = t); SongTrackCount; SongTrackNow; " "; SongTrackName$(2); " "; SongTrackVoice$(2); SongBackingStart; SongGet("countin")

PRINT "-- lines that are wrong"
Bad "meter 0 5/7"
Bad "meter x 3/4"
Bad "track 33 Too many"
Bad "trackset 2 loudness 3"
Bad "set pan 3"
Bad "section 0"
Bad "backing 100 0"
Bad "note 0 480 C4 a track=99"
Bad "note 0 480 C4 a loud=50"

PRINT "-- settings"
SongNew
SongTrackSet 1, "mute", 5: SongTrackSet 1, "breath", -7: SongTrackSet 1, "tone", 9: SongTrackSet 1, "echotime", 1
PRINT SongTrackGet(1, "mute"); SongTrackGet(1, "breath"); SongTrackGet(1, "tone"); SongTrackGet(1, "echotime"); SongTrackGet(9, "pan"); " ["; SongError$; "]"
SongTrackSet 1, "fadein", 3: PRINT SongError$
SongSet "pan", 3: PRINT SongError$
FOR i = 2 TO 40: n = SongAddTrack("t" + LTRIM$(STR$(i))): NEXT
PRINT SongTrackCount; n; " "; SongError$

PRINT "-- a track is deleted"
SongNew
SongScript "C4 a track=B voice=child D4 b track=C E4 c F4 d"
SongDeleteTrack 1
PRINT SongTrackCount; SongTrackNow; SongTrackName$(1); " "; SongVoice$; SongNoteCount; SongNoteTrack(1); SongNoteTrack(2); SongNoteLyric$(3)
SongDeleteTrack 2: SongDeleteTrack 1
PRINT SongTrackCount; SongNoteCount; "["; SongTrackName$(1); "]"

PRINT "-- bars"
SongNew
SongMeter 3, 4
SongMeterAt 2880, 6, 8
SongMeterAt 4000, 4, 4 ' in the middle of a bar: a new bar starts
PRINT SongBar(0); SongBar(1439); SongBar(1440); SongBar(2880); SongBar(3999); SongBar(4000); SongBar(5920); SongBar(-1)
PRINT SongBarTick(1); SongBarTick(2); SongBarTick(3); SongBarTick(4); SongBarTick(5); SongMeterBeats(3000); SongMeterUnit(3000); SongMeterCount
SongMeterAt 0, 0, 4: SongMeterAt 0, 4, 3: SongMeterAt -480, 4, 4
PRINT SongMeterBeats(0); SongMeterUnit(0); SongMeterCount

PRINT "-- sections"
SongSection 1920, "B": SongSection 0, "A": SongSection 960, "x": SongSection 960, "": SongSection 1920, "Chorus"
i = SongAddNote(1920, 1000, 60, "a")
FOR i = 1 TO SongSectionCount: PRINT SongSectionName$(i); SongSectionTick(i); SongSectionEnd(i);: NEXT
PRINT

PRINT "-- many notes"
Tune
SongTranspose 0, 960, 12: Pitches
SongTranspose 0, 99999, -200: Pitches
SongTranspose 0, 99999, 2000000000: Pitches
SongNew
i = SongAddNote(55, 100, 60, "a"): i = SongAddNote(130, 5, 62, "b"): i = SongAddNote(475, 490, 64, "c"): i = SongAddNote(5000, 7, 64, "far")
SongQuantize 0, 4000, 120: SongQuantize 0, 9999, 0
Notes
Tune
SongTempoAt 960, 90: SongSection 960, "B"
PRINT SongCopyRange(0, 480, 4800); SongNoteCount; SongNoteStart(5); SongNoteLyric$(5)
PRINT SongCopyRange(0, 480, 2147483647); " "; SongError$
Tune
SongTempoAt 960, 90: SongSection 960, "B"
SongRepeat 0, 960, 2
Notes
PRINT SongTempoTick(2); SongSectionTick(1); SongError$
SongRepeat 0, 960, 2000000000: PRINT SongError$; SongNoteCount
PRINT SongDeleteRange(960, 2880); SongNoteCount
Tune
SongDynamics 0, 1920, 40, 100
FOR i = 1 TO 4: PRINT SongNoteParam(i, "vel");: NEXT
PRINT

PRINT "-- curves"
PRINT SongSetCurve(1, "loud", " 0:20, 50:100 , 100:0 "); SongCurve$(1, "loud"); " "; SongSetCurve(1, "tune", "0:-5000"); " "; SongError$
PRINT SongSetCurve(1, "loud", "50:20,40:3"); SongSetCurve(1, "loud", "0:1,"); SongSetCurve(1, "loud", "0:1e9"); SongSetCurve(1, "what", "0:1"); SongSetCurve(99, "loud", ""); SongCurve$(1, "loud")
PRINT SongSetCurve(1, "loud", ""); "["; SongCurve$(1, "loud"); "]"

PRINT "-- harmony"
SongNew
SongScript "l4 C4 D4 E4 F4 G4 A4 B4 C5 ra ra ra ra ra ra ra ra"
PRINT SongKey$
n = SongHarmony(1, 3): PRINT n; SongTrackName$(n); SongTrackNow; ": ";: Track n
n = SongHarmony(1, -3, "C", "male"): PRINT SongTrackVoice$(n); ": ";: Track n
n = SongHarmony(1, 8): Track n
SongNew
SongScript "l4 A3 C4 E4 G#4 A4 B4:2 A4:1 a a a a a a a"
PRINT SongKey$; ": ";
n = SongHarmony(1, 3): Track n
PRINT SongHarmony(1, 0); SongError$; SongHarmony(7, 3); SongError$; SongHarmony(1, 3, "H"); SongError$; SongHarmony(1, 3, "C5"); SongError$

PRINT "-- chords to tracks"
SongNew
i = SongAddNote(0, 480, 60, "a"): i = SongAddNote(0, 480, 64, "a"): i = SongAddNote(0, 960, 67, "a"): i = SongAddNote(480, 480, 72, "a"): i = SongAddNote(960, 480, 60, "a")
PRINT SongSplitChords(1); ": ";: Track 1: Track 2: Track 3
PRINT SongSplitChords(1)

PRINT "-- checks"
SongNew
PRINT SongCheck$
SongScript "t120 l4 C4 D4 E4 ra ra ra"
PRINT "["; SongCheck$; "]"
i = SongAddNote(1440, 960, 110, "~~"): i = SongAddNote(1920, 480, 20, ""): i = SongAddNote(1920, 480, 60, "la"): i = SongAddNote(2400, 10, 60, "la"): i = SongAddNote(-480, 100, 60, "~")
i = SongAddNote(2880, 200, 60, "สวัสดีครับ"): i = SongAddNote(3360, 480, 60, "桜")
n = SongAddTrack("Bass", "no such bank"): SongTrackSet n, "mute", 1: ok = SongSetBacking("nothing.wav")
PRINT SongCheck$
SYSTEM

SUB Notes
    DIM i AS LONG
    FOR i = 1 TO SongNoteCount
        PRINT LTRIM$(STR$(SongNoteTrack(i))); ":"; LTRIM$(STR$(SongNoteStart(i))); "+"; LTRIM$(STR$(SongNoteLength(i))); " "; SongPitchName$(SongNotePitch(i)); " "; SongNoteLyric$(i); "  ";
    NEXT
    PRINT
END SUB

SUB Track (t AS LONG)
    DIM i AS LONG
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = t THEN PRINT SongPitchName$(SongNotePitch(i)); " ";
    NEXT
    PRINT
END SUB

SUB Tune
    SongNew
    SongScript "t120 l4 C4 D4 E4 F4 do re mi fa"
END SUB

SUB Pitches
    DIM i AS LONG
    FOR i = 1 TO SongNoteCount: PRINT SongNotePitch(i);: NEXT
    PRINT
END SUB

SUB Bad (s AS STRING)
    DIM ok AS LONG
    ok = SongFromText("lyricvox 1" + CHR$(10) + s + CHR$(10) + "note 0 480 C4 a" + CHR$(10))
    PRINT ok; " "; SongError$; SongNoteCount
END SUB
