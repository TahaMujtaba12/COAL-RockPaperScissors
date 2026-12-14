; ==========================================================================
; logic.asm - game logic module
; Written by: Hamza Tawhidi
; GitHub: <add repository link here>
; Contains: own random generator (LCG), winner lookup in a 2D table,
;           2D string table, bit operations, shifts and rotates.
; ==========================================================================
INCLUDE RPS.inc

.data
seedVal   DWORD 12345                    ; state of our linear congruential generator

; 2D array of numbers (3 x 3): row = player move, column = computer move
; value 0 = draw, 1 = player wins, 2 = computer wins
outcomeTbl BYTE 0, 2, 1                  ; player Rock
           BYTE 1, 0, 2                  ; player Paper
           BYTE 2, 1, 0                  ; player Scissors

; 2D array of strings (3 rows, 9 bytes each, padded with zeros)
moveNames  BYTE "Rock",0,0,0,0,0
           BYTE "Paper",0,0,0,0
           BYTE "Scissors",0

mcode      ResultPack <>                 ; union variable used by MatchCode

.code
; ---------------------------------------------------------------
; SeedRandom: seeds our generator from the system clock.
; ---------------------------------------------------------------
SeedRandom PROC
    INVOKE GetTickCount                  ; Windows API: milliseconds since start
    or eax, 1                            ; make sure the seed is never zero
    mov seedVal, eax
    ret
SeedRandom ENDP

; ---------------------------------------------------------------
; NextRandom: linear congruential generator.
; seed = seed * 1103515245 + 12345   then   result = (seed >> 16) mod rng
; Input : rng = upper limit (result is 0 .. rng-1)   Output: EAX
; ---------------------------------------------------------------
NextRandom PROC USES ecx edx, rng:DWORD
    mov eax, seedVal
    mov ecx, 1103515245
    mul ecx                              ; EDX:EAX = seed * multiplier
    add eax, 12345
    mov seedVal, eax
    shr eax, 16                          ; use the high bits (better quality)
    and eax, 7FFFh
    xor edx, edx
    div rng                              ; EDX = EAX mod rng
    mov eax, edx
    ret
NextRandom ENDP

; ---------------------------------------------------------------
; ComputerMove: returns the computer's move (0, 1 or 2) in EAX.
; Conditional assembly chooses the generator at build time.
; ---------------------------------------------------------------
ComputerMove PROC
IF USE_IRVINE_RANDOM
    mov eax, 3
    call RandomRange                     ; Irvine32 generator
ELSE
    INVOKE NextRandom, 3                 ; our own generator
ENDIF
    ret
ComputerMove ENDP

; ---------------------------------------------------------------
; CheckWinner: looks the result up in the 2D table.
; Input : pmv = player move, cmv = computer move
; Output: EAX = 0 draw, 1 player wins, 2 computer wins
; Address = base + (row * 3) + column  (base-index addressing)
; ---------------------------------------------------------------
CheckWinner PROC USES ebx esi, pmv:DWORD, cmv:DWORD
    lea ebx, outcomeTbl                  ; base
    mov esi, pmv
    imul esi, esi, 3                     ; row * 3
    add esi, cmv                         ; + column
    movzx eax, BYTE PTR [ebx+esi]        ; base + index
    ret
CheckWinner ENDP

; ---------------------------------------------------------------
; GetMoveName: returns in EDX the address of the move's name string.
; ---------------------------------------------------------------
GetMoveName PROC USES ebx esi, mv:DWORD
    lea ebx, moveNames                   ; base of the 2D string table
    mov esi, mv
    imul esi, esi, 9                     ; each row is 9 bytes
    lea edx, [ebx+esi]
    ret
GetMoveName ENDP

; ---------------------------------------------------------------
; OutcomeIsWin: EAX = 1 if the outcome code is 1 (player won), else 0.
; ---------------------------------------------------------------
OutcomeIsWin PROC, oc:DWORD
    cmp oc, 1
    sete al                              ; set AL to 1 when equal
    movzx eax, al
    ret
OutcomeIsWin ENDP

; ---------------------------------------------------------------
; BitsSet: counts the 1 bits in a number using RCR (rotate through carry).
; ---------------------------------------------------------------
BitsSet PROC USES ebx ecx, val:DWORD
    mov eax, val
    xor ebx, ebx                         ; counter
    mov ecx, 32
    clc                                  ; start with carry = 0
CountLoop:
    rcr eax, 1                           ; lowest bit goes into the carry flag
    jnc NoBit
    inc ebx                              ; INC does not change the carry flag
NoBit:
    loop CountLoop
    mov eax, ebx
    ret
BitsSet ENDP

; ---------------------------------------------------------------
; ReverseByte: reverses the 8 bits of the low byte using SHR and RCL.
; ---------------------------------------------------------------
ReverseByte PROC USES ebx ecx, val:DWORD
    mov eax, val
    xor ebx, ebx
    mov ecx, 8
RevLoop:
    shr al, 1                            ; lowest bit of AL goes into the carry
    rcl bl, 1                            ; carry enters BL from the right
    loop RevLoop
    movzx eax, bl
    ret
ReverseByte ENDP

; ---------------------------------------------------------------
; MatchCode: builds a short code for a finished match from its score.
; Uses SHL, OR, ROL, XOR, ROR and the union (DWORD seen as bytes).
; ---------------------------------------------------------------
MatchCode PROC, pw:DWORD, pl:DWORD, pd:DWORD
    mov eax, pw
    shl eax, 8
    or  eax, pl
    shl eax, 8
    or  eax, pd                          ; 00PPLLDD
    rol eax, 5
    xor eax, 0A5A5h
    ror eax, 3
    mov mcode.asDword, eax               ; store the whole DWORD
    movzx eax, mcode.asBytes[0]          ; read the lowest byte of the same memory
    INVOKE ReverseByte, eax
    mov mcode.asBytes[0], al             ; write the reversed byte back
    mov eax, mcode.asDword
    ret
MatchCode ENDP

END
