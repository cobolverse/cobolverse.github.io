       IDENTIFICATION DIVISION.
       PROGRAM-ID. LOOM.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A Jacquard loom. Looms ran on punched cards more than a century
      * before computers did.
      *
      * A hole in the card lifts a thread, and gold goes under it.
      * Every place two threads cross is decided on its own, which is
      * all a shader does. The cards are this program, so the cloth is
      * a picture of the code that is weaving it.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * Threads to the unit, and how many of them one hole takes up.
       78 PER-UNIT             VALUE 40.0.
       78 HOLE-WIDE            VALUE 3.0.
       78 HOLE-TALL            VALUE 3.0.
      * The fell is the edge where thread turns into cloth.
       78 FELL                 VALUE 5.0.
       78 PACE                 VALUE 0.05.
      * The lamp.
       78 LAMP-X               VALUE -0.5200.
       78 LAMP-Y               VALUE 0.5000.
       78 LAMP-Z               VALUE 0.6928.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 CLOTH.
          05 FOLD-H            COMP-1.
          05 SLOPE-X           COMP-1.
          05 SLOPE-Z           COMP-1.
          05 SLACK             COMP-1.
          05 DENT              COMP-1.
          05 TOUCH-X           COMP-1.
          05 TOUCH-Z           COMP-1.
       01 WEAVE.
          05 WARP-AT           COMP-1.
          05 WEFT-AT           COMP-1.
          05 WARP-NO           COMP-1.
          05 WEFT-NO           COMP-1.
          05 ACROSS            COMP-1.
          05 DOWN-IT           COMP-1.
          05 BINDING           COMP-1.
          05 ON-TOP            COMP-1.
          05 BLUR-W            COMP-1.
          05 CRISP             COMP-1.
          05 CARD-ROW          COMP-1.
       01 HOLE-WORK.
          05 CARD-NO           PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 COL-NO            PIC S9(9) COMP-5.
          05 HOLE              COMP-1.
       01 SHED.
          05 SHED-OPEN         COMP-1.
          05 BEAT              COMP-1.
          05 SHEET             PIC S9(9) COMP-5.
          05 SHEET-T           COMP-1.
          05 SHEET-K           COMP-1.
          05 COVER             COMP-1.
          05 LEFT-OVER         COMP-1.
          05 SHUTTLE-X         COMP-1.
          05 SHUTTLE-T         COMP-1.
          05 QA                COMP-1.
          05 QB                COMP-1.
          05 QC                COMP-1.
       01 LIGHTING.
          05 ALONG             COMP-1.
          05 AWAY              COMP-1.
          05 SHEEN             COMP-1.
          05 GLEAM             COMP-1.
          05 LIT               COMP-1.
          05 SHADE             COMP-1.
          05 SILK-R            COMP-1.
          05 SILK-G            COMP-1.
          05 SILK-B            COMP-1.
          05 ADD-R             COMP-1.
          05 ADD-G             COMP-1.
          05 ADD-B             COMP-1.
          05 HIT-KIND          PIC S9(9) COMP-5.
             88 HIT-NOTHING    VALUE 0.
             88 HIT-CLOTH      VALUE 1.

       LINKAGE SECTION.
       COPY FRAME.
      * The cards: this program, punched. Row 1 is the 12 punch.
       01 CARD-DECK.
          05 DECK-CARD         OCCURS 1024 TIMES.
             10 DECK-ROW       OCCURS 12 TIMES.
                15 PUNCH       COMP-1 OCCURS 80 TIMES.
       01 DECK-COUNT.
          05 DECK-SIZE         COMP-1.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT CARD-DECK
                                DECK-COUNT.
       MAIN-LINE.
           COMPUTE FX = SCROLL * SCROLL * (3.0 - 2.0 * SCROLL)
           COMPUTE EYE-X = -0.3 + FX * 0.5
           COMPUTE EYE-Y = 1.95 - FX * 0.85
           COMPUTE EYE-Z = -0.2 + FX * 2.2
           COMPUTE AIM-X = EYE-X + 0.25
           COMPUTE AIM-Y = 0.42 - FX * 0.02
           COMPUTE AIM-Z = EYE-Z + 4.3
           MOVE 1.75 TO ZOOM
           PERFORM AIM-CAMERA
      *    A finger on the cloth.
           COMPUTE TOUCH-X = EYE-X + POINTER-X * 2.2
           COMPUTE TOUCH-Z = EYE-Z + 3.0 + POINTER-Y * 1.3
      *    The shed opens, the shuttle goes through, the shed closes.
           COMPUTE BEAT = CLOCK * 0.5
           COMPUTE BEAT = BEAT - FUNCTION INTEGER(BEAT)
           COMPUTE SHED-OPEN = 0.05 + 0.60 * BEAT * (1.0 - BEAT)

           PERFORM FIND-THE-CLOTH
           IF HIT-CLOTH
               PERFORM PAINT-THE-CLOTH
           ELSE
               PERFORM PAINT-THE-SHED
           END-IF
           PERFORM THROW-THE-SHUTTLE
           GOBACK.

      *----------------------------------------------------------------
      * Cloth
      *----------------------------------------------------------------
      * Taut at the fell, slack where it falls towards you.
       LAY-THE-CLOTH.
           COMPUTE SLACK = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                           (FELL - P-Z) * 0.33))
           COMPUTE SLACK = SLACK * SLACK * (3.0 - 2.0 * SLACK)
           COMPUTE FOLD-H = SLACK * (
                   0.17 * FUNCTION SIN(P-X * 1.25 + P-Z * 0.55
                          + CLOCK * 0.10)
                 + 0.10 * FUNCTION SIN(P-X * 2.30 - P-Z * 1.05 + 1.7
                          - CLOCK * 0.07)
                 + 0.045 * FUNCTION SIN(P-X * 4.1 + P-Z * 2.3 + 0.4))
           COMPUTE DENT = (P-X - TOUCH-X) ** 2 + (P-Z - TOUCH-Z) ** 2
           IF DENT < 6.0
               COMPUTE FOLD-H = FOLD-H - SLACK * 0.13
                       * FUNCTION EXP(DENT * -1.6)
           END-IF.

       FIND-THE-CLOTH.
           SET HIT-NOTHING TO TRUE
           IF DIR-Y > -0.01
               EXIT PARAGRAPH
           END-IF
           COMPUTE RAY-T = FUNCTION MAX(0.0, (0.34 - EYE-Y) / DIR-Y)
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 40
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM LAY-THE-CLOTH
               COMPUTE DIST = P-Y - FOLD-H
               IF DIST < 0.0008 * RAY-T
                   EXIT PERFORM
               END-IF
               COMPUTE RAY-T = RAY-T + DIST * 0.85
                       * FUNCTION MIN(2.5, 0.7 / FUNCTION ABS(DIR-Y))
               IF RAY-T > 30.0
                   EXIT PERFORM
               END-IF
           END-PERFORM
           MOVE POINT-AT TO HIT-POINT
           IF H-Z < FELL
               SET HIT-CLOTH TO TRUE
           END-IF.

      * Is there a hole for warp thread WARP-NO in weft row WEFT-NO?
       READ-THE-CARD.
           COMPUTE CARD-ROW = FUNCTION INTEGER(WEFT-NO / HOLE-TALL)
           COMPUTE HD = FUNCTION INTEGER(CARD-ROW / 13.0)
           COMPUTE ROW-NO = 12.0 - (CARD-ROW - HD * 13.0)
      *    The top of the picture is the next card, so count backwards.
           COMPUTE HD = DECK-SIZE - 1.0 - HD + DECK-SIZE * 4.0
           COMPUTE CARD-NO = HD - DECK-SIZE
                           * FUNCTION INTEGER(HD / DECK-SIZE) + 1.0
      *    Columns 12 to 33 hold most of the code. Read the card
      *    forwards and backwards, right way up and upside down. That
      *    is how weavers get a whole flower from a quarter of one.
           COMPUTE HX = FUNCTION INTEGER(WARP-NO / HOLE-WIDE)
           COMPUTE HX = HX - 44.0 * FUNCTION INTEGER(HX / 44.0)
           COMPUTE COL-NO = 12.0 + FUNCTION ABS(HX - 21.5)
           MOVE 0 TO HOLE
           IF ROW-NO >= 1
               COMPUTE HOLE = FUNCTION MAX(
                       PUNCH(CARD-NO, ROW-NO, COL-NO),
                       PUNCH(CARD-NO, 13 - ROW-NO, COL-NO))
           END-IF.

       PAINT-THE-CLOTH.
      *    Which two threads cross under this pixel?
           COMPUTE WARP-AT = H-X * PER-UNIT
           COMPUTE WEFT-AT = (H-Z + CLOCK * PACE) * PER-UNIT
           COMPUTE WARP-NO = FUNCTION INTEGER(WARP-AT)
           COMPUTE WEFT-NO = FUNCTION INTEGER(WEFT-AT)
           COMPUTE ACROSS = WARP-AT - WARP-NO - 0.5
           COMPUTE DOWN-IT = WEFT-AT - WEFT-NO - 0.5
           PERFORM READ-THE-CARD
      *    Satin: one crossing in five ties the thread down, and the
      *    ties never touch, which is why satin shines.
           COMPUTE BINDING = WARP-NO * 2.0 + WEFT-NO
           COMPUTE BINDING = BINDING - 5.0
                             * FUNCTION INTEGER(BINDING / 5.0)
           MOVE HOLE TO ON-TOP
           IF BINDING < 0.5
               COMPUTE ON-TOP = 1.0 - HOLE
               MOVE 1.0 TO BINDING
           ELSE
               MOVE 0.0 TO BINDING
           END-IF
      *    Threads finer than a pixel become their average.
           COMPUTE BLUR-W = RAY-T * PER-UNIT * 2.0
                   / (LENS-SPAN * ZOOM)
                   / FUNCTION MAX(0.18, - DIR-Y)
           COMPUTE CRISP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                           1.5 - BLUR-W * 1.9))
           COMPUTE HD = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                        1.7 - BLUR-W * 0.62))
           IF HOLE > 0.5
               COMPUTE ON-TOP = 0.8 + (ON-TOP - 0.8) * CRISP
           ELSE
      *        The thread that ties the ground down is crimson too.
               MOVE 0 TO ON-TOP
           END-IF
           COMPUTE ON-TOP = 0.20 + (ON-TOP - 0.20) * HD

      *    How the cloth lies here.
           MOVE FOLD-H TO LEN
           COMPUTE P-X = H-X + 0.02
           MOVE H-Z TO P-Z
           PERFORM LAY-THE-CLOTH
           COMPUTE SLOPE-X = (FOLD-H - LEN) / 0.02
           MOVE H-X TO P-X
           COMPUTE P-Z = H-Z + 0.02
           PERFORM LAY-THE-CLOTH
           COMPUTE SLOPE-Z = (FOLD-H - LEN) / 0.02
           COMPUTE SHADE = FUNCTION MAX(0.12, FUNCTION MIN(1.0,
                           0.62 + LEN * 2.3))

      *    Crimson runs away from you and gold runs across. Each shines
      *    along its own length, so light them one at a time.
           MOVE 0 TO N-X
           MOVE SLOPE-Z TO N-Y
           MOVE 1.0 TO N-Z
           PERFORM SHINE-ALONG-THE-THREAD
           COMPUTE HD = 1.0 - CRISP * 0.80 * (2.0 * ACROSS) ** 2
           COMPUTE LIT = LIT * HD * (1.0 + CRISP * ACROSS * -0.9)
           COMPUTE SHEEN = SHEEN * HD * HD
           COMPUTE SILK-R = 0.225 * LIT + 0.40 * SHEEN
           COMPUTE SILK-G = 0.004 * LIT + 0.030 * SHEEN
           COMPUTE SILK-B = 0.016 * LIT + 0.050 * SHEEN
           MOVE 1.0 TO N-X
           MOVE SLOPE-X TO N-Y
           MOVE 0 TO N-Z
           PERFORM SHINE-ALONG-THE-THREAD
           COMPUTE HD = 1.0 - CRISP * 0.80 * (2.0 * DOWN-IT) ** 2
           COMPUTE LIT = LIT * HD * (1.0 + CRISP * DOWN-IT * 0.9)
           COMPUTE SHEEN = SHEEN * HD * HD
      *    The gold is strip wound round a silk core. It glints.
           COMPUTE HX = FUNCTION INTEGER(WARP-AT * 0.5)
           MOVE WEFT-NO TO HY
           MOVE 1.0 TO HZ
           PERFORM HASH-3
           COMPUTE GLEAM = 1.0 + CRISP * 1.6 * (HASH-OUT - 0.5)
           COMPUTE ADD-R = (0.56 * LIT + 1.90 * SHEEN) * GLEAM
           COMPUTE ADD-G = (0.26 * LIT + 1.02 * SHEEN) * GLEAM
           COMPUTE ADD-B = (0.045 * LIT + 0.24 * SHEEN) * GLEAM
           IF HOLE < 0.5
               COMPUTE SHADE = SHADE * (1.0 - CRISP * 0.45 * BINDING)
           END-IF
           COMPUTE OUT-R = SILK-R + (ADD-R - SILK-R) * ON-TOP
           COMPUTE OUT-G = SILK-G + (ADD-G - SILK-G) * ON-TOP
           COMPUTE OUT-B = SILK-B + (ADD-B - SILK-B) * ON-TOP
      *    Cloth near the fell is lit by what is behind it.
           COMPUTE HD = FUNCTION EXP((H-Z - FELL) * 1.3) * 0.15
           COMPUTE SHADE = SHADE + HD
           COMPUTE OUT-R = OUT-R * SHADE
           COMPUTE OUT-G = OUT-G * SHADE
           COMPUTE OUT-B = OUT-B * SHADE.

      * The thread lies along N. A thread has no one normal, so it is
      * brightest wherever some side of it faces both lamp and eye.
       SHINE-ALONG-THE-THREAD.
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
           COMPUTE ALONG = (N-X * LAMP-X + N-Y * LAMP-Y
                            + N-Z * LAMP-Z) / LEN
           COMPUTE AWAY = (N-X * DIR-X + N-Y * DIR-Y
                           + N-Z * DIR-Z) / LEN
           COMPUTE LIT = FUNCTION SQRT(FUNCTION MAX(0.0,
                         1.0 - ALONG * ALONG))
           COMPUTE SHEEN = ALONG * AWAY + LIT
                         * FUNCTION SQRT(FUNCTION MAX(0.0,
                           1.0 - AWAY * AWAY))
           COMPUTE SHEEN = FUNCTION MAX(0.0, SHEEN)
           COMPUTE SHEEN = 0.30 * SHEEN ** 9 + 0.75 * SHEEN ** 60
      *    Slopes that face the lamp get more of it.
           COMPUTE LEN = FUNCTION SQRT(SLOPE-X ** 2 + 1.0
                         + SLOPE-Z ** 2)
           COMPUTE HX = (LAMP-Y - SLOPE-X * LAMP-X
                         - SLOPE-Z * LAMP-Z) / LEN
           COMPUTE HX = FUNCTION MAX(0.0, HX)
           COMPUTE LIT = LIT * (0.10 + 1.25 * HX)
           COMPUTE SHEEN = SHEEN * FUNCTION MIN(1.0, 0.12 + HX * 1.9).

      *----------------------------------------------------------------
      * The shed: threads not yet cloth. The cards have lifted some of
      * them. Look through the upper sheet, then the lower.
      *----------------------------------------------------------------
       PAINT-THE-SHED.
           MOVE 1.0 TO LEFT-OVER
           COMPUTE BLUR-W = CLOCK * PACE + FELL
           COMPUTE WEFT-NO = FUNCTION INTEGER(BLUR-W * PER-UNIT)
           PERFORM VARYING SHEET FROM 1 BY 1 UNTIL SHEET > 2
               PERFORM LOOK-THROUGH-A-SHEET
           END-PERFORM
           PERFORM HANG-THE-CARDS
           COMPUTE OUT-R = OUT-R + ADD-R * LEFT-OVER
           COMPUTE OUT-G = OUT-G + ADD-G * LEFT-OVER
           COMPUTE OUT-B = OUT-B + ADD-B * LEFT-OVER.

       LOOK-THROUGH-A-SHEET.
      *    Each sheet is a plane hinged on the fell.
           MOVE SHED-OPEN TO SHEET-K
           IF SHEET = 2
               COMPUTE SHEET-K = - SHED-OPEN * 0.8
           END-IF
           COMPUTE SHEET-T = (SHEET-K * (EYE-Z - FELL) - EYE-Y)
                   / (DIR-Y - SHEET-K * DIR-Z)
           IF SHEET-T < 0.0 OR SHEET-T > 26.0
               EXIT PARAGRAPH
           END-IF
           COMPUTE H-X = EYE-X + DIR-X * SHEET-T
           COMPUTE H-Z = EYE-Z + DIR-Z * SHEET-T
           IF H-Z < FELL OR H-Z > FELL + 9.0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WARP-AT = H-X * PER-UNIT * 0.5
           COMPUTE WARP-NO = FUNCTION INTEGER(WARP-AT)
           COMPUTE ACROSS = WARP-AT - WARP-NO - 0.5
           PERFORM READ-THE-CARD
           COMPUTE ON-TOP = HOLE
           IF SHEET = 2
               COMPUTE ON-TOP = 1.0 - HOLE
           END-IF
           COMPUTE BLUR-W = SHEET-T * PER-UNIT / (LENS-SPAN * ZOOM)
           COMPUTE CRISP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                           1.6 - BLUR-W * 3.0))
           COMPUTE COVER = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   (0.22 - FUNCTION ABS(ACROSS))
                   / (0.05 + BLUR-W) + 0.5))
           COMPUTE COVER = 0.40 + (COVER - 0.40) * CRISP
           COMPUTE COVER = COVER * (0.12 + 0.88 * ON-TOP)
           COMPUTE COVER = COVER * FUNCTION MIN(1.0,
                           (FELL + 9.0 - H-Z) * 0.5)
           MOVE 0 TO N-X SLOPE-X SLOPE-Z
           MOVE SHEET-K TO N-Y
           MOVE 1.0 TO N-Z
           PERFORM SHINE-ALONG-THE-THREAD
           COMPUTE HD = FUNCTION EXP((FELL - H-Z) * 0.22)
           COMPUTE LIT = LIT * HD
           COMPUTE SHEEN = SHEEN * HD
           COMPUTE OUT-R = OUT-R + LEFT-OVER * COVER
                   * (0.36 * LIT + 1.1 * SHEEN + 0.020)
           COMPUTE OUT-G = OUT-G + LEFT-OVER * COVER
                   * (0.012 * LIT + 0.20 * SHEEN + 0.002)
           COMPUTE OUT-B = OUT-B + LEFT-OVER * COVER
                   * (0.030 * LIT + 0.19 * SHEEN + 0.004)
           COMPUTE LEFT-OVER = LEFT-OVER * (1.0 - COVER).

      * Behind it all, out of focus, the chain of cards goes round
      * with a lamp behind it.
       HANG-THE-CARDS.
           COMPUTE RAY-T = (FELL + 7.0 - EYE-Z) / DIR-Z
           COMPUTE H-X = EYE-X + DIR-X * RAY-T
           COMPUTE H-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE LIT = FUNCTION EXP(-0.050 * H-X ** 2
                         - 0.16 * (H-Y - 2.4) ** 2)
           COMPUTE ADD-R = 0.004 + 0.200 * LIT
           COMPUTE ADD-G = 0.002 + 0.058 * LIT
           COMPUTE ADD-B = 0.004 + 0.014 * LIT
           IF FUNCTION ABS(H-X - 0.6) > 3.6 OR H-Y < -1.0
               EXIT PARAGRAPH
           END-IF
           COMPUTE NX = (H-X + 3.0) / 7.2 * 50.0 + 5.0
           COMPUTE NY = (H-Y + CLOCK * 0.06) / 3.1
           COMPUTE CARD-ROW = FUNCTION INTEGER(NY)
           COMPUTE NY = (1.0 - NY + CARD-ROW) * 13.4 - 0.7
           COMPUTE HD = DECK-SIZE * 4.0 - CARD-ROW
           COMPUTE CARD-NO = HD - DECK-SIZE
                           * FUNCTION INTEGER(HD / DECK-SIZE) + 1.0
           COMPUTE COL-NO = FUNCTION INTEGER(NX) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(NY) + 1
           IF NY < -0.35 OR > 12.35
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO HOLE
           IF COL-NO >= 1 AND <= 80 AND ROW-NO >= 1 AND <= 12
               COMPUTE FX = FUNCTION ABS(NX - COL-NO + 0.5)
               COMPUTE FY = FUNCTION ABS(NY - ROW-NO + 0.5)
               COMPUTE HOLE = PUNCH(CARD-NO, ROW-NO, COL-NO)
                   * FUNCTION MAX(0.0, 1.0 - FX * 2.0)
                   * FUNCTION MAX(0.0, 1.0 - FY * 2.0) * 2.2
           END-IF
           COMPUTE ADD-R = 0.02 + LIT * (0.24 + 3.4 * HOLE)
           COMPUTE ADD-G = 0.01 + LIT * (0.11 + 2.0 * HOLE)
           COMPUTE ADD-B = 0.01 + LIT * (0.035 + 0.8 * HOLE).

      *----------------------------------------------------------------
      * The shuttle: a boxwood boat with a reel of gold in it.
      *----------------------------------------------------------------
       THROW-THE-SHUTTLE.
           COMPUTE HX = CLOCK * 0.25
           COMPUTE HX = HX - FUNCTION INTEGER(HX)
           COMPUTE SHUTTLE-X = 6.5 - 26.0 * FUNCTION ABS(HX - 0.5)
      *    A ray meets a long thin ellipsoid.
           COMPUTE FX = (EYE-X - SHUTTLE-X) / 0.46
           COMPUTE FY = (EYE-Y - 0.03) / 0.075
           COMPUTE FZ = (EYE-Z - FELL - 0.30) / 0.11
           COMPUTE HX = DIR-X / 0.46
           COMPUTE HY = DIR-Y / 0.075
           COMPUTE HZ = DIR-Z / 0.11
           COMPUTE QA = HX ** 2 + HY ** 2 + HZ ** 2
           COMPUTE QB = FX * HX + FY * HY + FZ * HZ
           COMPUTE QC = FX ** 2 + FY ** 2 + FZ ** 2 - 1.0
           COMPUTE HD = QB * QB - QA * QC
           IF HD < 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE SHUTTLE-T = (- QB - FUNCTION SQRT(HD)) / QA
           COMPUTE N-X = (FX + HX * SHUTTLE-T) / 0.46
           COMPUTE N-Y = (FY + HY * SHUTTLE-T) / 0.075
           COMPUTE N-Z = (FZ + HZ * SHUTTLE-T) / 0.11
           COMPUTE FX = FX + HX * SHUTTLE-T
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
           DIVIDE LEN INTO N-X N-Y N-Z
           COMPUTE LIT = 0.06 + 1.1 * FUNCTION MAX(0.0,
                   N-X * LAMP-X + N-Y * LAMP-Y + N-Z * LAMP-Z)
           COMPUTE SHEEN = FUNCTION MAX(0.0, N-Y * 0.86 + N-Z * 0.50)
           COMPUTE SHEEN = SHEEN ** 40
           IF FUNCTION ABS(FX) < 0.34
      *        The reel.
               COMPUTE LIT = LIT * (0.75 + 0.25
                             * FUNCTION SIN(FX * 130.0))
               COMPUTE OUT-R = 1.00 * LIT + 1.2 * SHEEN
               COMPUTE OUT-G = 0.56 * LIT + 0.8 * SHEEN
               COMPUTE OUT-B = 0.13 * LIT + 0.3 * SHEEN
           ELSE
               COMPUTE OUT-R = 0.30 * LIT + 0.6 * SHEEN
               COMPUTE OUT-G = 0.13 * LIT + 0.5 * SHEEN
               COMPUTE OUT-B = 0.04 * LIT + 0.4 * SHEEN
           END-IF.

       COPY OPTICS.
