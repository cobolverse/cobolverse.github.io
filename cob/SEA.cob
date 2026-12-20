       IDENTIFICATION DIVISION.
       PROGRAM-ID. SEA.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * The C, in COBOL.
      *
      * First light, a swell, and a boat folded from a punched card.
      * The waves keep real time: a long wave outruns a short one by
      * the square root of its length, as it does off any coast.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 SWELL                VALUE 0.95.
       78 SUN-X                VALUE -0.2780.
       78 SUN-Y                VALUE 0.0985.
       78 SUN-Z                VALUE 0.9555.
       78 BOAT-Z               VALUE 7.6.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 WAVE-WORK.
          05 W-X               COMP-1.
          05 W-Z               COMP-1.
          05 WAVE-COUNT        PIC S9(9) COMP-5 VALUE 6.
          05 WAVE-NO           PIC S9(9) COMP-5.
          05 HEADING-X         COMP-1.
          05 HEADING-Z         COMP-1.
          05 TURNED            COMP-1.
          05 WAVE-K            COMP-1.
          05 WAVE-AMP          COMP-1.
          05 AMP-SUM           COMP-1.
          05 PHASE             COMP-1.
          05 CREST             COMP-1.
          05 PUSH              COMP-1.
          05 SEA-H             COMP-1.
          05 SEA-HERE          COMP-1.
       01 BOAT.
          05 BOAT-X            COMP-1.
          05 BOAT-Y            COMP-1.
          05 PITCH             COMP-1.
          05 ROLL              COMP-1.
          05 BX                COMP-1.
          05 B-Y               COMP-1.
          05 BZ                COMP-1.
          05 HULL              COMP-1.
          05 SAIL              COMP-1.
          05 BOAT-T            COMP-1.
          05 BOAT-LIMIT        COMP-1.
          05 BOAT-STEPS        PIC S9(9) COMP-5.
          05 ON-BOAT           COMP-1.
             88 BOAT-SEEN      VALUE 1.
       01 RAY-KEPT.
          05 KEPT-X            COMP-1.
          05 KEPT-Y            COMP-1.
          05 KEPT-Z            COMP-1.
       01 SKY-WORK.
          05 SKY-R             COMP-1.
          05 SKY-G             COMP-1.
          05 SKY-B             COMP-1.
          05 HEIGHT            COMP-1.
          05 SUNWARD           COMP-1.
          05 CLOUD             COMP-1.
          05 CLOUD-LIT         COMP-1.
          05 BLEND             COMP-1.
       01 WATER.
          05 FRESNEL           COMP-1.
          05 GLITTER           COMP-1.
          05 THIN              COMP-1.
          05 DEEP-R            COMP-1.
          05 DEEP-G            COMP-1.
          05 DEEP-B            COMP-1.
       01 PAPER.
          05 PAPER-R           COMP-1.
          05 PAPER-G           COMP-1.
          05 PAPER-B           COMP-1.
          05 LIT               COMP-1.
          05 COL-NO            PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 CU                COMP-1.
          05 CV                COMP-1.

       LINKAGE SECTION.
       COPY FRAME.
       01 CARD-DECK.
          05 DECK-CARD         OCCURS 1024 TIMES.
             10 DECK-ROW       OCCURS 12 TIMES.
                15 PUNCH       COMP-1 OCCURS 80 TIMES.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT CARD-DECK.
       MAIN-LINE.
           COMPUTE EYE-X = -1.2 + SCROLL * 2.0 + POINTER-X * 0.5
           COMPUTE EYE-Y = 2.05 + SCROLL * 0.9 + POINTER-Y * 0.25
                           + 0.10 * FUNCTION SIN(CLOCK * 0.6)
           MOVE 0 TO EYE-Z
           COMPUTE AIM-X = 0.9 + SCROLL * 1.2
           COMPUTE AIM-Y = 2.35 - SCROLL * 0.3
           MOVE 10.0 TO AIM-Z
           MOVE 1.75 TO ZOOM
           PERFORM AIM-CAMERA
           PERFORM FLOAT-THE-BOAT
           MOVE DIRECTION TO RAY-KEPT

           MOVE 200.0 TO RAY-END
           IF DIR-Y < -0.002
               PERFORM FIND-THE-WATER
           END-IF
           MOVE RAY-END TO BOAT-LIMIT
           MOVE 60 TO BOAT-STEPS
           PERFORM LOOK-FOR-THE-BOAT

           EVALUATE TRUE
               WHEN BOAT-SEEN
                   PERFORM PAINT-THE-BOAT
               WHEN RAY-END < 199.0
                   PERFORM PAINT-THE-WATER
               WHEN OTHER
                   PERFORM LOOK-AT-THE-SKY
                   MOVE SKY-R TO OUT-R
                   MOVE SKY-G TO OUT-G
                   MOVE SKY-B TO OUT-B
           END-EVALUATE
           GOBACK.

      *----------------------------------------------------------------
      * The swell. Each wave is sharper at the top than the bottom, and
      * each one shoves the next along a little. That shove is what
      * makes water look like water and not like corrugated iron.
      *----------------------------------------------------------------
       RAISE-THE-SEA.
           MOVE 0.28 TO HEADING-X
           MOVE 0.96 TO HEADING-Z
           MOVE 0.42 TO WAVE-K
           MOVE 1.0 TO WAVE-AMP
           MOVE 0 TO SEA-H AMP-SUM
           PERFORM VARYING WAVE-NO FROM 1 BY 1
                   UNTIL WAVE-NO > WAVE-COUNT
               COMPUTE PHASE = (W-X * HEADING-X + W-Z * HEADING-Z)
                       * WAVE-K + WAVE-NO * 2.4
                       + CLOCK * FUNCTION SQRT(WAVE-K * 5.2)
               COMPUTE CREST = FUNCTION EXP(FUNCTION SIN(PHASE) - 1.0)
               COMPUTE PUSH = CREST * FUNCTION COS(PHASE)
                              * WAVE-AMP * 0.36
               COMPUTE W-X = W-X - HEADING-X * PUSH
               COMPUTE W-Z = W-Z - HEADING-Z * PUSH
               COMPUTE SEA-H = SEA-H + CREST * WAVE-AMP
               ADD WAVE-AMP TO AMP-SUM
      *        The next wave is shorter, lower and from elsewhere.
               COMPUTE WAVE-AMP = WAVE-AMP * 0.79
               COMPUTE WAVE-K = WAVE-K * 1.27
               COMPUTE TURNED = HEADING-X * -0.35 - HEADING-Z * 0.937
               COMPUTE HEADING-Z = HEADING-X * 0.937
                                   - HEADING-Z * 0.35
               MOVE TURNED TO HEADING-X
           END-PERFORM
           COMPUTE SEA-H = SEA-H / AMP-SUM * SWELL.

       FIND-THE-WATER.
           COMPUTE RAY-T = (SWELL - EYE-Y) / DIR-Y
           MOVE 6 TO WAVE-COUNT
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 44
               COMPUTE W-X = EYE-X + DIR-X * RAY-T
               COMPUTE W-Z = EYE-Z + DIR-Z * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               PERFORM RAISE-THE-SEA
               COMPUTE DIST = P-Y - SEA-H
               IF DIST < 0.0015 * RAY-T OR RAY-T > 190.0
                   EXIT PERFORM
               END-IF
               COMPUTE RAY-T = RAY-T + DIST
                       * FUNCTION MIN(1.0 / FUNCTION ABS(DIR-Y),
                                      1.0 + RAY-T * 0.05)
           END-PERFORM
           COMPUTE RAY-END = FUNCTION MIN(RAY-T, 190.0).

      *----------------------------------------------------------------
      * The boat
      *----------------------------------------------------------------
       FLOAT-THE-BOAT.
           COMPUTE BOAT-X = 2.35 + 0.25 * FUNCTION SIN(CLOCK * 0.13)
           MOVE 5 TO WAVE-COUNT
           MOVE BOAT-X TO W-X
           MOVE BOAT-Z TO W-Z
           PERFORM RAISE-THE-SEA
           COMPUTE BOAT-Y = SEA-H - 0.15
           COMPUTE W-X = BOAT-X + 0.9
           MOVE BOAT-Z TO W-Z
           PERFORM RAISE-THE-SEA
           COMPUTE PITCH = (SEA-H - BOAT-Y - 0.15) * 0.75
           MOVE BOAT-X TO W-X
           COMPUTE W-Z = BOAT-Z + 0.6
           PERFORM RAISE-THE-SEA
           COMPUTE ROLL = (SEA-H - BOAT-Y - 0.15) * 0.8.

      * Distance from P to the folded paper.
       MEASURE-BOAT.
           COMPUTE BX = (P-X - BOAT-X) / 1.25
           COMPUTE B-Y = (P-Y - BOAT-Y) / 1.25
           COMPUTE BZ = (P-Z - BOAT-Z) / 1.25
           COMPUTE TURNED = BX * 0.93 + BZ * 0.37
           COMPUTE BZ = BZ * 0.93 - BX * 0.37
           MOVE TURNED TO BX
           COMPUTE TURNED = BX + B-Y * PITCH
           COMPUTE B-Y = B-Y - BX * PITCH - BZ * ROLL
           MOVE TURNED TO BX
           COMPUTE BZ = BZ + B-Y * ROLL
      *    The hull: a keel that opens out as it rises, sharp at both
      *    ends, its rim swept up to bow and stern.
           COMPUTE HX = FUNCTION ABS(BX)
           COMPUTE HZ = FUNCTION ABS(BZ)
           COMPUTE HY = FUNCTION MAX(B-Y, 0.0)
           COMPUTE HULL = HX / (0.92 + 0.95 * HY)
                          + HZ / (0.20 + 0.52 * HY) - 1.0
           COMPUTE HD = B-Y - 0.32 - 0.17 * HX * HX
           COMPUTE HULL = FUNCTION MAX(HULL, 0.0 - HULL - 0.16
                          - 4.0 * FUNCTION MAX(0.0, 0.12 - B-Y))
                          * 0.22
           COMPUTE HULL = FUNCTION MAX(HULL, HD * 0.8)
           COMPUTE HULL = FUNCTION MAX(HULL, -0.12 - B-Y)
      *    The peak in the middle that every paper boat has.
           COMPUTE SAIL = (HX / 0.78 + HZ / 0.17 + B-Y / 1.08 - 1.0)
                          * 0.15
           COMPUTE SAIL = FUNCTION MAX(SAIL, -0.1 - B-Y)
           COMPUTE DIST = FUNCTION MIN(HULL, SAIL) * 1.25.

       LOOK-FOR-THE-BOAT.
           MOVE 0 TO ON-BOAT
      *    Only rays that pass near it need to look.
           COMPUTE HX = BOAT-X - EYE-X
           COMPUTE HY = BOAT-Y + 0.6 - EYE-Y
           COMPUTE HZ = BOAT-Z - EYE-Z
           COMPUTE BOAT-T = HX * DIR-X + HY * DIR-Y + HZ * DIR-Z
           COMPUTE HD = HX ** 2 + HY ** 2 + HZ ** 2 - BOAT-T ** 2
           IF HD > 4.2 OR BOAT-T < -2.0
               EXIT PARAGRAPH
           END-IF
           COMPUTE RAY-T = FUNCTION MAX(0.02, BOAT-T - 2.1)
           PERFORM VARYING STEP-NO FROM 1 BY 1
                   UNTIL STEP-NO > BOAT-STEPS
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM MEASURE-BOAT
               IF DIST < 0.003
                   MOVE 1 TO ON-BOAT
                   EXIT PERFORM
               END-IF
               IF RAY-T > BOAT-LIMIT OR RAY-T > BOAT-T + 2.1
                   EXIT PERFORM
               END-IF
               ADD DIST TO RAY-T
           END-PERFORM.

       PAINT-THE-BOAT.
           MOVE POINT-AT TO HIT-POINT
      *    Which card is it? Look at the printing before we move.
           COMPUTE CU = 36.0 + BX * 25.0
           COMPUTE CV = 11.5 - B-Y * 14.0
           MOVE 1.0 TO PAPER-R
           COMPUTE COL-NO = FUNCTION INTEGER(CU) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(CV) + 1
           IF COL-NO >= 1 AND <= 80 AND ROW-NO >= 1 AND <= 12
               IF PUNCH(12, ROW-NO, COL-NO) > 0.5
                  AND FUNCTION ABS(CU - COL-NO + 0.5) < 0.36
                  AND FUNCTION ABS(CV - ROW-NO + 0.5) < 0.38
                   MOVE 0.22 TO PAPER-R
               END-IF
           END-IF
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
               COMPUTE P-X = H-X + FX * 0.004
               COMPUTE P-Y = H-Y + FY * 0.004
               COMPUTE P-Z = H-Z + FZ * 0.004
               PERFORM MEASURE-BOAT
               COMPUTE N-X = N-X + FX * DIST
               COMPUTE N-Y = N-Y + FY * DIST
               COMPUTE N-Z = N-Z + FZ * DIST
           END-PERFORM
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
                         + 0.000001
           DIVIDE LEN INTO N-X N-Y N-Z
      *    Paper lets light through, so its dark side is not dark.
           COMPUTE LIT = N-X * SUN-X + N-Y * SUN-Y + N-Z * SUN-Z
           COMPUTE SUNWARD = FUNCTION MAX(0.0, LIT)
                             + 0.50 * FUNCTION MAX(0.0, - LIT)
           COMPUTE HEIGHT = 0.5 + 0.5 * N-Y
           COMPUTE PAPER-G = PAPER-R * 0.74
           COMPUTE PAPER-B = PAPER-R * 0.42
           COMPUTE OUT-R = PAPER-R * (SUNWARD * 1.25
                           + 0.10 + 0.10 * HEIGHT)
           COMPUTE OUT-G = PAPER-G * (SUNWARD * 0.80
                           + 0.11 + 0.13 * HEIGHT)
           COMPUTE OUT-B = PAPER-B * (SUNWARD * 0.50
                           + 0.18 + 0.20 * HEIGHT).

      *----------------------------------------------------------------
      * Sky
      *----------------------------------------------------------------
       LOOK-AT-THE-SKY.
           PERFORM LOOK-AT-CLEAR-SKY
           COMPUTE HEIGHT = FUNCTION MAX(0.0, DIR-Y)
           IF HEIGHT < 0.012
               EXIT PARAGRAPH
           END-IF
      *    Clouds on a sheet far overhead, lit along their sunny edge.
           COMPUTE NX = DIR-X / (HEIGHT + 0.10) * 1.05 + CLOCK * 0.006
           COMPUTE NY = DIR-Z / (HEIGHT + 0.10) * 1.55 - CLOCK * 0.010
           MOVE NX TO KEPT-X
           MOVE NY TO KEPT-Y
           MOVE 0 TO NZ
           MOVE 6 TO OCTAVES
           PERFORM FBM-2
           MOVE FBM-OUT TO CLOUD
           COMPUTE NX = KEPT-X + SUN-X * 0.16
           COMPUTE NY = KEPT-Y + SUN-Z * 0.16
           MOVE 0 TO NZ
           MOVE 4 TO OCTAVES
           PERFORM FBM-2
           COMPUTE CLOUD-LIT = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                               0.50 + (CLOUD - FBM-OUT) * 3.2))
           MOVE 0.47 TO EDGE-LO
           MOVE 0.80 TO EDGE-HI
           MOVE CLOUD TO SX
           PERFORM SMOOTH-STEP
           COMPUTE BLEND = SMOOTH-OUT * FUNCTION MIN(1.0,
                           HEIGHT * 7.0) * 0.92
           COMPUTE SKY-R = SKY-R + BLEND * (0.20 + 0.72 * CLOUD-LIT
                           + 0.9 * SUNWARD ** 8 - SKY-R)
           COMPUTE SKY-G = SKY-G + BLEND * (0.15 + 0.34 * CLOUD-LIT
                           + 0.45 * SUNWARD ** 8 - SKY-G)
           COMPUTE SKY-B = SKY-B + BLEND * (0.30 + 0.22 * CLOUD-LIT
                           + 0.2 * SUNWARD ** 8 - SKY-B).

      * Peach at the horizon, rose above it, then the last of the night.
       LOOK-AT-CLEAR-SKY.
           COMPUTE HEIGHT = FUNCTION MAX(0.0, DIR-Y)
           COMPUTE SUNWARD = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Y * SUN-Y + DIR-Z * SUN-Z)
           COMPUTE BLEND = 1.0 - FUNCTION EXP(HEIGHT * -5.0)
           COMPUTE SKY-R = 0.80 - 0.42 * BLEND
           COMPUTE SKY-G = 0.36 - 0.07 * BLEND
           COMPUTE SKY-B = 0.27 + 0.20 * BLEND
           COMPUTE BLEND = 1.0 - FUNCTION EXP(HEIGHT * -1.6)
           COMPUTE SKY-R = SKY-R * (1.0 - 0.95 * BLEND)
           COMPUTE SKY-G = SKY-G * (1.0 - 0.35 * BLEND)
           COMPUTE SKY-B = SKY-B * (1.0 + 0.05 * BLEND)
           COMPUTE GLITTER = 0.30 * SUNWARD ** 9
                             + 0.8 * SUNWARD ** 120
                             + 22.0 * SUNWARD ** 3600
           COMPUTE SKY-R = SKY-R + GLITTER * 1.00
           COMPUTE SKY-G = SKY-G + GLITTER * 0.56
           COMPUTE SKY-B = SKY-B + GLITTER * 0.26.

      *----------------------------------------------------------------
      * Water
      *----------------------------------------------------------------
       PAINT-THE-WATER.
           MOVE RAY-END TO RAY-T
           COMPUTE H-X = EYE-X + DIR-X * RAY-T
           COMPUTE H-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE H-Z = EYE-Z + DIR-Z * RAY-T
      *    Fine ripples up close, fewer of them far away.
           COMPUTE WAVE-COUNT = 17 - 8 * FUNCTION MIN(1.0,
                                RAY-T * 0.02)
           COMPUTE LEN = 0.004 + RAY-T * 0.0012
           MOVE H-X TO W-X
           MOVE H-Z TO W-Z
           PERFORM RAISE-THE-SEA
           MOVE SEA-H TO SEA-HERE
           COMPUTE W-X = H-X + LEN
           MOVE H-Z TO W-Z
           PERFORM RAISE-THE-SEA
           COMPUTE N-X = (SEA-HERE - SEA-H) / LEN
           MOVE H-X TO W-X
           COMPUTE W-Z = H-Z + LEN
           PERFORM RAISE-THE-SEA
           COMPUTE N-Z = (SEA-HERE - SEA-H) / LEN
           COMPUTE THIN = 1.0 / (1.0 + RAY-T * 0.012)
           COMPUTE N-X = N-X * THIN
           COMPUTE N-Z = N-Z * THIN
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + 1.0 + N-Z ** 2)
           COMPUTE N-X = N-X / LEN
           COMPUTE N-Y = 1.0 / LEN
           COMPUTE N-Z = N-Z / LEN

           COMPUTE FACING = FUNCTION MAX(0.0,
                   0.0 - DIR-X * N-X - DIR-Y * N-Y - DIR-Z * N-Z)
           COMPUTE FRESNEL = 0.02 + 0.98 * (1.0 - FACING) ** 5
      *    What is inside the water: dark where it is deep, green glass
      *    where a crest is thin and the sun is behind it.
           COMPUTE THIN = FUNCTION MAX(0.0, SEA-HERE / SWELL - 0.28)
           COMPUTE SUNWARD = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Z * SUN-Z)
           COMPUTE THIN = THIN * (0.35 + 1.15 * SUNWARD ** 3)
           COMPUTE DEEP-R = 0.006 + 0.07 * THIN
           COMPUTE DEEP-G = 0.038 + 0.56 * THIN
           COMPUTE DEEP-B = 0.072 + 0.46 * THIN

      *    Then bounce the ray off it and look at the sky, or the boat.
           COMPUTE LEN = 2.0 * (DIR-X * N-X + DIR-Y * N-Y
                                + DIR-Z * N-Z)
           COMPUTE DIR-X = DIR-X - LEN * N-X
           COMPUTE DIR-Y = FUNCTION ABS(DIR-Y - LEN * N-Y)
           COMPUTE DIR-Z = DIR-Z - LEN * N-Z
           PERFORM LOOK-AT-CLEAR-SKY
           MOVE HIT-POINT TO EYE
           MOVE 30.0 TO BOAT-LIMIT
           MOVE 26 TO BOAT-STEPS
           PERFORM LOOK-FOR-THE-BOAT
           IF BOAT-SEEN
               COMPUTE SKY-R = SKY-R * 0.35 + 0.30
               COMPUTE SKY-G = SKY-G * 0.35 + 0.20
               COMPUTE SKY-B = SKY-B * 0.35 + 0.11
           END-IF
           COMPUTE OUT-R = DEEP-R + (SKY-R - DEEP-R) * FRESNEL
           COMPUTE OUT-G = DEEP-G + (SKY-G - DEEP-G) * FRESNEL
           COMPUTE OUT-B = DEEP-B + (SKY-B - DEEP-B) * FRESNEL

      *    Distance dissolves into the sky it meets.
           MOVE RAY-KEPT TO DIRECTION
           MOVE 0.0 TO DIR-Y
           PERFORM LOOK-AT-CLEAR-SKY
           COMPUTE BLEND = 1.0 - FUNCTION EXP(RAY-END * RAY-END
                                              * -0.00022)
           COMPUTE OUT-R = OUT-R + (SKY-R - OUT-R) * BLEND
           COMPUTE OUT-G = OUT-G + (SKY-G - OUT-G) * BLEND
           COMPUTE OUT-B = OUT-B + (SKY-B - OUT-B) * BLEND.

       COPY OPTICS.
