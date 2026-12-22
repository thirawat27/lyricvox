' A short Japanese song, written for lyricvox (words and tune are new and
' free to use): "あさのうた" - a morning song. The lyrics are kana, one mora a
' note: っ and ん are part of a note, ー holds the vowel.
' Saved as japanese_song.wav.
'
'   qb examples/japanese_song.bas && ./japanese_song
'$IMPORT:'lyricvox'
DIM s AS STRING, ok AS LONG

SongNew
SongSetTitle "あさのうた"
SongSetVoice "child"
SongSetSeed 3
s = "t112 l8 o4 "
' あさのひかり そらにうたう
s = s + "F G A C5 A:4 G:4 | F G A G F:4 F:2 | "
s = s + "あさのひかり そらにうたう "
' かぜといっしょに ゆめをみよう
s = s + "A Bb C5 D5 A G:4 | F G A G vib=40 F:4 F:2. vib=-1 | "
s = s + "かぜといっしょに ゆめをみよー "
' the same tune as romaji: lyricvox reads both
s = s + "r:4 C D F:4 G A:4 G F | F:1 "
s = s + "ra n ra ra ra ra ra n"
SongScript s
IF SongError$ <> "" THEN PRINT SongError$: END

PRINT SongTitle$; ":"; SongNoteCount; "notes,"; INT(SongLength * 10) / 10; "seconds"
ok = SingToWav("japanese_song.wav")
IF ok THEN PRINT "wrote japanese_song.wav" ELSE PRINT SongError$
SongSaveFile "japanese_song.lvx"
PRINT "wrote japanese_song.lvx (open it with the studio)"
