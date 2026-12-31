@echo off
rem Builds the test of the metafiles of every engine
rem (Delphi, Win64).
rem The Lazarus build is metafile_engines_test.lpi (lazbuild).
setlocal

set DCC_ROOT=C:\Program Files (x86)\Embarcadero\Studio\37.0
set DCC64="%DCC_ROOT%\bin\dcc64.exe"
set RPROOT=..\..
set NS=System;System.Win;Winapi;Vcl;Vcl.Imaging;Xml;Data;Data.Win;Datasnap;Datasnap.Win;Web;Soap;Bde

cd /d "%~dp0"
if not exist bin_x64 mkdir bin_x64
if not exist dcu_x64 mkdir dcu_x64

%DCC64% -B -CC -DDEBUG;UNICODE -E.\bin_x64 -NU.\dcu_x64 -U%RPROOT% -I%RPROOT% -R%RPROOT% -NS%NS% metafile_engines_test.dpr
if errorlevel 1 (
  echo BUILD FAILED
  exit /b 1
)
echo Build OK.
endlocal
