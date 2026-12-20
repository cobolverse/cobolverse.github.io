      * The furniture of a ray: where the eye is, where it looks, where
      * the ray has got to, and scratch for the noise.
       01 EYE.
          05 EYE-X           COMP-1.
          05 EYE-Y           COMP-1.
          05 EYE-Z           COMP-1.
       01 AIM.
          05 AIM-X           COMP-1.
          05 AIM-Y           COMP-1.
          05 AIM-Z           COMP-1.
       01 LENS.
          05 ZOOM            COMP-1 VALUE 1.6.
          05 LENS-U          COMP-1.
          05 LENS-V          COMP-1.
          05 LENS-SPAN       COMP-1.
       01 FORWARD-AXIS.
          05 FW-X            COMP-1.
          05 FW-Y            COMP-1.
          05 FW-Z            COMP-1.
       01 RIGHT-AXIS.
          05 RT-X            COMP-1.
          05 RT-Z            COMP-1.
       01 UP-AXIS.
          05 UP-X            COMP-1.
          05 UP-Y            COMP-1.
          05 UP-Z            COMP-1.
       01 DIRECTION.
          05 DIR-X           COMP-1.
          05 DIR-Y           COMP-1.
          05 DIR-Z           COMP-1.
       01 POINT-AT.
          05 P-X             COMP-1.
          05 P-Y             COMP-1.
          05 P-Z             COMP-1.
       01 HIT-POINT.
          05 H-X             COMP-1.
          05 H-Y             COMP-1.
          05 H-Z             COMP-1.
       01 NORMAL-VECTOR.
          05 N-X             COMP-1.
          05 N-Y             COMP-1.
          05 N-Z             COMP-1.
       01 MARCH.
          05 RAY-T           COMP-1.
          05 RAY-END         COMP-1.
          05 DIST            COMP-1.
          05 DITHER          COMP-1.
          05 FACING          COMP-1.
          05 LEN             COMP-1.
          05 STEP-NO         PIC S9(9) COMP-5.
          05 TAP-NO          PIC S9(9) COMP-5.
       01 NOISE-WORK.
          05 NX              COMP-1.
          05 NY              COMP-1.
          05 NZ              COMP-1.
          05 NOISE-OUT       COMP-1.
          05 FBM-OUT         COMP-1.
          05 FBM-GAIN        COMP-1.
          05 OCTAVE-NO       PIC S9(9) COMP-5.
          05 OCTAVES         PIC S9(9) COMP-5 VALUE 4.
          05 IX              COMP-1.
          05 IY              COMP-1.
          05 IZ              COMP-1.
          05 FX              COMP-1.
          05 FY              COMP-1.
          05 FZ              COMP-1.
          05 HX              COMP-1.
          05 HY              COMP-1.
          05 HZ              COMP-1.
          05 HD              COMP-1.
          05 HASH-OUT        COMP-1.
          05 N00             COMP-1.
          05 N10             COMP-1.
          05 N01             COMP-1.
          05 N11             COMP-1.
          05 NLO             COMP-1.
       01 SMOOTH-WORK.
          05 EDGE-LO         COMP-1.
          05 EDGE-HI         COMP-1.
          05 SX              COMP-1.
          05 SMOOTH-OUT      COMP-1.
