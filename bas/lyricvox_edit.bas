'===============================================================================
' lyricvox_edit ('$IMPORT:'lyricvox_edit', which brings lyricvox)
'===============================================================================
' Changing and checking the notes of a song that is there already:
'
'   '$IMPORT:'lyricvox_edit'
'   n = SongHarmony(1, -3)              ' a second voice, a third below
'   SongTranspose 0, 1920, 2: PRINT SongCheck$
'
'   many notes  SongTranspose SongQuantize SongQuantizeNote SongDynamics
'               SongCopyRange& SongDeleteRange& SongInsertTime SongRepeat
'   voices      SongKey$ SongHarmony& SongSplitChords&
'   mistakes    SongCheck$
' It is a module of its own so that programs that only sing do not carry it.
'===============================================================================

'$IMPORT:'lyricvox'

'-------------------------------------------------------------------------------
' Changing many notes
'-------------------------------------------------------------------------------
' These work on the notes that start from tick a up to (not at) tick b, of one
' track or of all (track 0).

FUNCTION lvInRange& (i AS LONG, a AS LONG, b AS LONG, t AS LONG)
    lvInRange& = (lvgNote(i).start >= a AND lvgNote(i).start < b AND (t = 0 OR lvgNote(i).track = t))
END FUNCTION

' Moves the pitch of the notes by semitones (kept inside 0..127).
SUB SongTranspose (a AS LONG, b AS LONG, semitones AS LONG, OPTIONAL track AS LONG = 0)
    DIM i AS LONG
    lvInit
    FOR i = 1 TO lvgN
        IF lvInRange(i, a, b, track) THEN lvgNote(i).pitch = lvClamp(lvClamp(semitones, -127, 127) + lvgNote(i).pitch, 0, 127)
    NEXT
END SUB

' Puts the start and the end of the notes on the grid (in ticks: 120 is a
' sixteenth). No note gets shorter than one step.
SUB SongQuantize (a AS LONG, b AS LONG, grid AS LONG, OPTIONAL track AS LONG = 0)
    DIM i AS LONG
    lvInit
    IF grid < 1 THEN EXIT SUB
    FOR i = 1 TO lvgN
        IF lvInRange(i, a, b, track) THEN SongQuantizeNote i, grid
    NEXT
END SUB

SUB SongQuantizeNote (i AS LONG, grid AS LONG)
    DIM s AS DOUBLE, e AS DOUBLE
    IF i < 1 OR i > lvgN OR grid < 1 THEN EXIT SUB
    s = INT(lvgNote(i).start / grid + .5) * CDBL(grid)
    e = INT((CDBL(lvgNote(i).start) + lvgNote(i).length) / grid + .5) * CDBL(grid)
    IF e <= s THEN e = s + grid
    IF e > 2147483647 THEN EXIT SUB
    lvgNote(i).start = s: lvgNote(i).length = e - s
END SUB

' Copies the notes so that tick a comes to tick at. Gives how many.
FUNCTION SongCopyRange& (a AS LONG, b AS LONG, at AS LONG, OPTIONAL track AS LONG = 0)
    DIM i AS LONG, n AS LONG, k AS LONG, s AS DOUBLE
    lvInit
    lvgErr = ""
    n = lvgN
    FOR i = 1 TO n
        IF lvInRange(i, a, b, track) THEN
            s = CDBL(lvgNote(i).start) - a + at
            IF s + lvgNote(i).length > 2147483647 OR s < -2147483648# THEN
                lvgErr = "past the end of time"
            ELSE
                k = SongAddNote(0, 1, 60, "")
                lvgNote(k) = lvgNote(i)
                lvgNote(k).start = s
            END IF
        END IF
    NEXT
    SongCopyRange& = lvgN - n
END FUNCTION

' Takes the notes away. Gives how many.
FUNCTION SongDeleteRange& (a AS LONG, b AS LONG, OPTIONAL track AS LONG = 0)
    DIM i AS LONG, n AS LONG
    lvInit
    FOR i = 1 TO lvgN
        IF NOT lvInRange(i, a, b, track) THEN
            n = n + 1
            IF n <> i THEN lvgNote(n) = lvgNote(i)
        END IF
    NEXT
    SongDeleteRange& = lvgN - n
    lvgN = n
END FUNCTION

' Opens a gap of length ticks at tick: the notes, tempos, time signatures and
' sections from there on move back.
SUB SongInsertTime (tick AS LONG, length AS LONG)
    DIM i AS LONG
    lvInit
    lvgErr = ""
    IF length < 1 THEN EXIT SUB
    IF CDBL(lvTrackEnd(0)) + length > 2147483647 THEN lvgErr = "past the end of time": EXIT SUB
    FOR i = 1 TO lvgN
        IF lvgNote(i).start >= tick THEN lvgNote(i).start = lvgNote(i).start + length
    NEXT
    ' (the first tempo and time signature hold from tick 0)
    FOR i = 2 TO lvgTmN
        IF lvgTmTick(i) >= tick THEN lvgTmTick(i) = lvLater(lvgTmTick(i), length)
    NEXT
    FOR i = 2 TO lvgMtN
        IF lvgMtTick(i) >= tick THEN lvgMtTick(i) = lvLater(lvgMtTick(i), length)
    NEXT
    FOR i = 1 TO lvgScN
        IF lvgScTick(i) >= tick THEN lvgScTick(i) = lvLater(lvgScTick(i), length)
    NEXT
END SUB

' Sings the part from tick a to tick b again, times more, right behind it; what
' comes after moves back.
SUB SongRepeat (a AS LONG, b AS LONG, OPTIONAL times AS LONG = 1)
    DIM k AS LONG, n AS LONG, i AS LONG, add AS DOUBLE
    lvInit
    lvgErr = ""
    IF b <= a OR times < 1 THEN EXIT SUB
    FOR i = 1 TO lvgN
        IF lvInRange(i, a, b, 0) THEN n = n + 1
    NEXT
    add = (CDBL(b) - a) * times
    IF add + lvTrackEnd(0) > 2147483647 THEN lvgErr = "past the end of time": EXIT SUB
    IF CDBL(n) * times + lvgN > 1000000 THEN lvgErr = "more than a million notes": EXIT SUB
    SongInsertTime b, add
    FOR k = 1 TO times
        n = SongCopyRange(a, b, a + (b - a) * k)
    NEXT
    SongSort
END SUB

' The loudness (vel) of the notes goes evenly from vel1 to vel2: a crescendo.
SUB SongDynamics (a AS LONG, b AS LONG, vel1 AS SINGLE, vel2 AS SINGLE, OPTIONAL track AS LONG = 0)
    DIM i AS LONG, lo AS LONG, hi AS LONG
    lvInit
    lo = 2147483647: hi = -2147483647
    FOR i = 1 TO lvgN
        IF lvInRange(i, a, b, track) THEN
            IF lvgNote(i).start < lo THEN lo = lvgNote(i).start
            IF lvgNote(i).start > hi THEN hi = lvgNote(i).start
        END IF
    NEXT
    FOR i = 1 TO lvgN
        IF lvInRange(i, a, b, track) THEN
            IF hi > lo THEN lvgNote(i).vel = lvClamp(vel1 + (vel2 - vel1) * (CDBL(lvgNote(i).start) - lo) / (CDBL(hi) - lo), 0, 127) ELSE lvgNote(i).vel = lvClamp(vel1, 0, 127)
        END IF
    NEXT
END SUB

'-------------------------------------------------------------------------------
' Harmony
'-------------------------------------------------------------------------------

' A guess of the key from the notes, "C" or "Am" style: the scale whose tones
' the song sings longest (the key profiles of Krumhansl and Kessler).
FUNCTION SongKey$
    DIM i AS LONG, k AS LONG, m AS LONG, pc AS LONG, best AS DOUBLE, r AS DOUBLE, sx AS DOUBLE, sy AS DOUBLE
    DIM sxy AS DOUBLE, mx AS DOUBLE, my AS DOUBLE, p AS STRING
    DIM h(0 TO 11) AS DOUBLE, w(0 TO 11) AS DOUBLE
    lvInit
    FOR i = 1 TO lvgN
        pc = ((lvgNote(i).pitch MOD 12) + 12) MOD 12
        h(pc) = h(pc) + lvgNote(i).length
    NEXT
    FOR i = 0 TO 11: mx = mx + h(i) / 12: NEXT
    IF mx = 0 THEN EXIT FUNCTION
    best = -2
    FOR m = 0 TO 1
        IF m = 0 THEN p = "6.35 2.23 3.48 2.33 4.38 4.09 2.52 5.19 2.39 3.66 2.29 2.88" ELSE p = "6.33 2.68 3.52 5.38 2.60 3.53 2.54 4.75 3.98 2.69 3.34 3.17"
        my = 0
        FOR i = 0 TO 11: w(i) = VAL(lvItem$(p, i + 1)): my = my + w(i) / 12: NEXT
        FOR k = 0 TO 11
            sxy = 0: sx = 0: sy = 0
            FOR i = 0 TO 11
                pc = (i + k) MOD 12
                sxy = sxy + (h(pc) - mx) * (w(i) - my): sx = sx + (h(pc) - mx) ^ 2: sy = sy + (w(i) - my) ^ 2
            NEXT
            IF sx > 0 THEN r = sxy / SQR(sx * sy) ELSE r = 0
            IF r > best + .000001 THEN best = r: SongKey$ = lvItem$("C C# D D# E F F# G G# A A# B", k + 1) + MID$("m", 2 - m)
        NEXT
    NEXT
END FUNCTION

' Adds a track that sings along with track t, interval steps of the scale away,
' counted as musicians do: 3 a third above, -3 a third below, 6, 8 an octave.
' key is "C", "Bb", "F#m" ...; "" uses SongKey. Gives the number of the new
' track, 0 with SongError when it cannot.
FUNCTION SongHarmony& (t AS LONG, interval AS LONG, OPTIONAL key1 AS STRING = "", OPTIONAL voice AS STRING = "")
    DIM ky AS STRING, root AS LONG, scale AS STRING, i AS LONG, n AS LONG, k AS LONG, d AS LONG, pc AS LONG, tr AS LONG
    DIM now AS LONG, oct AS LONG, move AS LONG, p AS LONG, minor AS LONG
    lvInit
    lvgErr = ""
    IF t < 1 OR t > lvgTrN THEN lvgErr = "no track" + STR$(t): EXIT FUNCTION
    IF interval = 0 OR ABS(interval) > 15 THEN lvgErr = "an interval is 1..15 or -1..-15": EXIT FUNCTION
    ky = lvTrim$(key1)
    IF ky = "" THEN ky = SongKey$
    IF ky = "" THEN lvgErr = "no notes to sing along with": EXIT FUNCTION
    minor = (RIGHT$(ky, 1) = "m")
    IF minor THEN ky = LEFT$(ky, LEN(ky) - 1)
    IF LEN(ky) > 2 THEN root = -1 ELSE root = lvPitchOf(UCASE$(LEFT$(ky, 1)) + MID$(ky, 2), 4)
    IF root < 0 OR lvDigits(RIGHT$(ky, 1)) THEN lvgErr = "not a key: " + key1: EXIT FUNCTION
    root = ((root MOD 12) + 12) MOD 12
    IF minor THEN scale = "0 2 3 5 7 8 10" ELSE scale = "0 2 4 5 7 9 11"
    IF interval > 0 THEN move = interval - 1 ELSE move = interval + 1
    now = lvgTrNow: n = lvgN
    tr = SongAddTrack("harmony " + LTRIM$(STR$(interval)), voice)
    lvgTrNow = now
    IF tr = 0 THEN EXIT FUNCTION
    IF voice = "" THEN lvgTrVoice(tr) = lvgTrVoice(t)
    FOR i = 1 TO n
        IF lvgNote(i).track = t THEN
            ' the step of the scale at or under the note (a note between two steps
            ' is taken as the lower one)
            pc = (((lvgNote(i).pitch - root) MOD 12) + 12) MOD 12
            FOR d = 6 TO 0 STEP -1
                IF VAL(lvItem$(scale, d + 1)) <= pc THEN EXIT FOR
            NEXT
            k = d + move
            oct = INT(k / 7): k = k - oct * 7
            p = lvgNote(i).pitch - pc + VAL(lvItem$(scale, k + 1)) + 12 * oct
            k = SongAddNote(0, 1, 60, "")
            lvgNote(k) = lvgNote(i)
            lvgNote(k).pitch = lvClamp(p, 0, 127): lvgNote(k).track = tr
        END IF
    NEXT
    SongHarmony& = tr
END FUNCTION

' Notes of a track that sound together (chords of a MIDI file) go to new tracks
' of their own, the highest ones stay. Gives how many tracks were added.
FUNCTION SongSplitChords& (t AS LONG)
    DIM i AS LONG, k AS LONG, j AS LONG, n AS LONG, first AS LONG, lanes AS LONG, now AS LONG, done AS LONG
    lvInit
    IF t < 1 OR t > lvgTrN THEN EXIT FUNCTION
    now = lvgTrNow: first = lvgTrN: lanes = 1
    DIM laneEnd(1 TO lvgMaxTracks) AS LONG, laneTrack(1 TO lvgMaxTracks) AS LONG
    laneTrack(1) = t
    FOR k = 1 TO lvgMaxTracks: laneEnd(k) = -2147483647: NEXT
    SongSort
    i = 1
    DO WHILE i <= lvgN
        ' the notes that start together, from the highest down
        n = i
        DO WHILE n < lvgN
            IF lvgNote(n + 1).start <> lvgNote(i).start THEN EXIT DO
            n = n + 1
        LOOP
        FOR j = n TO i STEP -1
            IF lvgNote(j).track = t THEN
                done = 0
                FOR k = 1 TO lanes
                    IF laneEnd(k) <= lvgNote(j).start THEN done = k: EXIT FOR
                NEXT
                IF done = 0 AND lvgTrN < lvgMaxTracks THEN
                    lanes = lanes + 1: done = lanes
                    laneTrack(lanes) = SongAddTrack(LTRIM$(lvgTrName(t) + " " + LTRIM$(STR$(lanes))), "")
                    lvgTrVoice(laneTrack(lanes)) = lvgTrVoice(t)
                    FOR k = 1 TO lvgSets: lvgTrSet(k, laneTrack(lanes)) = lvgTrSet(k, t): NEXT
                END IF
                IF done THEN
                    lvgNote(j).track = laneTrack(done)
                    laneEnd(done) = lvgNote(j).start + lvgNote(j).length
                END IF
            END IF
        NEXT
        i = n + 1
    LOOP
    lvgTrNow = now
    SongSplitChords& = lvgTrN - first
END FUNCTION

'-------------------------------------------------------------------------------
' Checking a song
'-------------------------------------------------------------------------------

' What may not sound as it was meant, a line for each problem; "" when nothing
' was found. (The first 50 are listed.)
FUNCTION SongCheck$
    DIM i AS LONG, k AS LONG, t AS LONG, last AS LONG, r AS STRING, w AS STRING, n AS LONG, lo AS LONG, hi AS LONG
    DIM sec AS DOUBLE, v AS STRING, cnt AS LONG, ph AS STRING, solo AS LONG, m AS LONG
    lvInit
    IF lvgN = 0 THEN SongCheck$ = "the song has no notes": EXIT FUNCTION
    REDIM idx(1 TO lvgN) AS LONG, ks(1 TO lvgN) AS DOUBLE
    FOR t = 1 TO lvgTrN
        n = 0
        FOR i = 1 TO lvgN
            IF lvgNote(i).track = t THEN n = n + 1: idx(n) = i: ks(n) = lvgNote(i).start
        NEXT
        lvSortKeys ks(), idx(), n
        v = LCASE$(SongTrackVoice$(t))
        lo = 0: hi = 127
        ' where the built-in voices still sound like a voice
        IF v = "male" THEN lo = 36: hi = 72
        IF v = "female" THEN lo = 48: hi = 84
        IF v = "child" THEN lo = 55: hi = 88
        IF lo = 0 THEN
            IF NOT _FILEEXISTS(lvJoin$(SongTrackVoice$(t), "voice.txt")) THEN lvProblem r, cnt, lvTrackText$(t) + "no voicebank in " + SongTrackVoice$(t)
        END IF
        IF n = 0 AND lvgTrN > 1 THEN lvProblem r, cnt, lvTrackText$(t) + "has no notes"
        IF lvgTrSet(4, t) THEN solo = -1
        last = 0
        FOR k = 1 TO n
            i = idx(k)
            w = lvTrackText$(t) + "bar " + LTRIM$(STR$(SongBar(lvgNote(i).start))) + ", note " + LTRIM$(STR$(i)) + " (" + SongPitchName$(lvgNote(i).pitch)
            IF lvgNote(i).lyric <> "" THEN w = w + " " + lvgNote(i).lyric
            w = w + "): "
            sec = SongSeconds(lvgNote(i).start + lvgNote(i).length) - SongSeconds(lvgNote(i).start)
            IF last THEN
                IF lvgNote(last).start + lvgNote(last).length > lvgNote(i).start THEN
                    IF lvgNote(last).start = lvgNote(i).start THEN lvProblem r, cnt, w + "starts together with note " + LTRIM$(STR$(last)) + ", only one is sung" ELSE lvProblem r, cnt, w + "cuts off note " + LTRIM$(STR$(last))
                END IF
            END IF
            IF lvgNote(i).start < 0 THEN lvProblem r, cnt, w + "starts before the song"
            IF sec < .06 THEN lvProblem r, cnt, w + "is too short to be heard"
            IF lvgNote(i).pitch < lo THEN lvProblem r, cnt, w + "is too low for the voice"
            IF lvgNote(i).pitch > hi THEN lvProblem r, cnt, w + "is too high for the voice"
            IF lvgNote(i).lyric = "" THEN
                lvProblem r, cnt, w + "has no lyric (it is sung as a)"
            ELSE
                ph = SingPhonemes$(lvgNote(i).lyric)
                IF ph = "" OR lvUnsung(lvgNote(i).lyric, ph) THEN lvProblem r, cnt, w + "the lyric cannot be read"
                IF ph = "~" AND last = 0 THEN lvProblem r, cnt, w + "holds a vowel, but there is no note before it"
                IF SingLanguage$(lvgNote(i).lyric) = "th" AND LEFT$(lvgNote(i).lyric, 1) <> "[" THEN
                    m = lvWords(lvThaiSplit$(lvgNote(i).lyric))
                    IF m > 1 AND sec < .12 * m THEN lvProblem r, cnt, w + "has" + STR$(m) + " syllables on a short note"
                END IF
            END IF
            last = i
        NEXT
    NEXT
    FOR t = 1 TO lvgTrN
        IF lvgTrSet(3, t) OR (solo AND lvgTrSet(4, t) = 0) THEN lvProblem r, cnt, lvTrackText$(t) + "is silent (mute or solo)"
    NEXT
    IF lvgBkgFile <> "" AND lvBackingPath$ = "" THEN lvProblem r, cnt, "no backing file " + lvgBkgFile
    IF cnt > 50 THEN r = r + CHR$(10) + "and" + STR$(cnt - 50) + " more"
    SongCheck$ = MID$(r, 2)
END FUNCTION

SUB lvProblem (r AS STRING, cnt AS LONG, s AS STRING)
    cnt = cnt + 1
    IF cnt <= 50 THEN r = r + CHR$(10) + s
END SUB

' "track 2 (Low): " when the song has more than one track.
FUNCTION lvTrackText$ (t AS LONG)
    IF lvgTrN = 1 THEN EXIT FUNCTION
    IF lvgTrName(t) = "" THEN lvTrackText$ = "track" + STR$(t) + ": " ELSE lvTrackText$ = "track" + STR$(t) + " (" + lvgTrName(t) + "): "
END FUNCTION
