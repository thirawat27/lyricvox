' A piano that sings: every key is a voice. Play with the mouse or with the keys
' of the computer, choose who sings and what, and record a tune.
'
'   qbit install lyricvox formkit
'   qb run examples/piano.bas
'
' "Save the tune" writes tune.wav, sung as one song with the notes joined, and
' tune.lvx, which the studio opens.
'$IMPORT:'lyricvox'
'$IMPORT:'formkit_widgets'
CONST LOW = 60, KEYS = 25 ' from C4 to C6
CONST LETTERS = "ZSXDCVGBHNJMQ2W3ER5T6Y7UI" ' the key of each note
CONST LONGEST = 2000 ' notes of a recording
DIM SHARED keySound(1 TO KEYS) AS LONG, down(1 TO KEYS) AS LONG
DIM SHARED tuneN AS LONG, tuneAt(1 TO LONGEST) AS DOUBLE, tuneLen(1 TO LONGEST) AS DOUBLE, tunePitch(1 TO LONGEST) AS LONG
DIM SHARED voice AS LONG, syllable AS LONG, recording AS LONG, recT AS DOUBLE, folder AS STRING, status AS STRING, whole AS LONG
DIM SHARED px AS LONG, py AS LONG, pw AS DOUBLE, ph AS LONG
DIM i AS LONG, held AS LONG, wasVoice AS LONG, wasSyllable AS LONG, c AS STRING

folder = ENVIRON$("TEMP"): IF folder = "" THEN folder = ENVIRON$("TMPDIR")
IF folder = "" THEN folder = "/tmp"
voice = 1: syllable = 1
status = "Play with the mouse, or with Z to M and Q to I"

Form "Singing piano", 900, 430
FormTheme "ocean"
DO WHILE FormOpen
    Heading "Singing piano"
    RowOf 2
    voice = SegmentBar("Female|Male|Child", voice)
    syllable = SegmentBar("la|ah|ooh|doo|mee|hum", syllable)
    IF voice <> wasVoice OR syllable <> wasSyllable THEN Voices
    wasVoice = voice: wasSyllable = syllable

    IF CustomBox("keys", RoomWidth, 220) THEN held = 0
    px = WidgetX: py = WidgetY: pw = WidgetWidth / 15: ph = 220
    held = 0
    IF FormMouse("down") THEN held = KeyUnder(FormMouseX, FormMouseY)
    FOR i = 1 TO KEYS
        c = MID$(LETTERS, i, 1)
        IF _KEYDOWN(ASC(c)) OR _KEYDOWN(ASC(LCASE$(c))) OR held = i THEN Press i ELSE LetGo i
    NEXT
    DrawKeys

    RowWidths "150 150 150 *"
    IF recording THEN
        NextIcon "stop"
        IF Button("Stop") THEN recording = 0: status = "Recorded" + STR$(tuneN) + " notes"
    ELSE
        NextIcon "edit"
        IF Button("Record") THEN recording = -1: tuneN = 0: recT = 0: status = "Recording: the first note starts the time"
    END IF
    NextDisabled tuneN = 0 OR recording
    NextIcon "play"
    IF PrimaryButton("Sing the tune") THEN SingTune folder + "/lyricvox-tune.wav", 0
    NextDisabled tuneN = 0 OR recording
    NextIcon "save"
    IF Button("Save the tune") THEN SingTune "tune.wav", -1
    StatusBar status + "|" + LTRIM$(STR$(tuneN)) + " notes"
LOOP
SYSTEM

' Sings each key once, and keeps the sounds.
SUB Voices
    DIM i AS LONG, file AS STRING
    file = folder + "/lyricvox-key.wav"
    FOR i = 1 TO KEYS
        IF keySound(i) > 0 THEN _SNDSTOP keySound(i): _SNDCLOSE keySound(i)
        SongNew
        SongSetVoice VoiceName$
        SongScript "t120 vib=-1 " + SongPitchName$(NoteOf(i)) + ":1 " + SyllableName$
        keySound(i) = 0
        IF SingToWav(file) THEN keySound(i) = _SNDOPEN(file): KILL file ELSE status = SongError$
    NEXT
END SUB

FUNCTION VoiceName$
    IF voice = 1 THEN VoiceName$ = "female"
    IF voice = 2 THEN VoiceName$ = "male"
    IF voice = 3 THEN VoiceName$ = "child"
END FUNCTION

FUNCTION SyllableName$
    SyllableName$ = RTRIM$(MID$("[l.a:][a:]  [u:]  [d.u:][m.i:][m:]  ", syllable * 6 - 5, 6))
END FUNCTION

' The pitch of key i: a male voice sings an octave lower.
FUNCTION NoteOf (i AS LONG)
    NoteOf = LOW + i - 1 + 12 * (voice = 2)
END FUNCTION

SUB Press (i AS LONG)
    IF down(i) THEN EXIT SUB
    down(i) = -1
    IF keySound(i) > 0 THEN _SNDSTOP keySound(i): _SNDSETPOS keySound(i), 0: _SNDVOL keySound(i), 1: _SNDPLAY keySound(i)
    IF recording = 0 OR tuneN = LONGEST THEN EXIT SUB
    IF tuneN = 0 THEN recT = TIMER(.001)
    tuneN = tuneN + 1
    tuneAt(tuneN) = Since(recT): tunePitch(tuneN) = i: tuneLen(tuneN) = 0
END SUB

SUB LetGo (i AS LONG)
    DIM k AS LONG
    IF down(i) = 0 THEN EXIT SUB
    down(i) = 0
    IF keySound(i) > 0 THEN _SNDSTOP keySound(i)
    FOR k = tuneN TO 1 STEP -1
        IF tunePitch(k) = i THEN
            IF tuneLen(k) = 0 THEN tuneLen(k) = Since(recT) - tuneAt(k)
            EXIT FOR
        END IF
    NEXT
END SUB

FUNCTION Since# (t AS DOUBLE)
    DIM d AS DOUBLE
    d = TIMER(.001) - t
    IF d < 0 THEN d = d + 86400 ' (past midnight)
    Since# = d
END FUNCTION

' The recording as one song, so that a note glides into the next.
SUB SingTune (file AS STRING, keep AS LONG)
    DIM k AS LONG, a AS LONG, b AS LONG, n AS LONG
    SongNew
    SongSetTitle "My tune"
    SongSetVoice VoiceName$
    FOR k = 1 TO tuneN
        a = SongTick(tuneAt(k)): b = SongTick(tuneAt(k) + tuneLen(k))
        IF b < a + 60 THEN b = a + 60
        n = SongAddNote(a, b - a, NoteOf(tunePitch(k)), SyllableName$)
    NEXT
    SongSet "reverb", 25
    IF whole > 0 THEN _SNDSTOP whole: _SNDCLOSE whole: whole = 0
    IF SingToStereoWav(file) = 0 THEN status = SongError$: EXIT SUB
    whole = _SNDOPEN(file)
    IF whole > 0 THEN _SNDPLAY whole
    status = "Singing" + STR$(tuneN) + " notes"
    IF keep THEN SongSaveFile "tune.lvx": status = "Wrote tune.wav and tune.lvx" ELSE KILL file
END SUB

' Black keys have no white key of their own; White counts those before key i.
FUNCTION IsBlack (i AS LONG)
    IsBlack = MID$("010100101010", (i - 1) MOD 12 + 1, 1) = "1"
END FUNCTION

FUNCTION White (i AS LONG)
    DIM k AS LONG, n AS LONG
    FOR k = 1 TO i - 1
        IF NOT IsBlack(k) THEN n = n + 1
    NEXT
    White = n
END FUNCTION

FUNCTION KeyUnder (x AS LONG, y AS LONG)
    DIM i AS LONG
    IF y < py OR y >= py + ph THEN EXIT FUNCTION
    IF y < py + ph * .6 THEN
        FOR i = 1 TO KEYS
            IF IsBlack(i) AND ABS(x - px - White(i) * pw) < pw * .3 THEN KeyUnder = i: EXIT FUNCTION
        NEXT
    END IF
    FOR i = 1 TO KEYS
        IF NOT IsBlack(i) AND x >= px + White(i) * pw AND x < px + (White(i) + 1) * pw THEN KeyUnder = i: EXIT FUNCTION
    NEXT
END FUNCTION

SUB DrawKeys
    DIM i AS LONG, x AS DOUBLE, ink AS _UNSIGNED LONG
    FOR i = 1 TO KEYS
        IF NOT IsBlack(i) THEN
            x = px + White(i) * pw
            IF down(i) THEN ink = FormColor("accent") ELSE ink = _RGB32(250, 250, 250)
            FormBox x + 1, py, pw - 2, ph, ink, 6
            FormText x + pw / 2 - 4, py + ph - 20, MID$(LETTERS, i, 1), _RGB32(110, 120, 130)
            IF (i - 1) MOD 12 = 0 THEN FormText x + pw / 2 - 9, py + ph - 42, SongPitchName$(NoteOf(i)), _RGB32(110, 120, 130), "small"
        END IF
    NEXT
    FOR i = 1 TO KEYS
        IF IsBlack(i) THEN
            x = px + White(i) * pw - pw * .3
            IF down(i) THEN ink = FormColor("accent") ELSE ink = _RGB32(30, 34, 40)
            FormBox x, py, pw * .6, ph * .6, ink, 5
            FormText x + pw * .3 - 4, py + ph * .6 - 18, MID$(LETTERS, i, 1), _RGB32(200, 205, 210)
        END IF
    NEXT
END SUB
