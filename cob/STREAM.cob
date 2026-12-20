       IDENTIFICATION DIVISION.
       PROGRAM-ID. STREAM.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A topic with three partitions, seen from the ground.
      *
      * Each curtain of the aurora is a partition, and the bright knots
      * that run along it are records, in order, always the same way.
      * In the cabin somebody has OPEN INPUT and is reading them.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 CURTAIN-STEPS        VALUE 40.
       78 CABIN-AT             VALUE 0.47.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 AURORA.
          05 ALTITUDE          COMP-1.
          05 LIFT              COMP-1.
          05 LANE              PIC S9(9) COMP-5.
          05 LANE-X            COMP-1.
          05 FOLD              COMP-1.
          05 CURTAIN           COMP-1.
          05 RAYS              COMP-1.
          05 RECORD-AT         COMP-1.
          05 GLOW-R            COMP-1.
          05 GLOW-G            COMP-1.
          05 GLOW-B            COMP-1.
          05 STRENGTH          COMP-1.
       01 LANDSCAPE.
          05 BEARING           COMP-1.
          05 HEIGHT            COMP-1.
          05 RIDGE             COMP-1.
          05 RIDGE-NO          PIC S9(9) COMP-5.
          05 SNOW              COMP-1.
          05 MIST              COMP-1.
          05 FAR-AWAY          COMP-1.
          05 SOLID             COMP-1.
          05 OUTLINE           COMP-1.
       01 CABIN.
          05 CB-X              COMP-1.
          05 CB-Y              COMP-1.
          05 WALLS             COMP-1.
          05 ROOF              COMP-1.
          05 WINDOW-LIT        COMP-1.
       01 STARS.
          05 STAR-U            COMP-1.
          05 STAR-V            COMP-1.
          05 STAR              COMP-1.
       01 LAKE.
          05 ON-LAKE           COMP-1.
          05 RIPPLE            COMP-1.
          05 KEPT-Y            COMP-1.
          05 MIRROR            COMP-1.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           MOVE 0 TO EYE-X EYE-Z
           MOVE 1.6 TO EYE-Y
           COMPUTE AIM-X = 0.06 + POINTER-X * 0.06 - SCROLL * 0.10
           COMPUTE AIM-Y = 1.6 + 0.20 + SCROLL * 0.26
                           + POINTER-Y * 0.03
           MOVE 1.0 TO AIM-Z
           MOVE 1.35 TO ZOOM
           PERFORM AIM-CAMERA
           COMPUTE HX = FUNCTION INTEGER(PIXEL-X)
           COMPUTE HY = FUNCTION INTEGER(PIXEL-Y)
           MOVE 3.0 TO HZ
           PERFORM HASH-3
           MOVE HASH-OUT TO DITHER
      *    The lake is a second sky, if you turn the ray over.
           MOVE 0 TO ON-LAKE
           MOVE DIR-Y TO KEPT-Y
           IF DIR-Y < 0.0
               PERFORM TOUCH-THE-LAKE
           END-IF
           PERFORM PAINT-THE-NIGHT
           PERFORM DRAW-THE-CURTAINS
           PERFORM RAISE-THE-RANGES
           PERFORM BUILD-THE-CABIN
           IF ON-LAKE > 0.5
               COMPUTE OUT-R = OUT-R * MIRROR + 0.0010
               COMPUTE OUT-G = OUT-G * MIRROR + 0.0030
               COMPUTE OUT-B = OUT-B * MIRROR + 0.0055
           END-IF
           GOBACK.

       TOUCH-THE-LAKE.
           MOVE 1 TO ON-LAKE
           COMPUTE RAY-T = EYE-Y / - DIR-Y
           COMPUTE H-X = DIR-X * RAY-T
           COMPUTE H-Z = DIR-Z * RAY-T
           COMPUTE MIRROR = 0.30 + 0.62 * (1.0 + DIR-Y) ** 5
      *    Long ripples, so the light runs down towards you in streaks.
           COMPUTE NX = H-X * 0.9 + CLOCK * 0.10
           COMPUTE NY = H-Z * 2.2 - CLOCK * 0.35
           MOVE 1.0 TO NZ
           MOVE 3 TO OCTAVES
           PERFORM FBM-2
           COMPUTE RIPPLE = (FBM-OUT - 0.44) * 0.085
                            * FUNCTION MIN(1.0, 14.0 / RAY-T)
           COMPUTE DIR-Y = FUNCTION ABS(DIR-Y) + RIPPLE
           COMPUTE DIR-X = DIR-X + RIPPLE * 0.3
           COMPUTE DIR-Y = FUNCTION MAX(0.0005, DIR-Y).

       PAINT-THE-NIGHT.
           COMPUTE FX = FUNCTION EXP(DIR-Y * -4.0)
           COMPUTE OUT-R = 0.0035 + 0.010 * FX
           COMPUTE OUT-G = 0.0065 + 0.024 * FX
           COMPUTE OUT-B = 0.0190 + 0.046 * FX
           PERFORM VARYING TAP-NO FROM 1 BY 1 UNTIL TAP-NO > 2
               COMPUTE STAR-U = DIR-X / (DIR-Z + 0.9) * 62.0 * TAP-NO
               COMPUTE STAR-V = DIR-Y / (DIR-Z + 0.9) * 62.0 * TAP-NO
               COMPUTE HX = FUNCTION INTEGER(STAR-U)
               COMPUTE HY = FUNCTION INTEGER(STAR-V)
               COMPUTE HZ = TAP-NO * 3.0
               COMPUTE STAR-U = STAR-U - HX - 0.5
               COMPUTE STAR-V = STAR-V - HY - 0.5
               PERFORM HASH-3
               IF HASH-OUT > 0.84
                   PERFORM HASH-AGAIN
                   COMPUTE STAR-U = STAR-U + (HX - 0.5) * 0.6
                   COMPUTE STAR-V = STAR-V + (HY - 0.5) * 0.6
                   COMPUTE STAR = FUNCTION EXP(-260.0 * (STAR-U ** 2
                                  + STAR-V ** 2)) * (HASH-OUT - 0.83)
                                  * 5.0 * (1.0 - ON-LAKE * 0.7)
                   COMPUTE OUT-R = OUT-R + STAR * 0.80
                   COMPUTE OUT-G = OUT-G + STAR * 0.92
                   COMPUTE OUT-B = OUT-B + STAR * 1.10
               END-IF
           END-PERFORM.

      *----------------------------------------------------------------
      * The aurora. Climb through the sky in steps and ask, at each
      * height, how close the ray is to each of the three curtains.
      *----------------------------------------------------------------
       DRAW-THE-CURTAINS.
           IF DIR-Y < 0.012
               EXIT PARAGRAPH
           END-IF
           INITIALIZE GLOW-R GLOW-G GLOW-B
           PERFORM VARYING STEP-NO FROM 1 BY 1
                   UNTIL STEP-NO > CURTAIN-STEPS
               COMPUTE LIFT = (STEP-NO - 1 + DITHER) / CURTAIN-STEPS
               COMPUTE ALTITUDE = 1.0 + 1.9 * LIFT * (0.55 + 0.45
                                  * LIFT)
               COMPUTE RAY-T = ALTITUDE / (DIR-Y + 0.035)
               COMPUTE P-X = DIR-X * RAY-T
               COMPUTE P-Z = DIR-Z * RAY-T
               PERFORM VARYING LANE FROM 1 BY 1 UNTIL LANE > 3
                   PERFORM HANG-ONE-CURTAIN
               END-PERFORM
           END-PERFORM
      *    Thinner near the horizon, where there is more air in the way.
           COMPUTE STRENGTH = FUNCTION MIN(1.0, DIR-Y * 6.5)
           COMPUTE STRENGTH = STRENGTH * STRENGTH * 0.215
           COMPUTE OUT-R = OUT-R + GLOW-R * STRENGTH
           COMPUTE OUT-G = OUT-G + GLOW-G * STRENGTH
           COMPUTE OUT-B = OUT-B + GLOW-B * STRENGTH.

       HANG-ONE-CURTAIN.
      *    Where this curtain hangs, folds and all, at this distance.
           COMPUTE LANE-X = (LANE - 2) * 3.1 + 0.35 * LANE
           COMPUTE FOLD = 1.05 * FUNCTION SIN(P-Z * 0.42 + LANE * 2.1
                              + CLOCK * 0.050)
                        + 0.46 * FUNCTION SIN(P-Z * 1.13 - LANE * 1.3
                              - CLOCK * 0.083)
                        + 0.15 * FUNCTION SIN(P-Z * 3.10 + LANE * 4.0
                              + CLOCK * 0.21)
           COMPUTE CURTAIN = P-X - LANE-X - FOLD
      *    Sharp on one side, trailing off on the other.
           IF CURTAIN < 0
               COMPUTE CURTAIN = CURTAIN * 3.4
           END-IF
           IF FUNCTION ABS(CURTAIN) > 1.25
               EXIT PARAGRAPH
           END-IF
           COMPUTE CURTAIN = FUNCTION EXP(CURTAIN * CURTAIN * -3.6)
      *    The fine vertical rays.
           COMPUTE NX = P-Z * 7.5 + FOLD * 5.0 + LANE * 19.0
           COMPUTE NY = CLOCK * 0.35 + LANE * 7.0
           MOVE 3.0 TO NZ
           PERFORM NOISE-2
           COMPUTE RAYS = 0.10 + 1.75 * NOISE-OUT ** 3
      *    Records, one after another, each with a tail behind it.
           COMPUTE RECORD-AT = P-Z * 0.30 + CLOCK * (0.10 + 0.03
                               * LANE) + LANE * 0.37
           COMPUTE RECORD-AT = RECORD-AT - FUNCTION INTEGER(RECORD-AT)
           COMPUTE RECORD-AT = FUNCTION EXP(RECORD-AT * -7.0)
                               * FUNCTION MIN(1.0, RECORD-AT * 24.0)
      *    Bright at the hem, fading upwards.
           COMPUTE STRENGTH = CURTAIN * RAYS
                   * FUNCTION EXP(LIFT * -3.4)
                   * FUNCTION MIN(1.0, LIFT * 12.0)
                   * (1.0 + 4.0 * RECORD-AT)
           COMPUTE GLOW-R = GLOW-R + STRENGTH
                   * (0.05 + 1.25 * LIFT * LIFT + 0.50 * RECORD-AT)
           COMPUTE GLOW-G = GLOW-G + STRENGTH
                   * (1.00 - 0.72 * LIFT + 0.20 * RECORD-AT)
           COMPUTE GLOW-B = GLOW-B + STRENGTH
                   * (0.34 + 0.95 * LIFT + 0.30 * RECORD-AT).

      *----------------------------------------------------------------
      * Three ranges of mountains, the far ones paler
      *----------------------------------------------------------------
       RAISE-THE-RANGES.
           COMPUTE BEARING = DIR-X / FUNCTION MAX(0.2, DIR-Z)
           COMPUTE HEIGHT = DIR-Y / FUNCTION MAX(0.2, DIR-Z)
           PERFORM VARYING RIDGE-NO FROM 1 BY 1 UNTIL RIDGE-NO > 3
               COMPUTE FAR-AWAY = (3 - RIDGE-NO) * 0.5
               COMPUTE NX = BEARING * (2.1 + RIDGE-NO * 1.5)
                            + RIDGE-NO * 13.7
               MOVE 0.5 TO NY
               COMPUTE NZ = RIDGE-NO * 3.0
               MOVE 6 TO OCTAVES
               PERFORM FBM-RIDGED
               COMPUTE RIDGE = (0.034 + 0.235 * FBM-OUT * FBM-OUT)
                       * (1.35 - 0.36 * RIDGE-NO)
                       * (0.55 + 0.75 * FUNCTION ABS(BEARING - 0.12))
               COMPUTE SOLID = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (RIDGE - HEIGHT) * SCREEN-H * 0.5))
               IF SOLID > 0.0
                   PERFORM COVER-WITH-SNOW
               END-IF
           END-PERFORM.

      * Like FBM-2, but folded, so it makes crests and not hills.
       FBM-RIDGED.
           MOVE 0 TO FBM-OUT
           MOVE 0.5 TO FBM-GAIN
           PERFORM VARYING OCTAVE-NO FROM 1 BY 1
                   UNTIL OCTAVE-NO > OCTAVES
               PERFORM NOISE-2
               COMPUTE NOISE-OUT = 1.0 - FUNCTION ABS(2.0 * NOISE-OUT
                                   - 1.0)
               COMPUTE FBM-OUT = FBM-OUT + NOISE-OUT * FBM-GAIN
               COMPUTE FBM-GAIN = FBM-GAIN * 0.5
               COMPUTE NX = NX * 2.1 + 7.3
               COMPUTE NY = NY * 2.1 + 1.7
               ADD 5.0 TO NZ
           END-PERFORM.

       COVER-WITH-SNOW.
      *    Gullies run downhill, so stretch the noise that way.
           COMPUTE NX = BEARING * 58.0 + (RIDGE - HEIGHT) * 30.0
                        + RIDGE-NO * 9.0
           COMPUTE NY = HEIGHT * 25.0 - BEARING * 9.0
           MOVE 8.0 TO NZ
           MOVE 4 TO OCTAVES
           PERFORM FBM-RIDGED
           COMPUTE SNOW = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                          (FBM-OUT - 0.52) * 4.2
                          + HEIGHT * 4.6 - 0.06))
           COMPUTE SNOW = SNOW * (0.35 + 0.65 * FBM-OUT)
      *    Lit by the sky, which tonight is mostly green.
           COMPUTE MIST = FUNCTION EXP(HEIGHT * -26.0)
                          * (0.30 + 0.55 * FAR-AWAY)
           COMPUTE HX = 0.0020 + SNOW * 0.030 + MIST * 0.022
                        + FAR-AWAY * 0.010
           COMPUTE HY = 0.0040 + SNOW * 0.085 + MIST * 0.066
                        + FAR-AWAY * 0.030
           COMPUTE HZ = 0.0090 + SNOW * 0.092 + MIST * 0.078
                        + FAR-AWAY * 0.042
           COMPUTE OUT-R = OUT-R + SOLID * (HX - OUT-R)
           COMPUTE OUT-G = OUT-G + SOLID * (HY - OUT-G)
           COMPUTE OUT-B = OUT-B + SOLID * (HZ - OUT-B).

      *----------------------------------------------------------------
      * The consumer
      *----------------------------------------------------------------
       BUILD-THE-CABIN.
      *    A dark shore with trees on it.
           COMPUTE NX = BEARING * 95.0
           MOVE 0.5 TO NY
           MOVE 21.0 TO NZ
           PERFORM NOISE-2
           COMPUTE OUTLINE = 0.004 + 0.022 * NOISE-OUT ** 2
                   * FUNCTION MIN(1.0, FUNCTION ABS(BEARING - CABIN-AT)
                                  * 22.0)
           COMPUTE NX = BEARING * 330.0
           PERFORM NOISE-2
           COMPUTE OUTLINE = OUTLINE * (0.55 + 0.75 * NOISE-OUT)
           COMPUTE SOLID = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                           (OUTLINE - HEIGHT) * SCREEN-H * 0.6))
           COMPUTE OUT-R = OUT-R * (1.0 - SOLID) + SOLID * 0.0015
           COMPUTE OUT-G = OUT-G * (1.0 - SOLID) + SOLID * 0.0030
           COMPUTE OUT-B = OUT-B * (1.0 - SOLID) + SOLID * 0.0050
           COMPUTE CB-X = (BEARING - CABIN-AT) * 100.0
           COMPUTE CB-Y = HEIGHT * 100.0
           IF FUNCTION ABS(CB-X) > 9.0 OR CB-Y > 9.0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WALLS = FUNCTION MAX(FUNCTION ABS(CB-X) - 1.9,
                                        CB-Y - 1.75)
           COMPUTE ROOF = FUNCTION MAX(
                   FUNCTION ABS(CB-X) * 0.62 + CB-Y - 3.15,
                   1.55 - CB-Y)
           COMPUTE ROOF = FUNCTION MIN(ROOF, FUNCTION MAX(
                   FUNCTION ABS(CB-X - 1.1) - 0.22, CB-Y - 3.5))
           COMPUTE SOLID = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   0.5 - FUNCTION MIN(WALLS, ROOF) * SCREEN-H * 0.006))
           COMPUTE OUT-R = OUT-R * (1.0 - SOLID) + SOLID * 0.006
           COMPUTE OUT-G = OUT-G * (1.0 - SOLID) + SOLID * 0.006
           COMPUTE OUT-B = OUT-B * (1.0 - SOLID) + SOLID * 0.008
      *    The lamp is on.
           COMPUTE WINDOW-LIT = FUNCTION MAX(
                   FUNCTION ABS(FUNCTION ABS(CB-X + 0.25) - 0.75)
                   - 0.36, FUNCTION ABS(CB-Y - 0.95) - 0.40)
           COMPUTE SOLID = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                   0.5 - WINDOW-LIT * SCREEN-H * 0.006))
           COMPUTE FX = FUNCTION EXP((CB-X ** 2 + (CB-Y - 0.9) ** 2)
                        * -0.16) * 0.10
           COMPUTE OUT-R = OUT-R + SOLID * 3.40 + FX * 1.00
           COMPUTE OUT-G = OUT-G + SOLID * 1.65 + FX * 0.46
           COMPUTE OUT-B = OUT-B + SOLID * 0.42 + FX * 0.12.

       COPY OPTICS.
