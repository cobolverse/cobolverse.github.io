       IDENTIFICATION DIVISION.
       PROGRAM-ID. CHANGE.
      *----------------------------------------------------------------
      * From one world to the next. The old picture is a punched card:
      * holes open in it, column by column, until the next world is all
      * that is left. The holes that open first spell the name of the
      * program that comes next.
      *----------------------------------------------------------------
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 WORK-AREA.
          05 COL-NO            PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 PX-COL            PIC S9(9) COMP-5.
          05 PX-ROW            PIC S9(9) COMP-5.
          05 CU                COMP-1.
          05 CV                COMP-1.
          05 CELL-U            COMP-1.
          05 CELL-V            COMP-1.
          05 OPENED            COMP-1.
          05 SWEEP             COMP-1.
          05 HX                COMP-1.
          05 EDGE              COMP-1.
          05 PASSED            COMP-1.
       LINKAGE SECTION.
       COPY FRAME.
       01 SETTINGS.
          05 AMOUNT            COMP-1.
          05 CELLS-W           COMP-1.
          05 CELLS-H           COMP-1.
       01 NAME-CARD.
          05 NAME-ROW          OCCURS 12 TIMES.
             10 NAME-PUNCH     COMP-1 OCCURS 80 TIMES.
       COPY PICTURE.
       COPY PICTURE REPLACING ==PIC-IN==  BY ==NEXT-IN==
                              ==PIC-ROW== BY ==NEXT-ROW==
                              ==PIC-COL== BY ==NEXT-COL==
                              ==PIC-R==   BY ==NEXT-R==
                              ==PIC-G==   BY ==NEXT-G==
                              ==PIC-B==   BY ==NEXT-B==.
       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT SETTINGS
                                NAME-CARD PIC-IN NEXT-IN.
       CHANGE-THE-WORLD.
           COMPUTE PX-COL = FUNCTION INTEGER(PIXEL-X) + 1
           COMPUTE PX-ROW = FUNCTION INTEGER(PIXEL-Y) + 1
           COMPUTE CU = PIXEL-X / SCREEN-W * CELLS-W
           COMPUTE CV = (1.0 - PIXEL-Y / SCREEN-H) * CELLS-H
           COMPUTE COL-NO = FUNCTION INTEGER(CU) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(CV) + 1
           COMPUTE CELL-U = FUNCTION ABS(CU - COL-NO + 0.5)
           COMPUTE CELL-V = FUNCTION ABS(CV - ROW-NO + 0.5)
      *    Every position gets its own moment.
           COMPUTE HX = COL-NO * 0.7548777 + ROW-NO * 0.5698403
           COMPUTE HX = HX - FUNCTION INTEGER(HX)
           COMPUTE SWEEP = AMOUNT * 2.5 - 0.45 - CU / CELLS-W * 0.55
                           - HX * 0.50
           IF COL-NO <= 80 AND ROW-NO <= 12
               COMPUTE SWEEP = SWEEP
                       + NAME-PUNCH(ROW-NO, COL-NO) * 0.45
           END-IF
           COMPUTE OPENED = FUNCTION MAX(0.0, FUNCTION MIN(1.0, SWEEP))
           COMPUTE OPENED = OPENED * OPENED * (3.0 - 2.0 * OPENED)
                            * 0.52
           COMPUTE EDGE = FUNCTION MAX(CELL-U, CELL-V)
           COMPUTE PASSED  = 0
           IF EDGE < OPENED
               MOVE 1.0 TO PASSED
           END-IF
           COMPUTE OUT-R = PIC-R(PX-ROW, PX-COL) * (1.0 - PASSED)
                           + NEXT-R(PX-ROW, PX-COL) * PASSED
           COMPUTE OUT-G = PIC-G(PX-ROW, PX-COL) * (1.0 - PASSED)
                           + NEXT-G(PX-ROW, PX-COL) * PASSED
           COMPUTE OUT-B = PIC-B(PX-ROW, PX-COL) * (1.0 - PASSED)
                           + NEXT-B(PX-ROW, PX-COL) * PASSED
      *    The rim of a fresh hole catches the light.
           IF PASSED  < 0.5 AND EDGE < OPENED + 0.05 AND OPENED > 0.02
               COMPUTE OUT-R = OUT-R * 1.5 + 0.10
               COMPUTE OUT-G = OUT-G * 1.5 + 0.07
               COMPUTE OUT-B = OUT-B * 1.5 + 0.04
           END-IF
           GOBACK.
