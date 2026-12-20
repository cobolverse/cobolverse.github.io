       IDENTIFICATION DIVISION.
       PROGRAM-ID. SHRINK.
      *----------------------------------------------------------------
      * A quarter-size copy of a picture, for the glow. KNEE holds back
      * everything that is not bright enough to glow.
      *----------------------------------------------------------------
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 WORK-AREA.
          05 COL-NO            PIC S9(9) COMP-5.
          05 ROW-NO            PIC S9(9) COMP-5.
          05 BASE-COL          PIC S9(9) COMP-5.
          05 BASE-ROW          PIC S9(9) COMP-5.
          05 PEAK              COMP-1.
          05 KEEP              COMP-1.
       LINKAGE SECTION.
       COPY FRAME.
       01 SETTINGS.
          05 KNEE              COMP-1.
          05 IN-W              COMP-1.
          05 IN-H              COMP-1.
       COPY PICTURE.
       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT SETTINGS PIC-IN.
       SHRINK-IT.
           COMPUTE BASE-COL = FUNCTION INTEGER(PIXEL-X) * 4
           COMPUTE BASE-ROW = FUNCTION INTEGER(PIXEL-Y) * 4
           PERFORM VARYING ROW-NO FROM 1 BY 1 UNTIL ROW-NO > 4
             PERFORM VARYING COL-NO FROM 1 BY 1 UNTIL COL-NO > 4
               PERFORM ADD-ONE
             END-PERFORM
           END-PERFORM
           COMPUTE OUT-R = OUT-R / 16.0
           COMPUTE OUT-G = OUT-G / 16.0
           COMPUTE OUT-B = OUT-B / 16.0
           GOBACK.

       ADD-ONE.
           IF BASE-COL + COL-NO > IN-W OR BASE-ROW + ROW-NO > IN-H
               EXIT PARAGRAPH
           END-IF
           COMPUTE PEAK = FUNCTION MAX(
               PIC-R(BASE-ROW + ROW-NO, BASE-COL + COL-NO),
               PIC-G(BASE-ROW + ROW-NO, BASE-COL + COL-NO),
               PIC-B(BASE-ROW + ROW-NO, BASE-COL + COL-NO), 0.0001)
      *    If a GPU ever hands us something that is not a number, this
      *    comparison is false and it goes no further.
           IF NOT PEAK < 60000.0
               EXIT PARAGRAPH
           END-IF
      *    One white-hot pixel should not set the whole screen on fire.
           COMPUTE KEEP = FUNCTION MAX(0.0, PEAK - KNEE) / PEAK
                          * FUNCTION MIN(1.0, 12.0 / PEAK)
           COMPUTE OUT-R = OUT-R + KEEP
                   * PIC-R(BASE-ROW + ROW-NO, BASE-COL + COL-NO)
           COMPUTE OUT-G = OUT-G + KEEP
                   * PIC-G(BASE-ROW + ROW-NO, BASE-COL + COL-NO)
           COMPUTE OUT-B = OUT-B + KEEP
                   * PIC-B(BASE-ROW + ROW-NO, BASE-COL + COL-NO).
