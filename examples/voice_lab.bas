' A lab for voices: turn the knobs and hear what they do to a line of song. The
' upper picture is the sound, the lower one the pitch that is sung.
'
'   qbit install lyricvox formkit
'   qb run examples/voice_lab.bas
'
' The line can be changed: it is a script of lyricvox (see the README). Copy the
' settings into a program of yours with the button "Copy".
'$IMPORT:'lyricvox'
'$IMPORT:'formkit_widgets'
CONST PRESETS = "Plain singer|Deep giant|Tiny elf|Whisper|Opera|Robot|Cave"
DIM SHARED text AS STRING, look AS LONG, voice AS LONG, status AS STRING, folder AS STRING, snd AS LONG
DIM SHARED gender AS DOUBLE, breath AS DOUBLE, vib AS DOUBLE, rate AS DOUBLE, port AS DOUBLE, hall AS DOUBLE, echo AS DOUBLE, chorus AS DOUBLE
DIM SHARED peaks(0 TO 799) AS SINGLE, curve(0 TO 799) AS SINGLE, lowest AS SINGLE, highest AS SINGLE, seconds AS DOUBLE, startT AS DOUBLE
DIM was AS STRING, now AS STRING, w AS LONG

folder = ENVIRON$("TEMP"): IF folder = "" THEN folder = ENVIRON$("TMPDIR")
IF folder = "" THEN folder = "/tmp"
text = "t100 l4 C4 E4 G4 A4 G4:2. [s.i.N] [E:] [s.O.N] [f.O:] [m.i:]"
look = 1: TakePreset

Form "Voice lab", 860, 640
FormResizable
FormTheme "coal"
DO WHILE FormOpen
    Heading "Voice lab"
    RowWidths "* 130 120"
    text = TextBox("Line of song", text)
    NextIcon "play"
    IF PrimaryButton("Sing") THEN SingIt
    NextIcon "copy"
    IF Button("Copy") THEN _CLIPBOARD$ = Settings$: status = "Copied: " + Settings$
    RowWidths "* 2*"
    look = ComboBox("Start from", PRESETS, look)
    IF IsChanged THEN TakePreset
    voice = SegmentBar("Female|Male|Child", voice)

    GridOf 8
    gender = KnobBox("Mouth", gender, .7, 1.4, .05)
    breath = KnobBox("Breath", breath, 0, 1, .05)
    vib = KnobBox("Vibrato", vib, 0, 200, 5)
    rate = KnobBox("Its speed", rate, .5, 12, .5)
    port = KnobBox("Glide", port, 0, 600, 20)
    hall = KnobBox("Hall", hall, 0, 100, 5)
    echo = KnobBox("Echo", echo, 0, 100, 5)
    chorus = KnobBox("Chorus", chorus, 0, 100, 5)
    GridEnd

    ' sung anew when the hand is off the knobs
    now = Settings$ + text
    IF now <> was AND NOT FormMouse("down") THEN was = now: Render
    w = RoomWidth
    IF CustomBox("wave", w, 130) THEN SingIt
    Wave WidgetX, WidgetY, WidgetWidth, 130
    IF CustomBox("pitch", w, 130) THEN SingIt
    Pitch WidgetX, WidgetY, WidgetWidth, 130
    IF FormKey("F5") THEN SingIt
    StatusBar status + "|F5 sings"
LOOP
IF snd > 0 THEN _SNDCLOSE snd
SYSTEM

' voice, mouth, breath, vibrato, its speed, glide, hall, echo, chorus
SUB TakePreset
    SELECT CASE look
        CASE 1: Take 1, 1, .1, 20, 5.5, 60, 15, 0, 0
        CASE 2: Take 2, .75, .15, 15, 4, 120, 30, 0, 20
        CASE 3: Take 3, 1.35, .1, 30, 7, 40, 10, 0, 0
        CASE 4: Take 1, 1, 1, 0, 5, 60, 10, 0, 0
        CASE 5: Take 1, .95, 0, 90, 6, 100, 45, 0, 0
        CASE 6: Take 2, .9, 0, 0, 5, 0, 0, 0, 80
        CASE 7: Take 2, 1, .2, 25, 5, 80, 80, 50, 0
    END SELECT
END SUB

SUB Take (v AS LONG, a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, d AS DOUBLE, e AS DOUBLE, f AS DOUBLE, g AS DOUBLE, h AS DOUBLE)
    voice = v: gender = a: breath = b: vib = c: rate = d: port = e: hall = f: echo = g: chorus = h
END SUB

' The knobs as words of a script.
FUNCTION Settings$
    Settings$ = "voice=" + RTRIM$(MID$("femalemale  child ", voice * 6 - 5, 6)) + Word$("gender", gender) + Word$("breath", breath) + Word$("vib", vib) + Word$("rate", rate) + Word$("port", port) + Word$("reverb", hall) + Word$("echo", echo) + Word$("chorus", chorus)
END FUNCTION

FUNCTION Word$ (title AS STRING, v AS DOUBLE)
    Word$ = " " + title + "=" + LTRIM$(STR$(CLNG(v * 100) / 100))
END FUNCTION

SUB Render
    DIM file AS STRING, i AS LONG, k AS LONG, n AS LONG, a AS LONG, b AS LONG, p AS SINGLE, v AS SINGLE
    VoiceSet "gender", 1: VoiceSet "breath", -1
    SongNew
    SongScript Settings$ + " " + text
    status = SongError$
    IF SongNoteCount = 0 THEN status = "There is no note in the line": EXIT SUB
    file = folder + "/lyricvox-lab.wav"
    IF SingToStereoWav(file) = 0 THEN status = SongError$: EXIT SUB
    IF snd > 0 THEN _SNDSTOP snd: _SNDCLOSE snd
    snd = _SNDOPEN(file)
    KILL file

    n = SingSampleCount: seconds = n / 44100: startT = -SingLead
    lowest = 200: highest = 0
    FOR i = 0 TO 799
        a = 1 + i * (n - 1) / 800: b = 1 + (i + 1) * (n - 1) / 800
        p = 0
        FOR k = a TO b STEP 4
            v = ABS(SingSample(k)): IF v > p THEN p = v
        NEXT
        peaks(i) = p
        curve(i) = SingCurve(startT + i / 800 * seconds)
        IF curve(i) > 0 THEN
            IF curve(i) < lowest THEN lowest = curve(i)
            IF curve(i) > highest THEN highest = curve(i)
        END IF
    NEXT
    IF status = "" THEN status = LTRIM$(STR$(SongNoteCount)) + " notes," + STR$(CLNG(seconds * 10) / 10) + " seconds"
END SUB

SUB SingIt
    IF snd > 0 THEN _SNDSTOP snd: _SNDSETPOS snd, 0: _SNDPLAY snd
END SUB

SUB Wave (x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG, p AS SINGLE
    FormBox x, y, w, h, FormColor("face"), 8, FormColor("line")
    FOR i = 0 TO w - 17
        p = peaks(INT(i * 800 / (w - 16))) * (h / 2 - 8)
        FormLine x + 8 + i, y + h / 2 - p, x + 8 + i, y + h / 2 + p, FormColor("accent")
    NEXT
    Playhead x, y, w, h
END SUB

SUB Pitch (x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG, k AS LONG, a AS DOUBLE, y1 AS DOUBLE, y0 AS DOUBLE, low AS LONG, high AS LONG
    FormBox x, y, w, h, FormColor("face"), 8, FormColor("line")
    low = INT(lowest) - 1: high = INT(highest) + 2
    IF high <= low THEN EXIT SUB
    FOR k = 1 TO SongNoteCount
        a = SongSeconds(SongNoteStart(k)) - startT
        y1 = y + h - 8 - (SongNotePitch(k) - low) / (high - low) * (h - 16)
        FormBox x + 8 + a / seconds * (w - 16), y1 - 5, (SongSeconds(SongNoteStart(k) + SongNoteLength(k)) - startT - a) / seconds * (w - 16) - 2, 10, FormColor("line"), 4
        FormText x + 12 + a / seconds * (w - 16), y1 - 14, SongPitchName$(SongNotePitch(k)), FormColor("muted"), "small"
    NEXT
    FOR i = 0 TO w - 17
        y1 = y + h - 8 - (curve(INT(i * 800 / (w - 16))) - low) / (high - low) * (h - 16)
        IF i > 0 AND y0 >= y AND y0 <= y + h AND y1 >= y AND y1 <= y + h THEN FormLine x + 7 + i, y0, x + 8 + i, y1, FormColor("good"), 2
        y0 = y1
    NEXT
    Playhead x, y, w, h
END SUB

' A line at the place that is heard.
SUB Playhead (x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    IF snd <= 0 THEN EXIT SUB
    IF _SNDPLAYING(snd) = 0 THEN EXIT SUB
    FormLine x + 8 + _SNDGETPOS(snd) / seconds * (w - 16), y + 4, x + 8 + _SNDGETPOS(snd) / seconds * (w - 16), y + h - 4, FormColor("bad"), 2
END SUB
