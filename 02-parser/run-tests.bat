@echo off
cd /d "%~dp0"
if exist build rmdir /s /q build
mkdir build
java -cp ..\javacc.jar javacc -OUTPUT_DIRECTORY=build Parser.jj > nul
if errorlevel 1 (
  echo javacc refused Parser.jj . run  run.bat  to read the error.
  pause
  exit /b 1
)
javac -nowarn -d build build\*.java
if errorlevel 1 (
  echo javac refused the generated code . run  run.bat  to read the error.
  pause
  exit /b 1
)
echo.
echo   ==========================================
echo    tests
echo   ==========================================
echo.
for %%f in (tests\*.txt) do (
  java -cp build Parser "%%f" > nul 2>&1
  if errorlevel 1 (echo    [ fail ]  %%~nxf) else (echo    [  ok  ]  %%~nxf)
)
echo.
echo   a file fails until you finish its question.
echo.
pause
