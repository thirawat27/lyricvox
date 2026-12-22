' lyricvox studio: a piano roll for singing. Draw notes with the mouse, type a
' lyric under each one (Thai, kana or romaji), press Space to hear it.
'
'   qbit install lyricvox
'   qb run examples/studio.bas [song.lvx]
'
' Mouse: click an empty place to add a note (drag to make it longer), drag a
' note to move it, drag its right end to change its length, right-click it to
' delete it, double-click it to type its lyric. Click the bar numbers to put
' the play cursor there. Wheel: up and down; Shift+wheel: sideways;
' Ctrl+wheel: zoom.
' Keys: Space play/stop, Enter or F2 lyric, Tab next note, Del delete, Up/Down
' a semitone (Shift: an octave), Left/Right a step, Ctrl+L lyrics for many
' notes, Ctrl+Z undo, Ctrl+N/O/S new/open/save, Ctrl+E export WAV, F1 help.
' Drop a WAV file on the window to put it in the voicebank (Bank button).

'$IMPORT:'lyricvox'

CONST SW = 1200, SH = 740
CONST TOPY = 44 ' the piano roll starts here
CONST KEYW = 56 ' the keyboard at the left
CONST RULERH = 18 ' bar numbers
CONST PANELH = 170 ' the panel at the bottom
CONST FontPx = 16 ' the size of the letters

DIM SHARED scr AS LONG
DIM SHARED fUI AS LONG, fThai AS LONG, fJP AS LONG, baseUI AS LONG, baseThai AS LONG, baseJP AS LONG
DIM SHARED tallUI AS STRING, tallThai AS STRING
DIM SHARED pxTick AS DOUBLE, scrollTick AS DOUBLE, topPitch AS LONG, rowH AS LONG, snapT AS LONG, lastLen AS LONG
DIM SHARED sel AS LONG, dragMode AS LONG, dragDT AS LONG, dragDP AS LONG, dragNote AS LONG, dragMoved AS LONG
DIM SHARED cursorTick AS LONG, playing AS LONG, playT0 AS DOUBLE, playFrom AS DOUBLE, snd AS LONG
DIM SHARED editing AS LONG, editBuf AS STRING, editFresh AS LONG
DIM SHARED promptOn AS LONG, promptText AS STRING, promptBuf AS STRING, promptWhat AS STRING
DIM SHARED fileName AS STRING, status AS STRING, dirty AS LONG, planned AS LONG
DIM SHARED bankOn AS LONG, bankDir AS STRING, bankList AS STRING, bankPick AS LONG
DIM SHARED undoN AS LONG, undoText(1 TO 60) AS STRING
DIM SHARED mx AS LONG, my AS LONG, mb1 AS LONG, mb2 AS LONG, wasB1 AS LONG, wasB2 AS LONG, wheel AS LONG
DIM SHARED clickT AS DOUBLE, clickNote AS LONG, helpOn AS LONG, quit AS LONG
DIM SHARED shotFile AS STRING, ctrl AS LONG, shift AS LONG, measureImg AS LONG

scr = _NEWIMAGE(SW, SH, 32)
SCREEN scr
_TITLE "lyricvox studio"
_ACCEPTFILEDROP ON
measureImg = _NEWIMAGE(8, 8, 32)
LoadFonts
pxTick = .1: scrollTick = 0: topPitch = 79: rowH = 20: snapT = 120: lastLen = 480
bankDir = "voicebank"
SongNew

' the command line: a song to open, --bank folder (opens the Bank panel),
' --shot picture.ppm (draws once, saves the picture and ends)
DIM a AS STRING, i AS LONG
FOR i = 1 TO _COMMANDCOUNT
    a = COMMAND$(i)
    IF a = "--shot" AND i < _COMMANDCOUNT THEN
        shotFile = COMMAND$(i + 1): i = i + 1
    ELSEIF a = "--bank" AND i < _COMMANDCOUNT THEN
        bankDir = COMMAND$(i + 1): i = i + 1: bankOn = -1
    ELSEIF LEFT$(a, 2) <> "--" THEN
        OpenSong a
    END IF
NEXT
IF fileName = "" THEN
    fileName = "song.lvx"
    SongScript "t110 l4 C4 ら D4 ら E4:2 ら"
    status = "A new song. Click the grid to add notes; F1 for help."
END IF
PushUndo

IF shotFile <> "" THEN
    sel = 1
    IF bankOn THEN RefreshBank
    DrawAll
    SaveShot shotFile
    SYSTEM
END IF

DO
    _LIMIT 60
    ReadInput
    IF playing THEN
        IF TIMER(.001) < playT0 THEN playT0 = playT0 - 86400
        IF _SNDPLAYING(snd) = 0 AND TIMER(.001) - playT0 > .3 THEN StopPlay
    END IF
    DrawAll
    _DISPLAY
LOOP UNTIL quit
StopPlay
' LYRICVOX_STUDIO_LOG=file: the last status line and the song, for tests
IF ENVIRON$("LYRICVOX_STUDIO_LOG") <> "" THEN
    i = FREEFILE
    OPEN ENVIRON$("LYRICVOX_STUDIO_LOG") FOR OUTPUT AS #i
    PRINT #i, status
    PRINT #i, SongText$;
    CLOSE #i
END IF
SYSTEM

'-------------------------------------------------------------------------------
' Fonts: a TTF for Latin and Thai letters and one for kana, from the system
'-------------------------------------------------------------------------------

SUB LoadFonts
    DIM dirs AS STRING, share AS STRING, ui AS STRING, th AS STRING, jp AS STRING
    IF INSTR(_OS$, "WINDOWS") THEN
        dirs = ENVIRON$("WINDIR")
        IF dirs = "" THEN dirs = "C:\Windows"
        dirs = dirs + "\Fonts"
        th = FirstFile$(dirs, "LeelawUI.ttf|tahoma.ttf|leelawad.ttf")
        jp = FirstFile$(dirs, "msgothic.ttc|YuGothM.ttc|meiryo.ttc|msmincho.ttc")
    ELSEIF INSTR(_OS$, "MACOSX") THEN
        dirs = "/System/Library/Fonts/Supplemental|/Library/Fonts|/System/Library/Fonts"
        th = FirstFile$(dirs, "Tahoma.ttf|Ayuthaya.ttf|Arial Unicode.ttf")
        jp = FirstFile$(dirs, "Arial Unicode.ttf|Hiragino Sans GB.ttc|Osaka.ttf")
    ELSE
        share = "/usr/share/fonts/"
        dirs = share + "truetype/noto|" + share + "noto|" + share + "google-noto|" + share + "truetype/tlwg|" + share + "tlwg|" + share + "TTF"
        dirs = dirs + "|" + share + "truetype/dejavu|" + share + "opentype/noto|" + share + "noto-cjk|" + share + "google-noto-cjk"
        dirs = dirs + "|" + share + "truetype/takao-gothic|" + share + "truetype/vlgothic|" + share + "opentype/ipafont-gothic|" + share + "truetype"
        th = FirstFile$(dirs, "NotoSansThai-Regular.ttf|Garuda.ttf|Loma.ttf|Waree.ttf|Laksaman.ttf")
        ui = FirstFile$(dirs, "NotoSans-Regular.ttf|DejaVuSans.ttf")
        jp = FirstFile$(dirs, "NotoSansCJK-Regular.ttc|NotoSansCJKjp-Regular.otf|fonts-japanese-gothic.ttf|TakaoPGothic.ttf|VL-Gothic-Regular.ttf|ipag.ttf")
    END IF
    IF ui = "" THEN ui = th
    fUI = OpenFont(ui, FontPx - 1, tallUI)
    IF th = ui THEN fThai = fUI ELSE fThai = OpenFont(th, FontPx, tallThai)
    fJP = OpenFont(jp, FontPx - 1, "")
    IF fUI < 32 THEN fUI = 16
    _FONT fUI
    baseUI = Baseline(fUI, 72)
    IF fThai >= 32 THEN baseThai = Baseline(fThai, &HE01)
    IF fJP >= 32 THEN baseJP = Baseline(fJP, 72)
END SUB

' The first of the names (parted by |) that is a file in one of the folders.
FUNCTION FirstFile$ (folders AS STRING, names AS STRING)
    DIM f AS STRING, n AS STRING, i AS LONG, j AS LONG
    FOR i = 1 TO 20
        n = Part$(names, i)
        IF n = "" THEN EXIT FUNCTION
        FOR j = 1 TO 20
            f = Part$(folders, j)
            IF f = "" THEN EXIT FOR
            IF _FILEEXISTS(f + "/" + n) THEN FirstFile$ = f + "/" + n: EXIT FUNCTION
        NEXT
    NEXT
END FUNCTION

FUNCTION Part$ (s AS STRING, k AS LONG)
    DIM p AS LONG, q AS LONG, i AS LONG
    p = 1
    FOR i = 1 TO k - 1
        p = INSTR(p, s, "|")
        IF p = 0 THEN EXIT FUNCTION
        p = p + 1
    NEXT
    q = INSTR(p, s, "|")
    IF q = 0 THEN q = LEN(s) + 1
    Part$ = MID$(s, p, q - p)
END FUNCTION

' Loads a font for letters of px pixels. A TrueType file (not a collection) is
' copied with its letters half as big in their cell, so that the marks over
' and under Thai letters are not cut off; tall gets the copy's name.
FUNCTION OpenFont& (file AS STRING, px AS LONG, tall AS STRING)
    DIM f AS LONG, t AS STRING
    IF file = "" THEN EXIT FUNCTION
    t = TallFont$(file)
    IF t <> file THEN
        f = _LOADFONT(t, px * 2)
        tall = t
    ELSE
        f = _LOADFONT(file, px)
    END IF
    IF f < 32 THEN f = 0
    OpenFont& = f
END FUNCTION

FUNCTION TallFont$ (file AS STRING)
    DIM f AS LONG, b AS STRING, i AS LONG, n AS LONG, p AS LONG, em AS LONG, at AS LONG, tag AS STRING
    DIM twin AS STRING, head AS LONG, hhea AS LONG
    TallFont$ = file
    IF NOT _FILEEXISTS(file) THEN EXIT FUNCTION
    f = FREEFILE
    OPEN file FOR BINARY ACCESS READ AS #f
    b = SPACE$(LOF(f))
    GET #f, 1, b
    CLOSE #f
    IF LEN(b) < 100 THEN EXIT FUNCTION
    IF LEFT$(b, 4) <> CHR$(0) + CHR$(1) + CHR$(0) + CHR$(0) AND LEFT$(b, 4) <> "true" THEN EXIT FUNCTION
    n = Word&(b, 5)
    FOR i = 0 TO n - 1
        p = 13 + i * 16
        IF p + 15 > LEN(b) THEN EXIT FUNCTION
        tag = MID$(b, p, 4)
        at = Word&(b, p + 8) * 65536 + Word&(b, p + 10) + 1
        IF tag = "head" THEN head = at
        IF tag = "hhea" THEN hhea = at
        IF tag = "hdmx" THEN MID$(b, p, 4) = "hdmw"
    NEXT
    IF head < 1 OR hhea < 1 OR head + 54 > LEN(b) OR hhea + 36 > LEN(b) THEN EXIT FUNCTION
    em = Word&(b, head + 18)
    IF em < 16 OR em > 8192 THEN EXIT FUNCTION
    PutWord b, head + 18, em * 2
    PutWord b, hhea + 4, (em * 5) \ 4
    PutWord b, hhea + 6, 65536 - (em * 3) \ 4
    PutWord b, hhea + 8, 0
    i = 0
    DO
        i = i + 1
        twin = _DIR$("temp") + "lyricvox" + HEX$(CLNG(TIMER * 100)) + "-" + HEX$(i) + ".ttf"
    LOOP WHILE _FILEEXISTS(twin)
    TRY
        OPEN twin FOR BINARY AS #f
        PUT #f, 1, b
        CLOSE #f
        TallFont$ = twin
    CATCH i
        CLOSE #f
    END TRY
END FUNCTION

FUNCTION Word& (b AS STRING, p AS LONG)
    Word& = ASC(b, p) * 256& + ASC(b, p + 1)
END FUNCTION

SUB PutWord (b AS STRING, p AS LONG, v AS LONG)
    MID$(b, p, 2) = CHR$(v \ 256) + CHR$(v AND 255)
END SUB

' The row of the bottom of the letter c in its cell (where letters stand).
FUNCTION Baseline& (font AS LONG, c AS LONG)
    DIM img AS LONG, x AS LONG, y AS LONG, low AS LONG, was AS LONG, d AS LONG
    img = _NEWIMAGE(80, 80, 32)
    d = _DEST
    _DEST img
    CLS , _RGB32(0, 0, 0)
    _FONT font
    COLOR _RGB32(255, 255, 255), _RGB32(0, 0, 0)
    was = _MAPUNICODE(254)
    _MAPUNICODE c TO 254
    _PRINTSTRING (10, 0), CHR$(254)
    _MAPUNICODE was TO 254
    _SOURCE img
    low = 0
    FOR y = 0 TO 79
        FOR x = 0 TO 79
            IF POINT(x, y) <> _RGB32(0, 0, 0) THEN low = y
        NEXT
    NEXT
    _SOURCE scr
    _DEST d
    _FREEIMAGE img
    Baseline& = low
END FUNCTION

' Draws UTF-8 text with its letters' baseline at y + 12; gives its width.
' Without a font for kana or Thai, the lyric is drawn in romaji.
FUNCTION Txt& (x AS LONG, y AS LONG, s AS STRING, col AS _UNSIGNED LONG)
    DIM p AS LONG, c AS LONG, k AS LONG, cx AS LONG, f AS LONG, b AS LONG, was AS LONG, g AS STRING
    DIM dx AS LONG, dy AS LONG, upper AS LONG, tallLetter AS LONG
    DIM t AS STRING
    t = s
    p = 1
    DO WHILE p <= LEN(t)
        c = Cp(t, p, k)
        IF ((c >= &HE00 AND c <= &HE7F) AND fThai = 0) OR ((c >= &H3000 AND c <= &H9FFF) AND fJP = 0) THEN
            t = "(" + SingAlias$(s) + ")": EXIT DO
        END IF
        p = p + k
    LOOP
    COLOR col
    _PRINTMODE _KEEPBACKGROUND
    cx = x: p = 1
    was = _MAPUNICODE(254)
    DO WHILE p <= LEN(t)
        c = Cp(t, p, k)
        p = p + k
        IF c >= &HE00 AND c <= &HE7F THEN
            f = fThai: b = baseThai
        ELSEIF c >= &H3000 THEN
            f = fJP: b = baseJP
        ELSE
            f = fUI: b = baseUI
        END IF
        IF f < 32 THEN f = fUI: b = baseUI
        IF f = 16 THEN b = 12
        _FONT f
        IF c < 128 THEN
            _PRINTSTRING (cx, y + 12 - b), CHR$(c)
            cx = cx + _PRINTWIDTH(CHR$(c))
        ELSEIF f = 16 THEN
            _PRINTSTRING (cx, y + 12 - b), "?"
            cx = cx + 8
        ELSE
            _MAPUNICODE c TO 254
            IF IsMark(c) THEN
                ' no font shaping here: a tone mark over a vowel mark goes up, and
                ' marks over the tall letters ป ฝ ฟ ฬ go to the left
                dy = 0: dx = 0
                IF c >= &HE48 AND c <= &HE4C AND upper THEN dy = FontPx \ 3
                IF c >= &HE48 AND c <= &HE4C AND tallLetter AND NOT upper THEN dy = 2
                IF (c = &HE31 OR (c >= &HE34 AND c <= &HE37) OR (c >= &HE47 AND c <= &HE4D)) AND tallLetter THEN dx = FontPx \ 3
                IF c = &HE31 OR (c >= &HE34 AND c <= &HE37) OR c = &HE47 OR c = &HE4D THEN upper = -1
                g = SPACE$(6)
                _PRINTSTRING (cx - dx - _PRINTWIDTH(g), y + 12 - b - dy), g + CHR$(254)
            ELSE
                upper = 0
                tallLetter = (c = &HE1B OR c = &HE1D OR c = &HE1F OR c = &HE2C)
                _PRINTSTRING (cx, y + 12 - b), CHR$(254)
                cx = cx + _PRINTWIDTH(CHR$(254))
            END IF
        END IF
    LOOP
    _MAPUNICODE was TO 254
    _FONT fUI
    Txt& = cx - x
END FUNCTION

' The width Txt would draw.
FUNCTION TxtW& (s AS STRING)
    DIM d AS LONG, w AS LONG
    d = _DEST
    _DEST measureImg
    w = Txt&(0, -100, s, _RGB32(0, 0, 0))
    _DEST d
    TxtW& = w
END FUNCTION

' The k-th word of s (words are parted by spaces), and how many there are.
FUNCTION WordOf$ (s AS STRING, k AS LONG)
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
        IF n = k THEN WordOf$ = MID$(s, p, q - p): EXIT FUNCTION
        p = q
    LOOP
END FUNCTION

FUNCTION WordCount& (s AS STRING)
    DIM n AS LONG
    DO WHILE WordOf$(s, n + 1) <> ""
        n = n + 1
    LOOP
    WordCount& = n
END FUNCTION

FUNCTION IsMark& (c AS LONG)
    IF c = &HE31 OR (c >= &HE34 AND c <= &HE3A) OR (c >= &HE47 AND c <= &HE4E) THEN IsMark& = -1
END FUNCTION

' The character at byte p of s, k its length in bytes.
FUNCTION Cp& (s AS STRING, p AS LONG, k AS LONG)
    DIM a AS LONG, n AS LONG, i AS LONG, c AS LONG
    a = ASC(s, p): k = 1: Cp& = a
    IF a < &HC2 THEN EXIT FUNCTION
    IF a < &HE0 THEN
        n = 1: c = a AND 31
    ELSEIF a < &HF0 THEN
        n = 2: c = a AND 15
    ELSE
        n = 3: c = a AND 7
    END IF
    IF p + n > LEN(s) THEN EXIT FUNCTION
    FOR i = 1 TO n
        c = c * 64 + (ASC(s, p + i) AND 63)
    NEXT
    k = n + 1: Cp& = c
END FUNCTION

FUNCTION U8$ (c AS LONG)
    IF c < 128 THEN
        U8$ = CHR$(c)
    ELSEIF c < 2048 THEN
        U8$ = CHR$(&HC0 OR (c \ 64)) + CHR$(&H80 OR (c AND 63))
    ELSE
        U8$ = CHR$(&HE0 OR (c \ 4096)) + CHR$(&H80 OR ((c \ 64) AND 63)) + CHR$(&H80 OR (c AND 63))
    END IF
END FUNCTION

' Takes the last character off UTF-8 text.
FUNCTION DropLast$ (s AS STRING)
    DIM p AS LONG
    p = LEN(s)
    DO WHILE p > 1
        IF (ASC(s, p) AND &HC0) <> &H80 THEN EXIT DO
        p = p - 1
    LOOP
    IF p >= 1 THEN DropLast$ = LEFT$(s, p - 1)
END FUNCTION

'-------------------------------------------------------------------------------
' Drawing
'-------------------------------------------------------------------------------

FUNCTION RollBottom&
    RollBottom& = SH - PANELH
END FUNCTION

FUNCTION TickX& (t AS DOUBLE)
    TickX& = KEYW + CLNG((t - scrollTick) * pxTick)
END FUNCTION

FUNCTION XTick# (x AS LONG)
    XTick# = (x - KEYW) / pxTick + scrollTick
END FUNCTION

FUNCTION PitchY& (p AS DOUBLE)
    PitchY& = TOPY + RULERH + CLNG((topPitch - p) * rowH)
END FUNCTION

FUNCTION YPitch& (y AS LONG)
    YPitch& = topPitch - INT((y - TOPY - RULERH) / rowH)
END FUNCTION

FUNCTION IsBlack& (p AS LONG)
    SELECT CASE p MOD 12
        CASE 1, 3, 6, 8, 10: IsBlack& = -1
    END SELECT
END FUNCTION

SUB DrawAll
    _DEST scr
    CLS , _RGB32(30, 32, 40)
    DrawRoll
    DrawToolbar
    IF bankOn THEN DrawBank ELSE DrawPanel
    IF promptOn THEN DrawPrompt
    IF helpOn THEN DrawHelp
END SUB

SUB DrawRoll
    DIM p AS LONG, y AS LONG, x AS LONG, t AS LONG, i AS LONG, x1 AS LONG, x2 AS LONG, y1 AS LONG
    DIM col AS _UNSIGNED LONG, bot AS LONG, s AS STRING, k AS LONG, lx AS LONG, ly AS LONG, cur AS DOUBLE, first AS LONG
    DIM sec AS DOUBLE, w AS LONG
    bot = RollBottom
    VIEW SCREEN (0, TOPY)-(SW - 1, bot - 1)
    ' rows
    FOR p = topPitch TO topPitch - (bot - TOPY) \ rowH - 1 STEP -1
        y = PitchY(p)
        IF IsBlack(p) THEN col = _RGB32(36, 38, 48) ELSE col = _RGB32(44, 47, 58)
        LINE (KEYW, y)-(SW - 1, y + rowH - 1), col, BF
        LINE (KEYW, y + rowH - 1)-(SW - 1, y + rowH - 1), _RGB32(34, 36, 44)
        ' keys
        IF IsBlack(p) THEN col = _RGB32(40, 40, 46) ELSE col = _RGB32(225, 225, 230)
        LINE (0, y)-(KEYW - 2, y + rowH - 2), col, BF
        IF p MOD 12 = 0 THEN w = Txt(4, y + rowH - 15, SongPitchName$(p), _RGB32(60, 60, 80))
    NEXT
    ' beats and bars
    t = INT(scrollTick / 480) * 480
    DO
        x = TickX(t)
        IF x > SW THEN EXIT DO
        IF x >= KEYW THEN
            IF t MOD 1920 = 0 THEN col = _RGB32(90, 94, 120) ELSE col = _RGB32(56, 59, 74)
            LINE (x, TOPY + RULERH)-(x, bot), col
            IF t MOD 1920 = 0 THEN w = Txt(x + 3, TOPY + 2, LTRIM$(STR$(t \ 1920 + 1)), _RGB32(170, 175, 200))
        END IF
        t = t + 480
    LOOP
    LINE (KEYW, TOPY)-(SW - 1, TOPY + RULERH - 1), _RGB32(50, 52, 66), B
    ' the pitch the voice sings
    IF NOT planned THEN SingPlan: planned = -1
    first = -1
    FOR x = KEYW TO SW - 1 STEP 3
        sec = SongSeconds(CLNG(XTick(x)))
        cur = SingCurve(sec)
        IF cur > 0 THEN
            y = PitchY(cur) + rowH \ 2
            IF first = 0 THEN LINE (lx, ly)-(x, y), _RGB32(255, 200, 90)
            lx = x: ly = y: first = 0
        ELSE
            first = -1
        END IF
    NEXT
    ' notes
    FOR i = 1 TO SongNoteCount
        x1 = TickX(SongNoteStart(i)): x2 = TickX(SongNoteStart(i) + SongNoteLength(i))
        y1 = PitchY(SongNotePitch(i))
        IF x2 >= KEYW AND x1 <= SW THEN
            IF i = sel THEN col = _RGB32(120, 210, 255) ELSE col = _RGB32(90, 160, 230)
            LINE (x1 + 1, y1 + 1)-(x2 - 1, y1 + rowH - 2), col, BF
            LINE (x1 + 1, y1 + 1)-(x2 - 1, y1 + rowH - 2), _RGB32(20, 40, 70), B
            IF SongNoteParam(i, "vib") > 0 OR (SongNoteParam(i, "vib") < 0 AND SongSeconds(SongNoteStart(i) + SongNoteLength(i)) - SongSeconds(SongNoteStart(i)) > .4) THEN
                LINE (x2 - 6, y1 + 3)-(x2 - 4, y1 + 5), _RGB32(20, 40, 70), BF
            END IF
            s = SongNoteLyric(i)
            IF i = sel AND editing THEN s = editBuf + "|"
            k = Txt(x1 + 4, y1 + rowH - 17, s, _RGB32(10, 20, 40))
        END IF
    NEXT
    ' the play cursor
    IF playing THEN cur = playFrom + TIMER(.001) - playT0 ELSE cur = SongSeconds(cursorTick)
    x = TickX(SongTick(cur))
    IF x >= KEYW THEN LINE (x, TOPY)-(x, bot), _RGB32(255, 90, 90)
    VIEW
END SUB

SUB Button (x AS LONG, y AS LONG, w AS LONG, label AS STRING, lit AS LONG)
    DIM col AS _UNSIGNED LONG, k AS LONG
    IF lit THEN col = _RGB32(80, 130, 200) ELSE col = _RGB32(62, 66, 84)
    IF mx >= x AND mx < x + w AND my >= y AND my < y + 26 THEN col = _RGB32(90, 96, 124)
    LINE (x, y)-(x + w - 1, y + 25), col, BF
    k = Txt(x + (w - TxtW(label)) \ 2, y + 6, label, _RGB32(235, 235, 245))
END SUB

FUNCTION Hit& (x AS LONG, y AS LONG, w AS LONG)
    Hit& = (mx >= x AND mx < x + w AND my >= y AND my < y + 26)
END FUNCTION

SUB DrawToolbar
    DIM k AS LONG
    LINE (0, 0)-(SW - 1, TOPY - 1), _RGB32(22, 24, 30), BF
    Button 8, 9, 50, "New", 0
    Button 62, 9, 50, "Open", 0
    Button 116, 9, 50, "Save", 0
    Button 170, 9, 64, "Export", 0
    IF playing THEN Button 246, 9, 60, "Stop", -1 ELSE Button 246, 9, 60, "Play", 0
    Button 318, 9, 22, "-", 0
    k = Txt(346, 15, LTRIM$(STR$(CLNG(SongTempoBpm(0)))) + " bpm", _RGB32(220, 220, 230))
    Button 408, 9, 22, "+", 0
    Button 442, 9, 130, "Voice: " + VoiceLabel$, 0
    Button 580, 9, 80, "Snap 1/" + LTRIM$(STR$(1920 \ snapT)), 0
    Button 668, 9, 30, "-", 0
    Button 700, 9, 30, "+", 0
    Button 742, 9, 60, "Bank", bankOn
    Button 810, 9, 60, "Lyrics", 0
    Button 878, 9, 40, "?", helpOn
    k = Txt(930, 15, fileName + MID$(" *", 1 - dirty, 1), _RGB32(160, 165, 190))
END SUB

FUNCTION VoiceLabel$
    DIM v AS STRING
    v = SongVoice$
    IF v = "female" OR v = "male" OR v = "child" THEN VoiceLabel$ = v ELSE VoiceLabel$ = "bank"
END FUNCTION

' the settings of a note in the panel: name, label, step
FUNCTION ParamName$ (k AS LONG)
    ParamName$ = Part$("vel|vib|rate|delay|port|bend", k)
END FUNCTION

FUNCTION ParamLabel$ (k AS LONG)
    ParamLabel$ = Part$("loudness|vibrato (cents)|vibrato speed (Hz)|vibrato starts at|glide (ms)|bend (cents)", k)
END FUNCTION

FUNCTION ParamStep! (k AS LONG)
    ParamStep! = VAL(Part$("5|5|.5|.05|10|25", k))
END FUNCTION

SUB DrawPanel
    DIM y0 AS LONG, k AS LONG, i AS LONG, s AS STRING, v AS SINGLE, x AS LONG, y AS LONG
    y0 = RollBottom
    LINE (0, y0)-(SW - 1, SH - 1), _RGB32(24, 26, 34), BF
    LINE (0, y0)-(SW - 1, y0), _RGB32(70, 74, 96)
    i = sel
    IF i >= 1 AND i <= SongNoteCount THEN
        s = SongPitchName$(SongNotePitch(i)) + "   beat " + LTRIM$(STR$(SongNoteStart(i) / 480 + 1)) + "   length " + LTRIM$(STR$(SongNoteLength(i) / 480)) + " beats"
        k = Txt(12, y0 + 10, "Note " + LTRIM$(STR$(i)) + ":  " + s, _RGB32(200, 205, 225))
        k = Txt(12, y0 + 32, "Lyric:", _RGB32(160, 165, 190))
        LINE (70, y0 + 28)-(330, y0 + 50), _RGB32(40, 44, 58), BF
        IF editing THEN s = editBuf + "|" ELSE s = SongNoteLyric(i)
        k = Txt(76, y0 + 32, s, _RGB32(250, 250, 255))
        k = Txt(12, y0 + 56, "Sounds: " + SingPhonemes$(SongNoteLyric(i)) + "    voicebank name: " + SingAlias$(SongNoteLyric(i)), _RGB32(150, 200, 160))
        FOR k = 1 TO 6
            x = 12 + ((k - 1) MOD 3) * 300: y = y0 + 84 + ((k - 1) \ 3) * 32
            v = SongNoteParam(i, ParamName$(k))
            s = LTRIM$(STR$(v))
            IF ParamName$(k) = "vib" AND v < 0 THEN s = "auto"
            i = Txt(x, y + 6, ParamLabel$(k), _RGB32(170, 175, 200))
            Button x + 150, y, 24, "-", 0
            i = Txt(x + 182, y + 6, s, _RGB32(240, 240, 250))
            Button x + 240, y, 24, "+", 0
            i = sel
        NEXT
    ELSE
        k = Txt(12, y0 + 10, "No note chosen. Click the grid to add one.", _RGB32(160, 165, 190))
    END IF
    ' the song
    x = 920
    k = Txt(x, y0 + 10, "Song", _RGB32(200, 205, 225))
    k = Txt(x, y0 + 36, "gender", _RGB32(170, 175, 200))
    Button x + 70, y0 + 30, 24, "-", 0
    k = Txt(x + 102, y0 + 36, LTRIM$(STR$(CSNG(CLNG(VoiceGet("gender") * 100) / 100))), _RGB32(240, 240, 250))
    Button x + 150, y0 + 30, 24, "+", 0
    k = Txt(x, y0 + 68, "breath", _RGB32(170, 175, 200))
    Button x + 70, y0 + 62, 24, "-", 0
    v = VoiceGet("breath")
    IF v < 0 THEN s = "auto" ELSE s = LTRIM$(STR$(CSNG(CLNG(v * 100) / 100)))
    k = Txt(x + 102, y0 + 68, s, _RGB32(240, 240, 250))
    Button x + 150, y0 + 62, 24, "+", 0
    k = Txt(x, y0 + 100, LTRIM$(STR$(SongNoteCount)) + " notes, " + LTRIM$(STR$(CLNG(SongLength * 10) / 10)) + " s", _RGB32(150, 155, 180))
    ' the status line
    LINE (0, SH - 22)-(SW - 1, SH - 1), _RGB32(18, 19, 25), BF
    k = Txt(8, SH - 19, status, _RGB32(200, 200, 160))
END SUB

SUB DrawBank
    DIM y0 AS LONG, k AS LONG, i AS LONG, a AS STRING, x AS LONG, y AS LONG, have AS LONG, col AS _UNSIGNED LONG
    y0 = RollBottom
    LINE (0, y0)-(SW - 1, SH - 1), _RGB32(24, 26, 34), BF
    LINE (0, y0)-(SW - 1, y0), _RGB32(70, 74, 96)
    k = Txt(12, y0 + 8, "Voicebank folder: " + bankDir + "     (QBNex cannot record sound: record each syllable as a WAV file with any recorder, then import it here or drop it on the window)", _RGB32(200, 205, 225))
    Button 12, y0 + 30, 70, "Folder", 0
    Button 88, y0 + 30, 110, "Write reclist", 0
    Button 204, y0 + 30, 110, "Import WAV", 0
    Button 320, y0 + 30, 90, "Analyze", 0
    Button 416, y0 + 30, 120, "Sing with it", VoiceLabel$ = "bank"
    Button 542, y0 + 30, 120, "Built-in voice", VoiceLabel$ <> "bank"
    k = Txt(680, y0 + 36, "Syllables the song needs (green: in the bank). Click one to choose it for Import.", _RGB32(160, 165, 190))
    x = 12: y = y0 + 66
    FOR i = 1 TO 200
        a = WordOf$(bankList, i)
        IF a = "" THEN EXIT FOR
        have = _FILEEXISTS(bankDir + "/" + a + ".wav")
        IF have THEN col = _RGB32(60, 130, 80) ELSE col = _RGB32(110, 60, 60)
        IF i = bankPick THEN col = _RGB32(80, 130, 200)
        LINE (x, y)-(x + 66, y + 20), col, BF
        k = Txt(x + 4, y + 3, a, _RGB32(240, 240, 250))
        x = x + 70
        IF x > SW - 80 THEN x = 12: y = y + 24
        IF y > SH - 46 THEN EXIT FOR
    NEXT
    LINE (0, SH - 22)-(SW - 1, SH - 1), _RGB32(18, 19, 25), BF
    k = Txt(8, SH - 19, status, _RGB32(200, 200, 160))
END SUB

SUB DrawPrompt
    DIM k AS LONG
    LINE (SW \ 2 - 320, 260)-(SW \ 2 + 320, 360), _RGB32(50, 54, 72), BF
    LINE (SW \ 2 - 320, 260)-(SW \ 2 + 320, 360), _RGB32(120, 130, 170), B
    k = Txt(SW \ 2 - 304, 274, promptText, _RGB32(230, 230, 240))
    LINE (SW \ 2 - 304, 300)-(SW \ 2 + 304, 326), _RGB32(30, 32, 42), BF
    k = Txt(SW \ 2 - 298, 306, promptBuf + "|", _RGB32(255, 255, 255))
    k = Txt(SW \ 2 - 304, 336, "Enter: OK    Esc: cancel    Ctrl+V: paste", _RGB32(150, 155, 180))
END SUB

SUB DrawHelp
    DIM k AS LONG, i AS LONG, s AS STRING
    LINE (200, 80)-(1000, 560), _RGB32(40, 44, 60), BF
    LINE (200, 80)-(1000, 560), _RGB32(120, 130, 170), B
    s = "lyricvox studio|"
    s = s + "Click the grid: a new note (drag to make it longer). Drag a note: move it; its right end: length.|"
    s = s + "Right-click a note: delete it. Double-click, Enter or F2: type its lyric (Tab: on to the next note).|"
    s = s + "Lyrics: Thai, kana or romaji, one syllable a note; ~ holds the vowel before. Ctrl+V pastes.|"
    s = s + "Ctrl+L or Lyrics: a whole line of lyrics, split over the notes from the chosen one on.|"
    s = s + "Up/Down: a semitone (Shift: an octave). Left/Right: a step. Del: delete. Ctrl+Z: undo.|"
    s = s + "Space: play from the red line (click the bar numbers to move it). Home: back to the start.|"
    s = s + "Wheel: up/down. Shift+wheel: sideways. Ctrl+wheel or the - + by Snap: zoom.|"
    s = s + "Ctrl+N new, Ctrl+O open, Ctrl+S save (.lvx), Ctrl+E export a WAV file.|"
    s = s + "The orange line is the pitch the voice sings: glides, bends, vibrato.|"
    s = s + "Bank: sing with your own recordings (a folder of WAV files, one per syllable).|"
    s = s + "Click anywhere to close."
    FOR i = 1 TO 12
        k = Txt(220, 96 + (i - 1) * 36, Part$(s, i), _RGB32(225, 228, 240))
    NEXT
END SUB

' Writes the screen to a PPM picture (for checking the look without a window).
SUB SaveShot (file AS STRING)
    DIM f AS LONG, x AS LONG, y AS LONG, c AS _UNSIGNED LONG, b AS STRING, row AS STRING, hdr AS STRING
    _SOURCE scr
    b = ""
    row = SPACE$(SW * 3)
    hdr = "P6" + CHR$(10) + LTRIM$(STR$(SW)) + " " + LTRIM$(STR$(SH)) + CHR$(10) + "255" + CHR$(10)
    f = FREEFILE
    OPEN file FOR OUTPUT AS #f: CLOSE #f
    OPEN file FOR BINARY AS #f
    PUT #f, 1, hdr
    FOR y = 0 TO SH - 1
        FOR x = 0 TO SW - 1
            c = POINT(x, y)
            MID$(row, x * 3 + 1, 3) = CHR$(_RED32(c)) + CHR$(_GREEN32(c)) + CHR$(_BLUE32(c))
        NEXT
        PUT #f, , row
    NEXT
    CLOSE #f
END SUB

'-------------------------------------------------------------------------------
' Input
'-------------------------------------------------------------------------------

SUB ReadInput
    DIM k AS LONG, i AS LONG, f AS STRING
    wheel = 0
    ' every mouse event: a click may start and end between two frames
    DO WHILE _MOUSEINPUT
        wheel = wheel + _MOUSEWHEEL
        mx = _MOUSEX: my = _MOUSEY
        mb1 = _MOUSEBUTTON(1): mb2 = _MOUSEBUTTON(2)
        IF mb1 AND NOT wasB1 THEN MouseDown 1
        IF mb2 AND NOT wasB2 THEN MouseDown 2
        IF mb1 AND wasB1 THEN MouseDrag
        IF NOT mb1 AND wasB1 THEN MouseUp
        wasB1 = mb1: wasB2 = mb2
    LOOP
    IF _EXIT THEN quit = -1
    ' files dropped on the window go into the voicebank
    IF _TOTALDROPPEDFILES > 0 THEN
        FOR i = 1 TO _TOTALDROPPEDFILES
            f = _DROPPEDFILE$(i)
            ImportWav f
        NEXT
        _FINISHDROP
    END IF
    DO
        k = _KEYHIT
        IF k = 0 THEN EXIT DO
        SELECT CASE ABS(k)
            CASE 100305, 100306, 100309, 100310: ctrl = (k > 0)
            CASE 100303, 100304: shift = (k > 0)
            CASE ELSE
                IF k > 0 THEN KeyPressed k
        END SELECT
    LOOP
    IF wheel <> 0 AND my > TOPY AND my < RollBottom THEN
        IF ctrl THEN
            Zoom -wheel
        ELSEIF shift THEN
            scrollTick = scrollTick + wheel * 240
            IF scrollTick < 0 THEN scrollTick = 0
        ELSE
            topPitch = topPitch - wheel * 2
            IF topPitch > 108 THEN topPitch = 108
            IF topPitch < 30 THEN topPitch = 30
        END IF
    END IF
END SUB

' A typed character as a code point (0 for none): _KEYHIT gives letters
' beyond Latin-1 as &H40000000 + the code point.
FUNCTION TypedChar& (k AS LONG)
    IF ctrl THEN EXIT FUNCTION
    IF k >= 32 AND k < 127 THEN TypedChar& = k: EXIT FUNCTION
    IF k >= 160 AND k < 256 THEN TypedChar& = k: EXIT FUNCTION
    IF k > &H40000000 THEN
        IF k - &H40000000 >= 160 AND k - &H40000000 < &H110000 THEN TypedChar& = k - &H40000000
    END IF
END FUNCTION

SUB Zoom (d AS LONG)
    IF d > 0 THEN pxTick = pxTick * 1.25 ELSE pxTick = pxTick / 1.25
    IF pxTick < .02 THEN pxTick = .02
    IF pxTick > .6 THEN pxTick = .6
END SUB

SUB KeyPressed (k AS LONG)
    IF promptOn THEN PromptKey k: EXIT SUB
    IF editing THEN EditKey k: EXIT SUB
    IF helpOn THEN helpOn = 0: EXIT SUB
    IF ctrl THEN
        SELECT CASE k
            CASE 115, 83, 19: AskFile "Save the song as:", fileName, "save"
            CASE 111, 79, 15: AskFile "Open a song (.lvx project or a script):", fileName, "open"
            CASE 101, 69, 5: AskFile "Export a WAV file:", WavName$, "export"
            CASE 110, 78, 14
                StopPlay: SongNew: fileName = "song.lvx": sel = 0: Changed: status = "A new song."
            CASE 122, 90, 26: Undo
            CASE 108, 76, 12: AskLyrics
        END SELECT
        EXIT SUB
    END IF
    SELECT CASE k
        CASE 32: IF playing THEN StopPlay ELSE StartPlay
        CASE 13, 15360: IF sel > 0 THEN StartEdit
        CASE 9: SelectNext: IF sel > 0 THEN StartEdit
        CASE 21248, 8: IF sel > 0 THEN SongDeleteNote sel: sel = 0: Changed
        CASE 18432: Transpose 1
        CASE 20480: Transpose -1
        CASE 19200: Nudge -1
        CASE 19712: Nudge 1
        CASE 18176: cursorTick = 0: scrollTick = 0
        CASE 15104: helpOn = NOT helpOn
        CASE 43, 61: Zoom 1
        CASE 45: Zoom -1
        CASE 27: sel = 0
    END SELECT
END SUB

SUB Transpose (d AS LONG)
    IF sel < 1 THEN EXIT SUB
    IF shift THEN d = d * 12
    SongSetNote sel, SongNoteStart(sel), SongNoteLength(sel), SongNotePitch(sel) + d
    Changed
END SUB

SUB Nudge (d AS LONG)
    DIM t AS LONG
    IF sel < 1 THEN EXIT SUB
    t = SongNoteStart(sel) + d * snapT
    IF t < 0 THEN t = 0
    SongSetNote sel, t, SongNoteLength(sel), SongNotePitch(sel)
    Changed
END SUB

SUB SelectNext
    DIM i AS LONG, best AS LONG, bt AS LONG, t0 AS LONG
    IF sel >= 1 THEN t0 = SongNoteStart(sel) ELSE t0 = -1
    bt = 2147483647
    FOR i = 1 TO SongNoteCount
        IF i <> sel THEN
            IF SongNoteStart(i) > t0 OR (SongNoteStart(i) = t0 AND i > sel) THEN
                IF SongNoteStart(i) < bt THEN bt = SongNoteStart(i): best = i
            END IF
        END IF
    NEXT
    sel = best
    IF sel > 0 THEN ShowNote sel
END SUB

' Scrolls so that note i can be seen.
SUB ShowNote (i AS LONG)
    DIM x AS LONG
    x = TickX(SongNoteStart(i))
    IF x < KEYW + 20 OR x > SW - 120 THEN scrollTick = SongNoteStart(i) - 480: IF scrollTick < 0 THEN scrollTick = 0
    IF SongNotePitch(i) > topPitch - 1 OR SongNotePitch(i) < topPitch - (RollBottom - TOPY - RULERH) \ rowH + 2 THEN topPitch = SongNotePitch(i) + 8
END SUB

SUB StartEdit
    editing = -1: editBuf = SongNoteLyric(sel): editFresh = -1
    status = "Type the lyric. Enter: done, Tab: next note, Esc: cancel, Ctrl+V: paste."
END SUB

SUB EditKey (k AS LONG)
    SELECT CASE k
        CASE 13
            SongSetLyric sel, editBuf: editing = 0: Changed: status = ""
        CASE 9
            SongSetLyric sel, editBuf: editing = 0: Changed
            SelectNext
            IF sel > 0 THEN StartEdit
        CASE 27
            editing = 0: status = ""
        CASE 8
            IF editFresh THEN editBuf = "" ELSE editBuf = DropLast$(editBuf)
        CASE ELSE
            ' the first letter typed takes the place of the old lyric
            IF ctrl AND (k = 118 OR k = 86 OR k = 22) THEN
                IF editFresh THEN editBuf = ""
                editBuf = editBuf + OneLine$(_CLIPBOARD$)
            ELSEIF TypedChar(k) > 32 THEN
                IF editFresh THEN editBuf = ""
                editBuf = editBuf + U8$(TypedChar(k))
            END IF
    END SELECT
    editFresh = 0
END SUB

FUNCTION OneLine$ (s AS STRING)
    DIM r AS STRING, i AS LONG
    r = s
    FOR i = 1 TO LEN(r)
        IF ASC(r, i) < 32 THEN MID$(r, i, 1) = " "
    NEXT
    OneLine$ = r
END FUNCTION

SUB AskFile (text AS STRING, start AS STRING, what AS STRING)
    promptOn = -1: promptText = text: promptBuf = start: promptWhat = what
END SUB

SUB AskLyrics
    IF sel < 1 THEN SelectNext
    IF sel < 1 THEN status = "There are no notes yet.": EXIT SUB
    promptOn = -1: promptWhat = "lyrics": promptBuf = ""
    promptText = "Lyrics from note " + LTRIM$(STR$(sel)) + " on (one syllable a note; hyphens keep a word whole):"
END SUB

FUNCTION WavName$
    DIM s AS STRING
    s = fileName
    IF LCASE$(RIGHT$(s, 4)) = ".lvx" OR LCASE$(RIGHT$(s, 4)) = ".txt" THEN s = LEFT$(s, LEN(s) - 4)
    WavName$ = s + ".wav"
END FUNCTION

SUB PromptKey (k AS LONG)
    DIM s AS STRING, n AS LONG
    SELECT CASE k
        CASE 27: promptOn = 0
        CASE 8: promptBuf = DropLast$(promptBuf)
        CASE 13
            promptOn = 0
            s = promptBuf
            SELECT CASE promptWhat
                CASE "save"
                    SongSaveFile s
                    IF SongError$ = "" THEN fileName = s: dirty = 0: status = "Saved " + s ELSE status = SongError$
                CASE "open": OpenSong s
                CASE "export"
                    status = "Singing..."
                    DrawAll: _DISPLAY
                    IF SingToWav(s) THEN status = "Wrote " + s + " (" + LTRIM$(STR$(CLNG(SingSampleCount / 441) / 100)) + " s)" ELSE status = SongError$
                    IF SingMissing$ <> "" THEN status = status + "  no sample for: " + SingMissing$
                CASE "lyrics"
                    n = SongLyrics(s, sel)
                    Changed
                    status = LTRIM$(STR$(n)) + " notes got lyrics: " + SingSplit$(s)
                CASE "folder"
                    bankDir = s: RefreshBank
                CASE "import"
                    ImportWav s
            END SELECT
        CASE ELSE
            IF ctrl AND (k = 118 OR k = 86 OR k = 22) THEN
                promptBuf = promptBuf + OneLine$(_CLIPBOARD$)
            ELSEIF TypedChar(k) >= 32 THEN
                promptBuf = promptBuf + U8$(TypedChar(k))
            END IF
    END SELECT
END SUB

SUB OpenSong (file AS STRING)
    DIM old AS STRING, ok AS LONG
    StopPlay
    old = SongText$
    IF SongLoad(file) THEN
        fileName = file: status = "Opened " + file: sel = 0: dirty = 0: planned = 0
        undoN = 0: PushUndo
        IF VoiceLabel$ = "bank" THEN bankDir = SongVoice$
    ELSE
        status = "Could not open " + file + ": " + SongError$
        ' the song that was open stays: a part of the other one must not be saved in its file
        ok = SongFromText(old): planned = 0
    END IF
END SUB

SUB Changed
    dirty = -1: planned = 0
    PushUndo
END SUB

SUB PushUndo
    DIM t AS STRING, i AS LONG
    t = SongText$
    IF undoN > 0 THEN
        IF undoText(undoN) = t THEN EXIT SUB
    END IF
    IF undoN = 60 THEN
        FOR i = 1 TO 59: undoText(i) = undoText(i + 1): NEXT
        undoN = 59
    END IF
    undoN = undoN + 1: undoText(undoN) = t
END SUB

SUB Undo
    DIM ok AS LONG
    IF undoN < 2 THEN status = "Nothing to undo.": EXIT SUB
    undoN = undoN - 1
    ok = SongFromText(undoText(undoN))
    IF sel > SongNoteCount THEN sel = 0
    planned = 0: dirty = -1: status = "Undone."
END SUB

' the note under the mouse, and whether it is at its right end
FUNCTION NoteAt& (x AS LONG, y AS LONG, edge AS LONG)
    DIM i AS LONG, x1 AS LONG, x2 AS LONG, y1 AS LONG
    edge = 0
    FOR i = SongNoteCount TO 1 STEP -1
        x1 = TickX(SongNoteStart(i)): x2 = TickX(SongNoteStart(i) + SongNoteLength(i))
        y1 = PitchY(SongNotePitch(i))
        IF x >= x1 AND x <= x2 AND y >= y1 AND y < y1 + rowH THEN
            IF x >= x2 - 6 THEN edge = -1
            NoteAt& = i: EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

FUNCTION Snap& (t AS DOUBLE)
    DIM v AS LONG
    v = INT(t / snapT) * snapT
    IF v < 0 THEN v = 0
    Snap& = v
END FUNCTION

SUB MouseDown (b AS LONG)
    DIM i AS LONG, edge AS LONG, t AS LONG, p AS LONG, n AS LONG, y0 AS LONG
    IF promptOn THEN EXIT SUB
    IF helpOn THEN helpOn = 0: EXIT SUB
    IF editing THEN SongSetLyric sel, editBuf: editing = 0: Changed
    IF b = 1 AND my < TOPY THEN ToolbarClick: EXIT SUB
    y0 = RollBottom
    IF my >= y0 THEN
        IF b = 1 THEN
            IF bankOn THEN BankClick ELSE PanelClick
        END IF
        EXIT SUB
    END IF
    IF mx < KEYW THEN EXIT SUB
    IF my < TOPY + RULERH THEN
        cursorTick = Snap(XTick(mx)): EXIT SUB
    END IF
    i = NoteAt(mx, my, edge)
    IF b = 2 THEN
        IF i THEN SongDeleteNote i: sel = 0: Changed
        EXIT SUB
    END IF
    IF i THEN
        IF i = clickNote AND TIMER(.001) - clickT < .35 AND TIMER(.001) >= clickT THEN
            sel = i: StartEdit: clickNote = 0: EXIT SUB
        END IF
        clickNote = i: clickT = TIMER(.001)
        sel = i: dragNote = i: dragMoved = 0
        IF edge THEN
            dragMode = 2
        ELSE
            dragMode = 1
            dragDT = Snap(XTick(mx)) - SongNoteStart(i)
            dragDP = 0
        END IF
    ELSE
        t = Snap(XTick(mx)): p = YPitch(my)
        n = SongAddNote(t, lastLen, p, "a")
        sel = n: dragNote = n: dragMode = 2: dragMoved = -1
        status = "A new note. Drag to make it longer; double-click to type its lyric."
    END IF
END SUB

SUB MouseDrag
    DIM t AS LONG, p AS LONG, ln AS LONG
    IF dragMode = 0 OR dragNote < 1 OR dragNote > SongNoteCount THEN EXIT SUB
    IF dragMode = 1 THEN
        t = Snap(XTick(mx)) - dragDT
        IF t < 0 THEN t = 0
        p = YPitch(my)
        IF t <> SongNoteStart(dragNote) OR p <> SongNotePitch(dragNote) THEN
            SongSetNote dragNote, t, SongNoteLength(dragNote), p: dragMoved = -1: planned = 0
        END IF
    ELSEIF dragMode = 2 THEN
        ln = Snap(XTick(mx) + snapT \ 2) - SongNoteStart(dragNote)
        IF ln < snapT THEN ln = snapT
        IF ln <> SongNoteLength(dragNote) THEN
            SongSetNote dragNote, SongNoteStart(dragNote), ln, SongNotePitch(dragNote): dragMoved = -1: planned = 0
            lastLen = ln
        END IF
    END IF
END SUB

SUB MouseUp
    IF dragMode <> 0 AND dragMoved THEN Changed
    dragMode = 0: dragNote = 0
END SUB

SUB ToolbarClick
    DIM v AS STRING
    IF Hit(8, 9, 50) THEN StopPlay: SongNew: fileName = "song.lvx": sel = 0: Changed: status = "A new song."
    IF Hit(62, 9, 50) THEN AskFile "Open a song (.lvx project or a script):", fileName, "open"
    IF Hit(116, 9, 50) THEN AskFile "Save the song as:", fileName, "save"
    IF Hit(170, 9, 64) THEN AskFile "Export a WAV file:", WavName$, "export"
    IF Hit(246, 9, 60) THEN
        IF playing THEN StopPlay ELSE StartPlay
    END IF
    IF Hit(318, 9, 22) THEN SongTempo SongTempoBpm(0) - 5: Changed
    IF Hit(408, 9, 22) THEN SongTempo SongTempoBpm(0) + 5: Changed
    IF Hit(442, 9, 130) THEN
        v = VoiceLabel$
        SELECT CASE v
            CASE "female": SongSetVoice "male"
            CASE "male": SongSetVoice "child"
            CASE "child"
                IF _FILEEXISTS(bankDir + "/voice.txt") THEN SongSetVoice bankDir ELSE SongSetVoice "female"
            CASE ELSE: SongSetVoice "female"
        END SELECT
        Changed
        status = "Voice: " + SongVoice$
    END IF
    IF Hit(580, 9, 80) THEN
        SELECT CASE snapT
            CASE 480: snapT = 240
            CASE 240: snapT = 120
            CASE 120: snapT = 60
            CASE ELSE: snapT = 480
        END SELECT
    END IF
    IF Hit(668, 9, 30) THEN Zoom -1
    IF Hit(700, 9, 30) THEN Zoom 1
    IF Hit(742, 9, 60) THEN bankOn = NOT bankOn: IF bankOn THEN RefreshBank
    IF Hit(810, 9, 60) THEN AskLyrics
    IF Hit(878, 9, 40) THEN helpOn = NOT helpOn
END SUB

SUB PanelClick
    DIM y0 AS LONG, k AS LONG, x AS LONG, y AS LONG, v AS SINGLE, nm AS STRING
    y0 = RollBottom
    IF sel >= 1 AND sel <= SongNoteCount THEN
        IF mx >= 70 AND mx < 330 AND my >= y0 + 28 AND my < y0 + 50 THEN StartEdit: EXIT SUB
        FOR k = 1 TO 6
            x = 12 + ((k - 1) MOD 3) * 300: y = y0 + 84 + ((k - 1) \ 3) * 32
            nm = ParamName$(k)
            v = SongNoteParam(sel, nm)
            IF Hit(x + 150, y, 24) THEN
                IF nm = "vib" AND v <= 0 THEN v = -1 ELSE v = v - ParamStep(k)
                SongSetParam sel, nm, v: Changed
            END IF
            IF Hit(x + 240, y, 24) THEN
                IF nm = "vib" AND v < 0 THEN v = 0 ELSE v = v + ParamStep(k)
                SongSetParam sel, nm, v: Changed
            END IF
        NEXT
    END IF
    x = 920
    IF Hit(x + 70, y0 + 30, 24) THEN VoiceSet "gender", VoiceGet("gender") - .05: Changed
    IF Hit(x + 150, y0 + 30, 24) THEN VoiceSet "gender", VoiceGet("gender") + .05: Changed
    IF Hit(x + 70, y0 + 62, 24) THEN
        v = VoiceGet("breath")
        IF v <= 0 THEN v = -1 ELSE v = v - .1
        VoiceSet "breath", v: Changed
    END IF
    IF Hit(x + 150, y0 + 62, 24) THEN
        v = VoiceGet("breath")
        IF v < 0 THEN v = 0 ELSE v = v + .1
        VoiceSet "breath", v: Changed
    END IF
END SUB

'-------------------------------------------------------------------------------
' The voicebank helper
'-------------------------------------------------------------------------------

SUB RefreshBank
    bankList = VoiceBankNeeded$
    IF bankPick > WordCount(bankList) THEN bankPick = 0
END SUB

SUB BankClick
    DIM y0 AS LONG, i AS LONG, x AS LONG, y AS LONG, n AS LONG
    y0 = RollBottom
    IF Hit(12, y0 + 30, 70) THEN AskFile "Voicebank folder:", bankDir, "folder": EXIT SUB
    IF Hit(88, y0 + 30, 110) THEN
        VoiceBankWriteList bankDir, bankList
        IF SongError$ <> "" THEN status = SongError$: EXIT SUB
        status = "Wrote " + bankDir + "/reclist.txt: record these syllables, one WAV file each, named like ka.wav (kE_.wav for kE)"
        EXIT SUB
    END IF
    IF Hit(204, y0 + 30, 110) THEN
        IF bankPick = 0 THEN status = "First click the syllable the file is for.": EXIT SUB
        AskFile "WAV file for " + WordOf$(bankList, bankPick) + ":", "", "import": EXIT SUB
    END IF
    IF Hit(320, y0 + 30, 90) THEN
        VoiceBankWriteList bankDir, bankList
        IF SongError$ <> "" THEN status = SongError$: EXIT SUB
        n = VoiceBankAnalyze(bankDir)
        IF SongError$ <> "" THEN status = SongError$: EXIT SUB
        status = LTRIM$(STR$(n)) + " new samples got their timing in " + bankDir + "/voice.txt"
        EXIT SUB
    END IF
    IF Hit(416, y0 + 30, 120) THEN
        IF VoiceBankLoad(bankDir) THEN
            SongSetVoice bankDir: Changed: status = "Singing with " + bankDir + " (" + LTRIM$(STR$(VoiceBankCount)) + " samples). Missing: " + VoiceBankMissing$(bankDir)
        ELSE
            status = SongError$
        END IF
        EXIT SUB
    END IF
    IF Hit(542, y0 + 30, 120) THEN SongSetVoice "female": Changed: status = "The built-in voice.": EXIT SUB
    x = 12: y = y0 + 66
    FOR i = 1 TO 200
        IF WordOf$(bankList, i) = "" THEN EXIT FOR
        IF mx >= x AND mx <= x + 66 AND my >= y AND my <= y + 20 THEN bankPick = i: EXIT SUB
        x = x + 70
        IF x > SW - 80 THEN x = 12: y = y + 24
    NEXT
END SUB

' Puts a WAV file into the voicebank folder: for the chosen syllable, or for
' the syllable its name says (ka.wav).
SUB ImportWav (file AS STRING)
    DIM a AS STRING, b AS STRING, i AS LONG
    IF bankPick > 0 THEN
        a = WordOf$(bankList, bankPick)
    ELSE
        b = file
        FOR i = LEN(b) TO 1 STEP -1
            IF MID$(b, i, 1) = "/" OR MID$(b, i, 1) = "\" THEN b = MID$(b, i + 1): EXIT FOR
        NEXT
        IF LCASE$(RIGHT$(b, 4)) = ".wav" THEN b = LEFT$(b, LEN(b) - 4)
        ' "_" after a capital letter is only for the file name (kE_.wav is kE)
        FOR i = LEN(b) TO 2 STEP -1
            IF MID$(b, i, 1) = "_" AND MID$(b, i - 1, 1) >= "A" AND MID$(b, i - 1, 1) <= "Z" THEN b = LEFT$(b, i - 1) + MID$(b, i + 1)
        NEXT
        a = b
    END IF
    IF a = "" THEN status = "Which syllable is it? Click one first.": EXIT SUB
    IF VoiceBankAddSample(bankDir, a, file) THEN
        status = "Put " + file + " into " + bankDir + " as " + a
        bankPick = 0
    ELSE
        status = SongError$
    END IF
END SUB

'-------------------------------------------------------------------------------
' Playing
'-------------------------------------------------------------------------------

SUB StartPlay
    DIM f AS STRING, n AS LONG
    StopPlay
    IF SongNoteCount = 0 THEN status = "There are no notes to sing.": EXIT SUB
    status = "Singing...": DrawAll: _DISPLAY
    n = SingRender
    f = _DIR$("temp") + "lyricvox-play.wav"
    SingSaveWavFrom f, SongSeconds(cursorTick)
    snd = _SNDOPEN(f)
    IF snd > 0 THEN
        _SNDPLAY snd
        playing = -1: playT0 = TIMER(.001): playFrom = SongSeconds(cursorTick)
        status = "Playing. Space stops."
        IF SingMissing$ <> "" THEN status = status + "  No sample for: " + SingMissing$
    ELSE
        status = "Could not play the sound; Export writes it to a file."
    END IF
END SUB

SUB StopPlay
    IF snd > 0 THEN
        _SNDSTOP snd
        _SNDCLOSE snd
        snd = 0
    END IF
    IF playing THEN status = ""
    playing = 0
END SUB
