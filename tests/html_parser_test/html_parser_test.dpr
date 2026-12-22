program html_parser_test;

{ The HTML of a text, as segments (22-12-2026).

  Lists, headings, links and tables print as lines of text, and the colors,
  sizes and fonts of CSS are read as a browser does. The cases are in
  cases.txt, a copy of tests/HtmlTextParserTest/cases.txt of the .NET engine,
  which the JavaScript engine checks too, for the three to print the same.

  Delphi and FPC. Exit code 0 when every case passes. }

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
{$IFDEF UNIX}
  cwstring,
{$ENDIF}
  SysUtils, Classes,
  rphtmlparser;

function FormatOf(Segment: THtmlSegment): string;
var
  Settings: TFormatSettings;

  procedure Add(const S: string);
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + S;
  end;

var
  Style: string;
begin
  Result := '';
  Style := '';
  if hsBold in Segment.Styles then Style := Style + 'B';
  if hsItalic in Segment.Styles then Style := Style + 'I';
  if hsUnderline in Segment.Styles then Style := Style + 'U';
  if hsStrikeOut in Segment.Styles then Style := Style + 'S';
  if Style <> '' then
    Add(Style);
  if Segment.FontFamily <> 'Def' then
    Add('f=' + Segment.FontFamily);
  if Segment.HasFontSize then
  begin
    FillChar(Settings, SizeOf(Settings), 0);
    Settings.DecimalSeparator := '.';
    Add('z=' + FormatFloat('0.##', Segment.FontSize, Settings));
  end;
  if Segment.HasColor then
    Add('c=' + IntToHex(Segment.Color, 6));
  if Segment.HasBackColor then
    Add('b=' + IntToHex(Segment.BackColor, 6));
  if HtmlAlignText(Segment.Align) <> '' then
    Add('a=' + HtmlAlignText(Segment.Align));
end;

// The runs of the other engines: here a new line is always a segment, there it
// is joined to the text with its same format
function Describe(const Html: string): string;
var
  Segments: THtmlSegmentList;
  i: Integer;
  Text, Format, Next: string;

  procedure Close;
  begin
    if Text = '' then
      Exit;
    Text := StringReplace(Text, #13#10, '\n', [rfReplaceAll]);
    Text := StringReplace(Text, #10, '\n', [rfReplaceAll]);
    Result := Result + '[' + Text;
    if Format <> '' then
      Result := Result + '{' + Format + '}';
    Result := Result + ']';
  end;

begin
  Result := '';
  Text := '';
  Format := '';
  Segments := ParseHtml(Html, 'Def');
  try
    for i := 0 to Segments.Count - 1 do
    begin
      Next := FormatOf(Segments[i]);
      if Next <> Format then
      begin
        Close;
        Text := '';
        Format := Next;
      end;
      Text := Text + Segments[i].Text;
    end;
    Close;
  finally
    Segments.Free;
  end;
end;

function ReadLines(const FileName: string): TStringList;
var
  Stream: TMemoryStream;
  Bytes: RawByteString;
  Index, First: Integer;
begin
  Result := TStringList.Create;
  Stream := TMemoryStream.Create;
  try
    Stream.LoadFromFile(FileName);
    SetLength(Bytes, Stream.Size);
    Stream.ReadBuffer(Bytes[1], Stream.Size);
  finally
    Stream.Free;
  end;
  First := 1;
  for Index := 1 to Length(Bytes) do
    if Bytes[Index] = #10 then
    begin
      // An FPC string is UTF-8 already
      Result.Add({$IFDEF FPC}Copy{$ELSE}UTF8ToString(Copy{$ENDIF}(Bytes, First,
        Index - First - Ord((Index > First) and (Bytes[Index - 1] = #13))){$IFNDEF FPC}){$ENDIF});
      First := Index + 1;
    end;
end;

function CasesFile: string;
begin
  // Next to the program, or in the folder of the project
  Result := ExtractFilePath(ParamStr(0)) + 'cases.txt';
  if not FileExists(Result) then
    Result := ExtractFilePath(ParamStr(0)) + '..' + PathDelim + 'cases.txt';
end;

var
  Lines: TStringList;
  i, Cases, Failures: Integer;
  Html, Expected, Given: string;
begin
  // A decimal comma, for the sizes of CSS (12.5pt) not to depend on it
{$IFDEF FPC}
  DefaultFormatSettings.DecimalSeparator := ',';
{$ELSE}
  FormatSettings.DecimalSeparator := ',';
{$ENDIF}
  Cases := 0;
  Failures := 0;
  try
    Lines := ReadLines(CasesFile);
    try
      for i := 0 to Lines.Count - 2 do
      begin
        if Copy(Lines[i], 1, 2) <> '> ' then
          Continue;
        Inc(Cases);
        Html := Copy(Lines[i], 3, Length(Lines[i]));
        Expected := Copy(Lines[i + 1], 3, Length(Lines[i + 1]));
        Given := Describe(StringReplace(Html, '\n', #10, [rfReplaceAll]));
        if Given <> Expected then
        begin
          Inc(Failures);
          Writeln('[FAIL] ', Html);
          Writeln('  expected ', Expected);
          Writeln('  given    ', Given);
        end;
      end;
    finally
      Lines.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln('[FAIL] ', E.ClassName, ': ', E.Message);
      Inc(Failures);
    end;
  end;
  if (Failures = 0) and (Cases > 0) then
    Writeln('ALL PASS (', Cases, ' cases)')
  else
    Writeln(Failures, ' FAILURE(S) of ', Cases, ' cases');
  ExitCode := Ord((Failures > 0) or (Cases = 0));
end.
