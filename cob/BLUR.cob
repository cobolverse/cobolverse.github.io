       IDENTIFICATION DIVISION.
       PROGRAM-ID. BLUR.
      *----------------------------------------------------------------
      * A soft blur along one direction. Run it twice, once across and
      * once down.
      *----------------------------------------------------------------
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 WORK-AREA.
          05 TAP               PIC S9(9) COMP-5.
          05 COL-NO            PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 WEIGHT            COMP-1.
          05 TOTAL-WEIGHT      COMP-1.
       LINKAGE SECTION.
       COPY FRAME.
       01 SETTINGS.
          05 STEP-X            COMP-1.
          05 STEP-Y            COMP-1.
       COPY PICTURE.
       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT SETTINGS PIC-IN.
       BLUR-IT.
           PERFORM VARYING TAP FROM -7 BY 1 UNTIL TAP > 7
               COMPUTE COL-NO = FUNCTION MAX(1, FUNCTION MIN(SCREEN-W,
                       FUNCTION INTEGER(PIXEL-X + TAP * STEP-X) + 1))
               COMPUTE ROW-NO = FUNCTION MAX(1, FUNCTION MIN(SCREEN-H,
                       FUNCTION INTEGER(PIXEL-Y + TAP * STEP-Y) + 1))
               COMPUTE WEIGHT = FUNCTION EXP(TAP * TAP * -0.055)
               ADD WEIGHT TO TOTAL-WEIGHT
               COMPUTE OUT-R = OUT-R + WEIGHT * PIC-R(ROW-NO, COL-NO)
               COMPUTE OUT-G = OUT-G + WEIGHT * PIC-G(ROW-NO, COL-NO)
               COMPUTE OUT-B = OUT-B + WEIGHT * PIC-B(ROW-NO, COL-NO)
           END-PERFORM
           DIVIDE TOTAL-WEIGHT INTO OUT-R OUT-G OUT-B
           GOBACK.
