' lyricvox with other packages in one program: qbtest checks, arcadebox (which has
' songs of its own: SongTrack, SongSave) makes the backing music.
'$IMPORT:'lyricvox_files'
'$IMPORT:'lyricvox_edit'
'$IMPORT:'arcadebox'
'$IMPORT:'qbtest'
$CONSOLE:ONLY
DIM n AS LONG, i AS LONG
TestTiming 0

Test "a song of arcadebox goes under the voices"
    SongTrack "band", "square", "C4 E4 G4 C5"
    SongSave "band", "band.wav", 120
    ExpectFile "band.wav"
    SongNew
    SongScript "t120 l4 C4 D4 E4 F4 สวัสดี ครับ"
    n = SingRender
    Expect SongSetBacking("band.wav", 100, 0)
    ExpectText SongBacking$, "band.wav"
    Expect SingToStereoWav("both.wav"), SongError$
    ExpectFile "both.wav"
    SongTrackSet 1, "mute", 1
    n = SingRender
    Expect SingMeasureLevel(.1, .4) > .05, "the band is heard alone"
    ExpectNear SingMeasurePitch(.3, .45), 329.6, 8, "its second note is E4"

Test "a harmony is a track of its own"
    SongNew
    SongScript "t100 l4 C4 D4 E4 F4 G4 la la la la la"
    n = SongHarmony(1, 3, "C")
    ExpectEqual n, 2
    ExpectEqual SongTrackCount, 2
    ExpectEqual SongNoteCount, 10
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = 2 AND SongNoteStart(i) = 0 THEN ExpectText SongPitchName$(SongNotePitch(i)), "E4"
        IF SongNoteTrack(i) = 2 AND SongNoteStart(i) = 480 THEN ExpectText SongPitchName$(SongNotePitch(i)), "F4"
    NEXT

Test "a key that is none is refused"
    ExpectEqual SongHarmony(1, 3, "H"), 0
    ExpectNotText SongError$, ""
    ExpectEqual SongTrackCount, 2

Test "lyrics get their times"
    SongNew
    SongScript "t120 l4 C4 D4 r r E4 F4 la la ka ka"
    ExpectContains SongLyricsText$("srt"), "la la"
    ExpectContains SongLyricsText$("srt"), "-->"
    ExpectStartsWith SongLyricsText$("lrc"), "["
    ExpectText SongLyricsText$("txt"), "la la" + CHR$(10) + "ka ka" + CHR$(10)

TestDone
