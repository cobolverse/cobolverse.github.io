       IDENTIFICATION DIVISION.
       PROGRAM-ID. RENDER.
      *----------------------------------------------------------------
      * The answer key. Runs one of the worlds under GnuCOBOL, calling
      * it once for every pixel, and writes the picture as a PPM.
      *
      *   RENDER world wide tall first-row last-row clock scroll seed
      *
      * DECK.DAT and TITLE.DAT hold the punched cards, 12 lines of 80
      * digits each, as tools/deck.mjs punches them.
      *----------------------------------------------------------------
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DECK-FILE ASSIGN TO DECK-NAME
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS DECK-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD DECK-FILE.
       01 DECK-LINE.
          05 DECK-DIGIT        PIC 9 OCCURS 80 TIMES.
       WORKING-STORAGE SECTION.
       01 DECK-NAME            PIC X(40).
       01 DECK-STATUS          PIC XX.
       01 WORLD                PIC X(20).
       01 ARG                  PIC X(20).
       01 ROW-NO               PIC S9(9) COMP-5.
       01 COL-NO               PIC S9(9) COMP-5.
       01 FIRST-ROW            PIC S9(9) COMP-5.
       01 LAST-ROW             PIC S9(9) COMP-5.
       01 WIDE                 PIC S9(9) COMP-5.
       01 TALL                 PIC S9(9) COMP-5.
       01 C                    PIC S9(9) COMP-5.
       01 R                    PIC S9(9) COMP-5.
       01 K                    PIC S9(9) COMP-5.
       01 V                    COMP-2.
       01 EDITED.
          05 ED-R              PIC ZZ9.
          05 FILLER            PIC X VALUE SPACE.
          05 ED-G              PIC ZZ9.
          05 FILLER            PIC X VALUE SPACE.
          05 ED-B              PIC ZZ9.
       COPY FRAME.
       01 CARD-DECK.
          05 DECK-CARD         OCCURS 1024 TIMES.
             10 DECK-ROW       OCCURS 12 TIMES.
                15 PUNCH       COMP-1 OCCURS 80 TIMES.
       01 DECK-COUNT.
          05 DECK-SIZE         COMP-1.
       01 TITLE-CARD.
          05 TITLE-ROW         OCCURS 12 TIMES.
             10 TITLE-PUNCH    COMP-1 OCCURS 80 TIMES.
       PROCEDURE DIVISION.
       MAIN-LINE.
           INITIALIZE FRAME CARD-DECK TITLE-CARD
           ACCEPT WORLD FROM ARGUMENT-VALUE
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE WIDE = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE TALL = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE FIRST-ROW = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE LAST-ROW = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE CLOCK = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE SCROLL = FUNCTION NUMVAL(ARG)
           ACCEPT ARG FROM ARGUMENT-VALUE
           COMPUTE SEED = FUNCTION NUMVAL(ARG)
           MOVE WIDE TO SCREEN-W
           MOVE TALL TO SCREEN-H

           MOVE "DECK.DAT" TO DECK-NAME
           OPEN INPUT DECK-FILE
           MOVE 1 TO C
           MOVE 0 TO R
           PERFORM UNTIL DECK-STATUS NOT = "00"
               READ DECK-FILE
                   NOT AT END
                       ADD 1 TO R
                       IF R > 12
                           MOVE 1 TO R
                           ADD 1 TO C
                       END-IF
                       PERFORM VARYING K FROM 1 BY 1 UNTIL K > 80
                           MOVE DECK-DIGIT(K) TO PUNCH(C, R, K)
                       END-PERFORM
               END-READ
           END-PERFORM
           CLOSE DECK-FILE
           MOVE C TO DECK-SIZE

           MOVE "TITLE.DAT" TO DECK-NAME
           OPEN INPUT DECK-FILE
           PERFORM VARYING R FROM 1 BY 1 UNTIL R > 12
               READ DECK-FILE END-READ
               PERFORM VARYING K FROM 1 BY 1 UNTIL K > 80
                   MOVE DECK-DIGIT(K) TO TITLE-PUNCH(R, K)
               END-PERFORM
           END-PERFORM
           CLOSE DECK-FILE

      *    Row 1 is the top of the picture. A GPU counts from below.
           PERFORM VARYING ROW-NO FROM FIRST-ROW BY 1
                   UNTIL ROW-NO > LAST-ROW
               PERFORM VARYING COL-NO FROM 1 BY 1 UNTIL COL-NO > WIDE
                   COMPUTE PIXEL-X = COL-NO - 0.5
                   COMPUTE PIXEL-Y = TALL - ROW-NO + 0.5
                   INITIALIZE COLOR-OUT
                   CALL WORLD USING FRAME PIXEL COLOR-OUT CARD-DECK
                                    DECK-COUNT TITLE-CARD
                   MOVE OUT-R TO V
                   PERFORM TO-EIGHT-BITS
                   MOVE K TO ED-R
                   MOVE OUT-G TO V
                   PERFORM TO-EIGHT-BITS
                   MOVE K TO ED-G
                   MOVE OUT-B TO V
                   PERFORM TO-EIGHT-BITS
                   MOVE K TO ED-B
                   DISPLAY EDITED
               END-PERFORM
           END-PERFORM
           STOP RUN.

      * Squeeze any brightness into 0 to 255, dark end first.
       TO-EIGHT-BITS.
           COMPUTE V = FUNCTION MAX(0, V)
           COMPUTE K ROUNDED = 255 * FUNCTION SQRT(V / (1 + V)).
