program union_test;

{ The sums of a grouped union of datasets (22-12-2026).

  A grouped union (GroupUnion) adds the values of the rows with the same index
  fields, with the + of two Variants. Two dates gave a date of the year 2152
  (4052 in a timestamp field) without any error, and two images stopped the
  report with a conversion error. Now the values that have no sum keep the first
  one: two dates and two images. Numbers, texts and times are added as before,
  and a time without a date (day 30/12/1899) moves a date.

  The same rule is in the C# engine (Reportman.Reporting DataInfo.cs,
  tests/UnionTest) and in the TypeScript one.

  Delphi only: the grouped unions are not implemented in Lazarus. Exit code 0
  when every check passes. }

{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, Variants, DB, DBClient, MidasLib,
  rptypes, rpdataset, rpdatainfo;

var
  Failures: Integer = 0;

function NewData(AType: TFieldType; ASize: Integer): TClientDataSet;
begin
  Result := TClientDataSet.Create(nil);
  Result.FieldDefs.Add('K', ftInteger);
  Result.FieldDefs.Add('V', AType, ASize);
  Result.CreateDataSet;
end;

function Show(AField: TField): string;
var
  i: Integer;
  b: TBytes;
begin
  Result := '';
  if AField.IsNull then
    Result := 'null'
  else if AField.DataType in [ftDate, ftTime, ftDateTime, ftTimeStamp] then
    Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', AField.AsDateTime)
  else if AField.DataType in [ftBlob, ftGraphic, ftVarBytes] then
  begin
    b := AField.AsBytes;
    for i := 0 to High(b) do
      Result := Result + IntToHex(b[i], 2);
  end
  else
    Result := AField.AsString;
end;

procedure AddRow(AData: TClientDataSet; const AValue: Variant);
begin
  AData.Append;
  AData.Fields[0].AsInteger := 1;
  AData.Fields[1].AsVariant := AValue;
  AData.Post;
  AData.First;
end;

// The value of a grouped union of two datasets of a row with the same key
procedure CheckSum(const AName: string; AType: TFieldType; ASize: Integer;
  const A, B: Variant; const AExpected: string; AType2: TFieldType = ftUnknown);
var
  client, data1, data2: TClientDataSet;
  value: string;
begin
  if AType2 = ftUnknown then
    AType2 := AType;
  client := TClientDataSet.Create(nil);
  data1 := NewData(AType, ASize);
  data2 := NewData(AType2, ASize);
  try
    try
      AddRow(data1, A);
      AddRow(data2, B);
      client.IndexDefs.Add('IPRIM', 'K', []);
      client.IndexFieldNames := 'K';
      CombineAddDataset(client, data1, true);
      CombineAddDataset(client, data2, true);
      value := Show(client.Fields[1]);
      if client.RecordCount <> 1 then
        value := value + ' in ' + IntToStr(client.RecordCount) + ' rows';
    except
      on E: Exception do
        value := 'ERROR ' + E.ClassName + ': ' + E.Message;
    end;
  finally
    client.Free;
    data1.Free;
    data2.Free;
  end;
  if value = AExpected then
    Writeln('[PASS] ', AName)
  else
  begin
    Writeln('[FAIL] ', AName, ' -> ', value, ', expected ', AExpected);
    Inc(Failures);
  end;
end;

function Bytes(const A: array of Byte): Variant;
var
  i: Integer;
begin
  Result := VarArrayCreate([0, High(A)], varByte);
  for i := 0 to High(A) do
    Result[i] := A[i];
end;

function Date(AYear, AMonth, ADay: Word; AHour: Word = 0; AMinute: Word = 0): Variant;
begin
  Result := VarFromDateTime(EncodeDate(AYear, AMonth, ADay) + EncodeTime(AHour, AMinute, 0, 0));
end;

function Time(AHour: Word; AMinute: Word = 0): Variant;
begin
  Result := VarFromDateTime(EncodeTime(AHour, AMinute, 0, 0));
end;

begin
  CheckSum('Integers', ftInteger, 0, 2, 3, '5');
  CheckSum('Doubles', ftFloat, 0, 2.5, 3.5, '6');
  CheckSum('Currency', ftCurrency, 0, 2.5, 3.5, '6');
  CheckSum('Texts', ftString, 40, 'a', 'b', 'ab');
  CheckSum('Wide texts', ftWideString, 40, 'a', 'b', 'ab');
  CheckSum('Memos', ftMemo, 0, 'ab', 'cd', 'abcd');
  CheckSum('Wide memos', ftWideMemo, 0, 'ab', 'cd', 'abcd');
  CheckSum('Booleans', ftBoolean, 0, True, True, 'True');
  CheckSum('A null and a number', ftInteger, 0, Null, 3, '3');
  CheckSum('A number and a null', ftInteger, 0, 2, Null, '2');

  CheckSum('Two dates', ftDate, 0, Date(2026, 1, 10), Date(2026, 2, 20), '2026-01-10 00:00:00');
  CheckSum('Two dates with time', ftDateTime, 0, Date(2026, 1, 10, 8, 30), Date(2026, 1, 10, 2), '2026-01-10 08:30:00');
  CheckSum('Two timestamps', ftTimeStamp, 0, Date(2026, 1, 10, 8, 30), Date(2026, 1, 10, 2), '2026-01-10 08:30:00');
  CheckSum('A date and a number of days', ftDate, 0, Date(2026, 1, 10), 3, '2026-01-13 00:00:00', ftInteger);
  CheckSum('Two times', ftTime, 0, Time(8), Time(2, 15), '1899-12-30 10:15:00');
  CheckSum('Two times of more than a day', ftTime, 0, Time(20), Time(6), '1899-12-30 02:00:00');
  CheckSum('Two times in a date and time field', ftDateTime, 0, Time(8), Time(2, 15), '1899-12-30 10:15:00');
  CheckSum('A date and a time', ftDateTime, 0, Date(2026, 1, 10), Time(2), '2026-01-10 02:00:00', ftTime);
  CheckSum('A time and a date', ftDateTime, 0, Time(2), Date(2026, 1, 10), '2026-01-10 02:00:00');
  CheckSum('A timestamp and a time', ftTimeStamp, 0, Date(2026, 1, 10), Time(2), '2026-01-10 02:00:00', ftTime);

  CheckSum('Two blobs', ftBlob, 0, Bytes([1, 2]), Bytes([3]), '0102');
  CheckSum('Two images', ftGraphic, 0, Bytes([1, 2]), Bytes([3]), '0102');
  CheckSum('Two binary fields', ftVarBytes, 10, Bytes([1, 2]), Bytes([3]), '0102');
  CheckSum('Two identifiers', ftGuid, 38, '{11111111-1111-1111-1111-111111111111}',
    '{22222222-2222-2222-2222-222222222222}', '{11111111-1111-1111-1111-111111111111}');

  if Failures = 0 then
    Writeln('ALL OK')
  else
  begin
    Writeln(Failures, ' FAILED');
    Halt(1);
  end;
end.
