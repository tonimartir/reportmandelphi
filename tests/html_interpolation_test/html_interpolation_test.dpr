program html_interpolation_test;

(* The expressions of an HTML text (22-12-2026).

  A text with IsHtml can have expressions between braces. The value of
  {{expression}} is a text, printed as it is whatever characters it has: it used
  to be read as HTML, and a value like "a < b" lost a part or closed a format of
  the text around it. The value of {{{expression}}} is HTML. The expression can be
  written as an HTML editor saves it, with entities.

  The cases are in tests/html_parser_test/interpolation.txt, a copy of
  tests/HtmlTextParserTest/interpolation.txt of the .NET engine, which the
  JavaScript engine checks too. The segments of each result are checked by
  html_parser_test.

  Delphi and FPC. Exit code 0 when every case passes. *)

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
{$IFDEF UNIX}
  cwstring,
{$ENDIF}
{$IFDEF FPC}
  // The strings in UTF-8, as in a program of the LCL
  LazUTF8,
{$ENDIF}
  SysUtils, Classes, Variants,
  rptypes, rpreport, rpsubreport, rpsection, rplabelitem;

type
  // A label with access to the evaluation of its text
  TTestLabel = class(TRpLabel)
  public
    function EvaluateText(const AText: WideString): WideString;
  end;

function TTestLabel.EvaluateText(const AText: WideString): WideString;
begin
  Result := EvaluateHtmlExpressions(AText);
end;

function Interpolate(const ATemplate, AValue: WideString): WideString;
var
  LReport: TRpReport;
  LSection: TRpSection;
  LLabel: TTestLabel;

  procedure AddParam(const AName: string; AType: TRpParamType; const AParamValue: Variant);
  begin
    with LReport.Params.Add(AName) do
    begin
      ParamType := AType;
      Value := AParamValue;
    end;
  end;

begin
  LReport := TRpReport.Create(nil);
  try
    LReport.CreateNew;
    AddParam('A', rpParamString, AValue);
    AddParam('B', rpParamString, 'other');
    AddParam('C', rpParamString, '#0000ff');
    AddParam('N', rpParamInteger, 10);
    AddParam('D', rpParamString, Null);
    LReport.InitEvaluator;
    LReport.AddReportItemsToEvaluator(LReport.Evaluator);
    LSection := LReport.SubReports[0].SubReport.Sections[0].Section;
    LLabel := TTestLabel.Create(LReport);
    LSection.ReportComponents.Add.Component := LLabel;
    LLabel.IsHtml := True;
    Result := LLabel.EvaluateText(ATemplate);
  finally
    LReport.Free;
  end;
end;

// The lines of a file in UTF-8
procedure ReadLines(const AFileName: string; ALines: TStrings);
var
  LStream: TMemoryStream;
  LBytes: RawByteString;
begin
  LStream := TMemoryStream.Create;
  try
    LStream.LoadFromFile(AFileName);
    SetLength(LBytes, LStream.Size);
    LStream.ReadBuffer(LBytes[1], LStream.Size);
  finally
    LStream.Free;
  end;
  // An FPC string is UTF-8 already
  ALines.Text := {$IFDEF FPC}LBytes{$ELSE}UTF8ToString(LBytes){$ENDIF};
end;

function ToWide(const S: string): WideString;
begin
  Result := {$IFDEF FPC}UTF8Decode(S){$ELSE}S{$ENDIF};
end;

function FromWide(const S: WideString): string;
begin
  Result := {$IFDEF FPC}UTF8Encode(S){$ELSE}S{$ENDIF};
end;

function CasesFile: string;
var
  LFolder: string;
begin
  // The program is in a folder of its project
  LFolder := ExtractFilePath(ParamStr(0)) + '..' + PathDelim;
  Result := LFolder + '..' + PathDelim + 'html_parser_test' + PathDelim + 'interpolation.txt';
end;

var
  Lines: TStringList;
  i, Cases, Failures: Integer;
  Value, Given: string;
begin
  Cases := 0;
  Failures := 0;
  Lines := TStringList.Create;
  try
    try
      ReadLines(CasesFile, Lines);
      for i := 0 to Lines.Count - 3 do
      begin
        if Copy(Lines[i], 1, 2) <> '> ' then
          Continue;
        Inc(Cases);
        Value := StringReplace(Copy(Lines[i + 1], 3, Length(Lines[i + 1])), '\n', #10, [rfReplaceAll]);
        Given := '= ' + StringReplace(FromWide(Interpolate(ToWide(Copy(Lines[i], 3, Length(Lines[i]))),
          ToWide(Value))), #10, '\n', [rfReplaceAll]);
        if Given <> Lines[i + 2] then
        begin
          Inc(Failures);
          Writeln('[FAIL] ', Copy(Lines[i], 3, Length(Lines[i])));
          Writeln('  expected ', Lines[i + 2]);
          Writeln('  given    ', Given);
        end;
      end;
    except
      on E: Exception do
      begin
        Writeln('[FAIL] ', E.ClassName, ': ', E.Message);
        Inc(Failures);
      end;
    end;
  finally
    Lines.Free;
  end;
  if (Failures = 0) and (Cases > 0) then
    Writeln('ALL PASS (', Cases, ' cases)')
  else
    Writeln(Failures, ' FAILURE(S) of ', Cases, ' cases');
  ExitCode := Ord((Failures > 0) or (Cases = 0));
end.
