' Make a song by clicking: each row is a pitch, each column half a beat, and
' three singers, one over the other, sing what is drawn.
'
'   qbit install lyricvox formkit
'   qb run examples/composer.bas
'
' A click puts a note, dragging to the right makes it longer, a click on a note
' takes it away. "Sing" repeats the song, and changes are heard at the next turn.
' "Save" writes my_song.wav and my_song.lvx, which the studio opens.
'$IMPORT:'lyricvox'
'$IMPORT:'formkit_widgets'
CONST STEPS = 32, ROWS = 15, LAYERS = 3
CONST SCALE = "0 2 4 5 7 9 111214161719212324" ' C major, two octaves
' at(layer, step) is the row of the note there, 0 for none; first is -1 where a note starts
DIM SHARED at(1 TO LAYERS, 1 TO STEPS + 1) AS LONG, first(1 TO LAYERS, 1 TO STEPS + 1) AS LONG
DIM SHARED words(1 TO LAYERS) AS STRING, ink(1 TO LAYERS) AS _UNSIGNED LONG, quiet(1 TO LAYERS) AS LONG
DIM SHARED layer AS LONG, tempo AS LONG, folder AS STRING, status AS STRING, snd AS LONG, tick AS LONG, began AS DOUBLE, lead AS DOUBLE, changed AS LONG
DIM SHARED gx AS LONG, gy AS LONG, cw AS DOUBLE, rh AS DOUBLE, dragFrom AS LONG, dragRow AS LONG
DIM k AS LONG, h AS LONG

folder = ENVIRON$("TEMP"): IF folder = "" THEN folder = ENVIRON$("TMPDIR")
IF folder = "" THEN folder = "/tmp"
ink(1) = _RGB32(255, 112, 146): ink(2) = _RGB32(86, 156, 255): ink(3) = _RGB32(255, 196, 61)
words(1) = "la": words(2) = "doo": words(3) = "ah"
layer = 1: tempo = 110
Tune 1, "5 5 8 - 9 8 5 - 6 6 9 - 8 - - . 5 5 8 - 10 9 8 - 7 8 9 7 8 - - ."
Tune 2, "1 - - - 1 - 5 - 4 - - - 1 - - - 1 - - - 6 - - - 5 - - - 1 - - -"
status = "Click the grid to put a note, drag to make it longer"

Form "Composer", 980, 600
FormResizable
FormTheme "night"
DO WHILE FormOpen
    Heading "Composer"
    RowWidths "2* * 110 110 110"
    layer = SegmentBar("Female|Male|Child", layer)
    k = tempo: tempo = SliderBar("Tempo", tempo, 60, 180, 5): IF k <> tempo THEN changed = -1
    IF snd > 0 THEN
        NextIcon "stop"
        IF PrimaryButton("Stop") THEN Halt
    ELSE
        NextIcon "play"
        IF PrimaryButton("Sing") THEN Start
    END IF
    NextIcon "delete"
    IF Button("Clear") THEN ClearLayer
    NextIcon "save"
    IF Button("Save") THEN SaveSong
    RowWidths "2* *"
    NextId "words" + LTRIM$(STR$(layer))
    words(layer) = TextBox("What this singer sings: la, doo, ah, mee, ooh, or kana, Thai or [phonemes], again and again", words(layer))
    IF IsChanged THEN changed = -1
    NextId "quiet" + LTRIM$(STR$(layer))
    k = quiet(layer): quiet(layer) = SwitchBox("Silent", quiet(layer)): IF k <> quiet(layer) THEN changed = -1

    h = SpaceBelow - 8
    IF CustomBox("grid", RoomWidth, h) THEN k = 0
    gx = WidgetX + 34: gy = WidgetY: cw = (WidgetWidth - 34) / STEPS: rh = h / ROWS
    Mouse
    DrawGrid
    IF FormKey("F5") THEN
        IF snd > 0 THEN Halt ELSE Start
    END IF
    ' the end of a turn: once more, with what was changed
    IF snd > 0 THEN
        IF Since(began) >= STEPS * 30 / tick THEN Start
    END IF
    StatusBar status + "|F5 sings and stops"
LOOP
Halt
SYSTEM

' A tune as rows: "." is a rest and "-" goes on with the note before.
SUB Tune (l AS LONG, text AS STRING)
    DIM rest AS STRING, w AS STRING, i AS LONG, p AS LONG
    rest = text + " "
    FOR i = 1 TO STEPS
        p = INSTR(rest, " "): w = LEFT$(rest, p - 1): rest = MID$(rest, p + 1)
        IF w = "-" THEN at(l, i) = at(l, i - 1)
        IF w <> "-" AND w <> "." THEN at(l, i) = VAL(w): first(l, i) = -1
    NEXT
END SUB

SUB ClearLayer
    DIM i AS LONG
    FOR i = 1 TO STEPS: at(layer, i) = 0: first(layer, i) = 0: NEXT
    changed = -1
END SUB

SUB Mouse
    DIM s AS LONG, r AS LONG, i AS LONG
    s = INT((FormMouseX - gx) / cw) + 1: r = ROWS - INT((FormMouseY - gy) / rh)
    IF FormMouse("down") = 0 THEN dragFrom = 0
    IF s < 1 OR s > STEPS OR r < 1 OR r > ROWS THEN EXIT SUB
    IF FormMouse("pressed") AND IsHovered THEN
        IF at(layer, s) = r THEN
            ' the whole note goes
            DO UNTIL first(layer, s): s = s - 1: LOOP
            TakeAway s
        ELSE
            CutAt s
            at(layer, s) = r: first(layer, s) = -1
            dragFrom = s: dragRow = r
            IF snd <= 0 THEN Hear r
        END IF
        changed = -1
    ELSEIF dragFrom > 0 AND s > dragFrom THEN
        FOR i = dragFrom + 1 TO s
            IF at(layer, i) <> dragRow OR first(layer, i) THEN CutAt i: at(layer, i) = dragRow: first(layer, i) = 0: changed = -1
        NEXT
    END IF
END SUB

' Takes the note that starts at step s away.
SUB TakeAway (s AS LONG)
    DIM i AS LONG
    i = s
    DO
        at(layer, i) = 0: first(layer, i) = 0: i = i + 1
        IF i > STEPS THEN EXIT DO
    LOOP UNTIL at(layer, i) = 0 OR first(layer, i)
END SUB

' Step s becomes free: a note that is held over it ends before it.
SUB CutAt (s AS LONG)
    IF at(layer, s) > 0 THEN TakeAway s
END SUB

FUNCTION PitchOf (l AS LONG, r AS LONG)
    PitchOf = 60 + VAL(MID$(SCALE, r * 2 - 1, 2)) + 12 * (l = 2)
END FUNCTION

FUNCTION VoiceOf$ (l AS LONG)
    VoiceOf$ = RTRIM$(MID$("femalemale  child ", l * 6 - 5, 6))
END FUNCTION

' The n-th syllable that layer l sings. The words of the hint are written as
' sounds, other words are split by lyricvox.
FUNCTION WordOf$ (l AS LONG, n AS LONG)
    DIM rest AS STRING, a AS STRING, w AS STRING, count AS LONG, i AS LONG, p AS LONG
    rest = _TRIM$(words(l)) + " "
    DO WHILE LEN(rest)
        p = INSTR(rest, " "): w = LEFT$(rest, p - 1): rest = MID$(rest, p + 1)
        SELECT CASE LCASE$(w)
            CASE "": w = ""
            CASE "ah": w = "[a:]"
            CASE "ooh": w = "[u:]"
            CASE "doo": w = "[d.u:]"
            CASE "mee": w = "[m.i:]"
            CASE ELSE: IF LEFT$(w, 1) <> "[" THEN w = SingSplit$(w)
        END SELECT
        IF w <> "" THEN a = a + w + " "
    LOOP
    IF a = "" THEN a = "la "
    FOR i = 1 TO LEN(a): count = count - (MID$(a, i, 1) = " "): NEXT
    FOR i = 0 TO (n - 1) MOD count
        p = INSTR(a, " "): w = LEFT$(a, p - 1): a = MID$(a, p + 1)
    NEXT
    WordOf$ = w
END FUNCTION

SUB BuildSong
    DIM l AS LONG, i AS LONG, k AS LONG, n AS LONG, t AS LONG
    SongNew
    SongTempo tempo
    SongSetTitle "My song"
    FOR l = 1 TO LAYERS
        IF l = 1 THEN SongSetVoice VoiceOf$(1) ELSE t = SongAddTrack(VoiceOf$(l), VoiceOf$(l))
        n = 0
        FOR i = 1 TO STEPS
            IF first(l, i) THEN
                k = i + 1
                DO WHILE k <= STEPS
                    IF at(l, k) = 0 OR first(l, k) THEN EXIT DO
                    k = k + 1
                LOOP
                n = n + 1
                t = SongAddNote((i - 1) * 240, (k - i) * 240, PitchOf(l, at(l, i)), WordOf$(l, n))
            END IF
        NEXT
        SongTrackSet l, "mute", -(quiet(l) <> 0)
    NEXT
    SongTrackSet 1, "pan", -15: SongTrackSet 2, "volume", 80: SongTrackSet 3, "pan", 25: SongTrackSet 3, "volume", 75
    SongSet "reverb", 20
END SUB

' Sings from the start; the song is rendered again only after a change.
SUB Start
    DIM file AS STRING, new AS LONG
    IF snd <= 0 OR changed THEN
        BuildSong
        IF SongNoteCount = 0 THEN status = "There is no note yet": Halt: EXIT SUB
        file = folder + "/lyricvox-composer.wav"
        IF SingToStereoWav(file) = 0 THEN status = SongError$: Halt: EXIT SUB
        new = _SNDOPEN(file): KILL file
        IF new <= 0 THEN status = "No sound can be played": Halt: EXIT SUB
        Halt
        snd = new: changed = 0: tick = tempo: lead = SingLead
        status = LTRIM$(STR$(SongNoteCount)) + " notes"
    END IF
    _SNDSTOP snd: _SNDSETPOS snd, 0: _SNDPLAY snd
    began = TIMER(.001)
END SUB

SUB Halt
    IF snd > 0 THEN _SNDSTOP snd: _SNDCLOSE snd
    snd = 0
END SUB

' One note alone, when it is put on the grid.
SUB Hear (r AS LONG)
    STATIC one AS LONG
    DIM file AS STRING, n AS LONG
    SongNew
    SongSetVoice VoiceOf$(layer)
    n = SongAddNote(0, 300, PitchOf(layer, r), WordOf$(layer, 1))
    file = folder + "/lyricvox-note.wav"
    IF one > 0 THEN _SNDSTOP one: _SNDCLOSE one: one = 0
    IF SingToWav(file) THEN one = _SNDOPEN(file): KILL file
    IF one > 0 THEN _SNDPLAY one
END SUB

SUB SaveSong
    BuildSong
    IF SongNoteCount = 0 THEN status = "There is no note yet": EXIT SUB
    IF SingToStereoWav("my_song.wav") = 0 THEN status = SongError$: EXIT SUB
    SongSaveFile "my_song.lvx"
    IF SongError$ = "" THEN status = "Wrote my_song.wav and my_song.lvx" ELSE status = SongError$
END SUB

FUNCTION Since# (t AS DOUBLE)
    DIM d AS DOUBLE
    d = TIMER(.001) - t
    IF d < 0 THEN d = d + 86400 ' (past midnight)
    Since# = d
END FUNCTION

SUB DrawGrid
    DIM i AS LONG, r AS LONG, l AS LONG, k AS LONG, n AS LONG, y AS DOUBLE, c AS _UNSIGNED LONG, x AS DOUBLE
    FOR r = 1 TO ROWS
        y = gy + (ROWS - r) * rh
        IF (r - 1) MOD 7 = 0 THEN c = FormColor("line") ELSE c = FormColor("face")
        FormBox gx, y + 1, STEPS * cw, rh - 2, c, 3
        FormText gx - 30, y + rh / 2, SongPitchName$(PitchOf(layer, r)), FormColor("muted"), "small"
    NEXT
    FOR i = 0 TO STEPS
        IF i MOD 8 = 0 THEN c = FormColor("muted") ELSE c = FormColor("back")
        FormLine gx + i * cw, gy, gx + i * cw, gy + ROWS * rh, c
    NEXT
    ' the chosen singer comes last, over the others
    FOR k = 1 TO LAYERS
        l = (layer + k - 1) MOD LAYERS + 1
        FOR i = 1 TO STEPS
            IF first(l, i) THEN
                n = i + 1
                DO WHILE n <= STEPS
                    IF at(l, n) = 0 OR first(l, n) THEN EXIT DO
                    n = n + 1
                LOOP
                c = ink(l): IF l <> layer OR quiet(l) THEN c = _RGBA32(_RED32(c), _GREEN32(c), _BLUE32(c), 95)
                FormBox gx + (i - 1) * cw + 2, gy + (ROWS - at(l, i)) * rh + 2, (n - i) * cw - 4, rh - 4, c, 5
            END IF
        NEXT
    NEXT
    IF snd > 0 THEN
        x = gx + (Since(began) - lead) * tick / 30 * cw
        IF x >= gx AND x <= gx + STEPS * cw THEN FormLine x, gy, x, gy + ROWS * rh, _RGB32(255, 255, 255), 2
    END IF
END SUB
