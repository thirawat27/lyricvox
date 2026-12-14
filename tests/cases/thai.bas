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
DATA "สวัสดี","ครับ","ขอบคุณ","ความรัก","เพลง","ไทย","ใจ","จันทร์","เรียน","เมือง","ตัว","สวน"
DATA "หนึ่ง","ใหม่","อยู่","เด็กๆ","ขนม","ถนน","คนดี","น้ำ","ทำ","เขา","เกาะ","เธอ","เดิน","เลย"
DATA "แม่","และ","แข็ง","โมง","ก็","พระ","จริง","ทราย","กรรม","สวรรค์","ศาสตร์","ฤดู","ดวงดาว"
DATA "ร้องเพลง","ทะเล","ฟ้า","หัวใจ","ลมหนาว","พรุ่งนี้","ยิ้ม","รอ","ไกล","กลับ","บ้าน","."
SYSTEM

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
