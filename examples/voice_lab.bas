' One song, many singers: press a button to hear it as a giant, an elf, a ghost, a
' robot and more. The sliders change the voice further, and it sings again.
'
'   qbit install lyricvox formkit
'   qb run examples/voice_lab.bas
'
' "Save" writes what is heard to voice.wav.
'$IMPORT:'lyricvox'
'$IMPORT:'formkit_widgets'
CONST SINGERS = 8
DIM SHARED title(1 TO SINGERS) AS STRING, icon(1 TO SINGERS) AS STRING, ink(1 TO SINGERS) AS STRING, settings(1 TO SINGERS) AS STRING
DIM SHARED who AS LONG, size AS DOUBLE, breath AS DOUBLE, wobble AS DOUBLE, echo AS DOUBLE
DIM SHARED folder AS STRING, status AS STRING, snd AS LONG, seconds AS DOUBLE, peaks(0 TO 499) AS SINGLE
DIM i AS LONG, now AS STRING, was AS STRING

' voice, more words of the script | size, breath, wobble, echo from 0 to 100
Singer "Woman", "user", "#C2255C", "voice=female|50,10,20,0"
Singer "Man", "user", "#1971C2", "voice=male|50,10,20,0"
Singer "Child", "star", "#E67700", "voice=child|50,10,20,0"
Singer "Giant", "up", "#5C940D", "voice=male port=150|95,15,15,20"
Singer "Elf", "heart", "#0C8599", "voice=child|5,10,30,0"
Singer "Ghost", "eyeoff", "#6741D9", "voice=female port=300 rate=4 delay=0|50,90,70,60"
Singer "Robot", "settings", "#495057", "voice=male port=0 chorus=80|60,0,0,0"
Singer "Opera", "bell", "#D9480F", "voice=female port=100 rate=6 reverb=45|60,0,90,0"

folder = ENVIRON$("TEMP"): IF folder = "" THEN folder = ENVIRON$("TMPDIR")
IF folder = "" THEN folder = "/tmp"
Choose 1
was = "first" ' (the first song waits for a click)

Form "Voice lab", 760, 520
FormResizable
FormTheme "coal"
DO WHILE FormOpen
    Heading "Who sings?"
    GridOf 4
    FOR i = 1 TO SINGERS
        NextIcon icon(i)
        NextHeight 64
        NextId "singer" + LTRIM$(STR$(i))
        NextStyle "fill:" + ink(i) + " text:white round:12 border:none iconsize:22 hover.opacity:88"
        IF i = who THEN NextStyle "fill:" + ink(i) + " text:white round:12 border:white thick:3 iconsize:22"
        IF Button(title(i)) THEN Choose i: was = ""
    NEXT
    GridEnd
    SkipDown 6
    RowOf 4
    size = SliderBar("Size", size, 0, 100, 5)
    breath = SliderBar("Breath", breath, 0, 100, 5)
    wobble = SliderBar("Wobble", wobble, 0, 100, 5)
    echo = SliderBar("Echo", echo, 0, 100, 5)
    SkipDown 6
    IF CustomBox("wave", RoomWidth, 120) THEN Again
    Wave WidgetX, WidgetY, WidgetWidth, WidgetHeight
    RowOf 2
    NextIcon "play"
    IF PrimaryButton("Sing again") THEN Again
    NextIcon "save"
    IF Button("Save") THEN
        IF Sing("voice.wav") THEN status = "Wrote voice.wav"
    END IF
    ' a slider that was let go: sing with it
    now = Script$
    IF was = "first" THEN was = now
    IF now <> was AND NOT FormMouse("down") THEN was = now: Again
    StatusBar status
LOOP
IF snd > 0 THEN _SNDSTOP snd: _SNDCLOSE snd
SYSTEM

SUB Singer (called AS STRING, picture AS STRING, colour AS STRING, how AS STRING)
    STATIC n AS LONG
    n = n + 1
    title(n) = called: icon(n) = picture: ink(n) = colour: settings(n) = how
END SUB

SUB Choose (i AS LONG)
    DIM v AS STRING
    who = i
    v = MID$(settings(i), INSTR(settings(i), "|") + 1)
    size = VAL(v): v = MID$(v, INSTR(v, ",") + 1)
    breath = VAL(v): v = MID$(v, INSTR(v, ",") + 1)
    wobble = VAL(v): v = MID$(v, INSTR(v, ",") + 1)
    echo = VAL(v)
    status = title(i)
END SUB

' The voice and the sliders as words of a script, and the song.
FUNCTION Script$
    DIM s AS STRING
    s = LEFT$(settings(who), INSTR(settings(who), "|") - 1)
    s = s + " gender=" + Num$(1.3 - size * .006) + " breath=" + Num$(breath / 100) + " vib=" + Num$(wobble * 1.5) + " echo=" + Num$(echo)
    Script$ = s + " t100 l4 C4 E4 G4 A4 G4:2 | F4 E4 D4 G4 C4:2 [s.i.N] [E:] [s.O.N] [f.O:] [m.i:] [l.a:] [l.a:] [l.a:] [l.a:] [l.a:]"
END FUNCTION

FUNCTION Num$ (v AS DOUBLE)
    Num$ = LTRIM$(STR$(CLNG(v * 100) / 100))
END FUNCTION

FUNCTION Sing (file AS STRING)
    DIM i AS LONG, k AS LONG, n AS LONG, p AS SINGLE
    SongNew
    SongScript Script$
    IF SongError$ <> "" THEN status = SongError$: EXIT FUNCTION
    IF SingToStereoWav(file) = 0 THEN status = SongError$: EXIT FUNCTION
    n = SingSampleCount: seconds = n / 44100
    FOR i = 0 TO 499
        p = 0
        FOR k = 1 + i * (n - 1) / 500 TO 1 + (i + 1) * (n - 1) / 500 STEP 4
            IF ABS(SingSample(k)) > p THEN p = ABS(SingSample(k))
        NEXT
        peaks(i) = p
    NEXT
    Sing = -1
END FUNCTION

SUB Again
    DIM file AS STRING
    file = folder + "/lyricvox-lab.wav"
    IF snd > 0 THEN _SNDSTOP snd: _SNDCLOSE snd: snd = 0
    IF Sing(file) = 0 THEN EXIT SUB
    snd = _SNDOPEN(file)
    KILL file
    IF snd > 0 THEN _SNDPLAY snd
    status = title(who) + " sings"
END SUB

' A picture of the sound; what was heard already is brighter.
SUB Wave (x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG, p AS SINGLE, heard AS DOUBLE, c AS _UNSIGNED LONG
    FormBox x, y, w, h, FormColor("face"), 8, FormColor("line")
    IF seconds = 0 THEN
        FormText x + w / 2 - FormTextWidth("Press a singer") / 2, y + h / 2, "Press a singer", FormColor("muted")
        EXIT SUB
    END IF
    IF snd > 0 THEN
        IF _SNDPLAYING(snd) THEN heard = _SNDGETPOS(snd) / seconds
    END IF
    FOR i = 0 TO w - 17
        p = peaks(INT(i * 500 / (w - 16))) * (h / 2 - 8)
        IF i / (w - 16) <= heard THEN c = FormColor("ink") ELSE c = FormColor("accent")
        FormLine x + 8 + i, y + h / 2 - p, x + 8 + i, y + h / 2 + p, c
    NEXT
END SUB
