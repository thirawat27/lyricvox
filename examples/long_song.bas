' "ทางกลับบ้าน" (the way home): a whole song of three minutes, with two verses, a
' chorus that comes three times, a bridge, a second voice and a band.
'
'   qbit install lyricvox arcadebox
'   qb run examples/long_song.bas
'
' It writes long_song.wav, long_song.srt (the words with their times) and
' long_song.lvx with its band, long_song_band.wav (open it with the studio). lyricvox sings and mixes, arcadebox
' makes the band. The words and the tune are new and free to use.
'$IMPORT:'lyricvox_files'
'$IMPORT:'lyricvox_edit'
'$IMPORT:'arcadebox'
$CONSOLE:ONLY
CONST TEMPO = 92
DIM SHARED song AS STRING, chords AS STRING
DIM second AS LONG, k AS LONG, i AS LONG, ok AS LONG

' Each Part has two bars: the two chords, the tune, the words. A syllable is a note.
Part "intro", "C G", "r:1 r:1", ""
Part "", "F G", "r:1 r:1", ""

Part "verse", "C G", "E4 G4 E4 G4 A4:4 G4:4 | E4:2 r:2", "แสง เย็น ทอด ยาว ตาม ทาง เดิน"
Part "", "Am F", "C4 E4 A4 G4 E4:4 D4:4 | C4:2 r:2", "ลม พัด เบา เบา ให้ ใจ เย็น"
Part "", "C G", "E4 G4 C5 C5 A4:4 G4:4 | G4:2 r:2", "หอบ ความ คิด ถึง มา เต็ม มือ"
Part "", "F G", "A4 A4 G4 E4 D4:4 E4:4 | D4:2 r:2", "อยาก บอก เธอ ว่า ใกล้ ถึง แล้ว"
Part "", "Am G", "A4 A4 C5:4 B4 A4 G4:4 | G4 A4 B4:4 A4 G4 D4:4", "อีก ไม่ ไกล อีก ไม่ นาน เห็น แสง ไฟ ที่ หน้า บ้าน"
Part "", "F G", "A4 A4 C5:4 C5 B4 A4:4 | B4 B4 C5:4 D5:4. r", "หัว ใจ เต้น แรง ทุก ก้าว ได้ ยิน เสียง เรียก"
Chorus

Part "interlude", "C G", "r:1 r:1", ""
Part "", "F G", "r:1 r:1", ""

Part "verse", "C G", "E4 G4 E4 G4 A4:4 G4:4 | E4:2 r:2", "เด็ก น้อย วิ่ง เล่น ข้าง ริม คลอง"
Part "", "Am F", "C4 E4 A4 G4 E4:4 D4:4 | C4:2 r:2", "กลิ่น ข้าว หอม ลอย มา ไกล ไกล"
Part "", "C G", "E4 G4 C5 C5 A4:4 G4:4 | G4:2 r:2", "แม่ ยืน ยิ้ม อยู่ ตรง ปะ ตู"
Part "", "F G", "A4 A4 G4 E4 D4:4 E4:4 | D4:2 r:2", "เหมือน วัน ที่ ฉัน ก้าว ออก ไป"
Part "", "Am G", "A4 A4 C5:4 B4 A4 G4:4 | G4 A4 B4:4 A4 G4 D4:4", "อีก ไม่ ไกล อีก ไม่ นาน เห็น แสง ไฟ ที่ หน้า บ้าน"
Part "", "F G", "A4 A4 C5:4 C5 B4 A4:4 | B4 B4 C5:4 D5:4. r", "หัว ใจ เต้น แรง ทุก ก้าว ได้ ยิน เสียง เรียก"
Chorus

Part "bridge", "F G", "A4:4 G4:4 F4:4. r | B4:4 A4:4 G4:4. r", "วัน ที่ ล้า วัน ที่ ท้อ"
Part "", "Em Am", "G4:4 A4:4 B4:4. r | C5:4 B4:4 A4:4. r", "ขอ แค่ ได้ ยิน เสียง เธอ"
Part "", "F G", "A4:4 A4:4 C5:4. r | B4:4 C5:4 D5:4. r", "โลก จะ กว้าง สัก แค่ ไหน"
Part "", "Am G", "C5:4 D5:4 E5:2 | D5:4 D5:2 r:4", "ใจ ก็ รู้ ทาง เดิน"
Chorus

Part "ending", "F G", "A4:4 B4:4 C5:4. r | D5:4 C5:4 B4:4. r", "กลับ บ้าน เรา กลับ บ้าน เรา"
Part "", "F C", "A4:4 G4:4 E4:2 | C5:1", "ที่ ที่ มี เธอ"

' the singer, and in the chorus a second one a third below
SongNew
SongSetTitle "ทางกลับบ้าน"
SongSetVoice "female"
SongScript "t" + LTRIM$(STR$(TEMPO)) + " l8 vib=-1 " + song
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
second = SongHarmony(1, -3, "C")
FOR k = SongSectionCount TO 1 STEP -1
    IF SongSectionName$(k) <> "chorus" THEN i = SongDeleteRange(SongSectionTick(k), SongSectionEnd(k), second)
NEXT
SongTrackSet 1, "pan", -10
SongTrackSet second, "pan", 35: SongTrackSet second, "volume", 45

' the band goes under them
Band "long_song_band.wav"
IF NOT SongSetBacking("long_song_band.wav", 45) THEN PRINT SongError$: SYSTEM 1
SongSet "reverb", 25
SongSet "fadeout", 2

PRINT SongTitle$; ":"; SongNoteCount; "notes,"; INT(SongLength); "seconds; singing..."
IF NOT SingToStereoWav("long_song.wav") THEN PRINT SongError$: SYSTEM 1
ok = SongSaveLyrics("long_song.srt")
SongSaveFile "long_song.lvx"
IF SongError$ <> "" THEN PRINT SongError$: SYSTEM 1
PRINT "wrote long_song.wav, long_song.srt and long_song.lvx"
SYSTEM

' Two bars more: their chords for the band, their notes and words for the singer.
SUB Part (section AS STRING, twoChords AS STRING, notes AS STRING, words AS STRING)
    IF LEN(section) THEN song = song + "section=" + section + " "
    song = song + notes + " " + words + CHR$(10)
    chords = chords + twoChords + " "
END SUB

SUB Chorus
    Part "chorus", "C G", "E5:4 E5:4 D5:4 C5:4 | D5 E5 D5:4. r r:4", "กลับ บ้าน เรา กลับ มา หา กัน"
    Part "", "Am F", "A4 A4 C5:4 C5 B4 A4:4 | A4 C5 C5:4. r r:4", "ฝน จะ ตก ฟ้า จะ มืด ก็ ไม่ กลัว"
    Part "", "C G", "C5:4 D5:4 E5:4 D5:4 | D5 C5 D5:4. r r:4", "มี เธอ รอ มี ไฟ ส่อง ทาง"
    Part "", "F C", "A4 B4 C5 D5 E5:4 D5:4 | B4:4 C5:2 r:4", "แค่ นี้ ก็ พอ แล้ว ทั้ง ชี วิต"
END SUB

' A bass, broken chords and drums, a bar for each chord.
SUB Band (fileName AS STRING)
    DIM rest AS STRING, chord AS STRING, bass AS STRING, high AS STRING, p AS LONG
    rest = chords
    DO WHILE LEN(rest)
        p = INSTR(rest, " ")
        chord = LEFT$(rest, p - 1): rest = MID$(rest, p + 1)
        SELECT CASE chord
            CASE "C": bass = bass + "C3 - - - G3 - - - ": high = high + "C4 E4 G4 E4 C5 G4 E4 G4 "
            CASE "G": bass = bass + "G2 - - - D3 - - - ": high = high + "B3 D4 G4 D4 B4 G4 D4 G4 "
            CASE "Am": bass = bass + "A2 - - - E3 - - - ": high = high + "A3 C4 E4 C4 A4 E4 C4 E4 "
            CASE "F": bass = bass + "F2 - - - C3 - - - ": high = high + "A3 C4 F4 C4 A4 F4 C4 F4 "
            CASE "Em": bass = bass + "E2 - - - B2 - - - ": high = high + "G3 B3 E4 B3 G4 E4 B3 E4 "
        END SELECT
    LOOP
    SongTrack "band", "triangle", bass
    SongTrack "band", "sine", high, .5
    SongTrack "band", "drums", "k h s h k h s h", .4 ' (one bar, again and again)
    SongSave "band", fileName, TEMPO
END SUB
