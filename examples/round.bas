' A round: one tune, sung by three voices that come in one after the other,
' each at its own place between left and right.
'
'   qb run examples/round.bas
'
' It writes round.wav and round.mid (the notes, for other programs). The tune is
' new and free to use.
'$IMPORT:'lyricvox_files'
'$IMPORT:'lyricvox_edit'
$CONSOLE:ONLY
DIM tune AS STRING, pause AS STRING, t AS LONG, i AS LONG

' three phrases of two bars that sound well over each other, sung twice
tune = "C4:4 C4:4 E4:4 C4:4 | D4:4 D4:4 C4:2 la la la la la la la "
tune = tune + "E4:4 E4:4 G4:4 E4:4 | F4:4 F4:4 E4:2 lu lu lu lu lu lu lu "
tune = tune + "G4:8 A4:8 G4:8 F4:8 E4:4 G4:4 | B4:4 B4:4 G4:2 na na na na na na na na na "

SongNew
SongSetTitle "Round"
SongSetVoice "female"
SongScript "t120 " + tune + tune
FOR t = 2 TO 3
    pause = pause + "r:1 r:1 " ' each voice waits two bars longer
    IF t = 2 THEN i = SongAddTrack("second", "child") ELSE i = SongAddTrack("third", "male")
    SongScript pause + tune + tune
NEXT
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
SongTranspose 0, SongBarTick(100), -12, 3 ' the male voice an octave lower
SongTrackSet 1, "pan", -40
SongTrackSet 2, "pan", 40
SongTrackSet 3, "volume", 80
SongSet "reverb", 30

FOR t = 1 TO SongTrackCount
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = t THEN EXIT FOR
    NEXT
    PRINT "voice"; t; "starts in bar"; SongBar(SongNoteStart(i))
NEXT
IF SongCheck$ <> "" THEN PRINT SongCheck$
IF NOT SingToStereoWav("round.wav") THEN PRINT SongError$: SYSTEM 1
SongSaveMidi "round.mid"
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
PRINT "wrote round.wav ("; LTRIM$(STR$(INT(SongLength))); " seconds) and round.mid"
SYSTEM
