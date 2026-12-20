       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCRATCH.
      *----------------------------------------------------------------
      * This one is yours. It runs once for every pixel, every frame.
      * Change a number and watch. Start with WAVES.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 WAVES                VALUE 7.
       78 CLOSENESS            VALUE 26.0.
       78 HURRY                VALUE 0.7.
       LOCAL-STORAGE SECTION.
       01 HERE.
          05 X                 COMP-1.
          05 Y                 COMP-1.
       01 WAVE-NO              PIC S9(9) COMP-5.
       01 BEARING              COMP-1.
       01 SWELL                COMP-1.
       LINKAGE SECTION.
      * The page fills these in. The pointer runs from -1 to 1.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
          05 POINTER-X         COMP-1.
          05 POINTER-Y         COMP-1.
       01 PIXEL.
          05 PIXEL-X           COMP-1.
          05 PIXEL-Y           COMP-1.
      * You fill this in: how much red, green and blue.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE X = (2.0 * PIXEL-X - SCREEN-W) / SCREEN-H
           COMPUTE Y = (2.0 * PIXEL-Y - SCREEN-H) / SCREEN-H
           COMPUTE X = X - POINTER-X * 0.3
           COMPUTE Y = Y - POINTER-Y * 0.3
      *    Add up some plain waves, each one heading a different way.
           MOVE 0 TO SWELL
           PERFORM VARYING WAVE-NO FROM 1 BY 1 UNTIL WAVE-NO > WAVES
               COMPUTE BEARING = WAVE-NO * 3.14159 / WAVES
               COMPUTE SWELL = SWELL + FUNCTION COS(CLOSENESS
                       * (X * FUNCTION COS(BEARING)
                        + Y * FUNCTION SIN(BEARING))
                       + CLOCK * HURRY)
           END-PERFORM
      *    Then give the total a color.
           COMPUTE OUT-R = 0.05 + 0.30 * FUNCTION MAX(0.0, SWELL)
           COMPUTE OUT-G = 0.02 + 0.016 * SWELL ** 2
           COMPUTE OUT-B = 0.16 + 0.11 * FUNCTION ABS(SWELL - 1.0)
           GOBACK.
