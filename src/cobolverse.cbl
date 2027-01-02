>>SOURCE FORMAT IS FREE
*> ===================================================================
*>  COBOLVERSE.CBL builds cobolverse.github.io and the picture at the
*>  top of github.com/cobolverse.
*>
*>  Every night a GitHub Action asks the API for each project's numbers
*>  (tools/fetch-stats.sh), and this program, compiled with GnuCOBOL,
*>  writes:
*>
*>    dist/banner.svg     a 3270 terminal: the VTAM logon screen, then
*>                        the application menu with tonight's numbers
*>    dist/catalog.json   the catalog the site's terminal reads
*>    dist/index.html     the site's page, with the catalog in plain
*>                        HTML for anyone who doesn't speak 3270
*>
*>  Inputs: data/projects.dat, build/stats.dat, art/*, site/*, fonts/*.
*>  An organisation's home page is now a batch job. Nobody is surprised.
*> ===================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. COBOLVERSE.

ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT IN-FILE  ASSIGN TO WS-IN-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-IN-STATUS.
    SELECT TPL-FILE ASSIGN TO WS-TPL-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-TPL-STATUS.
    SELECT OUT-FILE ASSIGN TO WS-OUT-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-OUT-STATUS.

DATA DIVISION.
FILE SECTION.
FD  IN-FILE
    RECORD VARYING IN SIZE FROM 0 TO 4000 CHARACTERS
    DEPENDING ON WS-IN-LEN.
01  IN-REC                  PIC X(4000).
FD  TPL-FILE
    RECORD VARYING IN SIZE FROM 0 TO 4000 CHARACTERS
    DEPENDING ON WS-TPL-LEN.
01  TPL-REC                 PIC X(4000).
FD  OUT-FILE.
01  OUT-REC                 PIC X(16000).

WORKING-STORAGE SECTION.
*> ---- files ----------------------------------------------------------
01  WS-IN-PATH              PIC X(100).
01  WS-TPL-PATH             PIC X(100).
01  WS-OUT-PATH             PIC X(100).
01  WS-IN-STATUS            PIC XX.
01  WS-TPL-STATUS           PIC XX.
01  WS-OUT-STATUS           PIC XX.
01  WS-IN-LEN               PIC 9(5) COMP.
01  WS-TPL-LEN              PIC 9(5) COMP.
01  WS-EOF                  PIC X.
    88  AT-EOF              VALUE "Y".
01  WS-TPL-EOF              PIC X.
    88  TPL-AT-EOF          VALUE "Y".
01  WS-FILES-WRITTEN        PIC 99 VALUE 0.

*> ---- the output line, built with STRING ... WITH POINTER ---------------
01  WS-LINE                 PIC X(16000).
01  WS-LP                   PIC 9(5) COMP.

*> ---- the font, base64, for @font-face ---------------------------------
01  WS-FONT                 PIC X(12000).
01  WS-FONT-LEN             PIC 9(5) COMP VALUE 0.

*> ---- projects ----------------------------------------------------------
01  WS-PCOUNT               PIC 999 VALUE 0.
01  WS-PROJECTS.
    05  PRJ OCCURS 300 TIMES.
        10  P-REPO          PIC X(20).
        10  P-OWNER         PIC X(20).
        10  P-NAME          PIC X(8).
        10  P-MENU          PIC X(34).
        10  P-CARD          PIC X(65).
        10  P-DESC          PIC X(400).
        10  P-STARS         PIC 9(7).
        10  P-COMMITS       PIC 9(7).
        10  P-PUSHED        PIC X(10).
        10  P-LANG          PIC X(12).
        10  P-CI            PIC X(10).
        10  P-KB            PIC 9(7).
        10  P-PAGES         PIC X.
        10  P-HAS-STATS     PIC X.
01  WS-I                    PIC 999.
01  WS-J                    PIC 999.
01  WS-F-REPO               PIC X(40).
01  WS-F-STARS              PIC X(10).
01  WS-F-COMMITS            PIC X(10).
01  WS-F-PUSHED             PIC X(12).
01  WS-F-LANG               PIC X(20).
01  WS-F-CI                 PIC X(12).
01  WS-F-KB                 PIC X(10).
01  WS-F-PAGES              PIC X(4).
01  WS-F-OWNER              PIC X(40).
01  WS-F-NAME               PIC X(40).
01  WS-F-MENU               PIC X(100).
01  WS-F-CARD               PIC X(200).
01  WS-F-DESC               PIC X(1000).
01  WS-F-NAME-LEN           PIC 9(4).
01  WS-F-MENU-LEN           PIC 9(4).
01  WS-F-CARD-LEN           PIC 9(4).
01  WS-F-DESC-LEN           PIC 9(4).

*> ---- totals, and the tokens that templates can use ---------------------
01  WS-TOT-COMMITS          PIC 9(9) VALUE 0.
01  WS-TOT-STARS            PIC 9(9) VALUE 0.
01  WS-TOT-KB               PIC 9(9) VALUE 0.
01  WS-TOT-GREEN            PIC 999 VALUE 0.
01  WS-NOW                  PIC X(21).
01  WS-YEAR                 PIC 9(4).
01  WS-AGE                  PIC 9(3).
01  WS-KV-COUNT             PIC 999 VALUE 0.
01  WS-KV-TABLE.
    05  KV OCCURS 120 TIMES.
        10  KV-NAME         PIC X(12).
        10  KV-VAL          PIC X(60).
        10  KV-LEN          PIC 99.
01  WS-KN                   PIC X(12).
01  WS-KVAL                 PIC X(60).
01  WS-NN                   PIC 99.
01  WS-COMMITS-ED           PIC ZZZ,ZZ9.

*> ---- text scratch: substitution, escaping, number formatting ----------
01  WS-S                    PIC X(4000).
01  WS-SL                   PIC 9(5) COMP.
01  WS-R                    PIC X(4000).
01  WS-RL                   PIC 9(5) COMP.
01  WS-E                    PIC X(4000).
01  WS-EL                   PIC 9(5) COMP.
01  WS-CC                   PIC 9(5) COMP.
01  WS-K                    PIC 9(5) COMP.
01  WS-K2                   PIC 9(5) COMP.
01  WS-NAME-LEN             PIC 9(5) COMP.
01  WS-FOUND                PIC X.
01  WS-D                    PIC S9(6)V999.
01  WS-DE                   PIC -(6)9.999.
01  WS-N                    PIC S9(9).
01  WS-NE                   PIC -(9)9.
01  WS-NC                   PIC ZZZ,ZZZ,ZZ9.
01  WS-F                    PIC X(20).
01  WS-FL                   PIC 99.
01  WS-URL                  PIC X(120).
01  WS-SITE                 PIC X(120).
01  WS-RC                   PIC XX.
01  WS-COMMA                PIC X.

*> ---- the 3270 screen -----------------------------------------------------
*> 80 columns of 8.64 (the font's advance at 16px), rows 20 apart.
01  WS-SCENE                PIC X.
01  WS-CUR-SCENE            PIC X VALUE SPACE.
01  WS-ROW                  PIC 99.
01  WS-COL                  PIC 99.
01  WS-CLR                  PIC X.
01  WS-MODE                 PIC X.
01  WS-CURSOR-MS            PIC 9(6) VALUE 0.
01  WS-SCENE-MS             PIC 9(6) VALUE 0.
01  WS-MS                   PIC 9(6).
01  WS-X                    PIC 9(4)V999.
01  WS-Y                    PIC 9(4)V999.
01  WS-W                    PIC 9(4)V999.
01  CHAR-W                  PIC 9V99 VALUE 8.64.
01  TYPE-MS                 PIC 999 VALUE 60.

PROCEDURE DIVISION.
MAIN-LINE.
    MOVE FUNCTION CURRENT-DATE TO WS-NOW
    PERFORM LOAD-FONT
    PERFORM LOAD-PROJECTS
    PERFORM LOAD-STATS
    PERFORM SET-TOKENS

    MOVE "art/banner.svg.in" TO WS-TPL-PATH
    MOVE "dist/banner.svg" TO WS-OUT-PATH
    PERFORM COPY-TEMPLATE

    MOVE "site/index.html.in" TO WS-TPL-PATH
    MOVE "dist/index.html" TO WS-OUT-PATH
    PERFORM COPY-TEMPLATE

    PERFORM WRITE-CATALOG

    MOVE WS-TOT-KB TO WS-NC
    DISPLAY "cobolverse: wrote " WS-FILES-WRITTEN " files to dist/ ("
        WS-PCOUNT " projects, " FUNCTION TRIM(WS-NC) " KB, "
        WS-TOT-GREEN " CI green). RC=0000"
    MOVE 0 TO RETURN-CODE
    STOP RUN.

*> ===================================================================
*>  Input
*> ===================================================================
OPEN-INPUT.
    OPEN INPUT IN-FILE
    IF WS-IN-STATUS NOT = "00"
        DISPLAY "cobolverse: cannot open " FUNCTION TRIM(WS-IN-PATH)
            " (file status " WS-IN-STATUS "). Run it from the repository root;"
            " build/stats.dat comes from tools/fetch-stats.sh (OFFLINE=1 works"
            " without a network)." UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    MOVE "N" TO WS-EOF.

READ-INPUT.
    READ IN-FILE
        AT END MOVE "Y" TO WS-EOF
    END-READ.

LOAD-FONT.
    MOVE "fonts/3270.woff2.b64" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    MOVE 1 TO WS-K
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0
            STRING IN-REC(1:WS-IN-LEN) DELIMITED BY SIZE
                INTO WS-FONT WITH POINTER WS-K
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE
    COMPUTE WS-FONT-LEN = WS-K - 1.


LOAD-PROJECTS.
    MOVE "data/projects.dat" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0 AND IN-REC(1:1) NOT = "*"
            IF WS-PCOUNT = 300
                DISPLAY "cobolverse: more than 300 projects. A fine problem"
                    " to have: raise OCCURS 300 in WS-PROJECTS." UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
            ADD 1 TO WS-PCOUNT
            MOVE SPACES TO PRJ(WS-PCOUNT) WS-F-NAME WS-F-MENU WS-F-CARD WS-F-DESC
            MOVE 0 TO WS-F-NAME-LEN WS-F-MENU-LEN WS-F-CARD-LEN WS-F-DESC-LEN
            UNSTRING IN-REC(1:WS-IN-LEN) DELIMITED BY "|"
                INTO P-REPO(WS-PCOUNT) P-OWNER(WS-PCOUNT)
                     WS-F-NAME COUNT IN WS-F-NAME-LEN
                     WS-F-MENU COUNT IN WS-F-MENU-LEN
                     WS-F-CARD COUNT IN WS-F-CARD-LEN
                     WS-F-DESC COUNT IN WS-F-DESC-LEN
            END-UNSTRING
            IF WS-F-NAME-LEN > 8 OR WS-F-MENU-LEN > 34
               OR WS-F-CARD-LEN > 65 OR WS-F-DESC-LEN > 400
               OR WS-F-DESC-LEN = 0
                DISPLAY "cobolverse: a field of "
                    FUNCTION TRIM(P-REPO(WS-PCOUNT)) " in data/projects.dat"
                    " is missing or too long (name 8, menu 34, card 65,"
                    " description 400)." UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
            MOVE WS-F-NAME TO P-NAME(WS-PCOUNT)
            MOVE WS-F-MENU TO P-MENU(WS-PCOUNT)
            MOVE WS-F-CARD TO P-CARD(WS-PCOUNT)
            MOVE WS-F-DESC TO P-DESC(WS-PCOUNT)
            MOVE 0 TO P-STARS(WS-PCOUNT) P-COMMITS(WS-PCOUNT) P-KB(WS-PCOUNT)
            MOVE "N" TO P-HAS-STATS(WS-PCOUNT)
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE.

LOAD-STATS.
    MOVE "build/stats.dat" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0
            MOVE SPACES TO WS-F-REPO WS-F-STARS WS-F-COMMITS WS-F-PUSHED
                           WS-F-LANG WS-F-CI WS-F-KB WS-F-PAGES
            UNSTRING IN-REC(1:WS-IN-LEN) DELIMITED BY "|"
                INTO WS-F-REPO WS-F-STARS WS-F-COMMITS WS-F-PUSHED
                     WS-F-LANG WS-F-CI WS-F-KB WS-F-PAGES
            END-UNSTRING
            PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-PCOUNT
                IF P-REPO(WS-J) = WS-F-REPO
                    MOVE "Y" TO P-HAS-STATS(WS-J)
                    COMPUTE P-STARS(WS-J) = FUNCTION NUMVAL(WS-F-STARS)
                    COMPUTE P-COMMITS(WS-J) = FUNCTION NUMVAL(WS-F-COMMITS)
                    COMPUTE P-KB(WS-J) = FUNCTION NUMVAL(WS-F-KB)
                    MOVE WS-F-PUSHED TO P-PUSHED(WS-J)
                    MOVE WS-F-LANG TO P-LANG(WS-J)
                    MOVE WS-F-CI TO P-CI(WS-J)
                    MOVE WS-F-PAGES TO P-PAGES(WS-J)
                END-IF
            END-PERFORM
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE
    PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-PCOUNT
        IF P-HAS-STATS(WS-J) NOT = "Y"
            DISPLAY "cobolverse: build/stats.dat has no line for "
                FUNCTION TRIM(P-REPO(WS-J)) ". Run tools/fetch-stats.sh again."
                UPON SYSERR
            MOVE 8 TO RETURN-CODE
            STOP RUN
        END-IF
        ADD P-COMMITS(WS-J) TO WS-TOT-COMMITS
        ADD P-STARS(WS-J) TO WS-TOT-STARS
        ADD P-KB(WS-J) TO WS-TOT-KB
        IF P-CI(WS-J) = "success"
            ADD 1 TO WS-TOT-GREEN
        END-IF
    END-PERFORM.

*> ===================================================================
*>  Tokens: @@NAME@@ in a template or in banner.scr
*> ===================================================================
SET-TOKENS.
    MOVE WS-NOW(1:4) TO WS-YEAR
    *> CODASYL met in 1959. Next year this says one more.
    COMPUTE WS-AGE = WS-YEAR - 1959
    MOVE "DATE" TO WS-KN
    STRING WS-NOW(1:4) "-" WS-NOW(5:2) "-" WS-NOW(7:2)
        DELIMITED BY SIZE INTO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "TIME" TO WS-KN
    STRING WS-NOW(9:2) ":" WS-NOW(11:2) DELIMITED BY SIZE INTO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "STARS" TO WS-KN
    MOVE WS-TOT-STARS TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "REPOS" TO WS-KN
    MOVE WS-PCOUNT TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "GREEN" TO WS-KN
    MOVE WS-TOT-GREEN TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "AGE" TO WS-KN
    MOVE WS-AGE TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "COMMITS" TO WS-KN
    MOVE WS-TOT-COMMITS TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "KB" TO WS-KN
    MOVE WS-TOT-KB TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    *> the banner's menu shows 12 projects, like page 1 of the site's menu
    MOVE "MORE" TO WS-KN
    MOVE 0 TO WS-NC
    IF WS-PCOUNT > 12
        COMPUTE WS-NC = WS-PCOUNT - 12
    END-IF
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    *> per project: Mnn, commits right-aligned in 7; Rnn, the CI run as a
    *> return code. A green run is 00, a red one 08, no run at all FL.
    *> Only for the 12 that the banner shows: two each for all of them
    *> don't fit in KV.
    PERFORM VARYING WS-I FROM 1 BY 1
            UNTIL WS-I > WS-PCOUNT OR WS-I > 12
        MOVE WS-I TO WS-NN
        MOVE SPACES TO WS-KN
        STRING "M" WS-NN DELIMITED BY SIZE INTO WS-KN
        MOVE P-COMMITS(WS-I) TO WS-COMMITS-ED
        MOVE WS-COMMITS-ED TO WS-KVAL
        PERFORM ADD-TOKEN
        MOVE SPACES TO WS-KN
        STRING "R" WS-NN DELIMITED BY SIZE INTO WS-KN
        PERFORM SET-RC
        MOVE WS-RC TO WS-KVAL
        PERFORM ADD-TOKEN
    END-PERFORM.

SET-RC.
    EVALUATE P-CI(WS-I)
        WHEN "success" MOVE "00" TO WS-RC
        WHEN "failure" MOVE "08" TO WS-RC
        WHEN "none"    MOVE "FL" TO WS-RC
        WHEN OTHER     MOVE "04" TO WS-RC
    END-EVALUATE.

*> Characters, not bytes, in WS-R(1:WS-RL): a UTF-8 continuation byte
*> (X"80" to X"BF") belongs to the character before it. The logo is
*> made of half blocks, three bytes each.
COUNT-CHARS.
    MOVE 0 TO WS-CC
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RL
        IF WS-R(WS-K:1) < X"80" OR WS-R(WS-K:1) > X"BF"
            ADD 1 TO WS-CC
        END-IF
    END-PERFORM.

ADD-TOKEN.
    ADD 1 TO WS-KV-COUNT
    MOVE WS-KN TO KV-NAME(WS-KV-COUNT)
    MOVE WS-KVAL TO KV-VAL(WS-KV-COUNT)
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-KVAL TRAILING))
        TO KV-LEN(WS-KV-COUNT)
    MOVE SPACES TO WS-KVAL.

*> WS-S(1:WS-SL) -> WS-R(1:WS-RL), with every @@NAME@@ replaced.
SUBSTITUTE.
    MOVE 0 TO WS-RL
    MOVE 1 TO WS-K
    PERFORM UNTIL WS-K > WS-SL
        MOVE "N" TO WS-FOUND
        IF WS-K < WS-SL AND WS-S(WS-K:2) = "@@"
            *> look for the closing @@
            COMPUTE WS-K2 = WS-K + 2
            PERFORM UNTIL WS-K2 >= WS-SL OR WS-S(WS-K2:2) = "@@"
                ADD 1 TO WS-K2
            END-PERFORM
            IF WS-K2 < WS-SL
                COMPUTE WS-NAME-LEN = WS-K2 - WS-K - 2
                IF WS-NAME-LEN > 0 AND WS-NAME-LEN <= 12
                    MOVE WS-S(WS-K + 2:WS-NAME-LEN) TO WS-KN
                    PERFORM VARYING WS-J FROM 1 BY 1
                            UNTIL WS-J > WS-KV-COUNT OR WS-FOUND = "Y"
                        IF KV-NAME(WS-J) = WS-KN
                            MOVE "Y" TO WS-FOUND
                            MOVE KV-VAL(WS-J)(1:KV-LEN(WS-J))
                                TO WS-R(WS-RL + 1:KV-LEN(WS-J))
                            ADD KV-LEN(WS-J) TO WS-RL
                            COMPUTE WS-K = WS-K2 + 2
                        END-IF
                    END-PERFORM
                END-IF
            END-IF
            IF WS-FOUND NOT = "Y"
                DISPLAY "cobolverse: unknown token in a template: "
                    WS-S(WS-K:20) UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
        END-IF
        IF WS-FOUND NOT = "Y"
            ADD 1 TO WS-RL
            MOVE WS-S(WS-K:1) TO WS-R(WS-RL:1)
            ADD 1 TO WS-K
        END-IF
    END-PERFORM.

*> WS-R(1:WS-RL) -> WS-E(1:WS-EL), safe for XML text.
ESCAPE-XML.
    MOVE 0 TO WS-EL
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RL
        EVALUATE WS-R(WS-K:1)
            WHEN "&"
                MOVE "&amp;" TO WS-E(WS-EL + 1:5)
                ADD 5 TO WS-EL
            WHEN "<"
                MOVE "&lt;" TO WS-E(WS-EL + 1:4)
                ADD 4 TO WS-EL
            WHEN ">"
                MOVE "&gt;" TO WS-E(WS-EL + 1:4)
                ADD 4 TO WS-EL
            WHEN OTHER
                ADD 1 TO WS-EL
                MOVE WS-R(WS-K:1) TO WS-E(WS-EL:1)
        END-EVALUATE
    END-PERFORM.

*> ===================================================================
*>  Output
*> ===================================================================
OPEN-OUTPUT.
    OPEN OUTPUT OUT-FILE
    IF WS-OUT-STATUS NOT = "00"
        DISPLAY "cobolverse: cannot write " FUNCTION TRIM(WS-OUT-PATH)
            " (file status " WS-OUT-STATUS "). Does dist/ exist? (make does that.)"
            UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    ADD 1 TO WS-FILES-WRITTEN
    MOVE SPACES TO WS-LINE
    MOVE 1 TO WS-LP.

FLUSH-LINE.
    IF WS-LP > 1
        WRITE OUT-REC FROM WS-LINE(1:WS-LP - 1)
    ELSE
        MOVE SPACES TO OUT-REC
        WRITE OUT-REC
    END-IF
    MOVE SPACES TO WS-LINE(1:WS-LP)
    MOVE 1 TO WS-LP.

*> WS-D -> WS-F(1:WS-FL), the shortest decimal: 25.100 is "25.1".
FMT-DEC.
    MOVE WS-D TO WS-DE
    MOVE FUNCTION TRIM(WS-DE) TO WS-F
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-DE)) TO WS-FL
    PERFORM UNTIL WS-F(WS-FL:1) NOT = "0"
        MOVE SPACE TO WS-F(WS-FL:1)
        SUBTRACT 1 FROM WS-FL
    END-PERFORM
    IF WS-F(WS-FL:1) = "."
        MOVE SPACE TO WS-F(WS-FL:1)
        SUBTRACT 1 FROM WS-FL
    END-IF.

FMT-INT.
    MOVE WS-N TO WS-NE
    MOVE FUNCTION TRIM(WS-NE) TO WS-F
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-NE)) TO WS-FL.

*> Milliseconds in WS-MS -> "1.234s" appended to the line.
PUT-SECONDS.
    COMPUTE WS-D = WS-MS / 1000
    PERFORM FMT-DEC
    STRING WS-F(1:WS-FL) "s" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

PUT-DEC.
    PERFORM FMT-DEC
    STRING WS-F(1:WS-FL) DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

PUT-FONT-FACE.
    STRING "@font-face{font-family:i3270;src:url(data:font/woff2;base64,"
           WS-FONT(1:WS-FONT-LEN) ') format("woff2")}'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE.

*> Copy WS-TPL-PATH to WS-OUT-PATH. A line that is only @@FONT@@,
*> @@SCREEN@@ or @@DECK@@ is generated; tokens elsewhere are substituted.
COPY-TEMPLATE.
    OPEN INPUT TPL-FILE
    IF WS-TPL-STATUS NOT = "00"
        DISPLAY "cobolverse: cannot open template " FUNCTION TRIM(WS-TPL-PATH)
            " (file status " WS-TPL-STATUS ")." UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    PERFORM OPEN-OUTPUT
    MOVE "N" TO WS-TPL-EOF
    READ TPL-FILE AT END MOVE "Y" TO WS-TPL-EOF END-READ
    PERFORM UNTIL TPL-AT-EOF
        EVALUATE TRUE
            WHEN WS-TPL-LEN = 8 AND TPL-REC(1:8) = "@@FONT@@"
                PERFORM PUT-FONT-FACE
            WHEN WS-TPL-LEN = 10 AND TPL-REC(1:10) = "@@SCREEN@@"
                PERFORM RENDER-SCREEN
            WHEN WS-TPL-LEN = 8 AND TPL-REC(1:8) = "@@DECK@@"
                PERFORM RENDER-DECK
            WHEN OTHER
                MOVE TPL-REC(1:WS-TPL-LEN) TO WS-S
                MOVE WS-TPL-LEN TO WS-SL
                PERFORM SUBSTITUTE
                IF WS-RL > 0
                    STRING WS-R(1:WS-RL) DELIMITED BY SIZE
                        INTO WS-LINE WITH POINTER WS-LP
                END-IF
                PERFORM FLUSH-LINE
        END-EVALUATE
        READ TPL-FILE AT END MOVE "Y" TO WS-TPL-EOF END-READ
    END-PERFORM
    CLOSE TPL-FILE
    CLOSE OUT-FILE.

*> ===================================================================
*>  The 3270 screen (art/banner.scr). Typed text is drawn whole and
*>  hidden under a rectangle of screen colour that shrinks one character
*>  at a time: CSS steps(), no script, so it plays inside an <img>.
*> ===================================================================
RENDER-SCREEN.
    MOVE "art/banner.scr" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    MOVE SPACE TO WS-CUR-SCENE
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN >= 8 AND IN-REC(1:1) NOT = "*"
            PERFORM SCREEN-ENTRY
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    IF WS-CUR-SCENE NOT = SPACE AND WS-CUR-SCENE NOT = "0"
        STRING "</g>" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF
    CLOSE IN-FILE.

SCREEN-ENTRY.
    MOVE IN-REC(1:1) TO WS-SCENE
    MOVE IN-REC(2:2) TO WS-ROW
    MOVE IN-REC(4:2) TO WS-COL
    MOVE IN-REC(6:1) TO WS-CLR
    MOVE IN-REC(7:1) TO WS-MODE
    *> a new scene: close the old group, open one that appears on cue
    IF WS-SCENE NOT = WS-CUR-SCENE
        IF WS-CUR-SCENE NOT = SPACE AND WS-CUR-SCENE NOT = "0"
            STRING "</g>" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
        IF WS-SCENE NOT = "0"
            IF WS-SCENE = "1"
                MOVE 500 TO WS-SCENE-MS
            ELSE
                COMPUTE WS-SCENE-MS = WS-CURSOR-MS + 1100
            END-IF
            MOVE WS-SCENE-MS TO WS-CURSOR-MS WS-MS
            STRING '<g class="sc" style="animation-delay:'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM PUT-SECONDS
            STRING '">' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
            STRING '<rect x="36" y="34" width="728" height="499" fill="#061008"/>'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
        MOVE WS-SCENE TO WS-CUR-SCENE
    END-IF

    *> W: nothing to draw, the operator just reads the screen for a while
    IF WS-MODE = "W"
        COMPUTE WS-CURSOR-MS = WS-CURSOR-MS
            + FUNCTION NUMVAL(IN-REC(9:WS-IN-LEN - 8))
        EXIT PARAGRAPH
    END-IF

    MOVE 0 TO WS-SL
    IF WS-IN-LEN > 8
        COMPUTE WS-SL = WS-IN-LEN - 8
        MOVE IN-REC(9:WS-SL) TO WS-S
    END-IF
    PERFORM SUBSTITUTE
    PERFORM ESCAPE-XML

    COMPUTE WS-X = 54.4 + (WS-COL - 1) * CHAR-W
    COMPUTE WS-Y = 52 + (WS-ROW - 1) * 20 + 15
    IF WS-ROW = 25
        ADD 6 TO WS-Y
    END-IF
    PERFORM COUNT-CHARS
    COMPUTE WS-W = WS-CC * CHAR-W

    IF WS-MODE = "C"
        STRING '<rect class="cu" x="' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-X TO WS-D
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-Y - 14
        PERFORM PUT-DEC
        STRING '" width="8.64" height="17"/>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF

    IF WS-RL > 0 AND WS-MODE NOT = "C"
        STRING '<text class="' WS-CLR DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        EVALUATE TRUE
            WHEN WS-MODE = "Q"
                MOVE WS-CURSOR-MS TO WS-MS
                STRING ' ap" style="animation-delay:' DELIMITED BY SIZE
                    INTO WS-LINE WITH POINTER WS-LP
                PERFORM PUT-SECONDS
            WHEN WS-MODE = "S" AND WS-SCENE > "1"
                COMPUTE WS-MS = WS-SCENE-MS + WS-ROW * 45
                STRING ' ap" style="animation-delay:' DELIMITED BY SIZE
                    INTO WS-LINE WITH POINTER WS-LP
                PERFORM PUT-SECONDS
        END-EVALUATE
        STRING '" x="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-X TO WS-D
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-Y TO WS-D
        PERFORM PUT-DEC
        STRING '" textLength="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-W TO WS-D
        PERFORM PUT-DEC
        STRING '">' WS-E(1:WS-EL) '</text>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF

    IF WS-RL > 0 AND WS-MODE = "T"
        *> the cover: shrinks to the right in WS-RL steps
        STRING '<rect class="cv" x="' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-X - 1
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-Y - 16
        PERFORM PUT-DEC
        STRING '" width="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-W + 4
        PERFORM PUT-DEC
        STRING '" height="21" style="animation-duration:' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-MS = WS-RL * TYPE-MS
        PERFORM PUT-SECONDS
        STRING ';animation-delay:' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-CURSOR-MS TO WS-MS
        PERFORM PUT-SECONDS
        MOVE WS-RL TO WS-N
        PERFORM FMT-INT
        STRING ';animation-timing-function:steps(' WS-F(1:WS-FL) ')"/>'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
        COMPUTE WS-CURSOR-MS = WS-CURSOR-MS + WS-RL * TYPE-MS + 110
    END-IF.

*> ===================================================================
*>  Punched cards. Columns 1-6 are a sequence number, 7 is "*", 8-72
*>  the text, 73-80 the deck's name: stack the cards in order and they
*>  are a valid fixed-format COBOL comment block.

*> ===================================================================
*>  The catalog: dist/catalog.json, one project per line, which the
*>  site's terminal reads. JSON is a record layout with braces.
*> ===================================================================
WRITE-CATALOG.
    MOVE "dist/catalog.json" TO WS-OUT-PATH
    PERFORM OPEN-OUTPUT
    STRING '{"generated":"' WS-NOW(1:4) "-" WS-NOW(5:2) "-" WS-NOW(7:2)
           "T" WS-NOW(9:2) ":" WS-NOW(11:2) 'Z","age":' DELIMITED BY SIZE
        INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-AGE TO WS-N
    PERFORM PUT-INT
    STRING ',"commits":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-TOT-COMMITS TO WS-N
    PERFORM PUT-INT
    STRING ',"stars":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-TOT-STARS TO WS-N
    PERFORM PUT-INT
    STRING ',"kb":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-TOT-KB TO WS-N
    PERFORM PUT-INT
    STRING ',"green":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-TOT-GREEN TO WS-N
    PERFORM PUT-INT
    STRING ',"projects":[' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PCOUNT
        PERFORM SET-URLS
        PERFORM SET-RC
        STRING '{"repo":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-REPO(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"owner":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-OWNER(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"name":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-NAME(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"menu":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-MENU(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"card":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-CARD(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"description":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-DESC(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"url":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-URL TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"site":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-SITE TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"language":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-LANG(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"pushed":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-PUSHED(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"ci":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-CI(WS-I) TO WS-R
        PERFORM PUT-JSON-STR
        STRING ',"rc":"' WS-RC '","stars":' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE P-STARS(WS-I) TO WS-N
        PERFORM PUT-INT
        STRING ',"commits":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-COMMITS(WS-I) TO WS-N
        PERFORM PUT-INT
        STRING ',"kb":' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-KB(WS-I) TO WS-N
        PERFORM PUT-INT
        IF WS-I < WS-PCOUNT
            MOVE "," TO WS-COMMA
        ELSE
            MOVE SPACE TO WS-COMMA
        END-IF
        STRING "}" WS-COMMA DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-PERFORM
    STRING "]}" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    CLOSE OUT-FILE.

*> Project WS-I's repository and website. Pages lives at
*> <owner>.github.io/<repo>/ when the repository has it switched on.
SET-URLS.
    MOVE SPACES TO WS-URL WS-SITE
    STRING "https://github.com/" FUNCTION TRIM(P-OWNER(WS-I)) "/"
           FUNCTION TRIM(P-REPO(WS-I)) DELIMITED BY SIZE INTO WS-URL
    IF P-PAGES(WS-I) = "Y"
        STRING "https://" FUNCTION TRIM(P-OWNER(WS-I)) ".github.io/"
               FUNCTION TRIM(P-REPO(WS-I)) "/" DELIMITED BY SIZE INTO WS-SITE
    END-IF.

*> WS-R, a text field padded with spaces -> WS-RL, its length.
SET-RL.
    MOVE 4000 TO WS-RL
    PERFORM UNTIL WS-RL = 0 OR WS-R(WS-RL:1) NOT = SPACE
        SUBTRACT 1 FROM WS-RL
    END-PERFORM.

*> WS-R as a JSON string, quotes and all. Control characters can't get
*> here: data/projects.dat is one line per project.
PUT-JSON-STR.
    PERFORM SET-RL
    MOVE 0 TO WS-EL
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RL
        IF WS-R(WS-K:1) = '"' OR WS-R(WS-K:1) = "\"
            ADD 1 TO WS-EL
            MOVE "\" TO WS-E(WS-EL:1)
        END-IF
        ADD 1 TO WS-EL
        MOVE WS-R(WS-K:1) TO WS-E(WS-EL:1)
    END-PERFORM
    STRING '"' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    IF WS-EL > 0
        STRING WS-E(1:WS-EL) DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    END-IF
    STRING '"' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

*> WS-R as HTML text.
PUT-HTML.
    PERFORM SET-RL
    PERFORM ESCAPE-XML
    IF WS-EL > 0
        STRING WS-E(1:WS-EL) DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    END-IF.

PUT-INT.
    PERFORM FMT-INT
    STRING WS-F(1:WS-FL) DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

*> ===================================================================
*>  The deck: the catalog as plain HTML in dist/index.html, for readers,
*>  search engines and anyone without JavaScript. The terminal is the
*>  same data with more drama.
*> ===================================================================
RENDER-DECK.
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PCOUNT
        PERFORM SET-URLS
        PERFORM SET-RC
        STRING '<li class="job" id="job-' FUNCTION TRIM(P-REPO(WS-I))
               '"><h3><a href="' FUNCTION TRIM(WS-URL) '">'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-REPO(WS-I) TO WS-R
        PERFORM PUT-HTML
        STRING '</a></h3><p class="menu">' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE P-MENU(WS-I) TO WS-R
        PERFORM PUT-HTML
        STRING '</p><p class="desc">' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE P-DESC(WS-I) TO WS-R
        PERFORM PUT-HTML
        STRING '</p><p class="meta"><span>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE P-LANG(WS-I) TO WS-R
        PERFORM PUT-HTML
        STRING '</span><span>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE P-COMMITS(WS-I) TO WS-NC
        STRING FUNCTION TRIM(WS-NC) ' commits</span><span class="rc rc'
               WS-RC '">RC ' WS-RC '</span>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        IF WS-SITE NOT = SPACES
            STRING '<a href="' FUNCTION TRIM(WS-SITE) '">Website</a>'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        END-IF
        STRING '<a href="' FUNCTION TRIM(WS-URL) '">Source</a></p></li>'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-PERFORM.
