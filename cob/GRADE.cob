       IDENTIFICATION DIVISION.
       PROGRAM-ID. GRADE.
      *----------------------------------------------------------------
      * The last program before your eyes. Adds the glow, rolls the
      * highlights off the way film does, and dithers, because eight
      * bits are not enough for a dark room.
      *----------------------------------------------------------------
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 WORK-AREA.
          05 WANT-X            COMP-1.
          05 WANT-Y            COMP-1.
          05 PART-X            COMP-1.
          05 PART-Y            COMP-1.
          05 C1                PIC S9(9) COMP-5.
          05 C2                PIC S9(9) COMP-5.
          05 R1                PIC S9(9) COMP-5.
          05 R2                PIC S9(9) COMP-5.
          05 W11               COMP-1.
          05 W12               COMP-1.
          05 W21               COMP-1.
          05 W22               COMP-1.
          05 EDGE-X            COMP-1.
          05 EDGE-Y            COMP-1.
          05 VIGNETTE          COMP-1.
          05 GRAIN             COMP-1.
          05 TONE              COMP-1.
          05 LUMA              COMP-1.
       LINKAGE SECTION.
       COPY FRAME.
       01 SETTINGS.
          05 IN-W              COMP-1.
          05 IN-H              COMP-1.
          05 GLOW-W            COMP-1.
          05 GLOW-H            COMP-1.
          05 HALO-W            COMP-1.
          05 HALO-H            COMP-1.
          05 EXPOSURE          COMP-1.
          05 GLOW-AMOUNT       COMP-1.
          05 FADE              COMP-1.
       COPY PICTURE.
       COPY PICTURE REPLACING ==PIC-IN==  BY ==GLOW-IN==
                              ==PIC-ROW== BY ==GLOW-ROW==
                              ==PIC-COL== BY ==GLOW-COL==
                              ==PIC-R==   BY ==GLOW-R==
                              ==PIC-G==   BY ==GLOW-G==
                              ==PIC-B==   BY ==GLOW-B==.
       COPY PICTURE REPLACING ==PIC-IN==  BY ==HALO-IN==
                              ==PIC-ROW== BY ==HALO-ROW==
                              ==PIC-COL== BY ==HALO-COL==
                              ==PIC-R==   BY ==HALO-R==
                              ==PIC-G==   BY ==HALO-G==
                              ==PIC-B==   BY ==HALO-B==.
       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT SETTINGS
                                PIC-IN GLOW-IN HALO-IN.
       GRADE-IT.
           COMPUTE WANT-X = PIXEL-X / SCREEN-W * IN-W - 0.5
           COMPUTE WANT-Y = PIXEL-Y / SCREEN-H * IN-H - 0.5
           MOVE IN-W TO EDGE-X
           MOVE IN-H TO EDGE-Y
           PERFORM WEIGH-FOUR-NEIGHBOURS
           COMPUTE OUT-R = PIC-R(R1, C1) * W11 + PIC-R(R1, C2) * W12
                         + PIC-R(R2, C1) * W21 + PIC-R(R2, C2) * W22
           COMPUTE OUT-G = PIC-G(R1, C1) * W11 + PIC-G(R1, C2) * W12
                         + PIC-G(R2, C1) * W21 + PIC-G(R2, C2) * W22
           COMPUTE OUT-B = PIC-B(R1, C1) * W11 + PIC-B(R1, C2) * W12
                         + PIC-B(R2, C1) * W21 + PIC-B(R2, C2) * W22

           COMPUTE WANT-X = PIXEL-X / SCREEN-W * GLOW-W - 0.5
           COMPUTE WANT-Y = PIXEL-Y / SCREEN-H * GLOW-H - 0.5
           MOVE GLOW-W TO EDGE-X
           MOVE GLOW-H TO EDGE-Y
           PERFORM WEIGH-FOUR-NEIGHBOURS
           COMPUTE OUT-R = OUT-R + GLOW-AMOUNT * 0.55 *
                          (GLOW-R(R1, C1) * W11 + GLOW-R(R1, C2) * W12
                         + GLOW-R(R2, C1) * W21 + GLOW-R(R2, C2) * W22)
           COMPUTE OUT-G = OUT-G + GLOW-AMOUNT * 0.55 *
                          (GLOW-G(R1, C1) * W11 + GLOW-G(R1, C2) * W12
                         + GLOW-G(R2, C1) * W21 + GLOW-G(R2, C2) * W22)
           COMPUTE OUT-B = OUT-B + GLOW-AMOUNT * 0.55 *
                          (GLOW-B(R1, C1) * W11 + GLOW-B(R1, C2) * W12
                         + GLOW-B(R2, C1) * W21 + GLOW-B(R2, C2) * W22)

           COMPUTE WANT-X = PIXEL-X / SCREEN-W * HALO-W - 0.5
           COMPUTE WANT-Y = PIXEL-Y / SCREEN-H * HALO-H - 0.5
           MOVE HALO-W TO EDGE-X
           MOVE HALO-H TO EDGE-Y
           PERFORM WEIGH-FOUR-NEIGHBOURS
           COMPUTE OUT-R = OUT-R + GLOW-AMOUNT *
                          (HALO-R(R1, C1) * W11 + HALO-R(R1, C2) * W12
                         + HALO-R(R2, C1) * W21 + HALO-R(R2, C2) * W22)
           COMPUTE OUT-G = OUT-G + GLOW-AMOUNT *
                          (HALO-G(R1, C1) * W11 + HALO-G(R1, C2) * W12
                         + HALO-G(R2, C1) * W21 + HALO-G(R2, C2) * W22)
           COMPUTE OUT-B = OUT-B + GLOW-AMOUNT *
                          (HALO-B(R1, C1) * W11 + HALO-B(R1, C2) * W12
                         + HALO-B(R2, C1) * W21 + HALO-B(R2, C2) * W22)

           COMPUTE EDGE-X = PIXEL-X / SCREEN-W - 0.5
           COMPUTE EDGE-Y = PIXEL-Y / SCREEN-H - 0.5
           COMPUTE VIGNETTE = 1.0 - 0.85 * (EDGE-X * EDGE-X
                              + EDGE-Y * EDGE-Y)
           COMPUTE VIGNETTE = VIGNETTE * EXPOSURE * FADE

           COMPUTE GRAIN = 0.06711056 * PIXEL-X + 0.00583715 * PIXEL-Y
                           + CLOCK * 7.13
           COMPUTE GRAIN = 52.9829189
                           * (GRAIN - FUNCTION INTEGER(GRAIN))
           COMPUTE GRAIN = (GRAIN - FUNCTION INTEGER(GRAIN) - 0.5)
                           * 0.0118

           COMPUTE TONE = OUT-R * VIGNETTE
           PERFORM ROLL-OFF
           MOVE TONE TO OUT-R
           COMPUTE TONE = OUT-G * VIGNETTE
           PERFORM ROLL-OFF
           MOVE TONE TO OUT-G
           COMPUTE TONE = OUT-B * VIGNETTE
           PERFORM ROLL-OFF
           MOVE TONE TO OUT-B
           GOBACK.

       WEIGH-FOUR-NEIGHBOURS.
           COMPUTE C1 = FUNCTION INTEGER(WANT-X) + 1
           COMPUTE R1 = FUNCTION INTEGER(WANT-Y) + 1
           COMPUTE PART-X = WANT-X + 1.0 - C1
           COMPUTE PART-Y = WANT-Y + 1.0 - R1
           COMPUTE C2 = FUNCTION MIN(EDGE-X, C1 + 1)
           COMPUTE R2 = FUNCTION MIN(EDGE-Y, R1 + 1)
           COMPUTE C1 = FUNCTION MAX(1, C1)
           COMPUTE R1 = FUNCTION MAX(1, R1)
           COMPUTE W11 = (1.0 - PART-X) * (1.0 - PART-Y)
           COMPUTE W12 = PART-X * (1.0 - PART-Y)
           COMPUTE W21 = (1.0 - PART-X) * PART-Y
           COMPUTE W22 = PART-X * PART-Y.

      * A filmic curve, then the square-root-ish curve screens expect.
       ROLL-OFF.
           COMPUTE TONE = (TONE * (2.51 * TONE + 0.03))
                        / (TONE * (2.43 * TONE + 0.59) + 0.14)
           COMPUTE TONE = FUNCTION MAX(0.0, FUNCTION MIN(1.0, TONE))
           COMPUTE TONE = TONE ** 0.4545 + GRAIN.
