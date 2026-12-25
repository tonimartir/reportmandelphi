program text_driver_test;

{ The lines of the text driver (rptextdriver, 25-12-2026): the texts that do not
  fit in their box, the line spacing of the receipt printers, and bold and
  underline in the ones of ESC ! n.

  The same rules and cases are in the C# engine (Reportman.Drawing
  PrintOutText.cs, tests/EscPosReceiptTest/TextLineChecks.cs) and in TypeScript
  (reportman-export, test/text-lines.test.ts).

  With a folder as parameter it also writes there what each driver prints, to
  compare it with the other engines.

  Delphi and FPC (with FORWEBAX defined). Exit code 0 when every check passes. }

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, Types,
  rptypes, rpmunits, rpmetafile, rptextdriver;

const
  COL = 120; // one column at 12 cpi (10 points)
  TM = 'EPSONTM88II';
  AL_LEFT = 1;
  AL_RIGHT = 2;
  AL_CENTER = 4;

type
  TText = record
    Value: WideString;
    Column, Row, Width, Rows, Align, Style: Integer;
  end;

var
  Failures: Integer = 0;

procedure Check(Ok: Boolean; const Name, Detail: string);
begin
  if Ok then
    Writeln('[PASS] ', Name)
  else
  begin
    Writeln('[FAIL] ', Name, ' -> ', Detail);
    Inc(Failures);
  end;
end;

function T(const Value: WideString; Column, Width: Integer; Align: Integer = AL_LEFT;
  Style: Integer = 0; Row: Integer = 0; Rows: Integer = 1): TText;
begin
  Result.Value := Value;
  Result.Column := Column;
  Result.Width := Width;
  Result.Align := Align;
  Result.Style := Style;
  Result.Row := Row;
  Result.Rows := Rows;
end;

function Print(const Driver: string; Lpi: Integer; const Texts: array of TText): AnsiString;
var
  Meta: TRpMetafileReport;
  Printer: TRpTextDriver;
  Item: TRpTextObject;
  I, RowHeight: Integer;
begin
  RowHeight := 144000 div Lpi;
  Meta := TRpMetafileReport.Create(nil);
  try
    Meta.LinesPerInch := Lpi;
    Meta.PageSize := -1;
    Meta.CustomX := 38 * COL;
    Meta.CustomY := 4 * RowHeight;
    Meta.NewPage;
    for I := 0 to High(Texts) do
    begin
      FillChar(Item, SizeOf(Item), 0);
      Item.Text := Texts[I].Value;
      Item.LFontName := 'Helvetica';
      Item.WFontName := 'Arial';
      Item.FontSize := 10;
      Item.FontStyle := Texts[I].Style;
      Item.Alignment := Texts[I].Align;
      Item.PrintStep := rpselectsize;
      Meta.Pages[0].NewTextObject(Texts[I].Row * RowHeight, Texts[I].Column * COL,
        Texts[I].Width * COL, Texts[I].Rows * RowHeight, Item, $FFFFFF, True);
    end;
    Printer := TRpTextDriver.Create;
    try
      Printer.LoadOemConvert := False;
      Printer.ForceDriverName := Driver;
      Printer.NewDocument(Meta, 1, False);
      Printer.DrawPage(Meta.Pages[0]);
      Printer.EndDocument;
      SetLength(Result, Printer.MemStream.Size);
      Move(Printer.MemStream.Memory^, Result[1], Length(Result));
    finally
      Printer.Free;
    end;
  finally
    Meta.Free;
  end;
end;

// The lines without their escape codes nor the spaces at their end
function Said(const Bytes: AnsiString; Line: Integer = 0): string;
var
  I: Integer;
  Clean: string;
  Lines: TStringList;
begin
  Clean := '';
  I := 1;
  while I <= Length(Bytes) do
  begin
    if Bytes[I] = #27 then
    begin
      Inc(I);
      case Bytes[I] of
        '!', 't', '3', '-', 'r', 'x', 'U', 'C': Inc(I);
        'p': Inc(I, 3);
      end;
    end
    else
      if (Bytes[I] >= ' ') or (Bytes[I] = #10) then
        Clean := Clean + Char(Bytes[I]);
    Inc(I);
  end;
  Lines := TStringList.Create;
  try
    Lines.Text := Clean;
    Result := TrimRight(Lines[Line]);
  finally
    Lines.Free;
  end;
end;

procedure Says(const Name: string; const Got, Expected: string);
begin
  Check(Got = Expected, Name, '"' + Got + '", expected "' + Expected + '"');
end;

function Hex(const Bytes: AnsiString): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Bytes) do
    Result := Result + IntToHex(Ord(Bytes[I]), 2) + ' ';
end;

procedure TestFit;
const
  CHEESE = 'Parmigiano Reggiano 24 Months';
begin
  Says('Fit: a long description leaves the amount alone',
    Said(Print(TM, 600, [T(CHEESE, 0, 23), T('159.00', 24, 8, AL_RIGHT)])), 'Parmigiano Reggiano 24    159.00');
  Says('Fit: the last letter that fits is printed', Said(Print(TM, 600, [T('ABCDE', 0, 3)])), 'ABC');
  Says('Fit: a long text to the right stays in its box', Said(Print(TM, 600, [T('ABCDE', 4, 3, AL_RIGHT)])), '    ABC');
  Says('Fit: and centered', Said(Print(TM, 600, [T('ABCDE', 4, 3, AL_CENTER)])), '    ABC');
  Says('Fit: a figure is written whole', Said(Print(TM, 600, [T('120', 0, 2)])), '120');
  Says('Fit: a date', Said(Print(TM, 600, [T('25/12/2026', 0, 7)])), '25/12/2026');
  Says('Fit: a figure to the right', Said(Print(TM, 600, [T('120', 4, 2, AL_RIGHT)])), '   120');
  Says('Fit: longer than all it has on its left', Said(Print(TM, 600, [T('1234567', 1, 2, AL_RIGHT)])), '1234567');
  Says('Fit: a text that fits is the same', Said(Print(TM, 600, [T('12', 3, 2)])), '   12');
  Says('Fit: spaces beyond the box', Said(Print(TM, 600, [T('AB   ', 0, 3)])), 'AB');
  Says('Fit: several lines, the first', Said(Print(TM, 600, [T('ABCD'#10'1234'#10'ab', 0, 3, AL_LEFT, 0, 0, 3)]), 0), 'ABC');
  Says('Fit: several lines, the second', Said(Print(TM, 600, [T('ABCD'#10'1234'#10'ab', 0, 3, AL_LEFT, 0, 0, 3)]), 1), '1234');
  Says('Fit: several lines, the third', Said(Print(TM, 600, [T('ABCD'#10'1234'#10'ab', 0, 3, AL_LEFT, 0, 0, 3)]), 2), 'ab');
  Says('Overlap: DUO DE FOIE and -1', Said(Print(TM, 600, [T(' DUO DE FOIE', 1, 14), T('-1', 0, 2)])), '-1DUO DE FOIE');
end;

procedure Spacing(const Driver: string; Lpi: Integer; const Code: AnsiString);
var
  Bytes: AnsiString;
begin
  Bytes := Print(Driver, Lpi, [T('x', 0, 4)]);
  Check(Pos(Code, Bytes) > 0, 'Line spacing: ' + Driver + ' at ' + IntToStr(Lpi) + ' is ' + Hex(Code), Hex(Bytes));
end;

procedure TestStyles(const Driver: string; Step: Integer);
var
  Bytes, Master: AnsiString;
  Bits: array [0..2] of Integer;
  Names: array [0..2] of AnsiString;
  I: Integer;
begin
  Bits[0] := 8;
  Bits[1] := 128;
  Bits[2] := 136;
  Names[0] := 'neg';
  Names[1] := 'sub';
  Names[2] := 'dos';
  Bytes := Print(Driver, 600, [T('neg', 0, 4, AL_LEFT, 1), T('sub', 5, 4, AL_LEFT, 4), T('dos', 10, 4, AL_LEFT, 5), T('nada', 15, 5)]);
  for I := 0 to 2 do
  begin
    SetLength(Master, 3);
    Master[1] := #27;
    Master[2] := '!';
    Master[3] := AnsiChar(Step or Bits[I]);
    Check(Pos(Master + Names[I], Bytes) > 0, 'ESC ! with the step and the style: ' + Driver + ' ' + string(Names[I]), Hex(Bytes));
  end;
  Master[3] := AnsiChar(Step);
  Check(Pos(Master + 'nada', Bytes) > 0, 'ESC ! with the step alone: ' + Driver, Hex(Bytes));
end;

procedure WriteSamples(const Folder: string);
const
  DRIVERS: array [0..5] of string = ('PLAIN', 'EPSON', 'EPSON-ESCP', 'EPSONTMU210', 'EPSONTM88II', 'EPSONTM88IICUT');
var
  I: Integer;
  Bytes: AnsiString;
  Stream: TFileStream;
begin
  for I := 0 to High(DRIVERS) do
  begin
    Bytes := Print(DRIVERS[I], 800, [T('Parmigiano Reggiano 24 Months', 0, 23), T('159.00', 24, 8, AL_RIGHT),
      T('120', 0, 2, AL_LEFT, 0, 1), T('Negrita', 5, 10, AL_LEFT, 1, 1), T('Subrayado', 18, 10, AL_LEFT, 4, 1),
      T('Descripcion larga a la derecha', 2, 12, AL_RIGHT, 0, 2), T('25/12/2026', 20, 7, AL_LEFT, 0, 2)]);
    Stream := TFileStream.Create(IncludeTrailingPathDelimiter(Folder) + DRIVERS[I] + '.txt', fmCreate);
    try
      Stream.Write(Bytes[1], Length(Bytes));
    finally
      Stream.Free;
    end;
  end;
end;

// The bytes go as they are: no lengths between them, and the letters in one byte
procedure TestBytes;
var
  Bytes: AnsiString;
begin
  Bytes := Print(TM, 600, [T('Caf' + WideChar($E9), 0, 10)]);
  Check(Copy(Bytes, 1, 7) = #27'@'#27'2'#27'!'#0, 'The paper starts with ESC @, ESC 2 and ESC ! 0', Hex(Bytes));
  Check(Pos(AnsiString('Caf') + AnsiChar($E9), Bytes) > 0, 'A letter with an accent is one byte', Hex(Bytes));
end;

begin
  try
    TestBytes;
    TestFit;
    Spacing(TM, 600, #27'2');
    Spacing(TM, 800, #27'3'#45);
    Spacing('EPSONTM88IICUT', 900, #27'3'#40);
    Spacing('EPSONTMU210', 800, #27'3'#18);
    Spacing('EPSONTMU210CUT', 900, #27'3'#16);
    Spacing('EPSON', 800, #27'0');
    TestStyles(TM, 0);
    TestStyles('EPSONTMU210', 1);
    if ParamCount > 0 then
      WriteSamples(ParamStr(1));
  except
    on E: Exception do
      Check(False, 'unexpected ' + E.ClassName, E.Message);
  end;
  if Failures = 0 then
    Writeln('All checks passed')
  else
    Writeln(Failures, ' check(s) failed');
  if Failures > 0 then
    Halt(1);
end.
