' Reading songs of other programs (MIDI, UST, MusicXML) and writing MIDI and
' lyrics with their times. The files are made here, byte by byte.
'$IMPORT:'lyricvox_files'
$CONSOLE:ONLY
DIM SHARED q AS STRING, nl AS STRING
DIM t AS STRING, u AS STRING, i AS LONG, n AS LONG, ok AS LONG, h AS STRING
q = CHR$(34): nl = CHR$(10)
SongNew: SongSetTitle "before": SongScript "C4 a"

PRINT "-- MIDI"
' format 1, 96 to a quarter: a tempo track, then a track with two channels,
' running status, a note-on of velocity 0 as the end, lyrics, a sysex message
t = Hx("00 FF 03 04") + "Song" + Hx("00 FF 51 03 08 52 AF 00 FF 58 04 03 02 18 08 00 FF 06 05") + "Verse" + Hx("83 00 FF 51 03 07 A1 20 00 FF 2F 00")
u = Hx("00 FF 03 04") + "Lead" + Hx("00 FF 05 04") + "sa- " + Hx("00 90 3C 50 60 3C 00 00 FF 05 02") + "ku" + Hx("00 3E 64 30 3E 00 00 F0 03 43 12 F7 00 90 40 64 30 80 40 40 00 FF 05 04") + "ra" + CHR$(13) + CHR$(10) + Hx("00 99 23 64 00 91 43 7F 60 81 43 00 00 89 23 00 00 FF 2F 00")
Save "a.mid", Midi(1, 3, 96, Chunk(t) + "junk" + Hx("00 00 00 02 01 02") + Chunk(u) + Chunk(Hx("00 FF 2F 00")))
PRINT SongImport("a.mid"); " ["; SongError$; "] ["; SongImportReport$; "] "; SongTitle$; SongTempoBpm(0); SongTempoCount; SongTempoBpm(1920); SongMeterBeats(0); SongSectionName$(1)
Notes
' lyrics in a track of their own, a chord, no lyric on the second note
t = Hx("00 FF 05 02") + "la" + Hx("30 FF 05 02") + "lo" + Hx("00 FF 2F 00")
u = Hx("00 90 3C 64 00 90 40 64 18 80 3C 00 00 80 40 00 00 90 3E 64 18 80 3E 00 00 90 40 64 18 80 40 00 00 FF 2F 00")
Save "b.mid", Midi(1, 2, 24, Chunk(t) + Chunk(u))
PRINT SongLoadMidi("b.mid"); " ["; SongImportReport$; "]": Notes
' times in seconds: 25 frames of 40 parts, one second is 2 beats at 120
Save "c.mid", Midi(0, 1, 59176, Chunk(Hx("00 90 3C 64 87 68 80 3C 00 00 FF 2F 00")))
PRINT SongLoadMidi("c.mid"); " ["; SongImportReport$; "]": Notes
PRINT "-- wrong MIDI files"
Wrong "x.mid", "MThd"
Wrong "x.mid", Midi(2, 1, 96, Chunk(u))
Wrong "x.mid", Midi(1, 1, 0, Chunk(u))
Wrong "x.mid", Midi(1, 1, 96, "")
Wrong "x.mid", "MThd" + Hx("AC 00 00 06 00 01 00 01 00 60") + Chunk(u) ' (this took ten seconds)
Wrong "x.mid", Midi(1, 1, 96, Chunk(Hx("00 99 23 64 10 99 23 00")))
Wrong "x.mid", Midi(1, 1, 1, Chunk(Hx("FF FF FF 7F 90 3C 64 FF FF FF 7F 80 3C 00")))
Wrong "x.mid", Midi(1, 1, 96, Chunk(Hx("00 3C 64 10 3C 00")))
Save "d.mid", Midi(1, 1, 96, "MTrk" + Hx("7F FF FF FF") + Hx("00 90 3C 64 60 90 3E 64 60 3E"))
PRINT SongImport("d.mid"); " ["; SongImportReport$; "]": Notes
n = 0
' any byte changed anywhere: an answer, never a stop
h = Midi(1, 2, 24, Chunk(t) + Chunk(u))
FOR i = 1 TO LEN(h)
    FOR ok = 0 TO 3
        t = h: MID$(t, i, 1) = CHR$(VAL(MID$("  0127128255", ok * 3 + 1, 3)))
        Save "x.mid", t
        IF SongImport("x.mid") THEN n = n + 1 ELSE IF SongError$ = "" THEN PRINT "no reason at"; i
        IF SongNoteCount = 0 AND i > 4 THEN PRINT "no song at"; i
    NEXT
NEXT
PRINT "changed files read: "; n > 100

PRINT "-- MIDI written and read again"
SongNew: SongSetTitle "ฟ้าใส"
SongScript "t96 meter=6/8 section=One l8 C4 D4 E4:4. ฟ้า ใส ~ vel=60 G4 la section=Two t140.5 C4 C4 ka ki track=Low voice=male A2:1 ลา r:2 B2 lo"
SongSort: t = SongText$
SongSaveMidi "w.mid"
PRINT "["; SongError$; "] "; Dump$("w.mid", 64)
PRINT SongImport("w.mid"); " ["; SongImportReport$; "]"
SongSetTrackVoice 2, "male"
PRINT SongTrackName$(1); "/"; SongTrackName$(2)
PRINT "the same song: "; SongText$ = t
SongSaveMidi "no such folder/w.mid": PRINT SongError$

PRINT "-- UST"
' Shift-JIS: か 82 A9, ラ 83 89, ー 81 5B, 桜 8D F7
t = "[#VERSION]" + nl + "UST Version1.2" + nl + "[#SETTING]" + nl + "Tempo=150.00" + nl + "ProjectName=Test" + nl
t = t + "[#0000]" + nl + "Length=480" + nl + "Lyric=R" + nl + "NoteNum=60" + nl
t = t + "[#0001]" + nl + "Length=240" + nl + "Lyric=" + Hx("82 A9") + nl + "NoteNum=64" + nl + "Intensity=80" + nl + "VBR=65,200,35,20,20,0,0,0" + nl
t = t + "[#0002]" + CHR$(13) + nl + "Length=240" + CHR$(13) + nl + "Lyric=a " + Hx("83 89 81 5B") + CHR$(13) + nl + "NoteNum=65" + CHR$(13) + nl + "Tempo=90" + CHR$(13) + nl
t = t + "[#0003]" + nl + "Length=480" + nl + "Lyric=" + Hx("8D F7") + nl + "NoteNum=67" + nl + "[#0004]" + nl + "Length=480" + nl + "Lyric=?ki" + nl + "NoteNum=300" + nl
Save "a.ust", t + "[#TRACKEND]" + nl
PRINT SongImport("a.ust"); " ["; SongImportReport$; "] "; SongTitle$; SongTempoBpm(0); SongTempoBpm(720)
Notes
PRINT SongNoteParam(1, "vel"); SongNoteParam(1, "vib"); SongNoteParam(1, "rate"); SongNoteParam(1, "delay"); SongNoteParam(2, "vib")
Save "b.ust", "[#SETTING]" + nl + "Tempo=120" + nl + "Charset=UTF-8" + nl + "[#0000]" + nl + "Length=480" + nl + "Lyric=ฟ้า" + nl + "NoteNum=60" + nl
PRINT SongLoadUst("b.ust"); " ["; SongImportReport$; "]": Notes
Wrong "x.ust", "[#0000]" + nl + "Length=-5" + nl + "Lyric=a" + nl
Wrong "x.ust", "[#0000]" + nl + "Length=99999999999" + nl + "Lyric=a" + nl
Wrong "x.ust", "[#0000]" + nl + "Length=480" + nl + "Lyric=R" + nl

PRINT "-- MusicXML"
h = "<?xml version='1.0' encoding='UTF-8'?>" + nl + "<!DOCTYPE score-partwise PUBLIC '-//Recordare//DTD MusicXML 3.1 Partwise//EN' 'http://www.musicxml.org/dtds/partwise.dtd'>" + nl
h = h + "<score-partwise version='3.1'><work><work-title>Rain &amp; &#3615;&#x0E49;&#x0E32;</work-title></work><part-list><score-part id='P1'><part-name>Voice</part-name></score-part><score-part id='P2'><part-name>Alto</part-name></score-part></part-list>"
t = h + "<part id='P1'><measure number='1'><attributes><divisions>2</divisions><time><beats>3</beats><beat-type>4</beat-type></time></attributes>"
t = t + "<direction><sound tempo='90'/></direction><!-- <note> -->"
t = t + Note$("C", 0, 4, 2, "", "<lyric number='1'><syllabic>begin</syllabic><text>sa</text></lyric><lyric number='2'><text>xx</text></lyric>")
t = t + Note$("F", 1, 4, 1, "", "<lyric number='1'><text>ku</text></lyric>")
t = t + "<note><grace/><pitch><step>G</step><octave>4</octave></pitch></note>"
t = t + Note$("B", -1, 4, 3, "<tie type='start'/>", "<lyric number='1'><text>ra</text><extend/></lyric>")
t = t + "<backup><duration>6</duration></backup>" + Rep$(Note$("C", 0, 3, 6, "", ""), "<voice>1", "<voice>2") + "</measure>"
t = t + "<measure number='2'>" + Note$("B", -1, 4, 2, "<tie type='stop'/>", "") + Note$("A", 0, 4, 2, "", "") + "<note><rest/><duration>1</duration><voice>1</voice></note><forward><duration>1</duration></forward></measure>"
t = t + "<measure number='3'><barline><repeat direction='backward'/></barline>" + Note$("E", 0, 5, 4, "", "<lyric><text>ฝน</text></lyric>") + Rep$(Note$("G", 0, 5, 4, "", ""), "<note>", "<note><chord/>") + "</measure></part>"
t = t + "<part id='P2'><measure number='1'><attributes><divisions>1</divisions><transpose><chromatic>-2</chromatic></transpose></attributes>" + Note$("D", 0, 4, 1, "", "<lyric><text>la</text></lyric>") + "</measure></part></score-partwise>"
Save "a.musicxml", t
PRINT SongImport("a.musicxml"); " ["; SongError$; "] ["; SongImportReport$; "] "; SongTitle$; SongTempoBpm(0); SongMeterBeats(0)
FOR i = 1 TO SongTrackCount: PRINT i; SongTrackName$(i); ",";: NEXT
PRINT
Notes
Wrong "x.xml", "PK" + Hx("03 04") + "whatever"
Wrong "x.xml", "<?xml version='1.0'?><score-timewise/>"
Wrong "x.xml", "<?xml version='1.0'?><html/>"
Wrong "x.xml", h + "</score-partwise>"
Wrong "x.xml", h + "<part id='P1'><measure><note><pitch><step>C</step><octave>4</octave></pitch><duration>1e30</duration></note></measure></part></score-partwise>"
n = 0
FOR i = 1 TO LEN(t) STEP 7
    Save "x.xml", LEFT$(t, i)
    IF SongLoadMusicXml("x.xml") THEN n = n + 1 ELSE IF SongError$ = "" THEN PRINT "no reason at"; i
NEXT
PRINT "files cut short read: "; n > 50
PRINT SongImport("nothing.mid"); " "; SongError$; " "; SongNoteCount > 0
Save "s.txt", "t60 C4 la": PRINT "a script: "; SongImport("s.txt"); SongNoteCount

PRINT "-- lyrics with times"
SongNew: SongSetTitle "ฟ้าใส"
SongScript "t120 l4 r C4 D4 E4 สวัสดี r:2 E4 F4 G4 ko n ni section=B A4:2 [k.a] B4 ~ C5 จ้ะ"
PRINT SongLyricsText$("lrc");
PRINT SongLyricsText$("elrc");
PRINT SongLyricsText$("srt");
PRINT SongLyricsText$("txt");
' the times count from the start of the WAV file
SongSet "countin", 1
PRINT SongLyricsText$("lrc")
PRINT SongSaveLyrics("l.srt"); SongSaveLyrics("l.doc"); SongError$; SongSaveLyrics("l.lrc", 2); SongError$
PRINT "["; SongLyricsText$("doc"); "] "; SongError$
SongNew
FOR i = 0 TO 31: n = SongAddNote(i * 240, 240, 60, "ลา"): NEXT
PRINT "long lines end at a bar:": PRINT SongLyricsText$("txt");
SongNew: n = SongAddNote(480 * 2 * 3725, 480, 60, "a"): PRINT SongLyricsText$("srt");
SYSTEM

SUB Notes
    DIM i AS LONG
    FOR i = 1 TO SongNoteCount
        PRINT LTRIM$(STR$(SongNoteTrack(i))); ":"; LTRIM$(STR$(SongNoteStart(i))); "+"; LTRIM$(STR$(SongNoteLength(i))); " "; SongPitchName$(SongNotePitch(i)); " "; SongNoteLyric$(i); "  ";
    NEXT
    PRINT
END SUB

FUNCTION Hx$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s) STEP 3: r = r + CHR$(VAL("&H" + MID$(s, i, 2))): NEXT
    Hx$ = r
END FUNCTION

FUNCTION Big$ (v AS LONG, n AS LONG)
    DIM r AS STRING, i AS LONG, x AS LONG
    x = v
    FOR i = 1 TO n: r = CHR$(x AND 255) + r: x = x \ 256: NEXT
    Big$ = r
END FUNCTION

FUNCTION Chunk$ (s AS STRING)
    Chunk$ = "MTrk" + Big$(LEN(s), 4) + s
END FUNCTION

FUNCTION Midi$ (fmt AS LONG, tracks AS LONG, division AS LONG, s AS STRING)
    Midi$ = "MThd" + Big$(6, 4) + Big$(fmt, 2) + Big$(tracks, 2) + Big$(division, 2) + s
END FUNCTION

FUNCTION Note$ (stp AS STRING, alter AS LONG, oct AS LONG, dur AS LONG, tie AS STRING, ly AS STRING)
    Note$ = "<note><pitch><step>" + stp + "</step><alter>" + STR$(alter) + "</alter><octave>" + LTRIM$(STR$(oct)) + "</octave></pitch><duration>" + LTRIM$(STR$(dur)) + "</duration>" + tie + "<voice>1</voice>" + ly + "</note>"
END FUNCTION

FUNCTION Rep$ (s AS STRING, a AS STRING, b AS STRING)
    Rep$ = LEFT$(s, INSTR(s, a) - 1) + b + MID$(s, INSTR(s, a) + LEN(a))
END FUNCTION

SUB Save (nm AS STRING, b AS STRING)
    DIM f AS LONG
    f = FREEFILE
    OPEN nm FOR OUTPUT AS #f: CLOSE #f
    OPEN nm FOR BINARY AS #f
    PUT #f, 1, b
    CLOSE #f
END SUB

' a file that cannot be read: the reason, and the song from before
SUB Wrong (nm AS STRING, b AS STRING)
    DIM was AS STRING
    was = SongText$
    Save nm, b
    PRINT SongImport(nm); " "; SongError$; (SongText$ = was)
END SUB

FUNCTION Dump$ (nm AS STRING, n AS LONG)
    DIM f AS LONG, b AS STRING, i AS LONG, r AS STRING
    f = FREEFILE
    OPEN nm FOR BINARY AS #f
    b = SPACE$(n): GET #f, 1, b: CLOSE #f
    FOR i = 1 TO n: r = r + RIGHT$("0" + HEX$(ASC(b, i)), 2) + " ": NEXT
    Dump$ = r
END FUNCTION
