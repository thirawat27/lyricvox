' Singing with the built-in voice: the pitch of every note (by
' autocorrelation and by zero crossings), vibrato, glides, timing, loudness,
' the same sound from the same seed, and the WAV file.
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM i AS LONG, n AS LONG, f AS DOUBLE, a AS DOUBLE, z AS DOUBLE, t0 AS DOUBLE, t1 AS DOUBLE, d AS DOUBLE
DIM lo AS DOUBLE, hi AS DOUBLE, c AS DOUBLE, k AS LONG, s1 AS DOUBLE, s2 AS DOUBLE

SongNew
SongScript "t120 vib=0 port=0 l4 A3 a C4 i E4 u A4 e C5 o r G3:2 a voice=female"
n = SingRender
PRINT "female, "; SongNoteCount; "notes"
FOR i = 1 TO SongNoteCount
    t0 = SongSeconds(SongNoteStart(i)): t1 = SongSeconds(SongNoteStart(i) + SongNoteLength(i)): d = t1 - t0
    f = 440 * 2 ^ ((SongNotePitch(i) - 69) / 12)
    a = SingMeasurePitch(t0 + .25 * d, t1 - .25 * d)
    z = ZeroCrossHz(t0 + .25 * d, t1 - .25 * d, f)
    PRINT SongNoteLyric$(i); " "; SongPitchName$(SongNotePitch(i)); CLNG(f); "Hz: autocorrelation "; Near$(a, f, .01); ", zero crossings "; Near$(z, f, .01)
NEXT

' the other voices sing the same pitches
FOR k = 1 TO 2
    SongNew
    IF k = 1 THEN SongSetVoice "male" ELSE SongSetVoice "child"
    SongScript "t120 vib=0 port=0 l4 E2 a A2 o E3 i A3 u"
    IF k = 2 THEN SongScript "t120 vib=0 port=0 l4 C5 a G5 o"
    n = SingRender
    FOR i = 1 TO SongNoteCount
        t0 = SongSeconds(SongNoteStart(i)): t1 = SongSeconds(SongNoteStart(i) + SongNoteLength(i)): d = t1 - t0
        f = 440 * 2 ^ ((SongNotePitch(i) - 69) / 12)
        PRINT SongVoice$; " "; SongPitchName$(SongNotePitch(i)); " "; Near$(SingMeasurePitch(t0 + .25 * d, t1 - .25 * d), f, .01)
    NEXT
NEXT

' vibrato: 60 cents at 5 Hz from the start of a long note
SongNew
SongScript "t60 vib=60 rate=5 delay=0 port=0 C4:1 a"
n = SingRender
lo = 999: hi = -999
FOR t0 = .6 TO 3.2 STEP .02
    c = 1200 * LOG(SingMeasurePitch(t0, t0 + .025) / 261.6256) / LOG(2)
    IF c < lo THEN lo = c
    IF c > hi THEN hi = c
NEXT
PRINT "vibrato: the pitch swings 120 cents: "; Within$(hi - lo, 95, 135); ", around the note: "; Within$(hi + lo, -30, 30)
c = 0
FOR t0 = .6 TO 3.2 STEP .02
    IF SingCurve(t0) > 60 + .3 THEN c = c + 1
NEXT
PRINT "SingCurve above the note part of the time: "; Within$(c, 25, 80)

' a glide between tied notes, and a bend into a note
SongNew
SongScript "t60 vib=0 port=200 C4:4 a G4:4 a r bend=-200 port=150 C4:4 a"
n = SingRender
c = 1200 * LOG(SingMeasurePitch(.98, 1.02) / 261.6256) / LOG(2)
PRINT "halfway through the glide C4 to G4: "; Within$(c, 200, 500)
c = 1200 * LOG(SingMeasurePitch(1.3, 1.6) / 261.6256) / LOG(2)
PRINT "then G4: "; Within$(c, 690, 710)
c = 69 + 12 * LOG(SingMeasurePitch(3.0, 3.04) / 440) / LOG(2)
PRINT "a bend starts below the note: "; Within$((60 - c) * 100, 80, 220)
c = 69 + 12 * LOG(SingMeasurePitch(3.4, 3.7) / 440) / LOG(2)
PRINT "and ends on it: "; Within$((60 - c) * 100, -10, 10)

' tied Thai notes: the slide out of one tone glides into the slide of the next
Largest "C4 C4 ไม่ ไม่"
Largest "C4 C4 ไม่ ~"
Largest "l8 C4 C4 C4 C4 หมา อ้า หมา ไม้"

' timing: a note after a rest starts on its beat and ends at its end
SongNew
SongScript "t120 vib=0 r:2 A3:4 a r:4 C4:2 a r"
n = SingRender
FOR i = 1 TO 2
    t0 = SongSeconds(SongNoteStart(i)): t1 = SongSeconds(SongNoteStart(i) + SongNoteLength(i))
    PRINT "note"; i; "starts: "; Within$((Onset(t0 - .15, t1) - t0) * 1000, -25, 25); ", ends: "; Within$((Offset(t0, t1 + .15) - t1) * 1000, -60, 25)
NEXT
PRINT "the first sample is tick"; SongTick(-SingLead); "and the note on tick 960 is at sample"; SingSampleAt(960)

' a consonant before the beat: s hisses (many zero crossings), the vowel does not
SongNew
SongScript "t100 vib=0 r:4 C4:2 sa"
n = SingRender
t0 = SongSeconds(480)
PRINT "s before the beat: "; Within$(ZeroRate(t0 - .07, t0 - .02), .2, 1); ", a after it: "; Within$(ZeroRate(t0 + .2, t0 + .4), 0, .1)

' loudness: vel=50 is softer than vel=100; i has more high sound than u
SongNew
SongScript "t120 vib=0 l2 C4 a vel=50 C4 a vel=100 C4 i C4 u"
n = SingRender
s1 = SingMeasureLevel(.3, .8): s2 = SingMeasureLevel(1.3, 1.8)
PRINT "vel 50 against vel 100: "; Within$(s2 / s1, .25, .7)
PRINT "i brighter than u: "; Within$(Band(2.3, 2.8, 2600) / Band(3.3, 3.8, 2600), 3, 1000)

' the same seed gives the same sound, sample for sample; another seed does not
SongNew
SongScript "t120 l4 C4 สวัสดี E4 G4:2 ครับ"
n = SingRender: s1 = Sum
n = SingRender: s2 = Sum
PRINT "seed 1 twice: ";
IF s1 = s2 THEN PRINT "the same" ELSE PRINT "different"
SongSetSeed 2
n = SingRender
PRINT "seed 2: ";
IF Sum = s1 THEN PRINT "the same" ELSE PRINT "different"

' the WAV file: 44100 Hz, 16-bit, mono
IF SingToWav("render.wav") THEN PRINT "wrote render.wav"
DIM h AS STRING
h = SPACE$(44)
i = FREEFILE
OPEN "render.wav" FOR BINARY AS #i
GET #i, 1, h
PRINT LEFT$(h, 4); " "; MID$(h, 9, 8); " format"; CVI(MID$(h, 21, 2)); "channels"; CVI(MID$(h, 23, 2)); "rate"; CVL(MID$(h, 25, 4)); "bytes/s"; CVL(MID$(h, 29, 4)); "block"; CVI(MID$(h, 33, 2)); "bits"; CVI(MID$(h, 35, 2)); " "; MID$(h, 37, 4)
PRINT "data = 2 bytes a sample: "; (CVL(MID$(h, 41, 4)) = 2 * SingSampleCount); ", RIFF size right: "; (CVL(MID$(h, 5, 4)) = LOF(i) - 8); ", file = 44 + data: "; (LOF(i) = 44 + 2 * SingSampleCount)
CLOSE #i
SYSTEM

' The largest step of the pitch in 5 ms.
SUB Largest (s AS STRING)
    DIM t AS DOUBLE, d AS DOUBLE, m AS DOUBLE
    SongNew
    SongScript "t120 vib=0 " + s
    SingPlan
    FOR t = 0 TO SongLength - .02 STEP .005
        d = ABS(SingCurve(t + .005) - SingCurve(t))
        IF d > m THEN m = d
    NEXT
    PRINT "no jump in "; s; ": "; Within$(m, 0, .5)
END SUB

FUNCTION Near$ (v AS DOUBLE, want AS DOUBLE, tol AS DOUBLE)
    IF ABS(v / want - 1) <= tol THEN Near$ = "ok" ELSE Near$ = "OFF (" + STR$(v) + ")"
END FUNCTION

FUNCTION Within$ (v AS DOUBLE, a AS DOUBLE, b AS DOUBLE)
    IF v >= a AND v <= b THEN Within$ = "ok" ELSE Within$ = "OFF (" + STR$(v) + ")"
END FUNCTION

FUNCTION Idx& (t AS DOUBLE)
    Idx& = CLNG((t + SingLead) * 44100)
END FUNCTION

' The pitch from the zero crossings of the sound, low-passed a little above
' the expected pitch so that only the fundamental is left.
FUNCTION ZeroCrossHz# (t0 AS DOUBLE, t1 AS DOUBLE, nearHz AS DOUBLE)
    DIM a AS LONG, b AS LONG, i AS LONG, x AS DOUBLE, k AS LONG, first AS DOUBLE, last AS DOUBLE, cnt AS LONG, prev AS DOUBLE
    DIM w0 AS DOUBLE, al AS DOUBLE, cw AS DOUBLE, b0 AS DOUBLE, b1 AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE, a0 AS DOUBLE
    DIM x1(1 TO 3) AS DOUBLE, x2(1 TO 3) AS DOUBLE, y1(1 TO 3) AS DOUBLE, y2(1 TO 3) AS DOUBLE, y AS DOUBLE
    w0 = 6.283185307179586# * nearHz * 1.4 / 44100: al = SIN(w0) / (2 * .7071): cw = COS(w0): a0 = 1 + al
    b0 = (1 - cw) / 2 / a0: b1 = (1 - cw) / a0: a1 = -2 * cw / a0: a2 = (1 - al) / a0
    a = Idx(t0) - 4410: b = Idx(t1)
    first = -1
    FOR i = a TO b
        x = SingSample(i)
        FOR k = 1 TO 3
            y = b0 * x + b1 * x1(k) + b0 * x2(k) - a1 * y1(k) - a2 * y2(k)
            x2(k) = x1(k): x1(k) = x: y2(k) = y1(k): y1(k) = y: x = y
        NEXT
        IF i > a + 4410 AND prev < 0 AND x >= 0 THEN
            IF first < 0 THEN first = i - x / (x - prev) ELSE last = i - x / (x - prev): cnt = cnt + 1
        END IF
        prev = x
    NEXT
    IF cnt > 0 THEN ZeroCrossHz# = cnt * 44100 / (last - first)
END FUNCTION

' Zero crossings a sample.
FUNCTION ZeroRate# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, cnt AS LONG
    FOR i = Idx(t0) TO Idx(t1) - 1
        IF (SingSample(i) < 0) <> (SingSample(i + 1) < 0) THEN cnt = cnt + 1
    NEXT
    ZeroRate# = cnt / (Idx(t1) - Idx(t0))
END FUNCTION

' Where the sound first gets to a tenth of its loudest between t0 and t1.
FUNCTION Onset# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, pk AS DOUBLE
    FOR i = Idx(t0) TO Idx(t1)
        IF ABS(SingSample(i)) > pk THEN pk = ABS(SingSample(i))
    NEXT
    FOR i = Idx(t0) TO Idx(t1)
        IF ABS(SingSample(i)) > pk * .1 THEN Onset# = i / 44100 - SingLead: EXIT FUNCTION
    NEXT
END FUNCTION

' Where the sound last is at a tenth of its loudest between t0 and t1.
FUNCTION Offset# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, pk AS DOUBLE
    FOR i = Idx(t0) TO Idx(t1)
        IF ABS(SingSample(i)) > pk THEN pk = ABS(SingSample(i))
    NEXT
    FOR i = Idx(t1) TO Idx(t0) STEP -1
        IF ABS(SingSample(i)) > pk * .1 THEN Offset# = i / 44100 - SingLead: EXIT FUNCTION
    NEXT
END FUNCTION

' The loudness above a frequency (a high-pass filter of two poles).
FUNCTION Band# (t0 AS DOUBLE, t1 AS DOUBLE, hz AS DOUBLE)
    DIM i AS LONG, x AS DOUBLE, y AS DOUBLE, s AS DOUBLE, x1 AS DOUBLE, x2 AS DOUBLE, y1 AS DOUBLE, y2 AS DOUBLE
    DIM w0 AS DOUBLE, al AS DOUBLE, cw AS DOUBLE, a0 AS DOUBLE, b0 AS DOUBLE, b1 AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE
    w0 = 6.283185307179586# * hz / 44100: al = SIN(w0) / (2 * .7071): cw = COS(w0): a0 = 1 + al
    b0 = (1 + cw) / 2 / a0: b1 = -(1 + cw) / a0: a1 = -2 * cw / a0: a2 = (1 - al) / a0
    FOR i = Idx(t0) TO Idx(t1)
        x = SingSample(i)
        y = b0 * x + b1 * x1 + b0 * x2 - a1 * y1 - a2 * y2
        x2 = x1: x1 = x: y2 = y1: y1 = y
        s = s + y * y
    NEXT
    Band# = s
END FUNCTION

FUNCTION Sum#
    DIM i AS LONG, s AS DOUBLE
    FOR i = 0 TO SingSampleCount - 1
        s = s + SingSample(i) * ((i MOD 997) + 1)
    NEXT
    Sum# = s
END FUNCTION
