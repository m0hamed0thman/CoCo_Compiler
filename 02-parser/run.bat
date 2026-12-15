@echo off
cd /d "%~dp0"
set JJ=%1
if "%JJ%"=="" set JJ=Parser.jj
set IN=%2
if "%IN%"=="" set IN=tests\00-declaration.txt
if exist build rmdir /s /q build
mkdir build
@echo on

java -cp ..\javacc.jar javacc -OUTPUT_DIRECTORY=build %JJ%

@echo off
if errorlevel 1 (echo. & echo   javacc stopped . fix the error above and run again . & echo. & pause & exit /b 1)
@echo on

javac -d build build\*.java

@echo off
if errorlevel 1 (echo. & echo   javac stopped . fix the error above and run again . & echo. & pause & exit /b 1)
@echo on

java -cp build Parser %IN%

@echo off
echo.
pause
