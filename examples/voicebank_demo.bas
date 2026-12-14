' How a voicebank is made and used, without a microphone: the built-in male
' voice sings each syllable once, the takes are added to the folder
' "demobank" (VoiceBankAddSample works out the timing and writes voice.txt),
' and then a tune is sung with the samples, moved to every note's pitch and
' length. With your own recordings, do the same with your WAV files - or use
' the Bank panel of the studio.
'$IMPORT:'lyricvox'
$CONSOLE:ONLY
DIM bank AS STRING, list AS STRING, a AS STRING, k AS LONG, n AS LONG, ok AS LONG

bank = "demobank"
list = "a i u e o ka ki ku ke ko sa shi su se so ta to na ni no ra ri ru ma mo"
VoiceBankWriteList bank, list ' reclist.txt: what to record
FOR k = 1 TO 25
    a = Word$(list, k)
    SongNew
    SongSetVoice "male"
    SongScript "t60 vib=0 r:8 A3:4 " + a ' one syllable, on A3
    n = SingRender
    SingSaveWav "take.wav"
    IF NOT VoiceBankAddSample(bank, a, "take.wav") THEN PRINT SongError$: SYSTEM 1
NEXT
KILL "take.wav"
ok = VoiceBankLoad(bank)
PRINT "voicebank "; bank; ":"; VoiceBankCount; "samples; still to record: "; VoiceBankMissing$(bank); "."

SongNew
SongSetVoice bank
SongScript "t104 l8 o3 C E G:4 E:4 C:4 | D F A:4 G:2 | sa ku ra no ki no shi ta de"
PRINT "the song needs: "; VoiceBankNeeded$
ok = SingToWav("voicebank_demo.wav")
IF SingMissing$ <> "" THEN PRINT "not in the bank, sung on its vowel: "; SingMissing$
IF ok THEN PRINT "wrote voicebank_demo.wav"
SYSTEM

FUNCTION Word$ (s AS STRING, k AS LONG)
    DIM t AS STRING, i AS LONG
    t = LTRIM$(s) + " "
    FOR i = 1 TO k - 1
        t = LTRIM$(MID$(t, INSTR(t, " ") + 1))
    NEXT
    Word$ = LEFT$(t, INSTR(t, " ") - 1)
END FUNCTION
