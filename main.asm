; ==========================================================================
; Project : Rock Paper Scissors Game (x86 Assembly, MASM + Irvine32)
; Course  : CEL324 Computer Organization and Assembly Language Lab
; University : Bahria University, Islamabad - Department of Computer Science
; Class   : BSCS-4A
; Members : Taha Mujtaba (01-134251-088), Hamza Tawhidi (01-134241-057)
; GitHub  : https://github.com/TahaMujtaba12/COAL-RockPaperScissors
; --------------------------------------------------------------------------
; main.asm - main menu, match loop, input and output   (Taha Mujtaba)
; Other modules: logic.asm and fileio.asm (Hamza), stats.asm (Taha)
; Include file: RPS.inc
; Moves are numbers: 0 = Rock, 1 = Paper, 2 = Scissors
; ==========================================================================
INCLUDE RPS.inc

EXTERN sessionRounds:DWORD               ; defined PUBLIC in stats.asm

.data
titleMsg   BYTE "====== ROCK PAPER SCISSORS ======",0
menuMsg1   BYTE "  1. Play a match",0
menuMsg2   BYTE "  2. Round history",0
menuMsg3   BYTE "  3. Statistics",0
menuMsg4   BYTE "  4. Saved match scores (sort and search)",0
menuMsg5   BYTE "  5. Change player name",0
menuMsg6   BYTE "  q. Quit",0
menuAsk    BYTE "Choose an option: ",0
sessMsg    BYTE "Rounds played this session: ",0
modeMsg    BYTE "Choose match: 3 = Best of 3, 5 = Best of 5 : ",0
badMsg     BYTE "Invalid input. Try again.",0
roundMsg   BYTE "Round ",0
colonMsg   BYTE ": ",0
scoreMsg2  BYTE "   Computer: ",0
scoreMsg3  BYTE "   Draws: ",0
moveMsg    BYTE "Your move (r = Rock, p = Paper, s = Scissors, q = Quit): ",0
choseMsg   BYTE " chose: ",0
compMsg    BYTE "Computer chose: ",0
thinkMsg   BYTE "Computer is thinking",0
winMsg     BYTE "You win this round!",0
loseMsg    BYTE "Computer wins this round!",0
drawMsg    BYTE "It is a draw!",0
finalWin   BYTE "*** YOU WIN THE MATCH! ***",0
finalLose  BYTE "*** COMPUTER WINS THE MATCH! ***",0
quitMsg    BYTE "You quit the match.",0
finalScore BYTE "Final score - ",0
codeMsg    BYTE "Match code: ",0
againMsg   BYTE "Play again? (y/n): ",0
byeMsg     BYTE "Thanks for playing. Goodbye!",0
pressMsg   BYTE "Press any key to return to the menu...",0
namePrompt BYTE "Enter your name (max 19 letters): ",0
nameBadMsg BYTE "That name is not allowed.",0
nameOkMsg  BYTE "Name saved.",0
dbgMsg     BYTE "[debug] computer move number = ",0

playerName BYTE "Player",0, (NAMELEN - 7) DUP(0)
nameBuf    BYTE NAMELEN DUP(0)
compName   BYTE "Computer",0             ; 9 bytes, used for string comparison
moveTmp    DWORD 0                       ; result of GetPlayerMove

.code
main PROC
    call Randomize                       ; Irvine32 seed (used if USE_IRVINE_RANDOM = 1)
    INVOKE SeedRandom                    ; seed our own generator
    INVOKE LoadAllScores                 ; read saved scores from the file

MenuLoop:
    call ShowMenu
    call ReadChar                        ; AL = key pressed
    or al, 20h                           ; upper case becomes lower case
    cmp al, '1'
    je  DoPlay
    cmp al, '2'
    je  DoHistory
    cmp al, '3'
    je  DoStats
    cmp al, '4'
    je  DoScores
    cmp al, '5'
    je  DoName
    cmp al, 'q'
    je  GameOver
    call Crlf                            ; any other key is invalid
    PrintStr badMsg
    call Crlf
    mov eax, 700
    call Delay
    jmp MenuLoop

DoPlay:
    call PlayMatch
    jmp MenuLoop
DoHistory:
    call Clrscr
    call ShowHistory
    call WaitKey
    jmp MenuLoop
DoStats:
    call Clrscr
    call ShowStats
    call WaitKey
    jmp MenuLoop
DoScores:
    call Clrscr
    call SortAndSearch
    call WaitKey
    jmp MenuLoop
DoName:
    call Clrscr
    call SetPlayerName
    call WaitKey
    jmp MenuLoop

GameOver:
    call Crlf
    PrintStr byeMsg
    call Crlf
    exit
main ENDP

; ---------------------------------------------------------------
; MoveCursor: puts the cursor at column col, row row (Windows API).
; The COORD structure is passed as one DWORD: row in the high word.
; ---------------------------------------------------------------
MoveCursor PROC USES eax ecx edx, col:DWORD, row:DWORD
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov ecx, row
    shl ecx, 16
    or  ecx, col
    push ecx                             ; dwCursorPosition
    push eax                             ; hConsoleOutput
    call SetConsoleCursorPosition
    ret
MoveCursor ENDP

; ---------------------------------------------------------------
; ShowMenu: clears the screen and prints the title and the menu.
; ---------------------------------------------------------------
ShowMenu PROC
    call Clrscr
    INVOKE MoveCursor, 20, 1
    SetColor yellow
    PrintStr titleMsg
    SetColor white
    call Crlf
    call Crlf
    PrintStr menuMsg1
    call Crlf
    PrintStr menuMsg2
    call Crlf
    PrintStr menuMsg3
    call Crlf
    PrintStr menuMsg4
    call Crlf
    PrintStr menuMsg5
    call Crlf
    PrintStr menuMsg6
    call Crlf
    call Crlf
    PrintStr sessMsg
    mov eax, sessionRounds
    call WriteDec
    call Crlf
    call Crlf
    PrintStr menuAsk
    ret
ShowMenu ENDP

; ---------------------------------------------------------------
; WaitKey: waits for a key without blocking (ReadKey + Delay).
; ---------------------------------------------------------------
WaitKey PROC USES eax
    call Crlf
    PrintStr pressMsg
WaitLoop:
    mov eax, 50
    call Delay
    call ReadKey                         ; ZF = 1 when no key is waiting
    jz  WaitLoop
    ret
WaitKey ENDP

; ---------------------------------------------------------------
; SetPlayerName: reads a name and stores it using string primitives.
; ---------------------------------------------------------------
SetPlayerName PROC USES eax ecx edx esi edi
    PrintStr namePrompt
    lea edx, nameBuf
    mov ecx, NAMELEN - 1
    call ReadString                      ; EAX = characters typed
    test eax, eax
    jz  NameDone                         ; empty line: keep the old name

    cld
    lea esi, nameBuf
    lea edi, compName
    mov ecx, 9
    repe cmpsb                           ; compare with "Computer"
    je  NameBad

    lea edi, playerName                  ; clear the old name (STOSB)
    mov ecx, NAMELEN
    xor al, al
    rep stosb

    lea esi, nameBuf                     ; copy the new name (MOVSB)
    lea edi, playerName
    mov ecx, NAMELEN
    rep movsb

    lea esi, playerName                  ; make the first letter a capital
    mov edi, esi
    lodsb                                ; AL = first character
    cmp al, 'a'
    jb  NameSaved
    cmp al, 'z'
    ja  NameSaved
    and al, 0DFh                         ; clear bit 5: lower case to upper case
    stosb
NameSaved:
    PrintStr nameOkMsg
    call Crlf
    jmp NameDone
NameBad:
    PrintStr nameBadMsg
    call Crlf
NameDone:
    ret
SetPlayerName ENDP

; ---------------------------------------------------------------
; GetMode: asks for best of 3 or best of 5. Output: EAX = wins needed.
; ---------------------------------------------------------------
GetMode PROC
AskMode:
    PrintStr modeMsg
    call ReadChar
    cmp al, '3'
    je  ModeThree
    cmp al, '5'
    je  ModeFive
    call Crlf
    PrintStr badMsg
    call Crlf
    jmp AskMode
ModeThree:
    call WriteChar
    call Crlf
    mov eax, 2                           ; best of 3 needs 2 wins
    ret
ModeFive:
    call WriteChar
    call Crlf
    mov eax, 3                           ; best of 5 needs 3 wins
    ret
GetMode ENDP

; ---------------------------------------------------------------
; GetPlayerMove: reads r, p, s or q (any case).
; Output: EAX = 0, 1, 2 or -1 when the player quits.
; ---------------------------------------------------------------
GetPlayerMove PROC
AskMove:
    PrintStr moveMsg
    call ReadChar
    or al, 20h
    cmp al, 'r'
    je  PickRock
    cmp al, 'p'
    je  PickPaper
    cmp al, 's'
    je  PickScissors
    cmp al, 'q'
    je  PickQuit
    call Crlf
    PrintStr badMsg
    call Crlf
    jmp AskMove
PickRock:
    mov moveTmp, 0
    jmp MoveDone
PickPaper:
    mov moveTmp, 1
    jmp MoveDone
PickScissors:
    mov moveTmp, 2
    jmp MoveDone
PickQuit:
    mov moveTmp, -1
MoveDone:
    call Crlf
    mov eax, moveTmp
    ret
GetPlayerMove ENDP

; ---------------------------------------------------------------
; Thinking: short animation. Press ESC to skip (GetAsyncKeyState).
; ---------------------------------------------------------------
Thinking PROC USES eax ebx ecx edx
    PrintStr thinkMsg
    mov ebx, 3                           ; three dots
DotLoop:
    mov eax, 200
    call Delay                           ; wait 200 ms
    mov al, '.'
    call WriteChar
    INVOKE GetAsyncKeyState, VK_ESCAPE
    test ax, 8000h                       ; high bit set = key is down
    jnz ThinkDone
    dec ebx
    jnz DotLoop
ThinkDone:
    call Crlf
    ret
Thinking ENDP

; ---------------------------------------------------------------
; ShowMoves: prints both choices.
; ---------------------------------------------------------------
ShowMoves PROC USES edx, pmv:DWORD, cmv:DWORD
    lea edx, playerName
    call WriteString
    PrintStr choseMsg
    INVOKE GetMoveName, pmv              ; EDX = name of the move
    call WriteString
    call Crlf
    PrintStr compMsg
    INVOKE GetMoveName, cmv
    call WriteString
    call Crlf
    ret
ShowMoves ENDP

; ---------------------------------------------------------------
; ShowScore: prints the scoreboard. Parameters are pushed by the caller
; (push draws, push computer, push player) and read through a stack
; frame made with ENTER / LEAVE.   [ebp+8] = player, [ebp+12] = computer,
; [ebp+16] = draws.   RET 12 removes the three parameters.
; ---------------------------------------------------------------
ShowScore PROC
    enter 0, 0
    push eax
    push edx
    lea edx, playerName
    call WriteString
    PrintStr colonMsg
    mov eax, [ebp+8]
    call WriteDec
    PrintStr scoreMsg2
    mov eax, [ebp+12]
    call WriteDec
    PrintStr scoreMsg3
    mov eax, [ebp+16]
    call WriteDec
    call Crlf
    pop edx
    pop eax
    leave
    ret 12
ShowScore ENDP

; ---------------------------------------------------------------
; PlayMatch: one complete match. Local variables live on the stack.
; ---------------------------------------------------------------
PlayMatch PROC USES eax ebx ecx edx
    LOCAL pWins:DWORD, cWins:DWORD, dWins:DWORD
    LOCAL rnd:DWORD, tgt:DWORD, pMv:DWORD, cMv:DWORD, outc:DWORD

NewMatch:
    call Clrscr
    INVOKE MoveCursor, 20, 1
    SetColor yellow
    PrintStr titleMsg
    SetColor white
    call Crlf
    call Crlf
    call GetMode
    mov tgt, eax                         ; wins needed
    mov pWins, 0
    mov cWins, 0
    mov dWins, 0
    mov rnd, 1

PlayRound:
    call Crlf
    PrintStr roundMsg
    mov eax, rnd
    call WriteDec
    call Crlf
    push dWins
    push cWins
    push pWins
    call ShowScore

    call GetPlayerMove
    cmp eax, -1
    je  QuitMatch
    mov pMv, eax

    call Thinking
    INVOKE ComputerMove
    mov cMv, eax
IF DEBUG_MODE
    PrintStr dbgMsg
    mov eax, cMv
    call WriteDec
    call Crlf
ENDIF
    INVOKE ShowMoves, pMv, cMv
    INVOKE CheckWinner, pMv, cMv
    mov outc, eax
    INVOKE RecordRound, rnd, pMv, cMv, outc

    cmp outc, 1
    je  PlayerRound
    cmp outc, 2
    je  CompRound
    inc dWins
    SetColor yellow
    PrintStr drawMsg
    jmp RoundEnd
PlayerRound:
    inc pWins
    SetColor lightGreen
    PrintStr winMsg
    jmp RoundEnd
CompRound:
    inc cWins
    SetColor lightRed
    PrintStr loseMsg
RoundEnd:
    call Crlf
    SetColor white

    mov eax, tgt
    cmp pWins, eax
    je  PlayerWonMatch
    cmp cWins, eax
    je  CompWonMatch
    inc rnd
    jmp PlayRound

PlayerWonMatch:
    call Crlf
    SetColor lightGreen
    PrintStr finalWin
    call Crlf
    jmp MatchFinished
CompWonMatch:
    call Crlf
    SetColor lightRed
    PrintStr finalLose
    call Crlf
MatchFinished:
    INVOKE AddMatchScore, pWins          ; save the score in the file
    jmp MatchOver
QuitMatch:
    call Crlf
    SetColor lightRed
    PrintStr quitMsg
    call Crlf
MatchOver:
    SetColor white
    PrintStr finalScore
    push dWins
    push cWins
    push pWins
    call ShowScore
    INVOKE MatchCode, pWins, cWins, dWins
    PrintStr codeMsg
    call WriteHex                        ; EAX = match code
    call Crlf
    call Crlf
    PrintStr againMsg
AgainInput:
    call ReadChar
    or al, 20h
    cmp al, 'y'
    je  NewMatch
    cmp al, 'n'
    je  MatchExit
    jmp AgainInput
MatchExit:
    ret
PlayMatch ENDP

END main
