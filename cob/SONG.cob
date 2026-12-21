      *SONG: a sound player written in COBOL.
      *SPDX-License-Identifier: MIT
      *
      *cobgl compiles this file to JavaScript and the browser calls it
      *48,000 times a second. Each call returns one sample for each ear
      *and you hear it. The EDIT ME block below is the whole score:
      *change a number, save, and the running song changes with it.
      *This file is not a description of the music. It is the music.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SONG.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *------------------------- EDIT ME ----------------------------*
      * The score. TEMPO, ROOT-NOTE, SCALE, BRIGHTNESS, ROOM, STEREO,
      * DRUMS and MELODY-SEED are the knobs. Each one is a number you
      * can change by editing this file. Save, and it plays.
       78 TEMPO        VALUE 132.0.       *> beats per minute
       78 ROOT-NOTE    VALUE 33.          *> semitones above C: 33 is A
       78 SCALE        VALUE 0.           *> 0 minor, 1 major, 2 dorian
      *>                                  *> 3 pentatonic
       78 BRIGHTNESS   VALUE 0.35.        *> 0.0 warm ... 1.0 glassy
       78 ROOM         VALUE 0.45.        *> 0.0 dry ... 0.9 cathedral
       78 STEREO       VALUE 0.65.        *> 0.0 mono ... 1.0 wide
       78 DRUMS        VALUE 1.           *> 0 quiet ... 1 drum kit
       78 MELODY-SEED  VALUE 1959.        *> any whole number
      *--------------------------------------------------------------*
       78 TWO-PI       VALUE 6.283185307.
      * Below is the instrument: two voices, a drum kit and a room.
      * You can edit it too, but the knobs above are the score.
       01 STATE.
          05 SAMPLE-NO      PIC S9(9) COMP-5 VALUE 0.
          05 SECONDS        COMP-2 VALUE 0.
          05 BEAT-NO        PIC S9(9) COMP-5 VALUE 0.
          05 BEAT-AGE       COMP-2 VALUE 0.
          05 NOTE-AGE       COMP-2 VALUE 0.
          05 BASS-AGE       COMP-2 VALUE 0.
          05 DICE           COMP-2 VALUE 0.371.
          05 NOISE          COMP-2 VALUE 0.618.
          05 HEAD           PIC S9(9) COMP-5 VALUE 1.
          05 I              COMP-2 VALUE 0.
          05 X              COMP-2 VALUE 0.
          05 WET            COMP-2 VALUE 0.
          05 TONE           COMP-2 VALUE 0.
          05 HARM           COMP-2 VALUE 0.
          05 DRY-L          COMP-2 VALUE 0.
          05 DRY-R          COMP-2 VALUE 0.
          05 MELODY-AT      COMP-2 VALUE 0.
          05 MELODY-HZ      COMP-2 VALUE 0.
          05 MELODY-LOUD    COMP-2 VALUE 0.
          05 MELODY-PAN     COMP-2 VALUE 0.5.
          05 BASS-AT        COMP-2 VALUE 0.
          05 BASS-HZ        COMP-2 VALUE 0.
          05 BASS-LOUD      COMP-2 VALUE 0.
          05 KICK-AT        COMP-2 VALUE 0.
          05 KICK-LOUD      COMP-2 VALUE 0.
          05 HAT-LOUD       COMP-2 VALUE 0.
       01 SCALE-TONES.
          05 STEP          COMP-2 OCCURS 7 TIMES.
       01 DELAY-LINE.
          05 ECHO-BUF      COMP-2 OCCURS 2400 TIMES.
       LINKAGE SECTION.
       01 CONSOLE.
          05 RATE          COMP-2.
       01 EARS.
          05 LEFT-EAR      COMP-2.
          05 RIGHT-EAR     COMP-2.
       PROCEDURE DIVISION USING CONSOLE EARS.
       PLAY-ONE-SAMPLE.
           IF SAMPLE-NO = 0
               MOVE MELODY-SEED TO DICE
               PERFORM ROLL-THE-DICE
               PERFORM LOAD-THE-SCALE
               PERFORM PICK-THE-BASS
               PERFORM NEXT-NOTE
           END-IF
           ADD 1 TO SAMPLE-NO
           COMPUTE SECONDS = SECONDS + 1.0 / RATE
           COMPUTE BEAT-AGE = BEAT-AGE + 1.0 / RATE
           COMPUTE NOTE-AGE = NOTE-AGE + 1.0 / RATE
           COMPUTE BASS-AGE = BASS-AGE + 1.0 / RATE
           IF BEAT-AGE * TEMPO >= 60.0
               MOVE 0 TO BEAT-AGE
               ADD 1 TO BEAT-NO
               PERFORM NEXT-NOTE
               PERFORM HIT-THE-DRUMS
               IF FUNCTION MOD(BEAT-NO, 4) = 0
                   PERFORM PICK-THE-BASS
               END-IF
           END-IF
           MOVE 0 TO DRY-L
           MOVE 0 TO DRY-R
           PERFORM SING
           PERFORM THUMP
           PERFORM THE-ROOM
           COMPUTE LEFT-EAR = DRY-L.
           COMPUTE RIGHT-EAR = DRY-R.
           COMPUTE LEFT-EAR = LEFT-EAR
               / (1.0 + FUNCTION ABS(LEFT-EAR) * 0.55).
           COMPUTE RIGHT-EAR = RIGHT-EAR
               / (1.0 + FUNCTION ABS(RIGHT-EAR) * 0.55).
           GOBACK.
       LOAD-THE-SCALE.
           EVALUATE SCALE
               WHEN 1
      *        major
               MOVE 0 TO STEP(1)
               MOVE 2 TO STEP(2)
               MOVE 4 TO STEP(3)
               MOVE 5 TO STEP(4)
               MOVE 7 TO STEP(5)
               MOVE 9 TO STEP(6)
               MOVE 11 TO STEP(7)
               WHEN 2
      *        dorian
               MOVE 0 TO STEP(1)
               MOVE 2 TO STEP(2)
               MOVE 3 TO STEP(3)
               MOVE 5 TO STEP(4)
               MOVE 7 TO STEP(5)
               MOVE 9 TO STEP(6)
               MOVE 10 TO STEP(7)
               WHEN 3
      *        pentatonic
               MOVE 0 TO STEP(1)
               MOVE 3 TO STEP(2)
               MOVE 5 TO STEP(3)
               MOVE 7 TO STEP(4)
               MOVE 10 TO STEP(5)
               MOVE 12 TO STEP(6)
               MOVE 15 TO STEP(7)
               WHEN OTHER
      *        minor
               MOVE 0 TO STEP(1)
               MOVE 2 TO STEP(2)
               MOVE 3 TO STEP(3)
               MOVE 5 TO STEP(4)
               MOVE 7 TO STEP(5)
               MOVE 8 TO STEP(6)
               MOVE 10 TO STEP(7)
           END-EVALUATE
       PICK-THE-BASS.
           MOVE 0 TO BASS-AGE
           MOVE 0 TO X
           IF FUNCTION MOD(BEAT-NO, 8) > 3
               MOVE 7.0 TO X
           END-IF
           COMPUTE BASS-HZ = 8.176 * 2.0 ** ((ROOT-NOTE + X) / 12.0)
           MOVE 0.34 TO BASS-LOUD.
       NEXT-NOTE.
           MOVE 0 TO NOTE-AGE
           PERFORM ROLL-THE-DICE
           IF DICE < 0.18
               MOVE 0 TO MELODY-LOUD
               EXIT PARAGRAPH
           END-IF
           PERFORM ROLL-THE-DICE
           COMPUTE I = FUNCTION INTEGER(DICE * 6.99) + 1
           MOVE 0 TO X
           PERFORM ROLL-THE-DICE
           IF DICE > 0.75
               MOVE 12.0 TO X
           END-IF
           COMPUTE X = ROOT-NOTE + 24.0 + X
           ADD STEP(I) TO X
           COMPUTE MELODY-HZ = 8.176 * 2.0 ** (X / 12.0)
           PERFORM ROLL-THE-DICE
           COMPUTE MELODY-LOUD = 0.10 + 0.09 * DICE
           PERFORM ROLL-THE-DICE
           COMPUTE MELODY-PAN = 0.15 + 0.70 * DICE
       ROLL-THE-DICE.
           COMPUTE DICE = DICE * 9301.0 + 0.49297
           COMPUTE DICE = DICE - FUNCTION INTEGER(DICE)
       SING.
           IF MELODY-LOUD > 0.0004
               COMPUTE MELODY-AT = MELODY-AT + MELODY-HZ / RATE
               COMPUTE X = MELODY-AT / 64.0
               COMPUTE X = (X - FUNCTION INTEGER(X)) * 64.0
               COMPUTE WET = FUNCTION SIN(SECONDS * 5.5) * 0.004
               COMPUTE X = X * TWO-PI * (1.0 + WET)
               COMPUTE TONE = FUNCTION SIN(X)
               COMPUTE HARM = FUNCTION SIN(X * 2.0) * 0.5
               COMPUTE HARM = HARM + FUNCTION SIN(X * 3.0) * 0.22
               COMPUTE TONE = TONE + BRIGHTNESS * HARM
               COMPUTE TONE = TONE * MELODY-LOUD
               COMPUTE X = FUNCTION MIN(1.0, NOTE-AGE * 40.0)
               COMPUTE TONE = TONE * X
               COMPUTE X = FUNCTION MIN(1.0, NOTE-AGE * 1.2)
               COMPUTE TONE = TONE * (1.0 - X)
               COMPUTE X = 0.5 + (MELODY-PAN - 0.5) * STEREO
               COMPUTE DRY-L = DRY-L + TONE * (1.0 - X)
               COMPUTE DRY-R = DRY-R + TONE * X
           END-IF
           IF BASS-LOUD > 0.0004
               COMPUTE BASS-AT = BASS-AT + BASS-HZ / RATE
               COMPUTE X = BASS-AT / 64.0
               COMPUTE X = (X - FUNCTION INTEGER(X)) * 64.0
               COMPUTE X = X * TWO-PI
               COMPUTE TONE = FUNCTION SIN(X)
               COMPUTE HARM = FUNCTION SIN(X * 2.0) * 0.3
               COMPUTE TONE = TONE + BRIGHTNESS * HARM
               COMPUTE TONE = TONE * BASS-LOUD
               COMPUTE X = FUNCTION MIN(1.0, BASS-AGE * 30.0)
               COMPUTE TONE = TONE * X
               COMPUTE X = FUNCTION MIN(1.0, BASS-AGE * 0.7)
               COMPUTE TONE = TONE * (1.0 - X)
               COMPUTE DRY-L = DRY-L + TONE * 0.8
               COMPUTE DRY-R = DRY-R + TONE * 0.8
           END-IF
       THUMP.
           IF DRUMS > 0.5
               COMPUTE NOISE = NOISE * 9301.0 + 0.49297
               COMPUTE NOISE = NOISE - FUNCTION INTEGER(NOISE)
               IF KICK-LOUD > 0.001
                   COMPUTE KICK-AT = KICK-AT + 1.0 / RATE
                   COMPUTE TONE = FUNCTION SIN(KICK-AT * TWO-PI * 65.0)
                   COMPUTE TONE = TONE * KICK-LOUD
                   COMPUTE DRY-L = DRY-L + TONE * 0.9
                   COMPUTE DRY-R = DRY-R + TONE * 0.9
                   COMPUTE KICK-LOUD = KICK-LOUD * (1.0 - 7.0 / RATE)
               END-IF
               IF HAT-LOUD > 0.001
                   COMPUTE TONE = (NOISE - 0.5) * 2.0 * HAT-LOUD
                   COMPUTE DRY-L = DRY-L + TONE * 0.30
                   COMPUTE DRY-R = DRY-R + TONE * 0.40
                   COMPUTE HAT-LOUD = HAT-LOUD * (1.0 - 30.0 / RATE)
               END-IF
           END-IF
       HIT-THE-DRUMS.
           IF DRUMS > 0.5
               IF FUNCTION MOD(BEAT-NO, 2) = 0
                   MOVE 0 TO KICK-AT
                   MOVE 0.9 TO KICK-LOUD
               END-IF
               IF FUNCTION MOD(BEAT-NO, 4) = 2
                   MOVE 0 TO KICK-AT
                   MOVE 0.55 TO KICK-LOUD
               END-IF
               PERFORM ROLL-THE-DICE
               COMPUTE HAT-LOUD = 0.10 + 0.14 * DICE
           END-IF
       THE-ROOM.
           COMPUTE WET = (DRY-L + DRY-R) * 0.5
           MOVE WET TO ECHO-BUF(HEAD)
           ADD 1 TO HEAD
           IF HEAD > 2400
               MOVE 1 TO HEAD
           END-IF
           COMPUTE WET = ECHO-BUF(HEAD) * ROOM * 0.8
           COMPUTE DRY-L = DRY-L + WET
           COMPUTE DRY-R = DRY-R + WET * 0.9
