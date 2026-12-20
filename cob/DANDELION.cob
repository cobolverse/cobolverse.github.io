       IDENTIFICATION DIVISION.
       PROGRAM-ID. DANDELION.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A dandelion clock. Children blow on it to find out the time.
      *
      * This one has been recorded. SCROLL is where we are in the
      * recording, not how fast it goes, so run it backwards and every
      * seed comes home to exactly where it left.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 SEEDS                VALUE 120.
       78 SEEDS-PER-STEP       VALUE 4.
       78 STEPS-RECORDED       VALUE 30.
       78 STALK                VALUE 0.46.
       78 TUFT                 VALUE 0.265.
       78 HAIRS                VALUE 22.0.
      * The golden angle, as a turn: cosine and sine.
       78 GOLDEN-C             VALUE -0.737369.
       78 GOLDEN-S             VALUE 0.675490.
      * Where the sun is going down.
       78 SUN-X                VALUE 0.1500.
       78 SUN-Y                VALUE 0.0900.
       78 SUN-Z                VALUE 0.9846.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 ONE-SEED.
          05 SEED-NO           PIC S9(9) COMP-5.
          05 SHUFFLED          COMP-1.
          05 LEAVES-AT         COMP-1.
          05 AGE               COMP-1.
          05 TURN-C            COMP-1.
          05 TURN-S            COMP-1.
          05 OUT-X             COMP-1.
          05 OUT-Y             COMP-1.
          05 OUT-Z             COMP-1.
          05 AX-X              COMP-1.
          05 AX-Y              COMP-1.
          05 AX-Z              COMP-1.
          05 MID-X             COMP-1.
          05 MID-Y             COMP-1.
          05 MID-Z             COMP-1.
          05 LOOSE             COMP-1.
          05 SWAY              COMP-1.
       01 LINE-WORK.
          05 A-X               COMP-1.
          05 A-Y               COMP-1.
          05 A-Z               COMP-1.
          05 S-X               COMP-1.
          05 S-Y               COMP-1.
          05 S-Z               COMP-1.
          05 W-X               COMP-1.
          05 W-Y               COMP-1.
          05 W-Z               COMP-1.
          05 DOT-B             COMP-1.
          05 DOT-C             COMP-1.
          05 DOT-D             COMP-1.
          05 DOT-E             COMP-1.
          05 PART-WAY          COMP-1.
          05 NEAREST           COMP-1.
          05 THICK             COMP-1.
          05 FINE              COMP-1.
          05 COVER             COMP-1.
       01 TUFT-WORK.
          05 R-AT              COMP-1.
          05 E1-X              COMP-1.
          05 E1-Z              COMP-1.
          05 E2-X              COMP-1.
          05 E2-Y              COMP-1.
          05 E2-Z              COMP-1.
          05 AT-X              COMP-1.
          05 AT-Y              COMP-1.
          05 ANGLE             COMP-1.
          05 HAIR              COMP-1.
       01 LIGHTING.
          05 GLOW              COMP-1.
          05 SUNWARD           COMP-1.
          05 BLEND             COMP-1.
          05 BACK-LIT          COMP-1.
          05 BOKEH-NO          PIC S9(9) COMP-5.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE EYE-X = POINTER-X * 0.35
           COMPUTE EYE-Y = 0.10 + POINTER-Y * 0.25
           MOVE -4.6 TO EYE-Z
           MOVE 0 TO AIM-X AIM-Z
           MOVE 0.14 TO AIM-Y
           MOVE 2.15 TO ZOOM
           PERFORM AIM-CAMERA
           PERFORM PAINT-THE-EVENING
           COMPUTE SWAY = 0.035 * FUNCTION SIN(CLOCK * 0.8)
           COMPUTE FINE = 2.0 / (LENS-SPAN * ZOOM)
           PERFORM DRAW-THE-STEM
           MOVE 1.0 TO TURN-C
           MOVE 0.0 TO TURN-S
           PERFORM VARYING SEED-NO FROM 0 BY 1 UNTIL SEED-NO >= SEEDS
               PERFORM PLACE-A-SEED
               PERFORM DRAW-A-SEED
           END-PERFORM
           GOBACK.

      *----------------------------------------------------------------
      * The evening, well out of focus
      *----------------------------------------------------------------
       PAINT-THE-EVENING.
           COMPUTE SUNWARD = FUNCTION MAX(0.0,
                   DIR-X * SUN-X + DIR-Y * SUN-Y + DIR-Z * SUN-Z)
           COMPUTE BLEND = FUNCTION EXP(FUNCTION MAX(0.0,
                           DIR-Y + 0.08) * -5.0)
           COMPUTE OUT-R = 0.030 + 0.34 * BLEND
           COMPUTE OUT-G = 0.034 + 0.110 * BLEND
           COMPUTE OUT-B = 0.115 + 0.060 * BLEND
           COMPUTE GLOW = 0.30 * SUNWARD ** 26 + 0.55 * SUNWARD ** 260
           COMPUTE OUT-R = OUT-R + GLOW * 1.00
           COMPUTE OUT-G = OUT-G + GLOW * 0.50
           COMPUTE OUT-B = OUT-B + GLOW * 0.20
      *    The far side of the meadow.
           COMPUTE NX = DIR-X * 5.0 + 9.0
           MOVE 0.5 TO NY
           MOVE 2.0 TO NZ
           PERFORM NOISE-2
           COMPUTE SX = 0.0 - DIR-Y - 0.015 - 0.045 * NOISE-OUT
           MOVE 0.0 TO EDGE-LO
           MOVE 0.16 TO EDGE-HI
           PERFORM SMOOTH-STEP
           COMPUTE NX = DIR-X * 34.0 + DIR-Y * 6.0 + 40.0
           COMPUTE NY = DIR-Y * 9.0 + 20.0
           MOVE 5.0 TO NZ
           MOVE 3 TO OCTAVES
           PERFORM FBM-2
           COMPUTE HD = FBM-OUT * FBM-OUT * (0.35 + 1.9 * SUNWARD ** 8)
           COMPUTE OUT-R = OUT-R + SMOOTH-OUT
                           * (0.012 + 0.22 * HD - OUT-R)
           COMPUTE OUT-G = OUT-G + SMOOTH-OUT
                           * (0.022 + 0.21 * HD - OUT-G)
           COMPUTE OUT-B = OUT-B + SMOOTH-OUT
                           * (0.020 + 0.035 * HD - OUT-B)
      *    Dew, each drop of it a disc of light.
           PERFORM VARYING BOKEH-NO FROM 1 BY 1 UNTIL BOKEH-NO > 14
               COMPUTE HX = BOKEH-NO
               MOVE 3.0 TO HY
               MOVE 1.0 TO HZ
               PERFORM HASH-3
               PERFORM HASH-AGAIN
               COMPUTE A-X = (HX - 0.5) * 1.3
               COMPUTE A-Y = -0.03 - HY * 0.26
               COMPUTE THICK = 0.016 + 0.034 * HZ
               COMPUTE HD = FUNCTION SQRT((DIR-X - A-X) ** 2
                            + (DIR-Y - A-Y) ** 2)
               COMPUTE COVER = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                               (THICK - HD) * 160.0))
               COMPUTE COVER = COVER * (0.55 + 0.45 * HD / THICK)
                       * (0.030 + 0.16 * HASH-OUT * SUNWARD ** 6)
               COMPUTE OUT-R = OUT-R + COVER * 1.00
               COMPUTE OUT-G = OUT-G + COVER * 0.72
               COMPUTE OUT-B = OUT-B + COVER * 0.26
           END-PERFORM.

      *----------------------------------------------------------------
      * Lines in space. No marching here: for each stalk there is one
      * nearest point to the ray, and school geometry finds it.
      *----------------------------------------------------------------
      * From A along S. Gives NEAREST, RAY-T and how much it COVERs.
       MEET-A-LINE.
           COMPUTE W-X = A-X - EYE-X
           COMPUTE W-Y = A-Y - EYE-Y
           COMPUTE W-Z = A-Z - EYE-Z
           COMPUTE DOT-B = DIR-X * S-X + DIR-Y * S-Y + DIR-Z * S-Z
           COMPUTE DOT-C = S-X ** 2 + S-Y ** 2 + S-Z ** 2
           COMPUTE DOT-D = DIR-X * W-X + DIR-Y * W-Y + DIR-Z * W-Z
           COMPUTE DOT-E = S-X * W-X + S-Y * W-Y + S-Z * W-Z
           COMPUTE PART-WAY = (DOT-B * DOT-D - DOT-E)
                   / FUNCTION MAX(0.00001, DOT-C - DOT-B ** 2)
           COMPUTE PART-WAY = FUNCTION MAX(0.0,
                              FUNCTION MIN(1.0, PART-WAY))
           COMPUTE RAY-T = DOT-D + DOT-B * PART-WAY
           COMPUTE HX = W-X + S-X * PART-WAY - DIR-X * RAY-T
           COMPUTE HY = W-Y + S-Y * PART-WAY - DIR-Y * RAY-T
           COMPUTE HZ = W-Z + S-Z * PART-WAY - DIR-Z * RAY-T
           COMPUTE NEAREST = FUNCTION SQRT(HX ** 2 + HY ** 2
                                           + HZ ** 2)
      *    Thinner than a pixel means fainter, not gone.
           COMPUTE HD = FUNCTION MAX(THICK, RAY-T * FINE * 0.7)
           COMPUTE COVER = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   (HD - NEAREST) / (RAY-T * FINE) + 0.5))
                   * THICK / HD.

       DRAW-THE-STEM.
           COMPUTE A-X = SWAY
           MOVE 0 TO A-Y A-Z
           COMPUTE S-X = 0.30 - SWAY
           MOVE -3.0 TO S-Y
           MOVE 0.2 TO S-Z
           MOVE 0.030 TO THICK
           PERFORM MEET-A-LINE
           COMPUTE BLEND = NEAREST / THICK
           COMPUTE BACK-LIT = 0.25 + 1.5 * BLEND ** 4
           COMPUTE OUT-R = OUT-R + COVER * (0.090 * BACK-LIT - OUT-R)
           COMPUTE OUT-G = OUT-G + COVER * (0.085 * BACK-LIT - OUT-G)
           COMPUTE OUT-B = OUT-B + COVER * (0.022 * BACK-LIT - OUT-B)
      *    The button the seeds sit on.
           COMPUTE S-Y = 0.0001
           MOVE 0 TO S-X S-Z
           MOVE 0.105 TO THICK
           PERFORM MEET-A-LINE
           COMPUTE BLEND = NEAREST / THICK
           COMPUTE BACK-LIT = 0.35 + 1.6 * BLEND ** 3
           COMPUTE OUT-R = OUT-R + COVER * (0.130 * BACK-LIT - OUT-R)
           COMPUTE OUT-G = OUT-G + COVER * (0.085 * BACK-LIT - OUT-G)
           COMPUTE OUT-B = OUT-B + COVER * (0.030 * BACK-LIT - OUT-B).

      *----------------------------------------------------------------
      * Where is this seed at this step of the recording?
      *----------------------------------------------------------------
       PLACE-A-SEED.
      *    Spread evenly over a ball by turning the golden angle.
           COMPUTE OUT-Y = 1.0 - (2.0 * SEED-NO + 1.0) / SEEDS
           COMPUTE LEN = FUNCTION SQRT(1.0 - OUT-Y * OUT-Y)
           COMPUTE OUT-X = LEN * TURN-C
           COMPUTE OUT-Z = LEN * TURN-S
           COMPUTE HX = TURN-C * GOLDEN-C - TURN-S * GOLDEN-S
           COMPUTE TURN-S = TURN-C * GOLDEN-S + TURN-S * GOLDEN-C
           MOVE HX TO TURN-C
      *    They leave in no obvious order, four to a step.
           COMPUTE SHUFFLED = SEED-NO * 37.0
           COMPUTE SHUFFLED = SHUFFLED - SEEDS
                              * FUNCTION INTEGER(SHUFFLED / SEEDS)
           COMPUTE LEAVES-AT = FUNCTION INTEGER(SHUFFLED
                               / SEEDS-PER-STEP)
           COMPUTE AGE = FUNCTION MAX(0.0,
                         SCROLL * STEPS-RECORDED - LEAVES-AT)
           COMPUTE LOOSE = FUNCTION MIN(1.0, AGE * 0.28)
           COMPUTE LOOSE = LOOSE * LOOSE * (3.0 - 2.0 * LOOSE)
      *    In the air, the tuft is a parachute and hangs upright.
           COMPUTE HD = SHUFFLED * 0.618034
           COMPUTE HD = HD - FUNCTION INTEGER(HD) - 0.5
           COMPUTE AX-X = OUT-X + LOOSE * (-0.35 + HD * 0.5 - OUT-X)
           COMPUTE AX-Y = OUT-Y + LOOSE * (1.0 - OUT-Y)
           COMPUTE AX-Z = OUT-Z + LOOSE * (HD * 0.6 - OUT-Z)
           COMPUTE LEN = FUNCTION SQRT(AX-X ** 2 + AX-Y ** 2
                         + AX-Z ** 2) + 0.0001
           DIVIDE LEN INTO AX-X AX-Y AX-Z
      *    The wind takes it left and up, and each a little differently.
           COMPUTE HZ = AGE * 0.080 + AGE * AGE * 0.0042
           COMPUTE HY = FUNCTION SIN(AGE * 0.42 + SEED-NO) * LOOSE
           COMPUTE MID-X = OUT-X * 0.57 + SWAY
                           - HZ * (1.0 + HD * 0.7)
           COMPUTE MID-Y = OUT-Y * 0.57
                           + HZ * (0.40 + HD * 0.75) + HY * 0.09
                           + LOOSE * 0.02
                           * FUNCTION SIN(CLOCK * 1.1 + SEED-NO)
           COMPUTE MID-Z = OUT-Z * 0.57 - HZ * (0.10 + HD * 0.9).

       DRAW-A-SEED.
      *    Nowhere near this pixel? Then don't draw it.
           COMPUTE W-X = MID-X + AX-X * 0.3 - EYE-X
           COMPUTE W-Y = MID-Y + AX-Y * 0.3 - EYE-Y
           COMPUTE W-Z = MID-Z + AX-Z * 0.3 - EYE-Z
           COMPUTE DOT-D = DIR-X * W-X + DIR-Y * W-Y + DIR-Z * W-Z
           COMPUTE NEAREST = W-X ** 2 + W-Y ** 2 + W-Z ** 2
                             - DOT-D ** 2
           IF NEAREST > 0.62 OR DOT-D < 0.4
               EXIT PARAGRAPH
           END-IF
      *    Things in front of the sun light up at the edges.
           COMPUTE BACK-LIT = 0.30 + 0.55 * SUNWARD ** 14
           COMPUTE A-X = MID-X - AX-X * STALK
           COMPUTE A-Y = MID-Y - AX-Y * STALK
           COMPUTE A-Z = MID-Z - AX-Z * STALK
           COMPUTE S-X = AX-X * STALK * 1.9
           COMPUTE S-Y = AX-Y * STALK * 1.9
           COMPUTE S-Z = AX-Z * STALK * 1.9
           MOVE 0.0032 TO THICK
           PERFORM MEET-A-LINE
           COMPUTE GLOW = COVER * 0.42 * BACK-LIT
      *    The seed itself, at the bottom of its stalk.
           COMPUTE S-X = AX-X * 0.11
           COMPUTE S-Y = AX-Y * 0.11
           COMPUTE S-Z = AX-Z * 0.11
           MOVE 0.013 TO THICK
           PERFORM MEET-A-LINE
           COMPUTE COVER = COVER * 0.85
           COMPUTE OUT-R = OUT-R + COVER * (0.085 - OUT-R)
           COMPUTE OUT-G = OUT-G + COVER * (0.040 - OUT-G)
           COMPUTE OUT-B = OUT-B + COVER * (0.014 - OUT-B)
           PERFORM DRAW-THE-TUFT
           COMPUTE OUT-R = OUT-R + GLOW * 1.00
           COMPUTE OUT-G = OUT-G + GLOW * 0.80
           COMPUTE OUT-B = OUT-B + GLOW * 0.56.

      * A tuft is a shallow dish of hairs. Meet the ray with its plane,
      * then ask which hair is closest.
       DRAW-THE-TUFT.
           COMPUTE W-X = MID-X + AX-X * 0.46 - EYE-X
           COMPUTE W-Y = MID-Y + AX-Y * 0.46 - EYE-Y
           COMPUTE W-Z = MID-Z + AX-Z * 0.46 - EYE-Z
           COMPUTE DOT-D = DIR-X * W-X + DIR-Y * W-Y + DIR-Z * W-Z
      *    A soft glow, so a tuft seen edge on is still there.
           COMPUTE NEAREST = (W-X ** 2 + W-Y ** 2 + W-Z ** 2
                              - DOT-D ** 2) / (TUFT * TUFT)
           IF NEAREST > 1.25
               EXIT PARAGRAPH
           END-IF
           COMPUTE GLOW = GLOW + 0.010 * BACK-LIT
                   * FUNCTION MAX(0.0, 1.0 - NEAREST)
           COMPUTE DOT-B = DIR-X * AX-X + DIR-Y * AX-Y + DIR-Z * AX-Z
           IF FUNCTION ABS(DOT-B) < 0.03
               EXIT PARAGRAPH
           END-IF
           COMPUTE RAY-T = (W-X * AX-X + W-Y * AX-Y + W-Z * AX-Z)
                           / DOT-B
           COMPUTE HX = DIR-X * RAY-T - W-X
           COMPUTE HY = DIR-Y * RAY-T - W-Y
           COMPUTE HZ = DIR-Z * RAY-T - W-Z
           COMPUTE R-AT = FUNCTION SQRT(HX ** 2 + HY ** 2 + HZ ** 2)
           IF R-AT > TUFT
               EXIT PARAGRAPH
           END-IF
      *    Two directions in the plane of the tuft.
           COMPUTE LEN = FUNCTION SQRT(AX-X ** 2 + AX-Z ** 2)
                         + 0.0001
           COMPUTE E1-X = AX-Z / LEN
           COMPUTE E1-Z = - AX-X / LEN
           COMPUTE E2-X = AX-Y * E1-Z
           COMPUTE E2-Y = AX-Z * E1-X - AX-X * E1-Z
           COMPUTE E2-Z = - AX-Y * E1-X
           COMPUTE AT-X = HX * E1-X + HZ * E1-Z
           COMPUTE AT-Y = HX * E2-X + HY * E2-Y + HZ * E2-Z
           PERFORM TWO-ARGUMENT-ATAN
           COMPUTE HAIR = ANGLE * HAIRS / 6.2831853 + SHUFFLED * 0.37
           COMPUTE HAIR = FUNCTION ABS(HAIR - FUNCTION INTEGER(HAIR)
                          - 0.5) * 6.2831853 * R-AT / HAIRS
           COMPUTE HD = FUNCTION MAX(0.0022, RAY-T * FINE * 0.7)
           COMPUTE COVER = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   (HD - HAIR) / (RAY-T * FINE) + 0.5))
                   * 0.0022 / HD
      *    Hairs fade towards the tips, and the tips catch the light.
           COMPUTE R-AT = R-AT / TUFT
           COMPUTE COVER = COVER * (1.0 - 0.55 * R-AT)
                   * FUNCTION MIN(1.0, (1.0 - R-AT) * 9.0)
           COMPUTE GLOW = GLOW + BACK-LIT * (COVER * 0.70
                   + 0.010 * (1.0 - R-AT * R-AT))
           IF R-AT > 0.90
               COMPUTE GLOW = GLOW + BACK-LIT * 0.03
           END-IF.

      * ANGLE is the direction of (AT-X, AT-Y), from -pi to pi.
       TWO-ARGUMENT-ATAN.
           COMPUTE A-X = FUNCTION ABS(AT-X)
           COMPUTE A-Y = FUNCTION ABS(AT-Y)
           COMPUTE HD = FUNCTION MIN(A-X, A-Y)
                        / FUNCTION MAX(A-X, A-Y, 0.0000001)
           COMPUTE A-Z = HD * HD
           COMPUTE ANGLE = ((-0.0464964749 * A-Z + 0.15931422) * A-Z
                            - 0.327622764) * A-Z * HD + HD
           IF A-Y > A-X
               COMPUTE ANGLE = 1.5707963 - ANGLE
           END-IF
           IF AT-X < 0
               COMPUTE ANGLE = 3.1415927 - ANGLE
           END-IF
           IF AT-Y < 0
               COMPUTE ANGLE = 0.0 - ANGLE
           END-IF.

       COPY OPTICS.
