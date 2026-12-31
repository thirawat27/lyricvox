' lyricvox studio: a piano roll for singing. Draw notes with the mouse, type a
' lyric under each one (Thai, kana or romaji), press Space to hear it. The window
' is made with formkit; only the piano roll is drawn here.
'
'   qbit install lyricvox formkit
'   qb run examples/studio.bas [song.lvx]
'
' F1 shows how the mouse and the keys work.
' Files: Open reads projects, scripts, MIDI, UST and MusicXML; Export writes
' WAV, MIDI and lyrics with times (LRC, SRT). Drop a song on the window to open
' it, a WAV file to put it in the voicebank (or behind the song, when the Tracks
' page is open).
' Options: --bank folder (opens the Bank page), --tracks (the Tracks page),
' --light (light colours), --shot picture.ppm (draws the window, saves the
' picture and ends).
' The studio keeps its settings, the last songs and a copy of unsaved work in a
' folder of its own: LYRICVOX_STUDIO_HOME, or lyricvox-studio in the settings
' folder of the system.

'$IMPORT:'lyricvox_files'
'$IMPORT:'lyricvox_edit'
'$IMPORT:'formkit'

CONST KEYW = 56 ' the keyboard at the left of the roll
CONST RULERH = 20 ' bar numbers
CONST NOTEPAGE = 1, TRACKPAGE = 2, BANKPAGE = 3
CONST Songs = "*.lvx;*.txt;*.mid;*.midi;*.ust;*.musicxml;*.xml"

' the roll: an image, its size, what it shows
DIM SHARED roll AS LONG, rollW AS LONG, rollH AS LONG, rx AS LONG, ry AS LONG
DIM SHARED pxTick AS DOUBLE, scrollTick AS DOUBLE, topPitch AS LONG, rowH AS LONG, snapT AS LONG, lastLen AS LONG
' the mouse on the roll
DIM SHARED mx AS LONG, my AS LONG, wasDown AS LONG, wasRight AS LONG, ctrl AS LONG, shift AS LONG
DIM SHARED dragMode AS LONG, dragDT AS LONG, dragNote AS LONG, dragMoved AS LONG, clickT AS DOUBLE, clickNote AS LONG
DIM SHARED boxOn AS LONG, boxX AS LONG, boxY AS LONG
' the chosen notes; sel is the one the page shows
DIM SHARED sel AS LONG
REDIM SHARED picked(1 TO 64) AS LONG, dragS(1 TO 64) AS LONG, dragP(1 TO 64) AS LONG
' typing a lyric: fresh until the first letter, which takes the place of the old one
DIM SHARED editing AS LONG, editBuf AS STRING, editFresh AS LONG, wantEdit AS LONG, wantRoll AS LONG, typing AS LONG
' playing; what is done after the next frame ("play", or a file to export)
DIM SHARED cursorTick AS LONG, playing AS LONG, playT0 AS DOUBLE, playFrom AS DOUBLE, playLen AS DOUBLE, snd AS LONG
DIM SHARED loopA AS LONG, loopB AS LONG, loopOn AS LONG, job AS STRING, jobWait AS LONG
' the song
DIM SHARED fileName AS STRING, named AS LONG, status AS STRING, dirty AS LONG, later AS LONG, planned AS LONG, planT AS DOUBLE, planTook AS DOUBLE, titleWas AS STRING
DIM SHARED undoN AS LONG, undoText(1 TO 60) AS STRING, redoN AS LONG, redoText(1 TO 60) AS STRING, savedText AS STRING
DIM SHARED page AS LONG, bankDir AS STRING, bankList AS STRING, bankPick AS LONG
' settings
DIM SHARED homeDir AS STRING, recentN AS LONG, recentFile(1 TO 8) AS STRING, autoT AS DOUBLE, autoText AS STRING
DIM SHARED lightOn AS LONG, shotFile AS STRING
' the copied notes
TYPE CopyT
    start AS LONG
    length AS LONG
    pitch AS LONG
    lyric AS STRING
    loud AS STRING
    tune AS STRING
    vel AS SINGLE
    vib AS SINGLE
    rate AS SINGLE
    delay AS SINGLE
    port AS SINGLE
    bend AS SINGLE
END TYPE
DIM SHARED clipN AS LONG
REDIM SHARED clip(1 TO 1) AS CopyT

pxTick = .1: topPitch = 73: rowH = 20: snapT = 120: lastLen = 480: page = NOTEPAGE
bankDir = "voicebank"
Form "lyricvox studio", 1200, 740
FormResizable
FormStyle "*", "round:4"
FormNewIcon "slower", "3 8 13 8": FormNewIcon "faster", "3 8 13 8|8 3 8 13"
FormNewIcon "wide", "o 7 7 5|11 11 14 14|5 7 9 7|7 5 7 9": FormNewIcon "narrow", "o 7 7 5|11 11 14 14|5 7 9 7"
_ACCEPTFILEDROP ON
SongNew
ReadSettings

DIM a AS STRING, i AS LONG
FOR i = 1 TO _COMMANDCOUNT - 1
    IF COMMAND$(i) = "--shot" THEN shotFile = COMMAND$(i + 1): FormAnimate 0
NEXT
FOR i = 1 TO _COMMANDCOUNT
    a = COMMAND$(i)
    IF a = "--shot" AND i < _COMMANDCOUNT THEN
        i = i + 1
    ELSEIF a = "--bank" AND i < _COMMANDCOUNT THEN
        bankDir = COMMAND$(i + 1): i = i + 1: page = BANKPAGE
    ELSEIF a = "--tracks" THEN
        page = TRACKPAGE
    ELSEIF a = "--light" THEN
        lightOn = -1
    ELSEIF LEFT$(a, 2) <> "--" THEN
        OpenSong a
    END IF
NEXT
SetLook
IF fileName = "" THEN
    fileName = "song.lvx"
    SongScript "t110 l4 C4 la D4 la E4:2 la"
    IF status = "" THEN status = "A new song. Click the grid to add notes; F1 for help."
    Fresh
END IF
IF shotFile <> "" THEN PickOnly 1
IF page = BANKPAGE THEN RefreshBank
autoT = TIMER

DO WHILE FormOpen
    i = i + 1
    IF shotFile <> "" AND i > _COMMANDCOUNT + 5 THEN SaveShot shotFile: SYSTEM
    IF homeDir <> "" AND shotFile = "" AND titleWas = "" THEN AskRestore
    IF playing AND NOT loopOn THEN
        IF TIMER(.001) < playT0 THEN playT0 = playT0 - 86400
        IF _SNDPLAYING(snd) = 0 AND TIMER(.001) - playT0 > .3 THEN StopPlay
    END IF
    DroppedFiles
    Keys
    Menus
    Tools
    IF job <> "" THEN jobWait = jobWait - 1: IF jobWait < 0 THEN DoJob
    StatusBar status + "|" + Num$(SongNoteCount) + " notes|" + Num$(CLNG(SongLength * 10) / 10) + " s|" + Plain$(ShortName$(fileName) + MID$(" *", 1, -2 * dirty))
    RollBox
    typing = 0
    page = TabBar("Note|Tracks|Bank", page)
    IF IsChanged AND page = BANKPAGE THEN RefreshBank
    SELECT CASE page
        CASE NOTEPAGE: NotePart
        CASE TRACKPAGE: TrackPart
        CASE BANKPAGE: BankPart
    END SELECT
    IF later AND _MOUSEBUTTON(1) = 0 THEN Changed ' (a slider was let go)
    AutoSave 0
    ShowTitle
    ' (last, as a dialog too can end with the window being closed)
    IF FormClosing THEN
        IF NOT MayLeave THEN FormKeepOpen
    END IF
LOOP
StopPlay
DropAutoSave
' For tests: LYRICVOX_STUDIO_SHOT=file gets a picture of the last look,
' LYRICVOX_STUDIO_LOG=file the last status line and the song
IF ENVIRON$("LYRICVOX_STUDIO_SHOT") <> "" THEN SaveShot ENVIRON$("LYRICVOX_STUDIO_SHOT")
IF ENVIRON$("LYRICVOX_STUDIO_LOG") <> "" THEN
    i = FREEFILE
    OPEN ENVIRON$("LYRICVOX_STUDIO_LOG") FOR OUTPUT AS #i
    PRINT #i, status
    PRINT #i, SongText$;
    CLOSE #i
END IF
SYSTEM

'-------------------------------------------------------------------------------
' Words and looks
'-------------------------------------------------------------------------------

FUNCTION Num$ (v AS DOUBLE)
    Num$ = LTRIM$(STR$(v))
END FUNCTION

' -1 when the window is narrow: fewer words, more rows.
FUNCTION Narrow&
    Narrow& = (FormWidth < 1080)
END FUNCTION

FUNCTION Least& (a AS LONG, b AS LONG)
    IF a < b THEN Least& = a ELSE Least& = b
END FUNCTION

FUNCTION Clamp& (v AS LONG, a AS LONG, b AS LONG)
    Clamp& = v
    IF v < a THEN Clamp& = a
    IF v > b THEN Clamp& = b
END FUNCTION

' s without the signs that part the items of formkit's lists.
FUNCTION Plain$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    r = s
    FOR i = 1 TO LEN(r)
        IF INSTR("|,=:", MID$(r, i, 1)) THEN MID$(r, i, 1) = " "
    NEXT
    Plain$ = r
END FUNCTION

' The words of the tool bar, and the colours.
SUB SetLook
    ' the tips of the tool bar are the names of its signs
    FormWord "Download", "Export": FormWord "Refresh", "Loop": FormWord "Edit", "Lyrics": FormWord "Narrow", "Zoom out": FormWord "Wide", "Zoom in"
    IF lightOn THEN FormTheme "light" ELSE FormTheme "dark"
END SUB

' A colour of the roll, for dark and for light.
FUNCTION Paint~& (nm AS STRING)
    SELECT CASE nm
        CASE "black": Paint~& = Pick2~&(_RGB32(22, 27, 54), _RGB32(228, 232, 242))
        CASE "white": Paint~& = Pick2~&(_RGB32(29, 35, 68), _RGB32(246, 248, 252))
        CASE "line": Paint~& = Pick2~&(_RGB32(18, 22, 46), _RGB32(214, 220, 234))
        CASE "beat": Paint~& = Pick2~&(_RGB32(42, 50, 90), _RGB32(212, 218, 232))
        CASE "bar": Paint~& = Pick2~&(_RGB32(84, 95, 150), _RGB32(150, 160, 190))
        CASE "mark": Paint~& = Pick2~&(_RGB32(50, 110, 95), _RGB32(170, 225, 205))
        CASE "note": Paint~& = Pick2~&(_RGB32(90, 160, 230), _RGB32(120, 180, 240))
        CASE "pick": Paint~& = Pick2~&(_RGB32(160, 230, 255), _RGB32(255, 205, 110))
        CASE "other": Paint~& = Pick2~&(_RGB32(78, 88, 122), _RGB32(190, 197, 214))
        CASE "tune": Paint~& = Pick2~&(_RGB32(255, 200, 90), _RGB32(205, 95, 0))
        CASE ELSE: Paint~& = FormColor("ink")
    END SELECT
END FUNCTION

FUNCTION Pick2~& (dark AS _UNSIGNED LONG, light AS _UNSIGNED LONG)
    IF lightOn THEN Pick2~& = light ELSE Pick2~& = dark
END FUNCTION

' A lyric as the roll shows it: in romaji when the computer has no font for its kana.
FUNCTION Shown$ (s AS STRING)
    IF FormCanShow(s) THEN Shown$ = s ELSE Shown$ = "(" + SingAlias$(s) + ")"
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

'-------------------------------------------------------------------------------
' Menus, tools, keys
'-------------------------------------------------------------------------------

SUB Keys
    ctrl = (_KEYDOWN(100305) OR _KEYDOWN(100306) OR _KEYDOWN(100309) OR _KEYDOWN(100310))
    shift = (_KEYDOWN(100303) OR _KEYDOWN(100304))
    IF FormKey("F1") THEN ShowHelp
    IF editing THEN
        IF FormKey("Esc") THEN editing = 0: wantRoll = -1: status = ""
        IF FormKey("Tab") THEN EndEdit: SelectNext: IF sel > 0 THEN StartEdit
        IF editFresh THEN IF FormKey("Backspace") THEN editFresh = 0
        EXIT SUB
    END IF
    IF typing THEN EXIT SUB
    IF FormKey("Space") THEN PlayOrStop
    IF FormKey("Enter") OR FormKey("F2") THEN IF sel > 0 THEN StartEdit
    IF FormKey("Tab") THEN SelectNext: IF sel > 0 THEN StartEdit
    IF FormKey("Del") OR FormKey("Backspace") THEN DeletePicked
    IF FormKey("Up") THEN Transpose 1
    IF FormKey("Down") THEN Transpose -1
    IF FormKey("Shift+Up") THEN Transpose 12
    IF FormKey("Shift+Down") THEN Transpose -12
    IF FormKey("Left") THEN Nudge -1
    IF FormKey("Right") THEN Nudge 1
    IF FormKey("Home") THEN cursorTick = 0: scrollTick = 0
    IF FormKey("+") OR FormKey("=") THEN Zoom 1
    IF FormKey("-") THEN Zoom -1
    IF FormKey("Esc") THEN PickNone
    IF FormKey("Ctrl+Shift+Z") THEN Redo
END SUB

' A menu: "id;text;key" parted by |; the id of what was chosen goes to
' chosen, and the text for MenuBar comes back.
FUNCTION MenuText$ (title AS STRING, items AS STRING, got AS STRING, chosen AS STRING)
    DIM i AS LONG, one AS STRING, r AS STRING, nm AS STRING, p AS LONG, k AS LONG
    r = title + ":"
    DO
        i = i + 1: one = Part$(items, i)
        IF one = "" THEN EXIT DO
        IF i > 1 THEN r = r + ","
        IF one = "-" THEN
            r = r + "-"
        ELSE
            p = INSTR(one, ";"): k = INSTR(p + 1, one, ";")
            nm = MID$(one, p + 1, k - p - 1)
            r = r + nm
            ' (while a text is typed its box has Ctrl+C and the others)
            IF k < LEN(one) AND NOT (typing OR editing) THEN r = r + "=" + MID$(one, k + 1)
            IF got = title + ":" + nm THEN chosen = LEFT$(one, p - 1)
        END IF
    LOOP
    MenuText$ = r
END FUNCTION

SUB Menus
    DIM got AS STRING, id AS STRING, all AS STRING, i AS LONG, turn AS LONG, last AS STRING
    ' the first turn makes the text of the bar, the second finds what was chosen
    FOR i = 1 TO recentN: last = last + "|last" + Num$(i) + ";" + Num$(i) + " " + Plain$(ShortName$(recentFile(i))) + ";": NEXT
    IF last = "" THEN last = "|none;none yet;"
    FOR turn = 1 TO 2
        all = MenuText$("File", "new;New;Ctrl+N|open;Open...;Ctrl+O|save;Save;Ctrl+S|saveas;Save as...;Ctrl+Shift+S|export;Export...;Ctrl+E|-|exit;Exit;", got, id)
        all = all + "|" + MenuText$("Last songs", MID$(last, 2), got, id)
        all = all + "|" + MenuText$("Edit", "undo;Undo;Ctrl+Z|redo;Redo;Ctrl+Y|-|cut;Cut;Ctrl+X|copy;Copy;Ctrl+C|paste;Paste;Ctrl+V|again;Duplicate;Ctrl+D|all;Select all;Ctrl+A|grid;Quantize;Ctrl+Q|-|delete;Delete;", got, id)
        all = all + "|" + MenuText$("Song", "lyrics;Lyrics...;Ctrl+L|tempo;Tempo from here...;Ctrl+T|meter;Time signature...;Ctrl+M|section;Section...;Ctrl+K|-|check;Check the song;", got, id)
        all = all + "|" + MenuText$("View", "wide;Zoom in;|narrow;Zoom out;|-|look;" + MID$("Light coloursDark colours", 1 - 13 * lightOn, 13 + lightOn) + ";", got, id)
        all = all + "|" + MenuText$("Help", "help;Mouse and keys (F1);", got, id)
        IF turn = 1 THEN got = MenuBar(all): IF got = "" THEN EXIT SUB
    NEXT
    Act id
END SUB

SUB Act (id AS STRING)
    IF editing THEN EndEdit
    wantRoll = -1
    SELECT CASE id
        CASE "new"
            IF MayLeave THEN
                StopPlay: SongNew: fileName = "song.lvx": named = 0: loopA = 0: loopB = 0: cursorTick = 0
                Fresh: status = "A new song."
                DropAutoSave
            END IF
        CASE "open"
            IF MayLeave THEN
                id = OpenBox$("Open a song", Songs, FolderOf$(fileName))
                IF id <> "" THEN OpenSong id
            END IF
        CASE "save": IF named THEN SaveTo fileName ELSE AskSave
        CASE "saveas": AskSave
        CASE "export": AskExport
        CASE "exit": FormClose
        CASE "undo": Undo
        CASE "redo": Redo
        CASE "cut": CopyNotes: DeletePicked
        CASE "copy": CopyNotes
        CASE "paste": PasteNotes cursorTick, -1
        CASE "again": Duplicate
        CASE "all": PickTrack
        CASE "grid": QuantizeNotes
        CASE "delete": DeletePicked
        CASE "lyrics": AskLyrics
        CASE "tempo": AskTempo
        CASE "meter": AskMeter
        CASE "section": AskSection
        CASE "check": CheckSong
        CASE "wide": Zoom 1
        CASE "narrow": Zoom -1
        CASE "look": lightOn = NOT lightOn: SetLook: WriteSettings ""
        CASE "help": ShowHelp
        CASE ELSE
            IF LEFT$(id, 4) = "last" THEN IF MayLeave THEN OpenSong recentFile(VAL(MID$(id, 5)))
    END SELECT
END SUB

SUB Tools
    DIM got AS STRING, bpm AS STRING, met AS STRING, voc AS STRING, snp AS STRING, ply AS STRING, lp AS STRING, wrd AS STRING
    bpm = Num$(CLNG(SongTempoBpm(cursorTick) * 10) / 10) + " bpm": met = MeterText$(cursorTick)
    voc = "Voice " + VoiceKind$(SongTrackVoice$(SongTrackNow)): snp = "Snap 1/" + Num$(1920 \ snapT)
    IF playing THEN ply = "Stop" ELSE ply = "Play"
    IF loopOn THEN lp = "Loop is on" ELSE lp = "Loop"
    wrd = "Lyrics"
    ' a narrow window has room for the signs alone
    IF Narrow THEN ply = "": lp = "": wrd = "": voc = VoiceKind$(SongTrackVoice$(SongTrackNow)): snp = "1/" + Num$(1920 \ snapT)
    got = ToolBar("new:|open:|save:|download:|-|undo:|redo:|-|" + Part$("play|stop", 1 - playing) + ":" + ply + "|refresh:" + lp + "|-|slower:|" + bpm + "|faster:|" + met + "|-|user:" + voc + "|-|" + snp + "|narrow:|wide:|-|edit:" + wrd)
    IF got = "" THEN EXIT SUB
    wantRoll = -1
    SELECT CASE got
        CASE "new", "open", "save", "undo", "redo", "wide", "narrow": Act got
        CASE "download": Act "export"
        CASE ply, "play", "stop": PlayOrStop
        CASE lp, "refresh": StopPlay: loopOn = NOT loopOn
        CASE "slower": StepTempo -5
        CASE "faster": StepTempo 5
        CASE bpm: Act "tempo"
        CASE met: Act "meter"
        CASE voc: NextVoice SongTrackNow
        CASE snp: snapT = snapT \ 2: IF snapT < 60 THEN snapT = 480
        CASE ELSE: Act "lyrics"
    END SELECT
END SUB

SUB DroppedFiles
    DIM i AS LONG, f AS STRING, n AS LONG
    n = _TOTALDROPPEDFILES
    IF n = 0 THEN EXIT SUB
    REDIM names(1 TO n) AS STRING
    FOR i = 1 TO n: names(i) = _DROPPEDFILE$(i): NEXT
    _FINISHDROP
    ' WAV files go into the voicebank (or behind the song), other files are opened
    FOR i = 1 TO n
        f = names(i)
        IF LCASE$(RIGHT$(f, 4)) <> ".wav" THEN
            IF MayLeave THEN OpenSong f
        ELSEIF page = TRACKPAGE THEN
            SetBacking f
        ELSE
            ImportWav f
        END IF
    NEXT
END SUB

SUB ShowHelp
    DIM s AS STRING, i AS LONG
    s = "Click the grid: a new note (drag: longer). Drag a note: move it; its right end: length. Right-click: delete.|"
    s = s + "Shift+drag: a box around many notes. Ctrl+click: one more. Ctrl+A: the whole track. Esc: none.|"
    s = s + "Ctrl+C, Ctrl+X, Ctrl+V: copy, cut, paste at the red line. Ctrl+D: once more behind them. Del: delete.|"
    s = s + "Ctrl+Z: undo. Ctrl+Y: redo. Ctrl+Q: put the notes on the grid (Snap).|"
    s = s + "Up/Down: a semitone (Shift: an octave). Left/Right: a step.|"
    s = s + "Double-click, Enter or F2: type a lyric (Tab: on to the next note); ~ holds the vowel before.|"
    s = s + "Ctrl+L: a whole line of lyrics, split over the notes from the chosen one on.|"
    s = s + "Space: play from the red line (click the bar numbers to move it). Home: back to the start.|"
    s = s + "Drag over the bar numbers: mark a part. Loop: play it (or the chosen notes) over and over.|"
    s = s + "Ctrl+T: tempo from the red line on. Ctrl+M: time signature. Ctrl+K: name of a section.|"
    s = s + "Open reads .lvx .mid .ust .musicxml; Export writes .wav .mid .lrc .srt .txt.|"
    s = s + "Tracks: several voices, volume, left and right, harmony, a backing file, count-in, metronome.|"
    s = s + "Bank: sing with your own recordings (a folder of WAV files, one per syllable).|"
    s = s + "Wheel: up/down. Shift+wheel: sideways. Ctrl+wheel, + and -: zoom. Orange line: the pitch the voice sings."
    DO WHILE DialogOpen("lyricvox studio", Least(FormWidth - 40, 860), Least(FormHeight - 40, 600))
        ScrollBox SpaceBelow
        FOR i = 1 TO 14: Paragraph Part$(s, i): NEXT
        ScrollEnd
        IF FormKey("F1") THEN DialogClose
    LOOP
END SUB

'-------------------------------------------------------------------------------
' The piano roll
'-------------------------------------------------------------------------------

FUNCTION TickX& (t AS DOUBLE)
    TickX& = KEYW + CLNG((t - scrollTick) * pxTick)
END FUNCTION

FUNCTION XTick# (x AS LONG)
    XTick# = (x - KEYW) / pxTick + scrollTick
END FUNCTION

FUNCTION PitchY& (p AS DOUBLE)
    PitchY& = RULERH + CLNG((topPitch - p) * rowH)
END FUNCTION

FUNCTION YPitch& (y AS LONG)
    YPitch& = topPitch - INT((y - RULERH) / rowH)
END FUNCTION

FUNCTION IsBlack& (p AS LONG)
    SELECT CASE p MOD 12
        CASE 1, 3, 6, 8, 10: IsBlack& = -1
    END SELECT
END FUNCTION

FUNCTION MeterText$ (tick AS LONG)
    MeterText$ = Num$(SongMeterBeats(tick)) + "/" + Num$(SongMeterUnit(tick))
END FUNCTION

' The roll as a widget: its place in the window, the mouse, the picture.
SUB RollBox
    DIM h AS LONG, down AS LONG, right1 AS LONG, over AS LONG, ok AS LONG
    h = Clamp(SpaceBelow - 212 + 50 * Narrow, 100, 4000)
    ok = CustomBox("roll", FormWidth - 32, h)
    rx = WidgetX: ry = WidgetY: over = IsHovered: down = IsPressed
    ' the keys belong to the roll, unless a text is typed
    IF wantRoll OR NOT (typing OR editing) THEN SetFocus: wantRoll = 0
    IF WidgetWidth <> rollW OR h <> rollH THEN
        IF roll < -1 THEN _FREEIMAGE roll
        rollW = WidgetWidth: rollH = h: roll = _NEWIMAGE(rollW, rollH, 32)
    END IF
    mx = _MOUSEX - rx: my = _MOUSEY - ry
    TurnWheel WidgetWheel
    IF down AND NOT wasDown THEN RollDown
    IF down AND wasDown THEN RollDrag
    IF NOT down AND wasDown THEN RollUp
    right1 = _MOUSEBUTTON(2)
    IF right1 AND NOT wasRight AND over AND mx >= KEYW AND my >= RULERH THEN
        IF editing THEN EndEdit
        ok = NoteAt(mx, my, h)
        IF ok THEN SongDeleteNote ok: PickNone: Changed
    END IF
    wasDown = down: wasRight = right1
    FormDrawOn roll
    DrawRoll
    FormDrawOff
    _PUTIMAGE (rx, ry), roll
END SUB

' The wheel over the roll: up and down, with Shift sideways, with Ctrl zoom.
SUB TurnWheel (w AS LONG)
    IF w = 0 THEN EXIT SUB
    IF ctrl THEN
        Zoom -w
    ELSEIF shift THEN
        scrollTick = scrollTick + w * 240
        IF scrollTick < 0 THEN scrollTick = 0
    ELSE
        topPitch = Clamp(topPitch - w * 2, 30, 108)
    END IF
END SUB

SUB DrawRoll
    DIM p AS LONG, y AS LONG, x AS LONG, t AS LONG, i AS LONG, x1 AS LONG, x2 AS LONG, y1 AS LONG, k AS LONG, w AS LONG
    DIM s AS STRING, lx AS LONG, ly AS LONG, cur AS DOUBLE, first AS LONG, soft AS _UNSIGNED LONG
    DIM a AS DOUBLE, b AS DOUBLE, n AS LONG, now AS LONG
    soft = FormColor("muted")
    CLS , FormColor("face")
    ' rows
    FOR p = topPitch TO topPitch - rollH \ rowH - 1 STEP -1
        y = PitchY(p)
        IF IsBlack(p) THEN LINE (KEYW, y)-(rollW, y + rowH - 1), Paint("black"), BF ELSE LINE (KEYW, y)-(rollW, y + rowH - 1), Paint("white"), BF
        LINE (KEYW, y + rowH - 1)-(rollW, y + rowH - 1), Paint("line")
        IF IsBlack(p) THEN LINE (0, y)-(KEYW - 2, y + rowH - 2), _RGB32(40, 40, 46), BF ELSE LINE (0, y)-(KEYW - 2, y + rowH - 2), _RGB32(226, 226, 232), BF
        IF p MOD 12 = 0 THEN FormText 6, y + rowH \ 2, SongPitchName$(p), _RGB32(60, 60, 80), "small"
    NEXT
    LINE (0, 0)-(rollW, RULERH - 1), FormColor("face"), BF
    ' the marked part
    IF loopB > loopA THEN
        x1 = Clamp(TickX(loopA), KEYW, rollW): x2 = Clamp(TickX(loopB), KEYW, rollW)
        IF x2 > x1 THEN LINE (x1, 0)-(x2, RULERH - 1), Paint("mark"), BF: LINE (x1, RULERH)-(x2, rollH), _RGBA32(90, 200, 160, 30), BF
    END IF
    ' bars and beats
    k = SongBar(CLNG(scrollTick)): IF k < 1 THEN k = 1
    lx = -100
    DO
        t = SongBarTick(k)
        x = TickX(t)
        IF x > rollW THEN EXIT DO
        w = 1920 \ SongMeterUnit(t)
        FOR i = 1 TO SongMeterBeats(t) - 1
            x1 = TickX(t + i * w)
            IF t + i * w >= SongBarTick(k + 1) THEN EXIT FOR
            IF x1 >= KEYW AND w * pxTick >= 5 THEN LINE (x1, RULERH)-(x1, rollH), Paint("beat")
        NEXT
        IF x >= KEYW THEN
            LINE (x, RULERH)-(x, rollH), Paint("bar")
            IF x >= lx + 40 THEN
                s = Num$(k)
                IF k = 1 OR MeterText$(t) <> MeterText$(t - 1) THEN s = s + "  " + MeterText$(t)
                FormText x + 4, RULERH \ 2, s, soft, "small": lx = x + FormTextWidth(s, "small") - 20
            END IF
        END IF
        k = k + 1
    LOOP
    ' sections and tempo changes
    FOR i = 1 TO SongSectionCount
        x = TickX(SongSectionTick(i))
        IF x >= KEYW AND x < rollW THEN
            s = SongSectionName$(i)
            LINE (x, RULERH)-(x + FormTextWidth(s, "small") + 8, RULERH + 18), _RGB32(110, 90, 40), BF
            FormText x + 4, RULERH + 9, s, _RGB32(250, 235, 190), "small"
        END IF
    NEXT
    FOR i = 2 TO SongTempoCount
        x = TickX(SongTempoTick(i))
        IF x >= KEYW AND x < rollW THEN FormText x + 4, rollH - 10, Num$(SongTempoBpm(SongTempoTick(i))) + " bpm", Paint("tune"), "small"
    NEXT
    ' the pitch the voice sings
    ' (a long song takes a while: during a drag the line follows a little later)
    cur = TIMER(.001)
    IF NOT planned AND (dragMode = 0 OR cur < planT OR cur - planT > 4 * planTook) THEN
        SingPlan: planned = -1: planT = TIMER(.001): planTook = planT - cur
    END IF
    first = -1
    FOR x = KEYW TO rollW STEP 3
        cur = SingCurve(SongSeconds(CLNG(XTick(x))))
        y = PitchY(cur) + rowH \ 2
        IF cur > 0 AND y > RULERH THEN
            IF first = 0 THEN LINE (lx, ly)-(x, y), Paint("tune")
            lx = x: ly = y: first = 0
        ELSE
            first = -1
        END IF
    NEXT
    ' the notes of the other tracks, then those of this one
    ' (seen: the notes of this track that are in the picture)
    REDIM seen(1 TO SongNoteCount + 1) AS LONG
    k = 0: n = SongNoteCount: now = SongTrackNow
    a = scrollTick - 2 / pxTick: b = XTick(rollW) + 2 / pxTick: soft = Paint("other")
    FOR i = 1 TO n
        t = SongNoteStart(i)
        IF t <= b THEN
            IF t + SongNoteLength(i) >= a THEN
                x1 = TickX(t): x2 = TickX(t + SongNoteLength(i)): y1 = PitchY(SongNotePitch(i))
                IF x2 >= KEYW AND x1 <= rollW AND y1 >= RULERH AND y1 < rollH THEN
                    IF SongNoteTrack(i) = now THEN
                        k = k + 1: seen(k) = i
                    ELSE
                        LINE (Clamp(x1 + 1, KEYW, rollW), y1 + 4)-(x2 - 1, y1 + rowH - 5), soft, BF
                    END IF
                END IF
            END IF
        END IF
    NEXT
    n = k
    FOR k = 1 TO n
        i = seen(k)
        x1 = TickX(SongNoteStart(i)): x2 = TickX(SongNoteStart(i) + SongNoteLength(i)): y1 = PitchY(SongNotePitch(i))
        x = Clamp(x1 + 1, KEYW, rollW)
        IF IsPicked(i) THEN LINE (x, y1 + 1)-(x2 - 1, y1 + rowH - 2), Paint("pick"), BF ELSE LINE (x, y1 + 1)-(x2 - 1, y1 + rowH - 2), Paint("note"), BF
        LINE (x, y1 + 1)-(x2 - 1, y1 + rowH - 2), _RGB32(20, 40, 70), B
        IF SongNoteParam(i, "vib") > 0 OR (SongNoteParam(i, "vib") < 0 AND SongSeconds(SongNoteStart(i) + SongNoteLength(i)) - SongSeconds(SongNoteStart(i)) > .4) THEN LINE (x2 - 6, y1 + 3)-(x2 - 4, y1 + 5), _RGB32(20, 40, 70), BF
        s = SongNoteLyric(i)
        IF i = sel AND editing AND NOT editFresh THEN s = editBuf + "|"
        IF x1 >= KEYW THEN FormText x1 + 5, y1 + rowH \ 2, Shown$(s), _RGB32(10, 20, 40)
    NEXT
    IF boxOn THEN LINE (boxX, boxY)-(mx, my), _RGBA32(150, 200, 255, 50), BF: LINE (boxX, boxY)-(mx, my), _RGB32(150, 200, 255), B
    ' the play cursor
    cur = TIMER(.001) - playT0
    IF loopOn AND playLen > 0 THEN cur = cur - INT(cur / playLen) * playLen
    IF playing THEN cur = playFrom + cur ELSE cur = SongSeconds(cursorTick)
    x = TickX(SongTick(cur))
    IF x >= KEYW THEN LINE (x, 0)-(x, rollH), _RGB32(255, 90, 90)
END SUB

' the note under the mouse, and whether it is at its right end
FUNCTION NoteAt& (x AS LONG, y AS LONG, edge AS LONG)
    DIM i AS LONG, x1 AS LONG, x2 AS LONG, y1 AS LONG
    edge = 0
    FOR i = SongNoteCount TO 1 STEP -1
        x1 = TickX(SongNoteStart(i)): x2 = TickX(SongNoteStart(i) + SongNoteLength(i))
        y1 = PitchY(SongNotePitch(i))
        IF x >= x1 AND x <= x2 AND y >= y1 AND y < y1 + rowH AND SongNoteTrack(i) = SongTrackNow THEN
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

SUB Zoom (d AS LONG)
    IF d > 0 THEN pxTick = pxTick * 1.25 ELSE pxTick = pxTick / 1.25
    IF pxTick < .02 THEN pxTick = .02
    IF pxTick > .6 THEN pxTick = .6
END SUB

SUB RollDown
    DIM i AS LONG, edge AS LONG
    IF editing THEN EndEdit
    IF mx < KEYW THEN EXIT SUB
    IF my < RULERH THEN
        ' (dragging on marks a part)
        cursorTick = Snap(XTick(mx)): dragMode = 3: dragDT = cursorTick: loopA = 0: loopB = 0: EXIT SUB
    END IF
    i = NoteAt(mx, my, edge)
    IF ctrl AND i > 0 THEN PickMore i: EXIT SUB
    IF ctrl OR shift THEN boxOn = -1: boxX = mx: boxY = my: EXIT SUB
    IF i THEN
        IF i = clickNote AND TIMER(.001) - clickT < .35 AND TIMER(.001) >= clickT THEN
            PickOnly i: StartEdit: clickNote = 0: EXIT SUB
        END IF
        clickNote = i: clickT = TIMER(.001)
        IF IsPicked(i) THEN sel = i ELSE PickOnly i
        dragNote = i: dragMoved = 0
        KeepPlaces
        dragMode = 1: dragDT = Snap(XTick(mx)) - SongNoteStart(i)
        IF edge THEN dragMode = 2
    ELSE
        i = SongAddNote(Snap(XTick(mx)), lastLen, YPitch(my), "a")
        PickOnly i: dragNote = i: dragMode = 2: dragMoved = -1
        status = "A new note. Drag to make it longer; double-click to type its lyric."
    END IF
END SUB

' Where the chosen notes were when the mouse took them.
SUB KeepPlaces
    DIM i AS LONG
    REDIM dragS(1 TO SongNoteCount) AS LONG, dragP(1 TO SongNoteCount) AS LONG
    FOR i = 1 TO SongNoteCount: dragS(i) = SongNoteStart(i): dragP(i) = SongNotePitch(i): NEXT
END SUB

SUB RollDrag
    DIM t AS LONG, p AS LONG, ln AS LONG, i AS LONG
    IF dragMode = 3 THEN
        t = Snap(XTick(mx) + snapT \ 2)
        IF t < dragDT THEN loopA = t: loopB = dragDT ELSE loopA = dragDT: loopB = t
        EXIT SUB
    END IF
    IF dragMode = 0 OR dragNote < 1 OR dragNote > SongNoteCount THEN EXIT SUB
    IF dragMode = 1 THEN
        t = Snap(XTick(mx)) - dragDT
        p = YPitch(my)
        ' how far the chosen notes go: none before the start or out of the range
        t = t - dragS(dragNote): p = p - dragP(dragNote)
        FOR i = 1 TO SongNoteCount
            IF IsPicked(i) THEN
                IF dragS(i) + t < 0 THEN t = -dragS(i)
                p = Clamp(p, -dragP(i), 127 - dragP(i))
            END IF
        NEXT
        IF dragS(dragNote) + t <> SongNoteStart(dragNote) OR dragP(dragNote) + p <> SongNotePitch(dragNote) THEN
            FOR i = 1 TO SongNoteCount
                IF IsPicked(i) THEN SongSetNote i, dragS(i) + t, SongNoteLength(i), dragP(i) + p
            NEXT
            dragMoved = -1: planned = 0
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

SUB RollUp
    IF boxOn THEN boxOn = 0: PickBox boxX, boxY, mx, my
    IF (dragMode = 1 OR dragMode = 2) AND dragMoved THEN Changed
    ' a click on one of many chosen notes chooses that one alone
    IF dragMode = 1 AND NOT dragMoved AND PickedCount > 1 THEN PickOnly dragNote
    dragMode = 0: dragNote = 0
END SUB

'-------------------------------------------------------------------------------
' Notes
'-------------------------------------------------------------------------------

FUNCTION IsPicked& (i AS LONG)
    IF i >= 1 AND i <= UBOUND(picked) THEN IsPicked& = picked(i)
END FUNCTION

FUNCTION PickedCount&
    DIM i AS LONG, n AS LONG
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN n = n + 1
    NEXT
    PickedCount& = n
END FUNCTION

SUB PickNone
    REDIM picked(1 TO SongNoteCount + 64) AS LONG
    sel = 0
END SUB

SUB PickOnly (i AS LONG)
    PickNone
    IF i >= 1 AND i <= SongNoteCount THEN picked(i) = -1: sel = i
END SUB

' Adds a note to the chosen ones, or takes it away.
SUB PickMore (i AS LONG)
    DIM k AS LONG
    IF i > UBOUND(picked) THEN REDIM _PRESERVE picked(1 TO i + 64) AS LONG
    picked(i) = NOT picked(i)
    IF picked(i) THEN sel = i: EXIT SUB
    sel = 0
    FOR k = 1 TO SongNoteCount
        IF IsPicked(k) THEN sel = k: EXIT FOR
    NEXT
END SUB

SUB PickTrack
    DIM i AS LONG
    PickNone
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = SongTrackNow THEN picked(i) = -1: IF sel = 0 THEN sel = i
    NEXT
END SUB

' The notes that the box touches.
SUB PickBox (x1 AS LONG, y1 AS LONG, x2 AS LONG, y2 AS LONG)
    DIM i AS LONG, l AS LONG, r AS LONG, t AS LONG, b AS LONG
    IF x1 < x2 THEN l = x1: r = x2 ELSE l = x2: r = x1
    IF y1 < y2 THEN t = y1: b = y2 ELSE t = y2: b = y1
    PickNone
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = SongTrackNow AND TickX(SongNoteStart(i)) <= r AND TickX(SongNoteStart(i) + SongNoteLength(i)) >= l THEN
            IF PitchY(SongNotePitch(i)) <= b AND PitchY(SongNotePitch(i)) + rowH > t THEN picked(i) = -1: IF sel = 0 THEN sel = i
        END IF
    NEXT
END SUB

SUB SelectNext
    DIM i AS LONG, best AS LONG, bt AS LONG, t0 AS LONG
    IF sel >= 1 THEN t0 = SongNoteStart(sel) ELSE t0 = -1
    bt = 2147483647
    FOR i = 1 TO SongNoteCount
        IF i <> sel AND SongNoteTrack(i) = SongTrackNow THEN
            IF SongNoteStart(i) > t0 OR (SongNoteStart(i) = t0 AND i > sel) THEN
                IF SongNoteStart(i) < bt THEN bt = SongNoteStart(i): best = i
            END IF
        END IF
    NEXT
    PickOnly best
    IF sel > 0 THEN ShowNote sel
END SUB

' Scrolls so that note i can be seen.
SUB ShowNote (i AS LONG)
    DIM x AS LONG
    x = TickX(SongNoteStart(i))
    IF x < KEYW + 20 OR x > rollW - 120 THEN scrollTick = SongNoteStart(i) - 480: IF scrollTick < 0 THEN scrollTick = 0
    IF SongNotePitch(i) > topPitch - 1 OR SongNotePitch(i) < topPitch - (rollH - RULERH) \ rowH + 2 THEN topPitch = SongNotePitch(i) + 8
END SUB

SUB Transpose (d AS LONG)
    DIM i AS LONG
    IF sel < 1 THEN EXIT SUB
    ' all or none, so that a chord keeps its shape
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) AND (SongNotePitch(i) + d < 0 OR SongNotePitch(i) + d > 127) THEN EXIT SUB
    NEXT
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN SongSetNote i, SongNoteStart(i), SongNoteLength(i), SongNotePitch(i) + d
    NEXT
    Changed
END SUB

SUB Nudge (d AS LONG)
    DIM i AS LONG, m AS LONG
    IF sel < 1 THEN EXIT SUB
    m = d * snapT
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) AND SongNoteStart(i) + m < 0 THEN m = -SongNoteStart(i)
    NEXT
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN SongSetNote i, SongNoteStart(i) + m, SongNoteLength(i), SongNotePitch(i)
    NEXT
    Changed
END SUB

' Sets a value of all the chosen notes.
SUB SetParams (nm AS STRING, v AS SINGLE)
    DIM i AS LONG
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN SongSetParam i, nm, v
    NEXT
    Changed
END SUB

SUB DeletePicked
    DIM i AS LONG, n AS LONG
    FOR i = SongNoteCount TO 1 STEP -1
        IF IsPicked(i) THEN SongDeleteNote i: n = n + 1
    NEXT
    PickNone
    IF n THEN Changed
END SUB

SUB CopyNotes
    DIM i AS LONG, first AS LONG
    IF PickedCount = 0 THEN EXIT SUB
    REDIM clip(1 TO PickedCount) AS CopyT
    clipN = 0: first = 2147483647
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN first = Least(first, SongNoteStart(i))
    NEXT
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) THEN
            clipN = clipN + 1
            clip(clipN).start = SongNoteStart(i) - first: clip(clipN).length = SongNoteLength(i): clip(clipN).pitch = SongNotePitch(i)
            clip(clipN).lyric = SongNoteLyric$(i): clip(clipN).loud = SongCurve$(i, "loud"): clip(clipN).tune = SongCurve$(i, "tune")
            clip(clipN).vel = SongNoteParam(i, "vel"): clip(clipN).vib = SongNoteParam(i, "vib"): clip(clipN).rate = SongNoteParam(i, "rate")
            clip(clipN).delay = SongNoteParam(i, "delay"): clip(clipN).port = SongNoteParam(i, "port"): clip(clipN).bend = SongNoteParam(i, "bend")
        END IF
    NEXT
    status = Num$(clipN) + " notes copied. Ctrl+V puts them at the red line."
END SUB

' Puts the copied notes at a tick of the chosen track; follow moves the red line
' behind them, so that the next paste goes on from there.
SUB PasteNotes (at AS LONG, follow AS LONG)
    DIM i AS LONG, n AS LONG, k AS LONG, fin AS LONG
    IF clipN = 0 THEN status = "Nothing is copied yet.": EXIT SUB
    PickNone
    FOR i = 1 TO clipN
        n = SongAddNote(at + clip(i).start, clip(i).length, clip(i).pitch, clip(i).lyric)
        SongSetParam n, "vel", clip(i).vel: SongSetParam n, "vib", clip(i).vib: SongSetParam n, "rate", clip(i).rate
        SongSetParam n, "delay", clip(i).delay: SongSetParam n, "port", clip(i).port: SongSetParam n, "bend", clip(i).bend
        k = SongSetCurve(n, "loud", clip(i).loud): k = SongSetCurve(n, "tune", clip(i).tune)
        PickMore n
        IF at + clip(i).start + clip(i).length > fin THEN fin = at + clip(i).start + clip(i).length
    NEXT
    IF follow THEN cursorTick = fin
    Changed
    ShowNote sel
END SUB

SUB Duplicate
    DIM i AS LONG, fin AS LONG
    IF PickedCount = 0 THEN EXIT SUB
    CopyNotes
    FOR i = 1 TO SongNoteCount
        IF IsPicked(i) AND SongNoteStart(i) + SongNoteLength(i) > fin THEN fin = SongNoteStart(i) + SongNoteLength(i)
    NEXT
    PasteNotes fin, 0
END SUB

' The chosen notes (or all of the track) onto the lines of Snap.
SUB QuantizeNotes
    DIM i AS LONG, all AS LONG
    all = (PickedCount = 0)
    FOR i = 1 TO SongNoteCount
        IF SongNoteTrack(i) = SongTrackNow AND (all OR IsPicked(i)) THEN SongQuantizeNote i, snapT
    NEXT
    Changed
    status = "The notes start and end on 1/" + Num$(1920 \ snapT) + " notes."
END SUB

' Changes the tempo that counts at the red line by d.
SUB StepTempo (d AS LONG)
    DIM i AS LONG, t AS LONG
    FOR i = 1 TO SongTempoCount
        IF SongTempoTick(i) <= cursorTick THEN t = SongTempoTick(i)
    NEXT
    SongTempoAt t, SongTempoBpm(cursorTick) + d: Changed
END SUB

SUB Undo
    IF undoN < 2 THEN status = "Nothing to undo.": EXIT SUB
    redoN = redoN + 1: redoText(redoN) = undoText(undoN)
    undoN = undoN - 1
    GoBack
    status = "Undone. Ctrl+Y does it again."
END SUB

SUB Redo
    IF redoN < 1 THEN status = "Nothing to redo.": EXIT SUB
    undoN = undoN + 1: undoText(undoN) = redoText(redoN)
    redoN = redoN - 1
    GoBack
    status = "Done again."
END SUB

' The song as undoText(undoN) has it, in the same track as now.
SUB GoBack
    DIM ok AS LONG, now AS LONG, s AS LONG
    now = SongTrackNow: s = sel
    ok = SongFromText(undoText(undoN))
    SongUseTrack Least(now, SongTrackCount)
    PickNone
    IF s >= 1 AND s <= SongNoteCount THEN
        IF SongNoteTrack(s) = SongTrackNow THEN PickOnly s
    END IF
    planned = 0: dirty = (undoText(undoN) <> savedText)
END SUB

SUB Changed
    planned = 0: redoN = 0: later = 0
    PushUndo
    dirty = (undoText(undoN) <> savedText)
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

'-------------------------------------------------------------------------------
' The pages under the roll
'-------------------------------------------------------------------------------

SUB StartEdit
    editing = -1: editBuf = "": editFresh = -1: wantEdit = -1: wantRoll = 0: page = NOTEPAGE
    status = "Type the lyric. Enter: done, Tab: next note, Esc: cancel, Ctrl+V: paste."
END SUB

SUB EndEdit
    IF editing AND NOT editFresh AND sel > 0 THEN SongSetLyric sel, editBuf: Changed
    editing = 0: wantRoll = -1: status = ""
END SUB

' A number of the page. later: the change is one step of Undo when the mouse is up.
FUNCTION Number# (label1 AS STRING, v AS DOUBLE, low AS DOUBLE, high AS DOUBLE, stepBy AS DOUBLE)
    Number# = NumberBox(label1, CLNG(v * 1000) / 1000, low, high, stepBy)
    IF IsEntered THEN wantRoll = -1
    IF IsFocused AND NOT wantRoll THEN typing = -1
END FUNCTION

SUB NotePart
    DIM i AS LONG, k AS LONG, s AS STRING, v AS DOUBLE, nm AS STRING
    i = sel
    IF i < 1 OR i > SongNoteCount THEN
        Label "No note chosen. Click the grid to add one."
        editing = 0
    ELSE
        RowWidths "220 *"
        IF editing THEN s = editBuf ELSE s = SongNoteLyric$(i)
        IF editFresh AND editing THEN NextHint SongNoteLyric$(i)
        NextId "lyric": s = TextBox$("Lyric", s)
        IF wantEdit THEN
            SetFocus: wantEdit = 0
        ELSEIF editing THEN
            IF s <> "" THEN editFresh = 0
            editBuf = s
            IF IsEntered OR NOT IsFocused THEN EndEdit
        ELSEIF IsFocused AND NOT wantRoll THEN
            editing = -1: editFresh = 0: editBuf = s
        END IF
        k = SongNoteStart(i)
        s = "Note " + Num$(i) + ":  " + SongPitchName$(SongNotePitch(i)) + "   bar " + Num$(SongBar(k)) + " beat " + Num$(CLNG(((k - SongBarTick(SongBar(k))) * SongMeterUnit(k) / 1920 + 1) * 1000) / 1000)
        s = s + "   length " + Num$(CLNG(SongNoteLength(i) / 480 * 1000) / 1000) + " quarters"
        IF PickedCount > 1 THEN s = s + "   (and " + Num$(PickedCount - 1) + " more notes)"
        k = WidgetX + WidgetWidth + 20
        FormText k, WidgetY + 14, s, FormColor("ink")
        FormText k, WidgetY + 38, "Sounds: " + SingPhonemes$(SongNoteLyric(i)) + "    voicebank name: " + SingAlias$(SongNoteLyric(i)), FormColor("good")
        SkipDown 0
    END IF
    IF Narrow THEN RowOf 4 ELSE RowOf 8
    FOR k = 1 TO 6
        nm = Part$("vel|vib|rate|delay|port|bend", k)
        IF i >= 1 AND i <= SongNoteCount THEN v = SongNoteParam(i, nm) ELSE v = 0: NextDisabled
        NextTip Part$("0 to 127|cents, -1: by itself on long notes|swings in a second|0: at the start of the note, 1: at its end|ms from the pitch before|cents at the start of the note", k)
        IF k = 5 AND Narrow THEN RowOf 4
        NextId nm + Num$(i)
        v = Number(Part$("loudness|vibrato|its speed|it starts at|glide|bend", k), v, VAL(Part$("0|-1|.5|0|0|-2400", k)), VAL(Part$("127|200|12|1|1000|2400", k)), VAL(Part$("5|5|.5|.05|10|25", k)))
        IF IsChanged THEN SetParams nm, v
    NEXT
    NextTip "of the song: under 1 deeper, over 1 lighter"
    v = Number("gender", VoiceGet("gender"), .7, 1.4, .05): IF IsChanged THEN VoiceSet "gender", v: Changed
    NextTip "of the song: 0 to 1, -1: as the voice"
    v = Number("breath", VoiceGet("breath"), -1, 1, .1): IF IsChanged THEN VoiceSet "breath", v: Changed
END SUB

FUNCTION VoiceKind$ (v AS STRING)
    SELECT CASE v
        CASE "female": VoiceKind$ = "female"
        CASE "male": VoiceKind$ = "male"
        CASE "child": VoiceKind$ = "child"
        CASE ELSE: VoiceKind$ = "bank"
    END SELECT
END FUNCTION

' -1 when the chosen track sings with a voicebank.
FUNCTION OnBank&
    OnBank& = (INSTR("female male child", SongTrackVoice$(SongTrackNow)) = 0)
END FUNCTION

' The next voice for track t: female, male, child, the voicebank.
SUB NextVoice (t AS LONG)
    DIM v AS STRING
    v = SongTrackVoice$(t)
    SELECT CASE v
        CASE "female": v = "male"
        CASE "male": v = "child"
        CASE "child"
            IF _FILEEXISTS(bankDir + "/voice.txt") THEN v = bankDir ELSE v = "female"
        CASE ELSE: v = "female"
    END SELECT
    SongSetTrackVoice t, v
    Changed
    status = "Voice: " + v
END SUB

' A slider for a setting of track t (0: of the song).
SUB Slide (t AS LONG, nm AS STRING, label1 AS STRING, low AS DOUBLE, high AS DOUBLE, stepBy AS DOUBLE)
    DIM v AS DOUBLE
    IF t THEN v = SongTrackGet(t, nm) ELSE v = SongGet(nm)
    NextId nm + "/" + Num$(t)
    v = SliderBar(label1, v, low, high, stepBy)
    IF NOT IsChanged THEN EXIT SUB
    IF t THEN SongTrackSet t, nm, v ELSE SongSet nm, v
    later = -1: planned = 0
END SUB

SUB TrackPart
    DIM t AS LONG, i AS LONG, n AS LONG, y AS LONG, x AS LONG, w AS LONG, s AS STRING
    REDIM rows(1 TO SongTrackCount) AS STRING
    FOR i = 1 TO SongTrackCount
        s = Num$(i) + "  " + SongTrackName$(i) + "  (" + VoiceKind$(SongTrackVoice$(i)) + ")"
        IF SongTrackGet(i, "mute") THEN s = s + "  mute"
        IF SongTrackGet(i, "solo") THEN s = s + "  solo"
        rows(i) = s
    NEXT
    y = FormHeight - 28 - SpaceBelow - 12: x = 16: w = FormWidth - 32
    ' the tracks, and what can be done with them
    ColumnAt x, y, w * .2
    NextHeight 134: NextId "tracks"
    t = SongTrackNow
    n = ListBox(rows(), SongTrackCount, t)
    IF n > 0 AND n <> t THEN SongUseTrack n: PickNone: planned = 0: t = n
    ColumnAt x + w * .2 + 12, y, w * .12
    IF Button("Add track") THEN
        n = SongAddTrack("")
        IF n THEN SongUseTrack n: PickNone: Changed: status = "A new track. Its notes go over the grey ones." ELSE status = SongError$
    END IF
    IF Button("Rename") THEN
        s = InputBox$("Rename", "Name of the track:", SongTrackName$(t))
        IF NOT IsCancelled THEN SongSetTrackName t, s: Changed
    END IF
    IF Button("Delete track") THEN SongDeleteTrack t: PickNone: Changed: status = "The track is gone. Ctrl+Z brings it back.": EXIT SUB
    ' this track
    ColumnAt x + w * .34 + 12, y, w * .3
    RowOf 2
    i = 4
    SELECT CASE SongTrackVoice$(t)
        CASE "female": i = 1
        CASE "male": i = 2
        CASE "child": i = 3
    END SELECT
    NextId "voice"
    n = ComboBox("", "female|male|child|voicebank", i)
    IF n <> i AND n > 0 THEN
        IF n < 4 THEN
            SongSetTrackVoice t, Part$("female|male|child", n): Changed
        ELSE
            SingWithBank
        END IF
    END IF
    NextId "mute": n = CheckBox("Mute", SongTrackGet(t, "mute") <> 0): IF IsChanged THEN SongTrackSet t, "mute", -n: Changed
    RowOf 2
    Slide t, "volume", "volume", 0, 200, 5
    NextId "solo": n = CheckBox("Solo", SongTrackGet(t, "solo") <> 0): IF IsChanged THEN SongTrackSet t, "solo", -n: Changed
    RowOf 2
    Slide t, "pan", "left / right", -100, 100, 5
    Slide t, "reverb", "reverb", 0, 100, 5
    ' a second voice from this one
    ColumnAt x + w * .64 + 24, y, w * .12
    IF Button("Third above") THEN AddHarmony 3
    IF Button("Third below") THEN AddHarmony -3
    IF Button("Split chords") THEN
        n = SongSplitChords(t)
        IF n THEN PickNone: Changed
        status = Num$(n) + " new tracks: a voice sings one note at a time."
    END IF
    ' the whole song
    ColumnAt x + w * .76 + 36, y, w * .24 - 36
    s = "Backing music..."
    IF SongBacking$ <> "" THEN s = ShortName$(SongBacking$)
    NextId "backing"
    IF Button(s) THEN PickBacking
    RowOf 2
    Slide 0, "reverb", "song reverb", 0, 100, 5
    Slide 0, "fadeout", "fade out (s)", 0, 20, 1
    IF NOT Narrow THEN RowOf 2
    n = CheckBox("Count-in", SongGet("countin") > 0): IF IsChanged THEN SongSet "countin", -n: Changed
    n = CheckBox("Metronome", SongGet("metronome") > 0): IF IsChanged THEN SongSet "metronome", -50 * n: Changed
END SUB

SUB PickBacking
    DIM f AS STRING
    IF SongBacking$ <> "" THEN
        SELECT CASE AskBox("Backing music", SongBacking$, "Another file|Take it away|Cancel")
            CASE 1
            CASE 2: SetBacking "": EXIT SUB
            CASE ELSE: EXIT SUB
        END SELECT
    END IF
    f = OpenBox$("WAV file with the music", "*.wav")
    IF f <> "" THEN SetBacking f
END SUB

SUB SetBacking (f AS STRING)
    IF SongSetBacking(f, 100, 0) THEN status = "Behind the song: " + ShortName$(f) ELSE status = SongError$
    IF f = "" THEN status = "No backing file."
    Changed
END SUB

SUB AddHarmony (interval AS LONG)
    DIM n AS LONG
    n = SongHarmony(SongTrackNow, interval)
    IF n = 0 THEN status = SongError$: EXIT SUB
    SongTrackSet n, "volume", 60
    Changed
    status = "A second voice in " + SongKey$ + ", in a track of its own."
END SUB

SUB CheckSong
    DIM s AS STRING
    s = SongCheck$
    IF s = "" THEN s = "The song has no problems."
    MsgBox "Check the song", s, "info"
END SUB

'-------------------------------------------------------------------------------
' The voicebank
'-------------------------------------------------------------------------------

SUB RefreshBank
    bankList = VoiceBankNeeded$
    IF WordOf$(bankList, bankPick) = "" THEN bankPick = 0
END SUB

SUB BankPart
    DIM i AS LONG, x AS LONG, a AS STRING, s AS STRING
    Label "Voicebank folder: " + bankDir
    RowOf 6
    IF Button("Folder...") THEN
        s = FolderBox$("Voicebank folder", bankDir)
        IF s <> "" THEN bankDir = LEFT$(s, LEN(s) + (RIGHT$(s, 1) = "/" OR RIGHT$(s, 1) = "\")): RefreshBank
    END IF
    IF Button("Write reclist") THEN
        VoiceBankWriteList bankDir, bankList
        IF SongError$ <> "" THEN status = SongError$ ELSE status = "Wrote " + bankDir + "/reclist.txt: record these syllables, one WAV file each, named like ka.wav (kE_.wav for kE)"
    END IF
    IF Button("Import WAV...") THEN
        IF bankPick = 0 THEN
            status = "First click the syllable the file is for."
        ELSE
            s = OpenBox$("WAV file for " + WordOf$(bankList, bankPick), "*.wav")
            IF s <> "" THEN ImportWav s
        END IF
    END IF
    IF Button("Analyze") THEN
        VoiceBankWriteList bankDir, bankList
        IF SongError$ = "" THEN i = VoiceBankAnalyze(bankDir)
        IF SongError$ <> "" THEN status = SongError$ ELSE status = Num$(i) + " new samples got their timing in " + bankDir + "/voice.txt"
    END IF
    IF Lit("Sing with it", OnBank) THEN SingWithBank
    IF Lit("Built-in voice", NOT OnBank) THEN SongSetTrackVoice SongTrackNow, "female": Changed: status = "The built-in voice."
    SmallText "Syllables the song needs (green: in the bank); click one for Import, or drop WAV files on the window. QBNex cannot record: use any recorder."
    ScrollBox SpaceBelow
    x = (FormWidth - 60) \ 72
    FOR i = 1 TO 200
        a = WordOf$(bankList, i)
        IF a = "" THEN EXIT FOR
        IF (i - 1) MOD x = 0 THEN RowOf x
        IF _FILEEXISTS(bankDir + "/" + a + ".wav") THEN s = "fill:#2E7D4F text:white" ELSE s = "fill:#8A4040 text:white"
        IF i = bankPick THEN s = "fill:#2F6FC0 text:white"
        NextStyle s: NextId "syllable" + Num$(i): NextHeight 24
        IF Button(a) THEN bankPick = i
    NEXT
    ScrollEnd
END SUB

' A button that is lit when what it stands for is so.
FUNCTION Lit& (text AS STRING, on1 AS LONG)
    IF on1 THEN Lit& = PrimaryButton(text) ELSE Lit& = Button(text)
END FUNCTION

SUB SingWithBank
    IF VoiceBankLoad(bankDir) THEN
        SongSetTrackVoice SongTrackNow, bankDir: Changed
        status = "Singing with " + bankDir + " (" + Num$(VoiceBankCount) + " samples). Missing: " + VoiceBankMissing$(bankDir)
    ELSE
        status = SongError$
    END IF
END SUB

'-------------------------------------------------------------------------------
' Questions
'-------------------------------------------------------------------------------

SUB AskSave
    DIM f AS STRING
    f = SaveBox$("Save the song", ShortName$(fileName), "*.lvx", FolderOf$(fileName))
    IF f = "" THEN EXIT SUB
    IF INSTR(ShortName$(f), ".") = 0 THEN
        f = f + ".lvx"
        IF _FILEEXISTS(f) THEN IF AskBox(ShortName$(f), "There is already a file with this name.", "Replace|Cancel", "warning") <> 1 THEN EXIT SUB
    END IF
    SaveTo f
END SUB

SUB AskExport
    DIM f AS STRING, s AS STRING
    s = ShortName$(fileName)
    IF INSTR(s, ".") THEN s = LEFT$(s, _INSTRREV(s, ".") - 1)
    f = SaveBox$("Export (.wav .mid .lrc .srt .txt)", s + ".wav", "*.wav;*.mid;*.lrc;*.srt;*.txt", FolderOf$(fileName))
    IF f <> "" THEN job = f: jobWait = 1: status = "Singing..."
END SUB

' Before the song goes away: -1 when it is saved, or may be lost.
FUNCTION MayLeave&
    IF editing THEN EndEdit
    IF NOT dirty THEN MayLeave& = -1: EXIT FUNCTION
    SELECT CASE AskBox(ShortName$(fileName), "The song is not saved.", "Save|Do not save|Cancel", "warning")
        CASE 1
            IF named THEN SaveTo fileName ELSE AskSave
            MayLeave& = NOT dirty
        CASE 2: MayLeave& = -1
    END SELECT
END FUNCTION

' At the start: a copy of work from a studio that was not closed properly.
SUB AskRestore
    DIM f AS STRING, work AS STRING, ok AS LONG
    IF NOT _FILEEXISTS(homeDir + "/autosave.lvx") THEN EXIT SUB
    ok = AskBox("lyricvox studio", "The studio was not closed properly. There is a copy of the work.", "Bring it back|Throw it away", "question")
    IF ok = 2 THEN DropAutoSave
    IF ok <> 1 THEN EXIT SUB
    ' (the song itself first: files it names are looked for beside it)
    f = autoText: work = ReadFile$(homeDir + "/autosave.lvx")
    IF _FILEEXISTS(f) THEN OpenSong f
    ok = SongFromText(work)
    IF f <> "" THEN fileName = f: named = _FILEEXISTS(f)
    Fresh
    savedText = "": dirty = -1: autoText = "": AutoSave -1
    status = "The work is back. Save it with Ctrl+S."
END SUB

SUB AskLyrics
    DIM s AS STRING, n AS LONG, title AS STRING, ok AS LONG
    IF sel < 1 THEN SelectNext
    IF sel < 1 THEN status = "There are no notes yet.": EXIT SUB
    title = "Lyrics from note " + Num$(sel)
    DO WHILE DialogOpen(title, 640, 210)
        SmallText "One syllable a note; hyphens keep a word whole."
        NextId "line": s = TextBox$("", s)
        IF IsEntered THEN ok = -1: DialogClose
        SkipDown 8
        RowOf 2
        IF PrimaryButton("OK") THEN ok = -1: DialogClose
        IF Button("Cancel") THEN DialogClose
    LOOP
    IF NOT ok OR s = "" THEN EXIT SUB
    n = SongLyrics(s, sel)
    Changed
    status = Num$(n) + " notes got lyrics: " + SingSplit$(s)
END SUB

SUB AskTempo
    DIM s AS STRING
    s = InputBox$("Tempo", "Beats a minute from bar " + Num$(SongBar(cursorTick)) + " on (10 to 1000):", Num$(SongTempoBpm(cursorTick)))
    IF IsCancelled THEN EXIT SUB
    IF VAL(s) >= 10 AND VAL(s) <= 1000 THEN SongTempoAt cursorTick, VAL(s): Changed ELSE status = "A tempo is 10 to 1000."
END SUB

SUB AskMeter
    DIM s AS STRING, p AS LONG
    s = InputBox$("Time signature", "From bar " + Num$(SongBar(cursorTick)) + " on (3/4, 6/8 ...):", MeterText$(cursorTick))
    IF IsCancelled THEN EXIT SUB
    p = INSTR(s, "/")
    SongMeterAt SongBarTick(SongBar(cursorTick)), VAL(LEFT$(s, p)), VAL(MID$(s, p + 1))
    IF p > 1 AND MeterText$(cursorTick) = Num$(VAL(LEFT$(s, p))) + "/" + Num$(VAL(MID$(s, p + 1))) THEN Changed ELSE status = "Not a time signature: " + s
END SUB

SUB AskSection
    DIM i AS LONG, s AS STRING
    FOR i = 1 TO SongSectionCount
        IF SongSectionTick(i) = cursorTick THEN s = SongSectionName$(i)
    NEXT
    s = InputBox$("Section", "Name of the section that starts at the red line (empty: none):", s)
    IF NOT IsCancelled THEN SongSection cursorTick, s: Changed
END SUB

'-------------------------------------------------------------------------------
' Files
'-------------------------------------------------------------------------------

SUB OpenSong (file AS STRING)
    DIM old AS STRING, ok AS LONG, now AS LONG, i AS LONG
    StopPlay
    old = SongText$: now = SongTrackNow
    IF SongImport(file) THEN
        fileName = file: named = -1: loopA = 0: loopB = 0: cursorTick = 0
        Fresh
        status = "Opened " + file
        IF SongImportReport$ <> "" THEN status = status + "  left out: " + SongImportReport$
        SELECT CASE LCASE$(RIGHT$(file, 4))
            CASE ".lvx", ".txt"
            CASE ELSE
                ' a song of another program: it is saved as a project beside it
                FOR i = LEN(file) TO 1 STEP -1
                    IF MID$(file, i, 1) = "." THEN fileName = LEFT$(file, i - 1): EXIT FOR
                    IF MID$(file, i, 1) = "/" OR MID$(file, i, 1) = "\" THEN EXIT FOR
                NEXT
                fileName = fileName + ".lvx": named = 0: savedText = "": dirty = -1
        END SELECT
        scrollTick = 0
        FOR i = 1 TO SongNoteCount
            IF SongNoteTrack(i) = SongTrackNow THEN topPitch = Clamp(SongNotePitch(i) + 9, 30, 108): EXIT FOR
        NEXT
        AddRecent file
        DropAutoSave
        IF OnBank THEN bankDir = SongTrackVoice$(SongTrackNow)
    ELSE
        status = "Could not open " + file + ": " + SongError$
        ' the song that was open stays: a part of the other one must not be saved in its file
        ok = SongFromText(old): SongUseTrack now: planned = 0
    END IF
END SUB

SUB SaveTo (s AS STRING)
    SongSaveFile s
    IF SongError$ <> "" THEN status = SongError$: EXIT SUB
    fileName = s: named = -1: savedText = SongText$: dirty = 0
    status = "Saved " + s
    DropAutoSave
    AddRecent s
END SUB

' Writes the file that the end of its name says.
SUB ExportTo (s AS STRING)
    DIM e AS STRING, n AS LONG
    e = LCASE$(RIGHT$(s, 4))
    SELECT CASE e
        CASE ".mid"
            SongSaveMidi s
        CASE ".lrc", ".srt", ".txt"
            n = SongSaveLyrics(s, SongTrackNow)
        CASE ".wav"
            n = SingRender
            IF SongError$ <> "" THEN status = SongError$: EXIT SUB
            IF TwoSides THEN SingSaveStereoWav s ELSE SingSaveWav s
        CASE ELSE
            status = "The name must end in .wav .mid .lrc .srt or .txt": EXIT SUB
    END SELECT
    IF SongError$ <> "" THEN status = SongError$: EXIT SUB
    status = "Wrote " + s
    IF e = ".wav" THEN
        status = status + " (" + Num$(CLNG(SingSampleCount / 441) / 100) + " s)"
        IF SingMissing$ <> "" THEN status = status + "  no sample for: " + SingMissing$
    END IF
END SUB

' -1 when left and right of the last render are not the same.
FUNCTION TwoSides&
    DIM i AS LONG
    FOR i = 0 TO SingSampleCount - 1
        IF SingSampleSide(i, 1) <> SingSampleSide(i, 2) THEN TwoSides& = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' Puts a WAV file into the voicebank folder: for the chosen syllable, or for
' the syllable its name says (ka.wav).
SUB ImportWav (file AS STRING)
    DIM a AS STRING, b AS STRING, i AS LONG
    IF bankPick > 0 THEN
        a = WordOf$(bankList, bankPick)
    ELSE
        b = ShortName$(file)
        IF LCASE$(RIGHT$(b, 4)) = ".wav" THEN b = LEFT$(b, LEN(b) - 4)
        ' "_" after a capital letter is only for the file name (kE_.wav is kE)
        FOR i = LEN(b) TO 2 STEP -1
            IF MID$(b, i, 1) = "_" AND MID$(b, i - 1, 1) >= "A" AND MID$(b, i - 1, 1) <= "Z" THEN b = LEFT$(b, i - 1) + MID$(b, i + 1)
        NEXT
        a = b
    END IF
    IF a = "" THEN status = "Which syllable is it? Click one first.": EXIT SUB
    IF VoiceBankAddSample(bankDir, a, file) THEN
        status = a + " is in the bank now: " + ShortName$(file)
        bankPick = 0
    ELSE
        status = SongError$
    END IF
END SUB

' A song that is as it was saved, with nothing to undo.
SUB Fresh
    PickNone: undoN = 0: redoN = 0: planned = 0
    PushUndo
    savedText = SongText$: dirty = 0
END SUB

SUB ReadSettings
    DIM s AS STRING, p AS LONG, q AS LONG, w AS STRING, base1 AS STRING
    homeDir = ENVIRON$("LYRICVOX_STUDIO_HOME")
    IF homeDir = "" THEN
        IF INSTR(_OS$, "WINDOWS") THEN
            base1 = ENVIRON$("APPDATA")
        ELSE
            base1 = ENVIRON$("XDG_CONFIG_HOME")
            IF base1 = "" AND ENVIRON$("HOME") <> "" THEN base1 = ENVIRON$("HOME") + "/.config"
        END IF
        IF base1 = "" THEN EXIT SUB
        homeDir = base1 + "/lyricvox-studio"
    END IF
    s = ReadFile$(homeDir + "/settings.txt")
    p = 1
    DO WHILE p <= LEN(s)
        q = INSTR(p, s, CHR$(10)): IF q = 0 THEN q = LEN(s) + 1
        w = MID$(s, p, q - p): p = q + 1
        IF RIGHT$(w, 1) = CHR$(13) THEN w = LEFT$(w, LEN(w) - 1)
        IF w = "colours light" THEN lightOn = -1
        IF LEFT$(w, 7) = "recent " AND recentN < 8 THEN recentN = recentN + 1: recentFile(recentN) = MID$(w, 8)
        IF LEFT$(w, 9) = "autosave " THEN autoText = MID$(w, 10)
    LOOP
END SUB

' (song: the file the copy of unsaved work belongs to)
SUB WriteSettings (song AS STRING)
    DIM s AS STRING, i AS LONG
    IF shotFile <> "" THEN EXIT SUB
    IF lightOn THEN s = s + "colours light" + CHR$(10)
    FOR i = 1 TO recentN: s = s + "recent " + recentFile(i) + CHR$(10): NEXT
    IF song <> "" THEN s = s + "autosave " + song + CHR$(10)
    WriteFile "settings.txt", s
END SUB

FUNCTION ReadFile$ (file AS STRING)
    DIM f AS LONG, b AS STRING, e AS LONG
    IF NOT _FILEEXISTS(file) THEN EXIT FUNCTION
    f = FREEFILE
    TRY
        OPEN file FOR BINARY ACCESS READ AS #f
        b = SPACE$(LOF(f))
        GET #f, 1, b
        CLOSE #f
        ReadFile$ = b
    CATCH e
        CLOSE #f
    END TRY
END FUNCTION

' Writes a file in the studio's folder; when that cannot be, there are just no
' settings.
SUB WriteFile (nm AS STRING, b AS STRING)
    DIM f AS LONG, e AS LONG
    IF homeDir = "" THEN EXIT SUB
    f = FREEFILE
    TRY
        IF NOT _DIREXISTS(homeDir) THEN MKDIR homeDir
        ' under another name first: the old file is whole until the new one is
        OPEN homeDir + "/" + nm + ".new" FOR OUTPUT AS #f
        PRINT #f, b;
        CLOSE #f
        IF _FILEEXISTS(homeDir + "/" + nm) THEN KILL homeDir + "/" + nm
        NAME homeDir + "/" + nm + ".new" AS homeDir + "/" + nm
    CATCH e
        CLOSE #f
    END TRY
END SUB

SUB RemoveFile (file AS STRING)
    DIM e AS LONG
    IF NOT _FILEEXISTS(file) THEN EXIT SUB
    TRY
        KILL file
    CATCH e
        ' (another program has it open: it stays)
    END TRY
END SUB

' The song file f is the first of the last songs.
SUB AddRecent (f AS STRING)
    DIM i AS LONG, k AS LONG, full AS STRING
    full = f
    ' (a name without a folder is found again from any folder)
    IF INSTR(f, ":") = 0 AND LEFT$(f, 1) <> "/" AND LEFT$(f, 1) <> "\" THEN full = _CWD$ + "/" + f
    k = recentN + 1
    FOR i = 1 TO recentN
        IF recentFile(i) = full THEN k = i
    NEXT
    IF k > recentN THEN recentN = Least(recentN + 1, 8): k = recentN
    FOR i = k TO 2 STEP -1: recentFile(i) = recentFile(i - 1): NEXT
    recentFile(1) = full
    WriteSettings ""
END SUB

' Once a minute a copy of the song when it is not saved.
SUB AutoSave (atOnce AS LONG)
    DIM t AS STRING, f AS STRING
    IF TIMER < autoT THEN autoT = TIMER ' (midnight)
    IF atOnce = 0 AND TIMER - autoT < AutoSeconds THEN EXIT SUB
    autoT = TIMER
    IF NOT dirty OR homeDir = "" OR shotFile <> "" THEN EXIT SUB
    t = SongText$
    IF t = autoText AND _FILEEXISTS(homeDir + "/autosave.lvx") THEN EXIT SUB
    WriteFile "autosave.lvx", t
    autoText = t
    f = fileName
    IF INSTR(f, ":") = 0 AND LEFT$(f, 1) <> "/" AND LEFT$(f, 1) <> "\" THEN f = _CWD$ + "/" + f
    WriteSettings f
END SUB

' Seconds between two copies: 60, or LYRICVOX_STUDIO_AUTOSAVE (for tests).
FUNCTION AutoSeconds#
    AutoSeconds# = 60
    IF VAL(ENVIRON$("LYRICVOX_STUDIO_AUTOSAVE")) > 0 THEN AutoSeconds# = VAL(ENVIRON$("LYRICVOX_STUDIO_AUTOSAVE"))
END FUNCTION

' The copy is not needed any more: the song is saved, or left on purpose.
SUB DropAutoSave
    IF homeDir = "" OR shotFile <> "" THEN EXIT SUB
    RemoveFile homeDir + "/autosave.lvx"
    autoText = ""
END SUB

SUB ShowTitle
    DIM s AS STRING
    s = ShortName$(fileName)
    IF dirty THEN s = s + " *"
    s = s + " - lyricvox studio"
    IF s <> titleWas THEN _TITLE s: titleWas = s
END SUB

' A file name without its folder.
FUNCTION ShortName$ (f AS STRING)
    DIM i AS LONG
    ShortName$ = f
    FOR i = LEN(f) TO 1 STEP -1
        IF MID$(f, i, 1) = "/" OR MID$(f, i, 1) = "\" THEN ShortName$ = MID$(f, i + 1): EXIT FUNCTION
    NEXT
END FUNCTION

' The folder of a file, with its last sign; "" when it has none.
FUNCTION FolderOf$ (f AS STRING)
    FolderOf$ = LEFT$(f, LEN(f) - LEN(ShortName$(f)))
END FUNCTION

'-------------------------------------------------------------------------------
' Playing
'-------------------------------------------------------------------------------

SUB PlayOrStop
    IF playing THEN StopPlay: EXIT SUB
    IF SongNoteCount = 0 THEN status = "There are no notes to sing.": EXIT SUB
    ' (one more frame first, so that the window says what goes on)
    job = "play": jobWait = 1: status = "Singing..."
END SUB

SUB DoJob
    DIM what AS STRING
    what = job: job = ""
    IF what = "play" THEN StartPlay ELSE ExportTo what
END SUB

SUB StartPlay
    DIM f AS STRING, n AS LONG, a AS LONG, b AS LONG, i AS LONG, t0 AS DOUBLE, t1 AS DOUBLE
    StopPlay
    n = SingRender
    f = PlayFile$
    a = cursorTick: t1 = 1000000
    IF loopOn THEN
        ' the marked part, or the chosen notes, or the whole song
        a = loopA: b = loopB
        IF b <= a AND PickedCount > 1 THEN
            a = 2147483647
            FOR i = 1 TO SongNoteCount
                IF IsPicked(i) THEN a = Least(a, SongNoteStart(i)): IF SongNoteStart(i) + SongNoteLength(i) > b THEN b = SongNoteStart(i) + SongNoteLength(i)
            NEXT
        END IF
        IF b <= a THEN a = 0: b = SongTick(SongLength)
        t1 = SongSeconds(b)
    END IF
    t0 = SongSeconds(a)
    ' (from the very start: with the count-in and the consonant before the beat)
    IF a = 0 AND NOT loopOn THEN t0 = -SingLead
    IF TwoSides THEN SingSaveStereoWav f, t0, t1 ELSE SingSaveWavFrom f, t0, t1
    playLen = t1 - t0
    snd = _SNDOPEN(f)
    IF snd > 0 THEN
        IF loopOn THEN _SNDLOOP snd ELSE _SNDPLAY snd
        playing = -1: playT0 = TIMER(.001): playFrom = t0
        status = "Playing. Space stops."
        IF SingMissing$ <> "" THEN status = status + "  No sample for: " + SingMissing$
        IF SongError$ <> "" THEN status = status + "  " + SongError$
    ELSE
        RemoveFile f
        status = "Could not play the sound; Export writes it to a file."
    END IF
END SUB

FUNCTION PlayFile$
    PlayFile$ = _DIR$("temp") + "lyricvox-play.wav"
END FUNCTION

SUB StopPlay
    IF snd > 0 THEN
        _SNDSTOP snd
        _SNDCLOSE snd
        snd = 0
        RemoveFile PlayFile$
    END IF
    IF playing THEN status = ""
    playing = 0
END SUB

' Writes the screen to a PPM picture (for checking the look without a window).
SUB SaveShot (file AS STRING)
    DIM f AS LONG, x AS LONG, y AS LONG, c AS _UNSIGNED LONG, b AS STRING, row AS STRING, hdr AS STRING
    _SOURCE 0
    b = ""
    row = SPACE$(_WIDTH(0) * 3)
    hdr = "P6" + CHR$(10) + Num$(_WIDTH(0)) + " " + Num$(_HEIGHT(0)) + CHR$(10) + "255" + CHR$(10)
    f = FREEFILE
    OPEN file FOR OUTPUT AS #f: CLOSE #f
    OPEN file FOR BINARY AS #f
    PUT #f, 1, hdr
    FOR y = 0 TO _HEIGHT(0) - 1
        FOR x = 0 TO _WIDTH(0) - 1
            c = POINT(x, y)
            MID$(row, x * 3 + 1, 3) = CHR$(_RED32(c)) + CHR$(_GREEN32(c)) + CHR$(_BLUE32(c))
        NEXT
        PUT #f, , row
    NEXT
    CLOSE #f
END SUB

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
