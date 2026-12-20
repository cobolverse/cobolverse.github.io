      *----------------------------------------------------------------
      * Optics. Paragraphs every world shares. A paragraph nobody
      * performs never reaches the GPU.
      *----------------------------------------------------------------
       AIM-CAMERA.
           COMPUTE FW-X = AIM-X - EYE-X
           COMPUTE FW-Y = AIM-Y - EYE-Y
           COMPUTE FW-Z = AIM-Z - EYE-Z
           COMPUTE LEN = FUNCTION SQRT(FW-X ** 2 + FW-Y ** 2
                                       + FW-Z ** 2)
           DIVIDE LEN INTO FW-X FW-Y FW-Z
           COMPUTE LEN = FUNCTION SQRT(FW-X ** 2 + FW-Z ** 2)
           COMPUTE RT-X = FW-Z / LEN
           COMPUTE RT-Z = - FW-X / LEN
           COMPUTE UP-X = FW-Y * RT-Z
           COMPUTE UP-Y = FW-Z * RT-X - FW-X * RT-Z
           COMPUTE UP-Z = - FW-Y * RT-X
      *    A phone held upright gets a taller picture, not a thinner one.
           COMPUTE LENS-SPAN = FUNCTION MIN(SCREEN-H,
                                            SCREEN-W * 1.15)
      *    SHIFT slides the film behind the lens, to leave room for text.
           COMPUTE LENS-U = (2 * PIXEL-X - SCREEN-W) / LENS-SPAN
                            - SHIFT-X
           COMPUTE LENS-V = (2 * PIXEL-Y - SCREEN-H) / LENS-SPAN
                            - SHIFT-Y
           COMPUTE DIR-X = FW-X * ZOOM + RT-X * LENS-U + UP-X * LENS-V
           COMPUTE DIR-Y = FW-Y * ZOOM + UP-Y * LENS-V
           COMPUTE DIR-Z = FW-Z * ZOOM + RT-Z * LENS-U + UP-Z * LENS-V
           COMPUTE LEN = FUNCTION SQRT(DIR-X ** 2 + DIR-Y ** 2
                                       + DIR-Z ** 2)
           DIVIDE LEN INTO DIR-X DIR-Y DIR-Z.

      * Interleaved gradient noise, so banding turns into fine grain.
       MAKE-DITHER.
           COMPUTE DITHER = 0.06711056 * PIXEL-X + 0.00583715 * PIXEL-Y
           COMPUTE DITHER = 52.9829189
                            * (DITHER - FUNCTION INTEGER(DITHER))
           COMPUTE DITHER = DITHER - FUNCTION INTEGER(DITHER).

       SMOOTH-STEP.
           COMPUTE SMOOTH-OUT = (SX - EDGE-LO) / (EDGE-HI - EDGE-LO)
           COMPUTE SMOOTH-OUT = FUNCTION MAX(0.0,
                                FUNCTION MIN(1.0, SMOOTH-OUT))
           COMPUTE SMOOTH-OUT = SMOOTH-OUT * SMOOTH-OUT
                                * (3.0 - 2.0 * SMOOTH-OUT).

      * A random number for the lattice point (HX, HY, HZ), which must be
      * whole numbers. Nothing here ever gets past 3 million, so single
      * precision, double precision and decimal all agree on it exactly.
      * That is why a seed means the same thing on every machine.
       HASH-3.
           COMPUTE HD = HX - 289.0 * FUNCTION INTEGER(HX / 289.0)
           COMPUTE HD = (34.0 * HD + 1.0) * HD + HY
           COMPUTE HD = HD - 289.0 * FUNCTION INTEGER(HD / 289.0)
           COMPUTE HD = (34.0 * HD + 1.0) * HD + HZ
           COMPUTE HD = HD - 289.0 * FUNCTION INTEGER(HD / 289.0)
           COMPUTE HD = (34.0 * HD + 1.0) * HD
           COMPUTE HD = HD - 289.0 * FUNCTION INTEGER(HD / 289.0)
           COMPUTE HASH-OUT = (HD + 0.5) / 289.0.

      * Three more from the same draw, for when one is not enough.
       HASH-AGAIN.
           COMPUTE HX = HD * 0.381966
           COMPUTE HX = HX - FUNCTION INTEGER(HX)
           COMPUTE HY = HD * 0.7548777
           COMPUTE HY = HY - FUNCTION INTEGER(HY)
           COMPUTE HZ = HD * 0.5698403
           COMPUTE HZ = HZ - FUNCTION INTEGER(HZ).

      * Smooth noise between 0 and 1 at (NX, NY, NZ).
       NOISE-3.
           COMPUTE IX = FUNCTION INTEGER(NX)
           COMPUTE IY = FUNCTION INTEGER(NY)
           COMPUTE IZ = FUNCTION INTEGER(NZ)
           COMPUTE FX = NX - IX
           COMPUTE FY = NY - IY
           COMPUTE FZ = NZ - IZ
           COMPUTE FX = FX * FX * (3.0 - 2.0 * FX)
           COMPUTE FY = FY * FY * (3.0 - 2.0 * FY)
           COMPUTE FZ = FZ * FZ * (3.0 - 2.0 * FZ)
           PERFORM NOISE-SLAB
           MOVE NOISE-OUT TO NLO
           ADD 1 TO IZ
           PERFORM NOISE-SLAB
           COMPUTE NOISE-OUT = NLO + (NOISE-OUT - NLO) * FZ.

       NOISE-SLAB.
           MOVE IX TO HX
           MOVE IY TO HY
           MOVE IZ TO HZ
           PERFORM HASH-3
           MOVE HASH-OUT TO N00
           COMPUTE HX = IX + 1.0
           MOVE IY TO HY
           MOVE IZ TO HZ
           PERFORM HASH-3
           MOVE HASH-OUT TO N10
           MOVE IX TO HX
           COMPUTE HY = IY + 1.0
           MOVE IZ TO HZ
           PERFORM HASH-3
           MOVE HASH-OUT TO N01
           COMPUTE HX = IX + 1.0
           COMPUTE HY = IY + 1.0
           MOVE IZ TO HZ
           PERFORM HASH-3
           MOVE HASH-OUT TO N11
           COMPUTE N00 = N00 + (N10 - N00) * FX
           COMPUTE N01 = N01 + (N11 - N01) * FX
           COMPUTE NOISE-OUT = N00 + (N01 - N00) * FY.

      * The same on a plane: half the work when NZ does not move.
       NOISE-2.
           COMPUTE IX = FUNCTION INTEGER(NX)
           COMPUTE IY = FUNCTION INTEGER(NY)
           MOVE NZ TO IZ
           COMPUTE FX = NX - IX
           COMPUTE FY = NY - IY
           COMPUTE FX = FX * FX * (3.0 - 2.0 * FX)
           COMPUTE FY = FY * FY * (3.0 - 2.0 * FY)
           PERFORM NOISE-SLAB.

      * Several octaves of it, each half as big and half as strong.
       FBM-3.
           MOVE 0 TO FBM-OUT
           MOVE 0.5 TO FBM-GAIN
           PERFORM VARYING OCTAVE-NO FROM 1 BY 1
                   UNTIL OCTAVE-NO > OCTAVES
               PERFORM NOISE-3
               COMPUTE FBM-OUT = FBM-OUT + NOISE-OUT * FBM-GAIN
               COMPUTE FBM-GAIN = FBM-GAIN * 0.5
               COMPUTE NX = NX * 2.03 + 17.1
               COMPUTE NY = NY * 2.01 + 9.2
               COMPUTE NZ = NZ * 2.02 + 3.7
           END-PERFORM.

       FBM-2.
           MOVE 0 TO FBM-OUT
           MOVE 0.5 TO FBM-GAIN
           PERFORM VARYING OCTAVE-NO FROM 1 BY 1
                   UNTIL OCTAVE-NO > OCTAVES
               PERFORM NOISE-2
               COMPUTE FBM-OUT = FBM-OUT + NOISE-OUT * FBM-GAIN
               COMPUTE FBM-GAIN = FBM-GAIN * 0.5
               COMPUTE FX = NX * 1.62 - NY * 1.18 + 17.1
               COMPUTE NY = NX * 1.18 + NY * 1.62 + 9.2
               MOVE FX TO NX
               ADD 7.0 TO NZ
           END-PERFORM.
