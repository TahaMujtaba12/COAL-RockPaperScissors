; ==========================================================================
; RPS.inc - our own include file (shared by all modules)
; Contains: constants, STRUCT, UNION, MACROs, PROTO declarations
; Written by: Hamza Tawhidi (macros, constants) / Taha Mujtaba (prototypes)
; ==========================================================================
INCLUDE Irvine32.inc

; ---- constants ----
MAXHIST           = 20                   ; rounds kept in the history array
MAXMATCH          = 10                   ; matches kept in the score file
NAMELEN           = 20                   ; size of the player name buffer
SCORE_BYTES       = (MAXMATCH + 1) * 4   ; bytes saved in the score file
DEBUG_MODE        = 0                    ; 1 = show extra information
USE_IRVINE_RANDOM = 0                    ; 0 = our own LCG, 1 = RandomRange

; ---- structure: one record per played round ----
RoundRec STRUCT
    rNo     DWORD ?                      ; round number
    plMove  BYTE ?                       ; player move 0/1/2
    cpMove  BYTE ?                       ; computer move 0/1/2
    res     BYTE ?                       ; 0 = draw, 1 = player wins, 2 = computer wins
    pad     BYTE ?                       ; padding byte
RoundRec ENDS

; ---- union: the same 4 bytes seen as one DWORD or as 4 separate bytes ----
ResultPack UNION
    asDword DWORD ?
    asBytes BYTE 4 DUP(?)
ResultPack ENDS

; ---- macros ----
PrintStr MACRO txt:REQ                   ; print a zero-terminated string
    push edx
    mov edx, OFFSET txt
    call WriteString
    pop edx
ENDM

SetColor MACRO clr:REQ                   ; change the text colour
    push eax
    mov eax, clr
    call SetTextColor
    pop eax
ENDM

; ---- prototypes: logic.asm ----
SeedRandom    PROTO
NextRandom    PROTO, rng:DWORD
ComputerMove  PROTO
CheckWinner   PROTO, pmv:DWORD, cmv:DWORD
GetMoveName   PROTO, mv:DWORD
OutcomeIsWin  PROTO, oc:DWORD
BitsSet       PROTO, val:DWORD
ReverseByte   PROTO, val:DWORD
MatchCode     PROTO, pw:DWORD, pl:DWORD, pd:DWORD

; ---- prototypes: fileio.asm ----
SaveScores    PROTO, pData:PTR DWORD, nBytes:DWORD
LoadScores    PROTO, pData:PTR DWORD, maxBytes:DWORD

; ---- prototypes: stats.asm ----
RecordRound   PROTO, rno:DWORD, pmv:DWORD, cmv:DWORD, oc:DWORD
PrintRoundRec PROTO, pRec:PTR RoundRec
SortScores    PROTO, pArr:PTR DWORD, cnt:DWORD
BinSearch     PROTO, pArr:PTR DWORD, lo:DWORD, hi:DWORD, key:DWORD
AddMatchScore PROTO, w:DWORD
LoadAllScores PROTO
ShowHistory   PROTO
ShowStats     PROTO
SortAndSearch PROTO
LongestStreak PROTO

; ---- prototypes: main.asm ----
MoveCursor    PROTO, col:DWORD, row:DWORD
ShowMoves     PROTO, pmv:DWORD, cmv:DWORD

; ---- Windows API not declared in Irvine32.inc ----
GetAsyncKeyState PROTO, vKey:DWORD
