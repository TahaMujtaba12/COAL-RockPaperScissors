; ==========================================================================
; fileio.asm - file input/output module (Windows API)
; Written by: Hamza Tawhidi
; GitHub: <add repository link here>
; Saves and loads the scores of finished matches in rps_scores.dat
; ==========================================================================
INCLUDE RPS.inc

.data
fileName  BYTE "rps_scores.dat",0
hFile     DWORD 0                        ; file handle
bytesDone DWORD 0                        ; bytes written or read

.code
; ---------------------------------------------------------------
; SaveScores: writes nBytes from pData to the file (replaces the file).
; Output: EAX = 1 if saved, 0 if the file could not be created.
; ---------------------------------------------------------------
SaveScores PROC, pData:PTR DWORD, nBytes:DWORD
    INVOKE CreateFile, ADDR fileName, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  SaveFail
    mov hFile, eax
    INVOKE WriteFile, hFile, pData, nBytes, ADDR bytesDone, 0
    INVOKE CloseHandle, hFile
    mov eax, 1
    ret
SaveFail:
    xor eax, eax
    ret
SaveScores ENDP

; ---------------------------------------------------------------
; LoadScores: reads up to maxBytes from the file into pData.
; Output: EAX = number of bytes read (0 if the file does not exist).
; ---------------------------------------------------------------
LoadScores PROC, pData:PTR DWORD, maxBytes:DWORD
    INVOKE CreateFile, ADDR fileName, GENERIC_READ, 0, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  NoFile
    mov hFile, eax
    INVOKE ReadFile, hFile, pData, maxBytes, ADDR bytesDone, 0
    INVOKE CloseHandle, hFile
    mov eax, bytesDone
    ret
NoFile:
    xor eax, eax
    ret
LoadScores ENDP

END
