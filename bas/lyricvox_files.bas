'===============================================================================
' lyricvox_files ('$IMPORT:'lyricvox_files', which brings lyricvox)
'===============================================================================
' Songs of other programs, and lyrics with their times, for lyricvox:
'
'   '$IMPORT:'lyricvox_files'
'   IF SongImport("tune.mid") THEN PRINT SongImportReport$ ELSE PRINT SongError$
'
'   read     SongImport& (any kind) SongLoadMidi& SongLoadUst& SongLoadMusicXml&
'            SongImportReport$
'   write    SongSaveMidi SongSaveLyrics& SongLyricsText$ (LRC, SRT, plain text)
' It is a module of its own so that programs that only sing do not carry it.
'===============================================================================

'$IMPORT:'lyricvox'
'$IMPORT:'utf8'

'-------------------------------------------------------------------------------
' Songs of other programs: MIDI, UST (UTAU), MusicXML
'-------------------------------------------------------------------------------

' Reads a song from a file of any kind lyricvox knows, told apart by what is in
' it: a project or a script, a MIDI file, a UST file, a MusicXML score. -1 when
' it went well; SongImportReport tells what was left out. When it cannot be
' read, SongError says why; after a MIDI, UST or MusicXML file that cannot be
' read the song from before is still there.
FUNCTION SongImport& (file AS STRING)
    DIM b AS STRING
    lvInit
    lvgErr = "": lvgReport = ""
    IF NOT _FILEEXISTS(file) THEN lvgErr = "no file " + file: EXIT FUNCTION
    b = lvReadText$(file)
    IF lvgErr <> "" THEN EXIT FUNCTION
    IF LEFT$(b, 4) = "MThd" THEN
        SongImport& = lvReadMidi(b)
    ELSEIF INSTR(LEFT$(b, 400), "[#") > 0 AND INSTR(LCASE$(b), "length=") > 0 THEN
        SongImport& = lvReadUst(b)
    ELSEIF LEFT$(b, 2) = "PK" OR lvLooksXml(b) THEN
        SongImport& = lvReadXml(b)
    ELSE
        SongImport& = SongLoad(file)
    END IF
END FUNCTION

FUNCTION lvLooksXml& (b AS STRING)
    lvLooksXml& = (INSTR(LEFT$(b, 200), "<") > 0 AND INSTR(LEFT$(b, 2000), "<score-") > 0) OR INSTR(LEFT$(b, 60), "<?xml") > 0 OR LEFT$(b, 2) = CHR$(255) + CHR$(254) OR LEFT$(b, 2) = CHR$(254) + CHR$(255)
END FUNCTION

' The same for one kind of file each.
FUNCTION SongLoadMidi& (file AS STRING)
    DIM b AS STRING
    IF lvGetImport(file, b) THEN SongLoadMidi& = lvReadMidi(b)
END FUNCTION

FUNCTION SongLoadUst& (file AS STRING)
    DIM b AS STRING
    IF lvGetImport(file, b) THEN SongLoadUst& = lvReadUst(b)
END FUNCTION

FUNCTION SongLoadMusicXml& (file AS STRING)
    DIM b AS STRING
    IF lvGetImport(file, b) THEN SongLoadMusicXml& = lvReadXml(b)
END FUNCTION

FUNCTION lvGetImport& (file AS STRING, b AS STRING)
    lvInit
    lvgErr = "": lvgReport = ""
    IF NOT _FILEEXISTS(file) THEN lvgErr = "no file " + file: EXIT FUNCTION
    b = lvReadText$(file)
    lvGetImport& = (lvgErr = "")
END FUNCTION

' What the last import left out, "" when it was nothing.
FUNCTION SongImportReport$
    SongImportReport$ = lvgReport
END FUNCTION

SUB lvReport (s AS STRING)
    IF INSTR("; " + lvgReport + ";", "; " + s + ";") THEN EXIT SUB
    IF LEN(lvgReport) > 2000 THEN EXIT SUB
    IF lvgReport <> "" THEN lvgReport = lvgReport + "; "
    lvgReport = lvgReport + s
END SUB

' The end of an import: the notes in order, or the song from before (was, with
' its chosen track) when there is an error, nothing to sing, or a song of more
' than four hours (a broken file; it could not be rendered).
FUNCTION lvImported& (was AS STRING, trackWas AS LONG)
    DIM er AS STRING, ok AS LONG, rep AS STRING
    IF lvgErr = "" AND lvgN = 0 THEN lvgErr = "no notes to sing in it"
    IF lvgErr = "" THEN
        IF SongLength > 14400 THEN lvgErr = "a song of more than four hours"
    END IF
    IF lvgErr <> "" THEN
        er = lvgErr: rep = lvgReport
        ok = SongFromText(was)
        SongUseTrack trackWas
        lvgErr = er: lvgReport = rep
        EXIT FUNCTION
    END IF
    SongSort
    lvgTrNow = 1
    lvImported& = -1
END FUNCTION

' A lyric as other programs write it: without line ends and without the hyphen
' that joins it to the next syllable.
FUNCTION lvForeignLyric$ (s AS STRING)
    DIM t AS STRING
    t = lvTrim$(lvOneLine$(s))
    DO WHILE LEN(t) > 1 AND RIGHT$(t, 1) = "-": t = LEFT$(t, LEN(t) - 1): LOOP
    DO WHILE LEN(t) > 1 AND LEFT$(t, 1) = "-": t = MID$(t, 2): LOOP
    IF t = "-" OR t = "_" OR t = "+" THEN t = "~"
    lvForeignLyric$ = lvTrim$(t)
END FUNCTION

' The notes of track t without a lyric hold the vowel before them, when the
' track has lyrics: other programs leave such notes empty.
SUB lvHoldEmpty (t AS LONG)
    DIM i AS LONG, any AS LONG
    FOR i = 1 TO lvgN
        IF lvgNote(i).track = t THEN
            IF lvgNote(i).lyric <> "" THEN any = -1 ELSE IF any THEN lvgNote(i).lyric = "~"
        END IF
    NEXT
END SUB

' A number of n bytes, the high byte first; 0 past the end.
FUNCTION lvBig# (b AS STRING, p AS LONG, n AS LONG)
    DIM i AS LONG, v AS DOUBLE
    IF p < 1 OR p + n - 1 > LEN(b) THEN EXIT FUNCTION
    FOR i = 0 TO n - 1: v = v * 256 + ASC(b, p + i): NEXT
    lvBig# = v
END FUNCTION

' A number of a MIDI file with 7 bits to a byte; p moves behind it.
FUNCTION lvVarNum# (b AS STRING, p AS LONG, fin AS LONG)
    DIM i AS LONG, v AS DOUBLE, c AS LONG
    FOR i = 1 TO 4
        IF p > fin THEN EXIT FOR
        c = ASC(b, p): p = p + 1
        v = v * 128 + (c AND 127)
        IF c < 128 THEN EXIT FOR
    NEXT
    lvVarNum# = v
END FUNCTION

' A Standard MIDI File (format 0 or 1): every channel of every track with notes
' becomes a track of the song; tempos, time signatures, markers (as sections)
' and lyrics are read. Channel 10 (drums) is left out.
FUNCTION lvReadMidi& (b AS STRING)
    DIM was AS STRING, now AS LONG, fmt AS LONG, tpq AS DOUBLE, perSec AS DOUBLE, p AS LONG, fin AS LONG, ln AS DOUBLE
    DIM trk AS LONG, tick AS DOUBLE, status AS LONG, c AS LONG, kind AS LONG, ch AS LONG, ky AS LONG, v AS LONG
    DIM k AS LONG, i AS LONG, ly AS LONG, s AS STRING, t AS LONG, m AS LONG, best AS LONG, bestN AS LONG
    DIM bpm AS DOUBLE, u AS LONG, g AS LONG, a AS LONG, cc AS LONG
    IF LEFT$(b, 4) <> "MThd" OR LEN(b) < 14 OR lvBig(b, 5, 4) < 6 OR lvBig(b, 5, 4) > LEN(b) THEN lvgErr = "not a MIDI file": EXIT FUNCTION
    fmt = lvBig(b, 9, 2)
    IF fmt > 1 THEN lvgErr = "a MIDI file of format" + STR$(fmt) + " (only 0 and 1 are read)": EXIT FUNCTION
    IF ASC(b, 13) >= 128 THEN
        ' times in parts of a second: read as 120 beats a minute
        c = 256 - ASC(b, 13)
        IF c = 29 THEN perSec = 30 / 1.001 ELSE perSec = c
        perSec = perSec * ASC(b, 14)
        tpq = perSec / 2
        lvReport "times are in seconds, the tempo is set to 120"
    ELSE
        tpq = lvBig(b, 13, 2)
    END IF
    IF tpq <= 0 THEN lvgErr = "a MIDI file without a time division": EXIT FUNCTION
    was = SongText$: now = lvgTrNow: s = lvgReport
    SongNew
    lvgReport = s
    REDIM ls(1 TO 64) AS STRING, lk(1 TO 64) AS LONG
    DIM openN(0 TO 15, 0 TO 127) AS LONG, chTrack(0 TO 15) AS LONG
    p = 9 + lvBig(b, 5, 4)
    DO WHILE p + 8 <= LEN(b)
        ln = lvBig(b, p + 4, 4)
        fin = LEN(b)
        IF ln < fin - (p + 7) THEN fin = p + 7 + ln ELSE IF ln > fin - (p + 7) THEN lvReport "the file is cut short"
        IF MID$(b, p, 4) = "MTrk" THEN
            trk = trk + 1: tick = 0: status = 0: p = p + 8: s = ""
            FOR i = 0 TO 15: chTrack(i) = 0: FOR k = 0 TO 127: openN(i, k) = 0: NEXT: NEXT
            DO WHILE p <= fin
                tick = tick + lvVarNum(b, p, fin)
                IF p > fin THEN EXIT DO
                IF tick * lvgTpq / tpq > 2000000000 THEN lvgErr = "a song of more than four hours": EXIT DO
                t = CLNG(tick * lvgTpq / tpq)
                c = ASC(b, p)
                ' (a byte under 128: the same kind of event as before. The standard forbids
                ' that behind a text or a sysex message, but some programs write it)
                IF c >= 240 THEN
                    p = p + 1
                ELSEIF c >= 128 THEN
                    p = p + 1: status = c
                ELSE
                    c = status
                END IF
                IF c = 0 THEN lvReport "a track that cannot be read to its end": EXIT DO
                kind = c \ 16: ch = c AND 15
                IF c = 255 THEN
                    IF p > fin THEN EXIT DO
                    m = ASC(b, p): p = p + 1
                    ln = lvVarNum(b, p, fin)
                    IF ln > fin - p + 1 THEN ln = fin - p + 1
                    s = MID$(b, p, ln)
                    SELECT CASE m
                        CASE 3
                            IF NOT Utf8_IsValid(s) THEN s = ""
                            s = lvTrim$(lvOneLine$(s))
                            IF trk = 1 AND lvgTitle = "" THEN lvgTitle = s
                            IF trk <= UBOUND(ls) AND s <> "" THEN ls(trk) = s ' (names, until the lyrics are given out)
                        CASE 5
                            ly = ly + 1
                            IF ly = 1 THEN REDIM lyT(1 TO 256) AS LONG, lyS(1 TO 256) AS STRING, lyK(1 TO 256) AS LONG
                            IF ly > UBOUND(lyT) THEN
                                REDIM _PRESERVE lyT(1 TO ly * 2) AS LONG
                                REDIM _PRESERVE lyS(1 TO ly * 2) AS STRING
                                REDIM _PRESERVE lyK(1 TO ly * 2) AS LONG
                            END IF
                            IF NOT Utf8_IsValid(s) THEN s = "": lvReport "lyrics that are not UTF-8"
                            lyT(ly) = t: lyS(ly) = lvForeignLyric$(s): lyK(ly) = trk
                        CASE 6
                            IF Utf8_IsValid(s) THEN SongSection t, s
                        CASE 81
                            IF LEN(s) >= 3 AND perSec = 0 THEN
                                IF lvBig(s, 1, 3) > 0 THEN
                                    ' (microseconds are whole numbers: 545455 is 110)
                                    bpm = INT(60000000# / lvBig(s, 1, 3) * 1000 + .5) / 1000
                                    IF lvTempoOk(bpm) THEN SongTempoAt t, bpm ELSE lvReport "a tempo outside 10..1000"
                                END IF
                            END IF
                        CASE 88
                            IF LEN(s) >= 2 THEN
                                IF ASC(s, 2) <= 5 THEN u = 2 ^ ASC(s, 2) ELSE u = 0
                                IF lvMeterOk(LTRIM$(STR$(ASC(s, 1))) + "/" + LTRIM$(STR$(u))) THEN SongMeterAt t, ASC(s, 1), u ELSE lvReport "a time signature"
                            END IF
                        CASE 47
                            p = p + ln: EXIT DO
                    END SELECT
                    p = p + ln
                ELSEIF c = 240 OR c = 247 THEN
                    ln = lvVarNum(b, p, fin)
                    IF ln > fin - p + 1 THEN EXIT DO
                    p = p + ln
                ELSEIF c > 240 THEN
                    lvReport "a track that cannot be read to its end": EXIT DO
                ELSE
                    IF p > fin THEN EXIT DO
                    ky = ASC(b, p) AND 127: p = p + 1: v = 0
                    IF kind <> 12 AND kind <> 13 THEN
                        IF p > fin THEN EXIT DO
                        v = ASC(b, p) AND 127: p = p + 1
                    END IF
                    IF kind = 8 OR kind = 9 THEN
                        IF ch = 9 THEN
                            lvReport "drums (channel 10)"
                        ELSE
                            ' a key that is down is let go by its own end or its next start
                            i = openN(ch, ky)
                            IF i THEN
                                k = t - lvgNote(i).start: IF k < 1 THEN k = 1
                                lvgNote(i).length = k: openN(ch, ky) = 0
                            END IF
                            IF kind = 9 AND v > 0 THEN
                                IF chTrack(ch) = 0 THEN
                                    g = g + 1
                                    IF g = 1 THEN
                                        chTrack(ch) = 1
                                    ELSE
                                        chTrack(ch) = SongAddTrack("")
                                        IF chTrack(ch) = 0 THEN lvgErr = "": chTrack(ch) = -1: lvReport "tracks after the 32nd"
                                    END IF
                                    IF chTrack(ch) > 0 THEN
                                        IF g > UBOUND(lk) THEN REDIM _PRESERVE lk(1 TO g * 2) AS LONG
                                        lk(chTrack(ch)) = trk
                                    END IF
                                END IF
                                IF chTrack(ch) > 0 THEN
                                    lvgTrNow = chTrack(ch)
                                    i = SongAddNote(t, 1, ky, "")
                                    lvgNote(i).vel = v: openN(ch, ky) = i
                                END IF
                            END IF
                        END IF
                    END IF
                END IF
            LOOP
            ' notes that were never let go end with the track
            FOR i = 0 TO 15
                FOR k = 0 TO 127
                    IF openN(i, k) THEN
                        IF t > lvgNote(openN(i, k)).start THEN lvgNote(openN(i, k)).length = t - lvgNote(openN(i, k)).start
                        lvReport "notes without an end"
                    END IF
                NEXT
            NEXT
        END IF
        IF lvgErr <> "" THEN EXIT DO
        p = fin + 1
    LOOP
    IF lvgErr = "" AND lvgN > 0 THEN
        FOR i = 1 TO lvgTrN
            IF lk(i) >= 1 AND lk(i) <= UBOUND(ls) THEN lvgTrName(i) = ls(lk(i))
            FOR k = 1 TO i - 1
                IF lvgTrName(k) <> "" AND lvgTrName(k) = lvgTrName(i) THEN lvgTrName(i) = LTRIM$(lvgTrName(i) + STR$(i)): EXIT FOR
            NEXT
        NEXT
        IF fmt = 0 AND lvgTrN = 1 THEN lvgTrName(1) = ""
        SongSort
        ' the lyrics of each track of the file go to the song's track that starts
        ' the most notes with them: first of the same track of the file
        a = 1
        DO WHILE a <= ly
            m = a
            DO WHILE m < ly
                IF lyK(m + 1) <> lyK(a) THEN EXIT DO
                m = m + 1
            LOOP
            best = 0: bestN = 0
            FOR u = 1 TO 2
                FOR i = 1 TO lvgTrN
                    IF (lk(i) = lyK(a)) = (u = 1) THEN
                        cc = lvGiveLyrics(lyT(), lyS(), a, m, i, 0)
                        IF cc > bestN THEN bestN = cc: best = i
                    END IF
                NEXT
                IF best THEN EXIT FOR
            NEXT
            IF best THEN
                cc = lvGiveLyrics(lyT(), lyS(), a, m, best, -1)
                IF cc < m - a + 1 THEN lvReport "lyrics that start without a note"
            ELSE
                lvReport "lyrics that start without a note"
            END IF
            a = m + 1
        LOOP
        FOR i = 1 TO lvgTrN: lvHoldEmpty i: NEXT
    END IF
    lvReadMidi& = lvImported(was, now)
END FUNCTION

' The lyrics a..m go to the notes of track t that start with them (1/128 more or
' less); give = 0 only counts them. The notes must be in order.
FUNCTION lvGiveLyrics& (lyT() AS LONG, lyS() AS STRING, a AS LONG, m AS LONG, t AS LONG, give AS LONG)
    DIM i AS LONG, k AS LONG, n AS LONG
    i = 1
    FOR k = a TO m
        IF lyS(k) = "" THEN
            n = n + 1 ' (an empty one: nothing to sing)
        ELSE
            DO WHILE i <= lvgN
                IF lvgNote(i).track = t AND lvgNote(i).start >= lyT(k) - 15 THEN EXIT DO
                i = i + 1
            LOOP
            IF i > lvgN THEN EXIT FOR
            IF lvgNote(i).start <= lyT(k) + 15 THEN
                n = n + 1
                IF give THEN lvgNote(i).lyric = lyS(k)
                i = i + 1
            END IF
        END IF
    NEXT
    lvGiveLyrics& = n
END FUNCTION

' Writes the song as a Standard MIDI File, format 1: a track with the title, the
' tempos, time signatures and sections, then the tracks of the song with their
' notes and lyrics (UTF-8). Notes before tick 0 start at 0.
SUB SongSaveMidi (file AS STRING)
    DIM b AS STRING, t AS LONG, i AS LONG, n AS LONG, u AS LONG, k AS LONG, ch AS LONG, s AS LONG, e AS LONG, s1 AS STRING
    lvInit
    lvgErr = ""
    REDIM ev(1 TO lvgN * 3 + lvgTmN + lvgMtN + lvgScN + 4) AS STRING, ks(1 TO lvgN * 3 + lvgTmN + lvgMtN + lvgScN + 4) AS DOUBLE
    REDIM idx(1 TO lvgN * 3 + lvgTmN + lvgMtN + lvgScN + 4) AS LONG
    b = "MThd" + lvBytes$(6, 4) + lvBytes$(1, 2) + lvBytes$(lvgTrN + 1, 2) + lvBytes$(lvgTpq, 2)
    IF lvgTitle <> "" THEN lvMidiEvent ev(), ks(), n, 0, 0, lvMeta$(3, lvgTitle)
    FOR i = 1 TO lvgMtN
        k = 0: u = lvgMtUnit(i)
        DO WHILE u > 1: u = u \ 2: k = k + 1: LOOP
        lvMidiEvent ev(), ks(), n, lvgMtTick(i), 1, lvMeta$(88, CHR$(lvgMtBeats(i)) + CHR$(k) + CHR$(24) + CHR$(8))
    NEXT
    FOR i = 1 TO lvgTmN
        IF lvgTmTick(i) >= 0 THEN lvMidiEvent ev(), ks(), n, lvgTmTick(i), 1, lvMeta$(81, lvBytes$(CLNG(60000000# / lvgTmBpm(i)), 3))
    NEXT
    FOR i = 1 TO lvgScN
        IF lvgScTick(i) >= 0 THEN lvMidiEvent ev(), ks(), n, lvgScTick(i), 1, lvMeta$(6, lvgScName(i))
    NEXT
    b = b + lvMidiTrack$(ev(), ks(), idx(), n)
    FOR t = 1 TO lvgTrN
        n = 0
        ch = (t - 1) MOD 15: IF ch >= 9 THEN ch = ch + 1 ' (channel 10 is for drums)
        IF lvgTrName(t) <> "" THEN lvMidiEvent ev(), ks(), n, 0, 0, lvMeta$(3, lvgTrName(t))
        FOR i = 1 TO lvgN
            IF lvgNote(i).track = t AND lvgNote(i).pitch >= 0 AND lvgNote(i).pitch <= 127 THEN
                s = lvgNote(i).start: e = lvLater(s, lvgNote(i).length)
                IF s < 0 THEN s = 0
                IF e > s THEN
                    s1 = lvgNote(i).lyric: IF s1 = "" THEN s1 = "a"
                    k = lvClamp(lvgNote(i).vel, 1, 127)
                    lvMidiEvent ev(), ks(), n, s, 2, lvMeta$(5, s1)
                    lvMidiEvent ev(), ks(), n, s, 2, CHR$(144 + ch) + CHR$(lvgNote(i).pitch) + CHR$(k)
                    lvMidiEvent ev(), ks(), n, e, 1, CHR$(128 + ch) + CHR$(lvgNote(i).pitch) + CHR$(64)
                END IF
            END IF
        NEXT
        b = b + lvMidiTrack$(ev(), ks(), idx(), n)
    NEXT
    lvWriteFile file, b
END SUB

' Puts an event in the list; of those at one tick a lower rank comes first.
SUB lvMidiEvent (ev() AS STRING, ks() AS DOUBLE, n AS LONG, tick AS LONG, rank AS LONG, s AS STRING)
    n = n + 1: ev(n) = s: ks(n) = tick * 4# + rank
END SUB

FUNCTION lvMeta$ (kind AS LONG, s AS STRING)
    lvMeta$ = CHR$(255) + CHR$(kind) + lvVar$(LEN(s)) + s
END FUNCTION

' v in n bytes, the high byte first.
FUNCTION lvBytes$ (v AS LONG, n AS LONG)
    DIM i AS LONG, r AS STRING, x AS LONG
    x = v
    FOR i = 1 TO n: r = CHR$(x AND 255) + r: x = x \ 256: NEXT
    lvBytes$ = r
END FUNCTION

' v with 7 bits to a byte.
FUNCTION lvVar$ (v AS LONG)
    DIM r AS STRING, x AS LONG
    x = v: r = CHR$(x AND 127): x = x \ 128
    DO WHILE x > 0: r = CHR$(128 OR (x AND 127)) + r: x = x \ 128: LOOP
    lvVar$ = r
END FUNCTION

FUNCTION lvMidiTrack$ (ev() AS STRING, ks() AS DOUBLE, idx() AS LONG, n AS LONG)
    DIM i AS LONG, tick AS LONG, last AS LONG, r AS STRING, d AS LONG
    FOR i = 1 TO n: idx(i) = i: NEXT
    lvSortKeys ks(), idx(), n
    FOR i = 1 TO n
        tick = INT(ks(i) / 4)
        ' (a time difference has 28 bits at most: an empty text event in between)
        DO WHILE tick - last > &HFFFFFFF
            r = r + lvVar$(&HFFFFFFF) + lvMeta$(1, ""): last = last + &HFFFFFFF
        LOOP
        d = tick - last
        r = r + lvVar$(d) + ev(idx(i)): last = tick
    NEXT
    r = r + CHR$(0) + CHR$(255) + CHR$(47) + CHR$(0)
    lvMidiTrack$ = "MTrk" + lvBytes$(LEN(r), 4) + r
END FUNCTION

' A UST file of UTAU: notes one after the other, with length, lyric, pitch,
' loudness, vibrato and tempo. The text is Shift-JIS, or UTF-8 when the file says
' so. Pitch bends (PBS, PBW ...) and flags are left out.
FUNCTION lvReadUst& (b AS STRING)
    DIM was AS STRING, now AS LONG, at AS LONG, line1 AS STRING, p AS LONG, nm AS STRING, v AS STRING, x AS DOUBLE
    DIM inNote AS LONG, tick AS DOUBLE, ln AS DOUBLE, ly AS STRING, pitch AS LONG, vel AS DOUBLE, vbr AS STRING, bpm AS DOUBLE
    DIM delta AS DOUBLE, dur AS DOUBLE, hasD AS LONG, lastPos AS DOUBLE, sjis AS LONG, i AS LONG, seen AS LONG, bad AS LONG, setting AS LONG
    IF INSTR(b, "[#") = 0 THEN lvgErr = "not a UST file": EXIT FUNCTION
    was = SongText$: now = lvgTrNow
    SongNew
    sjis = NOT Utf8_IsValid(b)
    IF INSTR(LCASE$(LEFT$(b, 1000)), "charset=utf-8") THEN sjis = 0
    at = 1
    DO
        IF at <= LEN(b) THEN line1 = lvTrim$(lvNextLine$(b, at)) ELSE line1 = "[#TRACKEND]"
        IF LEFT$(line1, 2) = "[#" THEN
            IF inNote THEN
                seen = seen + 1
                IF hasD = 3 THEN tick = lastPos + delta: ln = dur
                IF ln < 0 OR tick < 0 OR tick + ln > 2000000000 THEN lvgErr = "a length that is not right in note" + STR$(seen): EXIT DO
                ' a tempo in a note counts from there on
                IF bpm THEN
                    IF lvTempoOk(bpm) THEN SongTempoAt tick, bpm ELSE lvReport "a tempo outside 10..1000"
                END IF
                IF ly <> "" AND LCASE$(ly) <> "r" AND ln >= 1 THEN
                    IF pitch < 0 OR pitch > 127 THEN
                        lvReport "notes with a pitch outside 0..127"
                    ELSE
                        i = SongAddNote(tick, ln, pitch, ly)
                        lvgNote(i).vel = lvClamp(vel, 0, 127)
                        IF vbr <> "" THEN lvUstVibrato i, vbr
                    END IF
                END IF
                lastPos = tick: tick = tick + ln
            END IF
            IF line1 = "[#TRACKEND]" THEN EXIT DO
            inNote = lvDigits(MID$(line1, 3, LEN(line1) - 3)): setting = (line1 = "[#SETTING]")
            ln = 0: ly = "": pitch = 60: vel = 100: vbr = "": bpm = 0: hasD = 0
        ELSE
            p = INSTR(line1, "=")
            IF p > 1 THEN
                nm = LEFT$(line1, p - 1): v = lvTrim$(MID$(line1, p + 1)): x = lvVal(v)
                IF setting THEN
                    IF nm = "Tempo" THEN
                        IF lvTempoOk(x) THEN SongTempo x ELSE lvReport "a tempo outside 10..1000"
                    ELSEIF nm = "ProjectName" THEN
                        bad = 0: IF sjis THEN v = lvSjis$(v, bad)
                        IF NOT bad THEN SongSetTitle v
                    END IF
                ELSEIF inNote THEN
                    SELECT CASE nm
                        CASE "Length": ln = INT(x)
                        CASE "Delta": delta = INT(x): hasD = hasD OR 1
                        CASE "Duration": dur = INT(x): hasD = hasD OR 2
                        CASE "NoteNum": pitch = lvClamp(x, -1, 128)
                        CASE "Intensity": IF v <> "" THEN vel = x
                        CASE "VBR": vbr = v
                        CASE "Tempo": bpm = x
                        CASE "Lyric"
                            bad = 0
                            IF sjis THEN v = lvSjis$(v, bad)
                            IF bad OR NOT Utf8_IsValid(v) THEN lvReport "lyrics that are not kana or letters"
                            IF NOT Utf8_IsValid(v) THEN v = "a"
                            ly = lvUstLyric$(v)
                    END SELECT
                END IF
            END IF
        END IF
    LOOP
    lvReadUst& = lvImported(was, now)
END FUNCTION

' The syllable of a UST lyric: "a か" (the vowel before and the sound) is か, a "?"
' before it is a mark of UTAU.
FUNCTION lvUstLyric$ (s AS STRING)
    DIM t AS STRING, p AS LONG
    t = lvTrim$(s)
    IF LEFT$(t, 1) = "?" THEN t = MID$(t, 2)
    p = INSTR(t, " ")
    DO WHILE p
        t = lvTrim$(MID$(t, p + 1)): p = INSTR(t, " ")
    LOOP
    lvUstLyric$ = lvForeignLyric$(t)
END FUNCTION

' VBR=65,180,35,...: the part of the note with vibrato (percent), the time of a
' swing (ms), its depth (cents).
SUB lvUstVibrato (i AS LONG, s AS STRING)
    DIM t AS STRING, k AS LONG, part AS DOUBLE, ms AS DOUBLE, depth AS DOUBLE
    t = s
    FOR k = 1 TO LEN(t)
        IF MID$(t, k, 1) = "," THEN MID$(t, k, 1) = " "
    NEXT
    part = lvVal(lvItem$(t, 1)): ms = lvVal(lvItem$(t, 2)): depth = lvVal(lvItem$(t, 3))
    IF part <= 0 OR depth <= 0 OR ms <= 0 THEN lvgNote(i).vib = 0: EXIT SUB
    IF part > 100 THEN part = 100
    lvgNote(i).vib = lvClamp(depth, 0, 200): lvgNote(i).rate = lvClamp(1000 / ms, .5, 12): lvgNote(i).delay = 1 - part / 100
END SUB

' Shift-JIS as UTF-8: letters, hiragana, katakana and the long mark. bad is set
' when there is anything else (kanji), which is left out.
FUNCTION lvSjis$ (s AS STRING, bad AS LONG)
    DIM p AS LONG, a AS LONG, c AS LONG, r AS STRING
    p = 1
    DO WHILE p <= LEN(s)
        a = ASC(s, p)
        IF a < 128 THEN
            r = r + CHR$(a)
        ELSEIF (a >= &HA1 AND a <= &HDF) OR p = LEN(s) THEN
            bad = -1 ' (half-width kana, half a character)
        ELSE
            p = p + 1: c = ASC(s, p)
            IF a = &H82 AND c >= &H9F AND c <= &HF1 THEN
                r = r + lvU8$(&H3041 + c - &H9F)
            ELSEIF a = &H83 AND c >= &H40 AND c <= &H96 AND c <> &H7F THEN
                IF c > &H7F THEN c = c - 1
                r = r + lvU8$(&H30A1 + c - &H40)
            ELSEIF a = &H81 AND c = &H5B THEN
                r = r + lvU8$(&H30FC)
            ELSEIF a = &H81 AND c = &H40 THEN
                r = r + " "
            ELSE
                bad = -1
            END IF
        END IF
        p = p + 1
    LOOP
    lvSjis$ = r
END FUNCTION

' A MusicXML score (score-partwise, not compressed): each voice of each part
' becomes a track, with tied notes joined, the first line of lyrics, tempos and
' time signatures. Repeats are sung once, grace and cue notes are left out.
FUNCTION lvReadXml& (b AS STRING)
    DIM was AS STRING, now AS LONG, p AS LONG, q AS LONG, tg AS STRING, nm AS STRING, txt AS STRING, shut AS LONG, k AS LONG, t AS LONG
    DIM ticks AS DOUBLE, bar AS DOUBLE, far AS DOUBLE, div AS DOUBLE, dur AS DOUBLE, parts AS LONG, partId AS STRING, pid AS STRING
    DIM inNote AS LONG, chord AS LONG, rest AS LONG, skip AS LONG, tieA AS LONG, tieZ AS LONG, stp AS STRING, oct AS LONG, alter AS DOUBLE
    DIM voice1 AS STRING, ly AS STRING, lyN AS LONG, inLy AS LONG, s0 AS DOUBLE, lastS AS DOUBLE, beats AS STRING, unit AS STRING
    DIM chrom AS LONG, octs AS LONG, pitch AS LONG, i AS LONG, joined AS LONG, tn AS LONG, x AS DOUBLE, names AS STRING, hasPitch AS LONG
    IF LEFT$(b, 2) = "PK" THEN lvgErr = "a compressed score (.mxl): save it as .musicxml": EXIT FUNCTION
    IF LEFT$(b, 2) = CHR$(255) + CHR$(254) OR LEFT$(b, 2) = CHR$(254) + CHR$(255) THEN lvgErr = "a score in UTF-16: save it as UTF-8": EXIT FUNCTION
    IF INSTR(b, "<score-timewise") THEN lvgErr = "a score of the kind score-timewise is not read": EXIT FUNCTION
    IF INSTR(b, "<score-partwise") = 0 THEN lvgErr = "not a MusicXML score": EXIT FUNCTION
    IF NOT Utf8_IsValid(b) THEN lvgErr = "a score that is not UTF-8": EXIT FUNCTION
    was = SongText$: now = lvgTrNow
    SongNew
    DIM trKey(1 TO lvgMaxTracks) AS STRING
    div = 1: p = 1
    DO
        q = INSTR(p, b, "<")
        IF q = 0 THEN EXIT DO
        txt = MID$(b, p, q - p)
        IF MID$(b, q, 4) = "<!--" THEN
            p = INSTR(q, b, "-->"): IF p = 0 THEN EXIT DO
            p = p + 3
        ELSEIF MID$(b, q, 2) = "<?" OR MID$(b, q, 2) = "<!" THEN
            p = INSTR(q, b, ">"): IF p = 0 THEN EXIT DO
            p = p + 1
        ELSE
            p = lvTagEnd(b, q): IF p = 0 THEN EXIT DO
            tg = MID$(b, q + 1, p - q - 1): p = p + 1
            shut = (LEFT$(tg, 1) = "/")
            IF shut THEN tg = MID$(tg, 2)
            FOR k = 1 TO LEN(tg)
                IF ASC(tg, k) <= 32 OR ASC(tg, k) = 47 THEN EXIT FOR
            NEXT
            nm = LEFT$(tg, k - 1)
            IF NOT shut THEN
                SELECT CASE nm
                    CASE "score-part": pid = lvAttr$(tg, "id")
                    CASE "part"
                        partId = lvAttr$(tg, "id"): parts = parts + 1
                        ticks = 0: bar = 0: far = 0: div = 1: chrom = 0: octs = 0
                    CASE "measure": bar = ticks: far = ticks
                    CASE "note"
                        inNote = -1: chord = 0: rest = 0: skip = 0: tieA = 0: tieZ = 0: stp = "": oct = 4: alter = 0
                        voice1 = "1": ly = "": lyN = 0: dur = 0: hasPitch = 0
                    CASE "transpose": chrom = 0: octs = 0
                    CASE "chord": chord = -1
                    CASE "rest": rest = -1
                    CASE "grace": IF inNote THEN skip = -1: lvReport "grace notes"
                    CASE "cue": IF inNote THEN skip = -1: lvReport "cue notes"
                    CASE "tie"
                        IF lvAttr$(tg, "type") = "start" THEN tieA = -1
                        IF lvAttr$(tg, "type") = "stop" THEN tieZ = -1
                    CASE "lyric"
                        ' the first line of lyrics
                        lyN = lyN + 1
                        inLy = (lyN = 1)
                        IF lvAttr$(tg, "number") = "1" AND lyN > 1 THEN inLy = -1: ly = ""
                        IF lyN > 1 THEN lvReport "verses after the first"
                    CASE "extend": IF inLy AND ly = "" THEN ly = "~"
                    CASE "repeat", "ending": lvReport "repeats (sung once)"
                    CASE "sound"
                        x = lvVal(lvAttr$(tg, "tempo"))
                        IF x > 0 THEN
                            IF lvTempoOk(x) THEN SongTempoAt ticks, x ELSE lvReport "a tempo outside 10..1000"
                        END IF
                END SELECT
                IF RIGHT$(tg, 1) = "/" AND nm = "note" THEN inNote = 0
                IF RIGHT$(tg, 1) = "/" AND nm = "lyric" THEN inLy = 0
            ELSE
                SELECT CASE nm
                    CASE "work-title", "movement-title": IF lvgTitle = "" THEN SongSetTitle lvUnXml$(txt)
                    CASE "part-name": names = names + CHR$(10) + pid + "=" + lvTrim$(lvOneLine$(lvUnXml$(txt)))
                    CASE "divisions": IF lvVal(txt) > 0 THEN div = lvVal(txt)
                    CASE "beats": beats = lvTrim$(txt)
                    CASE "beat-type": unit = lvTrim$(txt)
                    CASE "time"
                        IF parts = 1 THEN
                            IF lvMeterOk(beats + "/" + unit) THEN SongMeterAt ticks, lvVal(beats), lvVal(unit) ELSE lvReport "a time signature"
                        END IF
                    CASE "chromatic": chrom = lvClamp(lvVal(txt), -127, 127)
                    CASE "octave-change": octs = lvClamp(lvVal(txt), -10, 10)
                    CASE "step": IF inNote THEN stp = lvTrim$(txt): hasPitch = -1
                    CASE "alter": alter = lvClamp(lvVal(txt), -3, 3)
                    CASE "octave": IF inNote THEN oct = lvClamp(lvVal(txt), -1, 10)
                    CASE "voice": IF inNote THEN voice1 = lvTrim$(txt)
                    CASE "text": IF inLy THEN ly = ly + lvUnXml$(txt)
                    CASE "lyric": inLy = 0
                    CASE "duration": dur = lvVal(txt)
                    CASE "backup": ticks = ticks - dur * lvgTpq / div: dur = 0: IF ticks < bar THEN ticks = bar
                    CASE "forward": ticks = ticks + dur * lvgTpq / div: dur = 0
                    CASE "measure": ticks = far
                    CASE "note"
                        inNote = 0
                        IF dur < 0 THEN dur = 0
                        IF chord THEN s0 = lastS ELSE s0 = ticks
                        x = dur * lvgTpq / div
                        IF s0 + x > 2000000000 THEN lvgErr = "a song of more than four hours": EXIT DO
                        IF NOT chord AND NOT skip THEN lastS = ticks: ticks = ticks + x
                        IF NOT rest AND NOT skip AND hasPitch AND x >= .5 THEN
                            k = INSTR("C D EF G A B", stp)
                            pitch = -1
                            IF k > 0 AND LEN(stp) = 1 AND stp <> " " THEN pitch = (oct + 1) * 12 + k - 1 + CLNG(alter) + chrom + octs * 12
                            IF pitch < 0 OR pitch > 127 THEN
                                lvReport "notes with a pitch outside 0..127"
                            ELSE
                                ' the track of this voice of this part
                                tn = 0
                                FOR t = 1 TO lvgTrN
                                    IF trKey(t) = partId + CHR$(10) + voice1 THEN tn = t: EXIT FOR
                                NEXT
                                IF tn = 0 AND trKey(1) = "" THEN
                                    tn = 1
                                ELSEIF tn = 0 THEN
                                    tn = SongAddTrack("")
                                    IF tn = 0 THEN lvgErr = "": lvReport "voices after the 32nd"
                                END IF
                                IF tn THEN
                                    IF trKey(tn) = "" THEN trKey(tn) = partId + CHR$(10) + voice1: lvgTrName(tn) = lvPartName$(names, partId, tn)
                                    lvgTrNow = tn: joined = 0
                                    IF tieZ THEN
                                        ' the note this one goes on: one of the last of the track
                                        k = 0
                                        FOR i = lvgN TO 1 STEP -1
                                            IF lvgNote(i).track = tn THEN
                                                k = k + 1
                                                IF lvgNote(i).pitch = pitch AND ABS(lvgNote(i).start + lvgNote(i).length - s0) < 2 THEN joined = i: EXIT FOR
                                                IF k > 16 THEN EXIT FOR
                                            END IF
                                        NEXT
                                    END IF
                                    IF joined THEN
                                        lvgNote(joined).length = CLNG(s0 + x) - lvgNote(joined).start
                                    ELSE
                                        i = SongAddNote(CLNG(s0), CLNG(s0 + x) - CLNG(s0), pitch, lvForeignLyric$(ly))
                                    END IF
                                END IF
                            END IF
                        END IF
                        IF ticks > far THEN far = ticks
                END SELECT
                IF ticks > far THEN far = ticks
                IF ticks > 2000000000 THEN lvgErr = "a song of more than four hours": EXIT DO
            END IF
        END IF
    LOOP
    IF lvgErr = "" THEN
        SongSort
        FOR t = 1 TO lvgTrN: lvHoldEmpty t: NEXT
    END IF
    lvReadXml& = lvImported(was, now)
END FUNCTION

' The ">" that ends the tag at q (one inside quotes does not count).
FUNCTION lvTagEnd& (b AS STRING, q AS LONG)
    DIM p AS LONG, c AS LONG, quote AS LONG
    FOR p = q + 1 TO LEN(b)
        c = ASC(b, p)
        IF quote THEN
            IF c = quote THEN quote = 0
        ELSEIF c = 34 OR c = 39 THEN
            quote = c
        ELSEIF c = 62 THEN
            lvTagEnd& = p: EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

' The value of an attribute of a tag, "" when it has none.
FUNCTION lvAttr$ (tg AS STRING, nm AS STRING)
    DIM p AS LONG, q AS LONG, c AS STRING
    p = 1
    DO
        p = INSTR(p, tg, nm)
        IF p < 2 THEN EXIT FUNCTION
        q = p + LEN(nm)
        IF ASC(tg, p - 1) <= 32 THEN
            DO WHILE MID$(tg, q, 1) = " ": q = q + 1: LOOP
            IF MID$(tg, q, 1) = "=" THEN
                q = q + 1
                DO WHILE MID$(tg, q, 1) = " ": q = q + 1: LOOP
                c = MID$(tg, q, 1)
                p = INSTR(q + 1, tg, c)
                IF p > q AND (c = "'" OR c = CHR$(34)) THEN lvAttr$ = lvUnXml$(MID$(tg, q + 1, p - q - 1))
                EXIT FUNCTION
            END IF
        END IF
        p = q
    LOOP
END FUNCTION

' Text of an XML file with its &amp; &lt; &#3585; as the characters they stand for.
FUNCTION lvUnXml$ (s AS STRING)
    DIM p AS LONG, q AS LONG, w AS STRING, r AS STRING, c AS LONG
    IF INSTR(s, "&") = 0 THEN lvUnXml$ = s: EXIT FUNCTION
    p = 1
    DO WHILE p <= LEN(s)
        q = INSTR(p, s, ";")
        IF MID$(s, p, 1) = "&" AND q > p AND q - p < 12 THEN
            w = MID$(s, p + 1, q - p - 1): p = q + 1
            SELECT CASE w
                CASE "amp": r = r + "&"
                CASE "lt": r = r + "<"
                CASE "gt": r = r + ">"
                CASE "quot": r = r + CHR$(34)
                CASE "apos": r = r + "'"
                CASE ELSE
                    c = 0
                    IF LEFT$(w, 2) = "#x" THEN c = VAL("&H" + MID$(w, 3)) ELSE IF LEFT$(w, 1) = "#" THEN c = VAL(MID$(w, 2))
                    IF c > 31 AND c < &H110000 THEN r = r + lvU8$(c)
            END SELECT
        ELSE
            r = r + MID$(s, p, 1): p = p + 1
        END IF
    LOOP
    lvUnXml$ = r
END FUNCTION

' The name of a part from the list "id=name" on lines, not one that is taken.
FUNCTION lvPartName$ (names AS STRING, id AS STRING, tn AS LONG)
    DIM p AS LONG, q AS LONG, s AS STRING, t AS LONG
    p = INSTR(names + CHR$(10), CHR$(10) + id + "=")
    IF p = 0 THEN EXIT FUNCTION
    p = p + LEN(id) + 2
    q = INSTR(p, names, CHR$(10)): IF q = 0 THEN q = LEN(names) + 1
    s = MID$(names, p, q - p)
    t = SongTrackNumber(s)
    IF t > 0 AND t <> tn THEN s = s + STR$(tn)
    lvPartName$ = s
END FUNCTION

'-------------------------------------------------------------------------------
' Lyrics with their times
'-------------------------------------------------------------------------------

' The lyrics of a track with the times they are sung at in the WAV file of the
' song: format1 is "lrc" (a time for each line), "elrc" (LRC with a time for each
' syllable too), "srt" (subtitles) or "txt" (only the lines). A line ends at a
' rest, at a new section, or at a bar once it is long.
FUNCTION SongLyricsText$ (format1 AS STRING, OPTIONAL track AS LONG = 1)
    DIM r AS STRING, i AS LONG, k AS LONG, n AS LONG, w AS STRING, nl AS STRING, line1 AS STRING, fresh AS LONG, f AS STRING
    DIM t0 AS DOUBLE, t1 AS DOUBLE, a AS DOUBLE, z AS DOUBLE, cnt AS LONG, no AS LONG, sec AS LONG, was AS STRING, latin AS LONG, wl AS LONG, prevBar AS LONG
    DIM timed AS STRING, sn AS LONG
    lvInit
    nl = CHR$(10): f = LCASE$(format1)
    IF f <> "lrc" AND f <> "elrc" AND f <> "srt" AND f <> "txt" THEN lvgErr = "unknown format: " + format1: EXIT FUNCTION
    IF lvgN = 0 THEN EXIT FUNCTION
    was = lvgErr
    ' the sound starts before tick 0 (SingLead)
    lvFindLead
    IF lvPlain THEN lvgPlanTr = 1: lvPlanNotes
    lvgErr = was
    IF (f = "lrc" OR f = "elrc") AND lvgTitle <> "" THEN r = "[ti:" + lvOneLine$(lvgTitle) + "]" + nl
    REDIM idx(1 TO lvgN) AS LONG, ks(1 TO lvgN) AS DOUBLE
    FOR i = 1 TO lvgN
        IF lvgNote(i).track = track THEN n = n + 1: idx(n) = i: ks(n) = lvgNote(i).start
    NEXT
    lvSortKeys ks(), idx(), n
    fresh = -1
    FOR k = 1 TO n + 1
        IF k <= n THEN
            i = idx(k)
            a = SongSeconds(lvgNote(i).start) + lvgLead: z = SongSeconds(lvLater(lvgNote(i).start, lvgNote(i).length)) + lvgLead
            sn = 0
            FOR sec = 1 TO lvgScN
                IF lvgScTick(sec) <= lvgNote(i).start THEN sn = sec
            NEXT
            IF cnt > 0 THEN
                IF a - t1 >= .4 OR sn <> no OR (cnt >= 12 AND SongBar(lvgNote(i).start) <> prevBar) THEN fresh = -1
            END IF
        ELSE
            fresh = -1
        END IF
        IF fresh AND cnt > 0 THEN
            SELECT CASE f
                CASE "lrc": r = r + "[" + lvClock$(t0, 0) + "]" + line1 + nl
                CASE "elrc": r = r + "[" + lvClock$(t0, 0) + "]" + timed + nl
                CASE "srt": wl = wl + 1: r = r + LTRIM$(STR$(wl)) + nl + lvClock$(t0, 1) + " --> " + lvClock$(t1, 1) + nl + line1 + nl + nl
                CASE "txt": r = r + line1 + nl
            END SELECT
            cnt = 0
        END IF
        IF k <= n THEN
            IF cnt = 0 THEN line1 = "": timed = "": t0 = a: latin = 0: no = sn: fresh = 0
            w = lvgNote(i).lyric
            IF LEFT$(w, 1) = "[" OR w = "~" OR w = lvU8$(&H30FC) AND cnt = 0 THEN w = ""
            IF w <> "" THEN
                ' Thai and kana are written together, words of letters apart
                IF line1 <> "" AND (latin OR SingLanguage$(w) = "romaji") THEN line1 = line1 + " ": timed = timed + " "
                latin = (SingLanguage$(w) = "romaji")
                line1 = line1 + w: timed = timed + "<" + lvClock$(a, 0) + ">" + w
                cnt = cnt + 1
            END IF
            t1 = z: prevBar = SongBar(lvgNote(i).start)
        END IF
    NEXT
    SongLyricsText$ = r
END FUNCTION

' Writes the lyrics with their times to a file: its name ends in .lrc, .srt or
' .txt. -1 when it went well.
FUNCTION SongSaveLyrics& (file AS STRING, OPTIONAL track AS LONG = 1)
    DIM t AS STRING
    lvInit
    lvgErr = ""
    t = SongLyricsText$(LCASE$(RIGHT$(file, 3)), track)
    IF lvgErr <> "" THEN lvgErr = "not a name for lyrics (.lrc .srt .txt): " + file: EXIT FUNCTION
    IF t = "" THEN lvgErr = "the track has no lyrics": EXIT FUNCTION
    lvWriteFile file, t
    SongSaveLyrics& = (lvgErr = "")
END FUNCTION

' Seconds as 01:02.34 (kind 0, LRC) or 00:01:02,345 (kind 1, SRT).
FUNCTION lvClock$ (seconds AS DOUBLE, kind AS LONG)
    DIM u AS _INTEGER64, s AS DOUBLE
    s = seconds: IF s < 0 THEN s = 0
    IF kind = 0 THEN
        u = INT(s * 100 + .5)
        lvClock$ = lvPad$(u \ 6000, 2) + ":" + lvPad$((u \ 100) MOD 60, 2) + "." + lvPad$(u MOD 100, 2)
    ELSE
        u = INT(s * 1000 + .5)
        lvClock$ = lvPad$(u \ 3600000, 2) + ":" + lvPad$((u \ 60000) MOD 60, 2) + ":" + lvPad$((u \ 1000) MOD 60, 2) + "," + lvPad$(u MOD 1000, 3)
    END IF
END FUNCTION

FUNCTION lvPad$ (v AS _INTEGER64, n AS LONG)
    DIM s AS STRING
    s = LTRIM$(STR$(v))
    IF LEN(s) < n THEN s = STRING$(n - LEN(s), 48) + s
    lvPad$ = s
END FUNCTION
