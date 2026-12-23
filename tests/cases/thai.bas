' Thai lyrics: syllables by spelling, and the phonemes of each (initial
' consonant, vowel with its length, final consonant; tone marks are left out).
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM w AS STRING, s AS STRING, k AS LONG, o AS STRING
DO
    READ w
    IF w = "." THEN EXIT DO
    s = SingSplit$(w)
    o = w + " ->"
    FOR k = 1 TO SingSyllables(w)
        o = o + " " + Word$(s, k) + " [" + SingPhonemes$(Word$(s, k)) + "]"
    NEXT
    PRINT o
LOOP
' hyphens and spaces part syllables by hand; a word with a hyphen is not split
PRINT SingSplit$("สวัส-ดี ครับ")
PRINT SingSplit$("ความ-รัก- ฉัน")
PRINT SingSyllables("รักเธอ เสมอ")
' one note may hold more than one syllable
PRINT SingPhonemes$("สวัส")
PRINT SingAlias$("ครับ"); " "; SingAlias$("เรียน"); " "; SingAlias$("น้ำ"); " "; SingLanguage$("ไทย")
' the vowel length is kept
PRINT SingPhonemes$("กะ"); " | "; SingPhonemes$("กา"); " | "; SingPhonemes$("เกะ"); " | "; SingPhonemes$("เก"); " | "; SingPhonemes$("โต๊ะ"); " | "; SingPhonemes$("โต")
' ว as the vowel ua after two consonants, and ทธ at the end of a word
FOR k = 1 TO 9
    w = Word$("กล้วย กลวง ขวย พรวน ตรวจ กรวด ปลวก พุทธ พุทธศาสนา", k)
    PRINT w; " -> "; SingSplit$(w); " ["; SingPhonemes$(w); "]"
NEXT
' the same word typed with other characters: am as its two halves with the tone
' mark before, between and after, ae as two e
w = CHR$(224) + CHR$(185) ' (U+0E40 .. U+0E7F start with these)
FOR k = 1 TO 4
    IF k = 1 THEN o = "น" + w + CHR$(137) + w + CHR$(141) + "า"
    IF k = 2 THEN o = "น" + w + CHR$(141) + w + CHR$(137) + "า"
    IF k = 3 THEN o = "น" + w + CHR$(141) + "า" + w + CHR$(137)
    IF k = 4 THEN o = "เเม" + w + CHR$(136)
    PRINT SingSyllables(o + "ดี"); (SingSplit$(o + "ดี") = o + " ดี"); " "; SingPhonemes$(o); SingTone(o)
NEXT
' the tones as they are sung: 0 mid, 1 low, 2 falling, 3 high, 4 rising. A single
' consonant of the high or mid class leads the syllable after it.
PRINT "tone of ก็:"; SingTone("ก็")
RESTORE Tones
DO
    READ w
    IF w = "." THEN EXIT DO
    PRINT w; " ->"; Tones$(w, 0)
LOOP
' (not over a rest)
PRINT "ข r นม ->"; Tones$("ขนม", 240)
DATA "สวัสดี","ครับ","ขอบคุณ","ความรัก","เพลง","ไทย","ใจ","จันทร์","เรียน","เมือง","ตัว","สวน"
DATA "หนึ่ง","ใหม่","อยู่","เด็กๆ","ขนม","ถนน","คนดี","น้ำ","ทำ","เขา","เกาะ","เธอ","เดิน","เลย"
DATA "แม่","และ","แข็ง","โมง","ก็","พระ","จริง","ทราย","กรรม","สวรรค์","ศาสตร์","ฤดู","ดวงดาว"
DATA "ร้องเพลง","ทะเล","ฟ้า","หัวใจ","ลมหนาว","พรุ่งนี้","ยิ้ม","รอ","ไกล","กลับ","บ้าน","."
Tones:
DATA "ขนม","ถนน","สนุก","ตลาด","ตลก","ฝรั่ง","สมุด","ขยะ","อร่อย","จมูก","ฉลาด","สนาม","สมัย","ขยัน","ถวาย","สว่าง","องุ่น","ขณะ"
DATA "สมาธิ","อนุญาต","ขโมย","สบาย","ความรัก","ดอกไม้","ผู้หญิง","พรุ่งนี้","คิดถึง","สวัสดี","กล้วย","."
SYSTEM

' The tone of every syllable, from the pitch sung just after its beat;
' rest is the ticks between the notes.
FUNCTION Tones$ (text AS STRING, rest AS LONG)
    DIM i AS LONG, d AS DOUBLE, r AS STRING, n AS LONG
    SongNew
    SongScript "t60 vib=0"
    FOR i = 1 TO SingSyllables(text): n = SongAddNote(i * (480 + rest), 480, 60, ""): NEXT
    n = SongLyrics(text, 1)
    SingPlan
    FOR i = 1 TO SongNoteCount
        d = SingCurve(SongSeconds(SongNoteStart(i)) + .04) - 60
        IF d > .9 THEN
            r = r + " 2"
        ELSEIF d > .25 THEN
            r = r + " 1"
        ELSEIF d > -.25 THEN
            r = r + " 0"
        ELSEIF d > -1.1 THEN
            r = r + " 3"
        ELSE
            r = r + " 4"
        END IF
    NEXT
    Tones$ = r
END FUNCTION

FUNCTION Word$ (s AS STRING, k AS LONG)
    DIM p AS LONG, q AS LONG, n AS LONG
    p = 1
    DO
        DO WHILE MID$(s, p, 1) = " "
            p = p + 1
        LOOP
        IF p > LEN(s) THEN EXIT FUNCTION
        q = INSTR(p, s, " ")
        IF q = 0 THEN q = LEN(s) + 1
        n = n + 1
        IF n = k THEN Word$ = MID$(s, p, q - p): EXIT FUNCTION
        p = q
    LOOP
END FUNCTION
