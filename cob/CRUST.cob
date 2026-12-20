       IDENTIFICATION DIVISION.
       PROGRAM-ID. CRUST.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-7090.
       OBJECT-COMPUTER. YOUR-GPU.
      *----------------------------------------------------------------
      * A world from a number.
      *
      * Everything here hangs off SEED: where the seas are, what colour
      * the rock is, whether the crust has cracked and whether there
      * are rings. The same seed always makes the same planet.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * Where the star is.
       78 SUN-X                VALUE 0.8690.
       78 SUN-Y                VALUE 0.3300.
       78 SUN-Z                VALUE -0.3690.

       LOCAL-STORAGE SECTION.
       COPY SPACE.
       01 GENES.
          05 GENE-NO           COMP-1.
          05 SEA-LEVEL         COMP-1.
          05 ROCK-HUE          COMP-1.
          05 SEA-HUE           COMP-1.
          05 AIR-HUE           COMP-1.
          05 MOLTEN            COMP-1.
          05 CLOUDY            COMP-1.
          05 RING-GENE         COMP-1.
          05 ICE               COMP-1.
          05 ROUGH             COMP-1.
       01 HUE-WORK.
          05 HUE               COMP-1.
          05 HUE-R             COMP-1.
          05 HUE-G             COMP-1.
          05 HUE-B             COMP-1.
       01 AIR.
          05 AIR-R             COMP-1.
          05 AIR-G             COMP-1.
          05 AIR-B             COMP-1.
       01 GROUND.
          05 TURN-C            COMP-1.
          05 TURN-S            COMP-1.
          05 G-X               COMP-1.
          05 G-Y               COMP-1.
          05 G-Z               COMP-1.
          05 S-X               COMP-1.
          05 S-Y               COMP-1.
          05 S-Z               COMP-1.
          05 LAND              COMP-1.
          05 LAND-HERE         COMP-1.
          05 CRACK             COMP-1.
          05 CLOUD             COMP-1.
          05 WARP              COMP-1.
       01 LIGHTING.
          05 NOON               COMP-1.
          05 LIT               COMP-1.
          05 SHEEN             COMP-1.
          05 RIM               COMP-1.
          05 BLEND             COMP-1.
          05 TONE-R            COMP-1.
          05 TONE-G            COMP-1.
          05 TONE-B            COMP-1.
          05 B-HALF            COMP-1.
          05 C-TERM            COMP-1.
          05 DISC              COMP-1.
          05 CLOSEST           COMP-1.
       01 RINGS.
          05 RING-T            COMP-1.
          05 RING-D            COMP-1.
          05 RING-A            COMP-1.
          05 RING-LIT          COMP-1.
       01 STARS.
          05 STAR-U            COMP-1.
          05 STAR-V            COMP-1.
          05 STAR              COMP-1.
       01 HITS.
          05 HIT-KIND          PIC S9(9) COMP-5.
             88 HIT-SPACE      VALUE 0.
             88 HIT-PLANET     VALUE 1.

       LINKAGE SECTION.
       COPY FRAME.

       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           PERFORM READ-THE-GENES
      *    From far off down to a low orbit.
           COMPUTE FX = SCROLL * SCROLL * (3.0 - 2.0 * SCROLL)
           COMPUTE EYE-X = -0.75 + POINTER-X * 0.18 + FX * 0.35
           COMPUTE EYE-Y = 0.62 + POINTER-Y * 0.18 + FX * 0.50
           COMPUTE EYE-Z = -3.55 + FX * 1.75
           COMPUTE AIM-X = -0.62 + FX * 0.45
           COMPUTE AIM-Y = 0.03 + FX * 0.85
           MOVE 0 TO AIM-Z
           MOVE 2.0 TO ZOOM
           PERFORM AIM-CAMERA
           PERFORM FIND-THE-PLANET
           IF HIT-PLANET
               PERFORM PAINT-THE-GROUND
           ELSE
               PERFORM PAINT-THE-STARS
           END-IF
           PERFORM ADD-THE-AIR
           IF RING-GENE > 0.0
               PERFORM ADD-THE-RINGS
           END-IF
           GOBACK.

      *----------------------------------------------------------------
      * From one number, nine
      *----------------------------------------------------------------
       READ-THE-GENES.
           MOVE 1.0 TO GENE-NO
           PERFORM NEXT-GENE
           COMPUTE SEA-LEVEL = 0.36 + 0.22 * HASH-OUT
           PERFORM NEXT-GENE
           MOVE HASH-OUT TO ROCK-HUE
           PERFORM NEXT-GENE
           COMPUTE SEA-HUE = ROCK-HUE + 0.30 + 0.40 * HASH-OUT
           PERFORM NEXT-GENE
           COMPUTE AIR-HUE = SEA-HUE + 0.18 * (HASH-OUT - 0.5)
           PERFORM NEXT-GENE
           COMPUTE MOLTEN = FUNCTION MAX(0.0, HASH-OUT * 2.2 - 0.7)
           PERFORM NEXT-GENE
           COMPUTE CLOUDY = 0.62 - 0.14 * HASH-OUT
           PERFORM NEXT-GENE
           COMPUTE RING-GENE = FUNCTION MAX(0.0, HASH-OUT - 0.45) * 1.8
           PERFORM NEXT-GENE
           COMPUTE ICE = 0.74 + 0.4 * HASH-OUT
           PERFORM NEXT-GENE
           COMPUTE ROUGH = 1.5 + 1.1 * HASH-OUT
           MOVE AIR-HUE TO HUE
           PERFORM MIX-A-HUE
           COMPUTE AIR-R = 0.10 + 0.75 * HUE-R
           COMPUTE AIR-G = 0.16 + 0.75 * HUE-G
           COMPUTE AIR-B = 0.30 + 0.80 * HUE-B.

       NEXT-GENE.
           MOVE SEED TO HX
           COMPUTE HY = FUNCTION INTEGER(SEED / 289.0)
           MOVE GENE-NO TO HZ
           PERFORM HASH-3
           ADD 1 TO GENE-NO.

       MIX-A-HUE.
           COMPUTE HUE-R = 0.5 + 0.5 * FUNCTION COS(6.2831853 * HUE)
           COMPUTE HUE-G = 0.5 + 0.5
                   * FUNCTION COS(6.2831853 * (HUE - 0.333))
           COMPUTE HUE-B = 0.5 + 0.5
                   * FUNCTION COS(6.2831853 * (HUE - 0.667)).

      *----------------------------------------------------------------
      * Geology
      *----------------------------------------------------------------
       FIND-THE-PLANET.
           SET HIT-SPACE TO TRUE
           COMPUTE B-HALF = EYE-X * DIR-X + EYE-Y * DIR-Y
                            + EYE-Z * DIR-Z
           COMPUTE C-TERM = EYE-X ** 2 + EYE-Y ** 2 + EYE-Z ** 2 - 1.0
           COMPUTE DISC = B-HALF * B-HALF - C-TERM
           COMPUTE CLOSEST = FUNCTION SQRT(FUNCTION MAX(0.0,
                             1.0 - DISC))
           MOVE 1000.0 TO RAY-T
           IF DISC > 0 AND B-HALF < 0
               COMPUTE RAY-T = 0.0 - B-HALF - FUNCTION SQRT(DISC)
               SET HIT-PLANET TO TRUE
           END-IF.

      * Height of the ground at (S-X, S-Y, S-Z), a point on the sphere.
       RAISE-THE-LAND.
           COMPUTE NX = S-X * 1.7 + SEED * 3.1
           COMPUTE NY = S-Y * 1.7 + 11.0
           COMPUTE NZ = S-Z * 1.7 + SEED * 1.7
           MOVE 3 TO OCTAVES
           PERFORM FBM-3
           MOVE FBM-OUT TO WARP
           COMPUTE NX = S-X * ROUGH + WARP * 1.5 + SEED * 1.3
           COMPUTE NY = S-Y * ROUGH - WARP * 1.1 + 5.0
           COMPUTE NZ = S-Z * ROUGH + WARP * 0.8 + SEED * 2.3
           MOVE 7 TO OCTAVES
           PERFORM FBM-3
           COMPUTE LAND = FBM-OUT * 1.02 + (WARP - 0.44) * 0.30.

       PAINT-THE-GROUND.
           COMPUTE N-X = EYE-X + DIR-X * RAY-T
           COMPUTE N-Y = EYE-Y + DIR-Y * RAY-T
           COMPUTE N-Z = EYE-Z + DIR-Z * RAY-T
           MOVE NORMAL-VECTOR TO HIT-POINT
      *    The planet turns. Find the same spot on yesterday's map.
           COMPUTE TURN-C = FUNCTION COS(CLOCK * 0.018 + SEED)
           COMPUTE TURN-S = FUNCTION SIN(CLOCK * 0.018 + SEED)
           COMPUTE G-X = N-X * TURN-C - N-Z * TURN-S
           MOVE N-Y TO G-Y
           COMPUTE G-Z = N-X * TURN-S + N-Z * TURN-C
           MOVE G-X TO S-X
           MOVE G-Y TO S-Y
           MOVE G-Z TO S-Z
           PERFORM RAISE-THE-LAND
           MOVE LAND TO LAND-HERE

      *    How bright is the day here? Look a little way sunward: if the
      *    ground rises, this slope is in shade.
           COMPUTE NOON = H-X * SUN-X + H-Y * SUN-Y + H-Z * SUN-Z
           COMPUTE S-X = G-X + 0.012 * (SUN-X * TURN-C - SUN-Z * TURN-S)
           COMPUTE S-Y = G-Y + 0.012 * SUN-Y
           COMPUTE S-Z = G-Z + 0.012 * (SUN-X * TURN-S + SUN-Z * TURN-C)
           PERFORM RAISE-THE-LAND
           MOVE 0 TO LIT
           IF LAND-HERE > SEA-LEVEL
               COMPUTE LIT = (LAND-HERE - LAND) * 9.0
           END-IF
           COMPUTE LIT = FUNCTION MAX(0.0, NOON * 1.1 + 0.04
                         + FUNCTION MAX(-0.6, FUNCTION MIN(0.5, LIT))
                         * FUNCTION MAX(0.0,
                           FUNCTION MIN(1.0, NOON * 3.0 + 0.3)))

           IF LAND-HERE < SEA-LEVEL
               PERFORM FILL-THE-SEA
           ELSE
               PERFORM COLOUR-THE-LAND
           END-IF
      *    Poles.
           COMPUTE SX = FUNCTION ABS(G-Y) + (LAND-HERE - 0.5) * 0.5
           COMPUTE EDGE-LO = ICE
           COMPUTE EDGE-HI = ICE + 0.05
           PERFORM SMOOTH-STEP
           COMPUTE TONE-R = TONE-R + (0.80 - TONE-R) * SMOOTH-OUT
           COMPUTE TONE-G = TONE-G + (0.88 - TONE-G) * SMOOTH-OUT
           COMPUTE TONE-B = TONE-B + (0.96 - TONE-B) * SMOOTH-OUT
           COMPUTE SHEEN = SHEEN * (1.0 - SMOOTH-OUT)
           COMPUTE OUT-R = TONE-R * LIT * 1.50 + SHEEN * 1.3
           COMPUTE OUT-G = TONE-G * LIT * 1.42 + SHEEN * 1.15
           COMPUTE OUT-B = TONE-B * LIT * 1.34 + SHEEN * 0.95
           IF MOLTEN > 0.0
               PERFORM CRACK-THE-CRUST
           END-IF
           PERFORM ADD-THE-CLOUDS.

       FILL-THE-SEA.
           MOVE SEA-HUE TO HUE
           PERFORM MIX-A-HUE
           COMPUTE BLEND = FUNCTION EXP((LAND-HERE - SEA-LEVEL) * 34.0)
           COMPUTE TONE-R = 0.010 + HUE-R * (0.035 + 0.34 * BLEND)
           COMPUTE TONE-G = 0.018 + HUE-G * (0.045 + 0.40 * BLEND)
           COMPUTE TONE-B = 0.040 + HUE-B * (0.085 + 0.42 * BLEND)
      *    The star's reflection.
           COMPUTE HX = SUN-X - DIR-X
           COMPUTE HY = SUN-Y - DIR-Y
           COMPUTE HZ = SUN-Z - DIR-Z
           COMPUTE LEN = FUNCTION SQRT(HX ** 2 + HY ** 2 + HZ ** 2)
           COMPUTE SHEEN = FUNCTION MAX(0.0, (HX * H-X + HY * H-Y
                           + HZ * H-Z) / LEN)
           COMPUTE SHEEN = 0.55 * SHEEN ** 70 + 0.9 * SHEEN ** 700
           IF NOON < 0
               MOVE 0 TO SHEEN
           END-IF.

       COLOUR-THE-LAND.
           MOVE 0 TO SHEEN
           COMPUTE BLEND = FUNCTION MIN(1.0,
                           (LAND-HERE - SEA-LEVEL) * 4.6)
           COMPUTE HUE = ROCK-HUE + 0.16 * BLEND
           PERFORM MIX-A-HUE
           COMPUTE FX = 0.20 - 0.09 * BLEND
           COMPUTE TONE-R = FX + (0.06 + 0.34 * (1.0 - BLEND)) * HUE-R
           COMPUTE TONE-G = FX * 0.82
                            + (0.05 + 0.26 * (1.0 - BLEND)) * HUE-G
           COMPUTE TONE-B = FX * 0.62
                            + (0.05 + 0.20 * (1.0 - BLEND)) * HUE-B
           COMPUTE FX = FUNCTION MAX(0.0, BLEND - 0.62) * 1.7
           COMPUTE TONE-R = TONE-R + FX * (0.82 - TONE-R)
           COMPUTE TONE-G = TONE-G + FX * (0.82 - TONE-G)
           COMPUTE TONE-B = TONE-B + FX * (0.84 - TONE-B).

      * Where the crust has split, what is underneath shows. You see it
      * best at night.
       CRACK-THE-CRUST.
           COMPUTE NX = G-X * 3.3 + WARP * 1.6 + SEED
           COMPUTE NY = G-Y * 3.3 + WARP * 1.2
           COMPUTE NZ = G-Z * 3.3 - WARP * 1.4
           MOVE 5 TO OCTAVES
           PERFORM FBM-3
           COMPUTE CRACK = 1.0 - FUNCTION ABS(FBM-OUT - 0.485) * 2.0
           COMPUTE CRACK = FUNCTION MAX(0.0, CRACK)
           COMPUTE BLEND = CRACK ** 26 * 0.55 + CRACK ** 110 * 1.9
           IF LAND-HERE < SEA-LEVEL
               COMPUTE BLEND = BLEND * 0.12
           END-IF
           COMPUTE BLEND = BLEND * MOLTEN
                   * (1.0 - 0.86 * FUNCTION MIN(1.0, LIT * 2.0))
           COMPUTE OUT-R = OUT-R + BLEND * 3.4
           COMPUTE OUT-G = OUT-G + BLEND * 0.85 * (0.4 + CRACK ** 60)
           COMPUTE OUT-B = OUT-B + BLEND * 0.10.

       ADD-THE-CLOUDS.
           COMPUTE FX = CLOCK * 0.004
           COMPUTE NX = G-X * 2.3 + WARP * 1.1 + FX + SEED * 5.0
           COMPUTE NY = G-Y * 4.4
           COMPUTE NZ = G-Z * 2.3 - WARP * 0.9 + FX
           MOVE 6 TO OCTAVES
           PERFORM FBM-3
           COMPUTE EDGE-LO = CLOUDY
           COMPUTE EDGE-HI = CLOUDY + 0.22
           MOVE FBM-OUT TO SX
           PERFORM SMOOTH-STEP
           COMPUTE CLOUD = SMOOTH-OUT * 0.90
           COMPUTE BLEND = FUNCTION MAX(0.0, NOON * 1.15 + 0.08)
           COMPUTE OUT-R = OUT-R + CLOUD * (BLEND * 0.90 - OUT-R)
           COMPUTE OUT-G = OUT-G + CLOUD * (BLEND * 0.88 - OUT-G)
           COMPUTE OUT-B = OUT-B + CLOUD * (BLEND * 0.90 - OUT-B).

      *----------------------------------------------------------------
      * Air, rings and stars
      *----------------------------------------------------------------
       ADD-THE-AIR.
           IF HIT-PLANET
               COMPUTE FACING = FUNCTION MAX(0.0, 0.0 - DIR-X * H-X
                                - DIR-Y * H-Y - DIR-Z * H-Z)
               COMPUTE RIM = (1.0 - FACING) ** 3 * 0.95 + 0.05
               COMPUTE LIT = FUNCTION MAX(0.0, NOON + 0.20) * 1.2
           ELSE
               IF B-HALF > 0
                   EXIT PARAGRAPH
               END-IF
      *        Just past the edge, the air itself is lit.
               COMPUTE RIM = FUNCTION EXP((1.0 - CLOSEST) * 17.0)
                             * 0.85
               COMPUTE H-X = (EYE-X - DIR-X * B-HALF) / CLOSEST
               COMPUTE H-Y = (EYE-Y - DIR-Y * B-HALF) / CLOSEST
               COMPUTE H-Z = (EYE-Z - DIR-Z * B-HALF) / CLOSEST
               COMPUTE NOON = H-X * SUN-X + H-Y * SUN-Y + H-Z * SUN-Z
               COMPUTE LIT = FUNCTION MAX(0.0, NOON + 0.30) * 1.1
           END-IF
           COMPUTE OUT-R = OUT-R * (1.0 - RIM * 0.5)
                           + RIM * LIT * AIR-R * 1.5
           COMPUTE OUT-G = OUT-G * (1.0 - RIM * 0.5)
                           + RIM * LIT * AIR-G * 1.5
           COMPUTE OUT-B = OUT-B * (1.0 - RIM * 0.5)
                           + RIM * LIT * AIR-B * 1.5
      *    Sunset happens along a line, and it is always orange.
           COMPUTE FX = FUNCTION EXP(NOON * NOON * -60.0) * RIM
           COMPUTE OUT-R = OUT-R + FX * 0.55
           COMPUTE OUT-G = OUT-G + FX * 0.20
           COMPUTE OUT-B = OUT-B + FX * 0.05.

       ADD-THE-RINGS.
      *    The plane of the rings leans towards us.
           COMPUTE FACING = DIR-X * 0.26 + DIR-Y * 0.93 - DIR-Z * 0.26
           COMPUTE RING-T = 0.0 - (EYE-X * 0.26 + EYE-Y * 0.93
                            - EYE-Z * 0.26) / FACING
           IF RING-T < 0 OR RING-T > RAY-T
               EXIT PARAGRAPH
           END-IF
           COMPUTE P-X = EYE-X + DIR-X * RING-T
           COMPUTE P-Y = EYE-Y + DIR-Y * RING-T
           COMPUTE P-Z = EYE-Z + DIR-Z * RING-T
           COMPUTE RING-D = FUNCTION SQRT(P-X ** 2 + P-Y ** 2
                                          + P-Z ** 2)
           IF RING-D < 1.32 OR RING-D > 2.25
               EXIT PARAGRAPH
           END-IF
           COMPUTE NX = RING-D * 34.0
           COMPUTE NY = SEED + 0.5
           MOVE 1.0 TO NZ
           MOVE 4 TO OCTAVES
           PERFORM FBM-2
           COMPUTE RING-A = FUNCTION MAX(0.0, FBM-OUT * 2.2 - 0.62)
           COMPUTE RING-A = RING-A * FUNCTION MIN(1.0,
                            (RING-D - 1.32) * 14.0)
                          * FUNCTION MIN(1.0, (2.25 - RING-D) * 6.0)
                          * FUNCTION MIN(1.0, RING-GENE * 2.2)
           COMPUTE RING-A = FUNCTION MIN(0.92, RING-A)
      *    The planet throws a long shadow across them.
           COMPUTE B-HALF = P-X * SUN-X + P-Y * SUN-Y + P-Z * SUN-Z
           COMPUTE C-TERM = RING-D * RING-D - B-HALF * B-HALF
           MOVE 1.0 TO RING-LIT
           IF B-HALF < 0
               COMPUTE RING-LIT = FUNCTION MAX(0.03,
                   FUNCTION MIN(1.0, (C-TERM - 0.94) * 9.0))
           END-IF
           MOVE ROCK-HUE TO HUE
           PERFORM MIX-A-HUE
           COMPUTE RING-LIT = RING-LIT * (0.45 + 0.75 * FBM-OUT)
           COMPUTE OUT-R = OUT-R + RING-A * (RING-LIT
                           * (0.78 + 0.30 * HUE-R) - OUT-R)
           COMPUTE OUT-G = OUT-G + RING-A * (RING-LIT
                           * (0.68 + 0.26 * HUE-G) - OUT-G)
           COMPUTE OUT-B = OUT-B + RING-A * (RING-LIT
                           * (0.58 + 0.26 * HUE-B) - OUT-B).

       PAINT-THE-STARS.
           PERFORM VARYING TAP-NO FROM 1 BY 1 UNTIL TAP-NO > 2
               COMPUTE STAR-U = LENS-U * (22.0 + 17.0 * TAP-NO) + SEED
               COMPUTE STAR-V = LENS-V * (22.0 + 17.0 * TAP-NO)
               COMPUTE HX = FUNCTION INTEGER(STAR-U)
               COMPUTE HY = FUNCTION INTEGER(STAR-V)
               COMPUTE HZ = TAP-NO * 5.0
               COMPUTE STAR-U = STAR-U - HX - 0.5
               COMPUTE STAR-V = STAR-V - HY - 0.5
               PERFORM HASH-3
               IF HASH-OUT > 0.80
                   PERFORM HASH-AGAIN
                   COMPUTE STAR-U = STAR-U + (HX - 0.5) * 0.6
                   COMPUTE STAR-V = STAR-V + (HY - 0.5) * 0.6
                   COMPUTE STAR = FUNCTION EXP(-420.0 * (STAR-U ** 2
                                  + STAR-V ** 2)) * (HASH-OUT - 0.79)
                                  * 7.0
                   COMPUTE OUT-R = OUT-R + STAR * (0.8 + 0.4
                                   * HZ)
                   COMPUTE OUT-G = OUT-G + STAR * 0.92
                   COMPUTE OUT-B = OUT-B + STAR * (1.2 - 0.4
                                   * HZ)
               END-IF
           END-PERFORM
      *    And the dust between them, faintly.
           COMPUTE NX = LENS-U * 0.9 + SEED * 2.0
           COMPUTE NY = LENS-V * 0.9 + LENS-U * 0.5
           MOVE 9.0 TO NZ
           MOVE 5 TO OCTAVES
           PERFORM FBM-2
           COMPUTE FX = FUNCTION MAX(0.0, FBM-OUT - 0.40)
           COMPUTE FX = FX * FX * 1.1
           COMPUTE OUT-R = OUT-R + FX * (0.35 + 0.5 * AIR-R) + 0.0015
           COMPUTE OUT-G = OUT-G + FX * (0.18 + 0.5 * AIR-G) + 0.0020
           COMPUTE OUT-B = OUT-B + FX * (0.42 + 0.5 * AIR-B) + 0.0045.

       COPY OPTICS.
