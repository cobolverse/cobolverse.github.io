       IDENTIFICATION DIVISION.
       PROGRAM-ID. FERRO.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * Ferrofluid: iron, ground finer than dust, floating in oil.
      *
      * Hold a magnet under it and it stands up in spikes. They pack in
      * hexagons because that is the cheapest way to fill a floor.
      * The pointer is the magnet.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * Spikes to the metre, times two pi.
       78 SPIKE-K              VALUE 12.6.
       78 DOME-TALL            VALUE 1.45.
       78 SPIKE-TALL           VALUE 0.98.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 MAGNET.
          05 MAG-X             COMP-1.
          05 MAG-Z             COMP-1.
          05 PULL              COMP-1.
       01 FLUID.
          05 Q-X               COMP-1.
          05 Q-Z               COMP-1.
          05 R-SQ              COMP-1.
          05 SPLAY             COMP-1.
          05 HEX               COMP-1.
          05 FIELD             COMP-1.
          05 LEVEL-H           COMP-1.
          05 REACH             COMP-1.
          05 SPIN-C            COMP-1.
          05 SPIN-S            COMP-1.
          05 TURN-C            COMP-1.
          05 TURN-S            COMP-1.
       01 STUDIO.
          05 ENV-R             COMP-1.
          05 ENV-G             COMP-1.
          05 ENV-B             COMP-1.
          05 LAMP              COMP-1.
          05 LAMP-U            COMP-1.
          05 LAMP-V            COMP-1.
          05 BACKDROP          COMP-1.
          05 SHEEN             COMP-1.
          05 SHADE             COMP-1.
          05 BLEND             COMP-1.
          05 KEPT-X            COMP-1.
          05 KEPT-Y            COMP-1.
          05 KEPT-Z            COMP-1.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE TURN-C = FUNCTION COS(0.35 + CLOCK * 0.03)
           COMPUTE TURN-S = FUNCTION SIN(0.35 + CLOCK * 0.03)
           COMPUTE SPIN-C = FUNCTION COS(CLOCK * 0.09)
           COMPUTE SPIN-S = FUNCTION SIN(CLOCK * 0.09)
      *    A slow breath, and whatever the pointer is doing.
           COMPUTE PULL = 0.86 + 0.14 * FUNCTION SIN(CLOCK * 0.7)
           COMPUTE MAG-X = 0.9 + POINTER-X * 1.7
                           + 0.25 * FUNCTION SIN(CLOCK * 0.31)
           COMPUTE MAG-Z = POINTER-Y * 1.3
                           + 0.25 * FUNCTION COS(CLOCK * 0.23)
           MOVE 0.0 TO EYE-X
           COMPUTE EYE-Y = 2.9 - SCROLL * 0.8
           COMPUTE EYE-Z = -5.9 + SCROLL * 1.3
           MOVE 0.0 TO AIM-X
           COMPUTE AIM-Y = 0.95 + SCROLL * 0.35
           MOVE 0.0 TO AIM-Z
           MOVE 2.05 TO ZOOM
           PERFORM AIM-CAMERA
           PERFORM FIND-THE-FLUID
           IF RAY-T < RAY-END
               PERFORM PAINT-THE-FLUID
           ELSE
               PERFORM LOOK-AT-THE-STUDIO
               MOVE ENV-R TO OUT-R
               MOVE ENV-G TO OUT-G
               MOVE ENV-B TO OUT-B
           END-IF
           GOBACK.

      * How high does the fluid stand over (P-X, P-Z)? The field leans
      * outward, so the spikes do too.
       RAISE-THE-FLUID.
           COMPUTE Q-X = P-X - MAG-X
           COMPUTE Q-Z = P-Z - MAG-Z
           COMPUTE R-SQ = Q-X ** 2 + Q-Z ** 2
           COMPUTE FIELD = FUNCTION EXP(R-SQ * -0.34) * PULL
           COMPUTE SPLAY = 1.0 - 0.22 * FUNCTION MAX(0.0, P-Y) * FIELD
           COMPUTE HX = (Q-X * SPIN-C - Q-Z * SPIN-S) * SPLAY * SPIKE-K
           COMPUTE HZ = (Q-X * SPIN-S + Q-Z * SPIN-C) * SPLAY * SPIKE-K
      *    Three waves at sixty degrees make a honeycomb of peaks.
           COMPUTE HEX = FUNCTION COS(HX)
                   + FUNCTION COS(HX * 0.5 + HZ * 0.8660254)
                   + FUNCTION COS(HX * 0.5 - HZ * 0.8660254)
           COMPUTE HEX = FUNCTION MAX(0.0, (HEX + 1.5) / 4.5)
           COMPUTE HEX = HEX * HEX * (0.12 + 0.88 * HEX * HEX * HEX)
           COMPUTE REACH = SPIKE-TALL * FIELD * (1.9 - 0.9 * FIELD)
           COMPUTE LEVEL-H = FIELD * DOME-TALL + HEX * REACH
           COMPUTE REACH = FIELD * DOME-TALL + REACH
      *    Further out it is only a pool, with a slow roll to it.
           COMPUTE LEVEL-H = LEVEL-H + 0.018
                   * FUNCTION SIN(P-X * 1.7 + CLOCK * 0.6)
                   * FUNCTION COS(P-Z * 1.3 - CLOCK * 0.4).

       FIND-THE-FLUID.
           MOVE 34.0 TO RAY-END
           MOVE 34.0 TO RAY-T
           IF DIR-Y > 0.18
               EXIT PARAGRAPH
           END-IF
           MOVE 0.0 TO RAY-T
           IF DIR-Y < -0.001
               COMPUTE RAY-T = FUNCTION MAX(0.0, (2.6 - EYE-Y) / DIR-Y)
           END-IF
           PERFORM VARYING STEP-NO FROM 1 BY 1 UNTIL STEP-NO > 150
               COMPUTE P-X = EYE-X + DIR-X * RAY-T
               COMPUTE P-Y = EYE-Y + DIR-Y * RAY-T
               COMPUTE P-Z = EYE-Z + DIR-Z * RAY-T
               PERFORM RAISE-THE-FLUID
               COMPUTE DIST = P-Y - LEVEL-H
               IF DIST < 0.0009 * RAY-T OR RAY-T > RAY-END
                   EXIT PERFORM
               END-IF
      *        Stride through the air above the tallest tips. Once down
      *        among the spikes, creep, because they are very thin.
               IF P-Y > REACH + 0.03
                   COMPUTE RAY-T = RAY-T + (P-Y - REACH) * 0.62
               ELSE
                   COMPUTE RAY-T = RAY-T + DIST
                           * (0.11 + 0.5 * FUNCTION MIN(1.0,
                                           R-SQ * 0.03))
               END-IF
           END-PERFORM.

       PAINT-THE-FLUID.
           COMPUTE H-X = EYE-X + DIR-X * RAY-T
           COMPUTE H-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE H-Z = EYE-Z + DIR-Z * RAY-T
           MOVE H-Y TO P-Y
           COMPUTE LEN = 0.0012 * RAY-T
           COMPUTE P-X = H-X - LEN
           MOVE H-Z TO P-Z
           PERFORM RAISE-THE-FLUID
           MOVE LEVEL-H TO N-X
           COMPUTE P-X = H-X + LEN
           PERFORM RAISE-THE-FLUID
           COMPUTE N-X = (N-X - LEVEL-H) / (2.0 * LEN)
           MOVE H-X TO P-X
           COMPUTE P-Z = H-Z - LEN
           PERFORM RAISE-THE-FLUID
           MOVE LEVEL-H TO N-Z
           COMPUTE P-Z = H-Z + LEN
           PERFORM RAISE-THE-FLUID
           COMPUTE N-Z = (N-Z - LEVEL-H) / (2.0 * LEN)
           COMPUTE LEN = FUNCTION SQRT(N-X ** 2 + 1.0 + N-Z ** 2)
           COMPUTE N-X = N-X / LEN
           COMPUTE N-Y = 1.0 / LEN
           COMPUTE N-Z = N-Z / LEN
      *    Down between the spikes there is less room for light.
           COMPUTE SHADE = FUNCTION MIN(1.0, FUNCTION MAX(0.0,
                   1.0 - FIELD * 1.5 * (1.0 - HEX * 1.8)))

           COMPUTE FACING = FUNCTION MAX(0.0,
                   0.0 - DIR-X * N-X - DIR-Y * N-Y - DIR-Z * N-Z)
           COMPUTE SHEEN = 0.055 + 0.945 * (1.0 - FACING) ** 5
           MOVE DIR-X TO KEPT-X
           MOVE DIR-Y TO KEPT-Y
           MOVE DIR-Z TO KEPT-Z
           COMPUTE DIR-X = KEPT-X + 2.0 * FACING * N-X
           COMPUTE DIR-Y = KEPT-Y + 2.0 * FACING * N-Y
           COMPUTE DIR-Z = KEPT-Z + 2.0 * FACING * N-Z
           PERFORM LOOK-AT-THE-STUDIO
           COMPUTE SHEEN = SHEEN * (0.25 + 0.75 * SHADE)
      *    A film of oil on top puts a little colour in the highlights.
           COMPUTE OUT-R = ENV-R * SHEEN * (1.0 + 0.18
                           * FUNCTION COS(FACING * 9.0)) + 0.004
           COMPUTE OUT-G = ENV-G * SHEEN * (1.0 + 0.18
                           * FUNCTION COS(FACING * 9.0 + 2.1)) + 0.002
           COMPUTE OUT-B = ENV-B * SHEEN * (1.0 + 0.30
                           * FUNCTION COS(FACING * 9.0 + 4.2)) + 0.003
      *    The far shore runs into the paper backdrop.
           MOVE KEPT-X TO DIR-X
           MOVE 0.0 TO DIR-Y
           MOVE KEPT-Z TO DIR-Z
           PERFORM HANG-THE-BACKDROP
           COMPUTE BLEND = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                           (RAY-T - 10.0) / 17.0))
           COMPUTE BLEND = BLEND * BLEND * (3.0 - 2.0 * BLEND)
           COMPUTE OUT-R = OUT-R + (ENV-R - OUT-R) * BLEND
           COMPUTE OUT-G = OUT-G + (ENV-G - OUT-G) * BLEND
           COMPUTE OUT-B = OUT-B + (ENV-B - OUT-B) * BLEND.

      *----------------------------------------------------------------
      * The studio: a rust-red paper sweep and three soft lamps.
      *----------------------------------------------------------------
       LOOK-AT-THE-STUDIO.
           PERFORM HANG-THE-BACKDROP
      *    A long strip overhead, seen only in reflections.
           IF DIR-Y > 0.22
               COMPUTE LAMP-U = DIR-X / DIR-Y
               COMPUTE LAMP-V = DIR-Z / DIR-Y
               COMPUTE HX = LAMP-U * TURN-C - LAMP-V * TURN-S
               COMPUTE HZ = LAMP-U * TURN-S + LAMP-V * TURN-C
               COMPUTE LAMP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.34 - FUNCTION ABS(HX - 0.75)) * 9.0))
                     * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (1.3 - FUNCTION ABS(HZ)) * 3.0))
               COMPUTE ENV-R = ENV-R + LAMP * 9.0
               COMPUTE ENV-G = ENV-G + LAMP * 8.2
               COMPUTE ENV-B = ENV-B + LAMP * 7.4
               COMPUTE LAMP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.16 - FUNCTION ABS(HX + 1.15)) * 9.0))
                     * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (1.0 - FUNCTION ABS(HZ - 0.2)) * 3.0))
               COMPUTE ENV-R = ENV-R + LAMP * 7.5
               COMPUTE ENV-G = ENV-G + LAMP * 3.6
               COMPUTE ENV-B = ENV-B + LAMP * 1.4
           END-IF
      *    And a cool one behind the camera to find the near edges.
           IF DIR-Z < -0.2
               COMPUTE LAMP = FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.30 - FUNCTION ABS(DIR-X / DIR-Z - 0.7))
                       * 6.0))
                     * FUNCTION MAX(0.0, FUNCTION MIN(1.0,
                       (0.7 - FUNCTION ABS(DIR-Y / DIR-Z + 0.8))
                       * 4.0))
               COMPUTE ENV-R = ENV-R + LAMP * 1.6
               COMPUTE ENV-G = ENV-G + LAMP * 2.3
               COMPUTE ENV-B = ENV-B + LAMP * 3.2
           END-IF.

       HANG-THE-BACKDROP.
           COMPUTE BACKDROP = FUNCTION EXP(-3.2 * (DIR-Y - 0.10) ** 2
                   - 1.1 * (DIR-X - 0.14) ** 2)
           IF DIR-Z < 0
               COMPUTE BACKDROP = BACKDROP
                                  * FUNCTION MAX(0.0, 1.0 + DIR-Z * 1.6)
           END-IF
           COMPUTE ENV-R = 0.018 + 0.80 * BACKDROP
           COMPUTE ENV-G = 0.002 + 0.085 * BACKDROP ** 2
                           + 0.035 * BACKDROP
           COMPUTE ENV-B = 0.004 + 0.018 * BACKDROP ** 3.

       COPY OPTICS.
