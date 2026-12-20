       IDENTIFICATION DIVISION.
       PROGRAM-ID. SERPENT.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * Ouroboros: the snake that eats its own tail, in gold, on
      * polished malachite.
      *
      * A compiler that compiles itself has to come out the same as it
      * went in. So the scales crawl towards the mouth for ever and
      * the ring never gets any shorter.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 RING-R               VALUE 3.0.
       78 SLAB-Y               VALUE -0.46.
       78 SCALE-ROWS           VALUE 96.0.
       78 SCALE-COLS           VALUE 12.0.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 SNAKE.
          05 RADIAL            COMP-1.
          05 ALONG             COMP-1.
          05 AROUND            COMP-1.
          05 ARM-X             COMP-1.
          05 ARM-Y             COMP-1.
          05 ARM               COMP-1.
          05 GIRTH             COMP-1.
          05 NECK              COMP-1.
          05 BODY-D            COMP-1.
          05 HEAD-D            COMP-1.
          05 EYE-D             COMP-1.
          05 SCALE-H           COMP-1.
          05 FINE              COMP-1.
       01 ARC-TANGENT.
          05 AT-Y              COMP-1.
          05 AT-X              COMP-1.
          05 ANGLE             COMP-1.
       01 SCALE-WORK.
          05 SU                COMP-1.
          05 SV                COMP-1.
          05 CELL-U            COMP-1.
          05 CELL-V            COMP-1.
          05 LAP               COMP-1.
          05 LAP-NO            PIC S9(9) COMP-5.
       01 HEAD-WORK.
          05 LX                COMP-1.
          05 LY                COMP-1.
          05 LZ                COMP-1.
          05 JAW               COMP-1.
          05 BLEND             COMP-1.
          05 OTHER-D           COMP-1.
          05 SOFTNESS          COMP-1.
       01 STUDIO.
          05 ENV-R             COMP-1.
          05 ENV-G             COMP-1.
          05 ENV-B             COMP-1.
          05 LAMP              COMP-1.
          05 LAMP-U            COMP-1.
          05 LAMP-V            COMP-1.
       01 STONE.
          05 BAND              COMP-1.
          05 STONE-R           COMP-1.
          05 STONE-G           COMP-1.
          05 STONE-B           COMP-1.
       01 LIGHTING.
          05 SHADE             COMP-1.
          05 SHADOW            COMP-1.
          05 WEIGHT            COMP-1.
          05 SHEEN             COMP-1.
          05 LIT               COMP-1.
          05 GOLD-R            COMP-1.
          05 GOLD-G            COMP-1.
          05 GOLD-B            COMP-1.
          05 KEPT-X            COMP-1.
          05 KEPT-Y            COMP-1.
          05 KEPT-Z            COMP-1.
          05 BOUNCE-NO         PIC S9(9) COMP-5.
          05 HIT-KIND          PIC S9(9) COMP-5.
             88 HIT-SNAKE      VALUE 1.
             88 HIT-SLAB       VALUE 2.
             88 HIT-EYE        VALUE 3.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           PERFORM CIRCLE-THE-SNAKE
           PERFORM AIM-CAMERA
           MOVE 1.0 TO WEIGHT
      *    Once for the eye and once for the polish on the stone.
           PERFORM VARYING BOUNCE-NO FROM 1 BY 1 UNTIL BOUNCE-NO > 2
               PERFORM FOLLOW-THE-RAY
               EVALUATE TRUE
                   WHEN HIT-SLAB
                       PERFORM PAINT-THE-STONE
                   WHEN HIT-EYE
                       PERFORM PAINT-THE-EYE
                   WHEN OTHER
                       PERFORM PAINT-THE-GOLD
               END-EVALUATE
               IF NOT HIT-SLAB
                   EXIT PERFORM
               END-IF
               COMPUTE FACING = FUNCTION MAX(0.0, - DIR-Y)
               COMPUTE WEIGHT = WEIGHT * (0.045 + 0.95
                                * (1.0 - FACING) ** 5)
               MOVE HIT-POINT TO EYE
               COMPUTE DIR-Y = - DIR-Y
           END-PERFORM
           GOBACK.

      * Start close enough to count scales, finish high enough to see
      * the whole ring.
       CIRCLE-THE-SNAKE.
           COMPUTE FX = SCROLL * SCROLL * (3.0 - 2.0 * SCROLL)
           COMPUTE ANGLE = 0.62 - FX * 0.75 + CLOCK * 0.012
                           + POINTER-X * 0.10
           COMPUTE LEN = 4.9 + FX * 2.5
           COMPUTE EYE-X = LEN * FUNCTION COS(ANGLE)
           COMPUTE EYE-Z = LEN * FUNCTION SIN(ANGLE)
           COMPUTE EYE-Y = 1.50 + FX * 5.6 + POINTER-Y * 0.3
           COMPUTE AIM-X = 2.35 - FX * 2.45
           COMPUTE AIM-Y = 0.0 - FX * 0.4
           COMPUTE AIM-Z = 0.35 - FX * 0.35
           COMPUTE ZOOM = 1.75 + FX * 0.35.

      *----------------------------------------------------------------
      * The snake
      *----------------------------------------------------------------
      * ANGLE is the direction of (AT-X, AT-Y), from -pi to pi. COBOL
      * has no two-argument arctangent, so here is one.
       TWO-ARGUMENT-ATAN.
           COMPUTE HX = FUNCTION ABS(AT-X)
           COMPUTE HY = FUNCTION ABS(AT-Y)
           COMPUTE HD = FUNCTION MIN(HX, HY)
                        / FUNCTION MAX(HX, HY, 0.0000001)
           COMPUTE HZ = HD * HD
           COMPUTE ANGLE = ((-0.0464964749 * HZ + 0.15931422) * HZ
                            - 0.327622764) * HZ * HD + HD
           IF HY > HX
               COMPUTE ANGLE = 1.5707963 - ANGLE
           END-IF
           IF AT-X < 0
               COMPUTE ANGLE = 3.1415927 - ANGLE
           END-IF
           IF AT-Y < 0
               COMPUTE ANGLE = 0.0 - ANGLE
           END-IF.

      * Distance from P to the gold. FINE is 0 for a smooth snake, 1
      * for one with scales.
       MEASURE.
           MOVE P-Z TO AT-Y
           MOVE P-X TO AT-X
           PERFORM TWO-ARGUMENT-ATAN
      *    ALONG runs from 0 at the tip of the tail to 1 at the neck.
           COMPUTE ALONG = ANGLE / 6.2831853
           COMPUTE ALONG = ALONG - FUNCTION INTEGER(ALONG)
           COMPUTE RADIAL = FUNCTION SQRT(P-X ** 2 + P-Z ** 2)
           COMPUTE ARM-X = RADIAL - RING-R
                   - 0.08 * FUNCTION SIN(ALONG * 18.849556)
                   * FUNCTION MIN(1.0, 9.0 * ALONG * (1.0 - ALONG))
           MOVE P-Y TO ARM-Y
           COMPUTE GIRTH = FUNCTION SQRT(ALONG) * 0.66
                           - 0.24 * ALONG ** 3 + 0.035
           COMPUTE GIRTH = FUNCTION MIN(GIRTH, 0.46)
      *    It narrows to a neck, and the neck lifts.
           COMPUTE NECK = FUNCTION MAX(0.0, (ALONG - 0.84) / 0.16)
           COMPUTE NECK = NECK * NECK * (3.0 - 2.0 * NECK)
           COMPUTE GIRTH = GIRTH - 0.13 * NECK
      *    The belly rests on the stone however thin the snake is.
           COMPUTE ARM-Y = ARM-Y - SLAB-Y - GIRTH * 0.96 - NECK * 0.12
           COMPUTE ARM = FUNCTION SQRT(ARM-X ** 2 + ARM-Y ** 2)
           COMPUTE BODY-D = ARM - GIRTH
           MOVE 0 TO SCALE-H
           IF FINE > 0.5 AND BODY-D < 0.12
               PERFORM RAISE-THE-SCALES
               COMPUTE BODY-D = BODY-D - SCALE-H * GIRTH * 0.16
                       * (1.0 - NECK * 0.75)
           END-IF
           COMPUTE BODY-D = BODY-D * 0.72
           MOVE BODY-D TO DIST
           MOVE 9.0 TO HEAD-D EYE-D
           COMPUTE LZ = P-Z
           COMPUTE LX = P-X - RING-R
           IF LX * LX + LZ * LZ < 4.4 AND P-X > 0
               PERFORM MEASURE-HEAD
               MOVE HEAD-D TO OTHER-D
               COMPUTE SOFTNESS = FUNCTION MIN(0.16,
                                  0.01 + (1.0 - ALONG) * 5.0)
               IF ALONG > 0.5
                   PERFORM BLEND-IN
               ELSE
                   COMPUTE DIST = FUNCTION MIN(DIST, HEAD-D)
               END-IF
               COMPUTE DIST = FUNCTION MIN(DIST, EYE-D)
           END-IF.

      * Two staggered layers of shields, each tipped up at the edge
      * that overlaps the next.
       RAISE-THE-SCALES.
           MOVE ARM-Y TO AT-Y
           MOVE ARM-X TO AT-X
           PERFORM TWO-ARGUMENT-ATAN
           COMPUTE AROUND = ANGLE / 6.2831853 * SCALE-COLS
           COMPUTE SU = ALONG * SCALE-ROWS - CLOCK * 0.35
           PERFORM VARYING LAP-NO FROM 0 BY 1 UNTIL LAP-NO > 1
               COMPUTE CELL-U = SU * 0.5 + LAP-NO * 0.5
               COMPUTE CELL-V = AROUND + LAP-NO * 0.5
               COMPUTE CELL-U = CELL-U - FUNCTION INTEGER(CELL-U) - 0.5
               COMPUTE CELL-V = CELL-V - FUNCTION INTEGER(CELL-V) - 0.5
               COMPUTE LAP = 1.0 - 4.2 * CELL-V ** 2
                       - 2.4 * (CELL-U + 0.10) ** 2
               COMPUTE LAP = FUNCTION MAX(0.0, LAP)
               COMPUTE LAP = FUNCTION SQRT(LAP) * (0.62 - CELL-U * 0.9)
               COMPUTE SCALE-H = FUNCTION MAX(SCALE-H, LAP)
           END-PERFORM.

      * Smooth minimum of DIST and OTHER-D.
       BLEND-IN.
           COMPUTE BLEND = FUNCTION MAX(0.0, SOFTNESS
                           - FUNCTION ABS(DIST - OTHER-D)) / SOFTNESS
           COMPUTE DIST = FUNCTION MIN(DIST, OTHER-D)
                          - BLEND * BLEND * SOFTNESS * 0.25.

      * An adder's head: a flat wedge, a heavy brow, and an open mouth
      * with the tail going in.
       MEASURE-HEAD.
           MOVE DIST TO HD
           COMPUTE LY = P-Y - SLAB-Y - 0.44
           COMPUTE HX = LX / 0.46
           COMPUTE HY = LY / 0.36
           COMPUTE HZ = (LZ + 0.10) / 0.80
           COMPUTE DIST = (FUNCTION SQRT(HX ** 2 + HY ** 2 + HZ ** 2)
                           - 1.0) * 0.36
      *    Upper jaw.
           COMPUTE HX = LX / 0.33
           COMPUTE HY = (LY - 0.11 + LZ * 0.06) / 0.17
           COMPUTE HZ = (LZ - 0.62) / 0.66
           COMPUTE OTHER-D = (FUNCTION SQRT(HX ** 2 + HY ** 2
                           + HZ ** 2) - 1.0) * 0.17
           MOVE 0.22 TO SOFTNESS
           PERFORM BLEND-IN
      *    Lower jaw.
           COMPUTE HX = LX / 0.29
           COMPUTE HY = (LY + 0.27 + LZ * 0.05) / 0.11
           COMPUTE HZ = (LZ - 0.50) / 0.60
           COMPUTE OTHER-D = (FUNCTION SQRT(HX ** 2 + HY ** 2
                           + HZ ** 2) - 1.0) * 0.11
           MOVE 0.12 TO SOFTNESS
           PERFORM BLEND-IN
      *    Brow ridges.
           COMPUTE HX = FUNCTION ABS(LX) - 0.27
           COMPUTE HY = LY - 0.25
           COMPUTE HZ = (LZ - 0.18) * 0.42
           COMPUTE OTHER-D = FUNCTION SQRT(HX ** 2 + HY ** 2
                             + HZ ** 2) - 0.085
           MOVE 0.10 TO SOFTNESS
           PERFORM BLEND-IN
      *    The eye sits under the brow.
           COMPUTE HX = FUNCTION ABS(LX) - 0.325
           COMPUTE HY = LY - 0.165
           COMPUTE HZ = LZ - 0.29
           COMPUTE EYE-D = FUNCTION SQRT(HX ** 2 + HY ** 2 + HZ ** 2)
                           - 0.098
      *    Small scales all over it, smaller towards the nose.
           IF FINE > 0.5 AND DIST < 0.05
               COMPUTE JAW = FUNCTION COS(LX * 33.0)
                           * FUNCTION COS(LZ * 25.0 + LY * 30.0)
               COMPUTE DIST = DIST - 0.011 * FUNCTION SQRT(
                       FUNCTION ABS(JAW)) * FUNCTION MAX(0.0,
                       FUNCTION MIN(1.0, 1.15 - LZ * 1.2))
           END-IF
           COMPUTE HEAD-D = DIST * 0.85
           MOVE BODY-D TO DIST.

      *----------------------------------------------------------------
      * Following the light
      *----------------------------------------------------------------
       FOLLOW-THE-RAY.
           MOVE 1 TO FINE
           MOVE 30.0 TO RAY-END
           IF DIR-Y < -0.001
               COMPUTE RAY-END = (SLAB-Y - EYE-Y) / DIR-Y
           END-IF
           SET HIT-SLAB TO TRUE
      *    Nothing golden is higher than 0.6, so start there.
           MOVE 0.02 TO RAY-T
           IF EYE-Y > 0.62 AND DIR-Y < -0.001
               COMPUTE RAY-T = (0.62 - EYE-Y) / DIR-Y
           END-IF
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 90
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM MEASURE
               IF DIST < 0.0011 * RAY-T
                   SET HIT-SNAKE TO TRUE
                   IF EYE-D < 0.004 * RAY-T
                       SET HIT-EYE TO TRUE
                   END-IF
                   EXIT PERFORM
               END-IF
               ADD DIST TO RAY-T
               IF RAY-T > RAY-END OR P-Y > 0.9 AND DIR-Y > 0
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF HIT-SLAB
               MOVE RAY-END TO RAY-T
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
               COMPUTE P-X = H-X + KEPT-X * 0.0025
               COMPUTE P-Y = H-Y + KEPT-Y * 0.0025
               COMPUTE P-Z = H-Z + KEPT-Z * 0.0025
               PERFORM MEASURE
               COMPUTE N-X = N-X + KEPT-X * DIST
               COMPUTE N-Y = N-Y + KEPT-Y * DIST
               COMPUTE N-Z = N-Z + KEPT-Z * DIST
           END-PERFORM
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + N-Y ** 2 + N-Z ** 2)
                         + 0.000001
           DIVIDE LEN INTO N-X N-Y N-Z.

      * Walk towards the lamp. A near miss is a soft shadow.
       FIND-SHADOW.
           MOVE 0 TO FINE
           MOVE 1.0 TO SHADOW
           MOVE 0.05 TO RAY-T
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 26
               COMPUTE P-X = H-X + N-X * 0.02 + 0.46 * RAY-T
               COMPUTE P-Y = H-Y + N-Y * 0.02 + 0.62 * RAY-T
               COMPUTE P-Z = H-Z + N-Z * 0.02 - 0.63 * RAY-T
               PERFORM MEASURE
               COMPUTE SHADOW = FUNCTION MIN(SHADOW,
                                0.5 + 9.0 * DIST / RAY-T)
               COMPUTE RAY-T = RAY-T + FUNCTION MAX(0.03,
                               FUNCTION MIN(0.30, DIST))
               IF SHADOW < 0.02 OR P-Y > 0.7
                   EXIT PERFORM
               END-IF
           END-PERFORM
           COMPUTE SHADOW = FUNCTION MAX(0.0, SHADOW)
           COMPUTE SHADOW = SHADOW * SHADOW * (3.0 - 2.0 * SHADOW).

      *----------------------------------------------------------------
      * Materials
      *----------------------------------------------------------------
      * A dark green room with one big window and one warm lamp.
       LOOK-AT-THE-STUDIO.
           COMPUTE BAND = 0.5 + 0.5 * DIR-Y
           COMPUTE ENV-R = 0.010 + 0.050 * BAND
           COMPUTE ENV-G = 0.034 + 0.075 * BAND
           COMPUTE ENV-B = 0.028 + 0.066 * BAND
           IF DIR-Y > 0.08
               COMPUTE LAMP-U = DIR-X / DIR-Y
               COMPUTE LAMP-V = DIR-Z / DIR-Y
               COMPUTE LAMP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (1.0 - FUNCTION ABS(LAMP-U - 0.7)) * 3.0))
                     * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.75 - FUNCTION ABS(LAMP-V + 1.0)) * 3.0))
      *        Glazing bars, so the highlights read as a window.
               IF FUNCTION ABS(LAMP-U - 0.7) < 0.05
                  OR FUNCTION ABS(LAMP-V + 1.0) < 0.05
                   COMPUTE LAMP = LAMP * 0.15
               END-IF
               COMPUTE ENV-R = ENV-R + LAMP * 3.6
               COMPUTE ENV-G = ENV-G + LAMP * 3.5
               COMPUTE ENV-B = ENV-B + LAMP * 3.2
               COMPUTE LAMP = FUNCTION MAX(0.0, 1.0
                       - 0.5 * (LAMP-U + 2.0) ** 2
                       - 0.35 * (LAMP-V - 0.6) ** 2)
               COMPUTE ENV-R = ENV-R + LAMP * 2.6
               COMPUTE ENV-G = ENV-G + LAMP * 1.5
               COMPUTE ENV-B = ENV-B + LAMP * 0.6
           END-IF.

       PAINT-THE-GOLD.
           PERFORM FIND-NORMAL
           MOVE SCALE-H TO LAP
           MOVE DIR-X TO KEPT-X
           MOVE DIR-Y TO KEPT-Y
           MOVE DIR-Z TO KEPT-Z
           PERFORM FIND-SHADOW
           COMPUTE FACING = FUNCTION MAX(0.0,
                   0.0 - KEPT-X * N-X - KEPT-Y * N-Y - KEPT-Z * N-Z)
           COMPUTE DIR-X = KEPT-X + 2.0 * FACING * N-X
           COMPUTE DIR-Y = KEPT-Y + 2.0 * FACING * N-Y
           COMPUTE DIR-Z = KEPT-Z + 2.0 * FACING * N-Z
           PERFORM LOOK-AT-THE-STUDIO
      *    Gold's own colour, paler at a glancing angle.
           COMPUTE SHEEN = (1.0 - FACING) ** 5
           COMPUTE GOLD-R = 1.00
           COMPUTE GOLD-G = 0.66 + 0.30 * SHEEN
           COMPUTE GOLD-B = 0.22 + 0.60 * SHEEN
      *    Dark down in the seams, and near the stone.
           COMPUTE SHADE = FUNCTION MIN(1.0, 0.16 + 1.5 * LAP)
                         * FUNCTION MIN(1.0, 0.25
                           + (H-Y - SLAB-Y) * 2.4)
           IF HEAD-D < 0.03
               COMPUTE SHADE = FUNCTION MIN(1.0, 0.25
                           + (H-Y - SLAB-Y) * 1.6)
           END-IF
           COMPUTE LIT = FUNCTION MAX(0.0,
                   N-X * 0.46 + N-Y * 0.62 - N-Z * 0.63) * SHADOW
           COMPUTE ENV-R = (ENV-R * (0.35 + 0.65 * SHADOW)
                           + LIT * 0.55) * SHADE
           COMPUTE ENV-G = (ENV-G * (0.35 + 0.65 * SHADOW)
                           + LIT * 0.50) * SHADE
           COMPUTE ENV-B = (ENV-B * (0.35 + 0.65 * SHADOW)
                           + LIT * 0.42) * SHADE
           COMPUTE OUT-R = OUT-R + WEIGHT * ENV-R * GOLD-R
           COMPUTE OUT-G = OUT-G + WEIGHT * ENV-G * GOLD-G
           COMPUTE OUT-B = OUT-B + WEIGHT * ENV-B * GOLD-B
           MOVE KEPT-X TO DIR-X
           MOVE KEPT-Y TO DIR-Y
           MOVE KEPT-Z TO DIR-Z.

       PAINT-THE-EYE.
      *    A ruby with a slit in it.
           COMPUTE HX = H-Z - 0.29
           COMPUTE HY = H-Y - SLAB-Y - 0.605
           MOVE 0.75 TO LIT
           IF FUNCTION ABS(HX) < 0.016
               MOVE 0.02 TO LIT
           END-IF
           COMPUTE SHEEN = FUNCTION EXP(-900.0 * ((HX + 0.02) ** 2
                           + (HY - 0.03) ** 2))
           COMPUTE OUT-R = OUT-R + WEIGHT * (LIT * 0.90 + SHEEN * 0.9)
           COMPUTE OUT-G = OUT-G + WEIGHT * (LIT * 0.03 + SHEEN * 0.8)
           COMPUTE OUT-B = OUT-B + WEIGHT * (LIT * 0.03 + SHEEN * 0.7).

      * Malachite grows in layers, like a tree. Cut it and you get
      * rings. Here they are the contour lines of a noise.
       PAINT-THE-STONE.
           MOVE 0 TO N-X N-Z
           MOVE 1.0 TO N-Y
           MOVE DIR-X TO KEPT-X
           MOVE DIR-Y TO KEPT-Y
           MOVE DIR-Z TO KEPT-Z
           PERFORM FIND-SHADOW
           COMPUTE NX = H-X * 0.36 + 3.1
           COMPUTE NY = H-Z * 0.36 + 7.7
           MOVE 2.0 TO NZ
           MOVE 3 TO OCTAVES
           PERFORM FBM-2
           MOVE FBM-OUT TO BAND
           COMPUTE NX = H-X * 0.95 + BAND * 3.2
           COMPUTE NY = H-Z * 0.95 - BAND * 2.4
           MOVE 4.0 TO NZ
           PERFORM FBM-2
           COMPUTE BAND = BAND * 1.1 + FBM-OUT * 0.55
           COMPUTE LAMP-U = BAND * 21.0
           COMPUTE LAMP-U = LAMP-U - FUNCTION INTEGER(LAMP-U)
           COMPUTE LAMP-V = BAND * 5.0
           COMPUTE LAMP-V = LAMP-V - FUNCTION INTEGER(LAMP-V)
           COMPUTE LAMP-V = FUNCTION ABS(LAMP-V * 2.0 - 1.0)
           COMPUTE SX = FUNCTION ABS(LAMP-U * 2.0 - 1.0)
           MOVE 0.12 TO EDGE-LO
           MOVE 0.95 TO EDGE-HI
           PERFORM SMOOTH-STEP
           COMPUTE BAND = 0.20 + 0.55 * SMOOTH-OUT * LAMP-V
                          + 0.42 * LAMP-V * LAMP-V
           COMPUTE STONE-R = 0.004 + 0.060 * BAND * BAND
           COMPUTE STONE-G = 0.035 + 0.300 * BAND
           COMPUTE STONE-B = 0.030 + 0.165 * BAND
      *    Contact shadow under the belly, lamp, and falling off into
      *    the dark round the edge of the slab.
           MOVE HIT-POINT TO POINT-AT
           MOVE 0 TO FINE
           PERFORM MEASURE
           COMPUTE SHADE = FUNCTION MIN(1.0, 0.18 + DIST * 1.9)
           COMPUTE LEN = H-X ** 2 + H-Z ** 2
           COMPUTE LIT = (0.16 * SHADE + 1.10 * SHADOW)
                         * FUNCTION EXP(LEN * -0.020)
           COMPUTE OUT-R = OUT-R + WEIGHT * STONE-R * LIT
           COMPUTE OUT-G = OUT-G + WEIGHT * STONE-G * LIT
           COMPUTE OUT-B = OUT-B + WEIGHT * STONE-B * LIT
           MOVE KEPT-X TO DIR-X
           MOVE KEPT-Y TO DIR-Y
           MOVE KEPT-Z TO DIR-Z.

       COPY OPTICS.
