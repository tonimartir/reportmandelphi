program test_local_schema_file;

{*******************************************************}
{                                                       }
{   The local schema file, version 2 (rplocalschemas),  }
{   without a database: the same fixture the C# tests   }
{   read (Reportman.Server.Tests/Fixtures).             }
{                                                       }
{   1. A file is saved as it was read, with what this   }
{      version does not know (at every level).          }
{   2. A subschema sends the columns it chose (only     }
{      the primary key of a table without a list),      }
{      their allowed values and the relations whose     }
{      two ends travel; without one, everything.        }
{   3. Reading the catalog again keeps what people      }
{      wrote (relations by hand included) and drops     }
{      the tables and columns gone.                     }
{   4. What the local schema screens do with the        }
{      dictionary and the subschemas.                   }
{   5. The request of "Analyze with AI".                }
{   6. Export and import with the Reportman AI web.     }
{   7. Only a subschema goes to the AI (F8): never the  }
{      dictionary, and the import from the library.     }
{   8. The relations deleted and discarded              }
{      ("excludedRelations"), and the change of a       }
{      relation by hand.                                }
{   9. The templates of the library: placeholders and   }
{      qualifiers in the names of its tables, and the   }
{      coverage that detects the system of a database   }
{      (library\ next to the fixture).                  }
{  10. The filter of the lists (words of the name or    }
{      the description) and the columns of a large      }
{      catalog read when a table is used.               }
{  11. The thread that reads for a screen: a cancel     }
{      between rows, and a read given up.               }
{  12. Export all / Import all (spec X): the whole file }
{      merged or replacing what is written.             }
{                                                       }
{   Delphi: build.bat. Lazarus: test_local_schema_      }
{   file.lpi (lazbuild). Run:                           }
{                                                       }
{   test_local_schema_file [<fixture.json>] [<saved>]   }
{                                                       }
{   Without arguments, ..\dbxschemas-v2.json next to    }
{   the program's folder. Exit code 0 when every check  }
{   passes.                                             }
{                                                       }
{*******************************************************}

{$IFDEF FPC}
{$MODE DELPHI}
{$ELSE}
{$APPTYPE CONSOLE}
{$ENDIF}

uses
{$IFDEF FPC}
{$IFDEF UNIX}
  cthreads,
{$ENDIF}
  LazUTF8, SysUtils, Classes, Contnrs, rpjsonfpc,
{$ELSE}
  System.SysUtils, System.Classes, System.Contnrs, System.JSON,
{$ENDIF}
  rplocalschemas, rpreportdesignercontracts, rpdatahttp, rpdatainfo,
  rpdesignerclientsql;

var
  Failures: Integer;

procedure Check(ACondition: Boolean; const AWhat: string);
begin
  if ACondition then
    WriteLn('OK   ', AWhat)
  else
  begin
    WriteLn('FAIL ', AWhat);
    Inc(Failures);
  end;
end;

// Two JSON values are the same: objects whatever the order of their
// properties, arrays in order
function SameJson(A, B: TJSONValue): Boolean;
var
  I: Integer;
  LOther: TJSONValue;
begin
  if (A = nil) or (B = nil) then
    Exit(A = B);
  if (A is TJSONObject) and (B is TJSONObject) then
  begin
    Result := TJSONObject(A).Count = TJSONObject(B).Count;
    if not Result then
      Exit;
    for I := 0 to TJSONObject(A).Count - 1 do
    begin
      LOther := TJSONObject(B).Values[TJSONObject(A).Pairs[I].JsonString.Value];
      if not SameJson(TJSONObject(A).Pairs[I].JsonValue, LOther) then
        Exit(False);
    end;
  end
  else if (A is TJSONArray) and (B is TJSONArray) then
  begin
    Result := TJSONArray(A).Count = TJSONArray(B).Count;
    if not Result then
      Exit;
    for I := 0 to TJSONArray(A).Count - 1 do
      if not SameJson(TJSONArray(A).Items[I], TJSONArray(B).Items[I]) then
        Exit(False);
  end
  else
    Result := (A.ClassType = B.ClassType) and (A.Value = B.Value);
end;

function ReadText(const AFileName: string): string;
var
  LList: TStringList;
begin
  LList := TStringList.Create;
  try
    LList.LoadFromFile(AFileName, TEncoding.UTF8);
    Result := LList.Text;
  finally
    LList.Free;
  end;
end;

function FindByName(AArray: TJSONArray; const AName: string): TJSONObject;
var
  I: Integer;
begin
  Result := nil;
  if AArray <> nil then
    for I := 0 to AArray.Count - 1 do
      if (AArray.Items[I] is TJSONObject) and
        SameText(TJSONObject(AArray.Items[I]).Values['name'].Value, AName) then
        Exit(TJSONObject(AArray.Items[I]));
end;

// The names of the objects of an array, joined with commas
function Names(AArray: TJSONArray): string;
var
  I: Integer;
begin
  Result := '';
  if AArray <> nil then
    for I := 0 to AArray.Count - 1 do
    begin
      if Result <> '' then
        Result := Result + ',';
      if AArray.Items[I] is TJSONObject then
        Result := Result + TJSONObject(AArray.Items[I]).Values['name'].Value
      else
        Result := Result + AArray.Items[I].Value;
    end;
end;

function Columns(ATable: TJSONObject): string;
begin
  Result := '';
  if ATable <> nil then
    Result := Names(TJSONArray(ATable.Values['columns']));
end;

function ForeignKeyCount(ATable: TJSONObject): Integer;
begin
  Result := -1;
  if (ATable <> nil) and (ATable.Values['foreignKeys'] is TJSONArray) then
    Result := TJSONArray(ATable.Values['foreignKeys']).Count;
end;

procedure TestRoundTrip(const AFixture, ASaved: string);
var
  LFile: TRpLocalSchemaFile;
  LRead, LWritten: TJSONValue;
begin
  LFile := TRpLocalSchemaFile.Create;
  try
    LFile.LoadFromFile(AFixture);
    LFile.SaveToFile(ASaved);
  finally
    LFile.Free;
  end;
  LRead := TJSONObject.ParseJSONValue(ReadText(AFixture));
  LWritten := TJSONObject.ParseJSONValue(ReadText(ASaved));
  try
    Check(SameJson(LRead, LWritten),
      'a file is saved as it was read, with what this version does not know');
  finally
    LRead.Free;
    LWritten.Free;
  end;
end;

procedure TestSubschemas(const AFixture: string);
var
  LFile: TRpLocalSchemaFile;
  LTables: TJSONArray;
  LState: TJSONObject;
  LCount, LWidest: Integer;
begin
  LFile := TRpLocalSchemaFile.Create;
  try
    LFile.LoadFromFile(AFixture);
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('Ventas')));
    try
      Check(Names(LTables) = 'CUSTOMERS,SALES', 'Ventas takes its tables');
      Check(Columns(FindByName(LTables, 'SALES')) = 'SALEID,CUSTOMERID,TOTAL',
        'Ventas takes the columns it chose of SALES');
      // None chosen: only its primary key (people choose the columns and
      // describe them; Toni, 10-10)
      Check(Columns(FindByName(LTables, 'CUSTOMERS')) = 'CUSTOMERID',
        'a table without columns chosen goes with its primary key only');
      Check(ForeignKeyCount(FindByName(LTables, 'SALES')) = 1,
        'a relation whose two ends travel travels');
    finally
      LTables.Free;
    end;
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('Productos')));
    try
      Check(Columns(FindByName(LTables, 'PRODUCTS')) = 'PRODUCTID',
        'Productos: PRODUCTS goes with its primary key only');
    finally
      LTables.Free;
    end;
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('Solo ventas')));
    try
      Check(Columns(FindByName(LTables, 'SALES')) = 'SALEID',
        'Solo ventas: SALES goes with its primary key only');
      Check(ForeignKeyCount(FindByName(LTables, 'SALES')) = 0,
        'a relation to a table that does not travel does not travel');
    finally
      LTables.Free;
    end;
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('')));
    try
      Check((Columns(FindByName(LTables, 'SALES')) = 'SALEID,CUSTOMERID,TOTAL,NOTES') and
        (Columns(FindByName(LTables, 'CUSTOMERS')) = 'CUSTOMERID,STATE') and
        (ForeignKeyCount(FindByName(LTables, 'SALES')) = 1),
        'without a subschema everything goes');
      LState := FindByName(TJSONArray(FindByName(LTables, 'CUSTOMERS').Values['columns']), 'STATE');
      Check((LState <> nil) and (LState.Values['allowedValues'] is TJSONArray) and
        (TJSONArray(LState.Values['allowedValues']).Count = 2),
        'a column carries its allowed values');
    finally
      LTables.Free;
    end;
    // The sizes the schema selector of the chat shows and checks against
    // the plan
    LFile.GetSchemaSize('', LCount, LWidest);
    Check((LCount = 3) and (LWidest = 4), 'all the tables: 3 tables, 4 columns the widest');
    LFile.GetSchemaSize('Ventas', LCount, LWidest);
    Check((LCount = 2) and (LWidest = 3),
      'Ventas: 2 tables, the 3 columns it chose of SALES the widest');
    LFile.GetSchemaSize('Productos', LCount, LWidest);
    Check((LCount = 1) and (LWidest = 1), 'Productos: 1 table, its primary key');
    LFile.GetSchemaSize('Gone', LCount, LWidest);
    Check(LCount = 3, 'a subschema that is not in the file: all the tables');
  finally
    LFile.Free;
  end;
end;

const
  FreshCatalog =
    '[{"name":"CUSTOMERS","context":"","columns":[' +
    '{"name":"CUSTOMERID","dataType":"Integer","context":"","isPrimaryKey":true,"detectedType":"INTEGER"},' +
    '{"name":"STATE","dataType":"String","context":"From the database","isPrimaryKey":false,"detectedType":"CHAR(1)"}],' +
    '"foreignKeys":[]},' +
    '{"name":"SALES","context":"","columns":[' +
    '{"name":"SALEID","dataType":"Integer","context":"","isPrimaryKey":true,"detectedType":"INTEGER"},' +
    '{"name":"customerid","dataType":"Integer","context":"","isPrimaryKey":false,"detectedType":"INTEGER"},' +
    '{"name":"NOTES","dataType":"TextLong","context":"","isPrimaryKey":false,"detectedType":"BLOB"}],' +
    '"foreignKeys":[{"constraintName":"FK_SALES_CUSTOMER","targetTable":"CUSTOMERS",' +
    '"sourceColumns":["customerid"],"targetColumns":["CUSTOMERID"],"relationshipContext":""}]}]';

procedure TestRefresh(const AFixture: string);
var
  LFile: TRpLocalSchemaFile;
  LColumns, LTargetColumns: TStringList;
  LCustomers, LForeignKey, LRoot, LState: TJSONObject;
  LSchema: TRpLocalSubSchema;
begin
  LFile := TRpLocalSchemaFile.Create;
  LColumns := TStringList.Create;
  LTargetColumns := TStringList.Create;
  try
    LFile.LoadFromFile(AFixture);
    // Two relations the database does not declare: one to a table that
    // stays, one to a table that goes
    LColumns.CommaText := 'CUSTOMERID';
    LFile.AddRelation('CUSTOMERS', 'SALES', LColumns, LColumns, 'The sales of the customer');
    LColumns.CommaText := 'SALEID';
    LTargetColumns.CommaText := 'PRODUCTID';
    LFile.AddRelation('SALES', 'PRODUCTS', LColumns, LTargetColumns, 'Gone');
    LColumns.CommaText := 'TOTAL';
    LTargetColumns.CommaText := 'CUSTOMERID';
    LFile.AddRelation('SALES', 'CUSTOMERS', LColumns, LTargetColumns, 'A column gone');
    // The database again: SALES lost TOTAL, PRODUCTS is gone
    LFile.SetCatalog(TJSONArray(TJSONObject.ParseJSONValue(FreshCatalog)), 'Firebird5');
    LCustomers := FindByName(LFile.Tables, 'CUSTOMERS');
    LForeignKey := nil;
    if (LCustomers.Values['foreignKeys'] is TJSONArray) and
      (TJSONArray(LCustomers.Values['foreignKeys']).Count = 1) then
      LForeignKey := TJSONObject(TJSONArray(LCustomers.Values['foreignKeys']).Items[0]);
    Check((LForeignKey <> nil) and (LForeignKey.Values['constraintName'].Value = '') and
      (LForeignKey.Values['relationshipContext'].Value = 'The sales of the customer') and
      (Names(TJSONArray(LForeignKey.Values['targetColumns'])) = 'customerid'),
      'a relation written by hand is kept, as the catalog spells its columns now');
    Check(TJSONArray(FindByName(LFile.Tables, 'SALES').Values['foreignKeys']).Count = 1,
      'a relation written by hand to a table gone, or over a column gone, leaves');
    Check(LCustomers.Values['context'].Value = 'The customers', 'the context of a table is kept');
    Check(LCustomers.Values['futureTableNote'] <> nil, 'what a table had of a newer version is kept');
    LState := FindByName(TJSONArray(LCustomers.Values['columns']), 'STATE');
    Check(LState.Values['context'].Value = 'Account state', 'what a person wrote beats the comment');
    Check((LState.Values['allowedValues'] is TJSONArray) and
      (TJSONArray(LState.Values['allowedValues']).Count = 2), 'the allowed values are kept');
    Check(LState.Values['futureColumnFlag'] <> nil, 'what a column had of a newer version is kept');
    LForeignKey := TJSONObject(TJSONArray(FindByName(LFile.Tables, 'SALES').Values['foreignKeys']).Items[0]);
    Check((LForeignKey.Values['relationshipContext'].Value = 'Who bought') and
      (LForeignKey.Values['futureFkWeight'] <> nil), 'a relation keeps what it had');
    LSchema := LFile.Schemas[LFile.IndexOfSchema('Ventas')];
    LSchema.GetColumns('SALES', LColumns);
    Check(LColumns.CommaText = 'SALEID,customerid',
      'the columns gone leave the subschema, as the catalog spells them now: ' + LColumns.CommaText);
    Check(LFile.Schemas[LFile.IndexOfSchema('Productos')].Tables.Count = 0,
      'a table gone leaves the subschema');
    LRoot := TJSONObject(TJSONObject.ParseJSONValue(LFile.ToJsonText));
    try
      Check((LRoot.Values['futureRootSetting'] <> nil) and (LRoot.Values['version'].Value = '2'),
        'the file keeps what it had of a newer version, at version 2');
      Check(FindByName(TJSONArray(LRoot.Values['schemas']), 'Ventas').Values['futureSchemaColor'] <> nil,
        'a subschema keeps what it had of a newer version');
    finally
      LRoot.Free;
    end;
  finally
    LTargetColumns.Free;
    LColumns.Free;
    LFile.Free;
  end;
end;

// A relation by hand that the database declares later: it is the one of the
// database, with what the person wrote when the database says nothing
procedure TestManualDeclaredLater;
const
  Previous =
    '{"version":2,"alias":"X","dialect":"Firebird5","tables":[' +
    '{"name":"CUSTOMERS","context":"","columns":[{"name":"CUSTOMERID","isPrimaryKey":true},' +
    '{"name":"STATE"}],"foreignKeys":[]},' +
    '{"name":"SALES","context":"","columns":[{"name":"SALEID","isPrimaryKey":true},' +
    '{"name":"CUSTOMERID"},{"name":"NOTES"}],"foreignKeys":[{"constraintName":"",' +
    '"targetTable":"CUSTOMERS","sourceColumns":["CUSTOMERID"],"targetColumns":["CUSTOMERID"],' +
    '"relationshipContext":"Who bought, by hand"}]}],"schemas":[]}';
var
  LFile: TRpLocalSchemaFile;
  LForeignKeys: TJSONArray;
begin
  LFile := TRpLocalSchemaFile.Create;
  try
    LFile.LoadFromJson(Previous);
    LFile.SetCatalog(TJSONArray(TJSONObject.ParseJSONValue(FreshCatalog)), 'Firebird5');
    LForeignKeys := TJSONArray(LFile.FindTable('SALES').Values['foreignKeys']);
    Check((LForeignKeys.Count = 1) and
      (TJSONObject(LForeignKeys.Items[0]).Values['constraintName'].Value = 'FK_SALES_CUSTOMER') and
      (TJSONObject(LForeignKeys.Items[0]).Values['relationshipContext'].Value = 'Who bought, by hand'),
      'a relation by hand the database declares now is the one of the database, with its description');
  finally
    LFile.Free;
  end;
end;

function Joined(AList: TStrings): string;
begin
  Result := AList.CommaText;
end;

procedure TestScreens(const AFixture: string);
var
  LFile: TRpLocalSchemaFile;
  LList, LLabels, LValues: TStringList;
  LRelations: TObjectList;
  LSchema, LCopy, LVentas: TRpLocalSubSchema;
  LTables: TJSONArray;
  LState: TJSONObject;
begin
  LFile := TRpLocalSchemaFile.Create;
  LList := TStringList.Create;
  LValues := TStringList.Create;
  LLabels := TStringList.Create;
  LRelations := TObjectList.Create(True);
  try
    LFile.LoadFromFile(AFixture);
    LVentas := LFile.Schemas[LFile.IndexOfSchema('Ventas')];
    // What travels, as the screens show it
    LFile.GetTravelingColumns(nil, 'SALES', LList);
    Check(Joined(LList) = 'SALEID,CUSTOMERID,TOTAL,NOTES', 'all the tables: every column travels');
    LFile.GetTravelingColumns(LVentas, 'CUSTOMERS', LList);
    Check(Joined(LList) = 'CUSTOMERID', 'Ventas: CUSTOMERS travels with its primary key');
    Check(not LFile.ColumnTravels(LVentas, 'SALES', 'NOTES') and
      LFile.ColumnTravels(LVentas, 'sales', 'total'), 'a column travels when it is chosen');
    // A table enters with its primary key, as a list of its own
    LSchema := LFile.AddSchema('Compras');
    LFile.AddSchemaTable(LSchema, 'sales');
    Check((LSchema.Tables.CommaText = 'SALES') and LSchema.GetColumns('SALES', LList) and
      (Joined(LList) = 'SALEID'), 'a table enters as the catalog spells it, with its primary key: ' +
      Joined(LList));
    LFile.GetSuggestedRelations(LSchema, LRelations);
    Check(LRelations.Count = 1, 'a relation of a chosen table that does not travel is suggested');
    LRelations.Clear;
    LFile.SetColumnChosen(LSchema, 'SALES', 'customerid', True);
    LSchema.GetColumns('SALES', LList);
    Check(Joined(LList) = 'SALEID,CUSTOMERID', 'choosing a column adds it in the order of the catalog');
    // The relation to CUSTOMERS is a suggestion until it is completed
    LFile.GetRelations(LSchema, LRelations);
    Check(LRelations.Count = 0, 'no relation travels while CUSTOMERS is not there');
    LRelations.Clear;
    LFile.GetSuggestedRelations(LSchema, LRelations);
    Check((LRelations.Count = 1) and
      (TRpLocalRelation(LRelations[0]).TargetTable = 'CUSTOMERS'), 'the relation to CUSTOMERS is suggested');
    if LRelations.Count = 1 then
      LFile.CompleteRelation(LSchema, TRpLocalRelation(LRelations[0]));
    LRelations.Clear;
    LFile.GetRelations(LSchema, LRelations);
    Check((LRelations.Count = 1) and (LSchema.Tables.CommaText = 'SALES,CUSTOMERS') and
      (TRpLocalRelation(LRelations[0]).Context = 'Who bought'),
      'Complete adds the target table with its key and the relation travels');
    LRelations.Clear;
    LFile.GetSuggestedRelations(LSchema, LRelations);
    Check(LRelations.Count = 0, 'nothing more to suggest');
    LRelations.Clear;
    LFile.GetRelations(nil, LRelations);
    Check(LRelations.Count = 1, 'all the tables: every relation');
    LRelations.Clear;
    // The same relation by hand: not twice, what was written goes to it
    LList.CommaText := 'customerid';
    LFile.AddRelation('sales', 'customers', LList, LList, 'Who bought it');
    LFile.GetRelations(nil, LRelations);
    Check((LRelations.Count = 1) and not TRpLocalRelation(LRelations[0]).IsManual and
      (TRpLocalRelation(LRelations[0]).Context = 'Who bought it'),
      'a relation that is there is not added twice, it takes the description');
    LRelations.Clear;
    // Leaving the last column: the primary key again
    LFile.SetColumnChosen(LSchema, 'CUSTOMERS', 'CUSTOMERID', False);
    Check(not LSchema.GetColumns('CUSTOMERS', LList) and
      LFile.ColumnTravels(LSchema, 'CUSTOMERS', 'CUSTOMERID'),
      'an empty list is the primary key again');
    // "Also in"
    LFile.GetSchemasWithColumn('SALES', 'TOTAL', LVentas, LList);
    Check(LList.Count = 0, 'TOTAL is in no other subschema');
    LFile.GetSchemasWithColumn('SALES', 'CUSTOMERID', LVentas, LList);
    Check(Joined(LList) = 'Compras', 'CUSTOMERID is also in Compras: ' + Joined(LList));
    LFile.GetSchemasWithColumn('SALES', 'SALEID', nil, LList);
    Check(Joined(LList) = 'Ventas,"Solo ventas",Compras', 'SALEID is in every subschema with SALES');
    // Duplicate and rename
    LCopy := LFile.DuplicateSchema(LFile.IndexOfSchema('Ventas'), 'Ventas 2');
    LCopy.GetColumns('SALES', LList);
    Check((LCopy.Description = 'Sales') and (LCopy.Tables.CommaText = 'SALES,CUSTOMERS') and
      (Joined(LList) = 'SALEID,CUSTOMERID,TOTAL'), 'a copy takes the tables and columns');
    LFile.RenameSchema(LFile.IndexOfSchema('Ventas 2'), 'Ventas copia');
    Check(LFile.IndexOfSchema('Ventas copia') >= 0, 'a subschema is renamed');
    try
      LFile.RenameSchema(LFile.IndexOfSchema('Ventas copia'), 'ventas');
      Check(False, 'two subschemas with the same name');
    except
      on E: Exception do
        Check(Pos('already exists', E.Message) > 0, 'two subschemas can not have the same name');
    end;
    LFile.RemoveSchemaTable(LCopy, 'SALES');
    Check((LCopy.Tables.CommaText = 'CUSTOMERS') and not LCopy.GetColumns('SALES', LList),
      'a table leaves with its columns');
    // The dictionary: written once, the same in every subschema
    LFile.SetColumnContext('SALES', 'SALEID', 'The number of the sale');
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('Solo ventas')));
    try
      Check(FindByName(TJSONArray(FindByName(LTables, 'SALES').Values['columns']),
        'SALEID').Values['context'].Value = 'The number of the sale',
        'the description of a column is the same in every subschema');
    finally
      LTables.Free;
    end;
    LValues.CommaText := 'A,B,C,';
    LLabels.CommaText := 'Active,"Blocked now",Closed,';
    LFile.SetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    LFile.GetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    LState := TJSONObject(TJSONArray(LFile.FindColumn('CUSTOMERS', 'STATE').Values['allowedValues']).Items[1]);
    Check((Joined(LValues) = 'A,B,C') and (LLabels[1] = 'Blocked now') and
      (LState.Values['futureColor'] <> nil),
      'the allowed values are written and a value keeps what it had of a newer version');
    LValues.Clear;
    LLabels.Clear;
    LFile.SetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    Check(LFile.FindColumn('CUSTOMERS', 'STATE').Values['allowedValues'] = nil,
      'no allowed values: the property leaves');
    LFile.SetTableContext('products', 'What we sell');
    Check(LFile.FindTable('PRODUCTS').Values['context'].Value = 'What we sell',
      'the description of a table');
    // A relation by hand, and it can be deleted
    LValues.CommaText := 'SALEID';
    LLabels.CommaText := 'PRODUCTID';
    LFile.AddRelation('SALES', 'PRODUCTS', LValues, LLabels, 'By hand');
    LFile.GetRelations(nil, LRelations);
    Check((LRelations.Count = 2) and TRpLocalRelation(LRelations[1]).IsManual and
      (TRpLocalRelation(LRelations[1]).SourceColumnsText = 'SALEID'), 'a relation by hand is in the dictionary');
    if LRelations.Count = 2 then
    begin
      LFile.DeleteRelation(TRpLocalRelation(LRelations[0]));
      LFile.DeleteRelation(TRpLocalRelation(LRelations[1]));
    end;
    LRelations.Clear;
    LFile.GetRelations(nil, LRelations);
    Check(LRelations.Count = 1, 'a relation by hand is deleted, the one of the database stays');
    try
      LFile.AddRelation('SALES', 'PRODUCTS', LValues, LValues, '');
      Check(False, 'a relation with a column that is not there');
    except
      on E: Exception do
        Check(True, 'a relation with a column that is not there is refused');
    end;
    // The preview of the columns tab
    Check(RpLocalSchemaPreviewSql('Firebird5', 'SALES', 5) = 'SELECT FIRST 5 * FROM SALES', 'preview: Firebird');
    Check(RpLocalSchemaPreviewSql('PostgreSQL', 'sales', 5) = 'SELECT * FROM sales LIMIT 5', 'preview: PostgreSQL');
    Check(RpLocalSchemaPreviewSql('SQLServer', 'SALES', 5) = 'SELECT TOP 5 * FROM SALES', 'preview: SQL Server');
    Check(RpLocalSchemaPreviewSql('Oracle', 'SALES', 5) = 'SELECT * FROM SALES WHERE ROWNUM <= 5', 'preview: Oracle');
    Check(RpLocalSchemaPreviewSql('Default', 'SALES', 5) = 'SELECT * FROM SALES', 'preview: another one');
  finally
    LRelations.Free;
    LLabels.Free;
    LValues.Free;
    LList.Free;
    LFile.Free;
  end;
end;

// A relation travels when its two ends travel by table and by column: with
// both tables chosen and SALES with its primary key only, it is a suggestion
procedure TestSuggestions(const AFixture: string);
var
  LFile: TRpLocalSchemaFile;
  LList: TStringList;
  LRelations: TObjectList;
  LSchema: TRpLocalSubSchema;
  LTables: TJSONArray;
begin
  LFile := TRpLocalSchemaFile.Create;
  LList := TStringList.Create;
  LRelations := TObjectList.Create(True);
  try
    LFile.LoadFromFile(AFixture);
    LSchema := LFile.AddSchema('Both');
    LFile.AddSchemaTable(LSchema, 'SALES');
    LFile.AddSchemaTable(LSchema, 'CUSTOMERS');
    LFile.GetRelations(LSchema, LRelations);
    Check(LRelations.Count = 0, 'both tables chosen, SALES.CUSTOMERID not: the relation does not travel');
    LRelations.Clear;
    LTables := TJSONArray(TJSONObject.ParseJSONValue(LFile.SchemaTablesJson('Both')));
    try
      Check(ForeignKeyCount(FindByName(LTables, 'SALES')) = 0,
        'and the copilot does not send it');
    finally
      LTables.Free;
    end;
    LFile.GetSuggestedRelations(LSchema, LRelations);
    Check(LRelations.Count = 1, 'it is a suggestion although both tables are chosen');
    if LRelations.Count = 1 then
      LFile.CompleteRelation(LSchema, TRpLocalRelation(LRelations[0]));
    LRelations.Clear;
    LSchema.GetColumns('SALES', LList);
    Check(Joined(LList) = 'SALEID,CUSTOMERID',
      'Complete adds the source columns to the list, starting from the primary key');
    LFile.GetRelations(LSchema, LRelations);
    Check(LRelations.Count = 1, 'and then the relation travels');
    LRelations.Clear;
    // A relation by hand in a subschema is completed the same way
    LSchema := LFile.AddSchema('Hand');
    LFile.AddSchemaTable(LSchema, 'CUSTOMERS');
    LList.CommaText := 'CUSTOMERID';
    LRelations.Add(TRpLocalRelation.Create);
    TRpLocalRelation(LRelations[0]).SourceTable := 'CUSTOMERS';
    TRpLocalRelation(LRelations[0]).ForeignKey := LFile.AddRelation('CUSTOMERS',
      'SALES', LList, LList, 'Their sales');
    LFile.CompleteRelation(LSchema, TRpLocalRelation(LRelations[0]));
    LRelations.Clear;
    LSchema.GetColumns('SALES', LList);
    Check((LSchema.Tables.CommaText = 'CUSTOMERS,SALES') and
      (Joined(LList) = 'SALEID,CUSTOMERID'), 'a relation by hand brings its target and columns');
    LFile.GetRelations(LSchema, LRelations);
    Check(LRelations.Count = 2, 'both relations travel: ' + IntToStr(LRelations.Count));
  finally
    LRelations.Free;
    LList.Free;
    LFile.Free;
  end;
end;

procedure TestAnalyzeRequest(const AFixture: string);
var
  LConfig: TRpApiDatabaseConfig;
  LConfigJson, LRequest: TJSONObject;
  LFile: TRpLocalSchemaFile;
  LTables: TJSONArray;
begin
  LFile := TRpLocalSchemaFile.Create;
  LConfig := TRpApiDatabaseConfig.Create;
  try
    LFile.LoadFromFile(AFixture);
    // The inline config the copilot would send for the subschema
    LConfig.Name := 'FBEXAMPLE';
    LConfig.Dialect := LFile.CloudDialect;
    LConfig.SchemaTablesJson := LFile.SchemaTablesJson('ventas');
    LConfig.SchemaName := LFile.SchemaNameOf('ventas');
    LRequest := RpAnalyzeSchemaRequestJson(LConfig, 'Precision', 'reasoning', '', 0, '',
      'Spanish');
    try
      Check((LRequest.Values['aiTier'].Value = 'Precision') and
        (LRequest.Values['mode'].Value = 'Reasoning') and
        (LRequest.Values['languageCodeIso'].Value = 'es') and
        (LRequest.Values['transcribeLanguage'].Value = 'Spanish') and
        (LRequest.Values['agentSecret'] = nil) and (LRequest.Values['agentAiId'] = nil) and
        (LRequest.Values['reasoningEffort'] = nil),
        'analyze: the AI and the language of the answer');
      LConfigJson := TJSONObject(LRequest.Values['config']);
      LTables := TJSONArray(LConfigJson.Values['schemaTables']);
      Check((LConfigJson.Values['name'].Value = 'FBEXAMPLE') and
        (LConfigJson.Values['dialect'].Value = 'Firebird5') and
        (LConfigJson.Values['schemaName'].Value = 'Ventas') and
        (LConfigJson.Values['hubDatabaseId'].Value = '0') and
        (LConfigJson.Values['hubSchemaId'].Value = '0') and
        (Names(LTables) = 'CUSTOMERS,SALES') and
        (Columns(FindByName(LTables, 'CUSTOMERS')) = 'CUSTOMERID'),
        'analyze: the inline config is what the copilot sends: ' + LConfigJson.ToJSON);
    finally
      LRequest.Free;
    end;
    LRequest := RpAnalyzeSchemaRequestJson(LConfig, 'LocalAgent', 'Reasoning;high', 'secret', 12, '',
      'xx');
    try
      Check((LRequest.Values['aiTier'].Value = 'LocalAgent') and
        (LRequest.Values['agentSecret'].Value = 'secret') and
        (LRequest.Values['agentAiId'].Value = '12') and
        (LRequest.Values['mode'].Value = 'Reasoning') and
        (LRequest.Values['reasoningEffort'].Value = 'high') and
        (LRequest.Values['languageCodeIso'].Value = 'en'),
        'analyze: with the AI of an Agent');
    finally
      LRequest.Free;
    end;
  finally
    LConfig.Free;
    LFile.Free;
  end;
end;

// The tables a subschema sends, as JSON
function SchemaTablesOf(AFile: TRpLocalSchemaFile; const ASchemaName: string): TJSONValue;
begin
  Result := TJSONObject.ParseJSONValue(AFile.SchemaTablesJson(ASchemaName));
end;

// Export and import with the Reportman AI web (docs/esquemas-locales-
// pantalla-plan.md 5.6)
procedure TestExportImport(const AFixture, AFolder: string);
const
  // The old Desktop: PascalCase and numeric data types; a table and two
  // columns that are not in the database
  DesktopFile =
    '{"Name":"Desktop","SchemaTables":[' +
    '{"Name":"sales","Context":"Sales of the old Desktop","Columns":[' +
    '{"Name":"saleid","DataType":1,"Context":"","IsPrimaryKey":true},' +
    '{"Name":"Total","DataType":3,"Context":"Total amount","IsPrimaryKey":false,' +
    '"AllowedValues":[]},' +
    '{"Name":"DISCOUNT","DataType":2}],' +
    '"ForeignKeys":[{"ConstraintName":"FK_SALES_CUSTOMER","TargetTable":"customers",' +
    '"SourceColumns":["CUSTOMERID"],"TargetColumns":["CUSTOMERID"],' +
    '"RelationshipContext":"From the Desktop"}]},' +
    '{"Name":"GONE","Columns":[{"Name":"ID","DataType":1}]},' +
    '{"Name":"products","Columns":[{"Name":"PRICE","DataType":3}]},' +
    '{"Name":"CUSTOMERS","Columns":[{"Name":"STATE","DataType":4,' +
    '"AllowedValues":[{"Value":"X","Label":"Closed"},{"Value":"","Label":""}]}]}]}';
  // What "Generate with AI" proposes over what the Desktop described
  GeneratedFile =
    '{"name":"Sales by the AI","schemaTables":[' +
    '{"name":"SALES","context":"Guess of the AI","columns":[' +
    '{"name":"SALEID","context":"Number of the sale"},' +
    '{"name":"TOTAL","context":"Guess of the AI"}],' +
    '"foreignKeys":[{"targetTable":"CUSTOMERS","sourceColumns":["CUSTOMERID"],' +
    '"targetColumns":["CUSTOMERID"],"relationshipContext":"Guess of the AI"}]},' +
    '{"name":"CUSTOMERS","columns":[{"name":"STATE",' +
    '"allowedValues":[{"value":"A","label":"Guess"}]}]}]}';
var
  LExporter, LImporter: TRpLocalSchemaFile;
  LList, LValues, LLabels, LSkipped: TStringList;
  LRelations: TObjectList;
  LExported, LSent, LImported: TJSONValue;
  LExport, LName, LPath: string;
  LCount, LSchemas: Integer;
  LSchema: TRpLocalSubSchema;
  LState: TJSONObject;
begin
  LExporter := TRpLocalSchemaFile.Create;
  LImporter := TRpLocalSchemaFile.Create;
  LList := TStringList.Create;
  LValues := TStringList.Create;
  LLabels := TStringList.Create;
  LSkipped := TStringList.Create;
  LRelations := TObjectList.Create(True);
  try
    LExporter.LoadFromFile(AFixture);
    LImporter.LoadFromFile(AFixture);
    // Ventas, described: STATE chosen with three values, a table and a
    // column described, the relation of the database described again and
    // one by hand
    LSchema := LExporter.Schemas[LExporter.IndexOfSchema('Ventas')];
    LExporter.SetColumnChosen(LSchema, 'CUSTOMERS', 'STATE', True);
    LValues.CommaText := 'A,B,C';
    LLabels.CommaText := 'Active,Blocked,Closed';
    LExporter.SetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    LExporter.SetTableContext('SALES', 'The sales');
    LExporter.SetColumnContext('SALES', 'TOTAL', 'Total with taxes');
    LList.CommaText := 'CUSTOMERID';
    LExporter.AddRelation('SALES', 'CUSTOMERS', LList, LList, 'Who bought it');
    LExporter.AddRelation('CUSTOMERS', 'SALES', LList, LList, 'Their sales');
    // The export is what the copilot sends of the subschema
    LExport := RpExportSchemaJson(LExporter, 'ventas');
    LExported := TJSONObject.ParseJSONValue(LExport);
    LSent := SchemaTablesOf(LExporter, 'Ventas');
    try
      Check((LExported is TJSONObject) and
        (TJSONObject(LExported).Values['name'].Value = 'Ventas') and
        SameJson(TJSONObject(LExported).Values['schemaTables'], LSent),
        'export: what the copilot sends of the subschema, named after it');
      Check(ForeignKeyCount(FindByName(TJSONArray(LSent), 'CUSTOMERS')) = 1,
        'export: the relation by hand travels');
      Check(Pos(#10'  "name"', StringReplace(LExport, #13, '', [rfReplaceAll])) = 2,
        'export: indented with 2 spaces');
    finally
      LSent.Free;
      LExported.Free;
    end;
    Check(RpExportSchemaFileName(LExporter, 'ventas') = 'Ventas_Config.json',
      'export: the file name of the web');
    LExported := TJSONObject.ParseJSONValue(RpExportSchemaJson(LExporter, ''));
    LSent := SchemaTablesOf(LExporter, '');
    try
      Check((LExported is TJSONObject) and
        (TJSONObject(LExported).Values['name'].Value = 'FBEXAMPLE') and
        SameJson(TJSONObject(LExported).Values['schemaTables'], LSent) and
        (TJSONArray(LSent).Count = 3),
        'export: all the tables, named after the alias');
    finally
      LSent.Free;
      LExported.Free;
    end;
    Check(RpExportSchemaFileName(LExporter, '') = 'FBEXAMPLE_Config.json',
      'export: all the tables, the file name of the alias');

    // Imported in the same database without those changes: the subschema
    // comes back, and what it says goes to the dictionary
    LCount := RpImportSchemaJson(LImporter, LExport, 'C:\exports\Ventas_Config.json',
      LName, LSkipped);
    Check((LCount = 2) and (LName = 'Ventas 2') and (LSkipped.Count = 0),
      'import: a new subschema, "Ventas 2" as Ventas exists: ' + LName + ' ' +
      IntToStr(LCount));
    LSent := SchemaTablesOf(LExporter, 'Ventas');
    LImported := SchemaTablesOf(LImporter, 'Ventas 2');
    try
      Check(SameJson(LSent, LImported),
        'import: the export of a subschema recreates it (tables, columns, ' +
        'descriptions, values and relations)');
    finally
      LImported.Free;
      LSent.Free;
    end;
    LSchema := LImporter.Schemas[LImporter.IndexOfSchema('Ventas 2')];
    LSchema.GetColumns('CUSTOMERS', LList);
    // In the order of the file (the export goes in the order of the catalog)
    Check((LSchema.Tables.CommaText = 'CUSTOMERS,SALES') and (Joined(LList) = 'CUSTOMERID,STATE'),
      'import: the tables with the columns of the file as their list: ' +
      LSchema.Tables.CommaText);
    Check((LImporter.FindTable('SALES').Values['context'].Value = 'The sales') and
      (LImporter.FindColumn('SALES', 'TOTAL').Values['context'].Value = 'Total with taxes'),
      'import: the descriptions go to the dictionary');
    LImporter.GetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    LState := TJSONObject(TJSONArray(LImporter.FindColumn('CUSTOMERS', 'STATE').Values['allowedValues']).Items[1]);
    Check((Joined(LValues) = 'A,B,C') and (Joined(LLabels) = 'Active,Blocked,Closed') and
      (LState.Values['futureColor'] <> nil),
      'import: the allowed values go to the dictionary (a value keeps what it had)');
    LImporter.GetRelations(LSchema, LRelations);
    Check((LRelations.Count = 2) and
      not TRpLocalRelation(LRelations[1]).IsManual and
      (TRpLocalRelation(LRelations[1]).Context = 'Who bought it') and
      TRpLocalRelation(LRelations[0]).IsManual and
      (TRpLocalRelation(LRelations[0]).Context = 'Their sales'),
      'import: the declared relation takes the description, a new one enters by hand');
    LRelations.Clear;
    LImporter.GetRelations(nil, LRelations);
    Check(LRelations.Count = 2, 'import: no relation twice');
    LRelations.Clear;
    // Through a file, again: "Ventas 3"
    LPath := IncludeTrailingPathDelimiter(AFolder) + RpExportSchemaFileName(LExporter, 'Ventas');
    RpExportSchemaToFile(LExporter, 'Ventas', LPath);
    LCount := RpImportSchemaFile(LImporter, LPath, LName, LSkipped);
    Check((LCount = 2) and (LName = 'Ventas 3'), 'import: from a file, "Ventas 3": ' + LName);

    // The old Desktop
    LCount := RpImportSchemaJson(LImporter, DesktopFile, 'desktop.json', LName, LSkipped);
    LSchema := LImporter.Schemas[LImporter.IndexOfSchema(LName)];
    Check((LCount = 3) and (LName = 'Desktop') and
      (LSchema.Tables.CommaText = 'SALES,PRODUCTS,CUSTOMERS'),
      'import: PascalCase and numeric types, the tables as the catalog spells them: ' +
      LSchema.Tables.CommaText);
    LSchema.GetColumns('SALES', LList);
    Check(Joined(LList) = 'SALEID,TOTAL', 'import: the columns of the file that are there');
    LSchema.GetColumns('PRODUCTS', LList);
    Check(Joined(LList) = 'PRODUCTID', 'import: no column left, its primary key');
    Check(LImporter.FindColumn('SALES', 'TOTAL').Values['dataType'].Value = 'Currency',
      'import: the type is the one of the catalog');
    Check((LImporter.FindTable('SALES').Values['context'].Value = 'Sales of the old Desktop') and
      (LImporter.FindColumn('SALES', 'TOTAL').Values['context'].Value = 'Total amount') and
      (LImporter.FindColumn('SALES', 'SALEID').Values['context'].Value = ''),
      'import: what the file describes, read whatever the case of its names');
    LImporter.GetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    Check((Joined(LValues) = 'X') and (Joined(LLabels) = 'Closed'),
      'import: the allowed values of the file win');
    LImporter.GetRelations(nil, LRelations);
    Check((LRelations.Count = 2) and
      (TRpLocalRelation(LRelations[1]).Context = 'From the Desktop'),
      'import: the relation of the database, described by the old Desktop');
    LRelations.Clear;
    Check(Joined(LSkipped) = 'SALES.DISCOUNT,GONE,PRODUCTS.PRICE',
      'import: what is not in the database is said: ' + Joined(LSkipped));
    Check(RpShortNameList(LSkipped, 2) = 'SALES.DISCOUNT, GONE, ' + {$IFDEF FPC}#$E2#$80#$A6{$ELSE}#$2026{$ENDIF},
      'import: a short list of what was not imported');
    Check(RpShortNameList(LSkipped, 5) = 'SALES.DISCOUNT, GONE, PRODUCTS.PRICE',
      'import: a short list, whole');

    // "Generate with AI": what the dictionary has written is kept, the AI
    // only fills what is empty (SALEID has no description)
    LCount := RpImportGeneratedSchemaJson(LImporter, GeneratedFile, LName, LSkipped);
    LSchema := LImporter.Schemas[LImporter.IndexOfSchema(LName)];
    Check((LCount = 2) and (LName = 'Sales by the AI') and
      (LSchema.Tables.CommaText = 'SALES,CUSTOMERS'),
      'generated: a new subschema with the tables of the AI: ' + LName + ' ' +
      LSchema.Tables.CommaText);
    Check(LImporter.FindTable('SALES').Values['context'].Value = 'Sales of the old Desktop',
      'generated: the description of a table that was written is kept');
    Check(LImporter.FindColumn('SALES', 'TOTAL').Values['context'].Value = 'Total amount',
      'generated: the one of a column too');
    Check(LImporter.FindColumn('SALES', 'SALEID').Values['context'].Value = 'Number of the sale',
      'generated: an empty one, the AI fills it');
    LImporter.GetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    Check(Joined(LValues) = 'X', 'generated: the allowed values that were there are kept');
    LImporter.GetRelations(nil, LRelations);
    Check((LRelations.Count = 2) and
      (TRpLocalRelation(LRelations[1]).Context = 'From the Desktop'),
      'generated: and the description of the relation');
    LRelations.Clear;
    // The same text imported as a file: what is imported wins, as before
    RpImportSchemaJson(LImporter, GeneratedFile, '', LName, LSkipped);
    LImporter.GetAllowedValues('CUSTOMERS', 'STATE', LValues, LLabels);
    LImporter.GetRelations(nil, LRelations);
    Check((LImporter.FindTable('SALES').Values['context'].Value = 'Guess of the AI') and
      (LImporter.FindColumn('SALES', 'TOTAL').Values['context'].Value = 'Guess of the AI') and
      (Joined(LValues) = 'A') and (LRelations.Count = 2) and
      (TRpLocalRelation(LRelations[1]).Context = 'Guess of the AI'),
      'generated: an import of a file still wins');
    LRelations.Clear;

    // Without a name: the file name, without "_Config"
    LCount := RpImportSchemaJson(LImporter, '{"name":"","schemaTables":[{"name":"PRODUCTS"}]}',
      'C:\exports\Compras_Config.json', LName, LSkipped);
    Check((LCount = 1) and (LName = 'Compras'), 'import: without a name, the file name: ' + LName);
    LCount := RpImportSchemaJson(LImporter, '{"schemaTables":[]}', 'ventas_config.JSON',
      LName, LSkipped);
    Check((LCount = 0) and (LName = 'ventas 4'), 'import: without a name, numbered: ' + LName);

    // Not a schema
    LSchemas := LImporter.SchemaCount;
    Check((RpImportSchemaJson(LImporter, '{"tables":[]}', 'x.json', LName, LSkipped) = -1) and
      (RpImportSchemaJson(LImporter, 'not json', 'x.json', LName, LSkipped) = -1) and
      (RpImportSchemaJson(LImporter, '[{"name":"SALES"}]', 'x.json', LName, LSkipped) = -1) and
      (RpImportSchemaJson(LImporter, '{"name":"X","schemaTables":{}}', 'x.json', LName, LSkipped) = -1) and
      (LImporter.SchemaCount = LSchemas) and (LName = ''),
      'import: a file that is not a schema is refused, nothing changes');
  finally
    LRelations.Free;
    LSkipped.Free;
    LLabels.Free;
    LValues.Free;
    LList.Free;
    LImporter.Free;
    LExporter.Free;
  end;
end;

// F8 (docs/esquemas-locales-pantalla-plan.md 5.7): what goes to the AI is a
// subschema, never the dictionary; and the import from the library of
// Reportman AI is the import of a file named after the library schema
procedure TestOnlySubschemas(const AFixture: string);
var
  LConfig: TRpApiDatabaseConfig;
  LDatabases: TRpDatabaseInfoList;
  LFile: TRpLocalSchemaFile;
  LSkipped: TStringList;
  LTables, LSent: TJSONValue;
  LJson, LMessage, LName: string;
  LCount, LSchemas: Integer;
  LRaised: Boolean;
begin
  LFile := TRpLocalSchemaFile.Create;
  LSkipped := TStringList.Create;
  try
    LFile.LoadFromFile(AFixture);
    // A subschema: its tables, spelled as the file
    LJson := RpSubSchemaTablesJson(LFile, 'FBEXAMPLE', 'ventas', LName);
    LTables := TJSONObject.ParseJSONValue(LJson);
    LSent := SchemaTablesOf(LFile, 'Ventas');
    try
      Check((LName = 'Ventas') and SameJson(LTables, LSent) and
        (Names(TJSONArray(LTables)) = 'CUSTOMERS,SALES'),
        'to the AI: the tables of the subschema, as the file spells it');
    finally
      LSent.Free;
      LTables.Free;
    end;
    // No subschema, or one gone from the file: nothing, never all the tables
    LRaised := False;
    LMessage := '';
    try
      RpSubSchemaTablesJson(LFile, 'FBEXAMPLE', '', LName);
    except
      on E: Exception do
      begin
        LRaised := True;
        LMessage := E.Message;
      end;
    end;
    Check(LRaised and (LMessage = RpSubSchemaRequiredMessage('FBEXAMPLE')) and
      (Pos('FBEXAMPLE', LMessage) > 0),
      'to the AI: without a subschema it asks for one (1984): ' + LMessage);
    LRaised := False;
    try
      RpSubSchemaTablesJson(LFile, 'FBEXAMPLE', 'Gone', LName);
    except
      on E: Exception do
        LRaised := E.Message = RpSubSchemaRequiredMessage('FBEXAMPLE');
    end;
    Check(LRaised, 'to the AI: a subschema gone from the file is not all the tables');

    // The resolver of the copilot and of the SQL dialog: an empty subschema
    // raises before reading anything (no database here)
    LDatabases := TRpDatabaseInfoList.Create(nil);
    LConfig := TRpApiDatabaseConfig.Create;
    try
      LDatabases.Add('FBEXAMPLE');
      LConfig.LocalAlias := 'FBEXAMPLE';
      LConfig.LocalSchemaName := '';
      LRaised := False;
      LMessage := '';
      try
        RpResolveLocalSchemaConfig(LConfig, LDatabases.Items[0], nil);
      except
        on E: Exception do
        begin
          LRaised := True;
          LMessage := E.Message;
        end;
      end;
      Check(LRaised and (LMessage = RpSubSchemaRequiredMessage('FBEXAMPLE')) and
        not LConfig.HasInlineSchema,
        'resolver: no subschema, no inline schema (1984): ' + LMessage);
    finally
      LConfig.Free;
      LDatabases.Free;
    end;

    // The library: a DatabaseConfig of the web (PascalCase), named after the
    // schema of the library, not after the "name" of the JSON
    LJson := '{"Name":"Config of the web","SchemaTables":[' +
      '{"Name":"sales","Columns":[{"Name":"SALEID"},{"Name":"TOTAL"}]},' +
      '{"Name":"GONE"}]}';
    LCount := RpImportLibrarySchemaJson(LFile, LJson, 'Library sales', LName, LSkipped);
    Check((LCount = 1) and (LName = 'Library sales') and
      (LFile.Schemas[LFile.IndexOfSchema(LName)].Tables.CommaText = 'SALES') and
      (LSkipped.CommaText = 'GONE'),
      'library: the import of a file, named after the library schema: ' + LName);
    LCount := RpImportLibrarySchemaJson(LFile, LJson, 'Library sales', LName, LSkipped);
    Check((LCount = 1) and (LName = 'Library sales 2'),
      'library: imported again, "name 2": ' + LName);
    LCount := RpImportLibrarySchemaJson(LFile, '[{"name":"PRODUCTS"}]', 'Products',
      LName, LSkipped);
    Check((LCount = 1) and (LName = 'Products'),
      'library: the bare array of the tables is a schema too');
    LSchemas := LFile.SchemaCount;
    Check((RpImportLibrarySchemaJson(LFile, '{"tables":[]}', 'X', LName, LSkipped) = -1) and
      (RpImportLibrarySchemaJson(LFile, 'not json', 'X', LName, LSkipped) = -1) and
      (LFile.SchemaCount = LSchemas),
      'library: what is not a schema is refused, nothing changes');
  finally
    LSkipped.Free;
    LFile.Free;
  end;
end;

// The relations deleted and discarded (the "excludedRelations" of a
// subschema and of the root, spec R1-R7 of 17-10-2026): read and written,
// what travels and what is suggested, adding one again, a refresh, and the
// change of a relation by hand
procedure TestExcludedRelations(const AFixture, AFolder: string);
var
  LFile: TRpLocalSchemaFile;
  LList, LTarget: TStringList;
  LRelations: TObjectList;
  LVentas, LCopy, LSolo: TRpLocalSubSchema;
  LRelation: TRpLocalRelation;
  LSent: TJSONValue;
  LRoot, LEntry, LForeignKey: TJSONObject;
  LPath: string;

  function RelationCount(ASchema: TRpLocalSubSchema): Integer;
  begin
    LRelations.Clear;
    LFile.GetRelations(ASchema, LRelations);
    Result := LRelations.Count;
  end;

  function SuggestionCount(ASchema: TRpLocalSubSchema): Integer;
  begin
    LRelations.Clear;
    LFile.GetSuggestedRelations(ASchema, LRelations);
    Result := LRelations.Count;
  end;

  // The relations of a table in what a subschema sends
  function SentForeignKeys(const ASchemaName, ATable: string): Integer;
  begin
    LSent := SchemaTablesOf(LFile, ASchemaName);
    try
      Result := ForeignKeyCount(FindByName(TJSONArray(LSent), ATable));
    finally
      FreeAndNil(LSent);
    end;
  end;

  function SchemaNamed(const AName: string): TRpLocalSubSchema;
  begin
    Result := LFile.Schemas[LFile.IndexOfSchema(AName)];
  end;

begin
  LFile := TRpLocalSchemaFile.Create;
  LList := TStringList.Create;
  LTarget := TStringList.Create;
  LRelations := TObjectList.Create(True);
  LRelation := TRpLocalRelation.Create;
  try
    LFile.LoadFromFile(AFixture);
    LVentas := SchemaNamed('Ventas');
    LSolo := SchemaNamed('Solo ventas');
    // The shared fixture: Solo ventas discarded the relation to CUSTOMERS
    Check((LSolo.ExcludedRelations.Count = 1) and (SuggestionCount(LSolo) = 0) and
      LFile.RelationExcluded(LSolo, 'SALES', TJSONObject(TJSONArray(
      LFile.FindTable('SALES').Values['foreignKeys']).Items[0])) and
      not LFile.RelationExcluded(LVentas, 'SALES', TJSONObject(TJSONArray(
      LFile.FindTable('SALES').Values['foreignKeys']).Items[0])),
      'R1: the excludedRelations of a subschema of the fixture are read, for it only');
    LCopy := LFile.DuplicateSchema(LFile.IndexOfSchema('Ventas'), 'Ventas 2');
    // R3: deleted in a subschema, the relation leaves it; the dictionary
    // and the other subschemas keep it
    Check(RelationCount(LVentas) = 1, 'excluded: the relation of the database travels in Ventas');
    LFile.RemoveRelation(LVentas, TRpLocalRelation(LRelations[0]));
    Check((RelationCount(LVentas) = 0) and (LVentas.ExcludedRelations.Count = 1),
      'R3: deleted in a subschema, a relation of the database leaves it');
    Check((ForeignKeyCount(LFile.FindTable('SALES')) = 1) and (RelationCount(LCopy) = 1) and
      (RelationCount(nil) = 1), 'R3: the dictionary and the other subschemas keep it');
    // R2: it does not travel, it is not suggested
    Check((SentForeignKeys('Ventas', 'SALES') = 0) and (SentForeignKeys('Ventas 2', 'SALES') = 1) and
      (SentForeignKeys('', 'SALES') = 1), 'R2: an excluded relation does not go to the AI');
    Check(SuggestionCount(LVentas) = 0, 'R2: an excluded relation is not suggested');
    Check(not LFile.ForeignKeyTravels(LVentas, 'SALES', TJSONObject(TJSONArray(
      LFile.FindTable('SALES').Values['foreignKeys']).Items[0])),
      'R2: the screens show it does not travel');
    // R1: written in that subschema only, the version stays 2
    LPath := IncludeTrailingPathDelimiter(AFolder) + 'excluded-dbxschemas-v2.json';
    LFile.SaveToFile(LPath);
    LRoot := TJSONObject(TJSONObject.ParseJSONValue(ReadText(LPath)));
    try
      LEntry := nil;
      if FindByName(TJSONArray(LRoot.Values['schemas']), 'Ventas').Values['excludedRelations'] is TJSONArray then
        LEntry := TJSONObject(TJSONArray(FindByName(TJSONArray(LRoot.Values['schemas']),
          'Ventas').Values['excludedRelations']).Items[0]);
      Check((LEntry <> nil) and (LEntry.Values['sourceTable'].Value = 'SALES') and
        (Names(TJSONArray(LEntry.Values['sourceColumns'])) = 'CUSTOMERID') and
        (LEntry.Values['targetTable'].Value = 'CUSTOMERS') and
        (Names(TJSONArray(LEntry.Values['targetColumns'])) = 'CUSTOMERID'),
        'R1: the entry of the subschema has the two ends of the relation');
      Check((LRoot.Values['excludedRelations'] = nil) and
        (FindByName(TJSONArray(LRoot.Values['schemas']), 'Ventas 2').Values['excludedRelations'] = nil) and
        (FindByName(TJSONArray(LRoot.Values['schemas']), 'Ventas').Values['futureSchemaColor'] <> nil) and
        (LRoot.Values['version'].Value = '2'),
        'R1: an empty list is not written, the version stays 2');
      // At the root, spelled in another case and with what a newer version
      // adds to an entry
      LRoot.AddPair('excludedRelations', TJSONObject.ParseJSONValue(
        '[{"sourceTable":"sales","sourceColumns":["customerid"],"targetTable":"customers",' +
        '"targetColumns":["customerid"],"futureNote":1}]'));
      LFile.LoadFromJson(LRoot.ToJSON);
    finally
      LRoot.Free;
    end;
    LVentas := SchemaNamed('Ventas');
    LSolo := SchemaNamed('Solo ventas');
    LCopy := SchemaNamed('Ventas 2');
    Check((LVentas.ExcludedRelations.Count = 1) and (RelationCount(nil) = 0) and
      (RelationCount(LCopy) = 0) and (SuggestionCount(LSolo) = 0) and
      (SentForeignKeys('', 'SALES') = 0) and (SentForeignKeys('Ventas 2', 'SALES') = 0),
      'R1/R2: read again; the root excludes it everywhere, whatever the case of its names');
    LRoot := TJSONObject(TJSONObject.ParseJSONValue(LFile.ToJsonText));
    try
      Check((LRoot.Values['excludedRelations'] is TJSONArray) and
        (TJSONObject(TJSONArray(LRoot.Values['excludedRelations']).Items[0]).Values['futureNote'] <> nil),
        'R1: an entry keeps what it had of a newer version');
    finally
      LRoot.Free;
    end;
    // R5: added again in all the tables, it leaves the root list, not twice
    LList.CommaText := 'CUSTOMERID';
    LFile.AddRelation('SALES', 'CUSTOMERS', LList, LList, '');
    Check((LFile.ExcludedRelations.Count = 0) and (ForeignKeyCount(LFile.FindTable('SALES')) = 1) and
      (RelationCount(nil) = 1) and (RelationCount(LCopy) = 1) and (RelationCount(LVentas) = 0),
      'R5: added again, it leaves the root list (the subschema that deleted it still excludes it)');
    LFile.AddRelation('SALES', 'CUSTOMERS', LList, LList, '', LVentas);
    Check((LVentas.ExcludedRelations.Count = 0) and (RelationCount(LVentas) = 1) and
      (ForeignKeyCount(LFile.FindTable('SALES')) = 1),
      'R5: added again in the subschema, it travels there again');
    // R3: deleted in all the tables, one of the database is excluded from
    // every subschema
    RelationCount(nil);
    LFile.RemoveRelation(nil, TRpLocalRelation(LRelations[0]));
    Check((LFile.ExcludedRelations.Count = 1) and (RelationCount(nil) = 0) and
      (RelationCount(LVentas) = 0) and (ForeignKeyCount(LFile.FindTable('SALES')) = 1),
      'R3: deleted in all the tables, a relation of the database leaves every subschema');
    LFile.AddRelation('SALES', 'CUSTOMERS', LList, LList, '', LVentas);
    Check((LFile.ExcludedRelations.Count = 0) and (RelationCount(LCopy) = 1),
      'R5: added again in a subschema, it leaves the root list too');
    // A relation by hand: excluded from a subschema, deleted in all the tables
    LRelation.SourceTable := 'CUSTOMERS';
    LRelation.ForeignKey := LFile.AddRelation('CUSTOMERS', 'SALES', LList, LList,
      'Their sales', LVentas);
    Check(RelationCount(LVentas) = 2, 'a relation by hand travels in Ventas');
    LFile.RemoveRelation(LVentas, LRelation);
    Check((RelationCount(LVentas) = 1) and (LVentas.ExcludedRelations.Count = 1) and
      (ForeignKeyCount(LFile.FindTable('CUSTOMERS')) = 1) and (RelationCount(LCopy) = 2),
      'R3: a relation by hand deleted in a subschema stays in the dictionary');
    LFile.RemoveRelation(nil, LRelation);
    Check((ForeignKeyCount(LFile.FindTable('CUSTOMERS')) = 0) and
      (LVentas.ExcludedRelations.Count = 0) and (LRelation.ForeignKey = nil),
      'R3: deleted in all the tables, a relation by hand leaves the dictionary and the lists');
    // R4: a discarded suggestion is not suggested again in its subschema
    LCopy := LFile.AddSchema('Compras');
    LFile.AddSchemaTable(LCopy, 'SALES');
    Check(SuggestionCount(LCopy) = 1, 'Compras: the relation to CUSTOMERS is a suggestion');
    LFile.ExcludeRelation(LCopy, TRpLocalRelation(LRelations[0]));
    Check((SuggestionCount(LCopy) = 0) and (LCopy.ExcludedRelations.Count = 1) and
      (RelationCount(LVentas) = 1),
      'R4: a discarded suggestion leaves the suggestions of its subschema only');
    // R6: a refresh keeps the entries one of whose tables is still there
    LFile.ExcludedRelations.AddElement(TJSONObject.ParseJSONValue(
      '{"sourceTable":"PRODUCTS","sourceColumns":["PRODUCTID"],"targetTable":"GONE","targetColumns":["ID"]}'));
    LFile.ExcludedRelations.AddElement(TJSONObject.ParseJSONValue(
      '{"sourceTable":"SALES","sourceColumns":["SALEID"],"targetTable":"PRODUCTS","targetColumns":["PRODUCTID"]}'));
    LFile.SetCatalog(TJSONArray(TJSONObject.ParseJSONValue(FreshCatalog)), 'Firebird5');
    Check((LFile.ExcludedRelations.Count = 1) and
      (TJSONObject(LFile.ExcludedRelations.Items[0]).Values['sourceTable'].Value = 'SALES') and
      (LSolo.ExcludedRelations.Count = 1) and (SuggestionCount(LSolo) = 0) and
      (LCopy.ExcludedRelations.Count = 1) and (SuggestionCount(LCopy) = 0),
      'R6: a refresh keeps the entries of a table that is still there');

    // R7: a relation by hand changes its tables and its columns
    LFile.LoadFromFile(AFixture);
    LSolo := SchemaNamed('Solo ventas');
    LList.CommaText := 'SALEID';
    LTarget.CommaText := 'PRODUCTID';
    LRelation.SourceTable := 'SALES';
    LRelation.ForeignKey := LFile.AddRelation('SALES', 'PRODUCTS', LList, LTarget, 'By hand');
    LFile.ExcludeRelation(LSolo, LRelation);
    LList.CommaText := 'TOTAL';
    LTarget.CommaText := 'customerid';
    LForeignKey := LFile.UpdateRelation(LRelation, 'sales', 'customers', LList, LTarget);
    Check((LForeignKey = LRelation.ForeignKey) and
      (LForeignKey.Values['targetTable'].Value = 'CUSTOMERS') and
      (Names(TJSONArray(LForeignKey.Values['sourceColumns'])) = 'TOTAL') and
      (Names(TJSONArray(LForeignKey.Values['targetColumns'])) = 'CUSTOMERID') and
      (LForeignKey.Values['relationshipContext'].Value = 'By hand') and
      (ForeignKeyCount(LFile.FindTable('SALES')) = 2),
      'R7: a relation by hand takes another target and other columns, as the catalog spells them');
    // (Solo ventas also excludes the relation of the database: the fixture)
    Check(LFile.RelationExcluded(LSolo, 'SALES', LForeignKey) and
      (LSolo.ExcludedRelations.Count = 2),
      'R7: the subschema that excluded it excludes it with its new ends');
    LList.CommaText := 'CUSTOMERID';
    LTarget.CommaText := 'SALEID';
    LFile.UpdateRelation(LRelation, 'CUSTOMERS', 'SALES', LList, LTarget, LSolo);
    Check((ForeignKeyCount(LFile.FindTable('SALES')) = 1) and
      (ForeignKeyCount(LFile.FindTable('CUSTOMERS')) = 1) and
      (LRelation.SourceTable = 'CUSTOMERS') and (LSolo.ExcludedRelations.Count = 1),
      'R7: another source table: it moves there, and comes back where it is changed');
    LTarget.CommaText := 'CUSTOMERID';
    LForeignKey := LFile.UpdateRelation(LRelation, 'SALES', 'CUSTOMERS', LList, LTarget);
    Check((ForeignKeyCount(LFile.FindTable('CUSTOMERS')) = 0) and
      (ForeignKeyCount(LFile.FindTable('SALES')) = 1) and (LRelation.ForeignKey = LForeignKey) and
      (LForeignKey.Values['constraintName'].Value = 'FK_SALES_CUSTOMER') and
      (LForeignKey.Values['relationshipContext'].Value = 'Who bought'),
      'R7: with the ends of another relation, that one stays and this one leaves');
    try
      LFile.UpdateRelation(LRelation, 'SALES', 'PRODUCTS', LList, LList);
      Check(False, 'R7: a relation of the database does not change');
    except
      on E: Exception do
        Check(ForeignKeyCount(LFile.FindTable('SALES')) = 1,
          'R7: a relation of the database does not change');
    end;
    // A relation by hand deleted while its table has another one with the
    // same ends (a file written by hand): those ends stay excluded
    LFile.LoadFromJson('{"version":2,"tables":[' +
      '{"name":"SALES","columns":[{"name":"SALEID","isPrimaryKey":true}],"foreignKeys":[' +
      '{"constraintName":"","targetTable":"PRODUCTS","sourceColumns":["SALEID"],"targetColumns":["PRODUCTID"]},' +
      '{"constraintName":"","targetTable":"PRODUCTS","sourceColumns":["SALEID"],"targetColumns":["PRODUCTID"]}]},' +
      '{"name":"PRODUCTS","columns":[{"name":"PRODUCTID","isPrimaryKey":true}],"foreignKeys":[]}],' +
      '"schemas":[],"excludedRelations":[{"sourceTable":"SALES","sourceColumns":["SALEID"],' +
      '"targetTable":"PRODUCTS","targetColumns":["PRODUCTID"]}]}');
    LRelation.SourceTable := 'SALES';
    LRelation.ForeignKey := TJSONObject(TJSONArray(LFile.FindTable('SALES').Values['foreignKeys']).Items[0]);
    LFile.DeleteRelation(LRelation);
    Check((ForeignKeyCount(LFile.FindTable('SALES')) = 1) and (LFile.ExcludedRelations.Count = 1),
      'R3: a relation by hand deleted while another one has its ends: they stay excluded');
    LRelation.ForeignKey := TJSONObject(TJSONArray(LFile.FindTable('SALES').Values['foreignKeys']).Items[0]);
    LFile.DeleteRelation(LRelation);
    Check((ForeignKeyCount(LFile.FindTable('SALES')) = 0) and (LFile.ExcludedRelations.Count = 0),
      'R3: the last one with those ends deleted: its entries leave the lists');
  finally
    LRelation.Free;
    LRelations.Free;
    LTarget.Free;
    LList.Free;
    LFile.Free;
  end;
end;

// The items of a list joined with commas, as they are (CommaText quotes)
function PlainJoined(AList: TStrings): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to AList.Count - 1 do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + AList[I];
  end;
end;

// The templates of the library (spec L/D of 18-10-2026): the placeholders of
// the names of its tables and their values in a catalog, what the import
// makes of them, and the coverage that detects the system of a database. The
// same fixture and results as the C# designer and Reportman.Server.Web
procedure TestLibraryTemplates(const AFolder: string);
var
  LFile: TRpLocalSchemaFile;
  LB1, LBC, LCronus, LName, LOther, LSAP: string;
  LColumns, LNames, LSkipped, LValues: TStringList;
  LCount, LMatched, LTotal: Integer;
  LSchema: TRpLocalSubSchema;
begin
  LFile := TRpLocalSchemaFile.Create;
  LColumns := TStringList.Create;
  LNames := TStringList.Create;
  LSkipped := TStringList.Create;
  LValues := TStringList.Create;
  try
    Check(LFile.LoadFromFile(AFolder + 'dbxschemas-library.json'),
      'templates: the catalog of the fixture is read');
    LBC := ReadText(AFolder + 'library-bc-invoices.json');
    LB1 := ReadText(AFolder + 'library-b1-invoices.json');
    LSAP := ReadText(AFolder + 'library-sap-invoice.json');
    // The companies as the catalog spells them (a source without an encoding
    // does not write them)
    LFile.GetTableNames(LNames);
    LCronus := Copy(LNames[1], 1, Pos('$', LNames[1]) - 1);
    LOther := Copy(LNames[5], 1, Pos('$', LNames[5]) - 1);
    Check((Pos('CRONUS', LCronus) = 1) and (LOther = 'Otra Empresa'),
      'templates: two companies in the catalog');

    RpImportPlaceholders(LFile, LBC, LNames);
    Check(PlainJoined(LNames) = 'COMPANY_NAME',
      'templates 1: Dynamics BC has one placeholder: ' + PlainJoined(LNames));
    RpImportPlaceholderValues(LFile, LBC, 'COMPANY_NAME', LValues);
    Check((LValues.Count = 2) and (LValues[0] = LCronus) and (LValues[1] = LOther),
      'templates 1: its values, the one with more tables first: ' + PlainJoined(LValues));

    LValues.Clear;
    LCount := RpImportLibrarySchemaJson(LFile, LBC, 'Invoices', LName, LSkipped,
      LValues);
    LSchema := LFile.Schemas[LFile.IndexOfSchema(LName)];
    Check((LCount = 5) and (LSkipped.Count = 0) and
      (PlainJoined(LSchema.Tables) = 'Company,' + LCronus + '$Customer,' + LCronus +
      '$Item,' + LCronus + '$Sales Invoice Header,' + LCronus + '$Sales Invoice Line'),
      'templates 2: without values, the first company: ' + PlainJoined(LSchema.Tables));
    Check((LValues.Count = 1) and (LValues[0] = 'COMPANY_NAME=' + LCronus) and
      (RpTemplateValuesText(LValues) = '{COMPANY_NAME} = ' + LCronus),
      'templates 2: the value used: ' + RpTemplateValuesText(LValues));
    LSchema.GetColumns(LCronus + '$Sales Invoice Line', LColumns);
    Check(PlainJoined(LColumns) = 'Document No_,Type,No_,Quantity,Line Amount',
      'templates 2: the columns of the schema, in the order of the catalog: ' +
      PlainJoined(LColumns));

    LValues.Text := 'COMPANY_NAME=' + LOther;
    LCount := RpImportLibrarySchemaJson(LFile, LBC, 'Invoices', LName, LSkipped,
      LValues);
    LSchema := LFile.Schemas[LFile.IndexOfSchema(LName)];
    Check((LCount = 3) and (LName = 'Invoices 2') and
      (PlainJoined(LSchema.Tables) = 'Company,' + LOther + '$Customer,' + LOther + '$Item') and
      (PlainJoined(LSkipped) = '[{COMPANY_NAME}$Sales Invoice Header],' +
      '[{COMPANY_NAME}$Sales Invoice Line]') and
      (LValues.Count = 1) and (LValues[0] = 'COMPANY_NAME=' + LOther),
      'templates 3: the other company: ' + PlainJoined(LSchema.Tables) + ' / ' +
      PlainJoined(LSkipped));

    RpImportPlaceholders(LFile, LB1, LNames);
    Check(LNames.Count = 0,
      'templates 4: Business One has none (its placeholder is in a qualifier)');
    LCount := RpImportLibrarySchemaJson(LFile, LB1, 'Invoices B1', LName,
      LSkipped, LValues);
    LSchema := LFile.Schemas[LFile.IndexOfSchema(LName)];
    Check((LCount = 2) and (PlainJoined(LSchema.Tables) = 'OINV,INV1') and
      (PlainJoined(LSkipped) = 'Empresas') and (LValues.Count = 0),
      'templates 4: without the qualifier: ' + PlainJoined(LSchema.Tables) + ' / ' +
      PlainJoined(LSkipped));

    RpImportCoverage(LFile, LBC, LMatched, LTotal);
    Check((LMatched = 5) and (LTotal = 5) and RpImportCoverageDetected(LMatched, LTotal),
      Format('templates 5: Dynamics BC, %d of %d, detected', [LMatched, LTotal]));
    RpImportCoverage(LFile, LB1, LMatched, LTotal);
    Check((LMatched = 2) and (LTotal = 3) and RpImportCoverageDetected(LMatched, LTotal),
      Format('templates 5: Business One, %d of %d, detected', [LMatched, LTotal]));
    RpImportCoverage(LFile, LSAP, LMatched, LTotal);
    Check((LMatched = 2) and (LTotal = 6) and not RpImportCoverageDetected(LMatched, LTotal),
      Format('templates 5: SAP R3, %d of %d, not detected', [LMatched, LTotal]));
    Check(RpImportCoverageDetected(1, 1) and not RpImportCoverageDetected(1, 2) and
      not RpImportCoverageDetected(0, 0),
      'templates 5: one table detects only a schema of one table');

    // A placeholder written twice takes the same text both times (XY_ZW,
    // first in the catalog, does not match)
    LFile.LoadFromJson('{"version":2,"tables":[{"name":"XY_ZW","columns":[]},' +
      '{"name":"XY_XY","columns":[]}],"schemas":[]}');
    RpImportPlaceholderValues(LFile, '{"schemaTables":[{"name":"{P}_{P}"}]}', 'P',
      LValues);
    LCount := RpImportSchemaJson(LFile, '{"name":"Twice","schemaTables":' +
      '[{"name":"{P}_{P}"}]}', 'x.json', LName, LSkipped);
    Check((PlainJoined(LValues) = 'XY') and (LCount = 1) and
      (PlainJoined(LFile.Schemas[LFile.IndexOfSchema(LName)].Tables) = 'XY_XY'),
      'templates: a placeholder written twice, the same text: ' + PlainJoined(LValues));
  finally
    LValues.Free;
    LSkipped.Free;
    LNames.Free;
    LColumns.Free;
    LFile.Free;
  end;
end;

// A text with accents, written with its code points (a source without an
// encoding can not hold them): UTF-8 bytes in FPC, UTF-16 in Delphi
function U(const ACodes: array of Integer): string;
var
  I: Integer;
  LText: UnicodeString;
begin
  LText := '';
  for I := Low(ACodes) to High(ACodes) do
    LText := LText + WideChar(ACodes[I]);
{$IFDEF FPC}
  Result := UTF8Encode(LText);
{$ELSE}
  Result := LText;
{$ENDIF}
end;

function ValueText(AObject: TJSONObject; const AName: string): string;
begin
  Result := '';
  if (AObject <> nil) and (AObject.Values[AName] <> nil) then
    Result := AObject.Values[AName].Value;
end;

// The filter of the lists (spec F of 18-10-2026) and the large catalog (spec
// C): the shared cases of the C# designer and Reportman.Server.Web
procedure TestFilterAndLargeCatalog;
var
  LCategoria, LEspana: string;
  LFile: TRpLocalSchemaFile;
  LCatalog: TJSONArray;
  LNames, LUnread: TStringList;
  LTable: TJSONObject;
begin
  // "Categoria" and "Espana" with their accents (U+00ED, U+00F1)
  LCategoria := 'Categor' + U([$00ED]) + 'a de producto';
  LEspana := 'CRONUS Espa' + U([$00F1]) + 'a S_A_$Item';
  Check(RpFilterMatches('cliente activo', 'CUSTOMERS', 'Clientes activos y bloqueados') and
    not RpFilterMatches('cliente borrado', 'CUSTOMERS', 'Clientes activos y bloqueados') and
    RpFilterMatches('cust ACTIV', 'CUSTOMERS', 'Clientes activos y bloqueados') and
    RpFilterMatches('', 'CUSTOMERS', 'Clientes activos y bloqueados') and
    RpFilterMatches('   ', 'CUSTOMERS', 'Clientes activos y bloqueados'),
    'filter: every word in the name or the description, in any order');
  Check(RpFilterMatches('categoria', 'PRODUCTS', LCategoria) and
    RpFilterMatches('CATEGOR' + U([$00CD]) + 'A', 'PRODUCTS', LCategoria) and
    RpFilterMatches('espana item', LEspana, '') and
    RpFilterMatches('ESPA' + U([$00D1]) + 'A', LEspana, ''),
    'filter: without case or accents');
  Check(not RpFilterMatches('cabecera pedido', 'VBAK', 'Documento de ventas: datos de cabecera') and
    RpFilterMatches('ventas cabecera', 'VBAK', 'Documento de ventas: datos de cabecera') and
    not RpFilterMatches('kna1 cliente', 'KNA1', ''),
    'filter: a word that is in no field leaves the item out');

  // The columns read later go to the tables not read, and only to them
  LFile := TRpLocalSchemaFile.Create;
  LNames := TStringList.Create;
  LUnread := TStringList.Create;
  try
    LFile.LoadFromJson('{"version":2,"tables":[' +
      '{"name":"A","context":"Tabla A","columns":[],"foreignKeys":[],"columnsRead":false},' +
      '{"name":"B","context":"","columns":[{"name":"X","dataType":"String","context":"dicho"}],' +
      '"foreignKeys":[]}],"schemas":[]}');
    LNames.CommaText := 'a,B,GONE';
    LFile.GetUnreadTables(LNames, LUnread);
    Check((LFile.UnreadTableCount = 1) and not LFile.ColumnsRead('A') and
      LFile.ColumnsRead('B') and (PlainJoined(LUnread) = 'A'),
      'large catalog: A is not read, B is: ' + PlainJoined(LUnread));
    LCatalog := TJSONArray(TJSONObject.ParseJSONValue('[' +
      '{"name":"A","context":"","columns":[{"name":"ID","dataType":"Integer","context":"",' +
      '"isPrimaryKey":true},{"name":"NAME","dataType":"String","context":""}],' +
      '"foreignKeys":[{"constraintName":"FK_A_B","targetTable":"B","sourceColumns":["ID"],' +
      '"targetColumns":["X"],"relationshipContext":""}]},' +
      '{"name":"B","context":"","columns":[{"name":"Y","dataType":"String","context":""}],' +
      '"foreignKeys":[]}]'));
    try
      LFile.MergeColumns(LCatalog);
    finally
      LCatalog.Free;
    end;
    LTable := LFile.FindTable('A');
    LFile.GetColumnNames('A', LNames);
    Check(LFile.ColumnsRead('A') and (LFile.UnreadTableCount = 0) and
      (PlainJoined(LNames) = 'ID,NAME') and (ValueText(LTable, 'context') = 'Tabla A') and
      (ForeignKeyCount(LTable) = 1) and (LTable.Values['columnsRead'] = nil),
      'large catalog: the columns of A, its key and its relation, its description kept');
    LFile.GetPrimaryKey('A', LNames);
    LFile.GetColumnNames('B', LUnread);
    Check((PlainJoined(LNames) = 'ID') and (PlainJoined(LUnread) = 'X') and
      (ValueText(LFile.FindColumn('B', 'X'), 'context') = 'dicho'),
      'large catalog: B, read already, is not touched');
    // Read again: the marks are the catalog's of now, the descriptions stay
    LFile.LoadFromJson('{"version":2,"tables":[' +
      '{"name":"A","context":"Tabla A","columns":[],"foreignKeys":[],"columnsRead":false},' +
      '{"name":"B","context":"Tabla B","columns":[],"foreignKeys":[]}],"schemas":[]}');
    LCatalog := TJSONArray(TJSONObject.ParseJSONValue('[' +
      '{"name":"A","context":"","columns":[{"name":"ID","dataType":"Integer","context":""}],"foreignKeys":[]},' +
      '{"name":"B","context":"","columns":[],"foreignKeys":[],"columnsRead":false}]'));
    LFile.SetCatalog(LCatalog, 'SQLite');
    Check(LFile.ColumnsRead('A') and not LFile.ColumnsRead('B') and
      (ValueText(LFile.FindTable('B'), 'context') = 'Tabla B') and
      (ValueText(LFile.FindTable('A'), 'context') = 'Tabla A'),
      'large catalog: the marks are the ones of the catalog read now');
  finally
    LUnread.Free;
    LNames.Free;
    LFile.Free;
  end;
end;

type
  // A read of rows without a database: ARows rows, AStep ms each, the
  // cancel checked between them unless AChecks is False (a driver that
  // does not stop)
  TTestRowsTask = class(TRpReadTask)
  public
    RowCount, StepMs: Integer;
    Checks: Boolean;
    procedure Run; override;
  end;

procedure TTestRowsTask.Run;
var
  I: Integer;
begin
  Progress.SetPhase(rrpExecuting);
  Sleep(StepMs);
  Progress.SetPhase(rrpFetching);
  for I := 1 to RowCount do
  begin
    Sleep(StepMs);
    Progress.AddRow;
    if Checks then
      Progress.Check;
  end;
end;

// Waits for a task, at most AMs
function WaitDone(ATask: TRpReadTask; AMs: Integer): Boolean;
var
  I: Integer;
begin
  for I := 1 to AMs div 10 do
  begin
    if ATask.Done then
      Break;
    Sleep(10);
  end;
  Result := ATask.Done;
end;

// The reads of the screens (spec P of 18-10-2026): the worker runs a task,
// a cancel stops it between rows, and a task that does not stop is given up
// and freed by the worker, which ends on its own
procedure TestReadWorker;
var
  LTask: TTestRowsTask;
  LWorker: TRpReadWorker;
begin
  LWorker := TRpReadWorker.Create(nil);
  try
    LTask := TTestRowsTask.Create(nil);
    LTask.RowCount := 20;
    LTask.StepMs := 1;
    LTask.Checks := True;
    LWorker.Post(LTask);
    Check(WaitDone(LTask, 5000) and not LTask.Cancelled and not LTask.Failed and
      (LTask.Progress.Rows = 20) and (LTask.Progress.Phase = rrpFetching),
      'worker: a read runs to its end, counting its rows');
    LTask.Free;

    LTask := TTestRowsTask.Create(nil);
    LTask.RowCount := 100000;
    LTask.StepMs := 1;
    LTask.Checks := True;
    LWorker.Post(LTask);
    Sleep(100);
    LTask.Progress.Cancel;
    Check(WaitDone(LTask, 5000) and LTask.Cancelled and
      (LTask.Progress.Rows < 100000),
      Format('worker: a cancel stops it between rows (%d rows)', [LTask.Progress.Rows]));
    LTask.Free;

    // A driver that does not stop: given up, the worker frees it
    LTask := TTestRowsTask.Create(nil);
    LTask.RowCount := 30;
    LTask.StepMs := 10;
    LTask.Checks := False;
    LWorker.Post(LTask);
    Sleep(50);
    LTask.Progress.Cancel;
    Check(LWorker.Abandon(LTask),
      'worker: a read that does not stop is given up while it runs');
  finally
    // It ends after that read and frees itself (and the task)
    LWorker.Retire;
  end;
  Sleep(800);
  Check(True, 'worker: retired, it ended on its own');
end;

// The file of the connection (D) and the whole file imported (F) of spec X.6
const
  ImportAllDest =
    '{"version":2,"alias":"T","dialect":"SQLite","generatedUtc":"","tables":[' +
    '{"name":"ORDERS","context":"D orders","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true},' +
    '{"name":"STATUS","dataType":"String","context":"","allowedValues":[{"value":"A","label":"a"}]},' +
    '{"name":"X","dataType":"Integer","context":""}],"foreignKeys":[' +
    '{"constraintName":"","targetTable":"PRODUCTS","sourceColumns":["X"],"targetColumns":["ID"],' +
    '"relationshipContext":"D by hand"}]},' +
    '{"name":"CUSTOMERS","context":"D customers","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true},' +
    '{"name":"Y","dataType":"Integer","context":""}],"foreignKeys":[]},' +
    '{"name":"PRODUCTS","context":"","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true}],"foreignKeys":[]}],' +
    '"schemas":[{"name":"Sales","description":"D sales","tables":["ORDERS","CUSTOMERS"]},' +
    '{"name":"Mine","description":"","tables":["PRODUCTS"]}]}';
  ImportAllFile =
    '{"version":2,"alias":"OTHER","dialect":"SQLite","generatedUtc":"","tables":[' +
    '{"name":"orders","context":"F orders","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true},' +
    '{"name":"STATUS","dataType":"String","context":"","allowedValues":' +
    '[{"value":"B","label":"b"},{"value":"C","label":"c"}]},' +
    '{"name":"NOPE","dataType":"Integer","context":"a column this database lacks"}],"foreignKeys":[]},' +
    '{"name":"CUSTOMERS","context":"","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true},' +
    '{"name":"Y","dataType":"Integer","context":""}],"foreignKeys":[' +
    '{"constraintName":"","targetTable":"ORDERS","sourceColumns":["Y"],"targetColumns":["ID"],' +
    '"relationshipContext":"F by hand"}]},' +
    '{"name":"GHOST","context":"a table this database lacks","columns":[],"foreignKeys":[]},' +
    '{"name":"PRODUCTS","context":"","columns":[' +
    '{"name":"ID","dataType":"Integer","context":"","isPrimaryKey":true}],"foreignKeys":[]}],' +
    '"schemas":[{"name":"sales","description":"F sales","tables":["ORDERS","GHOST"],' +
    '"columns":{"ORDERS":["ID","STATUS","NOPE"]}},' +
    '{"name":"New","description":"","tables":["CUSTOMERS"],"columns":{"CUSTOMERS":["ID","ZZZ"]}}],' +
    '"excludedRelations":[{"sourceTable":"ORDERS","sourceColumns":["X"],' +
    '"targetTable":"PRODUCTS","targetColumns":["ID"]}]}';

// The relations by hand of a table (an empty constraintName)
function ManualCount(AFile: TRpLocalSchemaFile; const ATable: string): Integer;
var
  I: Integer;
  LForeignKeys: TJSONArray;
begin
  Result := 0;
  LForeignKeys := TJSONArray(AFile.FindTable(ATable).Values['foreignKeys']);
  for I := 0 to LForeignKeys.Count - 1 do
    if TJSONObject(LForeignKeys.Items[I]).Values['constraintName'].Value = '' then
      Inc(Result);
end;

function SchemaNames(AFile: TRpLocalSchemaFile): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to AFile.SchemaCount - 1 do
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + AFile.Schemas[I].Name;
  end;
end;

// Export all / Import all (spec X of 19-10-2026)
procedure TestImportAll;
var
  LFile, LOther: TRpLocalSchemaFile;
  LSkipped, LValues, LLabels, LList: TStringList;
  LAdded, LReplaced: Integer;
  LTable: TJSONObject;
begin
  LFile := TRpLocalSchemaFile.Create;
  LSkipped := TStringList.Create;
  LValues := TStringList.Create;
  LLabels := TStringList.Create;
  LList := TStringList.Create;
  try
    // Merge
    LFile.LoadFromJson(ImportAllDest);
    Check(RpLocalSchemaHasContent(LFile), 'import all: a file with subschemas has content');
    RpImportAllSchemas(LFile, ImportAllFile, False, LSkipped, LAdded, LReplaced);
    Check(SchemaNames(LFile) = 'sales,Mine,New',
      'import all, merge: the subschema with the same name replaced in its place, the others kept, the new one at the end (' +
      SchemaNames(LFile) + ')');
    Check((LAdded = 2) and (LReplaced = 1), Format('import all, merge: 2 imported, 1 replaced (%d, %d)',
      [LAdded, LReplaced]));
    Check((LFile.Schemas[0].Tables.CommaText = 'ORDERS') and (LFile.Schemas[0].Description = 'F sales'),
      'import all, merge: the subschema of the file, with the tables of this database as it spells them (' +
      LFile.Schemas[0].Tables.CommaText + ')');
    LFile.Schemas[0].GetColumns('ORDERS', LList);
    Check(LList.CommaText = 'ID,STATUS', 'import all: its list of columns, of the columns of this database (' +
      LList.CommaText + ')');
    Check((LFile.FindTable('ORDERS').Values['context'].Value = 'F orders') and
      (LFile.FindTable('CUSTOMERS').Values['context'].Value = 'D customers'),
      'import all, merge: the description of the file wins where it has one, the other one stays');
    LFile.GetAllowedValues('ORDERS', 'STATUS', LValues, LLabels);
    Check(LValues.CommaText = 'B,C', 'import all: the allowed values of the file (' + LValues.CommaText + ')');
    Check((ManualCount(LFile, 'ORDERS') = 1) and (ManualCount(LFile, 'CUSTOMERS') = 1),
      'import all, merge: both relations by hand');
    Check(LFile.ExcludedRelations.Count = 1, 'import all: the exclusion of the root of the file');
    Check((LSkipped.IndexOf('GHOST') >= 0) and (LSkipped.IndexOf('ORDERS.NOPE') >= 0) and
      (LSkipped.IndexOf('CUSTOMERS.ZZZ') >= 0) and (LSkipped.Count = 3),
      'import all: what this database lacks is skipped, the lists of the subschemas too (' +
      LSkipped.CommaText + ')');
    // The same file again: nothing added twice
    RpImportAllSchemas(LFile, ImportAllFile, False, LSkipped, LAdded, LReplaced);
    Check((SchemaNames(LFile) = 'sales,Mine,New') and (LAdded = 2) and (LReplaced = 2) and
      (ManualCount(LFile, 'CUSTOMERS') = 1) and (LFile.ExcludedRelations.Count = 1),
      'import all twice: the same subschemas, relations and exclusions');

    // Replace
    LFile.LoadFromJson(ImportAllDest);
    LSkipped.Clear;
    RpImportAllSchemas(LFile, ImportAllFile, True, LSkipped, LAdded, LReplaced);
    Check((SchemaNames(LFile) = 'sales,New') and (LAdded = 2) and (LReplaced = 0),
      'import all, replace: only the subschemas of the file (' + SchemaNames(LFile) + ')');
    Check((LFile.FindTable('ORDERS').Values['context'].Value = 'F orders') and
      (LFile.FindTable('CUSTOMERS').Values['context'].Value = ''),
      'import all, replace: the descriptions are those of the file');
    Check((ManualCount(LFile, 'ORDERS') = 0) and (ManualCount(LFile, 'CUSTOMERS') = 1),
      'import all, replace: only the relation by hand of the file');
    LFile.GetAllowedValues('ORDERS', 'STATUS', LValues, LLabels);
    Check(LValues.CommaText = 'B,C', 'import all, replace: the allowed values of the file');
    LTable := LFile.FindTable('ORDERS');
    Check(TJSONArray(LTable.Values['columns']).Count = 3, 'import all: the catalog does not change');

    // Has content; not a whole file
    LOther := TRpLocalSchemaFile.Create;
    try
      LOther.LoadFromJson('{"version":2,"alias":"T","tables":[{"name":"ORDERS","context":"",' +
        '"columns":[{"name":"ID","context":"","isPrimaryKey":true}],"foreignKeys":[]}],"schemas":[]}');
      Check(not RpLocalSchemaHasContent(LOther), 'import all: a fresh catalog has no content');
    finally
      LOther.Free;
    end;
    Check(RpIsLocalSchemaFileJson(ImportAllFile) and
      not RpIsLocalSchemaFileJson('{"name":"x","schemaTables":[]}') and
      not RpIsLocalSchemaFileJson('[1]') and not RpIsLocalSchemaFileJson('not json'),
      'import all: only a whole file of local schemas');

    // Export all, then imported into the same catalog without what is written
    LFile.LoadFromJson(ImportAllDest);
    LOther := TRpLocalSchemaFile.Create;
    try
      LOther.LoadFromJson(ImportAllDest);
      RpImportAllSchemas(LOther, ImportAllFile, True, LSkipped, LAdded, LReplaced);
      // LOther now has other things written; replacing with the export of LFile gives LFile back
      LSkipped.Clear;
      RpImportAllSchemas(LOther, LFile.ToJsonText, True, LSkipped, LAdded, LReplaced);
      Check((SchemaNames(LOther) = SchemaNames(LFile)) and (LSkipped.Count = 0) and
        (LOther.FindTable('ORDERS').Values['context'].Value = 'D orders') and
        (LOther.FindTable('CUSTOMERS').Values['context'].Value = 'D customers') and
        (ManualCount(LOther, 'ORDERS') = 1) and (ManualCount(LOther, 'CUSTOMERS') = 0),
        'import all: what Export all writes, imported replacing, gives the same subschemas and dictionary');
      RpImportAllUnreadTables(LOther, ImportAllFile, LList);
      Check(LList.Count = 0, 'import all: no table to read in a catalog read whole');
    finally
      LOther.Free;
    end;

    // A relation by hand of the file that the connection excludes stays
    // excluded: merging does not touch the exclusions of the connection
    LFile.LoadFromJson(ImportAllDest);
    LFile.ExcludedRelations.AddElement(TJSONObject.ParseJSONValue(
      '{"sourceTable":"ORDERS","sourceColumns":["X"],"targetTable":"PRODUCTS","targetColumns":["ID"]}'));
    RpImportAllSchemas(LFile,
      '{"version":2,"tables":[{"name":"ORDERS","context":"","columns":[{"name":"X"}],' +
      '"foreignKeys":[{"constraintName":"","targetTable":"PRODUCTS","sourceColumns":["x"],' +
      '"targetColumns":["id"],"relationshipContext":"F text"}]}],"schemas":[]}',
      False, LSkipped, LAdded, LReplaced);
    Check((LFile.ExcludedRelations.Count = 1) and (ManualCount(LFile, 'ORDERS') = 1) and
      (TJSONObject(TJSONArray(LFile.FindTable('ORDERS').Values['foreignKeys']).Items[0]).
      Values['relationshipContext'].Value = 'F text'),
      'import all: a relation by hand with the same ends gets the text, the exclusion stays');

    // A large catalog: only the tables whose columns the import uses are read
    LOther := TRpLocalSchemaFile.Create;
    try
      LOther.LoadFromJson('{"version":2,"tables":[' +
        '{"name":"ORDERS","columnsRead":false},{"name":"CUSTOMERS","columnsRead":false},' +
        '{"name":"PRODUCTS","columnsRead":false},{"name":"BIG","columnsRead":false}],"schemas":[]}');
      RpImportAllUnreadTables(LOther, '{"version":2,"tables":[' +
        '{"name":"ORDERS","columns":[{"name":"ID"}],"foreignKeys":[{"constraintName":"",' +
        '"targetTable":"PRODUCTS","sourceColumns":["ID"],"targetColumns":["ID"]}]},' +
        '{"name":"CUSTOMERS","columnsRead":false},{"name":"BIG","columnsRead":false}],' +
        '"schemas":[{"name":"S","tables":["CUSTOMERS"]}]}', LList);
      Check(LList.CommaText = 'ORDERS,PRODUCTS,CUSTOMERS',
        'import all: the tables read first are those the import uses (' + LList.CommaText + ')');
    finally
      LOther.Free;
    end;
  finally
    LList.Free;
    LLabels.Free;
    LValues.Free;
    LSkipped.Free;
    LFile.Free;
  end;
end;

var
  LFixture, LSaved: string;
begin
  Failures := 0;
  try
    if ParamCount >= 1 then
      LFixture := ParamStr(1)
    else
      LFixture := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..' + PathDelim + 'dbxschemas-v2.json');
    if ParamCount >= 2 then
      LSaved := ParamStr(2)
    else
      LSaved := ExtractFilePath(ParamStr(0)) + 'saved-dbxschemas-v2.json';
    TestRoundTrip(LFixture, LSaved);
    TestSubschemas(LFixture);
    TestRefresh(LFixture);
    TestManualDeclaredLater;
    TestScreens(LFixture);
    TestSuggestions(LFixture);
    TestAnalyzeRequest(LFixture);
    TestExportImport(LFixture, ExtractFilePath(LSaved));
    TestOnlySubschemas(LFixture);
    TestExcludedRelations(LFixture, ExtractFilePath(LSaved));
    TestLibraryTemplates(ExtractFilePath(LFixture) + 'library' + PathDelim);
    TestFilterAndLargeCatalog;
    TestReadWorker;
    TestImportAll;
  except
    on E: Exception do
    begin
      WriteLn('ERROR ', E.ClassName, ': ', E.Message);
      Inc(Failures);
    end;
  end;
  if Failures = 0 then
    WriteLn('All checks passed')
  else
    WriteLn(Failures, ' check(s) failed');
  ExitCode := Failures;
end.
