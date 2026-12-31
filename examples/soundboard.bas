' A board of sung sounds: a doorbell, an alarm, a robot, a ghost, a choir and
' more. A click or the key on a pad plays it; every sound is a line of script
' below, sung by lyricvox when it is first needed.
'
'   qbit install lyricvox formkit
'   qb run examples/soundboard.bas
'
' "Save all" writes the sounds as WAV files into the folder "sounds", for games
' and other programs.
'$IMPORT:'lyricvox'
'$IMPORT:'formkit_widgets'
CONST PADS = 12
DIM SHARED padName(1 TO PADS) AS STRING, padIcon(1 TO PADS) AS STRING, padInk(1 TO PADS) AS STRING
DIM SHARED padScript(1 TO PADS) AS STRING, padSound(1 TO PADS) AS LONG
DIM SHARED voice AS LONG, shift AS LONG, hall AS LONG, folder AS STRING, status AS STRING
DIM i AS LONG, wasVoice AS LONG, wasShift AS LONG, wasHall AS LONG

' the sounds: [..] has phonemes, so nothing is left to spelling
Pad "Doorbell", "home", "#1971C2", "voice=child t100 l4 E5 C5:2 [d.i:.N] [d.O:.N]"
Pad "Alarm", "clock", "#E03131", "voice=female t150 l8 A4 E5:4 r A4 E5:4 r A4 E5:4 [w.e.i.k] [a.p] [w.e.i.k] [a.p] [w.e.i.k] [a.p]"
Pad "Laugh", "star", "#F08C00", "voice=child t170 l8 G5 F5 E5 D5 C5:4 [h.a] [h.a] [h.a] [h.a] [h.a:]"
Pad "Hello", "user", "#2F9E44", "voice=female t110 l8 port=120 E4 A4:4. [h.e] [l.o:.u]"
Pad "Siren", "bell", "#C2255C", "voice=female t120 vib=0 tune=0:-500,25:500,50:-500,75:500,100:-500 A4:1 [w.u:]"
Pad "Robot", "settings", "#495057", "voice=male gender=.8 vib=0 port=0 chorus=70 t140 l8 C3 C3 C3 C3 G3 C3:4 [a.i] [E.m] [e.i] [r.o:] [b.O] [th]"
Pad "Ghost", "eyeoff", "#6741D9", "voice=male breath=.9 vib=120 rate=4 delay=0 reverb=70 echo=40 t60 port=400 C4:4 G4:4 D4:2 [u:] ~ ~"
Pad "Choir", "heart", "#0C8599", "reverb=50 t80 C4:1 a: track=2 voice=child E5:1 a: track=3 voice=female G4:1 a: track=4 voice=male C3:1 a:"
Pad "Countdown", "flag", "#5C940D", "voice=male t100 l4 G3 G3 G3 C4:2 [th.r.i:] [th.u:] [w.a.n] [g.o:.u]"
Pad "Cat", "more", "#E8590C", "voice=child gender=1.3 t120 port=250 G5:8 C5:4. [m.i:] [a.u]"
Pad "Ta-da", "ok", "#099268", "chorus=30 t140 G4:8 C5:2 [th.a] [d.a:] track=2 voice=child C5:8 E5:2 [th.a] [d.a:]"
Pad "Oh-no", "close", "#364FC7", "voice=male t120 l4 vib=60 E3 Eb3 D3 tune=0:0,100:-300 Db3:2 [w.a:] [w.a:] [w.a:] [w.a:]"

folder = ENVIRON$("TEMP"): IF folder = "" THEN folder = ENVIRON$("TMPDIR")
IF folder = "" THEN folder = "/tmp"
voice = 1
status = "Click a pad, or press its key"

Form "Soundboard", 760, 560
FormResizable
FormTheme "night"
DO WHILE FormOpen
    Heading "Soundboard"
    RowWidths "2* * 90 120"
    NextId "voice"
    voice = ComboBox("Voice", "As written|Female|Male|Child", voice)
    shift = SliderBar("Pitch", shift, -12, 12, 1)
    hall = SwitchBox("Hall", hall)
    NextIcon "save"
    IF Button("Save all") THEN SaveAll
    IF voice <> wasVoice OR shift <> wasShift OR hall <> wasHall THEN Forget
    wasVoice = voice: wasShift = shift: wasHall = hall

    ScrollBox
    GridFit 150
    FOR i = 1 TO PADS
        NextId "pad" + LTRIM$(STR$(i))
        NextIcon padIcon(i)
        NextHeight 110
        NextStyle "fill:" + padInk(i) + " text:white border:none round:14 iconsize:26 hover.opacity:88 press.opacity:70"
        IF Button(padName(i) + "  (" + MID$("1234567890QW", i, 1) + ")") THEN PlayPad i
    NEXT
    GridEnd
    ScrollEnd
    FOR i = 1 TO PADS
        IF FormKey(MID$("1234567890QW", i, 1)) THEN PlayPad i
    NEXT
    IF FormKey("Esc") THEN Quiet
    StatusBar status + "|Esc stops the sound"
LOOP
Forget
SYSTEM

SUB Pad (title AS STRING, icon AS STRING, ink AS STRING, script AS STRING)
    STATIC n AS LONG
    n = n + 1
    padName(n) = title: padIcon(n) = icon: padInk(n) = ink: padScript(n) = script
END SUB

' Sings pad i with the voice, the pitch and the hall that are set.
FUNCTION Sing (i AS LONG, file AS STRING)
    DIM k AS LONG
    VoiceSet "gender", 1: VoiceSet "breath", -1
    SongNew
    SongScript padScript(i)
    IF SongError$ <> "" THEN status = padName(i) + ": " + SongError$: EXIT FUNCTION
    FOR k = 1 TO SongNoteCount
        SongSetNote k, SongNoteStart(k), SongNoteLength(k), SongNotePitch(k) + shift
    NEXT
    IF voice > 1 THEN
        FOR k = 1 TO SongTrackCount
            SongSetTrackVoice k, RTRIM$(MID$("femalemale  child ", voice * 6 - 11, 6))
        NEXT
    END IF
    IF hall THEN SongSet "reverb", 45
    Sing = SingToStereoWav(file)
    IF SongError$ <> "" THEN status = padName(i) + ": " + SongError$
END FUNCTION

SUB PlayPad (i AS LONG)
    DIM file AS STRING
    Quiet
    IF padSound(i) = 0 THEN
        file = folder + "/lyricvox-pad.wav"
        IF Sing(i, file) = 0 THEN EXIT SUB
        padSound(i) = _SNDOPEN(file)
        KILL file
    END IF
    IF padSound(i) > 0 THEN _SNDPLAY padSound(i)
    status = "Playing: " + padName(i)
END SUB

SUB Quiet
    DIM i AS LONG
    FOR i = 1 TO PADS
        IF padSound(i) > 0 THEN _SNDSTOP padSound(i)
    NEXT
END SUB

' The sounds are sung anew after a setting has changed.
SUB Forget
    DIM i AS LONG
    FOR i = 1 TO PADS
        IF padSound(i) > 0 THEN _SNDSTOP padSound(i): _SNDCLOSE padSound(i)
        padSound(i) = 0
    NEXT
END SUB

SUB SaveAll
    DIM i AS LONG, n AS LONG, file AS STRING
    IF NOT _DIREXISTS("sounds") THEN MKDIR "sounds"
    FOR i = 1 TO PADS
        file = "sounds/" + LCASE$(padName(i)) + ".wav"
        IF Sing(i, file) THEN n = n + 1
    NEXT
    status = "Wrote" + STR$(n) + " files into the folder sounds"
    Toast status
END SUB
