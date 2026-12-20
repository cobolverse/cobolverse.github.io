       IDENTIFICATION DIVISION.
       PROGRAM-ID. NAVE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A cathedral whose windows are punched cards.
      *
      * The cards are this program. Every hole in the side windows is a
      * character of the source you are reading, in IBM 029 code, and
      * the light that falls through the holes is what you see by.
      * Change a line and the windows change.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * The building, in metres.
       78 BAY                  VALUE 6.5.
       78 SPRING               VALUE 7.0.
       78 OUTER-WALL           VALUE 9.7.
       78 WALL-Z               VALUE 32.5.
      * The great card in the end wall.
       78 GREAT-HALF           VALUE 7.5.
       78 GREAT-LOW            VALUE 4.3.
       78 GREAT-TALL           VALUE 6.6.
      * The rose window is a tape reel.
       78 REEL-Y               VALUE 13.5.
       78 REEL-R               VALUE 1.75.
      * The sun stands behind it.
       78 SUN-X                VALUE 0.035.
       78 SUN-Y                VALUE 0.372.
       78 SUN-Z                VALUE 0.9275.
      * A card in a side window, with its gap.
       78 CARD-WIDE            VALUE 4.2.
       78 CARD-TALL            VALUE 1.97.
      * How finely to search the air for light, and how finely to
      * search the air you only see in the floor.
       78 BEAM-STEPS           VALUE 44.
       78 FLOOR-STEPS          VALUE 16.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 PLAN-VIEW.
          05 Q-X               COMP-1.
          05 Q-Z               COMP-1.
          05 BAY-NO            COMP-1.
          05 BAY-Z             COMP-1.
          05 RISE              COMP-1.
          05 D-LONG            COMP-1.
          05 D-CROSS           COMP-1.
          05 D-PIER            COMP-1.
          05 D-FIGURE          COMP-1.
          05 LAYER-NO          COMP-1.
          05 JOG               COMP-1.
       01 HOLE-WORK.
          05 CARD-NO           PIC S9(9) COMP-5.
          05 COL-NO            PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 CU                COMP-1.
          05 CV                COMP-1.
          05 CELL-U            COMP-1.
          05 CELL-V            COMP-1.
          05 SOFT-U            COMP-1.
          05 SOFT-V            COMP-1.
          05 HOLE              COMP-1.
          05 PAPER             COMP-1.
          05 B00               COMP-1.
          05 B10               COMP-1.
          05 B01               COMP-1.
          05 B11               COMP-1.
       01 GATE-WORK.
          05 W-X               COMP-1.
          05 W-Y               COMP-1.
          05 W-Z               COMP-1.
          05 THROW             COMP-1.
          05 GATE              COMP-1.
          05 REEL-C            COMP-1.
          05 REEL-S            COMP-1.
          05 REEL-U            COMP-1.
          05 REEL-V            COMP-1.
          05 REEL-D            COMP-1.
          05 SIDE              COMP-1.
          05 SIDE-GATE         COMP-1.
          05 HUE               COMP-1.
       01 BEAM.
          05 BEAM-R            COMP-1.
          05 BEAM-G            COMP-1.
          05 BEAM-B            COMP-1.
       01 STOCK.
          05 STOCK-R           COMP-1.
          05 STOCK-G           COMP-1.
          05 STOCK-B           COMP-1.
       01 LIGHT-SUM.
          05 SUM-R             COMP-1.
          05 SUM-G             COMP-1.
          05 SUM-B             COMP-1.
       01 SURFACE.
          05 TONE-R            COMP-1.
          05 TONE-G            COMP-1.
          05 TONE-B            COMP-1.
          05 LIT-R             COMP-1.
          05 LIT-G             COMP-1.
          05 LIT-B             COMP-1.
          05 SHADE             COMP-1.
          05 SUNLIT            COMP-1.
          05 GLOSS             COMP-1.
          05 WEIGHT            COMP-1.
          05 SKY               COMP-1.
          05 HAZE              COMP-1.
          05 BOUNCE-NO         PIC S9(9) COMP-5.
          05 BEAM-COUNT        PIC S9(9) COMP-5.
          05 HIT-KIND          PIC S9(9) COMP-5.
             88 HIT-STONE      VALUE 1.
             88 HIT-FLOOR      VALUE 2.
             88 HIT-END-WALL   VALUE 3.
             88 HIT-SIDE-WALL  VALUE 4.
             88 HIT-FIGURE     VALUE 5.

       LINKAGE SECTION.
       COPY FRAME.
      * The deck: this program, punched. Row 1 is the 12 punch.
       01 CARD-DECK.
          05 DECK-CARD         OCCURS 1024 TIMES.
             10 DECK-ROW       OCCURS 12 TIMES.
                15 PUNCH       COMP-1 OCCURS 80 TIMES.
       01 DECK-COUNT.
          05 DECK-SIZE         COMP-1.
      * One more card, with a name cut out of it.
       01 TITLE-CARD.
          05 TITLE-ROW         OCCURS 12 TIMES.
             10 TITLE-PUNCH    COMP-1 OCCURS 80 TIMES.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT CARD-DECK
                                DECK-COUNT TITLE-CARD.
       MAIN-LINE.
           PERFORM WALK-DOWN-THE-NAVE
           PERFORM AIM-CAMERA
           PERFORM MAKE-DITHER
           COMPUTE REEL-C = FUNCTION COS(CLOCK * 0.11)
           COMPUTE REEL-S = FUNCTION SIN(CLOCK * 0.11)
           MOVE 1.0 TO WEIGHT
           INITIALIZE COLOR-OUT
           MOVE BEAM-STEPS TO BEAM-COUNT
      *    Once for the eye, once more for the polished floor.
           PERFORM VARYING BOUNCE-NO FROM 1 BY 1 UNTIL BOUNCE-NO > 2
               PERFORM FOLLOW-THE-RAY
               PERFORM LOOK-AT-THE-HIT
               PERFORM GATHER-THE-BEAMS
               COMPUTE OUT-R = OUT-R + WEIGHT * (LIT-R * HAZE + SUM-R)
               COMPUTE OUT-G = OUT-G + WEIGHT * (LIT-G * HAZE + SUM-G)
               COMPUTE OUT-B = OUT-B + WEIGHT * (LIT-B * HAZE + SUM-B)
               IF NOT HIT-FLOOR
                   EXIT PERFORM
               END-IF
               COMPUTE FACING = FUNCTION MAX(0.0, - DIR-Y)
               COMPUTE GLOSS = 0.10 + 0.78 * (1.0 - FACING) ** 4
               COMPUTE WEIGHT = WEIGHT * GLOSS * HAZE
               MOVE HIT-POINT TO EYE
               COMPUTE EYE-Y = 0.02
               COMPUTE DIR-X = DIR-X + N-X
               COMPUTE DIR-Z = DIR-Z + N-Z
               COMPUTE DIR-Y = - DIR-Y
               MOVE FLOOR-STEPS TO BEAM-COUNT
           END-PERFORM
           GOBACK.

       WALK-DOWN-THE-NAVE.
           COMPUTE EYE-X = 0.25 * FUNCTION SIN(CLOCK * 0.07)
                           + POINTER-X * 0.7
           COMPUTE EYE-Y = 2.1 + POINTER-Y * 0.4 + SCROLL * 3.6
           COMPUTE EYE-Z = 7.5 + SCROLL * 12.0
           MOVE 0 TO AIM-X
           COMPUTE AIM-Y = 5.7 + SCROLL * 2.4
           MOVE WALL-Z TO AIM-Z
           COMPUTE ZOOM = 1.66 + SCROLL * 0.3
      *    Gold by day. By night it is the moon behind the window.
           COMPUTE BEAM-R = 1.60 - 1.12 * NIGHT
           COMPUTE BEAM-G = 0.92 - 0.22 * NIGHT
           COMPUTE BEAM-B = 0.40 + 0.85 * NIGHT.

      *----------------------------------------------------------------
      * The building
      *----------------------------------------------------------------
       MEASURE.
           COMPUTE Q-X = FUNCTION ABS(P-X)
           COMPUTE BAY-NO = FUNCTION INTEGER(P-Z / BAY)
           COMPUTE BAY-Z = P-Z - BAY * BAY-NO - 3.25
           COMPUTE Q-Z = FUNCTION ABS(BAY-Z)
           COMPUTE RISE = FUNCTION MAX(P-Y - SPRING, 0.0)
      *    Two pointed vaults, one down the nave and one across each
      *    bay. Where they meet there is a rib.
           COMPUTE D-LONG = 11.5
                   - FUNCTION SQRT((Q-X + 3.0) ** 2 + RISE ** 2)
           COMPUTE D-CROSS = 19.9
                   - FUNCTION SQRT((Q-Z + 17.3) ** 2 + RISE ** 2)
           COMPUTE DIST = FUNCTION MAX(D-LONG, D-CROSS)
           COMPUTE JOG = FUNCTION ABS(D-LONG - D-CROSS)
           IF JOG < 0.34
               COMPUTE DIST = DIST - 0.30 * (1.0 - (JOG / 0.34) ** 2)
           END-IF
           COMPUTE DIST = FUNCTION MIN(DIST, OUTER-WALL - Q-X)
      *    Each pier is a stack of cards nobody squared up.
           COMPUTE LAYER-NO = FUNCTION INTEGER(P-Y * 9.0)
           COMPUTE JOG = LAYER-NO * 0.7548777 + BAY-NO * 0.31
           COMPUTE JOG = (JOG - FUNCTION INTEGER(JOG)) * 0.05
           COMPUTE D-PIER = FUNCTION MAX(
                   FUNCTION ABS(Q-X - 8.35 + JOG) - 0.62,
                   FUNCTION ABS(Q-Z - 3.25) - 0.82 + JOG)
           COMPUTE D-PIER = FUNCTION MAX(D-PIER, P-Y - SPRING - 0.4)
           COMPUTE D-PIER = FUNCTION MAX(D-PIER,
                   0.7071 * (10.75 - Q-X - Q-Z) - 0.35)
           COMPUTE DIST = FUNCTION MIN(DIST, D-PIER)
      *    The transverse arch over each pair of piers.
           COMPUTE D-PIER = FUNCTION MAX(D-LONG - 0.42,
                                         2.86 - Q-Z)
           COMPUTE DIST = FUNCTION MIN(DIST, D-PIER)
           COMPUTE DIST = FUNCTION MIN(DIST, WALL-Z - P-Z)
      *    Somebody in a long coat, for scale.
           COMPUTE D-FIGURE = FUNCTION SQRT((P-X - 2.1) ** 2
                                            + (P-Z - 21.0) ** 2)
           COMPUTE D-FIGURE = FUNCTION MAX(
                   (D-FIGURE - 0.30 + P-Y * 0.105) * 0.95,
                   P-Y - 1.48)
           COMPUTE D-PIER = FUNCTION SQRT((P-X - 2.1) ** 2
                   + (P-Y - 1.62) ** 2 + (P-Z - 21.0) ** 2) - 0.125
           COMPUTE D-FIGURE = FUNCTION MIN(D-FIGURE, D-PIER)
           COMPUTE DIST = FUNCTION MIN(DIST, D-FIGURE).

       FOLLOW-THE-RAY.
      *    The floor is flat, so the ray can go straight to it.
           MOVE 70.0 TO RAY-END
           IF DIR-Y < -0.0001
               COMPUTE RAY-END = FUNCTION MIN(RAY-END,
                                              0.0 - EYE-Y / DIR-Y)
           END-IF
           MOVE 0.05 TO RAY-T
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 84
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM MEASURE
               IF DIST < 0.0012 * RAY-T OR RAY-T > RAY-END
                   EXIT PERFORM
               END-IF
               COMPUTE RAY-T = RAY-T + DIST * 0.86
           END-PERFORM
           COMPUTE RAY-T = FUNCTION MIN(RAY-T, RAY-END)
           COMPUTE H-X = EYE-X + DIR-X * RAY-T
           COMPUTE H-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE H-Z = EYE-Z + DIR-Z * RAY-T
           MOVE HIT-POINT TO POINT-AT
           PERFORM MEASURE
           EVALUATE TRUE
               WHEN H-Y < 0.01
                   SET HIT-FLOOR TO TRUE
               WHEN H-Z > WALL-Z - 0.06
                   SET HIT-END-WALL TO TRUE
               WHEN D-FIGURE < 0.05
                   SET HIT-FIGURE TO TRUE
               WHEN Q-X > OUTER-WALL - 0.06
                   SET HIT-SIDE-WALL TO TRUE
               WHEN OTHER
                   SET HIT-STONE TO TRUE
           END-EVALUATE.

      * Four taps of the distance give the way the surface faces.
       FIND-NORMAL.
           INITIALIZE NORMAL-VECTOR
           PERFORM VARYING TAP-NO FROM 1 BY 1 UNTIL TAP-NO > 4
               MOVE -1.0 TO FX FY FZ
               IF TAP-NO = 1 OR 4
                   MOVE 1.0 TO FX
               END-IF
               IF TAP-NO = 2 OR 4
                   MOVE 1.0 TO FY
               END-IF
               IF TAP-NO = 3 OR 4
                   MOVE 1.0 TO FZ
               END-IF
               COMPUTE P-X = H-X + FX * 0.006
               COMPUTE P-Y = H-Y + FY * 0.006
               COMPUTE P-Z = H-Z + FZ * 0.006
               PERFORM MEASURE
               COMPUTE N-X = N-X + FX * DIST
               COMPUTE N-Y = N-Y + FY * DIST
               COMPUTE N-Z = N-Z + FZ * DIST
           END-PERFORM
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
                         + 0.000001
           DIVIDE LEN INTO N-X N-Y N-Z.

      * How shut in is this corner?
       FIND-SHADE.
           MOVE 0 TO SHADE
           PERFORM VARYING TAP-NO FROM 1 BY 1 UNTIL TAP-NO > 4
               COMPUTE LEN = 0.16 * TAP-NO * TAP-NO
               COMPUTE P-X = H-X + N-X * LEN
               COMPUTE P-Y = H-Y + N-Y * LEN
               COMPUTE P-Z = H-Z + N-Z * LEN
               PERFORM MEASURE
               COMPUTE DIST = FUNCTION MIN(DIST, P-Y)
               COMPUTE SHADE = SHADE + (LEN - DIST) / (LEN + 0.4)
           END-PERFORM
           COMPUTE SHADE = FUNCTION MAX(0.06, 1.0 - SHADE * 0.36).

      *----------------------------------------------------------------
      * The windows
      *----------------------------------------------------------------
      * The hole under (CU, CV) on a side card, edges SOFT-U and SOFT-V
      * wide, counted in columns and rows.
       READ-CARD.
           COMPUTE COL-NO = FUNCTION INTEGER(CU) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(CV) + 1
           MOVE 0 TO HOLE
           IF COL-NO >= 1 AND <= 80 AND ROW-NO >= 1 AND <= 12
               COMPUTE CELL-U = FUNCTION ABS(CU - COL-NO + 0.5)
               COMPUTE CELL-V = FUNCTION ABS(CV - ROW-NO + 0.5)
               COMPUTE CELL-U = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.34 - CELL-U) / SOFT-U + 0.5))
               COMPUTE CELL-V = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.36 - CELL-V) / SOFT-V + 0.5))
               COMPUTE HOLE = PUNCH(CARD-NO, ROW-NO, COL-NO)
                              * CELL-U * CELL-V
           END-IF.

      * Which line of the program is in the window here? The deck feeds
      * upward through every window, five cards to a bay.
       FIND-SIDE-CARD.
           COMPUTE CV = W-Y + CLOCK * 0.10
           COMPUTE CELL-V = FUNCTION INTEGER(CV / CARD-TALL)
           COMPUTE CV = (CARD-TALL * (CELL-V + 1.0) - CV) - 0.06
           COMPUTE CV = CV / 1.85 * 13.0 - 0.5
           COMPUTE HUE = BAY-NO * 10.0 + (SIDE + 1.0) * 2.5 - CELL-V
           COMPUTE HUE = FUNCTION MOD(HUE + DECK-SIZE * 8.0, DECK-SIZE)
           COMPUTE CARD-NO = HUE + 1
           COMPUTE HUE = HUE * 0.618034
           COMPUTE HUE = HUE - FUNCTION INTEGER(HUE).

      * Card stock came in colours. These are the glazier's: mostly
      * cobalt, then ruby, amber and a little green.
       PICK-STOCK.
           EVALUATE TRUE
               WHEN HUE < 0.58
                   MOVE 0.030 TO STOCK-R
                   COMPUTE STOCK-G = 0.07 + HUE * 0.42
                   MOVE 0.92 TO STOCK-B
               WHEN HUE < 0.80
                   MOVE 0.86 TO STOCK-R
                   MOVE 0.035 TO STOCK-G
                   MOVE 0.085 TO STOCK-B
               WHEN HUE < 0.94
                   MOVE 1.00 TO STOCK-R
                   MOVE 0.46 TO STOCK-G
                   MOVE 0.04 TO STOCK-B
               WHEN OTHER
                   MOVE 0.02 TO STOCK-R
                   MOVE 0.46 TO STOCK-G
                   MOVE 0.30 TO STOCK-B
           END-EVALUATE.

      * The great card, blurred the way light blurs with distance.
       READ-TITLE.
           COMPUTE CELL-U = CU - 0.5
           COMPUTE CELL-V = CV - 0.5
           COMPUTE COL-NO = FUNCTION INTEGER(CELL-U)
           COMPUTE ROW-NO = FUNCTION INTEGER(CELL-V)
           COMPUTE CELL-U = CELL-U - COL-NO
           COMPUTE CELL-V = CELL-V - ROW-NO
           ADD 1 TO COL-NO ROW-NO
           MOVE 0 TO HOLE
           IF COL-NO >= 1 AND < 80 AND ROW-NO >= 1 AND < 12
               MOVE TITLE-PUNCH(ROW-NO, COL-NO) TO B00
               MOVE TITLE-PUNCH(ROW-NO, COL-NO + 1) TO B10
               MOVE TITLE-PUNCH(ROW-NO + 1, COL-NO) TO B01
               MOVE TITLE-PUNCH(ROW-NO + 1, COL-NO + 1) TO B11
               COMPUTE CELL-V = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                                (CELL-V - 0.5) * 2.2 + 0.5))
               COMPUTE B00 = B00 + (B10 - B00) * CELL-U
               COMPUTE B01 = B01 + (B11 - B01) * CELL-U
               COMPUTE HOLE = B00 + (B01 - B00) * CELL-V
           END-IF.

      * Sunlight arriving at P through the end wall.
       OPEN-THE-GATE.
           MOVE 0 TO GATE
           COMPUTE THROW = (WALL-Z - P-Z) / SUN-Z
           COMPUTE W-X = P-X + SUN-X * THROW
           COMPUTE W-Y = P-Y + SUN-Y * THROW
           COMPUTE CU = (W-X + GREAT-HALF) / (2.0 * GREAT-HALF) * 80.0
           COMPUTE CV = (GREAT-LOW + GREAT-TALL - W-Y)
                        / GREAT-TALL * 12.0
           IF CU > 0 AND < 80 AND CV > 0 AND < 12
               PERFORM READ-TITLE
               COMPUTE GATE = 0.010 + HOLE
           ELSE
               COMPUTE REEL-V = W-Y - REEL-Y
               IF FUNCTION ABS(REEL-V) < REEL-R AND
                  FUNCTION ABS(W-X) < REEL-R
                   PERFORM READ-REEL
                   COMPUTE GATE = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                                  0.5 - REEL-D * 5.0))
               END-IF
           END-IF.

      * Distance to the nearest edge of the turning reel's openings.
       READ-REEL.
           COMPUTE REEL-U = W-X * REEL-C - REEL-V * REEL-S
           COMPUTE REEL-V = W-X * REEL-S + REEL-V * REEL-C
           COMPUTE REEL-D = FUNCTION SQRT(REEL-U ** 2
                                          + (REEL-V - 0.92) ** 2)
           COMPUTE REEL-D = FUNCTION MIN(REEL-D, FUNCTION SQRT(
                   (REEL-U - 0.797) ** 2 + (REEL-V + 0.46) ** 2))
           COMPUTE REEL-D = FUNCTION MIN(REEL-D, FUNCTION SQRT(
                   (REEL-U + 0.797) ** 2 + (REEL-V + 0.46) ** 2))
           COMPUTE REEL-D = REEL-D - 0.56
           COMPUTE REEL-D = FUNCTION MIN(REEL-D, FUNCTION SQRT(
                   REEL-U ** 2 + REEL-V ** 2) - 0.16).

      * Daylight arriving at P through the windows on one SIDE.
       OPEN-THE-SIDE.
           COMPUTE THROW = OUTER-WALL - SIDE * P-X
           COMPUTE W-Y = P-Y + 0.58 * THROW
           COMPUTE W-Z = P-Z + 0.10 * THROW
           COMPUTE BAY-NO = FUNCTION INTEGER(W-Z / BAY)
           COMPUTE BAY-Z = FUNCTION ABS(W-Z - BAY * BAY-NO - 3.25)
           COMPUTE SIDE-GATE =
                   FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (2.2 - BAY-Z) * 2.2))
                 * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (W-Y - 1.9) * 1.4))
                 * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (12.2 - W-Y) * 1.4)).

      *----------------------------------------------------------------
      * What the ray hit
      *----------------------------------------------------------------
       LOOK-AT-THE-HIT.
           INITIALIZE LIGHT-SUM
           MOVE 0 TO LIT-R LIT-G LIT-B N-X N-Z
           COMPUTE HAZE = FUNCTION EXP(RAY-T * -0.012)
           EVALUATE TRUE
               WHEN HIT-END-WALL
                   PERFORM LOOK-AT-THE-END-WALL
               WHEN HIT-SIDE-WALL
                   PERFORM LOOK-AT-A-SIDE-WINDOW
               WHEN OTHER
                   PERFORM LOOK-AT-STONE
           END-EVALUATE.

      * Outside: late gold, and the sun.
       LOOK-AT-THE-SKY.
           COMPUTE FACING = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Y * SUN-Y + DIR-Z * SUN-Z)
           COMPUTE SKY = 1.6 + 9.0 * FACING ** 60 + 40.0 * FACING ** 900
           COMPUTE LIT-R = SKY * BEAM-R
           COMPUTE LIT-G = SKY * BEAM-G
           COMPUTE LIT-B = SKY * BEAM-B.

       LOOK-AT-THE-END-WALL.
           MOVE H-X TO W-X
           MOVE H-Y TO W-Y
           COMPUTE CU = (W-X + GREAT-HALF) / (2.0 * GREAT-HALF) * 80.0
           COMPUTE CV = (GREAT-LOW + GREAT-TALL - W-Y)
                        / GREAT-TALL * 12.0
           COMPUTE REEL-V = W-Y - REEL-Y
           COMPUTE LEN = FUNCTION SQRT(W-X ** 2 + REEL-V ** 2)
           EVALUATE TRUE
      *        The corner cut that says which way up a card goes.
               WHEN CU > 0 AND < 80 AND CV > 0 AND < 12
                    AND CU + (12.0 - CV) * 2.6 < 107.8
                   PERFORM LOOK-AT-THE-GREAT-CARD
               WHEN LEN < REEL-R
                   PERFORM READ-REEL
                   IF REEL-D < 0
                       PERFORM LOOK-AT-THE-SKY
                   ELSE
                       COMPUTE SKY = 0.16 + 0.5
                               * FUNCTION MAX(0.0, 0.25 - REEL-D)
                       COMPUTE LIT-R = SKY * 0.56 * BEAM-R
                       COMPUTE LIT-G = SKY * 0.46 * BEAM-G
                       COMPUTE LIT-B = SKY * 0.46 * BEAM-B
                   END-IF
               WHEN OTHER
                   MOVE 0 TO N-X N-Y
                   MOVE -1.0 TO N-Z
                   MOVE 0.75 TO SHADE
                   PERFORM LIGHT-THE-STONE
           END-EVALUATE.

       LOOK-AT-THE-GREAT-CARD.
           COMPUTE COL-NO = FUNCTION INTEGER(CU) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(CV) + 1
           COMPUTE CELL-U = FUNCTION ABS(CU - COL-NO + 0.5)
           COMPUTE CELL-V = FUNCTION ABS(CV - ROW-NO + 0.5)
           IF TITLE-PUNCH(ROW-NO, COL-NO) > 0.5
              AND CELL-U < 0.44 AND CELL-V < 0.44
               PERFORM LOOK-AT-THE-SKY
           ELSE
      *        Manila, lit from behind, with its faint printed digits.
               PERFORM READ-TITLE
               COMPUTE FACING = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Y * SUN-Y + DIR-Z * SUN-Z)
               COMPUTE SKY = 0.13 + 0.34 * FACING ** 30 + 0.30 * HOLE
               IF CELL-V < 0.17 AND CELL-U < 0.22
                   COMPUTE SKY = SKY * 0.80
               END-IF
               COMPUTE LIT-R = SKY * 0.63 * BEAM-R
               COMPUTE LIT-G = SKY * 0.61 * BEAM-G
               COMPUTE LIT-B = SKY * 0.60 * BEAM-B
           END-IF.

       LOOK-AT-A-SIDE-WINDOW.
           COMPUTE SIDE = FUNCTION SIGN(H-X)
           MOVE H-Y TO W-Y
           COMPUTE BAY-NO = FUNCTION INTEGER(H-Z / BAY)
           COMPUTE BAY-Z = H-Z - BAY * BAY-NO - 3.25
           IF FUNCTION ABS(BAY-Z) < 2.1 AND H-Y > 2.2 AND < 12.6
               PERFORM FIND-SIDE-CARD
               PERFORM PICK-STOCK
               COMPUTE CU = (2.1 - SIDE * BAY-Z) / CARD-WIDE * 80.0
               COMPUTE SOFT-V = 0.10 + RAY-T * 0.010
               COMPUTE SOFT-U = 0.10 + RAY-T * 0.022
                       / FUNCTION MAX(0.08, FUNCTION ABS(DIR-X))
               PERFORM READ-CARD
      *        The lead between the cards.
               COMPUTE PAPER = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   (6.5 - FUNCTION ABS(CV - 6.0)) / SOFT-V))
      *        Old glass is never even.
               COMPUTE NX = BAY-Z * 1.4 + CARD-NO * 3.7
               COMPUTE NY = CV * 0.55
               COMPUTE NZ = BAY-NO
               MOVE 3 TO OCTAVES
               PERFORM FBM-2
               COMPUTE SKY = PAPER * (0.14 + 0.030 * (H-Y - 2.0)
                       + 1.5 * FBM-OUT * FBM-OUT)
                       * (1.0 - 0.45 * ((CV - 6.0) / 6.0) ** 4)
      *        At night the windows only smoulder.
               COMPUTE SKY = SKY * (1.0 - 0.72 * NIGHT)
               COMPUTE HOLE = HOLE * (1.0 - 0.70 * NIGHT)
               COMPUTE LIT-R = STOCK-R * SKY + HOLE * 2.6
               COMPUTE LIT-G = STOCK-G * SKY + HOLE * 2.9
               COMPUTE LIT-B = STOCK-B * SKY + HOLE * 3.4
           ELSE
               MOVE 0 TO N-X N-Y N-Z
               COMPUTE N-X = - SIDE
               PERFORM FIND-SHADE
               PERFORM LIGHT-THE-STONE
           END-IF.

       LOOK-AT-STONE.
           EVALUATE TRUE
               WHEN HIT-FLOOR
                   MOVE 0 TO N-X N-Z
                   MOVE 1.0 TO N-Y
               WHEN OTHER
                   PERFORM FIND-NORMAL
           END-EVALUATE
           PERFORM FIND-SHADE
           PERFORM LIGHT-THE-STONE
           IF HIT-FLOOR
      *        Worn smooth by use, so reflections waver a little.
               COMPUTE NX = H-X * 2.3
               COMPUTE NY = H-Z * 0.9
               MOVE 5.0 TO NZ
               PERFORM NOISE-2
               COMPUTE N-X = (NOISE-OUT - 0.5) * 0.016
               COMPUTE NX = NX + 40.0
               PERFORM NOISE-2
               COMPUTE N-Z = (NOISE-OUT - 0.5) * 0.020
           ELSE
               MOVE 0 TO N-X N-Z
           END-IF.

       LIGHT-THE-STONE.
           EVALUATE TRUE
               WHEN HIT-FLOOR
      *            Paved with cards too, blank ones.
                   COMPUTE CU = H-X / 1.70
                   COMPUTE CV = H-Z / 0.75
                           + 0.5 * FUNCTION MOD(
                                   FUNCTION INTEGER(CU), 2.0)
                   COMPUTE CELL-U = FUNCTION ABS(
                           CU - FUNCTION INTEGER(CU) - 0.5)
                   COMPUTE CELL-V = FUNCTION ABS(
                           CV - FUNCTION INTEGER(CV) - 0.5)
                   MOVE 0.16 TO TONE-R
                   IF CELL-U > 0.49 OR CELL-V > 0.478
                       MOVE 0.06 TO TONE-R
                   END-IF
                   COMPUTE TONE-G = TONE-R * 0.92
                   COMPUTE TONE-B = TONE-R * 0.95
               WHEN HIT-FIGURE
                   MOVE 0.035 TO TONE-R
                   MOVE 0.028 TO TONE-G
                   MOVE 0.034 TO TONE-B
               WHEN OTHER
                   COMPUTE JOG = FUNCTION INTEGER(H-Y * 9.0) * 0.618034
                                 + BAY-NO * 0.37
                   COMPUTE JOG = JOG - FUNCTION INTEGER(JOG)
                   COMPUTE TONE-R = 0.60 - 0.16 * JOG
                   COMPUTE TONE-G = TONE-R * 0.86
                   COMPUTE TONE-B = TONE-R * 0.70
           END-EVALUATE
      *    Shadow is blue, and the end of the nave is warm.
           COMPUTE FACING = SHADE * 0.40 * FUNCTION EXP(
                   (H-Z - WALL-Z) * 0.095)
           COMPUTE LIT-R = SHADE * 0.020 + FACING * 0.63 * BEAM-R
           COMPUTE LIT-G = SHADE * 0.028 + FACING * 0.48 * BEAM-G
           COMPUTE LIT-B = SHADE * 0.090 + FACING * 0.43 * BEAM-B
      *    Sun through the great card, its name laid along the floor.
           MOVE HIT-POINT TO POINT-AT
           PERFORM OPEN-THE-GATE
           COMPUTE SUNLIT = FUNCTION MAX(0.0,
                   N-X * SUN-X + N-Y * SUN-Y + N-Z * SUN-Z)
           IF HIT-FLOOR
               COMPUTE SUNLIT = SUNLIT * 3.0
           END-IF
           IF FUNCTION ABS(H-X) > 8.0
               MOVE 0 TO SUNLIT
           END-IF
           COMPUTE SUNLIT = SUNLIT * GATE * 5.2
           COMPUTE LIT-R = LIT-R + SUNLIT * 0.94 * BEAM-R
           COMPUTE LIT-G = LIT-G + SUNLIT * 0.90 * BEAM-G
           COMPUTE LIT-B = LIT-B + SUNLIT * 0.85 * BEAM-B
      *    And day through both rows of side windows, in their colours.
           PERFORM VARYING SIDE FROM -1 BY 2 UNTIL SIDE > 1
               COMPUTE SUNLIT = FUNCTION MAX(0.0,
                       N-X * SIDE * 0.86 + N-Y * 0.50 + N-Z * 0.09)
               PERFORM OPEN-THE-SIDE
               COMPUTE SUNLIT = SUNLIT * SIDE-GATE * SHADE
                       * (1.0 - 0.72 * NIGHT)
               IF SUNLIT > 0.002
                   PERFORM FIND-SIDE-CARD
                   PERFORM PICK-STOCK
                   COMPUTE CU = (2.1 - SIDE
                           * (W-Z - BAY * BAY-NO - 3.25))
                           / CARD-WIDE * 80.0
                   COMPUTE SOFT-U = 0.4 + THROW * 0.12
                   COMPUTE SOFT-V = 0.2 + THROW * 0.04
                   PERFORM READ-CARD
                   COMPUTE LIT-R = LIT-R + SUNLIT
                           * (STOCK-R * 0.62 + HOLE * 1.3)
                   COMPUTE LIT-G = LIT-G + SUNLIT
                           * (STOCK-G * 0.62 + HOLE * 1.5)
                   COMPUTE LIT-B = LIT-B + SUNLIT
                           * (STOCK-B * 0.62 + HOLE * 1.8)
               END-IF
           END-PERFORM
           COMPUTE LIT-R = LIT-R * TONE-R
           COMPUTE LIT-G = LIT-G * TONE-G
           COMPUTE LIT-B = LIT-B * TONE-B.

      *----------------------------------------------------------------
      * The air. Walk the ray and ask, at every step, how much light
      * crosses here on its way from a hole to the floor.
      *----------------------------------------------------------------
       GATHER-THE-BEAMS.
           COMPUTE LEN = RAY-T / BEAM-COUNT
           COMPUTE FACING = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Y * SUN-Y + DIR-Z * SUN-Z)
           COMPUTE SKY = (0.035 + 0.30 * FACING ** 8) * LEN * 0.30
           PERFORM VARYING STEP-NO FROM 1 BY 1
                   UNTIL STEP-NO > BEAM-COUNT
               COMPUTE RAY-T = (STEP-NO - 1 + DITHER) * LEN
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
      *        Dust, drifting.
               COMPUTE NX = P-X * 0.55 + CLOCK * 0.05
               COMPUTE NY = P-Y * 0.55 - CLOCK * 0.03
               COMPUTE NZ = P-Z * 0.40 + CLOCK * 0.04
               PERFORM NOISE-3
               COMPUTE HAZE = FUNCTION EXP(RAY-T * -0.012)
                       * (0.22 + 1.5 * NOISE-OUT * NOISE-OUT)
               PERFORM OPEN-THE-GATE
               COMPUTE GATE = GATE * HAZE * SKY
               COMPUTE SUM-R = SUM-R + GATE * BEAM-R
               COMPUTE SUM-G = SUM-G + GATE * BEAM-G
               COMPUTE SUM-B = SUM-B + GATE * BEAM-B
               PERFORM VARYING SIDE FROM -1 BY 2 UNTIL SIDE > 1
                   PERFORM OPEN-THE-SIDE
                   PERFORM FIND-SIDE-CARD
                   PERFORM PICK-STOCK
                   COMPUTE SIDE-GATE = SIDE-GATE * HAZE * LEN * 0.020
                           * (1.0 - 0.72 * NIGHT)
                           * FUNCTION EXP(THROW * -0.07)
                   COMPUTE SUM-R = SUM-R + SIDE-GATE * STOCK-R
                   COMPUTE SUM-G = SUM-G + SIDE-GATE * STOCK-G
                   COMPUTE SUM-B = SUM-B + SIDE-GATE * STOCK-B
               END-PERFORM
           END-PERFORM
           COMPUTE RAY-T = LEN * BEAM-COUNT
           COMPUTE HAZE = FUNCTION EXP(RAY-T * -0.012).

       COPY OPTICS.
