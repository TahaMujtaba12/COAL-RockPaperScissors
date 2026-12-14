@echo off
cd /d "%~dp0"
echo ===== Rock Paper Scissors: build and run =====
echo.
if not exist "%~dp0Irvine\Irvine32.lib" echo Irvine folder is missing next to this file. & goto :end
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "MSB="
if exist "%VSWHERE%" for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do set "MSB=%%i"
if not defined MSB echo MSBuild was not found. Open RockPaperScissors.sln in Visual Studio 2022 and press Ctrl+F5. & goto :end
echo Using %MSB%
echo.
"%MSB%" RockPaperScissors.vcxproj /nologo /v:m /p:Configuration=Debug /p:Platform=Win32
if errorlevel 1 echo BUILD FAILED & goto :end
echo.
echo BUILD OK. Starting the game...
echo.
"%~dp0Debug\RockPaperScissors.exe"
:end
echo.
pause
