program font_size_test;

{ Font sizes with decimals (31-12-2026).

  1. In an HTML text, the PDF writes the size its advances were laid out with. It
     was rounded to whole points: 7.5 came out as 8, bigger than its place.
  2. In an item, FontSizeDecimal reaches the PDF, the .rep in every format, the
     metafile, the SVG and the properties by name (the undo of the designers).
  3. Without decimals, the .rep and the metafile are the same as before: the older
     versions read them. With them, only a byte of the metafile changes.

  Delphi (Windows: DirectWrite) and FPC (Linux: FreeType; macOS: Core Text).
  Exit code 0 when every check passes. tests/FontSizeDecimalTest of the C# engine
  does the same. }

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
  SysUtils, Classes, Variants,
  rptypes, rpreport, rpsubreport, rpsection, rplabelitem, rpprintitem, rpmetafile,
  rpxmlstream, rppdfdriver;

var
  Failures: Integer = 0;

procedure Check(AOk: Boolean; const AName: string; const ADetail: string = '');
begin
  if AOk then
    WriteLn('[PASS] ', AName)
  else
  begin
    WriteLn('[FAIL] ', AName, ' -> ', ADetail);
    Inc(Failures);
  end;
end;

// Not with =: in 32 bits the numbers are compared with more digits than a Double has
function Same(A, B: Double): Boolean;
begin
  Result := Abs(A - B) < 1E-9;
end;

function MakeReport(const AText: string; ASize: Double; AHtml: Boolean = False;
  AType1Font: TRpType1Font = poEmbedded): TRpReport;
var
  LSub: TRpSubReport;
  LSection: TRpSection;
  LLabel: TRpLabel;
begin
  Result := TRpReport.Create(nil);
  LSub := Result.AddSubReport;
  LSection := LSub.Sections[LSub.FirstDetail].Section;
  LSection.Height := 3000;
  LLabel := TRpLabel.Create(Result);
  LLabel.Name := 'LABEL1';
  LLabel.Width := 10000;
  LLabel.Height := 1200;
  LLabel.WFontName := 'Arial';
  LLabel.LFontName := 'Liberation Sans';
  LLabel.FontSizeDecimal := ASize;
  LLabel.Type1Font := AType1Font;
  LLabel.IsHtml := AHtml;
  LLabel.Transparent := True;
  LLabel.Text := WideString(AText);
  LSection.ReportComponents.Add.Component := LLabel;
end;

function LabelOf(AReport: TRpReport): TRpLabel;
var
  LSub: TRpSubReport;
begin
  LSub := AReport.SubReports[0].SubReport;
  Result := TRpLabel(LSub.Sections[LSub.FirstDetail].Section.ReportComponents[0].Component);
end;

function StreamText(AStream: TMemoryStream): AnsiString;
begin
  SetLength(Result, AStream.Size);
  if AStream.Size > 0 then
    Move(AStream.Memory^, Result[1], AStream.Size);
end;

function PdfOf(AReport: TRpReport): AnsiString;
var
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    PrintReportPDFStream(AReport, '', False, True, 1, 9999, 1, LStream, False, False, False);
    Result := StreamText(LStream);
  finally
    LStream.Free;
    AReport.Free;
  end;
end;

// The size of the last Tf of a PDF
function LastSize(const APdf: AnsiString): string;
var
  I, J: Integer;
begin
  Result := 'none';
  for I := Length(APdf) - 3 downto 2 do
    if (APdf[I] = ' ') and (APdf[I + 1] = 'T') and (APdf[I + 2] = 'f') then
    begin
      J := I - 1;
      while APdf[J] <> ' ' do
        Dec(J);
      Exit(string(Copy(APdf, J + 1, I - J - 1)));
    end;
end;

// The mean advance of the glyphs of the line, that all are an H, as a font size
function AdvanceSize(const APdf: AnsiString): Double;
const
  Matrix = '1 0 0 1 ';
  // The H of Arial and of Liberation Sans
  WidthOfH = 1479 / 2048;
var
  LPos, LEnd, LCount, LCode: Integer;
  LX, LFirst: Double;
  LRest: AnsiString;
begin
  Result := 0;
  LCount := 0;
  LFirst := 0;
  LX := 0;
  LRest := APdf;
  LPos := Pos(AnsiString(Matrix), LRest);
  while LPos > 0 do
  begin
    Delete(LRest, 1, LPos + Length(Matrix) - 1);
    LEnd := Pos(AnsiString(' '), LRest);
    Val(string(Copy(LRest, 1, LEnd - 1)), LX, LCode);
    if LCount = 0 then
      LFirst := LX;
    Inc(LCount);
    LPos := Pos(AnsiString(Matrix), LRest);
  end;
  if LCount > 1 then
    Result := (LX - LFirst) / (LCount - 1) / WidthOfH;
end;

procedure TestPdf;
const
  Html: array[0..6, 0..1] of string = (('7.5pt', '7.5'), ('10.5pt', '10.5'), ('32.5px', '32.5'),
    ('small', '9.75'), ('x-small', '7.5'), ('9.96pt', '9.96'), ('12pt', '12'));
  Items: array[0..4] of Double = (8, 7.5, 8.25, 9.99, 0.5);
var
  I, LCode: Integer;
  LPdf: AnsiString;
  LSize: Double;
begin
  for I := 0 to High(Html) do
  begin
    LPdf := PdfOf(MakeReport('<span style="font-size:' + Html[I, 0] + '">HHHHHHHH</span>', 11, True));
    Check(LastSize(LPdf) = Html[I, 1], 'HTML text of ' + Html[I, 0], LastSize(LPdf));
    Val(Html[I, 1], LSize, LCode);
    Check(Abs(AdvanceSize(LPdf) - LSize) < 0.1, 'its advances have that size', FloatToStr(AdvanceSize(LPdf)));
  end;
  for I := 0 to High(Items) do
  begin
    LPdf := PdfOf(MakeReport('Text', Items[I]));
    Check(LastSize(LPdf) = RpFontSizeToText(Items[I]), 'Item of ' + RpFontSizeToText(Items[I]), LastSize(LPdf));
    LPdf := PdfOf(MakeReport('Text', Items[I], True));
    Check(LastSize(LPdf) = RpFontSizeToText(Items[I]), 'Item of ' + RpFontSizeToText(Items[I]) + ' with HTML', LastSize(LPdf));
    LPdf := PdfOf(MakeReport('Text', Items[I], False, poHelvetica));
    Check(LastSize(LPdf) = RpFontSizeToText(Items[I]), 'Item of ' + RpFontSizeToText(Items[I]) + ' in a standard font', LastSize(LPdf));
  end;
end;

procedure TestProperties;
var
  LReport: TRpReport;
  LLabel: TRpLabel;
begin
  LReport := MakeReport('Text', 7.5);
  try
    LLabel := LabelOf(LReport);
    Check((LLabel.FontSize = 7) and (LLabel.FontSizeHundredths = 50), '7.5 is 7 and 50 hundredths');
    Check(VarType(LLabel.GetItemProperty('fontSize')) = varDouble, 'By name, a number with decimals');
    LLabel.FontSize := 9;
    Check(Same(LLabel.FontSizeDecimal, 9), 'Setting FontSize leaves no decimals', FloatToStr(LLabel.FontSizeDecimal));
    Check(VarType(LLabel.GetItemProperty('fontSize')) <> varDouble, 'By name, an integer without them');
    LLabel.SetItemProperty('fontSize', 10.25);
    Check(Same(LLabel.FontSizeDecimal, 10.25), 'Set by name, as the undo does', FloatToStr(LLabel.FontSizeDecimal));
    LLabel.FontSizeDecimal := 7.996;
    Check((LLabel.FontSize = 8) and (LLabel.FontSizeHundredths = 0), '7.996 is 8');
    LReport.SetItemProperty('fontSize', 8.5);
    Check(Same(LReport.FontSizeDecimal, 8.5), 'The size of the report by name', FloatToStr(LReport.FontSizeDecimal));
    LReport.AssignDefaultFontTo(LLabel);
    Check(Same(LLabel.FontSizeDecimal, 8.5), 'The size of the report in an item', FloatToStr(LLabel.FontSizeDecimal));
  finally
    LReport.Free;
  end;
  Check(RpFontSizeToText(9.75) = '9.75', 'Size as text', RpFontSizeToText(9.75));
  Check(RpFontSizeToText(7.05) = '7.05', 'Size as text, hundredths', RpFontSizeToText(7.05));
  Check(RpFontSizeToDisplay(7.5) = '7,5', 'Size for the user, with a comma', RpFontSizeToDisplay(7.5));
  Check((RpDisplayToFontSize('7,5', 1) = 7.5) and (RpDisplayToFontSize('7.5', 1) = 7.5) and
    (RpDisplayToFontSize('x', 1) = 1), 'Size written by the user, with a comma or a point');
  Check((RpFontSizeFromDialog(8, 8.25) = 8) and (RpFontSizeFromDialog(10, 7.5) = 7.5) and
    (RpFontSizeFromDialog(7.5, 9.75) = 10) and (RpFontSizeFromDialog(7.5, 7.5) = 7.5), 'Size of a font dialog');
end;

function Rep(AReport: TRpReport; AFormat: TRpStreamFormat): AnsiString;
var
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    AReport.StreamFormat := AFormat;
    AReport.SaveToStream(LStream);
    Result := StreamText(LStream);
  finally
    LStream.Free;
  end;
end;

function FromRep(const ARep: AnsiString): TRpReport;
var
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    LStream.Write(ARep[1], Length(ARep));
    LStream.Position := 0;
    Result := TRpReport.Create(nil);
    Result.LoadFromStream(LStream);
  finally
    LStream.Free;
  end;
end;

function Without(const AText, APart: AnsiString): AnsiString;
begin
  Result := AnsiString(StringReplace(string(AText), string(APart), '', [rfReplaceAll]));
end;

procedure TestRep;
const
  Formats: array[0..4] of string = ('zlib', 'text', 'binary', 'XML', 'XML zlib');
var
  LWhole, LDecimals, LLoaded: TRpReport;
  LRep, LWholeRep: AnsiString;
  LFormat: TRpStreamFormat;
begin
  LWhole := MakeReport('Text', 7);
  LDecimals := MakeReport('Text', 7.05);
  try
    LDecimals.FontSizeDecimal := 10.5;
    for LFormat := Low(TRpStreamFormat) to High(TRpStreamFormat) do
    begin
      LRep := Rep(LDecimals, LFormat);
      LLoaded := FromRep(LRep);
      try
        Check((Same(LabelOf(LLoaded).FontSizeDecimal, 7.05)) and (Same(LLoaded.FontSizeDecimal, 10.5)),
          '.rep in ' + Formats[Ord(LFormat)] + ': read again',
          FloatToStr(LabelOf(LLoaded).FontSizeDecimal) + ' ' + FloatToStr(LLoaded.FontSizeDecimal));
      finally
        LLoaded.Free;
      end;
      LWholeRep := Rep(LWhole, LFormat);
      if not (LFormat in [rpStreamzlib, rpStreamXMLZlib]) then
        Check(Pos('undredths', string(LWholeRep)) = 0, '.rep in ' + Formats[Ord(LFormat)] + ' without decimals: as always');
    end;
    LWholeRep := Rep(LWhole, rpStreamXML);
    LRep := Rep(LDecimals, rpStreamXML);
    Check(Pos('<FONTSIZE type="Integer" hundredths="5">7</FONTSIZE>', string(LRep)) > 0, '.rep in XML: the hundredths of the item');
    Check(Without(Without(LRep, ' hundredths="50"'), ' hundredths="5"') = LWholeRep, '.rep in XML: nothing else changes');
    LLoaded := FromRep(AnsiString(StringReplace(string(LRep), 'hundredths="5"', 'hundredths="-5"', [])));
    try
      Check(Same(LabelOf(LLoaded).FontSizeDecimal, 7), '.rep in XML: a value that is not valid is ignored');
    finally
      LLoaded.Free;
    end;
  finally
    LWhole.Free;
    LDecimals.Free;
  end;
end;

function MetaOf(AReport: TRpReport): AnsiString;
var
  LStream: TMemoryStream;
  LDriver: TRpPDFDriver;
begin
  LStream := TMemoryStream.Create;
  LDriver := TRpPDFDriver.Create;
  try
    AReport.PrintAll(LDriver);
    AReport.Metafile.SaveToStream(LStream, False);
    Result := StreamText(LStream);
  finally
    LStream.Free;
    AReport.Free;
  end;
end;

procedure TestMetafile;
var
  LWhole, LDecimals: AnsiString;
  LMeta: TRpMetafileReport;
  LStream: TMemoryStream;
  I, LChanged: Integer;
begin
  LWhole := MetaOf(MakeReport('Text', 7));
  LDecimals := MetaOf(MakeReport('Text', 7.05));
  LChanged := 0;
  if Length(LWhole) = Length(LDecimals) then
    for I := 1 to Length(LWhole) do
      if LWhole[I] <> LDecimals[I] then
        Inc(LChanged);
  Check(LChanged = 1, 'Metafile: a single byte changes', IntToStr(LChanged));
  LMeta := TRpMetafileReport.Create(nil);
  LStream := TMemoryStream.Create;
  try
    LStream.Write(LDecimals[1], Length(LDecimals));
    LStream.Position := 0;
    LMeta.LoadFromStream(LStream);
    Check(Same(RpMetaFontSize(LMeta.Pages[0].Objects[0]), 7.05), 'Metafile: read again',
      FloatToStr(RpMetaFontSize(LMeta.Pages[0].Objects[0])));
  finally
    LStream.Free;
    LMeta.Free;
  end;
end;

begin
{$IFDEF MSWINDOWS}
  CoInitialize(nil);
{$ENDIF}
  // A comma in the numbers of the process: none can reach a file
  {$IFDEF FPC}DefaultFormatSettings{$ELSE}FormatSettings{$ENDIF}.DecimalSeparator := ',';
  {$IFDEF FPC}DefaultFormatSettings{$ELSE}FormatSettings{$ENDIF}.ThousandSeparator := '.';
  try
    TestPdf;
    TestProperties;
    TestRep;
    TestMetafile;
  except
    on E: Exception do
      Check(False, E.ClassName, E.Message);
  end;
  if Failures = 0 then
    WriteLn('ALL PASSED')
  else
    WriteLn(Failures, ' FAILED');
  if Failures > 0 then
    Halt(1);
end.
