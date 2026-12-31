' "The Way Home": a whole song of three minutes, with two verses, a chorus that
' comes three times, a bridge, a second voice and a band.
'
'   qbit install lyricvox arcadebox
'   qb run examples/long_song.bas
'
' It writes long_song.wav, long_song.srt (the words with their times) and
' long_song.lvx with its band, long_song_band.wav (open it with the studio).
' lyricvox sings and mixes, arcadebox makes the band. lyricvox does not know
' English spelling, so the sounds of each syllable are written in Sounds$.
' The words and the tune are new and free to use.
'$IMPORT:'lyricvox_files'
'$IMPORT:'lyricvox_edit'
'$IMPORT:'arcadebox'
$CONSOLE:ONLY
CONST TEMPO = 92
DIM SHARED song AS STRING, chords AS STRING, shown(1 TO 400) AS STRING, shownCount AS LONG
DIM second AS LONG, k AS LONG, i AS LONG, n AS LONG, ok AS LONG

' Each Part has two bars: the two chords, the tune, the words. A syllable is a note.
Part "intro", "C G", "r:1 r:1", ""
Part "", "F G", "r:1 r:1", ""

Part "verse", "C G", "E4 G4 E4 G4 A4:4 G4:4 | E4:2 r:2", "gol-den light is on the road"
Part "", "Am F", "C4 E4 A4 G4 E4:4 D4:4 | C4:2 r:2", "wind is soft and skies are gold"
Part "", "C G", "E4 G4 C5 C5 A4:4 G4:4 | G4:2 r:2", "all I car-ry is a song"
Part "", "F G", "A4 A4 G4 E4 D4:4 E4:4 | D4:2 r:2", "walk-ing home the whole day long"
Part "", "Am G", "A4 A4 C5:4 B4 A4 G4:4 | G4 A4 B4:4 A4 G4 D4:4", "one more hill one more mile see the lamp at the door"
Part "", "F G", "A4 A4 C5:4 C5 B4 A4:4 | B4 B4 C5:4 D5:4. r", "and my heart beats so hard when you call me"
Chorus

Part "interlude", "C G", "r:1 r:1", ""
Part "", "F G", "r:1 r:1", ""

Part "verse", "C G", "E4 G4 E4 G4 A4:4 G4:4 | E4:2 r:2", "chil-dren play be-side the stream"
Part "", "Am F", "C4 E4 A4 G4 E4:4 D4:4 | C4:2 r:2", "smell of bread and fields of green"
Part "", "C G", "E4 G4 C5 C5 A4:4 G4:4 | G4:2 r:2", "moth-er stands and waits for me"
Part "", "F G", "A4 A4 G4 E4 D4:4 E4:4 | D4:2 r:2", "smi-ling like she used to be"
Part "", "Am G", "A4 A4 C5:4 B4 A4 G4:4 | G4 A4 B4:4 A4 G4 D4:4", "one more hill one more mile see the lamp at the door"
Part "", "F G", "A4 A4 C5:4 C5 B4 A4:4 | B4 B4 C5:4 D5:4. r", "and my heart beats so hard when you call me"
Chorus

Part "bridge", "F G", "A4:4 G4:4 F4:4. r | B4:4 A4:4 G4:4. r", "when I'm tired when I'm low"
Part "", "Em Am", "G4:4 A4:4 B4:4. r | C5:4 B4:4 A4:4. r", "say my name soft and slow"
Part "", "F G", "A4:4 A4:4 C5:4. r | B4:4 C5:4 D5:4. r", "big wide world far and near"
Part "", "Am G", "C5:4 D5:4 E5:2 | D5:4 D5:2 r:4", "I know my way home"
Chorus

Part "ending", "F G", "A4:4 B4:4 C5:4. r | D5:4 C5:4 B4:4. r", "com-ing home com-ing home"
Part "", "F C", "A4:4 G4:4 E4:2 | C5:1", "back home to you"

' the singer, and in the chorus a second one a third below
SongNew
SongSetTitle "The Way Home"
SongSetVoice "female"
SongScript "t" + LTRIM$(STR$(TEMPO)) + " l8 vib=-1 " + song
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
n = SongNoteCount
IF n <> shownCount THEN PRINT "notes:"; n; "syllables:"; shownCount: SYSTEM 1
second = SongHarmony(1, -3, "C")
FOR k = SongSectionCount TO 1 STEP -1
    IF SongSectionName$(k) <> "chorus" THEN i = SongDeleteRange(SongSectionTick(k), SongSectionEnd(k), second)
NEXT
SongTrackSet 1, "pan", -10
SongTrackSet second, "pan", 35: SongTrackSet second, "volume", 45

' the band goes under them
Band "long_song_band.wav"
IF NOT SongSetBacking("long_song_band.wav", 45) THEN PRINT SongError$: SYSTEM 1
SongSet "reverb", 25
SongSet "fadeout", 2

PRINT SongTitle$; ":"; SongNoteCount; "notes,"; INT(SongLength); "seconds; singing..."
IF NOT SingToStereoWav("long_song.wav") THEN PRINT SongError$: SYSTEM 1
SongSaveFile "long_song.lvx"
' the subtitles have words, not sounds
k = 0
FOR i = 1 TO SongNoteCount
    IF SongNoteTrack(i) = 1 THEN k = k + 1: SongSetLyric i, shown(k)
NEXT
ok = SongSaveLyrics("long_song.srt")
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
PRINT "wrote long_song.wav, long_song.srt and long_song.lvx"
SYSTEM

' Two bars more: their chords for the band, their notes and words for the singer.
SUB Part (section AS STRING, twoChords AS STRING, notes AS STRING, words AS STRING)
    IF LEN(section) THEN song = song + "section=" + section + " "
    song = song + notes + " " + Sung$(words) + CHR$(10)
    chords = chords + twoChords + " "
END SUB

' The words as sounds, a [..] for each syllable. What the subtitles show is kept:
' the whole word at its first syllable, "~" at the others.
FUNCTION Sung$ (words AS STRING)
    DIM rest AS STRING, whole AS STRING, r AS STRING, p AS LONG, first AS LONG
    rest = words + " "
    DO WHILE LEN(rest) > 1
        p = INSTR(rest, " "): whole = LEFT$(rest, p - 1) + "-": rest = MID$(rest, p + 1)
        first = shownCount + 1
        DO WHILE LEN(whole)
            p = INSTR(whole, "-")
            r = r + "[" + Sounds$(LEFT$(whole, p - 1)) + "] "
            shownCount = shownCount + 1: shown(shownCount) = "~"
            IF shownCount > first THEN shown(first) = shown(first) + LEFT$(whole, p - 1) ELSE shown(first) = LEFT$(whole, p - 1)
            whole = MID$(whole, p + 1)
        LOOP
    LOOP
    Sung$ = r
END FUNCTION

' The phonemes of a syllable (docs/reference.md has the list of them).
FUNCTION Sounds$ (syllable AS STRING)
    DIM a AS STRING, p AS LONG
    a = " a=7 all=O:.l and=E.n.d are=a: at=E.t back=b.E.k be=b.i: beats=b.i:.t.s big=b.i.g bread=b.r.e.d"
    a = a + " call=kh.O:.l car=kh.E chil=ch.i.l com=kh.a.m day=d.e.i den=d.e.n door=d.O: dren=d.r.e.n er=d.7"
    a = a + " far=f.a: fields=f.i:.l.d fine=f.a.i.n for=f.O: gol=g.o:.l gold=g.o:.l.d green=g.r.i:.n hard=h.a:.d"
    a = a + " heart=h.a:.t hill=h.i.l home=h.o:.m I=a.i I'll=a.i.l I'm=a.i.m ing=i.N is=i.z it=i.t keep=kh.i:.p"
    a = a + " know=n.o:.u lamp=l.E.m.p let=l.e.t light=l.a.i.t like=l.a.i.k ling=l.i.N long=l.O.N low=l.o:.u"
    a = a + " me=m.i: mile=m.a.i.l more=m.O: moth=m.a my=m.a.i name=n.e.i.m near=n.i.7 need=n.i:.d night=n.a.i.t"
    a = a + " of=O.f on=O.n one=w.a.n play=ph.l.e.i rain=r.e.i.n road=r.o:.d ry=r.i: say=s.e.i see=s.i: she=sh.i:"
    a = a + " side=s.a.i.d skies=s.k.a.i.z slow=s.l.o:.u smell=s.m.e.l smi=s.m.a.i smile=s.m.a.i.l snow=s.n.o:.u"
    a = a + " so=s.o: soft=s.O.f.t song=s.O.N stands=s.t.E.n.d.z stream=s.t.r.i:.m the=d.7 tired=th.a.i.d to=th.u"
    a = a + " used=y.u:.s wait=w.e.i.t waits=w.e.i.t.s walk=w.O: way=w.e.i when=w.e.n whole=h.o:.l wide=w.a.i.d"
    a = a + " will=w.i.l wind=w.i.n.d world=w.7:.l.d you=y.u: "
    p = INSTR(a, " " + syllable + "=")
    IF p = 0 THEN PRINT "no sounds for "; syllable: SYSTEM 1
    p = p + LEN(syllable) + 2
    Sounds$ = MID$(a, p, INSTR(p, a, " ") - p)
END FUNCTION

SUB Chorus
    Part "chorus", "C G", "E5:4 E5:4 D5:4 C5:4 | D5 E5 D5:4. r r:4", "home I'm com-ing home to-night"
    Part "", "Am F", "A4 A4 C5:4 C5 B4 A4:4 | A4 C5 C5:4. r r:4", "let it rain let it snow I'll be fine"
    Part "", "C G", "C5:4 D5:4 E5:4 D5:4 | D5 C5 D5:4. r r:4", "you will wait and keep a light"
    Part "", "F C", "A4 B4 C5 D5 E5:4 D5:4 | B4:4 C5:2 r:4", "all I need is to see you smile"
END SUB

' A bass, broken chords and drums, a bar for each chord.
SUB Band (fileName AS STRING)
    DIM rest AS STRING, chord AS STRING, bass AS STRING, high AS STRING, p AS LONG
    rest = chords
    DO WHILE LEN(rest)
        p = INSTR(rest, " ")
        chord = LEFT$(rest, p - 1): rest = MID$(rest, p + 1)
        SELECT CASE chord
            CASE "C": bass = bass + "C3 - - - G3 - - - ": high = high + "C4 E4 G4 E4 C5 G4 E4 G4 "
            CASE "G": bass = bass + "G2 - - - D3 - - - ": high = high + "B3 D4 G4 D4 B4 G4 D4 G4 "
            CASE "Am": bass = bass + "A2 - - - E3 - - - ": high = high + "A3 C4 E4 C4 A4 E4 C4 E4 "
            CASE "F": bass = bass + "F2 - - - C3 - - - ": high = high + "A3 C4 F4 C4 A4 F4 C4 F4 "
            CASE "Em": bass = bass + "E2 - - - B2 - - - ": high = high + "G3 B3 E4 B3 G4 E4 B3 E4 "
        END SELECT
    LOOP
    SongTrack "band", "triangle", bass
    SongTrack "band", "sine", high, .5
    SongTrack "band", "drums", "k h s h k h s h", .4 ' (one bar, again and again)
    SongSave "band", fileName, TEMPO
END SUB
