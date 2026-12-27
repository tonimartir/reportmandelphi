program pdf_threads_test;

{ Several reports at once, each in its thread, as in the web server (26-12-2026).

  The provider of the fonts of Linux (rpinfoprovft) shares the fonts between all
  the reports of the process, and nothing kept two of them from shaping with the
  same HarfBuzz font at the same time: access violations, or a PDF without any
  error with its letters on top of each other, because the other report had
  changed the size of the font meanwhile. The libraries (FreeType, HarfBuzz, ICU)
  could also be used by a report while another one was still loading them.

  1. Cold: the first reports of the process are printed at once.
  2. Warm: the same reports at once, several times.

  Every PDF has to be byte by byte the one printed alone, except its dates: an
  engine that only counts errors does not see the letters out of place.

  The reports are made here, without a database: the same few families in many
  sizes and styles, HTML, and scripts that need another font.

  Delphi (Windows: DirectWrite) and FPC (Linux: FreeType; macOS: Core Text).
  Parameters: threads (12) and rounds (8); fewer in a program of 32 bits, a report
  with Japanese takes a lot of memory. Exit code 0 when every check passes. }

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
{$IFDEF UNIX}
  cthreads, cwstring,
{$ENDIF}
{$IFDEF FPC}
  // The strings in UTF-8, as in a program of the LCL
  LazUTF8,
{$ENDIF}
{$IFDEF MSWINDOWS}
  ActiveX,
{$ENDIF}
  SysUtils, Classes,
  rptypes, rpreport, rpsubreport, rpsection, rplabelitem, rpprintitem,
  rppdfdriver;

const
  Kinds = 6;

type
  TPrintThread = class(TThread)
  protected
    procedure Execute; override;
  public
    First, Count: Integer;
    Pdf: array of UInt64;
    Error: array of string;
  end;

var
  Failures: Integer = 0;

procedure Check(AOk: Boolean; const AName, ADetail: string);
begin
  if AOk then
    WriteLn('[PASS] ', AName)
  else
  begin
    WriteLn('[FAIL] ', AName, ' -> ', ADetail);
    Inc(Failures);
  end;
end;

// One of the reports: each kind has its sizes, so that two of them at once ask
// the same fonts for different ones
function MakeReport(AKind: Integer): TRpReport;
const
  Families: array[0..2] of WideString = ('DejaVu Sans', 'Liberation Serif', 'Liberation Mono');
  WinFamilies: array[0..2] of WideString = ('Arial', 'Times New Roman', 'Courier New');
var
  LSub: TRpSubReport;
  LSection: TRpSection;
  LLabel: TRpLabel;
  I: Integer;
begin
  Result := TRpReport.Create(nil);
  LSub := Result.AddSubReport;
  LSection := LSub.Sections[LSub.FirstDetail].Section;
  LSection.Height := 14000;
  for I := 0 to 59 do
  begin
    LLabel := TRpLabel.Create(Result);
    LLabel.Name := 'L' + IntToStr(I);
    LLabel.PosX := (I mod 2) * 5200;
    LLabel.PosY := (I div 2) * 460;
    LLabel.Width := 5000;
    LLabel.Height := 450;
    LLabel.LFontName := Families[I mod 3];
    LLabel.WFontName := WinFamilies[I mod 3];
    LLabel.FontSize := 6 + (AKind * 5 + I) mod 17;
    LLabel.FontStyle := (I div 3) mod 4;
    LLabel.Type1Font := poEmbedded;
    LLabel.Transparent := True;
    case I mod 5 of
      // With digits and without Format: its decimal separator is of the process, and
      // the PDF writer changes it while it writes a number (rppdffile)
      0: LLabel.Text := WideString(IntToStr(1234 * (I + 1)) + '.50  ' + IntToStr(98765 div (I + 1)) + '.43');
      1: LLabel.Text := 'The quick brown fox ' + WideString(IntToStr(AKind));
      2: begin
           LLabel.IsHtml := True;
           LLabel.Text := 'HTML with <b>bold</b>, <i>italics</i> and <font size="5">another size</font>';
         end;
      // Arabic, Hebrew and Japanese
      3: LLabel.Text := WideString(#$0645#$0631#$062D#$0628#$0627) + ' ' + WideString(#$05E9#$05DC#$05D5#$05DD);
      4: LLabel.Text := WideString(#$65E5#$672C#$8A9E) + ' 5597.48';
    end;
    LSection.ReportComponents.Add.Component := LLabel;
  end;
end;

// The hash (FNV-1a) of the PDF of a kind of report, without the lines that have a
// date or an identifier. Not the PDF: a hundred of them do not fit in 32 bits
{$Q-}{$R-}
function PrintKind(AKind: Integer): UInt64;
const
  Volatile: array[0..5] of AnsiString = ('Date', '/ID', 'uuid', 'D:20', 'InstanceID', 'DocumentID');
var
  LReport: TRpReport;
  LStream: TMemoryStream;
  LAll, LLine: AnsiString;
  LStart, LEnd, K: Integer;
  LSkip: Boolean;
begin
  LStream := TMemoryStream.Create;
  try
    LReport := MakeReport(AKind);
    try
      PrintReportPDFStream(LReport, '', False, True, 1, 9999, 1, LStream, False, False, False);
    finally
      LReport.Free;
    end;
    SetString(LAll, PAnsiChar(LStream.Memory), LStream.Size);
  finally
    LStream.Free;
  end;
  if Copy(LAll, 1, 4) <> '%PDF' then
    raise Exception.Create('It is not a PDF');
  Result := UInt64($CBF29CE484222325);
  LStart := 1;
  while LStart <= Length(LAll) do
  begin
    LEnd := LStart;
    while (LEnd <= Length(LAll)) and (LAll[LEnd] <> #10) do
      Inc(LEnd);
    LSkip := False;
    if LEnd - LStart < 300 then
    begin
      LLine := Copy(LAll, LStart, LEnd - LStart);
      for K := Low(Volatile) to High(Volatile) do
        LSkip := LSkip or (Pos(Volatile[K], LLine) > 0);
    end;
    if not LSkip then
      for K := LStart to LEnd - 1 do
        Result := (Result xor Ord(LAll[K])) * UInt64($100000001B3);
    LStart := LEnd + 1;
  end;
end;

procedure TPrintThread.Execute;
var
  I: Integer;
begin
{$IFDEF MSWINDOWS}
  CoInitialize(nil);
{$ENDIF}
  for I := 0 to Count - 1 do
    try
      Pdf[I] := PrintKind((First + I) mod Kinds);
    except
      on E: Exception do
        Error[I] := E.ClassName + ': ' + E.Message;
    end;
{$IFDEF MSWINDOWS}
  CoUninitialize;
{$ENDIF}
end;

var
  Threads: array of TPrintThread;
  Reference: array[0..Kinds - 1] of UInt64;
  ThreadCount, Rounds: Integer;

// Each thread prints ACount reports, beginning with a different one
procedure RunThreads(ACount: Integer);
var
  I: Integer;
begin
  SetLength(Threads, ThreadCount);
  for I := 0 to ThreadCount - 1 do
  begin
    Threads[I] := TPrintThread.Create(True);
    Threads[I].First := I;
    Threads[I].Count := ACount;
    SetLength(Threads[I].Pdf, ACount);
    SetLength(Threads[I].Error, ACount);
  end;
  for I := 0 to ThreadCount - 1 do
    Threads[I].Start;
  for I := 0 to ThreadCount - 1 do
    Threads[I].WaitFor;
end;

procedure CompareThreads(const AName: string);
var
  I, J, LErrors, LDifferent: Integer;
  LFirst: string;
begin
  LErrors := 0;
  LDifferent := 0;
  LFirst := '';
  for I := 0 to High(Threads) do
  begin
    for J := 0 to Threads[I].Count - 1 do
      if Threads[I].Error[J] <> '' then
      begin
        Inc(LErrors);
        if LFirst = '' then
          LFirst := Threads[I].Error[J];
      end
      else if Threads[I].Pdf[J] <> Reference[(Threads[I].First + J) mod Kinds] then
        Inc(LDifferent);
    Threads[I].Free;
  end;
  Check(LErrors + LDifferent = 0, AName,
    Format('%d errors and %d PDF different of the one printed alone. %s', [LErrors, LDifferent, LFirst]));
end;

var
  K: Integer;
  Same: Boolean;
begin
  ThreadCount := StrToIntDef(ParamStr(1), 12);
  Rounds := StrToIntDef(ParamStr(2), 8);
  // This test is about the fonts. The PDF writer changes the decimal separator of the
  // process while it writes a number (rppdffile), so where it is a comma two reports at
  // once can also write a color as '0.00 0,00 0,00 RG'. To remove when that is solved.
  FormatSettings.DecimalSeparator := '.';
  try
{$IFDEF MSWINDOWS}
    CoInitialize(nil);
{$ENDIF}
    // Nothing of the engine has been used yet: the first reports load the libraries
    RunThreads(1);
    for K := 0 to Kinds - 1 do
      Reference[K] := PrintKind(K);
    CompareThreads(Format('Cold: %d reports at once, the first of the process', [ThreadCount]));

    Same := True;
    for K := 0 to Kinds - 1 do
      Same := Same and (PrintKind(K) = Reference[K]);
    Check(Same, 'Printed alone twice, a report gives the same PDF', 'the comparison is worth nothing');

    RunThreads(Rounds);
    CompareThreads(Format('Warm: %d threads, %d reports each', [ThreadCount, Rounds]));
  except
    on E: Exception do
      Check(False, 'The test', E.ClassName + ': ' + E.Message);
  end;
  if Failures = 0 then
    WriteLn('ALL PASSED')
  else
    WriteLn(Failures, ' FAILED');
  ExitCode := Failures;
end.
