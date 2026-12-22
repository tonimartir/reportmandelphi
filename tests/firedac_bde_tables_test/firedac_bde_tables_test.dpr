program firedac_bde_tables_test;

{ The tables of the BDE (BDEType rpdtable) with the FireDAC driver (22-12-2026).
  The BDE driver applied the first and last values of the range of a table
  (BDEFirstRange, BDELastRange) and the master fields of a detail table
  (BDEMasterFields); the FireDAC driver ignored them, so a report converted from
  the BDE to FireDAC printed every row. And FDUseConnectionTransaction: with an
  FDConnection of the application the report reads in the default transaction
  of that connection, as the BDE driver did with the opened TDatabase, so it sees
  what the application has not committed yet. Also a dataset that is not opened on
  start: the child subreport that opens it did not know its fields.

  Uses an in-memory SQLite database (no server). Exit code 0 when every check
  passes. }

{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, Variants, DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Def, FireDAC.Stan.Async,
  FireDAC.Phys, FireDAC.Phys.SQLite, FireDAC.DApt, FireDAC.Comp.Client,
  FireDAC.ConsoleUI.Wait,
  rptypes, rpdatainfo, rpreport, rpsubreport, rpsection, rplabelitem, rpmetafile,
  rppdfdriver, rpcompobase;

var
  Failures: Integer = 0;

procedure Check(ACondition: Boolean; const AName, AGot: string);
begin
  if ACondition then
    Writeln('[PASS] ', AName)
  else
  begin
    Writeln('[FAIL] ', AName, ' -> ', AGot);
    Inc(Failures);
  end;
end;

// The values of a field of every row of a dataset, separated with commas
function Values(ADataset: TDataSet; const AField: string): string;
begin
  Result := '';
  ADataset.First;
  while not ADataset.Eof do
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + ADataset.FieldByName(AField).AsString;
    ADataset.Next;
  end;
  ADataset.First;
end;

var
  conn: TFDConnection;
  report: TRpReport;
  dbinfo: TRpDatabaseInfoItem;
  clients, invoices: TRpDataInfoItem;
  table: TDataSet;
  i: Integer;
  got: string;

// A report with the table CLIENT and the range of IDs from AFirst to ALast
procedure OpenClients(const AFirst, ALast: string);
begin
  clients.Disconnect;
  clients.BDEFirstRange := AFirst;
  clients.BDELastRange := ALast;
  clients.Connect(report.DatabaseInfo, report.Params);
end;

procedure AddExpression(AReport: TRpReport; ASection: TRpSection; const AExpression: string);
var
  item: TRpExpression;
begin
  item := TRpExpression.Create(AReport);
  GenerateNewName(item);
  item.Expression := AExpression;
  item.Width := 3000;
  item.Height := 250;
  ASection.Height := 300;
  ASection.ReportComponents.Add.Component := item;
end;

// The texts of a report of the clients 3 to 5 with their invoices in a child
// subreport, whose dataset (a table with a range of the client, or a query) is
// not opened on start
function ReportTexts(ATable: Boolean): string;
var
  rep: TRpReport;
  main, child: TRpSubReport;
  section: TRpSection;
  data: TRpDataInfoItem;
  page: TRpMetafilePage;
  p, o: Integer;
begin
  Result := '';
  rep := TRpReport.Create(nil);
  try
    rep.AddSubReport.CreateNew;
    rep.DatabaseInfo.Add('MAIN').Driver := rpfiredac;
    rep.DatabaseInfo.Items[0].FDConnection := conn;
    data := rep.DataInfo.Add('CLIENTS');
    data.DatabaseAlias := 'MAIN';
    data.SQL := 'select * from CLIENT where ID between 3 and 5 order by ID';
    data := rep.DataInfo.Add('INVOICES');
    data.DatabaseAlias := 'MAIN';
    data.OpenOnStart := False;
    if ATable then
    begin
      data.BDEType := rpdtable;
      data.BDETable := 'INVOICE';
      data.BDEIndexFields := 'CLIENT;ID';
      data.BDEFirstRange := 'CLIENTS.ID' + #13#10 + '0';
      data.BDELastRange := 'CLIENTS.ID' + #13#10 + '99';
    end
    else
      data.SQL := 'select * from INVOICE where CLIENT=3 order by ID';
    main := rep.SubReports[0].SubReport;
    main.Alias := 'CLIENTS';
    section := main.Sections[main.FirstDetail].Section;
    AddExpression(rep, section, '''C''+STR(CLIENTS.ID)');
    child := rep.AddSubReport;
    child.CreateNew;
    child.Alias := 'INVOICES';
    child.ParentSubReport := main;
    child.ParentSection := section;
    section.ChildSubReport := child;
    AddExpression(rep, child.Sections[child.FirstDetail].Section, 'STR(INVOICES.ID)');
    PrintReportPDF(rep, 'test', False, True, 1, 9999, 1, ExtractFilePath(ParamStr(0)) + 'test.pdf', False, False, False);
    for p := 0 to rep.Metafile.CurrentPageCount - 1 do
    begin
      page := rep.Metafile.Pages[p];
      for o := 0 to page.ObjectCount - 1 do
        if page.Objects[o].Metatype = rpMetaText then
          Result := Trim(Result + ' ' + page.GetText(page.Objects[o]));
    end;
  finally
    rep.Free;
  end;
end;

// The invoices of a range of the index CLIENT;ID
function InvoicesRange(const AFirst, ALast: string): string;
var
  data: TRpDataInfoItem;
begin
  data := report.DataInfo.ItemByName('RANGES');
  data.Disconnect;
  data.BDEFirstRange := AFirst;
  data.BDELastRange := ALast;
  data.Connect(report.DatabaseInfo, report.Params);
  Result := Values(data.Dataset, 'ID');
end;

begin
  conn := TFDConnection.Create(nil);
  report := TRpReport.Create(nil);
  try
    try
      conn.Params.Add('DriverID=SQLite');
      conn.Params.Add('Database=:memory:');
      conn.LoginPrompt := False;
      conn.Connected := True;
      conn.ExecSQL('create table CLIENT (ID integer primary key, NAME varchar(20))');
      conn.ExecSQL('create table INVOICE (ID integer primary key, CLIENT integer, TOTAL double)');
      for i := 1 to 10 do
        conn.ExecSQL('insert into CLIENT (ID, NAME) values (' + IntToStr(i) + ', ''Client ' + IntToStr(i) + ''')');
      conn.ExecSQL('insert into INVOICE (ID, CLIENT, TOTAL) values (1, 3, 10)');
      conn.ExecSQL('insert into INVOICE (ID, CLIENT, TOTAL) values (2, 3, 20)');
      conn.ExecSQL('insert into INVOICE (ID, CLIENT, TOTAL) values (3, 4, 30)');
      conn.ExecSQL('insert into INVOICE (ID, CLIENT, TOTAL) values (4, 9, 40)');

      dbinfo := report.DatabaseInfo.Add('MAIN');
      dbinfo.Driver := rpfiredac;
      dbinfo.FDConnection := conn;
      dbinfo.FDUseConnectionTransaction := True;
      clients := report.DataInfo.Add('CLIENTS');
      clients.DatabaseAlias := 'MAIN';
      clients.BDEType := rpdtable;
      clients.BDETable := 'CLIENT';
      clients.BDEIndexFields := 'ID';
      report.InitEvaluator;

      OpenClients('3', '6');
      got := Values(clients.Dataset, 'ID');
      Check(got = '3,4,5,6', 'Range with first and last values', got);
      table := clients.Dataset;

      OpenClients('8', '');
      got := Values(clients.Dataset, 'ID');
      Check(got = '8,9,10', 'Range with first value only (open at the end)', got);

      OpenClients('', '2');
      got := Values(clients.Dataset, 'ID');
      Check(got = '1,2', 'Range with last value only (open at the start)', got);

      OpenClients('1+2', '2*2');
      got := Values(clients.Dataset, 'ID');
      Check(got = '3,4', 'The values of the range are expressions', got);

      OpenClients('', '');
      got := Values(clients.Dataset, 'ID');
      Check(got = '1,2,3,4,5,6,7,8,9,10', 'No range: every row', got);

      // The aliases of the evaluator and the details keep a reference to it
      Check(clients.Dataset = table, 'The table is the same object after opening it again', 'another object');

      // Detail table: the invoices of the client, by the index field CLIENT
      OpenClients('3', '4');
      invoices := report.DataInfo.Add('INVOICES');
      invoices.DatabaseAlias := 'MAIN';
      invoices.BDEType := rpdtable;
      invoices.BDETable := 'INVOICE';
      invoices.BDEIndexFields := 'CLIENT';
      invoices.BDEMasterFields := 'ID';
      invoices.DataSource := 'CLIENTS';
      invoices.Connect(report.DatabaseInfo, report.Params);
      got := Values(invoices.Dataset, 'ID');
      Check(got = '1,2', 'Detail table of the first client (3)', got);
      clients.Dataset.Next;
      got := Values(invoices.Dataset, 'ID');
      Check(got = '3', 'Detail table follows the master (client 4)', got);
      invoices.Disconnect;

      // An index of two fields and values for the first one: the results are
      // those of the BDE with a Paradox table
      with report.DataInfo.Add('RANGES') do
      begin
        DatabaseAlias := 'MAIN';
        BDEType := rpdtable;
        BDETable := 'INVOICE';
        BDEIndexFields := 'CLIENT;ID';
      end;
      got := InvoicesRange('3' + #13#10 + '2', '4' + #13#10 + '3');
      Check(got = '2,3', 'Index of two fields: values for both', got);
      got := InvoicesRange('3', '4');
      Check(got = '1,2', 'Index of two fields: the last value of the first one is left out', got);
      got := InvoicesRange('', '4');
      Check(got = '1,2', 'Index of two fields: only last value', got);
      got := InvoicesRange('4', '');
      Check(got = '3,4', 'Index of two fields: only first value', got);
      got := InvoicesRange('3', '4' + #13#10 + '3');
      Check(got = '1,2,3', 'Index of two fields: one first value and two last values', got);

      got := ReportTexts(True);
      Check(got = 'C3 1 2 C4 3 C5', 'Subreport that opens a table with the range of the client', got);
      got := ReportTexts(False);
      Check(got = 'C3 1 2 C4 1 2 C5 1 2', 'Subreport that opens a query', got);

      // What the application has not committed yet
      conn.StartTransaction;
      try
        conn.ExecSQL('insert into CLIENT (ID, NAME) values (11, ''Not committed'')');
        OpenClients('11', '11');
        got := Values(clients.Dataset, 'NAME');
        Check(got = 'Not committed', 'FDUseConnectionTransaction: the report sees the rows not committed', got);
        clients.Disconnect;
      finally
        conn.Rollback;
      end;
      Check(conn.Connected, 'The connection of the application stays connected', '');
    except
      on E: Exception do
      begin
        Writeln('[FAIL] ', E.ClassName, ': ', E.Message);
        Inc(Failures);
      end;
    end;
  finally
    report.Free;
    conn.Free;
  end;
  if Failures = 0 then
    Writeln('All checks passed.')
  else
    Writeln(Failures, ' check(s) failed.');
  ExitCode := Failures;
end.
