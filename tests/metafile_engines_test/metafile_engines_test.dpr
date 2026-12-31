program metafile_engines_test;

{ The metafiles of every engine and version (31-12-2026).

  The records of the objects are not the same in Delphi and in the .Net and
  TypeScript engines, and Delphi changed the size of its own ones twice without
  changing the version: it could not read the metafiles of the other engines, nor
  the ones it had written before. files\ has the ones Delphi (.del) and C# (.net)
  write today, and as their older versions wrote them, without the mark that says
  how the records are and with the records of Delphi in 2025 and before.

  expected.txt is what every engine reads in each one of them: the tests of the C#
  repository (tests/MetafileEnginesTest and packages/reportman-metafile/test) read
  the same files. Exit code 0 when every check passes. }

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
{$IFDEF UNIX}
  cthreads, cwstring,
{$ENDIF}
{$IFDEF FPC}
  LazUTF8,
{$ENDIF}
  SysUtils, Classes,
  rptypes, rpmetafile, rppdfdriver;

var
  Failures: Integer = 0;

function Bit(AValue: Boolean): string;
begin
  if AValue then
    Result := '1'
  else
    Result := '0';
end;

// The texts are compared in UTF-8, as expected.txt has them
function U(const AText: WideString): string;
begin
{$IFDEF FPC}
  Result := UTF8Encode(AText);
{$ELSE}
  Result := AText;
{$ENDIF}
end;

procedure Dump(AMeta: TRpMetafileReport; ALines: TStrings);
var
  P, K: Integer;
  LPage: TRpMetafilePage;
  O: TRpMetaObject;
  S, LText: string;
begin
  ALines.Clear;
  ALines.Add(Format('pages %d author %s files %d', [AMeta.CurrentPageCount, AMeta.DocAuthor, Length(AMeta.EmbeddedFiles)]));
  for P := 0 to AMeta.CurrentPageCount - 1 do
  begin
    LPage := AMeta.Pages[P];
    ALines.Add('page ' + IntToStr(LPage.ObjectCount));
    for K := 0 to LPage.ObjectCount - 1 do
    begin
      O := LPage.Objects[K];
      S := Format('%d %d %d %d %d', [Ord(O.Metatype), O.Top, O.Left, O.Width, O.Height]);
      case O.Metatype of
        rpMetaText:
          begin
            LText := StringReplace(StringReplace(U(LPage.GetText(O)), #13, '', [rfReplaceAll]), #10, '~', [rfReplaceAll]);
            S := S + ' ' + LText + '|' + U(LPage.GetWFontName(O)) + '|' + U(LPage.GetLFontName(O)) + ' ' +
              RpFontSizeToText(RpMetaFontSize(O)) + Format(' r%d s%d t%d c%d b%d', [O.FontRotation, O.FontStyle, O.Type1Font, O.FontColor, O.BackColor]) +
              ' tr' + Bit(O.Transparent) + ' cut' + Bit(O.CutText) + ' al' + IntToStr(O.Alignment) + ' ww' + Bit(O.WordWrap) +
              ' rtl' + Bit(O.RightToLeft) + ' ps' + IntToStr(Ord(O.PrintStep)) + ' html' + Bit(O.IsHtml);
          end;
        rpMetaDraw:
          S := S + Format(' %d %d %d %d %d %d', [O.DrawStyle, O.BrushStyle, O.BrushColor, O.PenStyle, O.PenWidth, O.PenColor]);
        rpMetaImage:
          S := S + Format(' %d %d %d ', [O.CopyMode, O.DrawImageStyle, O.DPIres]) + Bit(O.PreviewOnly) +
            Format(' %d %d ', [O.StreamPos, O.StreamSize]) + Bit(O.SharedImage);
      end;
      if O.AnnotationS > 0 then
        S := S + ' note ' + U(LPage.GetAnnotation(O));
      ALines.Add(S);
    end;
  end;
end;

function Difference(AExpected, AFound: TStrings): string;
var
  I: Integer;
begin
  Result := '';
  if AExpected.Count <> AFound.Count then
    Result := Format('%d lines expected, %d found', [AExpected.Count, AFound.Count]);
  for I := 0 to AExpected.Count - 1 do
    if (I < AFound.Count) and (AExpected[I] <> AFound[I]) then
      Exit(Format('line %d: expected %s, found %s', [I + 1, AExpected[I], AFound[I]]));
end;

procedure TestFile(const AFolder, AName: string; AExpected: TStrings);
var
  LMeta, LAgain: TRpMetafileReport;
  LFound: TStringList;
  LStream: TMemoryStream;
  LProblem: string;
  I: Integer;
begin
  LProblem := '';
  LFound := TStringList.Create;
  LMeta := TRpMetafileReport.Create(nil);
  try
    try
      LMeta.LoadFromFile(AFolder + AName);
      Dump(LMeta, LFound);
      LProblem := Difference(AExpected, LFound);
      // Written again by this engine, compressed too, it says the same
      for I := 0 to 1 do
        if LProblem = '' then
        begin
          LStream := TMemoryStream.Create;
          LAgain := TRpMetafileReport.Create(nil);
          try
            LMeta.SaveToStream(LStream, I = 1);
            LStream.Position := 0;
            LAgain.LoadFromStream(LStream);
            Dump(LAgain, LFound);
            LProblem := Difference(AExpected, LFound);
          finally
            LAgain.Free;
            LStream.Free;
          end;
        end;
    except
      on E: Exception do
        LProblem := E.ClassName + ' ' + E.Message;
    end;
  finally
    LMeta.Free;
    LFound.Free;
  end;
  if LProblem = '' then
    WriteLn('[PASS] ', AName)
  else
  begin
    WriteLn('[FAIL] ', AName, ' -> ', LProblem);
    Inc(Failures);
  end;
end;

var
  LFolder, LName: string;
  LLines, LExpected: TStringList;
  I: Integer;
begin
  // From the folder of the program (bin_x64 or bin_fpc), or the one given
  LFolder := ExtractFilePath(ParamStr(0)) + '..' + PathDelim + 'files' + PathDelim;
  if ParamCount > 0 then
    LFolder := IncludeTrailingPathDelimiter(ParamStr(1));
  LLines := TStringList.Create;
  LExpected := TStringList.Create;
  try
    LLines.LoadFromFile(LFolder + 'expected.txt'{$IFNDEF FPC}, TEncoding.UTF8{$ENDIF});
    LName := '';
    for I := 0 to LLines.Count do
      if (I = LLines.Count) or (Copy(LLines[I], 1, 2) = '# ') then
      begin
        if LName <> '' then
          TestFile(LFolder, LName, LExpected);
        LExpected.Clear;
        if I < LLines.Count then
          LName := Copy(LLines[I], 3, MaxInt);
      end
      else
        LExpected.Add(LLines[I]);
  finally
    LExpected.Free;
    LLines.Free;
  end;
  if Failures = 0 then
    WriteLn('ALL PASSED')
  else
    WriteLn(Failures, ' FAILED');
  if Failures > 0 then
    Halt(1);
end.
