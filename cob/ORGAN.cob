       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORGAN.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-LOUDSPEAKERS.
      *----------------------------------------------------------------
      * An organ, some bells and a very large room.
      *
      * Called 48,000 times a second. Each CALL returns one sample for
      * the left ear and one for the right. Nothing is recorded, and
      * the tune is made up as it goes along.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 TWO-PI               VALUE 6.283185307.
       78 A-ONE                VALUE 55.0.
       01 TIMEKEEPING.
          05 SAMPLE-NO         PIC S9(9) COMP-5 VALUE 0.
          05 BEAT-NO           PIC S9(9) COMP-5 VALUE 0.
          05 CHORD-NO          PIC S9(9) COMP-5 VALUE 0.
          05 BAR-AGE           COMP-2 VALUE 0.
          05 SECONDS           COMP-2 VALUE 0.
          05 KEY-NOW           COMP-2 VALUE 0.
       01 CHORD.
          05 NOTE              COMP-2 OCCURS 5 TIMES.
       01 PIPES.
          05 PIPE              OCCURS 10 TIMES.
             10 PIPE-HZ        COMP-2 VALUE 0.
             10 PIPE-AT        COMP-2 VALUE 0.
             10 PIPE-LOUD      COMP-2 VALUE 0.
             10 PIPE-WANT      COMP-2 VALUE 0.
       01 BELLS.
          05 BELL              OCCURS 6 TIMES.
             10 BELL-HZ        COMP-2 VALUE 0.
             10 BELL-AT        COMP-2 VALUE 0.
             10 BELL-LOUD      COMP-2 VALUE 0.
             10 BELL-PAN       COMP-2 VALUE 0.5.
       01 WORK-AREA.
          05 I                 PIC S9(9) COMP-5.
          05 BANK              PIC S9(9) COMP-5 VALUE 0.
          05 RAND              COMP-2 VALUE 0.371.
          05 PICK              PIC S9(9) COMP-5.
          05 SOUND             COMP-2.
          05 DRY-L             COMP-2.
          05 DRY-R             COMP-2.
          05 WET-L             COMP-2.
          05 WET-R             COMP-2.
          05 BREATH            COMP-2.
          05 DIN               COMP-2.
          05 X                 COMP-2.
      * The room: eight delay lines that feed back into themselves, and
      * a little of the treble lost in the stone each time round.
       01 ROOM.
          05 WALL              OCCURS 8 TIMES.
             10 WALL-LONG      PIC S9(9) COMP-5.
             10 WALL-AT        PIC S9(9) COMP-5.
             10 WALL-SOFT      COMP-2.
       01 ROOM-AIR.
          05 AIR-LINE          OCCURS 8 TIMES.
             10 AIR            COMP-2 OCCURS 6000 TIMES.

       LINKAGE SECTION.
       01 CONSOLE.
          05 RATE              COMP-2.
          05 MOOD              COMP-2.
       01 EARS.
          05 LEFT-EAR          COMP-2.
          05 RIGHT-EAR         COMP-2.

       PROCEDURE DIVISION USING CONSOLE EARS.
       PLAY-ONE-SAMPLE.
           IF SAMPLE-NO = 0
               PERFORM BUILD-THE-ROOM
               PERFORM CHANGE-CHORD
           END-IF
           ADD 1 TO SAMPLE-NO
           COMPUTE SECONDS = SECONDS + 1.0 / RATE
           COMPUTE BAR-AGE = BAR-AGE + 1.0 / RATE
           IF BAR-AGE > 0.46
               MOVE 0 TO BAR-AGE
               ADD 1 TO BEAT-NO
               IF FUNCTION MOD(BEAT-NO, 16) = 0
                   PERFORM CHANGE-CHORD
               END-IF
               PERFORM MAYBE-RING-A-BELL
           END-IF
           MOVE 0 TO DRY-L DRY-R
           PERFORM BLOW-THE-PIPES
           PERFORM SOUND-THE-BELLS
           PERFORM FILL-THE-ROOM
           COMPUTE LEFT-EAR = DRY-L * 0.46 + WET-L * 0.60
           COMPUTE RIGHT-EAR = DRY-R * 0.46 + WET-R * 0.60
      *    Never louder than this, whatever happens above.
           COMPUTE LEFT-EAR = LEFT-EAR
                   / (1.0 + FUNCTION ABS(LEFT-EAR) * 0.55)
           COMPUTE RIGHT-EAR = RIGHT-EAR
                   / (1.0 + FUNCTION ABS(RIGHT-EAR) * 0.55)
           GOBACK.

       BUILD-THE-ROOM.
           MOVE 2473 TO WALL-LONG(1)
           MOVE 2767 TO WALL-LONG(2)
           MOVE 3217 TO WALL-LONG(3)
           MOVE 3571 TO WALL-LONG(4)
           MOVE 3907 TO WALL-LONG(5)
           MOVE 4339 TO WALL-LONG(6)
           MOVE 4751 TO WALL-LONG(7)
           MOVE 5393 TO WALL-LONG(8)
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 8
               MOVE 1 TO WALL-AT(I)
               MOVE 0 TO WALL-SOFT(I)
           END-PERFORM.

      * Semitones above a low A. Minor, flat six, flat three, flat
      * seven, and round again by way of the fourth.
       CHANGE-CHORD.
           ADD 1 TO CHORD-NO
           MOVE MOOD TO KEY-NOW
           EVALUATE FUNCTION MOD(CHORD-NO, 6)
               WHEN 1
                   MOVE 5 TO NOTE(1)
                   MOVE 17 TO NOTE(2)
                   MOVE 24 TO NOTE(3)
                   MOVE 32 TO NOTE(4)
                   MOVE 36 TO NOTE(5)
               WHEN 2
                   MOVE 1 TO NOTE(1)
                   MOVE 20 TO NOTE(2)
                   MOVE 24 TO NOTE(3)
                   MOVE 29 TO NOTE(4)
                   MOVE 36 TO NOTE(5)
               WHEN 3
                   MOVE 8 TO NOTE(1)
                   MOVE 20 TO NOTE(2)
                   MOVE 24 TO NOTE(3)
                   MOVE 31 TO NOTE(4)
                   MOVE 39 TO NOTE(5)
               WHEN 4
                   MOVE 3 TO NOTE(1)
                   MOVE 22 TO NOTE(2)
                   MOVE 27 TO NOTE(3)
                   MOVE 31 TO NOTE(4)
                   MOVE 34 TO NOTE(5)
               WHEN 5
                   MOVE 10 TO NOTE(1)
                   MOVE 22 TO NOTE(2)
                   MOVE 25 TO NOTE(3)
                   MOVE 32 TO NOTE(4)
                   MOVE 37 TO NOTE(5)
               WHEN OTHER
                   MOVE 0 TO NOTE(1)
                   MOVE 19 TO NOTE(2)
                   MOVE 24 TO NOTE(3)
                   MOVE 31 TO NOTE(4)
                   MOVE 36 TO NOTE(5)
           END-EVALUATE
      *    Two sets of pipes take turns, so one chord fades in while
      *    the other is still fading out.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
               MOVE 0 TO PIPE-WANT(BANK * 5 + I)
           END-PERFORM
           COMPUTE BANK = 1 - BANK
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
               COMPUTE PIPE-HZ(BANK * 5 + I) = A-ONE
                       * 2.0 ** ((NOTE(I) + KEY-NOW) / 12.0)
               COMPUTE PIPE-WANT(BANK * 5 + I) = 0.30 - 0.030 * I
           END-PERFORM.

       ROLL-THE-DICE.
           COMPUTE RAND = RAND * 9301.0 + 0.49297
           COMPUTE RAND = RAND - FUNCTION INTEGER(RAND).

       MAYBE-RING-A-BELL.
           PERFORM ROLL-THE-DICE
           IF RAND > 0.58
               EXIT PARAGRAPH
           END-IF
           COMPUTE I = FUNCTION MOD(BEAT-NO, 6) + 1
           PERFORM ROLL-THE-DICE
           COMPUTE PICK = 2 + RAND * 3.999
           PERFORM ROLL-THE-DICE
           COMPUTE X = NOTE(PICK) + KEY-NOW + 12.0
           IF RAND > 0.62
               ADD 12.0 TO X
           END-IF
           COMPUTE BELL-HZ(I) = A-ONE * 2.0 ** (X / 12.0)
           MOVE 0 TO BELL-AT(I)
           COMPUTE BELL-LOUD(I) = 0.13 + 0.10 * RAND
           PERFORM ROLL-THE-DICE
           COMPUTE BELL-PAN(I) = 0.15 + 0.70 * RAND.

       BLOW-THE-PIPES.
           COMPUTE BREATH = 1.0 + 0.10 * FUNCTION SIN(SECONDS * 0.9)
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10
               COMPUTE PIPE-LOUD(I) = PIPE-LOUD(I)
                       + (PIPE-WANT(I) - PIPE-LOUD(I)) * 0.000022
               IF PIPE-LOUD(I) > 0.0004
                   COMPUTE X = PIPE-AT(I) + PIPE-HZ(I) / RATE
                   COMPUTE X = X - FUNCTION INTEGER(X / 64.0) * 64.0
                   MOVE X TO PIPE-AT(I)
                   COMPUTE X = X * TWO-PI
      *            An eight-foot stop, a four, a fifth above that and
      *            one slightly out of tune, so it shimmers.
                   COMPUTE SOUND = FUNCTION SIN(X)
                       + 0.34 * FUNCTION SIN(X * 2.0)
                       + 0.11 * FUNCTION SIN(X * 3.0)
                       + 0.055 * FUNCTION SIN(X * 4.0)
                   COMPUTE SOUND = SOUND + 0.42 * FUNCTION SIN(X
                       + SECONDS * 2.6 + I)
                   COMPUTE SOUND = SOUND * PIPE-LOUD(I) * BREATH * 0.42
                   COMPUTE X = 0.5 + 0.30 * FUNCTION SIN(I * 2.1)
                   COMPUTE DRY-L = DRY-L + SOUND * (1.0 - X)
                   COMPUTE DRY-R = DRY-R + SOUND * X
               END-IF
           END-PERFORM.

       SOUND-THE-BELLS.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 6
               IF BELL-LOUD(I) > 0.0003
                   COMPUTE BELL-AT(I) = BELL-AT(I) + 1.0 / RATE
                   COMPUTE X = BELL-AT(I) * BELL-HZ(I) * TWO-PI
                   COMPUTE SOUND = FUNCTION SIN(X + FUNCTION SIN(
                           X * 3.5) * 9.0 * BELL-LOUD(I) * BELL-LOUD(I))
                   COMPUTE SOUND = SOUND * BELL-LOUD(I)
                           * FUNCTION MIN(1.0, BELL-AT(I) * 260.0)
                   COMPUTE BELL-LOUD(I) = BELL-LOUD(I)
                           * (1.0 - 1.7 / RATE)
                   COMPUTE DRY-L = DRY-L + SOUND * (1.0 - BELL-PAN(I))
                   COMPUTE DRY-R = DRY-R + SOUND * BELL-PAN(I)
               END-IF
           END-PERFORM.

       FILL-THE-ROOM.
           MOVE 0 TO WET-L WET-R DIN
      *    What comes back off the walls, and how much of it in all.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 8
               COMPUTE WALL-SOFT(I) = WALL-SOFT(I) * 0.38
                       + AIR(I, WALL-AT(I)) * 0.62
               ADD WALL-SOFT(I) TO DIN
               IF FUNCTION MOD(I, 2) = 1
                   ADD WALL-SOFT(I) TO WET-L
               ELSE
                   ADD WALL-SOFT(I) TO WET-R
               END-IF
           END-PERFORM
           COMPUTE DIN  = DIN  * 0.25
      *    Every wall hears all the others, which is what makes a room
      *    out of eight echoes.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 8
               IF FUNCTION MOD(I, 2) = 1
                   MOVE DRY-L TO X
               ELSE
                   MOVE DRY-R TO X
               END-IF
               COMPUTE AIR(I, WALL-AT(I)) = X * 0.42
                       + (WALL-SOFT(I) - DIN) * 0.930
               ADD 1 TO WALL-AT(I)
               IF WALL-AT(I) > WALL-LONG(I)
                   MOVE 1 TO WALL-AT(I)
               END-IF
           END-PERFORM.
