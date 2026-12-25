' The mix: tracks with volume and pan, mute and solo, a backing file, effects,
' fades, count-in and metronome, stereo files. Everything is measured.
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM i AS LONG, n AS LONG, m AS LONG, ok AS LONG, a AS DOUBLE, b AS DOUBLE, k AS LONG, pcm AS STRING, x AS DOUBLE
CONST Tune = "t120 vib=0 port=0 r:4 C4:2 a r:4"

' the same song sung the short way and through the mixer
SongNew: SongScript Tune
n = SingRender
REDIM plain(0 TO n) AS SINGLE
FOR i = 0 TO n - 1: plain(i) = SingSample(i): NEXT
SongSetTrackName 1, "one"
m = SingRender
PRINT "a name changes nothing: "; Same(plain(), n)
SongTrackSet 1, "volume", 50
m = SingRender
PRINT "nor does the mixer (only one track): "; m = n; Same(plain(), n)
PRINT "both sides are the same: "; SidesDiffer = 0

PRINT "-- pan"
FOR k = -100 TO 100 STEP 50
    SongTrackSet 1, "pan", k
    n = SingRender
    a = Rms(1, .7, 1.3): b = Rms(2, .7, 1.3)
    IF k = -100 THEN PRINT "left only: "; b < .0001; a > .05
    IF k = 100 THEN PRINT "right only: "; a < .0001; b > .05
    ' equal power: at half way the sides are tan(67.5 degrees) apart
    IF ABS(k) = 50 THEN PRINT "half way: "; Near(a / b, 2.4142 ^ (-k / 50))
    IF k = 0 THEN PRINT "middle: "; Near(a, b)
NEXT

PRINT "-- two tracks"
SongNew
SongScript "t60 vib=0 port=0 l1 A3 a"
n = SongAddTrack("high", "child")
SongScript "r:1 A4:1 a"
n = SingRender
PRINT "each in its place: "; Near(SingMeasurePitch(1, 3), 220); Near(SingMeasurePitch(5, 7), 440)
SongTrackSet 2, "volume", 50
n = SingRender
a = Peak(.1, 3.9): b = Peak(4.1, 7.9)
PRINT "the second half as loud: "; b / a > .4 AND b / a < .62
SongTrackSet 1, "mute", 1: n = SingRender
PRINT "muted: "; SingMeasureLevel(1, 3) = 0; SingMeasureLevel(5, 7) > .05
SongTrackSet 1, "mute", 0: SongTrackSet 1, "solo", 1: n = SingRender
PRINT "solo: "; SingMeasureLevel(1, 3) > .05; SingMeasureLevel(5, 7) = 0
SongTrackSet 1, "solo", 0
' the pitch curve is that of the chosen track
SongUseTrack 1: SingPlan: PRINT "SingCurve: "; Near(SingCurve(2), 57);
SongUseTrack 2: SingPlan: PRINT Near(SingCurve(6), 69)
ok = SingTrackToWav(2, "stem.wav"): PRINT "one track alone: "; ok; SingMeasureLevel(1, 3) = 0; SingMeasureLevel(5, 7) > .05
PRINT SingTrackToWav(9, "stem.wav"); " "; SongError$
' the first consonant of any track has room before tick 0
SongNew
SongScript "t120 C4 a track=B E4 sa"
n = SingRender
PRINT "lead: "; SingLead > .05; SingSampleAt(0) = CLNG(SingLead * 44100)
' the same notes in two tracks are two singers
SongNew
SongScript "t120 vib=0 C4:1 a track=B C4:1 a"
SongTrackSet 1, "pan", -100: SongTrackSet 2, "pan", 100
n = SingRender: PRINT "two singers: "; SidesDiffer > 1000

PRINT "-- a backing file"
' one second: 1000 Hz on the left, 500 Hz on the right, at 48000 Hz
FOR i = 0 TO 47999
    pcm = pcm + MKI$(CLNG(12000 * SIN(6.283185307179586# * 1000 * i / 48000))) + MKI$(CLNG(12000 * SIN(6.283185307179586# * 500 * i / 48000)))
NEXT
SaveFile "band.wav", "RIFF" + MKL$(36 + LEN(pcm)) + "WAVEfmt " + MKL$(16) + MKI$(1) + MKI$(2) + MKL$(48000) + MKL$(192000) + MKI$(4) + MKI$(16) + "data" + MKL$(LEN(pcm)) + pcm
SongNew
SongScript "t120 vib=0 A3:2 a"
PRINT SongSetBacking("band.wav", 100, 3); " "; SongBacking$; SongBackingVolume; SongBackingStart
n = SingRender
PRINT "it makes the sound longer: "; Near(n / 44100 - SingLead, 4)
PRINT "left and right: "; Tone(1, 1000, 3.1, 3.9) > .1; Tone(1, 500, 3.1, 3.9) < .001; Tone(2, 500, 3.1, 3.9) > .1; Tone(2, 1000, 3.1, 3.9) < .001
PRINT "nothing before it: "; Rms(1, 2, 2.95) < .0001
ok = SongSetBacking("band.wav", 50, -.75): n = SingRender
PRINT "its start left out: "; Tone(1, 1000, .02, .2) > .05; Tone(1, 1000, .3, .5) < .01
SaveFile "bad.wav", "not a sound at all, but longer than a header would be"
ok = SongSetBacking("bad.wav"): PRINT "bad file: "; ok; SingToStereoWav("m.wav"); " "; SongError$
PRINT SongSetBacking("none.wav"); SingToWav("m.wav"); " "; SongError$; SongSetBacking("")

PRINT "-- echo, reverb, chorus"
SongNew: SongScript "t120 vib=0 A3:16 ta"
n = SingRender
SongTrackSet 1, "echo", 50: SongTrackSet 1, "echotime", 500: SongTrackSet 1, "echoback", 50
m = SingRender
a = Rms(1, .02, .12)
PRINT "echoes, half as loud each: "; m > n; Close2(Rms(1, .52, .62) / a, .5); Close2(Rms(1, 1.02, 1.12) / a, .25); Close2(Rms(1, 1.52, 1.62) / a, .125); Rms(1, .3, .45) < a / 50
SongTrackSet 1, "echo", 0
SongSet "reverb", 50
m = SingRender: a = Rms(1, .02, .12)
PRINT "a room dies away: "; Rms(1, .3, .6) > a / 60; Rms(1, .3, .6) < a / 2; Rms(1, 1.5, 1.8) < Rms(1, .3, .6) / 2; Rms(1, m / 44100 - SingLead - .1, m / 44100 - SingLead) < .002; SidesDiffer > 1000
SongSet "room", 100: m = SingRender
PRINT "a big one longer: "; Rms(1, 1.5, 1.8) > a / 60
SongSet "reverb", 0: SongSet "chorus", 60: m = SingRender
PRINT "chorus: "; SidesDiffer > 1000

PRINT "-- tone controls"
' noise of five sines through the filters, against the same without them
pcm = ""
FOR i = 0 TO 44099
    x = SIN(6.283185307179586# * 50 * i / 44100) + SIN(6.283185307179586# * 1500 * i / 44100) + SIN(6.283185307179586# * 15000 * i / 44100)
    pcm = pcm + MKI$(CLNG(1500 * x))
NEXT
SaveFile "tones.wav", "RIFF" + MKL$(36 + LEN(pcm)) + "WAVEfmt " + MKL$(16) + MKI$(1) + MKI$(1) + MKL$(44100) + MKL$(88200) + MKI$(2) + MKI$(16) + "data" + MKL$(LEN(pcm)) + pcm
Tones "", 0
Tones "low", 12
Tones "mid", -12
Tones "high", 6

PRINT "-- fades"
SongNew: SongScript "t60 vib=0 A3:1 a"
SongSet "fadein", 2: SongSet "fadeout", 1
n = SingRender
PRINT Rms(1, .1, .3) < Rms(1, 2.2, 2.4) / 4; Rms(1, .9, 1.1) < Rms(1, 2.2, 2.4) * .75; ABS(SingSampleSide(n - 1, 1)) < .0001; Rms(1, 3.8, 3.9) < Rms(1, 2.8, 2.9) / 1.5

PRINT "-- count-in and metronome"
SongNew
SongMeter 3, 4
SongScript "t120 vib=0 C4:2. la"
SongSet "countin", 2
n = SingRender
PRINT "two bars of three: "; Near(SingLead, 3); Clicks(-3, -.2)
SongSet "countin", 0: SongSet "metronome", 100: SongTrackSet 1, "mute", 1
SongMeterAt 1440, 6, 8
SongUseTrack 1: SongScript "C4:2."
n = SingRender
PRINT "quarters, then eighths: "; Clicks(-.02, 1.49); Clicks(1.49, 2.99)

PRINT "-- files"
SongNew: SongScript Tune: SongTrackSet 1, "pan", -100
PRINT SingToStereoWav("st.wav"); FileInfo$("st.wav")
SingSaveStereoWav "part.wav", .5, .75: PRINT FileInfo$("part.wav")
SingSaveWavFrom "part.wav", .5, .75: PRINT FileInfo$("part.wav")
SingSaveWavFrom "part.wav", 1: PRINT FileInfo$("part.wav"); SingSampleCount - CLNG((1 + SingLead) * 44100)
SingSaveStereoWav "no such folder/x.wav": PRINT SongError$
SongNew: n = SongAddTrack("empty", ""): PRINT "no notes: "; SingRender > 0; SingSample(100); " ["; SongError$; "]"
SYSTEM

FUNCTION Same& (p() AS SINGLE, n AS LONG)
    DIM i AS LONG, bad AS LONG
    IF SingSampleCount <> n THEN EXIT FUNCTION
    FOR i = 0 TO n - 1
        IF ABS(p(i) - SingSample(i)) > .00001 THEN bad = bad + 1
    NEXT
    Same& = (bad = 0)
END FUNCTION

FUNCTION SidesDiffer&
    DIM i AS LONG, k AS LONG
    FOR i = 0 TO SingSampleCount - 1
        IF ABS(SingSampleSide(i, 1) - SingSampleSide(i, 2)) > .001 THEN k = k + 1
    NEXT
    SidesDiffer& = k
END FUNCTION

FUNCTION Rms# (side AS LONG, t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, s AS DOUBLE, a AS LONG, b AS LONG
    a = (t0 + SingLead) * 44100: b = (t1 + SingLead) * 44100
    FOR i = a TO b - 1: s = s + SingSampleSide(i, side) ^ 2: NEXT
    Rms# = SQR(s / (b - a))
END FUNCTION

FUNCTION Peak# (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, m AS DOUBLE
    FOR i = (t0 + SingLead) * 44100 TO (t1 + SingLead) * 44100
        IF ABS(SingSample(i)) > m THEN m = ABS(SingSample(i))
    NEXT
    Peak# = m
END FUNCTION

' how loud one frequency is
FUNCTION Tone# (side AS LONG, hz AS DOUBLE, t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, c AS DOUBLE, s AS DOUBLE, a AS LONG, n AS LONG
    a = (t0 + SingLead) * 44100: n = (t1 - t0) * 44100
    FOR i = 0 TO n - 1
        c = c + SingSampleSide(a + i, side) * COS(6.283185307179586# * hz * i / 44100)
        s = s + SingSampleSide(a + i, side) * SIN(6.283185307179586# * hz * i / 44100)
    NEXT
    Tone# = 2 * SQR(c * c + s * s) / n
END FUNCTION

SUB Tones (nm AS STRING, db AS DOUBLE)
    DIM a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, ok AS LONG
    SongNew: SongScript "t120 A3:16 a": SongTrackSet 1, "mute", 1
    ok = SongSetBacking("tones.wav")
    IF nm <> "" THEN SongSet nm, db
    ok = SingRender
    a = Tone(1, 50, .2, .8): b = Tone(1, 1500, .2, .8): c = Tone(1, 15000, .2, .8)
    ' in decibels, against the tone that the filter leaves alone
    IF nm = "low" OR nm = "mid" OR nm = "" THEN PRINT nm; " "; Decibels(a / c); Decibels(b / c) ELSE PRINT nm; " "; Decibels(b / a); Decibels(c / a)
END SUB

FUNCTION Decibels& (x AS DOUBLE)
    Decibels& = CLNG(20 * LOG(x) / LOG(10))
END FUNCTION

FUNCTION Clicks& (t0 AS DOUBLE, t1 AS DOUBLE)
    DIM i AS LONG, k AS LONG, quiet AS LONG
    quiet = 9999
    FOR i = (t0 + SingLead) * 44100 TO (t1 + SingLead) * 44100
        IF ABS(SingSample(i)) > .15 THEN
            IF quiet > 4000 THEN k = k + 1
            quiet = 0
        ELSE
            quiet = quiet + 1
        END IF
    NEXT
    Clicks& = k
END FUNCTION

FUNCTION Near& (a AS DOUBLE, b AS DOUBLE)
    Near& = ABS(a - b) <= ABS(b) * .015
END FUNCTION

FUNCTION Close2& (a AS DOUBLE, b AS DOUBLE)
    Close2& = ABS(a - b) <= b * .1
END FUNCTION

SUB SaveFile (nm AS STRING, b AS STRING)
    DIM f AS LONG
    f = FREEFILE
    OPEN nm FOR OUTPUT AS #f: CLOSE #f
    OPEN nm FOR BINARY AS #f
    PUT #f, 1, b
    CLOSE #f
END SUB

FUNCTION FileInfo$ (nm AS STRING)
    DIM b AS STRING, f AS LONG
    f = FREEFILE
    OPEN nm FOR BINARY AS #f
    b = SPACE$(LOF(f)): GET #f, 1, b: CLOSE #f
    FileInfo$ = STR$(CVI(MID$(b, 23, 2))) + " channels," + STR$(CVL(MID$(b, 25, 4))) + " Hz, block" + STR$(CVI(MID$(b, 33, 2))) + ", frames" + STR$(CVL(MID$(b, 41, 4)) \ CVI(MID$(b, 33, 2))) + ", size right" + STR$(CVL(MID$(b, 5, 4)) + 8 = LEN(b))
END FUNCTION
