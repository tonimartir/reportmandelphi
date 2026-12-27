@echo off
rem Builds the test of several reports at once (the fonts the threads share)
rem (Delphi, Win64: a hundred reports with their fonts do not fit in 32 bits).
rem The Lazarus build is pdf_threads_test.lpi (lazbuild).
setlocal

set DCC_ROOT=C:\Program Files (x86)\Embarcadero\Studio\37.0
set DCC64="%DCC_ROOT%\bin\dcc64.exe"
set RPROOT=..\..
set NS=System;System.Win;Winapi;Vcl;Vcl.Imaging;Xml;Data;Data.Win;Datasnap;Datasnap.Win;Web;Soap;Bde

cd /d "%~dp0"
if not exist bin_x64 mkdir bin_x64
if not exist dcu_x64 mkdir dcu_x64

%DCC64% -B -CC -DDEBUG;UNICODE -E.\bin_x64 -NU.\dcu_x64 -U%RPROOT% -I%RPROOT% -R%RPROOT% -NS%NS% pdf_threads_test.dpr
if errorlevel 1 (
  echo BUILD FAILED
  exit /b 1
)
echo Build OK.
endlocal
