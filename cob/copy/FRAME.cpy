      * What the page tells every program, once per frame, and where a
      * program puts its answer. On a GPU these are uniforms, the
      * fragment coordinate and the output colour.
       01 FRAME.
          05 SCREEN-W        COMP-1.
          05 SCREEN-H        COMP-1.
          05 CLOCK           COMP-1.
          05 SCROLL          COMP-1.
          05 POINTER-X       COMP-1.
          05 POINTER-Y       COMP-1.
          05 SEED            COMP-1.
          05 NIGHT           COMP-1.
          05 SHIFT-X         COMP-1.
          05 SHIFT-Y         COMP-1.
       01 PIXEL.
          05 PIXEL-X         COMP-1.
          05 PIXEL-Y         COMP-1.
       01 COLOR-OUT.
          05 OUT-R           COMP-1.
          05 OUT-G           COMP-1.
          05 OUT-B           COMP-1.
