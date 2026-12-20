       IDENTIFICATION DIVISION.
       PROGRAM-ID. PATIO.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A courtyard of orange trees, watered by channels.
      *
      * Nothing here is in charge. Each channel carries whatever is put
      * in it, in order, from whoever sends to whoever receives, and
      * the whole garden gets done.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * One court, and the channels round it.
       78 COURT-X              VALUE 7.0.
       78 COURT-Z              VALUE 8.0.
       78 HALF-WIDE            VALUE 0.50.
       78 BED-Y                VALUE -0.50.
       78 WATER-Y              VALUE -0.13.
      * Late morning.
       78 SUN-X                VALUE 0.6800.
       78 SUN-Y                VALUE 0.5700.
       78 SUN-Z                VALUE 0.4614.
      * An orange every so often, and how fast the water takes it.
       78 ORANGE-GAP           VALUE 1.9.
       78 ORANGE-R             VALUE 0.185.
       78 CURRENT-RATE         VALUE 0.34.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 PLAN-VIEW.
          05 CELL-NX           COMP-1.
          05 CELL-NZ           COMP-1.
          05 C-X               COMP-1.
          05 C-Z               COMP-1.
          05 Q-X               COMP-1.
          05 Q-Z               COMP-1.
          05 BANK              COMP-1.
          05 D-GROUND          COMP-1.
          05 D-ORANGE          COMP-1.
          05 D-TREE            COMP-1.
          05 D-TRUNK           COMP-1.
       01 FRUIT.
          05 LANE              PIC S9(9) COMP-5.
          05 LANE-NO           COMP-1.
          05 DRIFT             COMP-1.
          05 O-X               COMP-1.
          05 O-Y               COMP-1.
          05 O-Z               COMP-1.
       01 WATER.
          05 BEND              COMP-1.
          05 W-X               COMP-1.
          05 W-Z               COMP-1.
          05 DEEP              COMP-1.
          05 CAUSTIC           COMP-1.
          05 FRESNEL           COMP-1.
          05 RIPPLE-X          COMP-1.
          05 RIPPLE-Z          COMP-1.
       01 TILE.
          05 TU                COMP-1.
          05 TV                COMP-1.
          05 STAR-A            COMP-1.
          05 STAR-B            COMP-1.
          05 STAR-D            COMP-1.
       01 LIGHTING.
          05 TONE-R            COMP-1.
          05 TONE-G            COMP-1.
          05 TONE-B            COMP-1.
          05 LIT               COMP-1.
          05 SHADOW            COMP-1.
          05 SHADE             COMP-1.
          05 SHEEN             COMP-1.
          05 GLOSS             COMP-1.
          05 HAZE              COMP-1.
          05 KEPT-X            COMP-1.
          05 KEPT-Y            COMP-1.
          05 KEPT-Z            COMP-1.
          05 HIT-KIND          PIC S9(9) COMP-5.
             88 HIT-SKY        VALUE 0.
             88 HIT-MARBLE     VALUE 1.
             88 HIT-WATER      VALUE 2.
             88 HIT-ORANGE     VALUE 3.
             88 HIT-TREE       VALUE 4.
             88 HIT-TRUNK      VALUE 5.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
      *    Come in over the trees and end up looking along the water.
           COMPUTE FX = SCROLL * SCROLL * (3.0 - 2.0 * SCROLL)
           COMPUTE EYE-X = 3.3 - FX * 3.0 + POINTER-X * 0.4
           COMPUTE EYE-Y = 5.3 - FX * 3.9 + POINTER-Y * 0.3
           COMPUTE EYE-Z = -4.9 + FX * 5.6
                           + 0.7 * FUNCTION SIN(CLOCK * 0.07)
           COMPUTE AIM-X = EYE-X - 1.9 + FX * 1.6
           COMPUTE AIM-Y = 0.65 - FX * 0.05
           COMPUTE AIM-Z = EYE-Z + 7.4
           MOVE 1.75 TO ZOOM
           PERFORM AIM-CAMERA
           PERFORM FOLLOW-THE-RAY
           COMPUTE HAZE = FUNCTION EXP(RAY-T * RAY-T * -0.00036)
           EVALUATE TRUE
               WHEN HIT-WATER
                   PERFORM PAINT-THE-WATER
               WHEN HIT-ORANGE
                   PERFORM PAINT-AN-ORANGE
               WHEN HIT-TREE
                   PERFORM PAINT-THE-LEAVES
               WHEN HIT-TRUNK
                   PERFORM FIND-NORMAL
                   MOVE 0.16 TO TONE-R
                   MOVE 0.10 TO TONE-G
                   MOVE 0.06 TO TONE-B
                   PERFORM FIND-SHADOW
                   PERFORM LIGHT-IT
               WHEN HIT-MARBLE
                   PERFORM PAINT-THE-MARBLE
               WHEN OTHER
                   MOVE 0 TO HAZE
           END-EVALUATE
      *    The far end of the garden goes off into a warm haze, with a
      *    hot blue sky on top of it.
           COMPUTE LEN = FUNCTION MAX(0.0, DIR-Y)
           COMPUTE LEN = 1.0 - FUNCTION EXP(LEN * -7.0)
           COMPUTE OUT-R = OUT-R * HAZE + (1.0 - HAZE)
                           * (0.92 - 0.82 * LEN)
           COMPUTE OUT-G = OUT-G * HAZE + (1.0 - HAZE)
                           * (0.74 - 0.38 * LEN)
           COMPUTE OUT-B = OUT-B * HAZE + (1.0 - HAZE)
                           * (0.52 + 0.30 * LEN)
           GOBACK.

      *----------------------------------------------------------------
      * The garden
      *----------------------------------------------------------------
      * Distance to the nearest bank: below zero in a channel.
       PACE-IT-OUT.
           COMPUTE CELL-NX = FUNCTION INTEGER(P-X / COURT-X + 0.5)
           COMPUTE CELL-NZ = FUNCTION INTEGER(P-Z / COURT-Z + 0.5)
           COMPUTE C-X = P-X - CELL-NX * COURT-X
           COMPUTE C-Z = P-Z - CELL-NZ * COURT-Z
           COMPUTE Q-X = FUNCTION ABS(C-X)
           COMPUTE Q-Z = FUNCTION ABS(C-Z)
           COMPUTE BANK = FUNCTION MIN(Q-X, Q-Z) - HALF-WIDE
      *    An eight-sided basin where two channels meet.
           COMPUTE HD = FUNCTION MAX(Q-X, Q-Z, 0.7071 * (Q-X + Q-Z))
                        - 1.55
           COMPUTE BANK = FUNCTION MIN(BANK, HD).

       MEASURE.
           PERFORM PACE-IT-OUT
           EVALUATE TRUE
               WHEN BANK > 0
                   MOVE P-Y TO D-GROUND
               WHEN P-Y > 0
                   COMPUTE D-GROUND = FUNCTION SQRT(P-Y ** 2
                                                    + BANK ** 2)
               WHEN OTHER
                   COMPUTE D-GROUND = FUNCTION MIN(0.0 - BANK,
                                                   P-Y - BED-Y)
           END-EVALUATE
           MOVE D-GROUND TO DIST
           MOVE 9.0 TO D-ORANGE
           IF P-Y > 0.16
               COMPUTE DIST = FUNCTION MIN(DIST, P-Y - 0.13)
           ELSE
               IF BANK < 0.3
                   PERFORM FIND-THE-ORANGES VARYING LANE FROM 1 BY 1
                           UNTIL LANE > 2
                   COMPUTE DIST = FUNCTION MIN(DIST, D-ORANGE)
               END-IF
           END-IF
      *    One tree in the middle of each court, clipped round.
           COMPUTE FX = COURT-X * 0.5 - Q-X
           COMPUTE FZ = COURT-Z * 0.5 - Q-Z
           COMPUTE D-TRUNK = FUNCTION MAX(
                   FUNCTION SQRT(FX ** 2 + FZ ** 2) - 0.085,
                   P-Y - 2.0)
           COMPUTE D-TREE = FUNCTION SQRT(FX ** 2 + FZ ** 2
                            + ((P-Y - 2.35) * 1.12) ** 2) - 1.02
           IF D-TREE < 0.35
               COMPUTE D-TREE = D-TREE + 0.075
                       * FUNCTION SIN(P-X * 9.0 + P-Y * 4.0)
                       * FUNCTION SIN(P-Y * 11.0 - P-Z * 3.0)
                       * FUNCTION SIN(P-Z * 10.0 + P-X * 2.0)
           END-IF
           COMPUTE DIST = FUNCTION MIN(DIST, D-TRUNK, D-TREE * 0.70).

      * The nearest orange in either channel. Where each one sits
      * across the stream comes from its number.
       FIND-THE-ORANGES.
           IF LANE = 1
               COMPUTE LANE-NO = CELL-NX * 2.0 + 40.0
               COMPUTE DRIFT = P-Z - CLOCK * CURRENT-RATE
                               + LANE-NO * 0.73
               MOVE C-X TO O-X
           ELSE
               COMPUTE LANE-NO = CELL-NZ * 2.0 + 41.0
               COMPUTE DRIFT = P-X + CLOCK * CURRENT-RATE
                               + LANE-NO * 0.73
               MOVE C-Z TO O-X
           END-IF
           COMPUTE HX = FUNCTION INTEGER(DRIFT / ORANGE-GAP)
           COMPUTE O-Z = DRIFT - (HX + 0.5) * ORANGE-GAP
           MOVE LANE-NO TO HY
           MOVE 2.0 TO HZ
           PERFORM HASH-3
      *    Don't look so far ahead that you miss the next one.
           COMPUTE D-ORANGE = FUNCTION MIN(D-ORANGE,
                   1.14 - FUNCTION ABS(O-Z))
           IF HASH-OUT > 0.80
               EXIT PARAGRAPH
           END-IF
           PERFORM HASH-AGAIN
           COMPUTE O-X = O-X - (HX - 0.5) * 0.48
           COMPUTE O-Z = O-Z - (HY - 0.5) * 1.10
           COMPUTE O-Y = P-Y - WATER-Y - 0.045 - 0.014
                   * FUNCTION SIN(CLOCK * 1.7 + HD)
           COMPUTE HD = FUNCTION SQRT(O-X ** 2 + O-Y ** 2
                   + O-Z ** 2) - ORANGE-R * (0.86 + 0.28 * HZ)
           COMPUTE D-ORANGE = FUNCTION MIN(D-ORANGE, HD).

       FOLLOW-THE-RAY.
           SET HIT-SKY TO TRUE
           MOVE 60.0 TO RAY-END
           MOVE 0.0 TO RAY-T
           IF EYE-Y > 3.45 AND DIR-Y < -0.001
               COMPUTE RAY-T = (3.45 - EYE-Y) / DIR-Y
           END-IF
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 100
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM MEASURE
               IF DIST < 0.0011 * RAY-T
                   SET HIT-MARBLE TO TRUE
                   EXIT PERFORM
               END-IF
               IF P-Y < WATER-Y
                   SET HIT-WATER TO TRUE
                   EXIT PERFORM
               END-IF
               IF RAY-T > RAY-END OR P-Y > 3.5 AND DIR-Y > 0
                   EXIT PERFORM
               END-IF
               ADD DIST TO RAY-T
           END-PERFORM
      *    A ray that skims a wall runs out of steps before it lands.
           IF STEP-NO > 100 AND RAY-T < RAY-END
               SET HIT-MARBLE TO TRUE
           END-IF
           IF HIT-SKY
               MOVE RAY-END TO RAY-T
               EXIT PARAGRAPH
           END-IF
           IF HIT-WATER
               COMPUTE RAY-T = (WATER-Y - EYE-Y) / DIR-Y
           ELSE
               EVALUATE TRUE
                   WHEN D-ORANGE < DIST + 0.002
                       SET HIT-ORANGE TO TRUE
                   WHEN D-TREE * 0.70 < DIST + 0.002
                       SET HIT-TREE TO TRUE
                   WHEN D-TRUNK < DIST + 0.002
                       SET HIT-TRUNK TO TRUE
               END-EVALUATE
           END-IF
           COMPUTE H-X = EYE-X + DIR-X * RAY-T
           COMPUTE H-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE H-Z = EYE-Z + DIR-Z * RAY-T.

       FIND-NORMAL.
           INITIALIZE NORMAL-VECTOR
           PERFORM VARYING TAP-NO FROM 1 BY 1 UNTIL TAP-NO > 4
               MOVE -1.0 TO KEPT-X KEPT-Y KEPT-Z
               IF TAP-NO = 1 OR 4
                   MOVE 1.0 TO KEPT-X
               END-IF
               IF TAP-NO = 2 OR 4
                   MOVE 1.0 TO KEPT-Y
               END-IF
               IF TAP-NO = 3 OR 4
                   MOVE 1.0 TO KEPT-Z
               END-IF
               COMPUTE P-X = H-X + KEPT-X * 0.004
               COMPUTE P-Y = H-Y + KEPT-Y * 0.004
               COMPUTE P-Z = H-Z + KEPT-Z * 0.004
               PERFORM MEASURE
               COMPUTE N-X = N-X + KEPT-X * DIST
               COMPUTE N-Y = N-Y + KEPT-Y * DIST
               COMPUTE N-Z = N-Z + KEPT-Z * DIST
           END-PERFORM
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
                         + 0.000001
           DIVIDE LEN INTO N-X N-Y N-Z.

      * Does the sun get here? Leaves let a little through, in spots.
       FIND-SHADOW.
           MOVE 1.0 TO SHADOW
           MOVE 0.06 TO LEN
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 26
               COMPUTE P-X = H-X + N-X * 0.02 + SUN-X * LEN
               COMPUTE P-Y = H-Y + N-Y * 0.02 + SUN-Y * LEN
               COMPUTE P-Z = H-Z + N-Z * 0.02 + SUN-Z * LEN
               PERFORM MEASURE
               COMPUTE SHADOW = FUNCTION MIN(SHADOW,
                                0.5 + 9.0 * DIST / LEN)
               IF SHADOW < 0.02 OR P-Y > 3.5
                   EXIT PERFORM
               END-IF
               COMPUTE LEN = LEN + FUNCTION MAX(0.04, DIST)
           END-PERFORM
           COMPUTE SHADOW = FUNCTION MAX(0.0, SHADOW)
           COMPUTE SHADOW = SHADOW * SHADOW * (3.0 - 2.0 * SHADOW)
           IF SHADOW < 0.98 AND H-Y < 0.5
      *        Where the sun would cross the middle of the tree.
               COMPUTE LEN = (2.3 - H-Y) / SUN-Y
               COMPUTE NX = (H-X + SUN-X * LEN) * 4.6 + CLOCK * 0.10
               COMPUTE NY = (H-Z + SUN-Z * LEN) * 4.6
               MOVE 6.0 TO NZ
               MOVE 2 TO OCTAVES
               PERFORM FBM-2
               MOVE 0.40 TO EDGE-LO
               MOVE 0.62 TO EDGE-HI
               MOVE FBM-OUT TO SX
               PERFORM SMOOTH-STEP
               COMPUTE SHADOW = SHADOW + (1.0 - SHADOW)
                                * SMOOTH-OUT * 0.75
           END-IF.

       LIGHT-IT.
           COMPUTE LIT = FUNCTION MAX(0.0, N-X * SUN-X + N-Y * SUN-Y
                         + N-Z * SUN-Z) * SHADOW
           COMPUTE SHADE = 0.55 + 0.45 * N-Y
      *    Warm sun, blue shade, and a glow up off the paving.
           COMPUTE OUT-R = TONE-R * (LIT * 1.10 + SHADE * 0.11
                           + (1.0 - SHADE) * 0.16)
           COMPUTE OUT-G = TONE-G * (LIT * 0.92 + SHADE * 0.16
                           + (1.0 - SHADE) * 0.13)
           COMPUTE OUT-B = TONE-B * (LIT * 0.66 + SHADE * 0.27
                           + (1.0 - SHADE) * 0.09).

      *----------------------------------------------------------------
      * What things are made of
      *----------------------------------------------------------------
       PAINT-THE-MARBLE.
           MOVE 0 TO N-X N-Z
           MOVE 1.0 TO N-Y
           IF H-Y < -0.02
               PERFORM FIND-NORMAL
           END-IF
      *    White, with grey veins, laid in slabs.
           COMPUTE NX = H-X * 0.9
           COMPUTE NY = H-Z * 0.9
           MOVE 1.0 TO NZ
           MOVE 4 TO OCTAVES
           PERFORM FBM-2
           COMPUTE HD = FUNCTION ABS(FBM-OUT - 0.47)
           COMPUTE HD = FUNCTION EXP(HD * -34.0)
           COMPUTE TONE-R = 0.80 - 0.20 * HD
           MOVE H-X TO P-X
           MOVE H-Y TO P-Y
           MOVE H-Z TO P-Z
           PERFORM PACE-IT-OUT
           COMPUTE TU = H-X / 1.167
           COMPUTE TV = H-Z / 1.1429
           COMPUTE TU = FUNCTION ABS(TU - FUNCTION INTEGER(TU) - 0.5)
           COMPUTE TV = FUNCTION ABS(TV - FUNCTION INTEGER(TV) - 0.5)
           IF FUNCTION MAX(TU, TV) > 0.491 AND BANK > 0.42
               COMPUTE TONE-R = TONE-R * 0.74
           END-IF
           COMPUTE TONE-G = TONE-R * 0.975
           COMPUTE TONE-B = TONE-R * 0.93
      *    A band of tile along every bank.
           IF BANK > 0.10 AND < 0.36 AND H-Y > -0.01
               COMPUTE TU = H-X / 0.26
               COMPUTE TV = H-Z / 0.26
               PERFORM LAY-A-TILE
           END-IF
           PERFORM FIND-SHADOW
           PERFORM LIGHT-IT.

      * An eight-pointed star is two squares, one of them turned.
       LAY-A-TILE.
           COMPUTE HX = FUNCTION INTEGER(TU)
           COMPUTE HY = FUNCTION INTEGER(TV)
           COMPUTE TU = FUNCTION ABS(TU - HX - 0.5)
           COMPUTE TV = FUNCTION ABS(TV - HY - 0.5)
           COMPUTE STAR-A = FUNCTION MAX(TU, TV)
           COMPUTE STAR-B = 0.7071 * (TU + TV)
           COMPUTE STAR-D = FUNCTION MIN(STAR-A, STAR-B) - 0.33
           MOVE 7.0 TO HZ
           PERFORM HASH-3
           EVALUATE TRUE
               WHEN FUNCTION ABS(STAR-D) < 0.035
                   MOVE 0.80 TO TONE-R
                   MOVE 0.80 TO TONE-G
                   MOVE 0.74 TO TONE-B
               WHEN STAR-D < 0 AND HASH-OUT > 0.80
                   MOVE 0.82 TO TONE-R
                   MOVE 0.40 TO TONE-G
                   MOVE 0.05 TO TONE-B
               WHEN STAR-D < 0
                   MOVE 0.015 TO TONE-R
                   COMPUTE TONE-G = 0.10 + 0.12 * HASH-OUT
                   MOVE 0.50 TO TONE-B
               WHEN OTHER
                   MOVE 0.02 TO TONE-R
                   COMPUTE TONE-G = 0.42 + 0.14 * HASH-OUT
                   MOVE 0.42 TO TONE-B
           END-EVALUATE.

       PAINT-AN-ORANGE.
           PERFORM FIND-NORMAL
           COMPUTE NX = O-X * 70.0 + 20.0
           COMPUTE NY = (O-Z + O-Y) * 70.0 + 20.0
           MOVE 4.0 TO NZ
           PERFORM NOISE-2
           COMPUTE HD = 0.90 + 0.18 * NOISE-OUT
           COMPUTE TONE-R = 0.98 * HD
           COMPUTE TONE-G = 0.30 * HD
           COMPUTE TONE-B = 0.012
           PERFORM FIND-SHADOW
           PERFORM LIGHT-IT
           MOVE 60.0 TO GLOSS
           PERFORM ADD-A-HIGHLIGHT.

       ADD-A-HIGHLIGHT.
           COMPUTE HX = SUN-X - DIR-X
           COMPUTE HY = SUN-Y - DIR-Y
           COMPUTE HZ = SUN-Z - DIR-Z
           COMPUTE LEN = FUNCTION SQRT(HX ** 2 + HY ** 2 + HZ ** 2)
           COMPUTE SHEEN = FUNCTION MAX(0.0, (HX * N-X + HY * N-Y
                           + HZ * N-Z) / LEN)
           COMPUTE SHEEN = SHEEN ** GLOSS * 0.9 * SHADOW
           ADD SHEEN TO OUT-R OUT-G OUT-B.

       PAINT-THE-LEAVES.
           PERFORM FIND-NORMAL
      *    Each leaf is a patch of its own, tilted its own way.
           COMPUTE NX = H-X * 5.0
           COMPUTE NY = H-Y * 5.0
           COMPUTE NZ = H-Z * 5.0
           PERFORM NOISE-3
           COMPUTE HD = NOISE-OUT * 3.0
           COMPUTE HX = FUNCTION INTEGER((H-X + H-Y * 0.6) * 12.0 + HD)
           COMPUTE HY = FUNCTION INTEGER((H-Y - H-Z * 0.7) * 12.0 - HD)
           COMPUTE HZ = FUNCTION INTEGER((H-Z + H-X * 0.5) * 12.0 + HD)
           PERFORM HASH-3
           PERFORM HASH-AGAIN
           COMPUTE N-X = N-X + (HX - 0.5) * 1.5
           COMPUTE N-Y = N-Y + (HY - 0.5) * 1.5
           COMPUTE N-Z = N-Z + (HZ - 0.5) * 1.5
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
                         + 0.0001
           DIVIDE LEN INTO N-X N-Y N-Z
           MOVE HASH-OUT TO HD
           COMPUTE TONE-R = 0.035 + 0.085 * HD * HD
           COMPUTE TONE-G = 0.085 + 0.130 * HD
           COMPUTE TONE-B = 0.018 + 0.020 * HD
           COMPUTE TU = H-X * 2.9
           COMPUTE TV = H-Y * 2.9
           COMPUTE STAR-D = H-Z * 2.9
           COMPUTE HX = FUNCTION INTEGER(TU)
           COMPUTE HY = FUNCTION INTEGER(TV)
           COMPUTE HZ = FUNCTION INTEGER(STAR-D)
           COMPUTE TU = TU - HX - 0.5
           COMPUTE TV = TV - HY - 0.5
           COMPUTE STAR-D = STAR-D - HZ - 0.5
           PERFORM HASH-3
           COMPUTE STAR-D = TU ** 2 + TV ** 2 + STAR-D ** 2
           IF HASH-OUT > 0.45 AND STAR-D < 0.085
               COMPUTE N-X = N-X * 0.4 + TU * 2.2
               COMPUTE N-Y = N-Y * 0.4 + TV * 2.2
               MOVE 0.95 TO TONE-R
               MOVE 0.28 TO TONE-G
               MOVE 0.01 TO TONE-B
           END-IF
           PERFORM FIND-SHADOW
           COMPUTE SHADOW = 0.12 + 0.88 * SHADOW
           PERFORM LIGHT-IT
      *    Sun coming through from the other side.
           COMPUTE LIT = FUNCTION MAX(0.0, 0.0 - N-X * SUN-X
                         - N-Z * SUN-Z) * 0.22 * HD
           COMPUTE OUT-R = OUT-R + LIT * 0.40
           COMPUTE OUT-G = OUT-G + LIT * 0.55.

      *----------------------------------------------------------------
      * Water: look at the sky in it, and look at the tiles through it
      *----------------------------------------------------------------
       PAINT-THE-WATER.
           MOVE 0 TO N-X N-Z
           MOVE 1.0 TO N-Y
           PERFORM FIND-SHADOW
           COMPUTE NX = H-X * 5.0 + CLOCK * 0.30
           COMPUTE NY = H-Z * 5.0 - CLOCK * 0.55
           MOVE 1.0 TO NZ
           MOVE 2 TO OCTAVES
           PERFORM FBM-2
           COMPUTE RIPPLE-X = (FBM-OUT - 0.37) * 0.34
           COMPUTE NX = H-X * 5.0 + 31.0 - CLOCK * 0.25
           COMPUTE NY = H-Z * 5.0 - CLOCK * 0.60
           MOVE 2.0 TO NZ
           PERFORM FBM-2
           COMPUTE RIPPLE-Z = (FBM-OUT - 0.37) * 0.34
           COMPUTE FACING = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   0.0 - DIR-Y - RIPPLE-X * DIR-X - RIPPLE-Z * DIR-Z))
           COMPUTE FRESNEL = 0.02 + 0.98 * (1.0 - FACING) ** 5
      *    Light bends on the way in, so the bed looks nearer.
           COMPUTE BEND = 1.0 / FUNCTION SQRT(1.0 - 0.565
                          * (1.0 - DIR-Y ** 2))
           COMPUTE DEEP = WATER-Y - BED-Y
           COMPUTE W-X = H-X + DEEP * (DIR-X * 0.752 * BEND
                         - RIPPLE-X * 0.5)
           COMPUTE W-Z = H-Z + DEEP * (DIR-Z * 0.752 * BEND
                         - RIPPLE-Z * 0.5)
           MOVE W-X TO P-X
           MOVE W-Z TO P-Z
           PERFORM PACE-IT-OUT
           COMPUTE TU = W-X / 0.50
           COMPUTE TV = W-Z / 0.50
           PERFORM LAY-A-TILE
           MOVE 1.0 TO SHADE
           IF BANK > 0
               MOVE 0.10 TO TONE-R
               MOVE 0.46 TO TONE-G
               MOVE 0.46 TO TONE-B
               COMPUTE SHADE = FUNCTION MAX(0.35, 1.0 - BANK * 2.6)
           END-IF
      *    Ripples gather the sun into moving lines.
           COMPUTE NX = W-X * 3.4 + CLOCK * 0.22
           COMPUTE NY = W-Z * 3.4 - CLOCK * 0.30
           MOVE 3.0 TO NZ
           PERFORM FBM-2
           COMPUTE CAUSTIC = 1.0 - FUNCTION ABS(FBM-OUT - 0.37) * 7.0
           COMPUTE CAUSTIC = FUNCTION MAX(0.0, CAUSTIC) ** 4
           COMPUTE LIT = SHADE * (0.30 + SHADOW * (0.62
                         + 1.25 * CAUSTIC))
           COMPUTE OUT-R = TONE-R * LIT * 0.40 + 0.003
           COMPUTE OUT-G = TONE-G * LIT * 0.80 + 0.030 * SHADE
           COMPUTE OUT-B = TONE-B * LIT * 0.80 + 0.040 * SHADE
           COMPUTE OUT-R = OUT-R + (0.60 - OUT-R) * FRESNEL
           COMPUTE OUT-G = OUT-G + (0.76 - OUT-G) * FRESNEL
           COMPUTE OUT-B = OUT-B + (0.94 - OUT-B) * FRESNEL
      *    The sun itself, broken up on the surface.
           COMPUTE N-X = 0.0 - RIPPLE-X * 2.6
           COMPUTE N-Z = 0.0 - RIPPLE-Z * 2.6
           COMPUTE N-Y = 1.0 / FUNCTION SQRT(1.0 + N-X ** 2 + N-Z ** 2)
           COMPUTE N-X = N-X * N-Y
           COMPUTE N-Z = N-Z * N-Y
           MOVE 420.0 TO GLOSS
           PERFORM ADD-A-HIGHLIGHT.

       COPY OPTICS.
