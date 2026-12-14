; ==========================================================================
; stats.asm - history, statistics, sorting and searching module
; Written by: Taha Mujtaba
; GitHub: <add repository link here>
; Contains: array of structures, string primitives, FPU, sorting,
;           recursive binary search, bit tests.
; ==========================================================================
INCLUDE RPS.inc

PUBLIC sessionRounds                     ; visible to main.asm (EXTERN there)

.data
sessionRounds  DWORD 0                   ; rounds played in this session
totalWins      DWORD 0
totalLosses    DWORD 0
totalDraws     DWORD 0
sessionWinMask DWORD 0                   ; bit n = 1 if round n (of the last 32) was a win
histCount      DWORD 0                   ; number of records in history
history        RoundRec MAXHIST DUP(<>)  ; array of structures

; matchCount must stay directly before matchWins (both are saved as one block)
matchCount     DWORD 0
matchWins      DWORD MAXMATCH DUP(0)     ; player's round wins in each finished match
sortBuf        DWORD MAXMATCH DUP(0)     ; sorted copy used for searching

; floating point work area
hundred        REAL8 100.0
winPct         REAL8 0.0
drawPct        REAL8 0.0
unbPct         REAL8 0.0
totalTmp       DWORD 0
pctInt         DWORD 0

; 2D array of strings: outcome text (3 rows, 9 bytes each)
outTxt         BYTE "Draw",0,0,0,0,0
               BYTE "You win",0,0
               BYTE "You lose",0

histTitle  BYTE "---- Last rounds (Round | You | Computer | Result) ----",0Dh,0Ah,0
noHistMsg  BYTE "No rounds played yet.",0
sepMsg     BYTE "   |   ",0
statTitle  BYTE "---- Session statistics ----",0Dh,0Ah,0
noStatMsg  BYTE "No rounds played yet.",0
sWins      BYTE "Rounds won      : ",0
sLosses    BYTE "Rounds lost     : ",0
sDraws     BYTE "Rounds drawn    : ",0
sWinPct    BYTE "Win percentage  : ",0
sUnbPct    BYTE "Unbeaten (win+draw) : ",0
pctSign    BYTE " %",0
sStreak    BYTE "Longest winning streak : ",0
sFlags     BYTE "Wins in the last 32 rounds (bit mask) : ",0
sLastWon   BYTE "Last round : won",0
sLastNot   BYTE "Last round : not won",0
listMsg    BYTE "Wins per finished match, sorted : ",0
noScoreMsg BYTE "No finished matches saved yet.",0
keyMsg     BYTE "Enter a number of wins to search for: ",0
foundMsg   BYTE "Found at sorted position ",0
notFndMsg  BYTE "That value is not in the list.",0

.code
; ---------------------------------------------------------------
; RecordRound: stores one round in the history array and updates totals.
; ---------------------------------------------------------------
RecordRound PROC USES eax ebx ecx esi edi, rno:DWORD, pmv:DWORD, cmv:DWORD, oc:DWORD
    inc sessionRounds
    mov esi, histCount
    cmp esi, MAXHIST
    jl  HasRoom
    cld                                  ; history is full: move records up by one
    lea edi, history
    lea esi, history + SIZEOF RoundRec
    mov ecx, (MAXHIST - 1) * 2           ; (MAXHIST-1) records * 8 bytes / 4
    rep movsd
    mov esi, MAXHIST - 1                 ; the newest record goes in the last slot
    jmp FillRec
HasRoom:
    inc histCount
FillRec:
    imul esi, esi, SIZEOF RoundRec       ; byte offset of the record
    lea ebx, history
    mov eax, rno
    mov (RoundRec PTR [ebx+esi]).rNo, eax
    mov eax, pmv
    mov (RoundRec PTR [ebx+esi]).plMove, al
    mov eax, cmv
    mov (RoundRec PTR [ebx+esi]).cpMove, al
    mov eax, oc
    mov (RoundRec PTR [ebx+esi]).res, al
    cmp eax, 1
    je  CountWin
    cmp eax, 2
    je  CountLoss
    inc totalDraws
    jmp MaskStep
CountWin:
    inc totalWins
    jmp MaskStep
CountLoss:
    inc totalLosses
MaskStep:
    mov ecx, sessionRounds
    dec ecx
    and ecx, 1Fh                         ; bit number 0..31
    INVOKE OutcomeIsWin, oc
    test eax, eax
    jz  ClearFlag
    bts sessionWinMask, ecx              ; bit test and set
    jmp RecDone
ClearFlag:
    btr sessionWinMask, ecx              ; bit test and reset
RecDone:
    ret
RecordRound ENDP

; ---------------------------------------------------------------
; PrintRoundRec: prints one history record.
; ---------------------------------------------------------------
PrintRoundRec PROC USES eax ebx ecx edx esi, pRec:PTR RoundRec
    mov esi, pRec
    mov eax, (RoundRec PTR [esi]).rNo
    call WriteDec
    PrintStr sepMsg
    movzx eax, (RoundRec PTR [esi]).plMove
    INVOKE GetMoveName, eax
    call WriteString
    PrintStr sepMsg
    movzx eax, (RoundRec PTR [esi]).cpMove
    INVOKE GetMoveName, eax
    call WriteString
    PrintStr sepMsg
    movzx eax, (RoundRec PTR [esi]).res
    imul eax, eax, 9                     ; row of the 2D string table
    lea ebx, outTxt
    lea edx, [ebx+eax]                   ; base + index
    call WriteString
    call Crlf
    ret
PrintRoundRec ENDP

; ---------------------------------------------------------------
; ShowHistory: prints all stored rounds (LOOP, JECXZ).
; ---------------------------------------------------------------
ShowHistory PROC USES eax ebx ecx edx esi
    PrintStr histTitle
    mov ecx, histCount
    jecxz NoHistory                      ; nothing stored
    lea ebx, history
    xor esi, esi
ShowNext:
    lea eax, [ebx+esi]
    INVOKE PrintRoundRec, eax
    add esi, SIZEOF RoundRec
    loop ShowNext
    jmp HistDone
NoHistory:
    PrintStr noHistMsg
    call Crlf
HistDone:
    ret
ShowHistory ENDP

; ---------------------------------------------------------------
; LongestStreak: longest run of won rounds in the history. Result in EAX.
; Uses CMOVG (conditional move).
; ---------------------------------------------------------------
LongestStreak PROC USES ebx ecx edx esi edi
    xor eax, eax                         ; best streak
    xor edx, edx                         ; current streak
    mov ecx, histCount
    jecxz StreakDone
    lea ebx, history
    xor esi, esi
StreakLoop:
    movzx edi, (RoundRec PTR [ebx+esi]).res
    cmp edi, 1
    jne StreakReset
    inc edx
    cmp edx, eax
    cmovg eax, edx                       ; best = current if current > best
    jmp StreakNext
StreakReset:
    xor edx, edx
StreakNext:
    add esi, SIZEOF RoundRec
    loop StreakLoop
StreakDone:
    ret
LongestStreak ENDP

; ---------------------------------------------------------------
; ShowStats: totals, percentages (FPU), streak and bit mask.
; ---------------------------------------------------------------
ShowStats PROC USES eax ebx ecx edx
    PrintStr statTitle
    mov eax, totalWins
    add eax, totalLosses
    add eax, totalDraws
    mov totalTmp, eax                    ; total rounds
    test eax, eax
    jz  NoStats

    fild totalWins                       ; win percent = wins * 100 / total
    fld  hundred
    fmul
    fild totalTmp
    fdiv
    fstp winPct

    fild totalDraws                      ; draw percent
    fld  hundred
    fmul
    fild totalTmp
    fdiv
    fstp drawPct

    fld  winPct                          ; unbeaten = win percent + draw percent
    fld  drawPct
    fadd
    fstp unbPct

    PrintStr sWins
    mov eax, totalWins
    call WriteDec
    call Crlf
    PrintStr sLosses
    mov eax, totalLosses
    call WriteDec
    call Crlf
    PrintStr sDraws
    mov eax, totalDraws
    call WriteDec
    call Crlf

    PrintStr sWinPct
    fld winPct
    fistp pctInt                         ; round to a whole number
    mov eax, pctInt
    call WriteDec
    PrintStr pctSign
    call Crlf

    PrintStr sUnbPct
    fld unbPct
    fistp pctInt
    mov eax, pctInt
    call WriteDec
    PrintStr pctSign
    call Crlf

    PrintStr sStreak
    call LongestStreak
    call WriteDec
    call Crlf

    PrintStr sFlags
    INVOKE BitsSet, sessionWinMask
    call WriteDec
    call Crlf

    mov eax, sessionRounds               ; was the most recent round a win?
    dec eax
    and eax, 1Fh
    bt  sessionWinMask, eax              ; bit test: result in carry flag
    jc  LastWon
    PrintStr sLastNot
    jmp StatsEnd
LastWon:
    PrintStr sLastWon
StatsEnd:
    call Crlf
    jmp StatsDone
NoStats:
    PrintStr noStatMsg
    call Crlf
StatsDone:
    ret
ShowStats ENDP

; ---------------------------------------------------------------
; SortScores: bubble sort (ascending) of an array of DWORDs.
; XCHG swaps two neighbouring elements.
; ---------------------------------------------------------------
SortScores PROC USES eax ecx esi, pArr:PTR DWORD, cnt:DWORD
    mov ecx, cnt
    dec ecx
    jle SortDone                         ; 0 or 1 element: already sorted
OuterLoop:
    push ecx
    mov esi, pArr
InnerLoop:
    mov eax, [esi]
    cmp eax, [esi+4]
    jle NoSwap
    xchg eax, [esi+4]                    ; exchange register and memory
    mov [esi], eax
NoSwap:
    add esi, 4
    loop InnerLoop
    pop ecx
    loop OuterLoop
SortDone:
    ret
SortScores ENDP

; ---------------------------------------------------------------
; BinSearch: recursive binary search (divide and conquer).
; Input : sorted array, lo and hi indexes, key
; Output: EAX = index of key, or -1 if it is not found
; ---------------------------------------------------------------
BinSearch PROC USES ebx ecx edx esi, pArr:PTR DWORD, lo:DWORD, hi:DWORD, key:DWORD
    mov eax, lo
    cmp eax, hi
    jg  NotFound                         ; empty range
    mov ebx, hi
    add ebx, eax
    shr ebx, 1                           ; mid = (lo + hi) / 2
    mov esi, pArr
    mov ecx, [esi+ebx*4]                 ; scaled index addressing
    cmp ecx, key
    je  Found
    jl  GoRight
    lea edx, [ebx-1]                     ; key is in the left half
    INVOKE BinSearch, pArr, lo, edx, key
    ret
GoRight:
    lea edx, [ebx+1]                     ; key is in the right half
    INVOKE BinSearch, pArr, edx, hi, key
    ret
Found:
    mov eax, ebx
    ret
NotFound:
    mov eax, -1
    ret
BinSearch ENDP

; ---------------------------------------------------------------
; AddMatchScore: stores the player's wins of a finished match and
; saves all scores to the file.
; ---------------------------------------------------------------
AddMatchScore PROC USES eax ebx ecx, w:DWORD
    mov eax, matchCount
    cmp eax, MAXMATCH
    jge SaveNow                          ; list full: keep the old scores
    lea ebx, matchWins
    mov ecx, w
    mov [ebx+eax*4], ecx
    inc matchCount
SaveNow:
    INVOKE SaveScores, ADDR matchCount, SCORE_BYTES
    ret
AddMatchScore ENDP

; ---------------------------------------------------------------
; LoadAllScores: reads the saved scores at program start.
; ---------------------------------------------------------------
LoadAllScores PROC USES eax
    INVOKE LoadScores, ADDR matchCount, SCORE_BYTES
    cmp matchCount, MAXMATCH
    jbe LoadOk
    mov matchCount, 0                    ; damaged file: ignore it
LoadOk:
    ret
LoadAllScores ENDP

; ---------------------------------------------------------------
; SortAndSearch: sorts a copy of the saved scores, prints it and
; searches for a number the player types.
; ---------------------------------------------------------------
SortAndSearch PROC USES eax ebx ecx edx esi edi
    cmp matchCount, 0
    je  NoScores                         ; near jump (the body is long)
    mov ecx, matchCount
    cld
    lea esi, matchWins
    lea edi, sortBuf
    rep movsd                            ; copy the scores
    INVOKE SortScores, ADDR sortBuf, matchCount
    PrintStr listMsg
    mov ecx, matchCount
    lea ebx, sortBuf
    xor esi, esi
ListLoop:
    mov eax, [ebx+esi*4]
    call WriteDec
    mov al, ' '
    call WriteChar
    inc esi
    loop ListLoop
    call Crlf
    PrintStr keyMsg
    call ReadDec
    mov ebx, eax                         ; key
    mov edx, matchCount
    dec edx                              ; highest index
    INVOKE BinSearch, ADDR sortBuf, 0, edx, ebx
    cmp eax, -1
    je  NotInList
    inc eax                              ; show position starting from 1
    PrintStr foundMsg
    call WriteDec
    call Crlf
    jmp SearchDone
NotInList:
    PrintStr notFndMsg
    call Crlf
    jmp SearchDone
NoScores:
    PrintStr noScoreMsg
    call Crlf
SearchDone:
    ret
SortAndSearch ENDP

END
