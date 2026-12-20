      * A finished picture, handed from one program to the next.
      * COPY PICTURE REPLACING ==PIC-IN== BY ==your name== and so on.
       01 PIC-IN.
          05 PIC-ROW           OCCURS 4096 TIMES.
             10 PIC-COL        OCCURS 4096 TIMES.
                15 PIC-R       COMP-1.
                15 PIC-G       COMP-1.
                15 PIC-B       COMP-1.
