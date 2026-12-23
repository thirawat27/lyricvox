'===============================================================================
' lyricvox ('$IMPORT:'lyricvox')
'===============================================================================
' A singing voice synthesizer: write a melody with lyrics in Thai or Japanese
' (kana or romaji), and lyricvox sings it into a WAV file (44.1 kHz, 16-bit,
' mono). It sings with a voice of its own made from formulas (formant
' synthesis, no recordings needed) or with a voicebank: a folder of WAV files
' you record, one per syllable, and a text file that says where each one starts.
'
'   '$IMPORT:'lyricvox'
'   SongNew
'   SongScript "t100 voice=female l4 C4 D4 E4 สวัสดี G4:2 ครับ | G4 sa E4 ku C4:2 ra"
'   IF SingToWav("hello.wav") THEN PRINT "done" ELSE PRINT SongError$
'
' Each syllable of the lyrics goes to the next note. docs/reference.md has
' the whole API and the formats.
'
' A song is a list of notes, each with a start and a length in ticks (480 to
' a quarter note), a pitch (MIDI note number, 60 = C4) and a lyric (one
' syllable). SongScript reads a short text format, SongLoad and SongSaveFile read
' and write the project file of the studio (examples/studio.bas).
'
' Names that start with lv are the module's own and may change.
'===============================================================================

CONST lvgRate = 44100 ' samples per second of everything lyricvox makes
CONST lvgHop = 220 ' samples between two frames of the voice's settings (5 ms)
CONST lvgTpq = 480 ' ticks to a quarter note

TYPE lvNoteT
    start AS LONG ' ticks
    length AS LONG ' ticks
    pitch AS LONG ' MIDI note number
    lyric AS STRING
    vel AS SINGLE ' 0..127, loudness
    vib AS SINGLE ' vibrato depth in cents, -1 = by the length of the note
    rate AS SINGLE ' vibrato speed in Hz
    delay AS SINGLE ' part of the note before the vibrato starts, 0..1
    port AS SINGLE ' glide from the note before, milliseconds
    bend AS SINGLE ' the note starts this many cents off and glides to the pitch
END TYPE

' the song
DIM SHARED lvgN AS LONG, lvgReady AS LONG
REDIM SHARED lvgNote(1 TO 64) AS lvNoteT
DIM SHARED lvgTmN AS LONG
REDIM SHARED lvgTmTick(1 TO 16) AS LONG, lvgTmBpm(1 TO 16) AS DOUBLE
DIM SHARED lvgTitle AS STRING, lvgVoice AS STRING, lvgSeed AS LONG, lvgErr AS STRING
DIM SHARED lvgGender AS SINGLE, lvgBreath AS SINGLE, lvgVolume AS SINGLE, lvgTone AS SINGLE
' defaults of the script for the notes that follow
DIM SHARED lvgDVel AS SINGLE, lvgDVib AS SINGLE, lvgDRate AS SINGLE, lvgDDelay AS SINGLE
DIM SHARED lvgDPort AS SINGLE, lvgDBend AS SINGLE

' the sound made by SingRender
REDIM SHARED lvgOut(0 TO 1) AS SINGLE
DIM SHARED lvgOutN AS LONG, lvgMissing AS STRING

' frames of the voice's settings, 5 ms apart: lvgFr(setting, frame)
REDIM SHARED lvgFr(0 TO 11, 0 TO 1) AS SINGLE
DIM SHARED lvgFrN AS LONG

' the plan of a song: notes in order of time, their phonemes and segments
REDIM SHARED lvgPOn(1 TO 64) AS DOUBLE, lvgPOff(1 TO 64) AS DOUBLE, lvgPEnd(1 TO 64) AS DOUBLE
REDIM SHARED lvgPPre(1 TO 64) AS DOUBLE, lvgPIdx(1 TO 64) AS LONG, lvgPLeg(1 TO 64) AS LONG
REDIM SHARED lvgPPh(1 TO 64) AS STRING, lvgPOvl(1 TO 64) AS DOUBLE, lvgPEntry(1 TO 64) AS LONG
REDIM SHARED lvgPSkip(1 TO 64) AS DOUBLE
DIM SHARED lvgSgN AS LONG
REDIM SHARED lvgSgT0(1 TO 256) AS DOUBLE, lvgSgT1(1 TO 256) AS DOUBLE, lvgSgPh(1 TO 256) AS LONG
REDIM SHARED lvgSgNote(1 TO 256) AS LONG, lvgSgRole(1 TO 256) AS LONG, lvgSgNextV(1 TO 256) AS LONG
' where each segment aims (F1..F3 of a man) and the formants at its two ends
REDIM SHARED lvgSgF(1 TO 3, 1 TO 1) AS SINGLE, lvgSgL(1 TO 3, 1 TO 1) AS SINGLE, lvgSgR(1 TO 3, 1 TO 1) AS SINGLE
REDIM SHARED lvgSgTl(1 TO 1) AS DOUBLE, lvgSgTr(1 TO 1) AS DOUBLE, lvgSgOpen(1 TO 1) AS DOUBLE
REDIM SHARED lvgSgPrevV(1 TO 256) AS LONG, lvgSgFirst(1 TO 256) AS LONG, lvgSgLast(1 TO 256) AS LONG

' phonemes: name, kind (1 vowel, 2 stop, 3 fricative, 4 affricate, 5 nasal,
' 6 approximant, 7 h, 8 silence), voiced, place (1 lips, 2 teeth ridge,
' 3 palate, 4 velum, 5 glottis), formants of a man's voice, length in ms,
' noise level, centre and width, aspirated
DIM SHARED lvgPhN AS LONG
DIM SHARED lvgPhName(1 TO 48) AS STRING, lvgPhKind(1 TO 48) AS LONG, lvgPhVoiced(1 TO 48) AS LONG
DIM SHARED lvgPhPlace(1 TO 48) AS LONG, lvgPhF1(1 TO 48) AS SINGLE, lvgPhF2(1 TO 48) AS SINGLE
DIM SHARED lvgPhF3(1 TO 48) AS SINGLE, lvgPhDur(1 TO 48) AS SINGLE, lvgPhAF(1 TO 48) AS SINGLE
DIM SHARED lvgPhFF(1 TO 48) AS SINGLE, lvgPhFB(1 TO 48) AS SINGLE, lvgPhAsp(1 TO 48) AS LONG

' Thai letters: initial and final sounds of the consonants U+0E01..U+0E2E
DIM SHARED lvgThIni(1 TO 46) AS STRING, lvgThFin(1 TO 46) AS STRING
' kana U+3041..U+3096 as romaji
DIM SHARED lvgKana(1 TO 86) AS STRING

' the voice: formant scales, high formants, open quotient, breath, jitter, shimmer
DIM SHARED lvgVS1 AS SINGLE, lvgVS2 AS SINGLE, lvgVS3 AS SINGLE, lvgVF4 AS SINGLE, lvgVF5 AS SINGLE
DIM SHARED lvgVOQ AS SINGLE, lvgVBr AS SINGLE, lvgVJit AS SINGLE, lvgVShim AS SINGLE, lvgVB1 AS SINGLE, lvgVDark AS SINGLE

' the random numbers of a render (the same seed gives the same sound)
DIM SHARED lvgRnd AS _INTEGER64

' a voicebank: entries alias -> file, offset, consonant, length, preutterance,
' overlap (ms), and once loaded: samples in a pool, pitch, pitch marks
DIM SHARED lvgBkDir AS STRING, lvgBkName AS STRING, lvgBkN AS LONG, lvgBkLoaded AS STRING
REDIM SHARED lvgBkAlias(1 TO 64) AS STRING, lvgBkFile(1 TO 64) AS STRING
REDIM SHARED lvgBkOff(1 TO 64) AS SINGLE, lvgBkCon(1 TO 64) AS SINGLE, lvgBkLen(1 TO 64) AS SINGLE
REDIM SHARED lvgBkPre(1 TO 64) AS SINGLE, lvgBkOvl(1 TO 64) AS SINGLE
REDIM SHARED lvgBkAt(1 TO 64) AS LONG, lvgBkCount(1 TO 64) AS LONG, lvgBkF0(1 TO 64) AS SINGLE
REDIM SHARED lvgBkMk(1 TO 64) AS LONG, lvgBkMkN(1 TO 64) AS LONG
REDIM SHARED lvgPool(0 TO 1) AS SINGLE, lvgMarks(0 TO 1) AS LONG
DIM SHARED lvgPoolN AS LONG, lvgMarksN AS LONG

' a WAV file read by lvReadWav
REDIM SHARED lvgWav(0 TO 1) AS SINGLE
DIM SHARED lvgWavN AS LONG

DIM SHARED lvgPN AS LONG, lvgLead AS DOUBLE, lvgBank AS LONG
DIM SHARED lvgGa(1 TO 5) AS DOUBLE, lvgGb(1 TO 5) AS DOUBLE, lvgGc(1 TO 5) AS DOUBLE ' the filters of lvFilterGain
DIM SHARED lvgCpLen AS LONG ' bytes of the last character read by lvCp

'-------------------------------------------------------------------------------
' Set up
'-------------------------------------------------------------------------------

' Fills the tables once; every public SUB and FUNCTION calls it.
SUB lvInit
    DIM t AS STRING, row AS STRING, i AS LONG, k AS LONG
    IF lvgReady THEN EXIT SUB
    lvgReady = -1
    ' name kind voiced place F1 F2 F3 ms noise centre width aspirated
    t = "a 1 1 0 780 1400 2600 0 0 0 0 0;i 1 1 0 310 2200 3000 0 0 0 0 0;u 1 1 0 350 800 2400 0 0 0 0 0;"
    t = t + "e 1 1 0 430 2020 2640 0 0 0 0 0;o 1 1 0 460 820 2650 0 0 0 0 0;E 1 1 0 650 1750 2500 0 0 0 0 0;"
    t = t + "O 1 1 0 620 970 2600 0 0 0 0 0;M 1 1 0 365 1420 2400 0 0 0 0 0;7 1 1 0 480 1420 2500 0 0 0 0 0;"
    t = t + "p 2 0 1 280 900 2300 80 .5 1400 2500 0;ph 2 0 1 280 900 2300 125 .5 1400 2500 1;b 2 1 1 250 900 2300 75 .25 1200 2000 0;"
    t = t + "t 2 0 2 280 1700 2700 80 1.1 4800 3500 0;th 2 0 2 280 1700 2700 130 1.1 4800 3500 1;d 2 1 2 250 1700 2700 70 .5 4500 3000 0;"
    t = t + "k 2 0 4 280 1900 2400 85 1 2300 1500 0;kh 2 0 4 280 1900 2400 135 1 2300 1500 1;g 2 1 4 250 1900 2400 70 .5 2300 1500 0;"
    t = t + "c 4 0 3 280 2100 2900 100 1.5 5000 4500 0;ch 4 0 3 280 2100 2900 145 1.4 4600 4500 1;ts 4 0 2 280 1700 2700 120 1.3 7000 3500 0;"
    t = t + "dj 4 1 3 250 2100 2900 85 .8 4600 4000 0;s 3 0 2 280 1700 2700 130 1.3 7200 4200 0;sh 3 0 3 280 2100 2900 130 1.3 4200 3600 0;"
    t = t + "f 3 0 1 280 900 2300 110 .28 5500 7000 0;z 3 1 2 250 1700 2700 90 .7 7000 4000 0;h 7 0 5 0 0 0 90 0 0 0 0;"
    t = t + "m 5 1 1 260 1080 2250 85 0 0 0 0;n 5 1 2 260 1500 2550 80 0 0 0 0;N 5 1 4 270 1900 2500 90 0 0 0 0;"
    t = t + "r 6 1 2 430 1450 2200 45 0 0 0 0;l 6 1 2 360 1150 2750 70 0 0 0 0;w 6 1 1 330 720 2300 70 0 0 0 0;"
    t = t + "y 6 1 3 300 2200 3000 70 0 0 0 0;? 8 0 5 0 0 0 35 0 0 0 0;Q 8 0 0 0 0 0 80 0 0 0 0"
    lvgPhN = 0
    DO
        k = INSTR(t, ";")
        IF k = 0 THEN row = t: t = "" ELSE row = LEFT$(t, k - 1): t = MID$(t, k + 1)
        lvgPhN = lvgPhN + 1: i = lvgPhN
        lvgPhName(i) = lvItem$(row, 1)
        lvgPhKind(i) = VAL(lvItem$(row, 2)): lvgPhVoiced(i) = VAL(lvItem$(row, 3)): lvgPhPlace(i) = VAL(lvItem$(row, 4))
        lvgPhF1(i) = VAL(lvItem$(row, 5)): lvgPhF2(i) = VAL(lvItem$(row, 6)): lvgPhF3(i) = VAL(lvItem$(row, 7))
        lvgPhDur(i) = VAL(lvItem$(row, 8)) / 1000: lvgPhAF(i) = VAL(lvItem$(row, 9))
        lvgPhFF(i) = VAL(lvItem$(row, 10)): lvgPhFB(i) = VAL(lvItem$(row, 11)): lvgPhAsp(i) = VAL(lvItem$(row, 12))
    LOOP WHILE t <> ""
    t = "k kh kh kh kh kh N c ch ch s ch y d t th th th n d t th th th n b p ph f ph f ph m y r r l l w s s s h l - h"
    FOR i = 1 TO 46: lvgThIni(i) = lvItem$(t, i): NEXT
    t = "k k k k k k N t t t t t n t t t t t n t t t t t n p p p p p p p m y n - n - w t t t - n - -"
    FOR i = 1 TO 46: lvgThFin(i) = lvItem$(t, i): NEXT
    t = "xa a xi i xu u xe e xo o ka ga ki gi ku gu ke ge ko go sa za shi ji su zu se ze so zo "
    t = t + "ta da chi ji xtsu tsu zu te de to do na ni nu ne no ha ba pa hi bi pi fu bu pu he be pe ho bo po "
    t = t + "ma mi mu me mo xya ya xyu yu xyo yo ra ri ru re ro xwa wa wi we wo n vu xka xke"
    FOR i = 1 TO 86: lvgKana(i) = lvItem$(t, i): NEXT
    lvSongDefaults
END SUB

SUB lvSongDefaults
    lvgN = 0
    lvgTmN = 1: lvgTmTick(1) = 0: lvgTmBpm(1) = 120
    lvgTitle = "": lvgVoice = "female": lvgSeed = 1: lvgErr = ""
    lvgGender = 1: lvgBreath = -1: lvgVolume = 100: lvgTone = 1
    lvgDVel = 100: lvgDVib = -1: lvgDRate = 5.5: lvgDDelay = .3: lvgDPort = 60: lvgDBend = 0
END SUB

'-------------------------------------------------------------------------------
' Small helpers
'-------------------------------------------------------------------------------

' The k-th word of s (words are parted by spaces).
FUNCTION lvItem$ (s AS STRING, k AS LONG)
    DIM p AS LONG, q AS LONG, n AS LONG
    p = 1
    DO
        DO WHILE p <= LEN(s)
            IF ASC(s, p) <> 32 THEN EXIT DO
            p = p + 1
        LOOP
        IF p > LEN(s) THEN EXIT FUNCTION
        q = INSTR(p, s, " ")
        IF q = 0 THEN q = LEN(s) + 1
        n = n + 1
        IF n = k THEN lvItem$ = MID$(s, p, q - p): EXIT FUNCTION
        p = q
    LOOP
END FUNCTION

' How many words s has.
FUNCTION lvWords& (s AS STRING)
    DIM p AS LONG, n AS LONG, inw AS LONG
    FOR p = 1 TO LEN(s)
        IF ASC(s, p) = 32 THEN
            inw = 0
        ELSEIF inw = 0 THEN
            inw = -1: n = n + 1
        END IF
    NEXT
    lvWords& = n
END FUNCTION

' The word of s at or after p, "" when there is none; p moves behind it. (For
' walking through a long text: lvItem$ looks from the start every time.)
FUNCTION lvNextWord$ (s AS STRING, p AS LONG)
    DIM q AS LONG
    DO WHILE p <= LEN(s)
        IF ASC(s, p) <> 32 THEN EXIT DO
        p = p + 1
    LOOP
    IF p > LEN(s) THEN EXIT FUNCTION
    q = INSTR(p, s, " ")
    IF q = 0 THEN q = LEN(s) + 1
    lvNextWord$ = MID$(s, p, q - p)
    p = q
END FUNCTION

' The line of s at p, without its line feed; p moves to the next one.
FUNCTION lvNextLine$ (s AS STRING, p AS LONG)
    DIM q AS LONG
    q = INSTR(p, s, CHR$(10))
    IF q = 0 THEN q = LEN(s) + 1
    lvNextLine$ = MID$(s, p, q - p)
    p = q + 1
END FUNCTION

' The character of s that starts at byte p; lvgCpLen is its length in bytes.
FUNCTION lvCp& (s AS STRING, p AS LONG)
    DIM a AS LONG, n AS LONG, i AS LONG, c AS LONG, b AS LONG
    lvgCpLen = 1
    IF p < 1 OR p > LEN(s) THEN lvCp& = 0: EXIT FUNCTION
    a = ASC(s, p)
    lvCp& = a
    IF a < &HC2 THEN EXIT FUNCTION
    IF a < &HE0 THEN
        n = 1: c = a AND 31
    ELSEIF a < &HF0 THEN
        n = 2: c = a AND 15
    ELSEIF a < &HF5 THEN
        n = 3: c = a AND 7
    ELSE
        EXIT FUNCTION
    END IF
    IF p + n > LEN(s) THEN EXIT FUNCTION
    FOR i = 1 TO n
        b = ASC(s, p + i)
        IF (b AND &HC0) <> &H80 THEN EXIT FUNCTION
        c = c * 64 + (b AND 63)
    NEXT
    lvgCpLen = n + 1
    lvCp& = c
END FUNCTION

' A character as UTF-8.
FUNCTION lvU8$ (c AS LONG)
    IF c < 128 THEN
        lvU8$ = CHR$(c)
    ELSEIF c < 2048 THEN
        lvU8$ = CHR$(&HC0 OR (c \ 64)) + CHR$(&H80 OR (c AND 63))
    ELSEIF c < 65536 THEN
        lvU8$ = CHR$(&HE0 OR (c \ 4096)) + CHR$(&H80 OR ((c \ 64) AND 63)) + CHR$(&H80 OR (c AND 63))
    ELSE
        lvU8$ = CHR$(&HF0 OR (c \ 262144)) + CHR$(&H80 OR ((c \ 4096) AND 63)) + CHR$(&H80 OR ((c \ 64) AND 63)) + CHR$(&H80 OR (c AND 63))
    END IF
END FUNCTION

' A random number 0 <= r < 1 from the render's own generator.
FUNCTION lvRand#
    lvgRnd = (lvgRnd * 1664525 + 1013904223) AND 4294967295&&
    lvRand# = lvgRnd / 4294967296#
END FUNCTION

' Text with spaces, tabs and line ends taken off both sides.
FUNCTION lvTrim$ (s AS STRING)
    DIM a AS LONG, b AS LONG
    a = 1: b = LEN(s)
    DO WHILE a <= b
        IF ASC(s, a) > 32 THEN EXIT DO
        a = a + 1
    LOOP
    DO WHILE b >= a
        IF ASC(s, b) > 32 THEN EXIT DO
        b = b - 1
    LOOP
    lvTrim$ = MID$(s, a, b - a + 1)
END FUNCTION

' A number without the space STR$ puts before it.
FUNCTION lvNum$ (v AS DOUBLE)
    DIM s AS STRING, n AS _INTEGER64
    IF v = INT(v) AND ABS(v) < 1D+15 THEN n = v: s = LTRIM$(STR$(n)) ELSE s = LTRIM$(STR$(CSNG(v)))
    IF LEFT$(s, 1) = "." THEN s = "0" + s
    IF LEFT$(s, 2) = "-." THEN s = "-0" + MID$(s, 2)
    lvNum$ = s
END FUNCTION

' The number of a phoneme name, 0 when there is none.
FUNCTION lvPhId& (nm AS STRING)
    DIM i AS LONG
    FOR i = 1 TO lvgPhN
        IF lvgPhName(i) = nm THEN lvPhId& = i: EXIT FUNCTION
    NEXT
END FUNCTION

'-------------------------------------------------------------------------------
' Lyrics: syllables and phonemes
'-------------------------------------------------------------------------------
' Phonemes are written as words: consonants p ph b t th d k kh g c ch ts dj s sh
' f z h m n N (ng) r l w y, ? (a glottal stop: the end of a short Thai vowel)
' and Q (the silence of a small tsu); vowels a i u e o E (as in แ) O (as in อ)
' M (as in อึ) 7 (as in เออ), with : after a long vowel.

' Splits lyrics into syllables, one for each note, parted by spaces. Thai is
' split by its spelling (สวัสดี -> ส วัส ดี), kana by mora (a small ゃ ゅ ょ or
' っ stays with the kana before it, ん and ー are morae of their own), romaji the
' same way. A word with a hyphen is not split further: each piece between the
' hyphens is one syllable (สวัส-ดี), and a word that ends with - stays whole.
FUNCTION SingSplit$ (text AS STRING)
    DIM s AS STRING, w AS STRING, r AS STRING, p AS LONG, q AS LONG, k AS LONG, at AS LONG
    lvInit
    s = text
    FOR p = 1 TO LEN(s)
        k = ASC(s, p)
        IF k = 9 OR k = 10 OR k = 13 THEN MID$(s, p, 1) = " "
    NEXT
    at = 1
    FOR k = 1 TO lvWords(s)
        w = lvNextWord$(s, at)
        IF LEFT$(w, 1) = "[" OR w = "~" THEN
            r = r + " " + w
        ELSEIF INSTR(w, "-") THEN
            p = 1
            DO
                q = INSTR(p, w, "-")
                IF q = 0 THEN q = LEN(w) + 1
                IF q > p THEN r = r + " " + MID$(w, p, q - p)
                p = q + 1
            LOOP WHILE p <= LEN(w)
        ELSE
            r = r + " " + lvSplitWord$(w)
        END IF
    NEXT
    SingSplit$ = LTRIM$(r)
END FUNCTION

' How many syllables SingSplit makes of text.
FUNCTION SingSyllables& (text AS STRING)
    SingSyllables& = lvWords(SingSplit$(text))
END FUNCTION

' The phonemes of one syllable, parted by spaces: "ดี" -> "d i:",
' "ครับ" -> "kh r a p", "か" -> "k a", "kyou" -> "k y o u", "ん" -> "N".
' A syllable of more than one part is sung on one note ("かん" -> "k a N").
' "~" holds the vowel of the note before; "[k.a:.N]" gives phonemes as they are.
FUNCTION SingPhonemes$ (syllable AS STRING)
    DIM s AS STRING, lang AS STRING
    lvInit
    s = lvTrim$(syllable)
    IF s = "" THEN SingPhonemes$ = "": EXIT FUNCTION
    IF s = "~" OR s = lvU8$(&H30FC) THEN SingPhonemes$ = "~": EXIT FUNCTION
    IF LEFT$(s, 1) = "[" THEN
        s = MID$(s, 2)
        IF RIGHT$(s, 1) = "]" THEN s = LEFT$(s, LEN(s) - 1)
        SingPhonemes$ = lvCheckPh$(s)
        EXIT FUNCTION
    END IF
    lang = SingLanguage$(s)
    IF lang = "th" THEN
        SingPhonemes$ = lvThaiPh$(s)
    ELSEIF lang = "ja" THEN
        SingPhonemes$ = lvRomajiPh$(lvKanaRomaji$(s))
    ELSE
        SingPhonemes$ = lvRomajiPh$(LCASE$(s))
    END IF
END FUNCTION

' The tone of a Thai syllable: 0 mid, 1 low, 2 falling, 3 high, 4 rising (0 for
' other languages). It comes from the class of the first consonant, the tone
' mark, and how the syllable ends.
FUNCTION SingTone& (syllable AS STRING)
    SingTone& = lvToneOf&(syllable, 0)
END FUNCTION

' The class of a Thai consonant: 1 mid, 2 high, 0 low.
FUNCTION lvThClass& (x AS LONG)
    SELECT CASE x
        CASE &H0E01, &H0E08, &H0E0E, &H0E0F, &H0E14, &H0E15, &H0E1A, &H0E1B, &H0E2D: lvThClass& = 1
        CASE &H0E02, &H0E03, &H0E09, &H0E10, &H0E16, &H0E1C, &H0E1D, &H0E28, &H0E29, &H0E2A, &H0E2B: lvThClass& = 2
    END SELECT
END FUNCTION

' The tone of a syllable sung right after the syllable before: a single
' consonant of the high or mid class leads ง ญ น ม ย ร ล ว, so that they take its
' class (ข นม, ต ลาด, ฝ รั่ง).
FUNCTION lvLedTone& (syllable AS STRING, before AS STRING)
    DIM lead AS LONG, x AS LONG, own AS LONG
    lvInit
    own = lvToneOf&(syllable, 0)
    lvLedTone& = own
    lead = lvCp(before, 1)
    IF lvgCpLen <> LEN(before) OR lvThClass(lead) = 0 THEN EXIT FUNCTION
    x = lvCp(syllable, 1)
    IF lead = &H0E2D THEN
        ' the อ of Pali words leaves a short syllable as it is (อ นุ, อ นิจ จัง)
        IF own = 3 THEN EXIT FUNCTION
        IF lvThLV(x) THEN x = lvCp(syllable, 1 + lvgCpLen) ' อ เนก
    END IF
    ' (a vowel written between the two parts them: ข โมย, ส โม สร)
    IF NOT (lvThSonor(x) OR (x = &H0E13 AND lvThClass(lead) = 2)) THEN EXIT FUNCTION ' ข ณะ
    IF syllable = "มา" THEN EXIT FUNCTION ' ส มา คม, ส มา ธิ, ข มา
    lvLedTone& = lvToneOf&(syllable, lead)
END FUNCTION

' SingTone, with the class of the consonant lead when it is not 0.
FUNCTION lvToneOf& (syllable AS STRING, lead AS LONG)
    DIM p AS LONG, c AS LONG, first AS LONG, mark AS LONG, cls AS LONG, ph AS STRING, e AS STRING, lng AS LONG, dead AS LONG, k AS LONG
    lvInit
    IF SingLanguage$(syllable) <> "th" THEN EXIT FUNCTION
    p = 1
    DO WHILE p <= LEN(syllable)
        c = lvCp(syllable, p): p = p + lvgCpLen
        IF first = 0 AND c >= &H0E01 AND c <= &H0E2E THEN first = c
        IF c >= &H0E48 AND c <= &H0E4B THEN mark = c - &H0E47
    LOOP
    IF first = 0 THEN EXIT FUNCTION
    IF lvTrim$(syllable) = "ก็" THEN lvToneOf& = 2: EXIT FUNCTION
    IF lead THEN first = lead
    cls = lvThClass(first)
    SELECT CASE mark
        CASE 1: IF cls THEN lvToneOf& = 1 ELSE lvToneOf& = 2
        CASE 2: IF cls THEN lvToneOf& = 2 ELSE lvToneOf& = 3
        CASE 3: lvToneOf& = 3
        CASE 4: lvToneOf& = 4
        CASE ELSE
            ph = SingPhonemes$(syllable): k = lvWords(ph)
            e = lvItem$(ph, k)
            lng = INSTR(ph, ":") > 0 OR INSTR(ph, "i a") > 0 OR INSTR(ph, "u a") > 0 OR INSTR(ph, "M a") > 0
            dead = INSTR(" k t p ? ", " " + e + " ") > 0 OR INSTR(" a i u e o E O M 7 ", " " + e + " ") > 0 AND NOT lng
            IF dead THEN
                IF cls THEN
                    lvToneOf& = 1
                ELSEIF lng THEN
                    lvToneOf& = 2
                ELSE
                    lvToneOf& = 3
                END IF
            ELSEIF cls = 2 THEN
                lvToneOf& = 4
            END IF
    END SELECT
END FUNCTION

' "th" for Thai, "ja" for kana, "romaji" for Latin letters, "" for none.
FUNCTION SingLanguage$ (text AS STRING)
    DIM p AS LONG, c AS LONG, latin AS LONG
    p = 1
    DO WHILE p <= LEN(text)
        c = lvCp(text, p)
        IF c >= &HE01 AND c <= &HE5B THEN SingLanguage$ = "th": EXIT FUNCTION
        IF c >= &H3041 AND c <= &H30FC THEN SingLanguage$ = "ja": EXIT FUNCTION
        IF (c >= 65 AND c <= 90) OR (c >= 97 AND c <= 122) THEN latin = -1
        p = p + lvgCpLen
    LOOP
    IF latin THEN SingLanguage$ = "romaji"
END FUNCTION

' Kana as romaji: "きって" -> "kitte", "らーめん" -> "raamen", "しんや" -> "shin'ya".
' Other characters stay as they are.
FUNCTION SingRomaji$ (kana AS STRING)
    lvInit
    SingRomaji$ = lvKanaRomaji$(kana)
END FUNCTION

' The name of a syllable in a voicebank: plain letters made from its sound.
' Japanese gives romaji ("し" -> "shi"); Thai gives its phonemes without
' spaces and length marks ("ครับ" -> "khrap"); "~" gives "~".
FUNCTION SingAlias$ (syllable AS STRING)
    DIM s AS STRING, ph AS STRING, r AS STRING, i AS LONG, c AS STRING
    lvInit
    s = lvTrim$(syllable)
    IF SingLanguage$(s) = "ja" THEN
        r = lvKanaRomaji$(s)
        i = INSTR(r, "'")
        DO WHILE i
            r = LEFT$(r, i - 1) + MID$(r, i + 1): i = INSTR(r, "'")
        LOOP
        SingAlias$ = r: EXIT FUNCTION
    END IF
    IF SingLanguage$(s) = "romaji" AND LEFT$(s, 1) <> "[" THEN SingAlias$ = LCASE$(s): EXIT FUNCTION
    ph = SingPhonemes$(s)
    FOR i = 1 TO LEN(ph)
        c = MID$(ph, i, 1)
        IF c <> " " AND c <> ":" AND c <> "?" THEN r = r + c
    NEXT
    SingAlias$ = r
END FUNCTION

' Keeps the phonemes lyricvox knows of a list parted by dots or spaces.
FUNCTION lvCheckPh$ (s AS STRING)
    DIM t AS STRING, r AS STRING, w AS STRING, k AS LONG, nm AS STRING, p AS LONG
    t = s
    FOR k = 1 TO LEN(t)
        IF MID$(t, k, 1) = "." OR MID$(t, k, 1) = "," THEN MID$(t, k, 1) = " "
    NEXT
    p = 1
    FOR k = 1 TO lvWords(t)
        w = lvNextWord$(t, p)
        nm = w
        IF RIGHT$(nm, 1) = ":" THEN nm = LEFT$(nm, LEN(nm) - 1)
        IF lvPhId(nm) THEN r = r + " " + w
    NEXT
    lvCheckPh$ = LTRIM$(r)
END FUNCTION

' One word split into syllables, parted by spaces.
FUNCTION lvSplitWord$ (w AS STRING)
    DIM p AS LONG, c AS LONG, kind AS LONG, chunk AS STRING, r AS STRING, k AS LONG
    ' runs of Thai, kana and Latin letters
    p = 1
    DO WHILE p <= LEN(w)
        c = lvCp(w, p)
        IF c >= &HE01 AND c <= &HE5B THEN
            k = 1
        ELSEIF c >= &H3041 AND c <= &H30FC THEN
            k = 2
        ELSEIF (c >= 65 AND c <= 90) OR (c >= 97 AND c <= 122) OR c = 39 THEN
            k = 3
        ELSE
            k = 0
        END IF
        IF k <> kind THEN
            r = r + lvSplitRun$(chunk, kind)
            chunk = "": kind = k
        END IF
        IF k THEN chunk = chunk + MID$(w, p, lvgCpLen)
        p = p + lvgCpLen
    LOOP
    r = r + lvSplitRun$(chunk, kind)
    lvSplitWord$ = LTRIM$(r)
END FUNCTION

FUNCTION lvSplitRun$ (chunk AS STRING, kind AS LONG)
    IF chunk = "" THEN EXIT FUNCTION
    SELECT CASE kind
        CASE 1: lvSplitRun$ = " " + lvThaiSplit$(chunk)
        CASE 2: lvSplitRun$ = " " + lvKanaSplit$(chunk)
        CASE 3: lvSplitRun$ = " " + lvRomajiSplit$(chunk)
    END SELECT
END FUNCTION

'-------------------------------------------------------------------------------
' Thai
'-------------------------------------------------------------------------------

FUNCTION lvAt& (c() AS LONG, n AS LONG, p AS LONG)
    IF p >= 1 AND p <= n THEN lvAt& = c(p) ELSE lvAt& = 0
END FUNCTION

' a consonant
FUNCTION lvThC& (x AS LONG)
    lvThC& = (x >= &HE01 AND x <= &HE2E AND x <> &HE24 AND x <> &HE26)
END FUNCTION

' a vowel written before the consonant
FUNCTION lvThLV& (x AS LONG)
    lvThLV& = (x >= &HE40 AND x <= &HE44)
END FUNCTION

' a vowel above or below the consonant (and the short mark)
FUNCTION lvThMark& (x AS LONG)
    lvThMark& = (x = &HE31 OR (x >= &HE34 AND x <= &HE39) OR x = &HE47 OR x = &HE4D)
END FUNCTION

' a vowel written after the consonant
FUNCTION lvThFol& (x AS LONG)
    lvThFol& = (x = &HE30 OR x = &HE32 OR x = &HE33 OR x = &HE45)
END FUNCTION

' ง ญ น ม ย ร ล ว: what a silent ห before them leads
FUNCTION lvThSonor& (x AS LONG)
    SELECT CASE x
        CASE &HE07, &HE0D, &HE19, &HE21, &HE22, &HE23, &HE25, &HE27: lvThSonor& = -1
    END SELECT
END FUNCTION

' the two consonants can start a syllable together
FUNCTION lvThCluster& (a AS LONG, b AS LONG)
    SELECT CASE b
        CASE &HE23 ' ร
            SELECT CASE a
                CASE &HE01, &HE02, &HE04, &HE1B, &HE1E, &HE15, &HE17, &HE1A, &HE14, &HE1F, &HE08, &HE0B, &HE28, &HE2A: lvThCluster& = -1
            END SELECT
        CASE &HE25 ' ล
            SELECT CASE a
                CASE &HE01, &HE02, &HE04, &HE1B, &HE1E, &HE1C, &HE1A, &HE1F: lvThCluster& = -1
            END SELECT
        CASE &HE27 ' ว
            SELECT CASE a
                CASE &HE01, &HE02, &HE04: lvThCluster& = -1
            END SELECT
    END SELECT
END FUNCTION

' -1 when the consonant at p ends the syllable before it (and does not start
' the next one).
FUNCTION lvThFinalHere& (c() AS LONG, n AS LONG, p AS LONG)
    DIM x AS LONG, nx AS LONG, n2 AS LONG
    x = lvAt(c(), n, p)
    IF NOT lvThC(x) OR x = &HE2D OR x = &HE2B OR x = &HE2E THEN EXIT FUNCTION
    nx = lvAt(c(), n, p + 1): n2 = lvAt(c(), n, p + 2)
    IF nx = 0 THEN lvThFinalHere& = -1: EXIT FUNCTION
    IF lvThMark(nx) OR lvThFol(nx) THEN EXIT FUNCTION
    IF nx = &HE2D AND NOT (lvThMark(n2) OR lvThFol(n2)) THEN EXIT FUNCTION
    IF nx = &HE23 AND n2 = &HE23 THEN EXIT FUNCTION
    lvThFinalHere& = -1
END FUNCTION

' Thai text as characters for reading: tone marks are left out (SingTone reads
' them), a letter under the silent mark is left out, and so is the letter
' before it when it follows a final consonant (จันทร์ -> จัน). An am typed as
' its two halves and an ae typed as two e become the one letter. bp holds
' where each character starts in s.
SUB lvThaiClean (s AS STRING, c() AS LONG, bp() AS LONG, n AS LONG)
    DIM p AS LONG, x AS LONG
    n = 0: p = 1
    DO WHILE p <= LEN(s)
        x = lvCp(s, p)
        IF x = &HE4C THEN
            ' the silent mark: drop the letter (and a vowel sign on it)
            IF n > 0 THEN
                IF lvThMark(c(n)) AND n > 1 THEN n = n - 1
                n = n - 1
                IF n >= 2 THEN
                    IF lvThC(c(n)) AND lvThC(c(n - 1)) AND NOT (c(n) = &HE23 AND c(n - 1) = &HE23) THEN n = n - 1
                END IF
            END IF
        ELSEIF (x >= &HE01 AND x <= &HE47) OR x = &HE4D THEN
            IF x = &HE32 AND lvAt(c(), n, n) = &HE4D THEN
                c(n) = &HE33
            ELSEIF x = &HE40 AND lvAt(c(), n, n) = &HE40 THEN
                c(n) = &HE41
            ELSEIF x <> &HE2F AND x <> &HE3A AND x <> &HE3F THEN
                n = n + 1: c(n) = x: bp(n) = p
            END IF
        END IF
        ' (tone marks U+0E48..U+0E4B and other characters are left out)
        p = p + lvgCpLen
    LOOP
END SUB

' Reads the Thai syllable of c(1..n) that starts at p0: its phonemes go to
' ph; gives the position after it. A short vowel without a final consonant
' gets a glottal stop when it is the last syllable.
FUNCTION lvThaiSyl& (c() AS LONG, n AS LONG, p0 AS LONG, ph AS STRING)
    DIM p AS LONG, lv AS LONG, ini AS LONG, x AS LONG, nx AS LONG, take AS LONG
    DIM onset AS STRING, nuc AS STRING, fin AS STRING, canFin AS LONG, mustFin AS LONG, openShort AS LONG
    p = p0: ph = ""
    IF lvThLV(lvAt(c(), n, p)) THEN lv = c(p): p = p + 1
    x = lvAt(c(), n, p)
    ' ฤ and ฦ are syllables by themselves
    IF x = &HE24 OR x = &HE26 THEN
        IF x = &HE24 THEN onset = "r" ELSE onset = "l"
        p = p + 1
        IF lvAt(c(), n, p) = &HE45 THEN p = p + 1: ph = onset + " M:" ELSE ph = onset + " M"
        lvThaiSyl& = p: EXIT FUNCTION
    END IF
    IF NOT lvThC(x) THEN
        ' a vowel sign without a consonant: sing the vowel alone
        SELECT CASE lv
            CASE &HE40: ph = "e:"
            CASE &HE41: ph = "E:"
            CASE &HE42: ph = "o:"
            CASE &HE43, &HE44: ph = "a y"
            CASE ELSE
                SELECT CASE x
                    CASE &HE32: ph = "a:"
                    CASE &HE30, &HE31: ph = "a"
                    CASE &HE33: ph = "a m"
                    CASE &HE34: ph = "i"
                    CASE &HE35: ph = "i:"
                    CASE &HE38: ph = "u"
                    CASE &HE39: ph = "u:"
                END SELECT
                p = p + 1
        END SELECT
        IF p = p0 THEN p = p + 1
        lvThaiSyl& = p: EXIT FUNCTION
    END IF
    ini = x: p = p + 1
    x = lvAt(c(), n, p)
    ' ห before ง ญ น ม ย ร ล ว, and อ before ย, are not sounded
    IF ini = &HE2B AND lvThSonor(x) AND (p < n OR lv <> 0) THEN
        ini = x: p = p + 1
    ELSEIF ini = &HE2D AND x = &HE22 AND (lvThMark(lvAt(c(), n, p + 1)) OR lvThFol(lvAt(c(), n, p + 1))) THEN
        ini = x: p = p + 1
    END IF
    onset = lvgThIni(ini - &HE00)
    IF onset = "-" THEN onset = ""
    ' two consonants together: กร กล กว ปร พล ...
    x = lvAt(c(), n, p): nx = lvAt(c(), n, p + 1)
    IF lvThCluster(ini, x) THEN
        take = 0
        IF lvThMark(nx) OR lvThFol(nx) OR nx = &HE2D THEN take = -1
        IF lv <> 0 AND (lvThC(nx) OR nx = 0) THEN take = -1
        IF x = &HE23 AND nx = &HE23 THEN take = 0
        IF lv = 0 AND lvThC(nx) AND lvAt(c(), n, p + 2) = 0 THEN take = -1 ' กรม ปลง
        IF x = &HE27 AND lvThC(nx) AND lv = 0 THEN take = 0
        ' กล้วย ตรวจ: ว is the vowel ua (not in จรวด = จ + รวด)
        IF x <> &HE27 AND nx = &HE27 AND lv = 0 AND ini <> &HE08 AND lvThFinalHere(c(), n, p + 2) THEN take = -1
        IF take THEN
            p = p + 1
            IF x = &HE23 AND ini = &HE17 THEN
                onset = "s" ' ทร sounds as ซ
            ELSEIF x = &HE23 AND (ini = &HE08 OR ini = &HE0B OR ini = &HE28 OR ini = &HE2A) THEN
                ' จร ซร ศร สร: the ร is silent
            ELSE
                onset = onset + " " + lvgThIni(x - &HE00)
            END IF
        END IF
    ELSEIF x = &HE24 THEN
        ' กฤ ทฤ พฤ: ฤ is r with the vowel of อึ
        onset = onset + " r": p = p + 1
        lv = -1: nuc = "M"
    END IF
    canFin = -1
    x = lvAt(c(), n, p): nx = lvAt(c(), n, p + 1)
    SELECT CASE lv
        CASE -1
            ' (the vowel came with ฤ)
        CASE 0
            SELECT CASE x
                CASE &HE30: nuc = "a": p = p + 1: canFin = 0: openShort = -1
                CASE &HE31
                    p = p + 1
                    IF nx = &HE27 THEN
                        nuc = "u a": p = p + 1
                        IF lvAt(c(), n, p) = &HE30 THEN p = p + 1: canFin = 0
                    ELSE
                        nuc = "a": mustFin = -1
                    END IF
                CASE &HE32: nuc = "a:": p = p + 1
                CASE &HE45: nuc = "a:": p = p + 1
                CASE &HE33: nuc = "a m": p = p + 1: canFin = 0
                CASE &HE34: nuc = "i": p = p + 1
                CASE &HE35: nuc = "i:": p = p + 1
                CASE &HE36: nuc = "M": p = p + 1
                CASE &HE37
                    nuc = "M:": p = p + 1
                    IF lvAt(c(), n, p) = &HE2D THEN p = p + 1: canFin = 0
                CASE &HE38: nuc = "u": p = p + 1
                CASE &HE39: nuc = "u:": p = p + 1
                CASE &HE47: nuc = "O": p = p + 1: canFin = 0: openShort = -1
                CASE &HE2D
                    IF lvThMark(nx) OR lvThFol(nx) THEN
                        nuc = "a": canFin = 0
                    ELSE
                        nuc = "O:": p = p + 1
                    END IF
                CASE ELSE
                    IF x = &HE23 AND nx = &HE23 THEN
                        ' รร: a and n, or a and the consonant after it
                        p = p + 2: nuc = "a"
                        IF NOT lvThFinalHere(c(), n, p) THEN fin = "n": canFin = 0
                    ELSEIF x = &HE27 AND lvThFinalHere(c(), n, p + 1) AND NOT (nx = &HE23 AND lvAt(c(), n, p + 2) = &HE23) THEN
                        nuc = "u a": p = p + 1 ' ควร สวน: ว is the vowel ua
                    ELSEIF lvThFinalHere(c(), n, p) AND NOT (x = &HE27 AND nx = &HE23 AND lvAt(c(), n, p + 2) = &HE23) THEN
                        IF lvThC(nx) AND lvThFinalHere(c(), n, p + 1) AND (p + 2 > n OR lvThLV(lvAt(c(), n, p + 2))) THEN
                            nuc = "a": canFin = 0: openShort = -1 ' three consonants at the end: ขนม = ข + นม
                        ELSE
                            nuc = "o" ' a closed syllable with no vowel sign: คน นก
                        END IF
                    ELSE
                        nuc = "a": canFin = 0: openShort = -1 ' ส in สวัส
                    END IF
            END SELECT
        CASE &HE40 ' เ
            IF x = &HE35 AND nx = &HE22 THEN
                nuc = "i a": p = p + 2
                IF lvAt(c(), n, p) = &HE30 THEN p = p + 1: canFin = 0
            ELSEIF x = &HE37 AND nx = &HE2D THEN
                nuc = "M a": p = p + 2
                IF lvAt(c(), n, p) = &HE30 THEN p = p + 1: canFin = 0
            ELSEIF x = &HE34 THEN
                nuc = "7:": p = p + 1
            ELSEIF x = &HE47 THEN
                nuc = "e": p = p + 1
            ELSEIF x = &HE32 THEN
                IF nx = &HE30 THEN
                    nuc = "O": p = p + 2: canFin = 0: openShort = -1
                ELSE
                    nuc = "a w": p = p + 1: canFin = 0
                END IF
            ELSEIF x = &HE2D THEN
                nuc = "7:": p = p + 1
                IF lvAt(c(), n, p) = &HE30 THEN nuc = "7": p = p + 1: canFin = 0: openShort = -1
            ELSEIF x = &HE30 THEN
                nuc = "e": p = p + 1: canFin = 0: openShort = -1
            ELSEIF x = &HE22 AND NOT (lvThMark(nx) OR lvThFol(nx)) THEN
                nuc = "7: y": p = p + 1: canFin = 0
            ELSE
                nuc = "e:"
            END IF
        CASE &HE41 ' แ
            IF x = &HE30 THEN
                nuc = "E": p = p + 1: canFin = 0: openShort = -1
            ELSEIF x = &HE47 THEN
                nuc = "E": p = p + 1
            ELSE
                nuc = "E:"
            END IF
        CASE &HE42 ' โ
            IF x = &HE30 THEN nuc = "o": p = p + 1: canFin = 0: openShort = -1 ELSE nuc = "o:"
        CASE &HE43, &HE44 ' ใ ไ
            nuc = "a y": canFin = 0
            IF x = &HE22 AND NOT (lvThMark(nx) OR lvThFol(nx)) THEN p = p + 1 ' ไทย
    END SELECT
    IF canFin THEN
        x = lvAt(c(), n, p)
        IF lvThC(x) AND (mustFin OR lvThFinalHere(c(), n, p)) THEN
            fin = lvgThFin(x - &HE00): p = p + 1
            IF fin = "-" THEN fin = ""
            IF mustFin AND fin = "" THEN fin = "n"
            ' ทธ at the end of the word is one t (พุทธ, but not in พุทธศาสนา)
            IF x = &HE17 AND p = n AND lvAt(c(), n, p) = &HE18 THEN p = p + 1
        END IF
    END IF
    IF fin = "" AND openShort AND p > n THEN fin = "?"
    ph = LTRIM$(onset + " " + nuc)
    IF fin <> "" THEN ph = ph + " " + fin
    lvThaiSyl& = p
END FUNCTION

' Thai text split into syllables, parted by spaces; ๆ repeats the syllable before.
FUNCTION lvThaiSplit$ (s AS STRING)
    DIM n AS LONG, p AS LONG, q AS LONG, r AS STRING, ph AS STRING, last AS STRING, a AS LONG, b AS LONG
    REDIM c(1 TO LEN(s) + 1) AS LONG, bp(1 TO LEN(s) + 1) AS LONG
    lvThaiClean s, c(), bp(), n
    p = 1
    DO WHILE p <= n
        IF c(p) = &HE46 THEN
            IF last <> "" THEN r = r + " " + last
            p = p + 1
        ELSE
            q = lvThaiSyl(c(), n, p, ph)
            a = bp(p)
            IF q > n THEN b = LEN(s) + 1 ELSE b = bp(q)
            last = MID$(s, a, b - a)
            ' a repeat mark inside the piece is not part of the syllable
            IF INSTR(last, lvU8$(&HE46)) THEN last = LEFT$(last, INSTR(last, lvU8$(&HE46)) - 1)
            r = r + " " + last
            p = q
        END IF
    LOOP
    lvThaiSplit$ = LTRIM$(r)
END FUNCTION

' The phonemes of Thai text sung on one note.
FUNCTION lvThaiPh$ (s AS STRING)
    DIM n AS LONG, p AS LONG, ph AS STRING, r AS STRING
    REDIM c(1 TO LEN(s) + 1) AS LONG, bp(1 TO LEN(s) + 1) AS LONG
    lvThaiClean s, c(), bp(), n
    p = 1
    DO WHILE p <= n
        IF c(p) = &HE46 THEN
            p = p + 1
        ELSE
            p = lvThaiSyl(c(), n, p, ph)
            IF ph <> "" THEN r = r + " " + ph
        END IF
    LOOP
    lvThaiPh$ = LTRIM$(r)
END FUNCTION

'-------------------------------------------------------------------------------
' Japanese
'-------------------------------------------------------------------------------

' -1 for the small kana that join the kana before them.
FUNCTION lvKanaSmall& (c AS LONG)
    DIM h AS LONG
    h = c
    IF h >= &H30A1 AND h <= &H30F6 THEN h = h - &H60
    SELECT CASE h
        CASE &H3041, &H3043, &H3045, &H3047, &H3049, &H3083, &H3085, &H3087, &H308E, &H3063: lvKanaSmall& = -1
    END SELECT
END FUNCTION

' Kana split into morae, parted by spaces.
FUNCTION lvKanaSplit$ (s AS STRING)
    DIM p AS LONG, c AS LONG, r AS STRING, cur AS STRING, ch AS STRING
    p = 1
    DO WHILE p <= LEN(s)
        c = lvCp(s, p): ch = MID$(s, p, lvgCpLen)
        IF lvKanaSmall(c) AND cur <> "" THEN
            cur = cur + ch
        ELSEIF (c >= &H3041 AND c <= &H3096) OR (c >= &H30A1 AND c <= &H30FA) OR c = &H30FC THEN
            IF cur <> "" THEN r = r + " " + cur
            cur = ch
        END IF
        p = p + lvgCpLen
    LOOP
    IF cur <> "" THEN r = r + " " + cur
    lvKanaSplit$ = LTRIM$(r)
END FUNCTION

' Kana as romaji (Hepburn): small kana join the kana before, っ doubles the
' consonant after it, ー repeats the vowel before it.
FUNCTION lvKanaRomaji$ (s AS STRING)
    DIM p AS LONG, c AS LONG, h AS LONG, m AS STRING, r AS STRING, sm AS STRING, stem AS STRING
    DIM tsu AS LONG, v AS STRING, k AS LONG
    p = 1
    DO WHILE p <= LEN(s)
        c = lvCp(s, p): k = lvgCpLen
        h = c
        IF h >= &H30A1 AND h <= &H30F6 THEN h = h - &H60
        IF h >= &H3041 AND h <= &H3096 THEN
            m = lvgKana(h - &H3040)
            IF h = &H3063 THEN
                tsu = -1: m = ""
            ELSEIF LEFT$(m, 1) = "x" AND r <> "" AND RIGHT$(r, 1) <> "'" THEN
                ' a small kana changes the mora before it
                sm = MID$(m, 2)
                IF LEFT$(sm, 1) = "y" AND RIGHT$(r, 1) = "i" THEN
                    stem = LEFT$(r, LEN(r) - 1)
                    IF RIGHT$(stem, 2) = "sh" OR RIGHT$(stem, 2) = "ch" OR RIGHT$(stem, 1) = "j" THEN
                        r = stem + MID$(sm, 2)
                    ELSE
                        r = stem + sm
                    END IF
                ELSEIF LEN(sm) = 1 THEN
                    v = RIGHT$(r, 1)
                    IF INSTR("aiueo", v) THEN
                        stem = LEFT$(r, LEN(r) - 1)
                        IF stem = "" THEN
                            IF v = "u" THEN stem = "w"
                            IF v = "i" THEN stem = "y"
                        ELSEIF INSTR("aiueo'", RIGHT$(stem, 1)) > 0 THEN
                            IF v = "u" THEN stem = stem + "w"
                            IF v = "i" THEN stem = stem + "y"
                        END IF
                        r = stem + sm
                    ELSE
                        r = r + sm
                    END IF
                ELSE
                    r = r + sm
                END IF
                m = ""
            ELSE
                IF LEFT$(m, 1) = "x" THEN m = MID$(m, 2)
                IF tsu THEN
                    IF LEFT$(m, 2) = "ch" THEN
                        m = "t" + m
                    ELSEIF INSTR("aiueon", LEFT$(m, 1)) = 0 THEN
                        m = LEFT$(m, 1) + m
                    END IF
                    tsu = 0
                END IF
                IF m = "n" THEN
                    ' ん before a vowel or y is written n'
                    r = r + "n"
                    IF p + k <= LEN(s) THEN
                        h = lvCp(s, p + k)
                        IF h >= &H30A1 AND h <= &H30F6 THEN h = h - &H60
                        IF h >= &H3041 AND h <= &H3096 THEN
                            v = lvgKana(h - &H3040)
                            IF INSTR("aiueoy", LEFT$(v, 1)) THEN r = r + "'"
                        END IF
                    END IF
                    m = ""
                END IF
                r = r + m
            END IF
        ELSEIF c = &H30FC THEN
            ' a long vowel: the vowel before it again
            FOR h = LEN(r) TO 1 STEP -1
                IF INSTR("aiueo", MID$(r, h, 1)) THEN r = r + MID$(r, h, 1): EXIT FOR
            NEXT
        ELSEIF c < 128 THEN
            r = r + CHR$(c)
        END IF
        p = p + k
    LOOP
    IF tsu THEN r = r + "Q"
    lvKanaRomaji$ = r
END FUNCTION

' The sound of a romaji onset as phonemes ("" when unknown).
FUNCTION lvOnsetPh$ (o AS STRING)
    SELECT CASE o
        CASE "k", "c", "q": lvOnsetPh$ = "k"
        CASE "g": lvOnsetPh$ = "g"
        CASE "s": lvOnsetPh$ = "s"
        CASE "sh", "sy", "shy": lvOnsetPh$ = "sh"
        CASE "z": lvOnsetPh$ = "z"
        CASE "j", "jy", "zy": lvOnsetPh$ = "dj"
        CASE "t", "th": lvOnsetPh$ = "t"
        CASE "ch", "cy", "ty", "chy": lvOnsetPh$ = "ch"
        CASE "ts": lvOnsetPh$ = "ts"
        CASE "d", "dh": lvOnsetPh$ = "d"
        CASE "n": lvOnsetPh$ = "n"
        CASE "h": lvOnsetPh$ = "h"
        CASE "f": lvOnsetPh$ = "f"
        CASE "b", "v": lvOnsetPh$ = "b"
        CASE "p": lvOnsetPh$ = "p"
        CASE "m": lvOnsetPh$ = "m"
        CASE "y": lvOnsetPh$ = "y"
        CASE "r", "l": lvOnsetPh$ = "r"
        CASE "w": lvOnsetPh$ = "w"
        CASE "ky", "gy", "ny", "hy", "by", "py", "my", "ry", "dy", "fy", "vy", "ly"
            lvOnsetPh$ = lvOnsetPh$(LEFT$(o, 1)) + " y"
        CASE ELSE
            IF LEN(o) > 1 THEN lvOnsetPh$ = lvOnsetPh$(RIGHT$(o, 1))
    END SELECT
END FUNCTION

' Reads romaji into morae: lvgMo* hold the text of each (a doubled consonant
' stays with the mora before) and its phonemes.
SUB lvRomaji (s AS STRING, cnt AS LONG, txt() AS STRING, ph() AS STRING)
    DIM i AS LONG, j AS LONG, L AS LONG, ch AS STRING, nx AS STRING, o AS STRING
    L = LEN(s): cnt = 0: i = 1
    DO WHILE i <= L
        ch = LCASE$(MID$(s, i, 1)): nx = LCASE$(MID$(s, i + 1, 1))
        IF INSTR("aiueo", ch) THEN
            cnt = cnt + 1: txt(cnt) = MID$(s, i, 1): ph(cnt) = ch: i = i + 1
        ELSEIF ch = "n" AND (nx = "" OR nx = "'" OR INSTR("aiueoy", nx) = 0) THEN
            cnt = cnt + 1: txt(cnt) = MID$(s, i, 1): ph(cnt) = "N": i = i + 1
            IF nx = "'" THEN txt(cnt) = txt(cnt) + "'": i = i + 1
        ELSEIF ch = "q" AND nx = "" THEN
            ' a Q at the end: the stop of a small tsu
            IF cnt > 0 THEN txt(cnt) = txt(cnt) + MID$(s, i, 1): ph(cnt) = ph(cnt) + " Q" ELSE cnt = 1: txt(1) = "Q": ph(1) = "Q"
            i = i + 1
        ELSEIF ch >= "a" AND ch <= "z" AND ((ch = nx AND ch <> "n") OR (ch = "t" AND nx = "c")) THEN
            ' a doubled consonant: the mora before ends with a stop
            IF cnt > 0 THEN txt(cnt) = txt(cnt) + MID$(s, i, 1): ph(cnt) = ph(cnt) + " Q" ELSE cnt = 1: txt(1) = MID$(s, i, 1): ph(1) = "Q"
            i = i + 1
        ELSEIF ch >= "a" AND ch <= "z" THEN
            j = i
            DO WHILE j <= L
                IF INSTR("aiueo", LCASE$(MID$(s, j, 1))) THEN EXIT DO
                IF LCASE$(MID$(s, j, 1)) < "a" OR LCASE$(MID$(s, j, 1)) > "z" THEN EXIT DO
                j = j + 1
            LOOP
            o = LCASE$(MID$(s, i, j - i))
            cnt = cnt + 1
            IF j <= L AND INSTR("aiueo", LCASE$(MID$(s, j, 1))) > 0 THEN
                txt(cnt) = MID$(s, i, j - i + 1)
                ph(cnt) = LTRIM$(lvOnsetPh$(o) + " " + LCASE$(MID$(s, j, 1)))
                i = j + 1
            ELSEIF cnt > 1 THEN
                ' a consonant with no vowel after a mora: a small tsu (kit)
                cnt = cnt - 1
                txt(cnt) = txt(cnt) + MID$(s, i, j - i): ph(cnt) = ph(cnt) + " Q"
                i = j
            ELSE
                txt(cnt) = MID$(s, i, j - i)
                ph(cnt) = lvOnsetPh$(o)
                i = j
            END IF
        ELSE
            i = i + 1
        END IF
    LOOP
END SUB

FUNCTION lvRomajiSplit$ (s AS STRING)
    DIM cnt AS LONG, i AS LONG, r AS STRING
    REDIM txt(1 TO LEN(s) + 1) AS STRING, ph(1 TO LEN(s) + 1) AS STRING
    lvRomaji s, cnt, txt(), ph()
    FOR i = 1 TO cnt
        r = r + " " + txt(i)
    NEXT
    lvRomajiSplit$ = LTRIM$(r)
END FUNCTION

' The phonemes of romaji sung on one note: a vowel after the same vowel
' makes it long ("kaa" -> "k a:").
FUNCTION lvRomajiPh$ (s AS STRING)
    DIM cnt AS LONG, i AS LONG, r AS STRING, last AS STRING
    REDIM txt(1 TO LEN(s) + 1) AS STRING, ph(1 TO LEN(s) + 1) AS STRING
    lvRomaji s, cnt, txt(), ph()
    FOR i = 1 TO cnt
        IF LEN(ph(i)) = 1 AND ph(i) = last AND INSTR("aiueo", ph(i)) > 0 AND RIGHT$(r, 1) = last THEN
            r = r + ":"
            last = ""
        ELSE
            r = r + " " + ph(i)
            last = RIGHT$(ph(i), 1)
            IF INSTR("aiueo", last) = 0 THEN last = ""
        END IF
    NEXT
    lvRomajiPh$ = LTRIM$(r)
END FUNCTION

'-------------------------------------------------------------------------------
' The song: notes, tempo, voice
'-------------------------------------------------------------------------------

' Starts an empty song: 120 beats a minute, the female voice, seed 1.
SUB SongNew
    lvInit
    lvSongDefaults
END SUB

' Adds a note and gives its number. start and length are in ticks (480 to a
' quarter note), pitch is a MIDI note number (60 = C4), lyric one syllable.
FUNCTION SongAddNote& (start AS LONG, length AS LONG, pitch AS LONG, lyric AS STRING)
    DIM i AS LONG
    lvInit
    IF lvgN >= UBOUND(lvgNote) THEN REDIM _PRESERVE lvgNote(1 TO UBOUND(lvgNote) * 2) AS lvNoteT
    lvgN = lvgN + 1: i = lvgN
    lvgNote(i).start = start: lvgNote(i).length = length: lvgNote(i).pitch = pitch
    IF lvgNote(i).length < 1 THEN lvgNote(i).length = 1
    lvgNote(i).lyric = lvTrim$(lyric)
    lvgNote(i).vel = lvgDVel: lvgNote(i).vib = lvgDVib: lvgNote(i).rate = lvgDRate
    lvgNote(i).delay = lvgDDelay: lvgNote(i).port = lvgDPort: lvgNote(i).bend = lvgDBend
    SongAddNote& = i
END FUNCTION

' Removes note i; the notes after it move down by one.
SUB SongDeleteNote (i AS LONG)
    DIM k AS LONG
    lvInit
    IF i < 1 OR i > lvgN THEN EXIT SUB
    FOR k = i TO lvgN - 1
        lvgNote(k) = lvgNote(k + 1)
    NEXT
    lvgN = lvgN - 1
END SUB

FUNCTION SongNoteCount&
    lvInit
    SongNoteCount& = lvgN
END FUNCTION

FUNCTION SongNoteStart& (i AS LONG)
    IF i >= 1 AND i <= lvgN THEN SongNoteStart& = lvgNote(i).start
END FUNCTION

FUNCTION SongNoteLength& (i AS LONG)
    IF i >= 1 AND i <= lvgN THEN SongNoteLength& = lvgNote(i).length
END FUNCTION

FUNCTION SongNotePitch& (i AS LONG)
    IF i >= 1 AND i <= lvgN THEN SongNotePitch& = lvgNote(i).pitch
END FUNCTION

FUNCTION SongNoteLyric$ (i AS LONG)
    IF i >= 1 AND i <= lvgN THEN SongNoteLyric$ = lvgNote(i).lyric
END FUNCTION

' Moves note i, changes its length and pitch.
SUB SongSetNote (i AS LONG, start AS LONG, length AS LONG, pitch AS LONG)
    IF i < 1 OR i > lvgN THEN EXIT SUB
    lvgNote(i).start = start: lvgNote(i).pitch = pitch
    IF length < 1 THEN lvgNote(i).length = 1 ELSE lvgNote(i).length = length
END SUB

SUB SongSetLyric (i AS LONG, lyric AS STRING)
    IF i >= 1 AND i <= lvgN THEN lvgNote(i).lyric = lvTrim$(lyric)
END SUB

' A setting of note i: "vel" loudness 0..127 (100), "vib" vibrato depth in
' cents (-1: 20 cents on notes longer than 0.4 s), "rate" vibrato speed in Hz
' (5.5), "delay" part of the note before the vibrato (0.3), "port" glide from
' the note before in ms (60), "bend" cents the note starts away from its pitch (0).
FUNCTION SongNoteParam! (i AS LONG, nm AS STRING)
    IF i < 1 OR i > lvgN THEN EXIT FUNCTION
    SELECT CASE LCASE$(nm)
        CASE "vel": SongNoteParam! = lvgNote(i).vel
        CASE "vib": SongNoteParam! = lvgNote(i).vib
        CASE "rate": SongNoteParam! = lvgNote(i).rate
        CASE "delay": SongNoteParam! = lvgNote(i).delay
        CASE "port": SongNoteParam! = lvgNote(i).port
        CASE "bend": SongNoteParam! = lvgNote(i).bend
    END SELECT
END FUNCTION

SUB SongSetParam (i AS LONG, nm AS STRING, v AS SINGLE)
    IF i < 1 OR i > lvgN THEN EXIT SUB
    SELECT CASE LCASE$(nm)
        CASE "vel": lvgNote(i).vel = lvClamp(v, 0, 127)
        CASE "vib": lvgNote(i).vib = lvClamp(v, -1, 200)
        CASE "rate": lvgNote(i).rate = lvClamp(v, .5, 12)
        CASE "delay": lvgNote(i).delay = lvClamp(v, 0, 1)
        CASE "port": lvgNote(i).port = lvClamp(v, 0, 1000)
        CASE "bend": lvgNote(i).bend = lvClamp(v, -2400, 2400)
    END SELECT
END SUB

FUNCTION lvClamp! (v AS SINGLE, lo AS SINGLE, hi AS SINGLE)
    IF v < lo THEN
        lvClamp! = lo
    ELSEIF v > hi THEN
        lvClamp! = hi
    ELSE
        lvClamp! = v
    END IF
END FUNCTION

' Puts the notes in order of their start (and pitch).
SUB SongSort
    DIM i AS LONG, a AS LONG, b AS LONG, m AS LONG, e AS LONG, k AS LONG, w AS LONG
    lvInit
    FOR i = 2 TO lvgN
        IF lvNoteAfter(i - 1, i) THEN EXIT FOR
    NEXT
    IF i > lvgN THEN EXIT SUB
    ' a merge sort of the note numbers: runs of w, then 2w ... (notes that are
    ' equal keep their order)
    REDIM idx(1 TO lvgN) AS LONG, tmp(1 TO lvgN) AS LONG, old(1 TO lvgN) AS lvNoteT
    FOR i = 1 TO lvgN: idx(i) = i: old(i) = lvgNote(i): NEXT
    w = 1
    DO WHILE w < lvgN
        FOR i = 1 TO lvgN STEP 2 * w
            m = i + w: e = i + 2 * w
            IF m > lvgN + 1 THEN m = lvgN + 1
            IF e > lvgN + 1 THEN e = lvgN + 1
            a = i: b = m
            FOR k = i TO e - 1
                IF a >= m THEN
                    tmp(k) = idx(b): b = b + 1
                ELSEIF b >= e THEN
                    tmp(k) = idx(a): a = a + 1
                ELSEIF lvNoteAfter(idx(a), idx(b)) THEN
                    tmp(k) = idx(b): b = b + 1
                ELSE
                    tmp(k) = idx(a): a = a + 1
                END IF
            NEXT
        NEXT
        FOR i = 1 TO lvgN: idx(i) = tmp(i): NEXT
        w = w * 2
    LOOP
    FOR i = 1 TO lvgN: lvgNote(i) = old(idx(i)): NEXT
END SUB

' -1 when note a belongs behind note b.
FUNCTION lvNoteAfter& (a AS LONG, b AS LONG)
    IF lvgNote(a).start <> lvgNote(b).start THEN
        lvNoteAfter& = (lvgNote(a).start > lvgNote(b).start)
    ELSE
        lvNoteAfter& = (lvgNote(a).pitch > lvgNote(b).pitch)
    END IF
END FUNCTION

' Gives the syllables of text to the notes from note first on, one each.
' Gives how many notes got one.
FUNCTION SongLyrics& (text AS STRING, first AS LONG)
    DIM s AS STRING, k AS LONG, i AS LONG, n AS LONG, p AS LONG
    lvInit
    s = SingSplit$(text)
    i = first: p = 1
    FOR k = 1 TO lvWords(s)
        IF i < 1 OR i > lvgN THEN EXIT FOR
        lvgNote(i).lyric = lvNextWord$(s, p): i = i + 1: n = n + 1
    NEXT
    SongLyrics& = n
END FUNCTION

' The tempo of the whole song in beats (quarter notes) a minute.
SUB SongTempo (bpm AS DOUBLE)
    lvInit
    lvgTmN = 1: lvgTmTick(1) = 0
    lvgTmBpm(1) = bpm
    IF bpm < 10 OR bpm > 1000 THEN lvgTmBpm(1) = 120
END SUB

' A change of tempo from tick on.
SUB SongTempoAt (tick AS LONG, bpm AS DOUBLE)
    DIM i AS LONG
    lvInit
    IF bpm < 10 OR bpm > 1000 THEN EXIT SUB
    FOR i = 1 TO lvgTmN
        IF lvgTmTick(i) = tick THEN lvgTmBpm(i) = bpm: EXIT SUB
    NEXT
    IF lvgTmN >= UBOUND(lvgTmTick) THEN
        REDIM _PRESERVE lvgTmTick(1 TO lvgTmN * 2) AS LONG
        REDIM _PRESERVE lvgTmBpm(1 TO lvgTmN * 2) AS DOUBLE
    END IF
    lvgTmN = lvgTmN + 1
    i = lvgTmN
    DO WHILE i > 1
        IF lvgTmTick(i - 1) < tick THEN EXIT DO
        lvgTmTick(i) = lvgTmTick(i - 1): lvgTmBpm(i) = lvgTmBpm(i - 1): i = i - 1
    LOOP
    lvgTmTick(i) = tick: lvgTmBpm(i) = bpm
END SUB

' The tempo at tick.
FUNCTION SongTempoBpm# (tick AS LONG)
    DIM i AS LONG
    lvInit
    SongTempoBpm# = lvgTmBpm(1)
    FOR i = 1 TO lvgTmN
        IF lvgTmTick(i) <= tick THEN SongTempoBpm# = lvgTmBpm(i)
    NEXT
END FUNCTION

FUNCTION SongTempoCount&
    lvInit
    SongTempoCount& = lvgTmN
END FUNCTION

FUNCTION SongTempoTick& (k AS LONG)
    IF k >= 1 AND k <= lvgTmN THEN SongTempoTick& = lvgTmTick(k)
END FUNCTION

' Seconds from the start of the song to tick.
FUNCTION SongSeconds# (tick AS LONG)
    DIM i AS LONG, s AS DOUBLE, a AS LONG, b AS LONG
    lvInit
    FOR i = 1 TO lvgTmN
        a = lvgTmTick(i)
        IF a >= tick THEN EXIT FOR
        IF i < lvgTmN THEN b = lvgTmTick(i + 1) ELSE b = tick
        IF b > tick THEN b = tick
        s = s + (b - a) * 60# / (lvgTmBpm(i) * lvgTpq)
    NEXT
    IF tick < lvgTmTick(1) THEN s = (tick - lvgTmTick(1)) * 60# / (lvgTmBpm(1) * lvgTpq)
    SongSeconds# = s
END FUNCTION

' The tick at seconds from the start.
FUNCTION SongTick& (seconds AS DOUBLE)
    DIM i AS LONG, s AS DOUBLE, d AS DOUBLE, span AS DOUBLE
    lvInit
    s = seconds
    FOR i = 1 TO lvgTmN
        IF i < lvgTmN THEN
            span = (lvgTmTick(i + 1) - lvgTmTick(i)) * 60# / (lvgTmBpm(i) * lvgTpq)
            IF s < span THEN EXIT FOR
            s = s - span
        ELSE
            EXIT FOR
        END IF
    NEXT
    IF i > lvgTmN THEN i = lvgTmN
    d = s * lvgTmBpm(i) * lvgTpq / 60#
    SongTick& = lvgTmTick(i) + CLNG(d)
END FUNCTION

' Seconds until the end of the last note.
FUNCTION SongLength#
    DIM i AS LONG, e AS LONG
    lvInit
    FOR i = 1 TO lvgN
        IF lvgNote(i).start + lvgNote(i).length > e THEN e = lvgNote(i).start + lvgNote(i).length
    NEXT
    SongLength# = SongSeconds#(e)
END FUNCTION

SUB SongSetTitle (title AS STRING)
    lvInit
    lvgTitle = lvTrim$(title)
END SUB

FUNCTION SongTitle$
    lvInit
    SongTitle$ = lvgTitle
END FUNCTION

' The voice that sings: "female", "male", "child" (made by lyricvox), or the
' folder of a voicebank.
SUB SongSetVoice (voice AS STRING)
    lvInit
    lvgVoice = lvTrim$(voice)
    IF lvgVoice = "" THEN lvgVoice = "female"
END SUB

FUNCTION SongVoice$
    lvInit
    SongVoice$ = lvgVoice
END FUNCTION

' The seed of the small random changes in the voice: the same seed gives the
' same sound, sample for sample.
SUB SongSetSeed (seed AS LONG)
    lvInit
    lvgSeed = seed
END SUB

FUNCTION SongSeed&
    lvInit
    SongSeed& = lvgSeed
END FUNCTION

' Why the last script, load, save, render or voicebank call did not go well (""
' when it did).
FUNCTION SongError$
    SongError$ = lvgErr
END FUNCTION

' "C4" for 60, "F#5" for 78.
FUNCTION SongPitchName$ (pitch AS LONG)
    DIM o AS LONG, k AS LONG
    k = pitch MOD 12: IF k < 0 THEN k = k + 12
    o = (pitch - k) \ 12 - 1
    SongPitchName$ = lvItem$("C C# D D# E F F# G G# A A# B", k + 1) + LTRIM$(STR$(o))
END FUNCTION

' The MIDI number of a note name ("C4" 60, "Bb3" 58, "F#5" 78), -1 when it
' is not one.
FUNCTION SongPitchNumber& (nm AS STRING)
    SongPitchNumber& = lvPitchOf&(nm, 4)
END FUNCTION

' A note name with or without its octave (then octave is used).
FUNCTION lvPitchOf& (nm AS STRING, octave AS LONG)
    DIM s AS STRING, k AS LONG, p AS LONG, o AS LONG
    lvPitchOf& = -1
    s = nm
    IF s = "" THEN EXIT FUNCTION
    k = INSTR("C D EF G A B", LEFT$(s, 1))
    IF k = 0 OR LEFT$(s, 1) = " " THEN EXIT FUNCTION
    k = k - 1: p = 2
    IF MID$(s, p, 1) = "#" THEN
        k = k + 1: p = p + 1
    ELSEIF MID$(s, p, 1) = "b" THEN
        k = k - 1: p = p + 1
    END IF
    IF p > LEN(s) THEN
        o = octave
    ELSE
        IF MID$(s, p, 1) = "-" THEN
            IF p + 1 > LEN(s) THEN EXIT FUNCTION
            IF INSTR("0123456789", MID$(s, p + 1, 1)) = 0 THEN EXIT FUNCTION
            o = -VAL(MID$(s, p + 1))
            IF LEN(s) > p + 1 THEN EXIT FUNCTION
        ELSE
            IF INSTR("0123456789", MID$(s, p, 1)) = 0 OR LEN(s) > p THEN EXIT FUNCTION
            o = VAL(MID$(s, p))
        END IF
    END IF
    lvPitchOf& = (o + 1) * 12 + k
END FUNCTION

' A length in ticks: "4" a quarter, "8." a dotted eighth, "2+8" both, "480t"
' 480 ticks. -1 when it is not one.
FUNCTION lvLenOf& (s AS STRING)
    DIM p AS LONG, part AS STRING, total AS DOUBLE, v AS LONG, d AS LONG, q AS LONG
    lvLenOf& = -1
    IF s = "" OR RIGHT$(s, 1) = "+" THEN EXIT FUNCTION
    p = 1
    DO
        q = INSTR(p, s, "+")
        IF q = 0 THEN q = LEN(s) + 1
        part = MID$(s, p, q - p)
        IF part = "" THEN EXIT FUNCTION
        IF RIGHT$(part, 1) = "t" THEN
            part = LEFT$(part, LEN(part) - 1)
            FOR d = 1 TO LEN(part)
                IF INSTR("0123456789", MID$(part, d, 1)) = 0 THEN EXIT FUNCTION
            NEXT
            IF NOT lvIsLong(part) THEN EXIT FUNCTION
            v = VAL(part)
            IF v < 1 THEN EXIT FUNCTION
        ELSE
            d = 0
            DO WHILE RIGHT$(part, 1) = "."
                d = d + 1: part = LEFT$(part, LEN(part) - 1)
            LOOP
            IF d > 2 THEN EXIT FUNCTION
            SELECT CASE part
                CASE "1", "2", "4", "8", "16", "32", "64"
                    v = (lvgTpq * 4) \ VAL(part)
                    IF d >= 1 THEN v = v + v \ 2
                    IF d >= 2 THEN v = v + (lvgTpq * 4) \ VAL(part) \ 4
                CASE "3", "6", "12", "24"
                    v = (lvgTpq * 4) \ VAL(part) ' triplets: 3 halves, 6 quarters ...
                CASE ELSE
                    EXIT FUNCTION
            END SELECT
        END IF
        total = total + v
        IF total > 2147483647 THEN EXIT FUNCTION
        p = q + 1
    LOOP WHILE p <= LEN(s)
    lvLenOf& = total
END FUNCTION

'-------------------------------------------------------------------------------
' The script: a song in a line of text
'-------------------------------------------------------------------------------

' Adds notes written as text to the song (see the README):
'   t120          tempo (beats a minute) from here on
'   l8  l4.       the length of the notes that follow (1 2 4 8 16 32, . dots)
'   o5  > <  >C   the octave of notes written without one, up, down
'   C4  F#4:8  Bb3:2+8  E:4.   a note (capital letters), with its length
'   r  r:2        a rest
'   |             a bar line (only for the eye)
'   voice=male title=... seed=3 vel=90 vib=30 rate=5 delay=.3 port=80 bend=-100
'   gender=1.1 breath=.1 tone=.5 settings for the notes that follow / the song
'   # ...         a comment to the end of the line (# at the start of a word)
' Any other word is lyrics: its syllables go to the notes in order, the next
' syllable to the next note that has none, wherever the words stand
' ("C4 D4 E4 สวัสดี" and "C4 สวัสดี D4 E4" sing the same).
SUB SongScript (text AS STRING)
    DIM line1 AS STRING, w AS STRING, p AS LONG, q AS LONG, at AS LONG, wp AS LONG
    DIM tick AS LONG, deflen AS LONG, octave AS LONG, n AS LONG, v AS LONG, ln AS LONG
    DIM nm AS STRING, val1 AS STRING, syl AS STRING, j AS LONG, pend AS LONG, sylq AS STRING
    DIM i AS LONG, bad AS STRING, odd AS STRING, pend1 AS LONG, sylp AS LONG
    lvInit
    lvgErr = ""
    ' notes start after the last note of the song
    FOR i = 1 TO lvgN
        IF lvgNote(i).start + lvgNote(i).length > tick THEN tick = lvgNote(i).start + lvgNote(i).length
    NEXT
    deflen = lvgTpq: octave = 4
    ' the notes without a lyric are pendq(pend1 .. pend); the syllables without a
    ' note are what sylq holds from sylp on
    REDIM pendq(1 TO 16) AS LONG
    pend1 = 1: sylp = 1
    at = 1
    DO WHILE at <= LEN(text)
        line1 = lvNextLine$(text, at)
        ' a comment starts with # at the start of a word (F#4 is a note)
        p = 0
        DO
            p = INSTR(p + 1, line1, "#")
            IF p = 0 THEN EXIT DO
            IF p = 1 THEN EXIT DO
            IF ASC(line1, p - 1) <= 32 THEN EXIT DO
        LOOP
        IF p THEN line1 = LEFT$(line1, p - 1)
        FOR p = 1 TO LEN(line1)
            IF ASC(line1, p) < 32 THEN MID$(line1, p, 1) = " "
        NEXT
        wp = 1
        DO
            w = lvNextWord$(line1, wp)
            IF w = "" THEN EXIT DO
            ' > and < before a note: an octave up or down first (>C:8)
            DO WHILE LEN(w) > 1 AND (LEFT$(w, 1) = ">" OR LEFT$(w, 1) = "<")
                IF LEFT$(w, 1) = ">" THEN octave = octave + 1 ELSE octave = octave - 1
                w = MID$(w, 2)
            LOOP
            q = INSTR(w, "=")
            IF w = "|" OR w = "||" THEN
                ' a bar line
            ELSEIF w = ">" THEN
                octave = octave + 1
            ELSEIF w = "<" THEN
                octave = octave - 1
            ELSEIF q > 1 AND LEFT$(w, 1) <> "[" THEN
                nm = LCASE$(LEFT$(w, q - 1)): val1 = MID$(w, q + 1)
                SELECT CASE nm
                    CASE "voice", "v": SongSetVoice val1
                    CASE "title": SongSetTitle lvUnderscores$(val1)
                    CASE "seed"
                        IF lvIsLong(val1) THEN lvgSeed = VAL(val1) ELSE odd = odd + " " + w
                    CASE "tempo"
                        IF lvTempoOk(VAL(val1)) THEN SongTempoAt tick, VAL(val1) ELSE odd = odd + " " + w
                    CASE "vel": lvgDVel = lvClamp(VAL(val1), 0, 127)
                    CASE "vib": lvgDVib = lvClamp(VAL(val1), -1, 200)
                    CASE "rate": lvgDRate = lvClamp(VAL(val1), .5, 12)
                    CASE "delay": lvgDDelay = lvClamp(VAL(val1), 0, 1)
                    CASE "port": lvgDPort = lvClamp(VAL(val1), 0, 1000)
                    CASE "bend": lvgDBend = lvClamp(VAL(val1), -2400, 2400)
                    CASE "gender", "breath", "volume", "tone": VoiceSet nm, VAL(val1)
                    CASE ELSE: bad = bad + " " + w
                END SELECT
            ELSEIF LEFT$(w, 1) = "t" AND LEN(w) > 1 AND INSTR("0123456789", MID$(w, 2, 1)) > 0 AND VAL(MID$(w, 2)) > 0 THEN
                IF lvTempoOk(VAL(MID$(w, 2))) THEN SongTempoAt tick, VAL(MID$(w, 2)) ELSE odd = odd + " " + w
            ELSEIF LEFT$(w, 1) = "l" AND LEN(w) > 1 AND lvLenOf(MID$(w, 2)) > 0 THEN
                deflen = lvLenOf(MID$(w, 2))
            ELSEIF LEFT$(w, 1) = "o" AND LEN(w) = 2 AND INSTR("0123456789", MID$(w, 2, 1)) > 0 THEN
                octave = VAL(MID$(w, 2))
            ELSEIF lvNoteWord(w, octave, deflen, v, ln) THEN
                IF ln > 2147483647 - tick THEN
                    odd = odd + " " + w: ln = 0 ' (past the last tick)
                ELSEIF v >= 0 THEN
                    n = SongAddNote(tick, ln, v, "")
                    syl = lvNextWord$(sylq, sylp)
                    IF syl <> "" THEN
                        lvgNote(n).lyric = syl
                    ELSE
                        pend = pend + 1
                        IF pend > UBOUND(pendq) THEN REDIM _PRESERVE pendq(1 TO pend * 2) AS LONG
                        pendq(pend) = n
                    END IF
                END IF
                tick = tick + ln
            ELSEIF lvLikeNote(w) THEN
                odd = odd + " " + w
            ELSE
                ' lyrics
                syl = SingSplit$(w)
                IF lvUnsung(w, syl) THEN odd = odd + " " + w
                j = 1
                DO WHILE pend1 <= pend
                    val1 = lvNextWord$(syl, j)
                    IF val1 = "" THEN EXIT DO
                    lvgNote(pendq(pend1)).lyric = val1
                    pend1 = pend1 + 1
                LOOP
                syl = LTRIM$(MID$(syl, j))
                IF syl <> "" THEN sylq = sylq + " " + syl
            END IF
        LOOP
    LOOP
    IF bad <> "" THEN lvgErr = "unknown setting:" + bad
    IF odd <> "" THEN
        IF lvgErr <> "" THEN lvgErr = lvgErr + "; "
        lvgErr = lvgErr + "not understood:" + odd
    END IF
    sylq = lvTrim$(MID$(sylq, sylp))
    IF sylq <> "" THEN
        IF lvgErr <> "" THEN lvgErr = lvgErr + "; "
        lvgErr = lvgErr + "lyrics without notes: " + sylq
    END IF
END SUB

' The tempos lyricvox can sing in (beats a minute).
FUNCTION lvTempoOk& (bpm AS DOUBLE)
    lvTempoOk& = (bpm >= 10 AND bpm <= 1000)
END FUNCTION

' -1 for a word that was meant as a note, a length, an octave or a tempo but is
' written wrong (C4:5, H4, r:9, l5, o12), so that it is not sung as a lyric.
FUNCTION lvLikeNote& (w AS STRING)
    DIM c AS STRING, d AS STRING, p AS LONG
    c = LEFT$(w, 1): p = 2
    IF c >= "A" AND c <= "Z" THEN
        DO WHILE MID$(w, p, 1) = "#" OR MID$(w, p, 1) = "b": p = p + 1: LOOP
        IF MID$(w, p, 1) = "-" THEN p = p + 1
    ELSEIF c <> "t" AND c <> "l" AND c <> "o" THEN
        lvLikeNote& = (LEFT$(w, 2) = "r:")
        EXIT FUNCTION
    END IF
    d = MID$(w, p, 1)
    lvLikeNote& = (d >= "0" AND d <= "9") OR (d = ":" AND c <= "Z")
END FUNCTION

' -1 for a word of the lyrics that is lost, or a part of it: a number, kanji.
FUNCTION lvUnsung& (w AS STRING, syl AS STRING)
    DIM i AS LONG
    IF syl = "" AND w >= "0" AND w < ":" THEN lvUnsung& = -1: EXIT FUNCTION
    IF LEFT$(w, 1) = "[" THEN EXIT FUNCTION
    FOR i = 1 TO LEN(w)
        ' the first byte of U+4000 .. U+9FFF in UTF-8
        IF ASC(w, i) >= &HE4 AND ASC(w, i) <= &HE9 THEN lvUnsung& = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' title=Little_star: an underscore stands for a space.
FUNCTION lvUnderscores$ (s AS STRING)
    DIM r AS STRING, i AS LONG
    r = s
    FOR i = 1 TO LEN(r)
        IF MID$(r, i, 1) = "_" THEN MID$(r, i, 1) = " "
    NEXT
    lvUnderscores$ = r
END FUNCTION

' -1 when w is a note or a rest of the script: pitch (-1 for a rest) and length.
FUNCTION lvNoteWord& (w AS STRING, octave AS LONG, deflen AS LONG, pitch AS LONG, length AS LONG)
    DIM nm AS STRING, ln AS STRING, p AS LONG, c AS STRING
    p = INSTR(w, ":")
    IF p THEN nm = LEFT$(w, p - 1): ln = MID$(w, p + 1) ELSE nm = w
    c = LEFT$(nm, 1)
    IF nm = "r" OR nm = "R" THEN
        pitch = -1
    ELSEIF c >= "A" AND c <= "G" THEN
        pitch = lvPitchOf(nm, octave)
        IF pitch < 0 THEN EXIT FUNCTION
    ELSE
        EXIT FUNCTION
    END IF
    IF p THEN
        length = lvLenOf(ln)
        IF length <= 0 THEN EXIT FUNCTION
    ELSE
        length = deflen
    END IF
    lvNoteWord& = -1
END FUNCTION

'-------------------------------------------------------------------------------
' Project files
'-------------------------------------------------------------------------------

' The song as the text of a project file:
'   lyricvox 1
'   title Little star
'   voice female
'   seed 1
'   tempo 0 120
'   note 0 480 C4 ดี vel=90 vib=30
' (a note: start and length in ticks, pitch, lyric ("_" for none, a no-break
' space for a space in it), and the settings that differ from the defaults).
FUNCTION SongText$
    DIM r AS STRING, i AS LONG, k AS LONG, nl AS STRING, ly AS STRING
    lvInit
    nl = CHR$(10)
    r = "lyricvox 1" + nl
    IF lvgTitle <> "" THEN r = r + "title " + lvOneLine$(lvgTitle) + nl
    r = r + "voice " + lvOneLine$(lvgVoice) + nl + "seed " + lvNum$(lvgSeed) + nl
    IF lvgGender <> 1 THEN r = r + "gender " + lvNum$(lvgGender) + nl
    IF lvgBreath <> -1 THEN r = r + "breath " + lvNum$(lvgBreath) + nl
    IF lvgTone <> 1 THEN r = r + "tone " + lvNum$(lvgTone) + nl
    IF lvgVolume <> 100 THEN r = r + "volume " + lvNum$(lvgVolume) + nl
    FOR i = 1 TO lvgTmN
        r = r + "tempo " + lvNum$(lvgTmTick(i)) + " " + lvNum$(lvgTmBpm(i)) + nl
    NEXT
    FOR i = 1 TO lvgN
        ly = lvgNote(i).lyric
        IF ly = "" THEN ly = "_"
        FOR k = LEN(ly) TO 1 STEP -1
            IF ASC(ly, k) <= 32 THEN ly = LEFT$(ly, k - 1) + lvNbsp + MID$(ly, k + 1)
        NEXT
        r = r + "note " + lvNum$(lvgNote(i).start) + " " + lvNum$(lvgNote(i).length) + " " + SongPitchName$(lvgNote(i).pitch) + " " + ly
        IF lvgNote(i).vel <> 100 THEN r = r + " vel=" + lvNum$(lvgNote(i).vel)
        IF lvgNote(i).vib <> -1 THEN r = r + " vib=" + lvNum$(lvgNote(i).vib)
        IF lvgNote(i).rate <> 5.5 THEN r = r + " rate=" + lvNum$(lvgNote(i).rate)
        IF ABS(lvgNote(i).delay - .3) > .0001 THEN r = r + " delay=" + lvNum$(lvgNote(i).delay)
        IF lvgNote(i).port <> 60 THEN r = r + " port=" + lvNum$(lvgNote(i).port)
        IF lvgNote(i).bend <> 0 THEN r = r + " bend=" + lvNum$(lvgNote(i).bend)
        r = r + nl
    NEXT
    SongText$ = r
END FUNCTION

' Text for one line of a project file: line ends, tabs and other control
' characters become spaces.
FUNCTION lvOneLine$ (s AS STRING)
    DIM r AS STRING, i AS LONG
    r = s
    FOR i = 1 TO LEN(r)
        IF ASC(r, i) < 32 THEN MID$(r, i, 1) = " "
    NEXT
    lvOneLine$ = r
END FUNCTION

' Writes the song to a project file (UTF-8 text). SongError says why not.
SUB SongSaveFile (file AS STRING)
    lvInit
    lvgErr = ""
    lvWriteFile file, SongText$
END SUB

' Reads a project file, or a file with a script (see SongScript), into a new
' song. -1 when it went well; SongError says why not.
FUNCTION SongLoad& (file AS STRING)
    DIM t AS STRING
    lvInit
    lvgErr = ""
    IF NOT _FILEEXISTS(file) THEN lvgErr = "no file " + file: EXIT FUNCTION
    t = lvReadText$(file)
    IF lvgErr <> "" THEN EXIT FUNCTION
    SongLoad& = SongFromText&(t)
END FUNCTION

' Makes a new song from the text of a project file or a script.
FUNCTION SongFromText& (t AS STRING)
    DIM s AS STRING, line1 AS STRING, p AS LONG, w AS STRING, n AS LONG, k AS LONG, rest AS STRING
    DIM v AS LONG, a AS STRING, at AS LONG, ok AS LONG, q AS LONG
    lvInit
    lvgErr = ""
    s = t
    IF LEFT$(s, 3) = CHR$(239) + CHR$(187) + CHR$(191) THEN s = MID$(s, 4)
    SongNew
    ' a project file: "lyricvox" is its first word (after comments)
    at = 1
    DO WHILE at <= LEN(s)
        line1 = lvTrim$(lvNextLine$(s, at))
        IF line1 <> "" AND LEFT$(line1, 1) <> "#" THEN EXIT DO
        line1 = ""
    LOOP
    IF lvItem$(LEFT$(line1, 40), 1) <> "lyricvox" THEN
        SongScript s
        SongFromText& = (lvgErr = "")
        EXIT FUNCTION
    END IF
    lvgTmN = 0
    at = 1
    DO WHILE at <= LEN(s)
        line1 = lvTrim$(lvNextLine$(s, at))
        FOR p = 1 TO LEN(line1)
            IF ASC(line1, p) = 9 THEN MID$(line1, p, 1) = " "
        NEXT
        w = lvItem$(line1, 1)
        rest = lvTrim$(MID$(line1, LEN(w) + 1))
        SELECT CASE w
            CASE "", "lyricvox"
            CASE "title": lvgTitle = rest
            CASE "voice": SongSetVoice rest
            CASE "seed"
                IF lvIsLong(rest) THEN lvgSeed = VAL(rest) ELSE lvgErr = "number out of range: " + line1
            CASE "gender", "breath", "volume", "tone": VoiceSet w, VAL(rest)
            CASE "tempo"
                IF NOT lvTempoOk(VAL(lvItem$(rest, 2))) THEN
                    lvgErr = "tempo out of range (10 to 1000): " + line1
                ELSEIF NOT lvIsLong(lvItem$(rest, 1)) THEN
                    lvgErr = "number out of range: " + line1
                ELSEIF lvgTmN = 0 THEN
                    lvgTmN = 1: lvgTmTick(1) = VAL(lvItem$(rest, 1)): lvgTmBpm(1) = VAL(lvItem$(rest, 2))
                ELSE
                    SongTempoAt VAL(lvItem$(rest, 1)), VAL(lvItem$(rest, 2))
                END IF
            CASE "note"
                a = lvItem$(rest, 3)
                v = lvPitchOf(a, 4)
                IF v < 0 THEN v = VAL(a)
                ok = lvIsNum(lvItem$(rest, 1)) AND lvIsNum(lvItem$(rest, 2)) AND (lvIsNum(a) OR (a >= "A" AND a < "H"))
                IF NOT ok THEN lvgErr = "not a note: " + line1: EXIT SELECT
                ok = lvIsLong(lvItem$(rest, 1)) AND lvIsLong(lvItem$(rest, 2)) AND lvIsLong(a)
                IF ok THEN ok = (VAL(lvItem$(rest, 1)) + VAL(lvItem$(rest, 2)) <= 2147483647)
                IF NOT ok THEN lvgErr = "number out of range: " + line1: EXIT SELECT
                a = lvItem$(rest, 4)
                IF a = "_" THEN a = ""
                DO
                    p = INSTR(a, lvNbsp)
                    IF p = 0 THEN EXIT DO
                    a = LEFT$(a, p - 1) + " " + MID$(a, p + 2)
                LOOP
                n = SongAddNote(VAL(lvItem$(rest, 1)), VAL(lvItem$(rest, 2)), v, a)
                lvgNote(n).vel = 100: lvgNote(n).vib = -1: lvgNote(n).rate = 5.5
                lvgNote(n).delay = .3: lvgNote(n).port = 60: lvgNote(n).bend = 0
                q = 1
                FOR k = 1 TO lvWords(rest)
                    a = lvNextWord$(rest, q)
                    IF k > 4 THEN p = INSTR(a, "=") ELSE p = 0
                    IF p THEN SongSetParam n, LEFT$(a, p - 1), VAL(MID$(a, p + 1))
                NEXT
            CASE ELSE
                IF LEFT$(w, 1) <> "#" THEN lvgErr = "unknown line: " + line1
        END SELECT
    LOOP
    IF lvgTmN = 0 THEN lvgTmN = 1: lvgTmBpm(1) = 120
    ' seconds count from tick 0: the first tempo holds from there on (and one
    ' before tick 0 only when no other comes up to it)
    DO WHILE lvgTmN > 1
        IF lvgTmTick(2) > 0 THEN EXIT DO
        FOR k = 2 TO lvgTmN
            lvgTmTick(k - 1) = lvgTmTick(k): lvgTmBpm(k - 1) = lvgTmBpm(k)
        NEXT
        lvgTmN = lvgTmN - 1
    LOOP
    lvgTmTick(1) = 0
    SongSort
    SongFromText& = (lvgErr = "")
END FUNCTION

' U+00A0: a space in a lyric, in a project file.
FUNCTION lvNbsp$
    lvNbsp$ = CHR$(194) + CHR$(160)
END FUNCTION

' -1 for a word that starts like a number.
FUNCTION lvIsNum& (s AS STRING)
    IF s <> "" THEN lvIsNum& = (INSTR("0123456789-+.", LEFT$(s, 1)) > 0)
END FUNCTION

' -1 when the number in s fits in a LONG.
FUNCTION lvIsLong& (s AS STRING)
    lvIsLong& = (VAL(s) >= -2147483648# AND VAL(s) <= 2147483647#)
END FUNCTION

' The whole of a file as a string; "" with SongError when it cannot be read.
FUNCTION lvReadText$ (file AS STRING)
    DIM f AS LONG, b AS STRING, e AS LONG
    f = FREEFILE
    TRY
        OPEN file FOR BINARY ACCESS READ AS #f
        b = SPACE$(LOF(f))
        GET #f, 1, b
        CLOSE #f
        lvReadText$ = b
    CATCH e
        CLOSE #f
        lvgErr = "cannot read " + file
    END TRY
END FUNCTION

' Makes a file that holds b; SongError says when it cannot be written.
SUB lvWriteFile (file AS STRING, b AS STRING)
    DIM f AS LONG, e AS LONG
    f = FREEFILE
    TRY
        OPEN file FOR OUTPUT AS #f
        CLOSE #f
        OPEN file FOR BINARY AS #f
        PUT #f, 1, b
        CLOSE #f
    CATCH e
        CLOSE #f
        lvgErr = "cannot write " + file
    END TRY
END SUB

'-------------------------------------------------------------------------------
' Voices made by lyricvox
'-------------------------------------------------------------------------------

' The voices lyricvox makes without recordings.
FUNCTION VoiceList$
    VoiceList$ = "female male child"
END FUNCTION

' A setting of the voice for the whole song: "gender" scales every formant
' (0.7 deeper .. 1.4 higher, 1 as the voice is), "breath" the breath noise
' (0 .. 1, -1 as the voice is), "volume" 0..100 (the loudest sample of a
' render; 100 is 0.9 of full scale), "tone" how far the tones of Thai syllables
' move the pitch (0 not at all .. 2, 1 as it is).
SUB VoiceSet (nm AS STRING, v AS SINGLE)
    lvInit
    SELECT CASE LCASE$(nm)
        CASE "gender": lvgGender = lvClamp(v, .7, 1.4)
        CASE "breath": lvgBreath = lvClamp(v, -1, 1)
        CASE "volume": lvgVolume = lvClamp(v, 0, 100)
        CASE "tone": lvgTone = lvClamp(v, 0, 2)
    END SELECT
END SUB

FUNCTION VoiceGet! (nm AS STRING)
    lvInit
    SELECT CASE LCASE$(nm)
        CASE "gender": VoiceGet! = lvgGender
        CASE "breath": VoiceGet! = lvgBreath
        CASE "volume": VoiceGet! = lvgVolume
        CASE "tone": VoiceGet! = lvgTone
    END SELECT
END FUNCTION

' The first three formants (Hz) the voice aims at for a vowel ("a", "i:",
' "O" ...), as "F1 F2 F3"; "" for a phoneme that is not a vowel.
FUNCTION VoiceFormants$ (vowel AS STRING, voice AS STRING)
    DIM id AS LONG, nm AS STRING
    lvInit
    nm = vowel
    IF RIGHT$(nm, 1) = ":" THEN nm = LEFT$(nm, LEN(nm) - 1)
    id = lvPhId(nm)
    IF id = 0 THEN EXIT FUNCTION
    IF lvgPhKind(id) <> 1 THEN EXIT FUNCTION
    lvVoiceSetup voice
    VoiceFormants$ = lvNum$(CLNG(lvgPhF1(id) * lvgVS1)) + " " + lvNum$(CLNG(lvgPhF2(id) * lvgVS2)) + " " + lvNum$(CLNG(lvgPhF3(id) * lvgVS3))
END FUNCTION

' Sets the lvgV* settings of a voice made by lyricvox.
SUB lvVoiceSetup (voice AS STRING)
    SELECT CASE LCASE$(voice)
        CASE "male"
            lvgVS1 = 1: lvgVS2 = 1: lvgVS3 = 1: lvgVF4 = 3400: lvgVF5 = 4300
            lvgVOQ = .5: lvgVBr = .025: lvgVJit = .004: lvgVShim = .03: lvgVB1 = 70: lvgVDark = .05
        CASE "child"
            lvgVS1 = 1.28: lvgVS2 = 1.3: lvgVS3 = 1.25: lvgVF4 = 4600: lvgVF5 = 5600
            lvgVOQ = .6: lvgVBr = .05: lvgVJit = .005: lvgVShim = .035: lvgVB1 = 140: lvgVDark = .5
        CASE ELSE
            lvgVS1 = 1.15: lvgVS2 = 1.17: lvgVS3 = 1.13: lvgVF4 = 4100: lvgVF5 = 4900
            lvgVOQ = .62: lvgVBr = .06: lvgVJit = .004: lvgVShim = .03: lvgVB1 = 90: lvgVDark = .5
    END SELECT
    lvgVS1 = lvgVS1 * lvgGender: lvgVS2 = lvgVS2 * lvgGender: lvgVS3 = lvgVS3 * lvgGender
    lvgVF4 = lvgVF4 * lvgGender: lvgVF5 = lvgVF5 * lvgGender
    IF lvgBreath >= 0 THEN lvgVBr = lvgBreath * .3
END SUB

'-------------------------------------------------------------------------------
' Singing: the plan of a song and the voice made by lyricvox
'-------------------------------------------------------------------------------


' Works out when every phoneme of every note is sung and the pitch at every
' moment, without making sound: SingCurve then gives the pitch. SingRender
' does it by itself.
SUB SingPlan
    lvInit
    lvPlan
END SUB

' The pitch sung at seconds from the start of the song, as a MIDI note number
' with fractions (vibrato, glides), after SingPlan or SingRender; 0 before
' the first note.
FUNCTION SingCurve# (seconds AS DOUBLE)
    DIM f AS DOUBLE, k AS LONG, fr AS DOUBLE, hz AS DOUBLE
    IF lvgFrN < 2 THEN EXIT FUNCTION
    f = (seconds + lvgLead) * lvgRate / lvgHop
    IF f < 0 OR f >= lvgFrN - 1 THEN EXIT FUNCTION
    k = INT(f): fr = f - k
    hz = lvgFr(0, k) * (1 - fr) + lvgFr(0, k + 1) * fr
    IF hz > 0 THEN SingCurve# = 69 + 12 * LOG(hz / 440) / LOG(2)
END FUNCTION

' Seconds of silence a render has before tick 0: room for the consonant of a
' first note that starts on the beat (0 when the song starts later).
FUNCTION SingLead#
    SingLead# = lvgLead
END FUNCTION

' The duration of a phoneme before (role 0) or after (role 2) the vowel of a note.
FUNCTION lvPhLen# (id AS LONG, role AS LONG)
    SELECT CASE lvgPhKind(id)
        CASE 1: IF role = 0 THEN lvPhLen# = .07 ELSE lvPhLen# = .12
        CASE 5: IF role = 0 THEN lvPhLen# = lvgPhDur(id) ELSE lvPhLen# = .09
        CASE 6: IF role = 0 THEN lvPhLen# = lvgPhDur(id) ELSE lvPhLen# = .08
        CASE 2: IF role = 0 THEN lvPhLen# = lvgPhDur(id) ELSE lvPhLen# = .06
        CASE 8: IF role = 0 THEN lvPhLen# = lvgPhDur(id) * .5 ELSE lvPhLen# = lvgPhDur(id)
        CASE ELSE: lvPhLen# = lvgPhDur(id)
    END SELECT
END FUNCTION

' The duration of a phoneme after the vowel: on a long note a glide, a nasal or
' the second half of a diphthong takes a good part of it.
FUNCTION lvCodaLen# (id AS LONG, secs AS DOUBLE)
    DIM d AS DOUBLE, x AS DOUBLE
    d = lvPhLen(id, 2)
    x = secs - .25
    IF x > 0 THEN
        SELECT CASE lvgPhKind(id)
            CASE 1: d = d + .3 * x: IF d > .35 THEN d = .35
            CASE 5: d = d + .25 * x: IF d > .28 THEN d = .28
            CASE 6: d = d + .25 * x: IF d > .28 THEN d = .28
        END SELECT
    END IF
    lvCodaLen# = d
END FUNCTION

' The phoneme numbers of a phoneme list; gives the position of the vowel the
' note holds (the first vowel of the last group of vowels).
FUNCTION lvPhList& (ph AS STRING, ids() AS LONG, cnt AS LONG)
    DIM k AS LONG, w AS STRING, main AS LONG, i AS LONG, p AS LONG
    IF lvWords(ph) > UBOUND(ids) THEN REDIM ids(1 TO lvWords(ph)) AS LONG
    cnt = 0: p = 1
    FOR k = 1 TO lvWords(ph)
        w = lvNextWord$(ph, p)
        IF RIGHT$(w, 1) = ":" THEN w = LEFT$(w, LEN(w) - 1)
        i = lvPhId(w)
        IF i THEN cnt = cnt + 1: ids(cnt) = i
    NEXT
    IF cnt = 0 THEN cnt = 1: ids(1) = 1
    FOR k = cnt TO 1 STEP -1
        IF lvgPhKind(ids(k)) = 1 THEN main = k: EXIT FOR
    NEXT
    IF main THEN
        DO WHILE main > 1
            IF lvgPhKind(ids(main - 1)) <> 1 THEN EXIT DO
            main = main - 1
        LOOP
    ELSE
        ' no vowel: hold the last nasal or approximant, or the last sound
        main = cnt
        FOR k = cnt TO 1 STEP -1
            IF lvgPhKind(ids(k)) = 5 OR lvgPhKind(ids(k)) = 6 THEN main = k: EXIT FOR
        NEXT
    END IF
    lvPhList& = main
END FUNCTION

' The vowel (or held sound) of a phoneme list.
FUNCTION lvMainPh$ (ph AS STRING)
    DIM cnt AS LONG, m AS LONG
    REDIM ids(1 TO 64) AS LONG
    m = lvPhList(ph, ids(), cnt)
    lvMainPh$ = lvgPhName(ids(m))
END FUNCTION

' Puts the notes in order of time and works out their phonemes, times and
' segments, then the frames of settings (lvgFr) with the pitch.
SUB lvPlan
    DIM i AS LONG, j AS LONG, k AS LONG, m AS LONG, t AS LONG, ph AS STRING, last AS STRING
    DIM cnt AS LONG, main AS LONG, pre AS DOUBLE, cod AS DOUBLE, mx AS DOUBLE, sc AS DOUBLE, sc2 AS DOUBLE
    DIM t0 AS DOUBLE, d AS DOUBLE, e AS LONG
    REDIM ids(1 TO 64) AS LONG
    lvVoiceSetup lvgVoice
    lvgBank = lvBankWanted
    ' the notes in order of their start
    REDIM lvgPIdx(1 TO lvgN + 1) AS LONG
    m = 0
    FOR i = 1 TO lvgN
        IF lvgNote(i).pitch >= 0 AND lvgNote(i).length > 0 THEN
            m = m + 1: j = m
            DO WHILE j > 1
                t = lvgPIdx(j - 1)
                IF lvgNote(t).start <= lvgNote(i).start THEN EXIT DO
                lvgPIdx(j) = t: j = j - 1
            LOOP
            lvgPIdx(j) = i
        END IF
    NEXT
    lvgPN = m
    REDIM lvgPOn(1 TO m + 1) AS DOUBLE, lvgPOff(1 TO m + 1) AS DOUBLE, lvgPEnd(1 TO m + 1) AS DOUBLE
    REDIM lvgPPre(1 TO m + 1) AS DOUBLE, lvgPLeg(1 TO m + 1) AS LONG, lvgPPh(1 TO m + 1) AS STRING
    REDIM lvgPOvl(1 TO m + 1) AS DOUBLE, lvgPEntry(1 TO m + 1) AS LONG, lvgPSkip(1 TO m + 1) AS DOUBLE
    REDIM cods(1 TO m + 1) AS DOUBLE
    FOR k = 1 TO m
        i = lvgPIdx(k)
        lvgPOn(k) = SongSeconds(lvgNote(i).start)
        lvgPOff(k) = SongSeconds(lvgNote(i).start + lvgNote(i).length)
        IF k > 1 THEN
            ' one voice: a note cuts the one before it short
            IF lvgPOff(k - 1) > lvgPOn(k) THEN lvgPOff(k - 1) = lvgPOn(k)
            IF lvgPOn(k) - lvgPOff(k - 1) < .03 THEN lvgPLeg(k) = -1
        END IF
        ph = SingPhonemes$(lvgNote(i).lyric)
        IF ph = "~" THEN
            IF last = "" THEN ph = "a" ELSE ph = lvMainPh$(last)
        END IF
        IF ph = "" THEN ph = "a"
        lvgPPh(k) = ph: last = ph
        main = lvPhList(ph, ids(), cnt)
        pre = 0: cod = 0
        IF lvgBank THEN
            e = lvBankFind(lvgNote(i).lyric, ph)
            lvgPEntry(k) = e
            IF e THEN pre = lvgBkPre(e) / 1000: lvgPOvl(k) = lvgBkOvl(e) / 1000
        ELSE
            FOR j = 1 TO main - 1: pre = pre + lvPhLen(ids(j), 0): NEXT
            FOR j = main + 1 TO cnt: cod = cod + lvCodaLen(ids(j), lvgPOff(k) - lvgPOn(k)): NEXT
        END IF
        ' the consonants before the beat may take part of the note before
        IF lvgPLeg(k) THEN
            mx = .6 * (lvgPOn(k) - lvgPOn(k - 1))
        ELSEIF k > 1 THEN
            mx = .45
            IF lvgPOn(k) - lvgPOff(k - 1) + .5 * (lvgPOff(k - 1) - lvgPOn(k - 1)) < mx THEN mx = lvgPOn(k) - lvgPOff(k - 1) + .5 * (lvgPOff(k - 1) - lvgPOn(k - 1))
        ELSE
            mx = .45
        END IF
        IF pre > mx THEN
            lvgPSkip(k) = pre - mx: pre = mx
        END IF
        lvgPPre(k) = pre: cods(k) = cod
    NEXT
    ' where each note ends: at the first consonant of the next note when they are tied
    lvgLead = 0
    FOR k = 1 TO m
        IF k < m THEN
            IF lvgPLeg(k + 1) THEN lvgPEnd(k) = lvgPOn(k + 1) - lvgPPre(k + 1) ELSE lvgPEnd(k) = lvgPOff(k)
        ELSE
            lvgPEnd(k) = lvgPOff(k)
        END IF
        IF lvgPEnd(k) < lvgPOn(k) + .02 THEN lvgPEnd(k) = lvgPOn(k) + .02
        IF lvgPPre(k) - lvgPOn(k) > lvgLead THEN lvgLead = lvgPPre(k) - lvgPOn(k)
    NEXT
    ' segments
    lvgSgN = 0
    FOR k = 1 TO m
        i = lvgPIdx(k)
        main = lvPhList(lvgPPh(k), ids(), cnt)
        IF lvgBank THEN
            lvAddSeg lvgPOn(k) - lvgPPre(k), lvgPEnd(k), 1, k, 1
        ELSE
            ' onset, scaled down to fit
            pre = 0
            FOR j = 1 TO main - 1: pre = pre + lvPhLen(ids(j), 0): NEXT
            IF pre > 0 THEN sc = lvgPPre(k) / pre ELSE sc = 1
            t0 = lvgPOn(k) - lvgPPre(k)
            FOR j = 1 TO main - 1
                d = lvPhLen(ids(j), 0) * sc
                lvAddSeg t0, t0 + d, ids(j), k, 0
                t0 = t0 + d
            NEXT
            cod = cods(k)
            mx = .55 * (lvgPEnd(k) - lvgPOn(k))
            IF cod > mx THEN sc2 = mx / cod ELSE sc2 = 1
            lvAddSeg lvgPOn(k), lvgPEnd(k) - cod * sc2, ids(main), k, 1
            t0 = lvgPEnd(k) - cod * sc2
            FOR j = main + 1 TO cnt
                d = lvCodaLen(ids(j), lvgPOff(k) - lvgPOn(k)) * sc2
                lvAddSeg t0, t0 + d, ids(j), k, 2
                t0 = t0 + d
            NEXT
        END IF
    NEXT
    ' the vowels around each segment, and where phrases start and end
    j = 0
    FOR k = lvgSgN TO 1 STEP -1
        IF lvgPhKind(lvgSgPh(k)) = 1 THEN j = lvgSgPh(k)
        lvgSgNextV(k) = j
    NEXT
    j = 0
    FOR k = 1 TO lvgSgN
        lvgSgPrevV(k) = j
        IF lvgPhKind(lvgSgPh(k)) = 1 THEN j = lvgSgPh(k)
        IF lvgSgNextV(k) = 0 THEN lvgSgNextV(k) = j
        IF lvgSgPrevV(k) = 0 THEN lvgSgPrevV(k) = lvgSgNextV(k)
        IF lvgSgNextV(k) = 0 THEN lvgSgNextV(k) = 1: lvgSgPrevV(k) = 1
        lvgSgFirst(k) = 0: lvgSgLast(k) = 0
        IF k = 1 THEN
            lvgSgFirst(k) = -1
        ELSEIF lvgSgNote(k - 1) <> lvgSgNote(k) AND lvgPLeg(lvgSgNote(k)) = 0 THEN
            lvgSgFirst(k) = -1
        END IF
        IF k = lvgSgN THEN
            lvgSgLast(k) = -1
        ELSEIF lvgSgNote(k + 1) <> lvgSgNote(k) AND lvgPLeg(lvgSgNote(k + 1)) = 0 THEN
            lvgSgLast(k) = -1
        END IF
    NEXT
    lvTargets
    lvFrames
END SUB

SUB lvAddSeg (t0 AS DOUBLE, t1 AS DOUBLE, ph AS LONG, k AS LONG, role AS LONG)
    DIM n AS LONG
    IF lvgSgN >= UBOUND(lvgSgT0) THEN
        n = UBOUND(lvgSgT0) * 2
        REDIM _PRESERVE lvgSgT0(1 TO n) AS DOUBLE: REDIM _PRESERVE lvgSgT1(1 TO n) AS DOUBLE
        REDIM _PRESERVE lvgSgPh(1 TO n) AS LONG: REDIM _PRESERVE lvgSgNote(1 TO n) AS LONG
        REDIM _PRESERVE lvgSgRole(1 TO n) AS LONG: REDIM _PRESERVE lvgSgNextV(1 TO n) AS LONG
        REDIM _PRESERVE lvgSgPrevV(1 TO n) AS LONG: REDIM _PRESERVE lvgSgFirst(1 TO n) AS LONG
        REDIM _PRESERVE lvgSgLast(1 TO n) AS LONG
    END IF
    lvgSgN = lvgSgN + 1: n = lvgSgN
    lvgSgT0(n) = t0: lvgSgT1(n) = t1: lvgSgPh(n) = ph: lvgSgNote(n) = k: lvgSgRole(n) = role
END SUB

' Where the mouth is for a consonant next to a sound with formants v1 v2 v3 (of
' a man): the lips, teeth ridge, palate or velum each pull F2 and F3 their own
' way, and the ear tells the consonants apart by that movement.
SUB lvLocus (id AS LONG, v1 AS SINGLE, v2 AS SINGLE, v3 AS SINGLE, f1 AS SINGLE, f2 AS SINGLE, f3 AS SINGLE)
    f1 = lvgPhF1(id): f2 = v2: f3 = v3
    SELECT CASE lvgPhPlace(id)
        CASE 1: f2 = .78 * v2 + 80: f3 = .5 * v3 + 950
        CASE 2: f2 = .42 * v2 + 980: f3 = .4 * v3 + 1620
        CASE 3: f2 = .3 * v2 + 1480: f3 = .3 * v3 + 2000
        CASE 4
            f2 = 1.02 * v2 + 170
            IF f2 > 2350 THEN f2 = 2350
            f3 = f2 + 350: IF f3 < 2150 THEN f3 = 2150
    END SELECT
END SUB

' Fills lvgSgF, lvgSgL, lvgSgR: what every segment aims at, and the formants
' where it meets its neighbours. Vowels and glides move there and back over
' lvgSgTl and lvgSgTr seconds; lvgSgOpen is how long before the vowel the
' mouth has already opened (the puff of an aspirated stop).
SUB lvTargets
    DIM s AS LONG, k AS LONG, id AS LONG, kind AS LONG, q AS LONG, n AS LONG, mate AS LONG, d AS DOUBLE
    DIM a1 AS SINGLE, a2 AS SINGLE, a3 AS SINGLE, pk AS LONG
    n = lvgSgN + 1
    REDIM lvgSgF(1 TO 3, 1 TO n) AS SINGLE, lvgSgL(1 TO 3, 1 TO n) AS SINGLE, lvgSgR(1 TO 3, 1 TO n) AS SINGLE
    REDIM lvgSgTl(1 TO n) AS DOUBLE, lvgSgTr(1 TO n) AS DOUBLE, lvgSgOpen(1 TO n) AS DOUBLE
    ' vowels and glides first, then the consonants beside them
    FOR s = 1 TO lvgSgN
        id = lvgSgPh(s)
        IF lvgPhKind(id) = 1 OR lvgPhKind(id) = 6 THEN lvgSgF(1, s) = lvgPhF1(id): lvgSgF(2, s) = lvgPhF2(id): lvgSgF(3, s) = lvgPhF3(id)
    NEXT
    FOR s = 1 TO lvgSgN
        id = lvgSgPh(s): kind = lvgPhKind(id)
        IF kind <> 1 AND kind <> 6 THEN
            ' the nearest open sound of the same note: after an onset, before a final
            mate = 0
            IF lvgSgRole(s) = 2 THEN k = -1 ELSE k = 1
            q = s + k
            DO WHILE q >= 1 AND q <= lvgSgN
                IF lvgSgNote(q) <> lvgSgNote(s) THEN EXIT DO
                IF lvgPhKind(lvgSgPh(q)) = 1 OR lvgPhKind(lvgSgPh(q)) = 6 THEN mate = q: EXIT DO
                q = q + k
            LOOP
            IF mate THEN
                a1 = lvgSgF(1, mate): a2 = lvgSgF(2, mate): a3 = lvgSgF(3, mate)
            ELSE
                a1 = 500: a2 = 1400: a3 = 2500
            END IF
            IF kind <> 7 AND kind <> 8 THEN lvLocus id, a1, a2, a3, a1, a2, a3
            lvgSgF(1, s) = a1: lvgSgF(2, s) = a2: lvgSgF(3, s) = a3
            IF kind = 2 AND lvgPhAsp(id) AND lvgSgRole(s) = 0 THEN
                lvgSgOpen(s) = .07
                IF lvgSgOpen(s) > (lvgSgT1(s) - lvgSgT0(s)) * .55 THEN lvgSgOpen(s) = (lvgSgT1(s) - lvgSgT0(s)) * .55
            END IF
        END IF
    NEXT
    FOR s = 1 TO lvgSgN
        id = lvgSgPh(s): kind = lvgPhKind(id)
        FOR k = 1 TO 3: lvgSgL(k, s) = lvgSgF(k, s): lvgSgR(k, s) = lvgSgF(k, s): NEXT
        lvgSgTl(s) = .05: lvgSgTr(s) = .05
        IF kind = 1 OR kind = 6 THEN
            d = lvgSgT1(s) - lvgSgT0(s)
            IF s > 1 THEN
                IF lvgSgT0(s) - lvgSgT1(s - 1) < .03 THEN
                    pk = lvgPhKind(lvgSgPh(s - 1))
                    IF pk = 1 OR pk = 6 THEN
                        FOR k = 1 TO 3: lvgSgL(k, s) = (lvgSgF(k, s) + lvgSgF(k, s - 1)) / 2: NEXT
                        lvgSgTl(s) = .09
                        ' out of an onset glide the vowel does most of the moving
                        IF lvgSgRole(s - 1) = 0 THEN
                            FOR k = 1 TO 3: lvgSgL(k, s) = lvgSgF(k, s - 1) * .85 + lvgSgF(k, s) * .15: NEXT
                        END IF
                    ELSE
                        FOR k = 1 TO 3: lvgSgL(k, s) = lvgSgF(k, s - 1): NEXT
                        lvgSgTl(s) = .075
                        IF lvgPhPlace(lvgSgPh(s - 1)) = 1 THEN lvgSgTl(s) = .06
                        IF lvgPhPlace(lvgSgPh(s - 1)) = 3 THEN lvgSgTl(s) = .09
                    END IF
                END IF
            END IF
            IF s < lvgSgN THEN
                IF lvgSgT0(s + 1) - lvgSgT1(s) < .03 THEN
                    pk = lvgPhKind(lvgSgPh(s + 1))
                    IF pk = 1 OR pk = 6 THEN
                        FOR k = 1 TO 3: lvgSgR(k, s) = (lvgSgF(k, s) + lvgSgF(k, s + 1)) / 2: NEXT
                        lvgSgTr(s) = .09
                        IF lvgSgRole(s) = 0 THEN
                            FOR k = 1 TO 3: lvgSgR(k, s) = lvgSgF(k, s) * .85 + lvgSgF(k, s + 1) * .15: NEXT
                            lvgSgTr(s) = .03
                        END IF
                    ELSE
                        FOR k = 1 TO 3: lvgSgR(k, s) = lvgSgF(k, s + 1): NEXT
                        lvgSgTr(s) = .09
                    END IF
                END IF
            END IF
            IF lvgSgTl(s) > .5 * d THEN lvgSgTl(s) = .5 * d
            IF lvgSgTr(s) > .5 * d THEN lvgSgTr(s) = .5 * d
        END IF
    NEXT
END SUB

' The frames: settings of the voice every 5 ms, from the segments, smoothed.
'   0 pitch (Hz)  1 voice  2 breath noise  3 hiss  4 hiss centre  5 hiss width
'   6..8 formants F1..F3  9..11 their bandwidths
SUB lvFrames
    DIM f AS LONG, nf AS LONG, t AS DOUBLE, s AS LONG, id AS LONG, kind AS LONG, tau AS DOUBLE, dd AS DOUBLE
    DIM av AS SINGLE, ah AS SINGLE, af AS SINGLE, ff AS SINGLE, fb AS SINGLE, f1 AS SINGLE, f2 AS SINGLE, f3 AS SINGLE
    DIM b1 AS SINGLE, b2 AS SINGLE, b3 AS SINGLE, g AS SINGLE, env AS SINGLE, v AS LONG, k AS LONG, i AS LONG
    DIM clo AS DOUBLE, bu AS DOUBLE, vot AS DOUBLE, tEnd AS DOUBLE, hold1 AS SINGLE, hold2 AS SINGLE, hold3 AS SINGLE
    DIM p AS LONG, pass AS LONG, sum AS DOUBLE, w AS LONG, x AS DOUBLE, y AS DOUBLE
    tEnd = 0
    IF lvgPN > 0 THEN tEnd = lvgPOff(lvgPN)
    FOR s = 1 TO lvgSgN
        IF lvgSgT1(s) > tEnd THEN tEnd = lvgSgT1(s)
    NEXT
    nf = INT((tEnd + lvgLead + .3) * lvgRate / lvgHop) + 2
    lvgFrN = nf
    REDIM lvgFr(0 TO 11, 0 TO nf) AS SINGLE
    s = 1
    hold1 = 750 * lvgVS1: hold2 = 1250 * lvgVS2: hold3 = 2550 * lvgVS3
    FOR f = 0 TO nf
        t = f * lvgHop / lvgRate - lvgLead
        DO WHILE s <= lvgSgN
            IF t < lvgSgT1(s) THEN EXIT DO
            s = s + 1
        LOOP
        av = 0: ah = 0: af = 0: ff = 3000: fb = 1000
        f1 = hold1: f2 = hold2: f3 = hold3: b1 = lvgVB1: b2 = 110: b3 = 160
        IF s <= lvgSgN AND NOT lvgBank THEN
            IF t >= lvgSgT0(s) THEN
                id = lvgSgPh(s): kind = lvgPhKind(id)
                tau = t - lvgSgT0(s): dd = lvgSgT1(s) - lvgSgT0(s)
                IF lvgSgRole(s) = 2 THEN v = lvgSgPrevV(s) ELSE v = lvgSgNextV(s)
                k = lvgSgNote(s): i = lvgPIdx(k)
                g = (lvgNote(i).vel / 100) ^ 1.2
                ' formants: on the way from the sound before, at their aim, on the way to the next
                x = 0: y = 0
                IF s > 1 AND kind = 1 THEN x = lvgSgOpen(s - 1)
                IF tau + x < lvgSgTl(s) + x THEN x = (tau + x) / (lvgSgTl(s) + x): x = (1 - x) * (1 - x) ELSE x = 0
                IF dd - tau < lvgSgTr(s) THEN y = 1 - (dd - tau) / lvgSgTr(s): y = y * y
                IF lvgSgOpen(s) > 0 AND s < lvgSgN THEN
                    ' the puff after an aspirated stop: the mouth opens into the next sound
                    IF dd - tau < lvgSgOpen(s) THEN
                        x = (lvgSgOpen(s) - (dd - tau)) / (lvgSgTl(s + 1) + lvgSgOpen(s)): x = (1 - x) * (1 - x): y = 0
                        f1 = lvgSgF(1, s + 1) + (lvgSgF(1, s) - lvgSgF(1, s + 1)) * x
                        f2 = lvgSgF(2, s + 1) + (lvgSgF(2, s) - lvgSgF(2, s + 1)) * x
                        f3 = lvgSgF(3, s + 1) + (lvgSgF(3, s) - lvgSgF(3, s + 1)) * x
                    ELSE
                        f1 = lvgSgF(1, s): f2 = lvgSgF(2, s): f3 = lvgSgF(3, s)
                    END IF
                ELSE
                    f1 = lvgSgF(1, s) + (lvgSgL(1, s) - lvgSgF(1, s)) * x + (lvgSgR(1, s) - lvgSgF(1, s)) * y
                    f2 = lvgSgF(2, s) + (lvgSgL(2, s) - lvgSgF(2, s)) * x + (lvgSgR(2, s) - lvgSgF(2, s)) * y
                    f3 = lvgSgF(3, s) + (lvgSgL(3, s) - lvgSgF(3, s)) * x + (lvgSgR(3, s) - lvgSgF(3, s)) * y
                END IF
                f1 = f1 * lvgVS1: f2 = f2 * lvgVS2: f3 = f3 * lvgVS3
                env = 1
                IF tau < .02 THEN env = tau / .02
                IF dd - tau < .02 AND (dd - tau) / .02 < env THEN env = (dd - tau) / .02
                SELECT CASE kind
                    CASE 1
                        av = 1
                    CASE 6
                        IF lvgPhName(id) = "r" THEN av = .55 ELSE av = .85
                        b1 = 90: b2 = 140
                    CASE 5
                        av = .65: b1 = 80: b2 = 320: b3 = 400
                        IF lvgSgRole(s) = 2 THEN av = .5
                    CASE 3
                        af = lvgPhAF(id) * env: ff = lvgPhFF(id): fb = lvgPhFB(id)
                        IF lvgPhVoiced(id) THEN av = .45
                    CASE 7
                        ah = 1.9 * env: b1 = 300
                    CASE 2
                        IF lvgSgRole(s) = 2 THEN
                            ' a final stop is not released: the voice just stops
                        ELSE
                            bu = .01
                            IF lvgPhPlace(id) = 1 THEN bu = .007
                            IF lvgPhPlace(id) = 4 THEN bu = .016
                            IF lvgPhAsp(id) THEN
                                vot = lvgSgOpen(s)
                            ELSEIF lvgPhVoiced(id) THEN
                                vot = 0
                            ELSE
                                vot = .012
                            END IF
                            clo = dd - bu - vot
                            IF clo < .01 THEN
                                clo = dd * .4: bu = dd * .2: vot = dd * .4
                                IF lvgPhVoiced(id) THEN bu = dd * .6: vot = 0
                            END IF
                            IF tau < clo THEN
                                IF lvgPhVoiced(id) THEN av = .3: f1 = 200 * lvgVS1: b2 = 400: b3 = 500
                            ELSEIF tau < clo + bu THEN
                                af = lvgPhAF(id): ff = lvgPhFF(id): fb = lvgPhFB(id)
                                IF lvgPhVoiced(id) THEN av = .3
                            ELSE
                                IF lvgPhAsp(id) THEN ah = 2 ELSE ah = .8
                                ah = ah * (1 - .5 * (tau - clo - bu) / (vot + .001)): b1 = 300
                            END IF
                        END IF
                    CASE 4
                        clo = .04
                        IF clo > dd * .4 THEN clo = dd * .4
                        IF tau < clo THEN
                            IF lvgPhVoiced(id) THEN av = .15
                        ELSE
                            env = 1
                            IF dd - tau < .015 THEN env = (dd - tau) / .015
                            af = lvgPhAF(id) * env: ff = lvgPhFF(id): fb = lvgPhFB(id)
                            IF lvgPhVoiced(id) THEN av = .4
                            IF lvgPhAsp(id) AND dd - tau < .04 THEN ah = 1.2: b1 = 300
                        END IF
                END SELECT
                ' a phrase fades in and out
                IF lvgSgFirst(s) AND tau < .03 THEN av = av * tau / .03
                IF lvgSgLast(s) AND (kind = 1 OR kind = 5 OR kind = 6) AND dd - tau < .05 THEN av = av * (dd - tau) / .05
                ' a note swells in and eases off, as a breath does
                IF lvgSgRole(s) > 0 THEN
                    x = t - lvgPOn(k): y = lvgPEnd(k) - lvgPOn(k)
                    IF x >= 0 AND y > 0 THEN
                        av = av * (1 - .3 * x / y)
                        IF x < .09 THEN av = av * (.8 + .2 * x / .09)
                    END IF
                END IF
                av = av * g: ah = ah * g: af = af * g
                hold1 = f1: hold2 = f2: hold3 = f3
            END IF
        END IF
        lvgFr(1, f) = av: lvgFr(2, f) = ah: lvgFr(3, f) = af: lvgFr(4, f) = ff: lvgFr(5, f) = fb
        lvgFr(6, f) = f1: lvgFr(7, f) = f2: lvgFr(8, f) = f3
        lvgFr(9, f) = b1: lvgFr(10, f) = b2: lvgFr(11, f) = b3
    NEXT
    ' smooth the formants and the voice a little (15 ms): no clicks
    REDIM tmp(0 TO nf) AS SINGLE
    FOR p = 6 TO 11
        FOR pass = 1 TO 1
            FOR f = 0 TO nf
                sum = 0: w = 0
                FOR k = f - 1 TO f + 1
                    IF k >= 0 AND k <= nf THEN sum = sum + lvgFr(p, k): w = w + 1
                NEXT
                tmp(f) = sum / w
            NEXT
            FOR f = 0 TO nf: lvgFr(p, f) = tmp(f): NEXT
        NEXT
    NEXT
    FOR p = 1 TO 2
        FOR f = 0 TO nf
            sum = 0: w = 0
            FOR k = f - 1 TO f + 1
                IF k >= 0 AND k <= nf THEN sum = sum + lvgFr(p, k): w = w + 1
            NEXT
            tmp(f) = sum / w
        NEXT
        FOR f = 0 TO nf: lvgFr(p, f) = tmp(f): NEXT
    NEXT
    lvPitchFrames
END SUB

' The pitch of every frame: notes, glides between tied notes, bends, vibrato
' and a slow wander of a few cents.
SUB lvPitchFrames
    DIM f AS LONG, t AS DOUBLE, k AS LONG, i AS LONG, pi AS DOUBLE, p AS DOUBLE, prev AS DOUBLE
    DIM pt AS DOUBLE, x AS DOUBLE, b AS DOUBLE, bt AS DOUBLE, depth AS DOUBLE, st AS DOUBLE, amp AS DOUBLE
    DIM wander AS DOUBLE, wv AS DOUBLE, regEnd AS DOUBLE, f1 AS SINGLE
    DIM tk AS LONG, tIn AS DOUBLE, tOut AS DOUBLE, tNow AS DOUBLE, tLast AS DOUBLE, tFrom AS DOUBLE, tAt AS DOUBLE, tn AS LONG
    pi = 3.141592653589793#
    lvgRnd = lvgSeed: lvgRnd = lvgRnd + 77 ' (the sum may not fit in a LONG)
    k = 1
    FOR f = 0 TO lvgFrN
        t = f * lvgHop / lvgRate - lvgLead
        IF lvgPN = 0 THEN lvgFr(0, f) = 220: GOTO nextFrame
        ' the note whose pitch it is: from its first consonant to the next one's
        DO WHILE k < lvgPN
            regEnd = lvgPOn(k + 1) - lvgPPre(k + 1)
            ' a glide into a tied note starts half its time before the beat
            IF lvgPLeg(k + 1) THEN
                x = lvgNote(lvgPIdx(k + 1)).port / 2000
                IF lvgPOn(k + 1) - x < regEnd THEN regEnd = lvgPOn(k + 1) - x
            END IF
            IF t < regEnd THEN EXIT DO
            k = k + 1
        LOOP
        i = lvgPIdx(k)
        p = lvgNote(i).pitch
        IF k > 1 AND lvgPLeg(k) THEN
            prev = lvgNote(lvgPIdx(k - 1)).pitch
            pt = lvgNote(i).port / 1000
            IF pt < .005 THEN pt = .005
            x = (t - (lvgPOn(k) - pt * .5)) / pt
            IF x < 1 THEN
                IF x < 0 THEN x = 0
                p = prev + (p - prev) * (1 - COS(pi * x)) / 2
            END IF
        END IF
        b = lvgNote(i).bend / 100
        IF b <> 0 THEN
            st = lvgNote(i).port / 1000
            IF st < .05 THEN st = .05
            x = (t - lvgPOn(k)) / st
            IF x < 0 THEN x = 0
            IF x < 1 THEN p = p + b * (1 - (1 - COS(pi * x)) / 2)
        END IF
        ' the tone of a Thai word: a short slide into the note, and out of it
        IF lvgTone > 0 THEN
            IF k <> tk THEN
                tk = k: tIn = 0: tOut = 0
                IF lvgPLeg(k) THEN tn = lvLedTone(lvgNote(i).lyric, lvgNote(lvgPIdx(k - 1)).lyric) ELSE tn = SingTone(lvgNote(i).lyric)
                SELECT CASE tn
                    CASE 1: tIn = .5: tOut = -.6
                    CASE 2: tIn = 1.4: tOut = -1.2
                    CASE 3: tIn = -.6: tOut = .4
                    CASE 4: tIn = -2.2
                END SELECT
                tIn = tIn * lvgTone: tOut = tOut * lvgTone
                bt = .3 * (lvgPOff(k) - lvgPOn(k))
                IF bt > .17 THEN bt = .17
                IF bt < .02 THEN bt = .02
                tFrom = tLast: tAt = t
                x = lvgPOn(k) - lvgNote(i).port / 2000
                IF tAt < x THEN tAt = x
            END IF
            tNow = 0
            x = (t - lvgPOn(k)) / bt
            IF x < 0 THEN x = 0
            IF x < 1 THEN tNow = tIn * (1 + COS(pi * x)) / 2: p = p + tNow
            x = (lvgPEnd(k) - t) / (bt * .7)
            IF x < 0 THEN x = 0
            IF x < 1 THEN x = tOut * (1 + COS(pi * x)) / 2: p = p + x: tNow = tNow + x
            ' between tied notes the slide out of one glides into the slide of the next
            IF lvgPLeg(k) THEN
                pt = lvgNote(i).port / 1000
                IF pt < .05 THEN pt = .05
                x = (t - tAt) / pt
                IF x < 0 THEN x = 0
                IF x < 1 THEN x = (tFrom - tNow) * (1 + COS(pi * x)) / 2: p = p + x: tNow = tNow + x
            END IF
            tLast = tNow
        END IF
        depth = lvgNote(i).vib
        IF depth < 0 THEN
            IF lvgPOff(k) - lvgPOn(k) > .4 THEN depth = 20 ELSE depth = 0
        END IF
        IF depth > 0 THEN
            st = lvgPOn(k) + lvgNote(i).delay * (lvgPEnd(k) - lvgPOn(k))
            IF t > st AND t < lvgPEnd(k) THEN
                amp = depth / 100 * (t - st) / .25
                IF amp > depth / 100 THEN amp = depth / 100
                IF lvgPEnd(k) - t < .08 THEN amp = amp * (lvgPEnd(k) - t) / .08
                p = p + amp * SIN(2 * pi * lvgNote(i).rate * (t - st))
            END IF
        END IF
        ' a slow wander of a few cents
        wv = wv + (lvRand - .5) * .02
        wv = wv * .995
        wander = wander + (wv - wander) * .05
        p = p + wander * .6
        lvgFr(0, f) = 440 * 2 ^ ((p - 69) / 12)
        ' a high note opens the mouth: the first formant stays above the pitch
        f1 = lvgFr(0, f) * 1.1
        IF lvgFr(6, f) < f1 AND f1 < 1300 THEN lvgFr(6, f) = f1
        nextFrame:
    NEXT
    lvLoudness
END SUB

' Evens out the loudness of the voice: a harmonic that falls on a formant
' makes a note much louder than the next. The gain of the formant filters at
' the harmonics of the pitch is worked out for every frame and most of it is
' taken back.
SUB lvLoudness
    DIM f AS LONG, g AS DOUBLE, tot AS DOUBLE, ref AS DOUBLE
    ref = lvFilterGain#(220, 750 * lvgVS1, 1250 * lvgVS2, 2550 * lvgVS3, lvgVB1, 110, 160)
    FOR f = 0 TO lvgFrN
        IF lvgFr(1, f) > 0 THEN
            tot = lvFilterGain#(lvgFr(0, f), lvgFr(6, f), lvgFr(7, f), lvgFr(8, f), lvgFr(9, f), lvgFr(10, f), lvgFr(11, f))
            IF tot > 0 THEN
                g = (ref / tot) ^ .8
                IF g > 3 THEN g = 3
                IF g < .25 THEN g = .25
                lvgFr(1, f) = lvgFr(1, f) * g
            END IF
        END IF
    NEXT
END SUB

' The loudness of a pulse train of pitch f0 through the formant filters.
FUNCTION lvFilterGain# (f0 AS DOUBLE, f1 AS DOUBLE, f2 AS DOUBLE, f3 AS DOUBLE, b1 AS DOUBLE, b2 AS DOUBLE, b3 AS DOUBLE)
    DIM h AS LONG, k AS LONG, w AS DOUBLE, m AS DOUBLE, tot AS DOUBLE, r AS DOUBLE, a AS DOUBLE, b AS DOUBLE, c AS DOUBLE
    DIM re AS DOUBLE, im AS DOUBLE, fq AS DOUBLE, bw AS DOUBLE, c1 AS DOUBLE, c2 AS DOUBLE, s1 AS DOUBLE, s2 AS DOUBLE
    IF f0 < 30 THEN EXIT FUNCTION
    ' the filters are the same for every harmonic
    FOR k = 1 TO 5
        SELECT CASE k
            CASE 1: fq = f1: bw = b1
            CASE 2: fq = f2: bw = b2
            CASE 3: fq = f3: bw = b3
            CASE 4: fq = lvgVF4: bw = 250
            CASE 5: fq = lvgVF5: bw = 300
        END SELECT
        r = EXP(-3.141592653589793# * bw / lvgRate)
        c = -r * r: b = 2 * r * COS(6.283185307179586# * fq / lvgRate): a = 1 - b - c
        lvgGa(k) = a: lvgGb(k) = b: lvgGc(k) = c
    NEXT
    FOR h = 1 TO 200
        IF h * f0 > 5000 THEN EXIT FOR
        w = 6.283185307179586# * h * f0 / lvgRate
        m = 1 / h
        c1 = COS(w): c2 = COS(2 * w): s1 = SIN(w): s2 = SIN(2 * w)
        FOR k = 1 TO 5
            b = lvgGb(k): c = lvgGc(k)
            re = 1 - b * c1 - c * c2: im = b * s1 + c * s2
            m = m * lvgGa(k) / SQR(re * re + im * im)
        NEXT
        tot = tot + m * m
    NEXT
    lvFilterGain# = SQR(tot)
END FUNCTION

' Makes the song into sound and gives the number of samples (44100 a second).
' The sound starts SingLead seconds before tick 0. SingSample gives each one,
' SingSaveWav writes them. When the voicebank of the song cannot be read, the
' built-in voice sings and SongError says why.
FUNCTION SingRender&
    lvInit
    lvgErr = ""
    lvgMissing = ""
    lvPlan
    IF lvgBank THEN lvBankRender ELSE lvSynth
    lvFinish
    SingRender& = lvgOutN
END FUNCTION

' The rendered sample n (0 .. SingRender - 1), -1 .. 1.
FUNCTION SingSample! (n AS LONG)
    IF n >= 0 AND n < lvgOutN THEN SingSample! = lvgOut(n)
END FUNCTION

' How many samples the last render made.
FUNCTION SingSampleCount&
    SingSampleCount& = lvgOutN
END FUNCTION

' The sample where tick lands in the last render.
FUNCTION SingSampleAt& (tick AS LONG)
    SingSampleAt& = CLNG((SongSeconds(tick) + lvgLead) * lvgRate)
END FUNCTION

' The formant voice: a glottal pulse train (Rosenberg) with jitter, shimmer and
' breath, through five formant filters in a row, with hiss for consonants
' through a band filter beside them.
SUB lvSynth
    DIM n AS LONG, ns AS LONG, f AS LONG, fr AS SINGLE, pi2 AS DOUBLE, k AS LONG
    DIM ph AS DOUBLE, f0 AS DOUBLE, f0p AS DOUBLE, ampP AS DOUBLE, flow AS DOUBLE, flowPrev AS DOUBLE
    DIM src AS DOUBLE, tp AS DOUBLE, tn AS DOUBLE, av AS DOUBLE, ah AS DOUBLE, af AS DOUBLE
    DIM nz AS DOUBLE, nz2 AS DOUBLE, asp AS DOUBLE, x AS DOUBLE, y AS DOUBLE, fric AS DOUBLE
    DIM tilt AS DOUBLE, srcT AS DOUBLE, dcx AS DOUBLE, dcy AS DOUBLE, lp AS DOUBLE
    DIM fq(1 TO 24) AS DOUBLE, bw(1 TO 24) AS DOUBLE, ra(1 TO 24) AS DOUBLE, rb(1 TO 24) AS DOUBLE, rc(1 TO 24) AS DOUBLE
    DIM y1(1 TO 24) AS DOUBLE, y2(1 TO 24) AS DOUBLE, r AS DOUBLE
    DIM bb0 AS DOUBLE, ba1 AS DOUBLE, ba2 AS DOUBLE, bx1 AS DOUBLE, bx2 AS DOUBLE, by1 AS DOUBLE, by2 AS DOUBLE
    DIM w0 AS DOUBLE, al AS DOUBLE, a0 AS DOUBLE, q AS DOUBLE, ff AS DOUBLE, fb AS DOUBLE
    DIM nq AS LONG, rn AS _INTEGER64, moving AS LONG, n0 AS LONG, m AS LONG, i AS LONG
    DIM xs(0 TO 15) AS DOUBLE, hs(0 TO 15) AS DOUBLE
    DIM a1 AS DOUBLE, b1 AS DOUBLE, c1 AS DOUBLE, u1 AS DOUBLE, u2 AS DOUBLE
    pi2 = 6.283185307179586#
    ns = lvgFrN * lvgHop
    lvgOutN = ns
    REDIM lvgOut(0 TO ns) AS SINGLE
    lvgRnd = lvgSeed
    tp = lvgVOQ * .65: tn = lvgVOQ * .35
    f0p = 200: ampP = 1
    fq(4) = lvgVF4: bw(4) = 220: fq(5) = lvgVF5: bw(5) = 260
    ' the formants above, up to the top of the sound: without them everything
    ' over the last one dies away and the voice sounds muffled
    nq = 5
    DO
        fb = fq(nq) + (lvgVF5 - lvgVF4) * 1.12
        IF nq = 24 OR fb > lvgRate * .47 THEN EXIT DO
        nq = nq + 1: fq(nq) = fb: bw(nq) = 200 + fb * .08
    LOOP
    ' 16 samples at a time: first what goes into the filters, then one filter after the other
    FOR n0 = 0 TO ns - 1 STEP 16
        n = n0: m = ns - n0 - 1
        IF m > 15 THEN m = 15
        f = n \ lvgHop: fr = (n - f * lvgHop) / lvgHop
        IF f >= lvgFrN THEN f = lvgFrN - 1: fr = 1
        f0 = lvgFr(0, f) * (1 - fr) + lvgFr(0, f + 1) * fr
        av = lvgFr(1, f) * (1 - fr) + lvgFr(1, f + 1) * fr
        ah = lvgFr(2, f) * (1 - fr) + lvgFr(2, f + 1) * fr
        af = lvgFr(3, f) * (1 - fr) + lvgFr(3, f + 1) * fr
        ff = lvgFr(4, f) * (1 - fr) + lvgFr(4, f + 1) * fr
        fb = lvgFr(5, f) * (1 - fr) + lvgFr(5, f + 1) * fr
        FOR k = 1 TO 3
            fq(k) = lvgFr(5 + k, f) * (1 - fr) + lvgFr(5 + k, f + 1) * fr
            bw(k) = lvgFr(8 + k, f) * (1 - fr) + lvgFr(8 + k, f + 1) * fr
        NEXT
        ' only the first three formants move
        IF n = 0 THEN moving = nq ELSE moving = 3
        FOR k = 1 TO moving
            IF fq(k) > lvgRate * .45 THEN fq(k) = lvgRate * .45
            r = EXP(-3.141592653589793# * bw(k) / lvgRate)
            rc(k) = -r * r: rb(k) = 2 * r * COS(pi2 * fq(k) / lvgRate): ra(k) = 1 - rb(k) - rc(k)
        NEXT
        ' the band of the hiss, with a peak gain of 1
        w0 = pi2 * ff / lvgRate: q = ff / fb: IF q < .3 THEN q = .3
        al = SIN(w0) / (2 * q): a0 = 1 + al
        bb0 = al / a0: ba1 = -2 * COS(w0) / a0: ba2 = (1 - al) / a0
        ' a softer voice is darker
        tilt = lvgVDark + .4 * (1 - av)
        IF tilt < lvgVDark THEN tilt = lvgVDark
        IF tilt > .6 THEN tilt = .6
        FOR i = 0 TO m
            ' the glottis: one period after the other, each a little different
            ph = ph + f0p / lvgRate
            IF ph >= 1 THEN
                ph = ph - 1
                f0p = f0 * (1 + lvgVJit * (lvRand + lvRand - 1) * 1.7)
                ampP = 1 + lvgVShim * (lvRand + lvRand - 1) * 1.7
            END IF
            IF ph < tp THEN
                flow = .5 * (1 - COS(3.141592653589793# * ph / tp))
            ELSEIF ph < tp + tn THEN
                flow = COS(1.5707963267948966# * (ph - tp) / tn)
            ELSE
                flow = 0
            END IF
            src = (flow - flowPrev) * lvgRate / f0p * .12
            flowPrev = flow
            srcT = srcT + (1 - tilt) * (src - srcT)
            ' (lvRand, twice for every sample)
            rn = (lvgRnd * 1664525 + 1013904223) AND 4294967295&&
            lvgRnd = (rn * 1664525 + 1013904223) AND 4294967295&&
            nz = rn / 4294967296# * 2 - 1
            nz2 = lvgRnd / 4294967296# * 2 - 1
            lp = lp + .3 * (nz - lp)
            IF flow > .1 THEN asp = lp * (ah + lvgVBr * av) ELSE asp = lp * (ah + lvgVBr * av * .35)
            x = av * ampP * srcT + asp * .5
            xs(i) = x
            fric = bb0 * nz2 - bb0 * bx2 - ba1 * by1 - ba2 * by2
            bx2 = bx1: bx1 = nz2: by2 = by1: by1 = fric
            hs(i) = fric * af * 2
        NEXT
        FOR k = 1 TO nq
            a1 = ra(k): b1 = rb(k): c1 = rc(k): u1 = y1(k): u2 = y2(k)
            FOR i = 0 TO m
                y = a1 * xs(i) + b1 * u1 + c1 * u2
                u2 = u1: u1 = y: xs(i) = y
            NEXT
            y1(k) = u1: y2(k) = u2
        NEXT
        FOR i = 0 TO m
            y = xs(i) + hs(i)
            ' no DC
            dcy = y - dcx + .995 * dcy: dcx = y
            lvgOut(n0 + i) = dcy
        NEXT
    NEXT
END SUB

' Scales the render to the volume of the song.
SUB lvFinish
    DIM n AS LONG, pk AS DOUBLE, g AS DOUBLE
    FOR n = 0 TO lvgOutN - 1
        IF ABS(lvgOut(n)) > pk THEN pk = ABS(lvgOut(n))
    NEXT
    IF pk <= 0 THEN EXIT SUB
    g = .9 * lvgVolume / 100 / pk
    FOR n = 0 TO lvgOutN - 1
        lvgOut(n) = lvgOut(n) * g
    NEXT
END SUB

'-------------------------------------------------------------------------------
' WAV files
'-------------------------------------------------------------------------------

' Writes the last render to a WAV file: 44100 Hz, 16-bit, mono.
SUB SingSaveWav (file AS STRING)
    lvWriteWav file, 0, lvgOutN
END SUB

' Writes the last render from seconds (of the song) on.
SUB SingSaveWavFrom (file AS STRING, seconds AS DOUBLE)
    DIM a AS LONG
    a = CLNG((seconds + lvgLead) * lvgRate)
    IF a < 0 THEN a = 0
    IF a > lvgOutN THEN a = lvgOutN
    lvWriteWav file, a, lvgOutN
END SUB

' Renders the song and writes it to a WAV file. -1 when it went well; SongError
' says why not (the voice could not be read, the file could not be written).
FUNCTION SingToWav& (file AS STRING)
    DIM n AS LONG
    n = SingRender
    lvWriteWav file, 0, lvgOutN
    SingToWav& = (lvgErr = "")
END FUNCTION

' The lyrics of the last render that the voicebank has no sample for (""
' when none): they are sung on their vowel if the bank has it, else not at all.
FUNCTION SingMissing$
    SingMissing$ = LTRIM$(lvgMissing)
END FUNCTION

SUB lvWriteWav (file AS STRING, a AS LONG, b AS LONG)
    DIM f AS LONG, n AS LONG, i AS LONG, v AS LONG, hdr AS STRING, e AS LONG
    n = b - a
    IF n < 0 THEN n = 0
    REDIM dat(0 TO n) AS INTEGER
    FOR i = 0 TO n - 1
        v = CLNG(lvgOut(a + i) * 32767)
        IF v > 32767 THEN v = 32767
        IF v < -32768 THEN v = -32768
        dat(i) = v
    NEXT
    IF n THEN REDIM _PRESERVE dat(0 TO n - 1) AS INTEGER
    hdr = "RIFF" + MKL$(36 + n * 2) + "WAVE" + "fmt " + MKL$(16) + MKI$(1) + MKI$(1)
    hdr = hdr + MKL$(lvgRate) + MKL$(lvgRate * 2) + MKI$(2) + MKI$(16) + "data" + MKL$(n * 2)
    f = FREEFILE
    TRY
        OPEN file FOR OUTPUT AS #f
        CLOSE #f
        OPEN file FOR BINARY AS #f
        PUT #f, 1, hdr
        IF n THEN PUT #f, , dat()
        CLOSE #f
    CATCH e
        CLOSE #f
        lvgErr = "cannot write " + file
    END TRY
END SUB

' Reads a WAV file (PCM 8, 16, 24 or 32-bit, or 32-bit float; any rate; the
' channels mixed) into lvgWav at 44100 Hz. -1 when it went well.
FUNCTION lvReadWav& (file AS STRING)
    DIM b AS STRING, p AS _INTEGER64, sz AS _INTEGER64, id AS STRING, fmt AS LONG, ch AS LONG, rate AS LONG, bits AS LONG
    DIM d0 AS LONG, dn AS LONG, frames AS LONG, bpf AS LONG, i AS LONG, c AS LONG, q AS LONG, v AS DOUBLE, s AS DOUBLE
    DIM n AS LONG, ps AS DOUBLE, k AS LONG, fr AS DOUBLE
    lvgWavN = 0
    IF NOT _FILEEXISTS(file) THEN EXIT FUNCTION
    b = lvReadText$(file)
    IF LEN(b) < 44 OR LEFT$(b, 4) <> "RIFF" OR MID$(b, 9, 4) <> "WAVE" THEN EXIT FUNCTION
    p = 13
    DO WHILE p + 8 <= LEN(b)
        id = MID$(b, p, 4): sz = CVL(MID$(b, p + 4, 4)) AND &HFFFFFFFF&&
        IF id = "fmt " THEN
            IF sz < 16 OR p + 7 + sz > LEN(b) THEN EXIT FUNCTION
            fmt = CVI(MID$(b, p + 8, 2)) AND &HFFFF&
            ch = CVI(MID$(b, p + 10, 2)): rate = CVL(MID$(b, p + 12, 4)): bits = CVI(MID$(b, p + 22, 2))
            IF fmt = &HFFFE& AND sz >= 40 THEN fmt = CVI(MID$(b, p + 32, 2))
        ELSEIF id = "data" THEN
            ' a recorder that was stopped short leaves 0 or a size past the end
            ' (and a wrong size of the whole file): then the sound is all the rest
            IF sz = 0 AND (CVL(MID$(b, 5, 4)) AND &HFFFFFFFF&&) + 8 <> LEN(b) THEN sz = LEN(b)
            d0 = p + 8
            IF p + 7 + sz > LEN(b) THEN sz = LEN(b) - p - 7
            dn = sz
        END IF
        p = p + 8 + sz + (sz AND 1)
    LOOP
    IF d0 = 0 OR ch < 1 OR rate < 1000 THEN EXIT FUNCTION
    IF fmt = 1 AND bits <> 8 AND bits <> 16 AND bits <> 24 AND bits <> 32 THEN EXIT FUNCTION
    IF fmt = 3 AND bits <> 32 THEN EXIT FUNCTION
    IF fmt <> 1 AND fmt <> 3 THEN EXIT FUNCTION
    bpf = ch * (bits \ 8)
    frames = dn \ bpf
    REDIM raw(0 TO frames) AS SINGLE
    FOR i = 0 TO frames - 1
        s = 0
        FOR c = 0 TO ch - 1
            q = d0 + i * bpf + c * (bits \ 8)
            SELECT CASE bits
                CASE 8: v = (ASC(b, q) - 128) / 128
                CASE 16: v = CVI(MID$(b, q, 2)) / 32768
                CASE 24
                    v = ASC(b, q) + 256& * ASC(b, q + 1) + 65536& * ASC(b, q + 2)
                    IF v >= 8388608 THEN v = v - 16777216
                    v = v / 8388608
                CASE 32
                    IF fmt = 3 THEN v = CVS(MID$(b, q, 4)) ELSE v = CVL(MID$(b, q, 4)) / 2147483648#
            END SELECT
            IF NOT (ABS(v) < 1E+15) THEN v = 0 ' not a number, or infinite
            s = s + v
        NEXT
        raw(i) = s / ch
    NEXT
    ' to 44100 Hz
    IF rate = lvgRate THEN
        n = frames
        REDIM lvgWav(0 TO n) AS SINGLE
        FOR i = 0 TO n - 1: lvgWav(i) = raw(i): NEXT
    ELSE
        n = INT(frames * CDBL(lvgRate) / rate)
        REDIM lvgWav(0 TO n) AS SINGLE
        FOR i = 0 TO n - 1
            ps = i * CDBL(rate) / lvgRate
            k = INT(ps): fr = ps - k
            IF k + 1 < frames THEN lvgWav(i) = raw(k) * (1 - fr) + raw(k + 1) * fr ELSE lvgWav(i) = raw(frames - 1)
        NEXT
    END IF
    lvgWavN = n
    lvReadWav& = -1
END FUNCTION

'-------------------------------------------------------------------------------
' Measuring sound
'-------------------------------------------------------------------------------

' The pitch (Hz) of x(a .. a+n-1) by normalised autocorrelation, 60..1200 Hz;
' 0 when it is not voiced. strength gets how periodic it is (0..1).
FUNCTION lvPitchEst# (x() AS SINGLE, a AS LONG, n AS LONG, strength AS DOUBLE)
    DIM L AS LONG, lo AS LONG, hi AS LONG, i AS LONG, w AS LONG, best AS DOUBLE, bl AS LONG
    DIM sxy AS DOUBLE, sxx AS DOUBLE, syy AS DOUBLE, ya AS DOUBLE, yb AS DOUBLE, yc AS DOUBLE, d AS DOUBLE
    strength = 0
    lo = lvgRate \ 1200: hi = lvgRate \ 60
    w = n - hi
    IF w < 256 THEN
        hi = n \ 2: w = n - hi
        IF hi <= lo + 2 THEN EXIT FUNCTION
    END IF
    REDIM r(lo - 1 TO hi + 1) AS DOUBLE
    FOR L = lo - 1 TO hi + 1
        sxy = 0: sxx = 0: syy = 0
        FOR i = a TO a + w - 1
            sxy = sxy + x(i) * x(i + L): sxx = sxx + x(i) * x(i): syy = syy + x(i + L) * x(i + L)
        NEXT
        IF sxx > 0 AND syy > 0 THEN r(L) = sxy / SQR(sxx * syy)
    NEXT
    best = -1
    FOR L = lo TO hi
        IF r(L) > best THEN best = r(L): bl = L
    NEXT
    IF best < .5 THEN strength = best: EXIT FUNCTION
    ' the shortest period that is nearly as good (not an octave below)
    FOR L = lo TO hi
        IF r(L) >= .9 * best AND r(L) >= r(L - 1) AND r(L) >= r(L + 1) THEN bl = L: EXIT FOR
    NEXT
    strength = r(bl)
    ya = r(bl - 1): yb = r(bl): yc = r(bl + 1)
    d = ya - 2 * yb + yc
    IF d <> 0 THEN d = .5 * (ya - yc) / d ELSE d = 0
    IF ABS(d) > 1 THEN d = 0
    lvPitchEst# = lvgRate / (bl + d)
END FUNCTION

' The pitch (Hz) the last render sings between two times of the song
' (seconds); 0 when it is not voiced there.
FUNCTION SingMeasurePitch# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM a AS LONG, b AS LONG, st AS DOUBLE
    a = CLNG((t0 + lvgLead) * lvgRate): b = CLNG((t1 + lvgLead) * lvgRate)
    IF a < 0 THEN a = 0
    IF b > lvgOutN THEN b = lvgOutN
    IF b - a < 600 THEN EXIT FUNCTION
    SingMeasurePitch# = lvPitchEst#(lvgOut(), a, b - a, st)
END FUNCTION

' The loudness (root mean square, 0..1) of the last render between two times
' of the song (seconds).
FUNCTION SingMeasureLevel# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM a AS LONG, b AS LONG, i AS LONG, s AS DOUBLE
    a = CLNG((t0 + lvgLead) * lvgRate): b = CLNG((t1 + lvgLead) * lvgRate)
    IF a < 0 THEN a = 0
    IF b > lvgOutN THEN b = lvgOutN
    IF b <= a THEN EXIT FUNCTION
    FOR i = a TO b - 1: s = s + lvgOut(i) * lvgOut(i): NEXT
    SingMeasureLevel# = SQR(s / (b - a))
END FUNCTION

'-------------------------------------------------------------------------------
' Voicebanks
'-------------------------------------------------------------------------------
' A voicebank is a folder with a WAV file for each syllable and voice.txt:
'
'   # lyricvox voicebank
'   name = My voice
'   # alias = file offset consonant length preutterance overlap  (milliseconds)
'   ka = ka.wav 40 110 0 70 15
'
' offset: where the sound starts in the file; consonant: from there, the part
' that is kept as it is (the consonant and the start of the vowel); length:
' how much of the file is used from the offset (0 = to the end); preutterance:
' from the offset, where the vowel starts (it lands on the beat of the note);
' overlap: from the offset, how long the sound fades in over the note before.

' The folder joined with a file name.
FUNCTION lvJoin$ (folder AS STRING, file AS STRING)
    IF folder = "" THEN lvJoin$ = file: EXIT FUNCTION
    IF RIGHT$(folder, 1) = "/" OR RIGHT$(folder, 1) = "\" THEN lvJoin$ = folder + file ELSE lvJoin$ = folder + "/" + file
END FUNCTION

' -1 when the voice of the song is a voicebank that could be read.
FUNCTION lvBankWanted&
    DIM v AS STRING
    v = LCASE$(lvgVoice)
    IF v = "female" OR v = "male" OR v = "child" THEN EXIT FUNCTION
    IF lvgBkLoaded <> lvgVoice OR lvgBkDir <> lvgVoice THEN
        IF NOT VoiceBankLoad(lvgVoice) THEN EXIT FUNCTION
    END IF
    lvBankWanted& = (lvgBkN > 0)
END FUNCTION

' Reads the voice.txt of a voicebank folder (the WAV files are read when they
' are sung). -1 when it went well; SongError says why not.
FUNCTION VoiceBankLoad& (folder AS STRING)
    DIM t AS STRING, line1 AS STRING, p AS LONG, a AS STRING, rest AS STRING, i AS LONG
    lvInit
    lvgErr = ""
    lvgBkN = 0: lvgBkName = "": lvgBkDir = folder: lvgBkLoaded = folder
    lvgPoolN = 0: lvgMarksN = 0
    IF NOT _FILEEXISTS(lvJoin$(folder, "voice.txt")) THEN lvgErr = "no voice.txt in " + folder: lvgBkLoaded = "": EXIT FUNCTION
    t = lvReadText$(lvJoin$(folder, "voice.txt"))
    IF lvgErr <> "" THEN lvgBkLoaded = "": EXIT FUNCTION
    IF LEFT$(t, 3) = CHR$(239) + CHR$(187) + CHR$(191) THEN t = MID$(t, 4)
    DO WHILE t <> ""
        p = INSTR(t, CHR$(10))
        IF p = 0 THEN line1 = t: t = "" ELSE line1 = LEFT$(t, p - 1): t = MID$(t, p + 1)
        line1 = lvTrim$(line1)
        p = INSTR(line1, "=")
        IF LEFT$(line1, 1) <> "#" AND p > 1 THEN
            a = lvTrim$(LEFT$(line1, p - 1)): rest = lvTrim$(MID$(line1, p + 1))
            FOR i = 1 TO LEN(rest)
                IF ASC(rest, i) = 9 THEN MID$(rest, i, 1) = " "
            NEXT
            IF LCASE$(a) = "name" THEN
                lvgBkName = rest
            ELSEIF lvItem$(rest, 1) <> "" THEN
                lvBankPut a, lvItem$(rest, 1), VAL(lvItem$(rest, 2)), VAL(lvItem$(rest, 3)), VAL(lvItem$(rest, 4)), VAL(lvItem$(rest, 5)), VAL(lvItem$(rest, 6))
            END IF
        END IF
    LOOP
    IF lvgBkN = 0 THEN lvgErr = "no samples in " + lvJoin$(folder, "voice.txt"): lvgBkLoaded = ""
    VoiceBankLoad& = (lvgBkN > 0)
END FUNCTION

' Adds or changes an entry of the loaded voicebank.
SUB lvBankPut (alias1 AS STRING, file AS STRING, offs AS SINGLE, con AS SINGLE, ln AS SINGLE, pre AS SINGLE, ovl AS SINGLE)
    DIM i AS LONG, e AS LONG, n AS LONG
    FOR i = 1 TO lvgBkN
        IF lvgBkAlias(i) = alias1 THEN e = i: EXIT FOR
    NEXT
    IF e = 0 THEN
        IF lvgBkN >= UBOUND(lvgBkAlias) THEN
            n = UBOUND(lvgBkAlias) * 2
            REDIM _PRESERVE lvgBkAlias(1 TO n) AS STRING: REDIM _PRESERVE lvgBkFile(1 TO n) AS STRING
            REDIM _PRESERVE lvgBkOff(1 TO n) AS SINGLE: REDIM _PRESERVE lvgBkCon(1 TO n) AS SINGLE
            REDIM _PRESERVE lvgBkLen(1 TO n) AS SINGLE: REDIM _PRESERVE lvgBkPre(1 TO n) AS SINGLE
            REDIM _PRESERVE lvgBkOvl(1 TO n) AS SINGLE: REDIM _PRESERVE lvgBkAt(1 TO n) AS LONG
            REDIM _PRESERVE lvgBkCount(1 TO n) AS LONG: REDIM _PRESERVE lvgBkF0(1 TO n) AS SINGLE
            REDIM _PRESERVE lvgBkMk(1 TO n) AS LONG: REDIM _PRESERVE lvgBkMkN(1 TO n) AS LONG
        END IF
        lvgBkN = lvgBkN + 1: e = lvgBkN
    END IF
    lvgBkAlias(e) = alias1: lvgBkFile(e) = file
    lvgBkOff(e) = offs: lvgBkCon(e) = con: lvgBkLen(e) = ln: lvgBkPre(e) = pre: lvgBkOvl(e) = ovl
    lvgBkCount(e) = 0: lvgBkF0(e) = 0: lvgBkMkN(e) = 0
END SUB

FUNCTION VoiceBankName$
    VoiceBankName$ = lvgBkName
END FUNCTION

' How many samples the loaded voicebank has, and the alias of each.
FUNCTION VoiceBankCount&
    VoiceBankCount& = lvgBkN
END FUNCTION

FUNCTION VoiceBankAlias$ (i AS LONG)
    IF i >= 1 AND i <= lvgBkN THEN VoiceBankAlias$ = lvgBkAlias(i)
END FUNCTION

' The entry of the loaded voicebank for a lyric: the lyric itself, its alias
' (SingAlias), or the vowel alone. 0 when there is none.
FUNCTION lvBankFind& (lyric AS STRING, ph AS STRING)
    DIM i AS LONG, a AS STRING, b AS STRING, v AS STRING
    a = lvTrim$(lyric): b = SingAlias$(lyric)
    FOR i = 1 TO lvgBkN
        IF lvgBkAlias(i) = a THEN lvBankFind& = i: EXIT FUNCTION
    NEXT
    FOR i = 1 TO lvgBkN
        IF lvgBkAlias(i) = b OR lvgBkAlias(i) = LCASE$(a) THEN lvBankFind& = i: EXIT FUNCTION
    NEXT
    v = lvMainPh$(ph)
    SELECT CASE v
        CASE "E": v = "e"
        CASE "O", "7": v = "o"
        CASE "M": v = "u"
    END SELECT
    FOR i = 1 TO lvgBkN
        IF lvgBkAlias(i) = v THEN lvBankFind& = i: EXIT FUNCTION
    NEXT
END FUNCTION

' The aliases the song's lyrics need, each once, parted by spaces.
FUNCTION VoiceBankNeeded$
    DIM i AS LONG, a AS STRING, r AS STRING
    lvInit
    FOR i = 1 TO lvgN
        a = SingAlias$(lvgNote(i).lyric)
        IF a = "" THEN a = "a"
        IF a <> "~" AND INSTR(" " + r + " ", " " + a + " ") = 0 THEN r = r + " " + a
    NEXT
    VoiceBankNeeded$ = LTRIM$(r)
END FUNCTION

' The aliases still to record: the ones the song needs and the ones in the
' folder's reclist.txt that the voicebank does not have, each once.
FUNCTION VoiceBankMissing$ (folder AS STRING)
    DIM i AS LONG, k AS LONG, a AS STRING, r AS STRING, need AS STRING, ok AS LONG, t AS STRING, p AS LONG
    lvInit
    need = VoiceBankNeeded$
    IF _FILEEXISTS(lvJoin$(folder, "reclist.txt")) THEN
        t = lvReadText$(lvJoin$(folder, "reclist.txt"))
        FOR i = 1 TO LEN(t)
            IF ASC(t, i) < 32 THEN MID$(t, i, 1) = " "
        NEXT
        p = 1
        FOR k = 1 TO lvWords(t)
            a = lvNextWord$(t, p)
            IF INSTR(" " + need + " ", " " + a + " ") = 0 THEN need = need + " " + a
        NEXT
    END IF
    ok = VoiceBankLoad(folder)
    p = 1
    FOR k = 1 TO lvWords(need)
        a = lvNextWord$(need, p)
        IF lvBankFind(a, SingPhonemes$(a)) = 0 THEN
            r = r + " " + a
        ELSE
            FOR i = 1 TO lvgBkN
                IF lvgBkAlias(i) = a THEN EXIT FOR
            NEXT
            IF i > lvgBkN THEN r = r + " " + a ' only a vowel stands in for it
        END IF
    NEXT
    lvgErr = ""
    VoiceBankMissing$ = LTRIM$(r)
END FUNCTION

' Writes reclist.txt into the folder: the aliases to record, one a line.
SUB VoiceBankWriteList (folder AS STRING, aliases AS STRING)
    DIM f AS LONG, k AS LONG, e AS LONG, p AS LONG
    lvInit
    lvgErr = ""
    lvMakeDir folder
    IF lvgErr <> "" THEN EXIT SUB
    f = FREEFILE
    TRY
        OPEN lvJoin$(folder, "reclist.txt") FOR OUTPUT AS #f
        p = 1
        FOR k = 1 TO lvWords(aliases)
            PRINT #f, lvNextWord$(aliases, p)
        NEXT
        CLOSE #f
    CATCH e
        CLOSE #f
        lvgErr = "cannot write " + lvJoin$(folder, "reclist.txt")
    END TRY
END SUB

' Makes the folder when it is not there; SongError says when it cannot.
SUB lvMakeDir (folder AS STRING)
    DIM e AS LONG
    IF _DIREXISTS(folder) THEN EXIT SUB
    TRY
        MKDIR folder
    CATCH e
        lvgErr = "cannot make the folder " + folder
    END TRY
END SUB

' The WAV file of an alias: <alias>.wav with "_" after each capital letter. "kE"
' and "ke" are two sounds, but kE.wav and ke.wav are one file on Windows and macOS.
FUNCTION lvAliasFile$ (alias1 AS STRING)
    DIM r AS STRING, i AS LONG, c AS STRING
    FOR i = 1 TO LEN(alias1)
        c = MID$(alias1, i, 1): r = r + c
        IF c >= "A" AND c <= "Z" THEN r = r + "_"
    NEXT
    lvAliasFile$ = r + ".wav"
END FUNCTION

' -1 when the folder's voice.txt uses the file (in capitals or not) for another
' alias.
FUNCTION lvFileTaken& (folder AS STRING, file AS STRING, alias1 AS STRING)
    DIM t AS STRING, line1 AS STRING, at AS LONG, p AS LONG
    IF NOT _FILEEXISTS(lvJoin$(folder, "voice.txt")) THEN EXIT FUNCTION
    t = lvReadText$(lvJoin$(folder, "voice.txt"))
    at = 1
    DO WHILE at <= LEN(t)
        line1 = lvTrim$(lvNextLine$(t, at))
        FOR p = 1 TO LEN(line1)
            IF ASC(line1, p) = 9 THEN MID$(line1, p, 1) = " "
        NEXT
        p = INSTR(line1, "=")
        IF p > 1 AND LEFT$(line1, 1) <> "#" THEN
            IF LCASE$(lvItem$(MID$(line1, p + 1), 1)) = LCASE$(file) AND lvTrim$(LEFT$(line1, p - 1)) <> alias1 THEN lvFileTaken& = -1: EXIT FUNCTION
        END IF
    LOOP
END FUNCTION

' Puts a WAV file into a voicebank folder as <alias>.wav ("_" after each capital
' letter: kE_.wav; a file that is there as <alias>.wav stays), works out its
' timing from the sound (where it starts, where the vowel starts, where it
' ends) and writes the line of voice.txt. -1 when it went well.
FUNCTION VoiceBankAddSample& (folder AS STRING, alias1 AS STRING, wavFile AS STRING)
    DIM file AS STRING, i AS LONG
    DIM offs AS SINGLE, con AS SINGLE, ln AS SINGLE, pre AS SINGLE, ovl AS SINGLE
    lvInit
    lvgErr = ""
    ' the alias is a file name and the start of a line
    IF alias1 = "" OR LEFT$(alias1, 1) = "#" THEN lvgErr = "not a name for a sample: " + alias1: EXIT FUNCTION
    FOR i = 1 TO LEN(alias1)
        IF ASC(alias1, i) <= 32 OR INSTR("\/:*?<>|=" + CHR$(34), MID$(alias1, i, 1)) > 0 THEN lvgErr = "not a name for a sample: " + alias1: EXIT FUNCTION
    NEXT
    IF NOT lvReadWav(wavFile) THEN
        IF lvgErr = "" THEN lvgErr = "not a WAV file: " + wavFile
        EXIT FUNCTION
    END IF
    lvMakeDir folder
    IF lvgErr <> "" THEN EXIT FUNCTION
    file = alias1 + ".wav"
    IF lvJoin$(folder, file) <> wavFile OR lvFileTaken(folder, file, alias1) THEN
        file = lvAliasFile$(alias1)
        DO WHILE lvFileTaken(folder, file, alias1)
            file = LEFT$(file, LEN(file) - 4) + "_.wav"
        LOOP
        IF lvgErr <> "" THEN EXIT FUNCTION
        IF lvJoin$(folder, file) <> wavFile THEN lvWriteFile lvJoin$(folder, file), lvReadText$(wavFile)
        IF lvgErr <> "" THEN EXIT FUNCTION
    END IF
    lvAnalyze offs, con, ln, pre, ovl
    lvSetBankLine folder, alias1, file + " " + lvNum$(offs) + " " + lvNum$(con) + " " + lvNum$(ln) + " " + lvNum$(pre) + " " + lvNum$(ovl)
    VoiceBankAddSample& = (lvgErr = "")
END FUNCTION

' Works out the line of voice.txt for every alias of reclist.txt that has a
' WAV file (<alias>.wav, with "_" after each capital letter: kE_.wav) in the
' folder but no line yet. Gives how many.
FUNCTION VoiceBankAnalyze& (folder AS STRING)
    DIM t AS STRING, k AS LONG, a AS STRING, n AS LONG, have AS STRING, i AS LONG, w AS STRING, bad AS STRING, p AS LONG
    lvInit
    lvgErr = ""
    IF NOT _FILEEXISTS(lvJoin$(folder, "reclist.txt")) THEN EXIT FUNCTION
    t = lvReadText$(lvJoin$(folder, "reclist.txt"))
    FOR i = 1 TO LEN(t)
        IF ASC(t, i) < 32 THEN MID$(t, i, 1) = " "
    NEXT
    have = ""
    IF _FILEEXISTS(lvJoin$(folder, "voice.txt")) THEN
        IF VoiceBankLoad(folder) THEN
            FOR i = 1 TO lvgBkN: have = have + " " + lvgBkAlias(i) + " ": NEXT
        END IF
    END IF
    p = 1
    FOR k = 1 TO lvWords(t)
        a = lvNextWord$(t, p)
        IF INSTR(have, " " + a + " ") = 0 THEN
            w = lvJoin$(folder, lvAliasFile$(a))
            IF NOT _FILEEXISTS(w) THEN w = lvJoin$(folder, a + ".wav")
            IF w = lvJoin$(folder, a + ".wav") AND lvOtherCase(folder, a, have + " " + t + " ") THEN w = ""
            IF w <> "" THEN
                IF _FILEEXISTS(w) THEN
                    IF VoiceBankAddSample(folder, a, w) THEN n = n + 1 ELSE bad = lvgErr
                END IF
            END IF
        END IF
    NEXT
    lvgErr = bad
    lvgBkLoaded = ""
    VoiceBankAnalyze& = n
END FUNCTION

' -1 when <alias>.wav may be the recording of another alias of list: the disk
' takes kE.wav for ke.wav, and both names are wanted. (The one without capitals
' keeps the plain name.)
FUNCTION lvOtherCase& (folder AS STRING, a AS STRING, list AS STRING)
    DIM p AS LONG, w AS STRING
    IF a = LCASE$(a) THEN EXIT FUNCTION
    p = 1
    DO
        w = lvNextWord$(list, p)
        IF w = "" THEN EXIT FUNCTION
        IF w <> a AND LCASE$(w) = LCASE$(a) THEN EXIT DO
    LOOP
    lvOtherCase& = _FILEEXISTS(lvJoin$(folder, LCASE$(a) + ".wav")) AND _FILEEXISTS(lvJoin$(folder, UCASE$(a) + ".WAV"))
END FUNCTION

' The last part of a path.
FUNCTION lvBaseName$ (path AS STRING)
    DIM i AS LONG, s AS STRING
    s = path
    DO WHILE RIGHT$(s, 1) = "/" OR RIGHT$(s, 1) = "\"
        s = LEFT$(s, LEN(s) - 1)
    LOOP
    FOR i = LEN(s) TO 1 STEP -1
        IF MID$(s, i, 1) = "/" OR MID$(s, i, 1) = "\" THEN EXIT FOR
    NEXT
    lvBaseName$ = MID$(s, i + 1)
END FUNCTION

' Writes or replaces the line of an alias in the folder's voice.txt.
SUB lvSetBankLine (folder AS STRING, alias1 AS STRING, rest AS STRING)
    DIM file AS STRING, t AS STRING, r AS STRING, line1 AS STRING, p AS LONG, done AS LONG
    file = lvJoin$(folder, "voice.txt")
    IF _FILEEXISTS(file) THEN
        t = lvReadText$(file)
        IF lvgErr <> "" THEN EXIT SUB
    ELSE
        t = "# lyricvox voicebank" + CHR$(10) + "name = " + lvBaseName$(folder) + CHR$(10)
        t = t + "# alias = file offset consonant length preutterance overlap   (milliseconds; length 0 = to the end)" + CHR$(10)
    END IF
    DO WHILE t <> ""
        p = INSTR(t, CHR$(10))
        IF p = 0 THEN line1 = t: t = "" ELSE line1 = LEFT$(t, p - 1): t = MID$(t, p + 1)
        IF RIGHT$(line1, 1) = CHR$(13) THEN line1 = LEFT$(line1, LEN(line1) - 1)
        p = INSTR(line1, "=")
        IF p > 1 AND LEFT$(lvTrim$(line1), 1) <> "#" THEN
            IF lvTrim$(LEFT$(line1, p - 1)) = alias1 THEN line1 = alias1 + " = " + rest: done = -1
        END IF
        r = r + line1 + CHR$(10)
    LOOP
    IF NOT done THEN r = r + alias1 + " = " + rest + CHR$(10)
    lvWriteFile file, r
    lvgBkLoaded = ""
END SUB

' The timing of the sound in lvgWav (milliseconds): where it starts, the part
' to keep, how long it is, where the vowel starts, the overlap.
SUB lvAnalyze (offs AS SINGLE, con AS SINGLE, ln AS SINGLE, pre AS SINGLE, ovl AS SINGLE)
    DIM nf AS LONG, j AS LONG, i AS LONG, s AS DOUBLE, mx AS DOUBLE, first AS LONG, last AS LONG
    DIM vs AS LONG, streak AS LONG, st AS DOUBLE, hz AS DOUBLE
    nf = lvgWavN \ lvgHop
    IF nf < 4 THEN offs = 0: con = 0: ln = 0: pre = 0: ovl = 0: EXIT SUB
    REDIM e(0 TO nf) AS DOUBLE
    FOR j = 0 TO nf - 1
        s = 0
        FOR i = j * lvgHop TO j * lvgHop + lvgHop - 1: s = s + lvgWav(i) * lvgWav(i): NEXT
        e(j) = SQR(s / lvgHop)
        IF e(j) > mx THEN mx = e(j)
    NEXT
    first = -1
    FOR j = 0 TO nf - 1
        IF e(j) > .08 * mx THEN
            IF first < 0 THEN first = j
            last = j
        END IF
    NEXT
    IF first < 0 THEN first = 0: last = nf - 1
    ' the vowel starts where the sound is loud and periodic three frames in a row
    vs = -1
    FOR j = first TO last
        IF e(j) > .25 * mx AND j * lvgHop + 1600 < lvgWavN THEN
            hz = lvPitchEst#(lvgWav(), j * lvgHop, 1600, st)
            IF hz > 0 AND st > .7 THEN streak = streak + 1 ELSE streak = 0
            IF streak = 3 THEN vs = j - 2: EXIT FOR
        ELSE
            streak = 0
        END IF
    NEXT
    IF vs < 0 THEN vs = first
    offs = first * 5 - 10
    IF offs < 0 THEN offs = 0
    pre = vs * 5 - offs
    IF pre < 5 THEN pre = 5
    con = pre + 30
    ln = (last + 1) * 5 - offs
    IF con > ln * .7 THEN con = ln * .7
    IF pre > 25 THEN ovl = pre * .4 ELSE ovl = 10
    IF ovl > 40 THEN ovl = 40
END SUB

' Reads the WAV of entry e into the pool, with its pitch and pitch marks.
SUB lvBankEnsure (e AS LONG)
    DIM i AS LONG, n AS LONG, a AS LONG, b AS LONG, p0 AS LONG, m AS LONG, best AS SINGLE, bm AS LONG
    DIM st AS DOUBLE, hz AS DOUBLE, ofs AS LONG, ln AS LONG, j AS LONG, cnt AS LONG
    IF lvgBkCount(e) > 0 THEN EXIT SUB
    IF NOT lvReadWav(lvJoin$(lvgBkDir, lvgBkFile(e))) THEN lvgBkCount(e) = -1: EXIT SUB
    n = lvgWavN
    IF lvgPoolN + n + 10 > UBOUND(lvgPool) THEN REDIM _PRESERVE lvgPool(0 TO (lvgPoolN + n + 10) * 2) AS SINGLE
    lvgBkAt(e) = lvgPoolN
    FOR i = 0 TO n - 1: lvgPool(lvgPoolN + i) = lvgWav(i): NEXT
    lvgPoolN = lvgPoolN + n
    lvgBkCount(e) = n
    ' the numbers of voice.txt are written by hand: keep them inside the file
    lvgBkOff(e) = lvClamp(lvgBkOff(e), 0, n / lvgRate * 1000)
    lvgBkCon(e) = lvClamp(lvgBkCon(e), 0, n / lvgRate * 1000)
    lvgBkLen(e) = lvClamp(lvgBkLen(e), 0, n / lvgRate * 1000)
    ofs = CLNG(lvgBkOff(e) * lvgRate / 1000)
    IF ofs > n THEN ofs = n
    IF lvgBkLen(e) > 0 THEN ln = CLNG(lvgBkLen(e) * lvgRate / 1000) ELSE ln = n - ofs
    IF ofs + ln > n THEN ln = n - ofs
    IF ln < 0 THEN ln = 0
    ' the pitch of the vowel: the middle of the part after the consonant
    a = ofs + CLNG(lvgBkCon(e) * lvgRate / 1000)
    b = ofs + ln
    hz = 0
    IF b - a > 3000 THEN hz = lvPitchEst#(lvgWav(), (a + b) \ 2 - 1500, 3000, st)
    IF hz <= 0 AND b - a > 1200 THEN hz = lvPitchEst#(lvgWav(), a, b - a, st)
    IF hz <= 0 THEN hz = 220
    lvgBkF0(e) = hz
    ' pitch marks: the highest peak of every period
    p0 = CLNG(lvgRate / hz)
    lvgBkMk(e) = lvgMarksN: cnt = 0
    m = ofs: best = -9: bm = ofs
    FOR j = ofs TO ofs + p0
        IF j < n THEN
            IF lvgWav(j) > best THEN best = lvgWav(j): bm = j
        END IF
    NEXT
    m = bm
    DO WHILE m < ofs + ln
        IF lvgMarksN + 2 > UBOUND(lvgMarks) THEN REDIM _PRESERVE lvgMarks(0 TO (lvgMarksN + 2) * 2) AS LONG
        lvgMarks(lvgMarksN) = lvgBkAt(e) + m: lvgMarksN = lvgMarksN + 1: cnt = cnt + 1
        best = -9: bm = m + p0
        FOR j = m + (p0 * 8) \ 10 TO m + (p0 * 12) \ 10
            IF j < n THEN
                IF lvgWav(j) > best THEN best = lvgWav(j): bm = j
            END IF
        NEXT
        m = bm
    LOOP
    lvgBkMkN(e) = cnt
END SUB

' The pitch of a voicebank sample (Hz), once it was sung; 0 before.
FUNCTION VoiceBankPitch# (alias1 AS STRING)
    DIM i AS LONG
    FOR i = 1 TO lvgBkN
        IF lvgBkAlias(i) = alias1 THEN
            lvBankEnsure i
            VoiceBankPitch# = lvgBkF0(i): EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

' Sings the notes with the voicebank: each sample is moved to the pitch of the
' note by pitch-synchronous overlap-add (PSOLA): every period of the sample is
' cut out with a window and put down again at the period of the note. The
' consonant keeps its time; the vowel is stretched to fill the note.
SUB lvBankRender
    DIM ns AS LONG, k AS LONG, e AS LONG, i AS LONG, o0 AS LONG, o1 AS LONG, g AS DOUBLE, p0 AS LONG
    DIM srcStart AS DOUBLE, fixedLen AS DOUBLE, srcEnd AS DOUBLE, vowLen AS DOUBLE, outVow AS DOUBLE, rate AS DOUBLE
    DIM fi AS DOUBLE, fo AS DOUBLE, tau AS DOUBLE, u AS DOUBLE, sp AS DOUBLE, mk AS LONG, mk0 AS LONG, mkN AS LONG
    DIM fpos AS DOUBLE, f AS LONG, fr AS DOUBLE, f0 AS DOUBLE, pt AS DOUBLE, c AS LONG, oc AS LONG, j AS LONG
    DIM w AS DOUBLE, env AS DOUBLE, sc AS DOUBLE, preS AS DOUBLE, endT AS DOUBLE, q AS LONG, ps AS LONG, ln AS DOUBLE
    ns = lvgFrN * lvgHop
    lvgOutN = ns
    REDIM lvgOut(0 TO ns) AS SINGLE
    FOR k = 1 TO lvgPN
        e = lvgPEntry(k)
        i = lvgPIdx(k)
        IF e > 0 THEN
            lvBankEnsure e
            ' only its vowel was found: sung, but listed as missing
            IF lvgBkAlias(e) <> lvTrim$(lvgNote(i).lyric) AND lvgBkAlias(e) <> SingAlias$(lvgNote(i).lyric) AND lvgBkAlias(e) <> LCASE$(lvTrim$(lvgNote(i).lyric)) THEN
                IF SingPhonemes$(lvgNote(i).lyric) <> "~" THEN lvgMissing = lvgMissing + " " + lvgNote(i).lyric
            END IF
        END IF
        IF e = 0 THEN
            lvgMissing = lvgMissing + " " + lvgNote(i).lyric
        ELSEIF lvgBkCount(e) <= 0 OR lvgBkMkN(e) < 2 THEN
            lvgMissing = lvgMissing + " " + lvgNote(i).lyric
        ELSE
            g = (lvgNote(i).vel / 100) ^ 1.2
            p0 = CLNG(lvgRate / lvgBkF0(e))
            o0 = CLNG((lvgPOn(k) - lvgPPre(k) + lvgLead) * lvgRate)
            IF k < lvgPN THEN
                IF lvgPLeg(k + 1) THEN endT = lvgPOn(k + 1) - lvgPPre(k + 1) + lvgPOvl(k + 1) ELSE endT = lvgPOff(k) + .02
            ELSE
                endT = lvgPOff(k) + .02
            END IF
            o1 = CLNG((endT + lvgLead) * lvgRate)
            srcStart = lvgBkAt(e) + (lvgBkOff(e) / 1000 + lvgPSkip(k)) * lvgRate
            fixedLen = (lvgBkCon(e) / 1000 - lvgPSkip(k)) * lvgRate
            IF fixedLen < 0 THEN fixedLen = 0
            IF lvgBkLen(e) > 0 THEN ln = lvgBkLen(e) / 1000 * lvgRate ELSE ln = lvgBkCount(e) - lvgBkOff(e) / 1000 * lvgRate
            srcEnd = lvgBkAt(e) + lvgBkOff(e) / 1000 * lvgRate + ln
            IF srcEnd > lvgBkAt(e) + lvgBkCount(e) THEN srcEnd = lvgBkAt(e) + lvgBkCount(e)
            vowLen = srcEnd - (srcStart + fixedLen) - 2 * p0
            outVow = (o1 - o0) - fixedLen
            rate = 1
            IF outVow > vowLen AND outVow > 0 THEN rate = vowLen / outVow
            IF rate < 0 THEN rate = 0
            IF lvgPLeg(k) THEN fi = lvgPOvl(k) * lvgRate ELSE fi = .005 * lvgRate
            IF fi < 1 THEN fi = 1
            fo = .03 * lvgRate
            IF k < lvgPN THEN
                IF lvgPLeg(k + 1) THEN fo = lvgPOvl(k + 1) * lvgRate
            END IF
            IF fo < 1 THEN fo = 1
            preS = lvgPPre(k) * lvgRate
            mk0 = lvgBkMk(e): mkN = lvgBkMkN(e): mk = mk0
            tau = 0
            DO WHILE tau < o1 - o0
                IF tau < fixedLen THEN u = tau ELSE u = fixedLen + (tau - fixedLen) * rate
                sp = srcStart + u
                DO WHILE mk < mk0 + mkN - 1
                    IF ABS(lvgMarks(mk + 1) - sp) > ABS(lvgMarks(mk) - sp) THEN EXIT DO
                    mk = mk + 1
                LOOP
                IF tau < preS THEN
                    pt = p0 ' the consonant: at its own pitch
                ELSE
                    fpos = (o0 + tau) / lvgHop
                    f = INT(fpos): fr = fpos - f
                    IF f >= lvgFrN THEN f = lvgFrN - 1: fr = 1
                    f0 = lvgFr(0, f) * (1 - fr) + lvgFr(0, f + 1) * fr
                    IF f0 < 30 THEN f0 = 30
                    pt = lvgRate / f0
                END IF
                sc = pt / p0
                IF sc > 1 THEN sc = 1
                c = lvgMarks(mk): oc = o0 + CLNG(tau)
                FOR j = -p0 + 1 TO p0 - 1
                    q = c + j: ps = oc + j
                    IF q >= lvgBkAt(e) AND q < lvgBkAt(e) + lvgBkCount(e) AND ps >= 0 AND ps < ns THEN
                        w = .5 * (1 + COS(3.141592653589793# * j / p0))
                        env = (ps - o0) / fi
                        IF (o1 - ps) / fo < env THEN env = (o1 - ps) / fo
                        IF env > 1 THEN env = 1
                        IF env > 0 THEN lvgOut(ps) = lvgOut(ps) + lvgPool(q) * w * sc * env * g
                    END IF
                NEXT
                tau = tau + pt
            LOOP
        END IF
    NEXT
END SUB
