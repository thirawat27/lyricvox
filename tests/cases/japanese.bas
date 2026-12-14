' Japanese lyrics: kana and romaji split into morae, and the phonemes of each
' (consonant and vowel; ん is N, a small っ is Q, ー makes the vowel long).
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM w AS STRING, s AS STRING, k AS LONG, o AS STRING
DO
    READ w
    IF w = "." THEN EXIT DO
    s = SingSplit$(w)
    o = w + " (" + SingRomaji$(w) + ") ->"
    FOR k = 1 TO SingSyllables(w)
        o = o + " " + Word$(s, k) + " [" + SingPhonemes$(Word$(s, k)) + "]"
    NEXT
    PRINT o
LOOP
' more than one mora on one note
PRINT SingPhonemes$("かん"); " | "; SingPhonemes$("きっ"); " | "; SingPhonemes$("らー"); " | "; SingPhonemes$("kaa"); " | "; SingPhonemes$("kyou"); " | "; SingPhonemes$("ん")
' by hand: hyphens keep a word whole
PRINT SingSplit$("sa-ku-ra saku-ra さく-ら")
PRINT SingAlias$("し"); " "; SingAlias$("ちゃ"); " "; SingAlias$("ふ"); " "; SingAlias$("ん"); " "; SingAlias$("ヴァ"); " "; SingAlias$("を")
PRINT SingLanguage$("さくら"); " "; SingLanguage$("sakura"); " "; SingLanguage$("123"); "."
PRINT SingPhonemes$("~"); " "; SingPhonemes$("ー"); " "; SingPhonemes$("[k.a:.N]"); " "; SingPhonemes$("[x.a.y]")
DATA "さくら","はな","きゃりー","きって","しんや","がっこう","ちょっと","ファミリー","ティーカップ","ヴァイオリン"
DATA "とうきょう","ラーメン","おんがく","きんようび","ゆめ","うた","ふじさん","つきよ","ぴょん","みゅう"
DATA "sakura","konnichiwa","kitte","shin'ya","ryokou","matcha","tsuki","fuji","gakkou","hon","kyou","utau","."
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
