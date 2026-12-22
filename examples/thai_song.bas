' A short Thai song, written for lyricvox (words and tune are new and free to
' use): "ฟ้าใส" - a clear sky. Sung by the built-in voice and saved as
' thai_song.wav. Each syllable gets one note; spaces part the syllables.
'
'   qb examples/thai_song.bas && ./thai_song
'$IMPORT:'lyricvox'
DIM s AS STRING, ok AS LONG

SongNew
SongSetTitle "ฟ้าใส"
SongSetVoice "female"
s = "t96 l8 o4 vib=-1 "
' ฟ้า ใส ใส ลม พัด เบา เบา
s = s + "E G A:4 A G E E:4. | "
s = s + "ฟ้า ใส ใส ลม พัด เบา เบา "
' นก ร้อง เพลง เช้า ตะ วัน ส่อง แสง
s = s + "D E G E D C D:4 D:4 | "
s = s + "นก ร้อง เพลง เช้า ตะ วัน ส่อง แสง "
' เด็ก น้อย ยิ้ม หวาน เดิน ไป ตาม ทาง
s = s + "E G A C5 A G E:4 E:4 | "
s = s + "เด็ก น้อย ยิ้ม หวาน เดิน ไป ตาม ทาง "
' ร้อง เพลง ด้วย กัน ทุก วัน สุข ใจ
s = s + "D E G A G:16 E:16 D:8 C:2 | "
s = s + "ร้อง เพลง ด้วย กัน ทุก วัน สุข ใจ"
SongScript s
IF SongError$ <> "" THEN PRINT SongError$: END

PRINT SongTitle$; ":"; SongNoteCount; "notes,"; INT(SongLength * 10) / 10; "seconds"
ok = SingToWav("thai_song.wav")
IF ok THEN PRINT "wrote thai_song.wav" ELSE PRINT SongError$
SongSaveFile "thai_song.lvx"
PRINT "wrote thai_song.lvx (open it with the studio)"
