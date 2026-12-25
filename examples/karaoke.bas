' Karaoke: a song in two voices over a small band. The notes come from the
' right and are lit while they are sung; the words are lit syllable by syllable.
'
'   qbit install lyricvox arcadebox
'   qb run examples/karaoke.bas
'
' lyricvox sings and mixes the song, arcadebox makes the band, the window and the
' sound. Keys: Space starts the song again, 1 the singers alone, 2 the band alone,
' 3 both. The words and the tune are new and free to use.
'$IMPORT:'lyricvox_edit'
'$IMPORT:'arcadebox'
CONST FIRSTX = 60 ' where a note is when it is sung
CONST NOTEPIXELS = 50 ' pixels a second
DIM SHARED folder AS STRING
DIM began AS DOUBLE, now AS DOUBLE, whole AS DOUBLE, t0 AS DOUBLE, t1 AS DOUBLE, i AS LONG, k AS LONG, x AS SINGLE, y AS SINGLE
DIM ink AS _UNSIGNED LONG, playing AS STRING, high AS LONG

Game "Karaoke", 320, 180
GameBack GameColor("#1B2140")
i = GameOpen: CenterText 84, "...": i = GameOpen ' (singing takes a moment)

' the band, eight notes a bar as the song has
SongTrack "band", "triangle", "C3 - G3 - C3 - G3 - | A2 - E3 - A2 - E3 - | G2 - D3 - G2 - D3 - | C3 - G3 - C3 - G3 -"
SongTrack "band", "pulse", ". C4 E4 G4 . G4 E4 C4 | . A3 C4 E4 . E4 C4 A3 | . B3 D4 G4 . G4 D4 B3 | . C4 E4 G4 . G4 E4 C4", .3
SongTrack "band", "drums", "k . h . s . h ."
folder = TempFolder$
SongSave "band", folder + "lyricvox-band.wav", 96

' the song: the tune, a voice a third below it, a hall around both
SongNew
SongSetTitle "Blue sky"
SongScript "t96 l8 section=verse_1 E4 G4 A4:4 A4 G4 E4 E4 a o i so ra ka ze | D4 E4 G4 E4 D4 C4 D4:4 to ri ga u ta u yo"
SongScript "l8 section=verse_2 D4 G4 A4:4 A4 G4 E4 D4 a o i so ra ka ze | E4 G4 E4 D4 C4:2 ta no shi i ne"
high = SongTrackNow
k = SongHarmony(high, -3, "C")
SongTrackSet high, "pan", -20
SongTrackSet k, "pan", 30: SongTrackSet k, "volume", 55
SongSet "reverb", 25
SongSet "fadeout", .5
Sing "3", playing
whole = SingSampleCount / 44100

began = TIMER(.001)
DO WHILE GameOpen
    FOR i = 1 TO 3
        IF KeyPressed(LTRIM$(STR$(i))) THEN Sing LTRIM$(STR$(i)), playing: began = TIMER(.001)
    NEXT
    IF KeyPressed("space") THEN GameMusicOff: GameMusic folder + "lyricvox-karaoke.wav", 1: began = TIMER(.001)
    ' the second of the song: the file starts a little before the first note
    now = TIMER(.001) - began
    IF now < 0 THEN now = now + 86400
    now = now - INT(now / whole) * whole - SingLead

    CenterText 10, SongTitle$, GameColor("yellow"), 2
    LINE (FIRSTX, 36)-(FIRSTX, 128), GameColor("dark blue")
    FOR i = 1 TO SongNoteCount
        t0 = SongSeconds(SongNoteStart(i)): t1 = SongSeconds(SongNoteStart(i) + SongNoteLength(i))
        x = FIRSTX + (t0 - now) * NOTEPIXELS: y = 120 - (SongNotePitch(i) - 55) * 5
        IF SongNoteTrack(i) = high THEN ink = GameColor("sky") ELSE ink = GameColor("dark sky")
        IF now >= t0 AND now < t1 THEN ink = GameColor("yellow")
        IF x < 320 AND x + (t1 - t0) * NOTEPIXELS > 0 THEN GameBox x, y, (t1 - t0) * NOTEPIXELS - 1, 4, ink
    NEXT
    Words now
    CenterText 168, "1 singers  2 band  3 both  SPACE again", GameColor("grey")
LOOP
GameMusicOff
KILL folder + "lyricvox-band.wav"
KILL folder + "lyricvox-karaoke.wav"
SYSTEM

' Mixes the song and plays it: what is "1" the singers, "2" the band, "3" both.
SUB Sing (what AS STRING, playing AS STRING)
    DIM i AS LONG, ok AS LONG
    IF what = playing THEN EXIT SUB
    playing = what
    FOR i = 1 TO SongTrackCount: SongTrackSet i, "mute", -(what = "2"): NEXT
    IF what = "1" THEN ok = SongSetBacking("") ELSE ok = SongSetBacking(folder + "lyricvox-band.wav", 45)
    GameMusicOff
    IF SingToStereoWav(folder + "lyricvox-karaoke.wav") THEN GameMusic folder + "lyricvox-karaoke.wav", 1
END SUB

' The line that is sung now, the syllables that were sung already in yellow.
SUB Words (now AS DOUBLE)
    DIM i AS LONG, k AS LONG, x AS SINGLE, w AS SINGLE, ink AS _UNSIGNED LONG, line1 AS LONG
    line1 = SongBar(SongTick(now)): IF line1 < 1 THEN line1 = 1
    FOR k = 1 TO 2
        x = 160 - w / 2
        FOR i = 1 TO SongNoteCount
            IF SongNoteTrack(i) = 1 AND SongBar(SongNoteStart(i)) = line1 THEN
                IF now >= SongSeconds(SongNoteStart(i)) THEN ink = GameColor("yellow") ELSE ink = GameColor("white")
                IF k = 2 THEN GameText x, 138, SongNoteLyric$(i), ink, 2: x = x + GameTextWidth(SongNoteLyric$(i), 2) + 4
                IF k = 1 THEN w = w + GameTextWidth(SongNoteLyric$(i), 2) + 4
            END IF
        NEXT
    NEXT
END SUB

FUNCTION TempFolder$
    DIM d AS STRING
    d = ENVIRON$("TEMP"): IF d = "" THEN d = ENVIRON$("TMPDIR")
    IF d = "" THEN d = "/tmp"
    TempFolder$ = d + "/"
END FUNCTION
