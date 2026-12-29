program report_cancel_test;

{ Stopping a report, and what it says of its progress (29-12-2026).

  1. The progress: the record of the main dataset is counted once per row, also
     where a group changes (the engine goes back one record there), the child
     subreports do not change it and it starts again with the next main subreport.
     The total of records is only said when the dataset was in memory already, and
     the total of pages only when they were all calculated before drawing began.
  2. Stopping while a query opens, while its rows are slow, while pages are
     calculated and while they are drawn: under two seconds, always with
     ERpOperationAborted, and the connection can be used again. A query that is cut
     may end without an error and with fewer rows: the report must stop as well.
  3. Without a listener nothing changes: the queries run in this thread.
  4. An asynchronous report shows its progress and can be stopped.
  5. Exporting the pages that a preview has: page X of Y, and stopping leaves no
     file behind.

  By default SQLite in memory, without tables (recursive queries). With a Firebird
  server: report_cancel_test <host/port:database> <fbclient.dll>, a database with
    ARTIC (ID, GRUPO, NOMBRE), with many rows, and LENTO (FILAS, VUELTAS), a slow
    selectable procedure that returns N, GRUPO and NOMBRE
  and the Windows user as its user (with Zeos, ISC_USER and ISC_PASSWORD of the
  environment).

  Delphi uses FireDAC. Free Pascal uses Zeos, and always needs the parameters: for
  SQLite, sqlite <sqlite3 library>. Exit code 0 when every check passes. }

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
{$IFDEF FPC}
{$IFDEF UNIX}
  cthreads, cwstring,
{$ENDIF}
  LazUTF8, SysUtils, Classes, DB, rpdataset,
{$ELSE}
  SysUtils, Classes, DB, DBClient, MidasLib,
  FireDAC.Phys.FB, FireDAC.Comp.Client, FireDAC.DApt, FireDAC.ConsoleUI.Wait,
  FireDAC.Phys.SQLite,
{$ENDIF}
  rpmdconsts, rptypes, rpalias, rpdatainfo, rpbasereport, rpreport, rpsubreport,
  rpsection, rplabelitem, rpmetafile, rppdfdriver, rphtmldriver, rpsvgdriver,
  rpcsvdriver, rptextdriver, rpcompobase;

type
{$IFDEF FPC}
  TMemoryData = rpdataset.TRpMemDataSet;
{$ELSE}
  TMemoryData = TClientDataSet;
{$ENDIF}
  // What a window does with the progress
  TListener = class
  public
    Log: TStringList;
    StopStage: TRpProgressStage;
    StopAfter: Integer;      // milliseconds in the stage; -1 never
    StopPage: Integer;       // when drawing it
    StopRecord: Integer;
    StageStart: Int64;
    LastStage: Integer;
    Asked: Int64;
    Calls: Integer;
    OtherThread: Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure Progress(Sender: TRpBaseReport; var docancel: Boolean);
    // The one of a metafile, as in the preview
    procedure DrawProgress(Sender: TObject; records, pagecount: Integer; var docancel: Boolean);
  end;

var
  Failures: Integer = 0;
  IniFile, Folder: string;
  Firebird: string = '';
  ClientLibrary: string = '';
  MainThread: TThreadID;

procedure Check(ACondition: Boolean; const AName: string; const AGot: string = '');
begin
  if ACondition then
    Writeln('[PASS] ', AName, ' ', AGot)
  else
  begin
    Writeln('[FAIL] ', AName, ' -> ', AGot);
    Inc(Failures);
  end;
end;

function Ticks: Int64;
begin
{$IFDEF FPC}
  Result := GetTickCount64;
{$ELSE}
  Result := TThread.GetTickCount;
{$ENDIF}
end;

function ThisThread: TThreadID;
begin
{$IFDEF FPC}
  Result := GetCurrentThreadId;
{$ELSE}
  Result := TThread.CurrentThread.ThreadID;
{$ENDIF}
end;

constructor TListener.Create;
begin
  inherited Create;
  Log := TStringList.Create;
  StopAfter := -1;
  StopPage := -1;
  StopRecord := -1;
  LastStage := -1;
end;

destructor TListener.Destroy;
begin
  Log.Free;
  inherited Destroy;
end;

procedure TListener.Progress(Sender: TRpBaseReport; var docancel: Boolean);
var
  line: string;
begin
  Inc(Calls);
  if ThisThread <> MainThread then
    OtherThread := True;
  if Integer(Sender.ProgressStage) <> LastStage then
  begin
    LastStage := Integer(Sender.ProgressStage);
    StageStart := Ticks;
  end;
  line := Format('%d|%s|%d|%d|%d|%d', [Integer(Sender.ProgressStage), Sender.ProgressDataset,
    Sender.ProgressRecord, Sender.ProgressRecordCount, Sender.ProgressPage, Sender.ProgressPageCount]);
  if (Log.Count = 0) or (Log[Log.Count - 1] <> line) then
    if Log.Count < 200000 then
      Log.Add(line);
  if Asked = 0 then
    if ((StopAfter >= 0) and (Sender.ProgressStage = StopStage) and
        (Integer(Ticks - StageStart) >= StopAfter)) or
       ((StopPage > 0) and (Sender.ProgressStage = rpProgressRendering) and
        (Sender.ProgressPage >= StopPage)) or
       ((StopRecord > 0) and (Sender.ProgressRecord >= StopRecord)) then
      Asked := Ticks;
  if Asked <> 0 then
    docancel := True;
end;

procedure TListener.DrawProgress(Sender: TObject; records, pagecount: Integer; var docancel: Boolean);
var
  meta: TRpMetafileReport;
begin
  Inc(Calls);
  meta := TRpMetafileReport(Sender);
  Log.Add(Format('%d|%d', [meta.DrawingPage, meta.DrawingPageCount]));
  if (StopPage > 0) and (meta.DrawingPage >= StopPage) then
  begin
    Asked := Ticks;
    docancel := True;
  end
  else
    // There is an event every tenth of a second: with this the next page brings
    // another one, however fast the pages are drawn
    if StopPage > 1 then
      Sleep(120);
end;

function Part(const ALine: string; AIndex: Integer): string;
var
  list: TStringList;
begin
  list := TStringList.Create;
  try
    list.StrictDelimiter := True;
    list.Delimiter := '|';
    list.DelimitedText := ALine;
    Result := list[AIndex];
  finally
    list.Free;
  end;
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

function Rows(ACount: Integer): string;
begin
  if Firebird <> '' then
    Result := 'SELECT ID, GRUPO FROM ARTIC WHERE ID<=' + IntToStr(ACount) + ' ORDER BY ID'
  else
    Result := 'WITH RECURSIVE C(X) AS (SELECT 1 UNION ALL SELECT X+1 FROM C WHERE X<' +
      IntToStr(ACount) + ') SELECT X AS ID, X/5 AS GRUPO FROM C';
end;

// It takes minutes to give its only row
function SlowOpen: string;
begin
  if Firebird <> '' then
    Result := 'SELECT COUNT(*) AS ID, 0 AS GRUPO FROM ARTIC A, ARTIC B'
  else
    Result := 'WITH RECURSIVE C(X) AS (SELECT 1 UNION ALL SELECT X+1 FROM C WHERE X<4000000000) ' +
      'SELECT COUNT(*) AS ID, 0 AS GRUPO FROM C';
end;

// The first rows at once, and then each one takes a while
function SlowRows: string;
begin
  if Firebird <> '' then
    Result := 'SELECT ID, GRUPO FROM ARTIC WHERE ID<=60 UNION ALL ' +
      'SELECT N+60, 12+GRUPO FROM LENTO(20000,100000)'
  else
    Result := 'WITH RECURSIVE C(X) AS (SELECT 1 UNION ALL SELECT X+1 FROM C WHERE X<400) ' +
      'SELECT X AS ID, X/5 AS GRUPO, CASE WHEN X<=60 THEN 0 ELSE (WITH RECURSIVE D(Y) AS ' +
      '(SELECT C.X UNION ALL SELECT Y+1 FROM D WHERE Y<C.X+3000000) SELECT COUNT(*) FROM D) END AS N FROM C';
end;

function NewReport: TRpReport;
begin
  Result := TRpReport.Create(nil);
{$IFDEF FPC}
  Result.DatabaseInfo.Add('MAIN').Driver := rpdatazeos;
{$ELSE}
  Result.DatabaseInfo.Add('MAIN').Driver := rpfiredac;
{$ENDIF}
end;

function AddData(AReport: TRpReport; const AAlias, ASql: string; const AMaster: string = ''): TRpDataInfoItem;
begin
  Result := AReport.DataInfo.Add(AAlias);
  Result.DatabaseAlias := 'MAIN';
  Result.SQL := ASql;
  Result.DataSource := AMaster;
end;

// A main subreport of a dataset with a group on GRUPO
function AddMain(AReport: TRpReport; const AAlias: string; AGroup: Boolean = True): TRpSubReport;
begin
  Result := AReport.AddSubReport;
  Result.CreateNew;
  Result.Alias := AAlias;
  if AGroup then
  begin
    Result.AddGroup('G' + AAlias);
    Result.Sections[Result.FirstDetail - 1].Section.ChangeExpression := AAlias + '.GRUPO';
    AddExpression(AReport, Result.Sections[Result.LastDetail + 1].Section, '''Group ''+STR(' + AAlias + '.GRUPO)');
  end;
  AddExpression(AReport, Result.Sections[Result.FirstDetail].Section, AAlias + '.ID');
end;

function PrintIt(AReport: TRpReport; const APdf: string): string;
begin
  Result := '';
  try
    PrintReportPDF(AReport, 'test', False, True, 1, 99999, 1, Folder + APdf, False, False, False);
  except
    on E: Exception do
      Result := E.ClassName + ': ' + E.Message;
  end;
end;

// The records said of a dataset: each one once, in order, up to ALast
procedure CheckRecords(ALog: TStringList; const AAlias: string; ALast: Integer; const AName: string);
var
  i, rec, last: Integer;
  bad: string;
begin
  last := 0;
  bad := '';
  for i := 0 to ALog.Count - 1 do
    if (Part(ALog[i], 0) = '2') and (Part(ALog[i], 1) = AAlias) then
    begin
      rec := StrToInt(Part(ALog[i], 2));
      if (rec <> last) and (rec <> last + 1) and (bad = '') then
        bad := IntToStr(last) + ' and then ' + IntToStr(rec);
      last := rec;
    end;
  Check((bad = '') and (last = ALast), AName, 'last ' + IntToStr(last) + ' ' + bad);
end;

procedure TestRecords;
var
  rep: TRpReport;
  listener: TListener;
  main, child: TRpSubReport;
  section: TRpSection;
  i, datasets: Integer;
  error, previous, totals: string;
  memory: TMemoryData;
begin
  // Groups, one pass: nothing is known beforehand
  rep := NewReport;
  listener := TListener.Create;
  try
    AddData(rep, 'ITEMS', Rows(1000));
    AddMain(rep, 'ITEMS');
    rep.MilisProgres := -1;
    rep.OnProgress := listener.Progress;
    error := PrintIt(rep, 'groups.pdf');
    Check(error = '', 'Report with groups', error);
    CheckRecords(listener.Log, 'ITEMS', 1000, 'The record with groups goes one by one');
    totals := '';
    for i := 0 to listener.Log.Count - 1 do
      if (Part(listener.Log[i], 3) <> '-1') or (Part(listener.Log[i], 5) <> '-1') then
        totals := listener.Log[i];
    Check(totals = '', 'No totals while it is calculated', totals);
    Check(listener.Log.IndexOf('0|ITEMS|-1|-1|0|-1') >= 0, 'It says what it opens');
    Check(Part(listener.Log[listener.Log.Count - 1], 0) = '4', 'It says that it finishes', listener.Log[listener.Log.Count - 1]);
    Check(not listener.OtherThread, 'The event is always called in the thread of the report');
  finally
    listener.Free;
    rep.Free;
  end;

  // Every page calculated before drawing
  rep := NewReport;
  listener := TListener.Create;
  try
    AddData(rep, 'ITEMS', Rows(1000));
    AddMain(rep, 'ITEMS');
    rep.TwoPass := True;
    rep.MilisProgres := -1;
    rep.OnProgress := listener.Progress;
    error := PrintIt(rep, 'twopass.pdf');
    Check(error = '', 'Report calculated before drawing', error);
    previous := '';
    for i := 0 to listener.Log.Count - 1 do
      if Part(listener.Log[i], 0) = '3' then
        previous := listener.Log[i];
    Check((previous <> '') and (Part(previous, 4) = Part(previous, 5)) and
      (Part(previous, 5) = IntToStr(rep.Metafile.CurrentPageCount)), 'Drawing page X of Y', previous);
  finally
    listener.Free;
    rep.Free;
  end;

  // Master and detail
  rep := NewReport;
  listener := TListener.Create;
  try
    AddData(rep, 'ITEMS', Rows(300));
    if Firebird <> '' then
      AddData(rep, 'LINES', 'SELECT LINEA AS LINE FROM LINEAS WHERE ARTIC=:ID ORDER BY LINEA', 'ITEMS')
    else
      AddData(rep, 'LINES', 'SELECT :ID*10+1 AS LINE UNION ALL SELECT :ID*10+2', 'ITEMS');
    main := AddMain(rep, 'ITEMS');
    section := main.Sections[main.FirstDetail].Section;
    child := rep.AddSubReport;
    child.CreateNew;
    child.Alias := 'LINES';
    child.ParentSubReport := main;
    child.ParentSection := section;
    section.ChildSubReport := child;
    AddExpression(rep, child.Sections[child.FirstDetail].Section, 'LINES.LINE');
    rep.MilisProgres := -1;
    rep.OnProgress := listener.Progress;
    error := PrintIt(rep, 'detail.pdf');
    Check(error = '', 'Master and detail', error);
    CheckRecords(listener.Log, 'ITEMS', 300, 'The detail does not change the record');
    datasets := 0;
    for i := 0 to listener.Log.Count - 1 do
      if (Part(listener.Log[i], 0) = '2') and (Part(listener.Log[i], 1) <> 'ITEMS') then
        Inc(datasets);
    Check(datasets = 0, 'Only the main dataset is said', IntToStr(datasets));
    rep.OnProgress := nil;
    PrintIt(rep, 'detail2.pdf');
  finally
    listener.Free;
    rep.Free;
  end;

  // Two main subreports, the second one with a dataset in memory
  rep := NewReport;
  listener := TListener.Create;
  memory := TMemoryData.Create(nil);
  try
    memory.FieldDefs.Add('ID', ftInteger);
    memory.FieldDefs.Add('GRUPO', ftInteger);
    memory.CreateDataSet;
    for i := 1 to 40 do
      memory.AppendRecord([i, i div 5]);
    memory.First;
    AddData(rep, 'ITEMS', Rows(100));
    AddData(rep, 'MEMORY', 'none');
    AddMain(rep, 'ITEMS');
    AddMain(rep, 'MEMORY');
    rep.AliasList := TRpAlias.Create(nil);
    with rep.AliasList.List.Add do
    begin
      Alias := 'MEMORY';
      Dataset := memory;
    end;
    rep.MilisProgres := -1;
    rep.OnProgress := listener.Progress;
    error := PrintIt(rep, 'two.pdf');
    Check(error = '', 'Two main subreports', error);
    CheckRecords(listener.Log, 'ITEMS', 100, 'First main subreport');
    CheckRecords(listener.Log, 'MEMORY', 40, 'The second one starts again');
    totals := '';
    for i := 0 to listener.Log.Count - 1 do
      if (Part(listener.Log[i], 0) = '2') and (Part(listener.Log[i], 1) = 'MEMORY') then
        totals := Part(listener.Log[i], 3);
    Check(totals = '40', 'The total of a dataset in memory', totals);
    rep.AliasList.Free;
    rep.AliasList := nil;
  finally
    listener.Free;
    rep.Free;
    memory.Free;
  end;
end;

// Runs the report until the listener stops it
procedure TestStop(const AName: string; const ASql: string; AStage: TRpProgressStage;
  AAfter, APage, ARecord: Integer; ATwoPass: Boolean);
var
  rep: TRpReport;
  listener: TListener;
  error: string;
  took: Integer;
begin
  rep := NewReport;
  listener := TListener.Create;
  try
    AddData(rep, 'ITEMS', ASql);
    AddMain(rep, 'ITEMS');
    rep.TwoPass := ATwoPass;
    rep.OnProgress := listener.Progress;
    if (APage > 0) or (ARecord > 0) then
      rep.MilisProgres := -1
    else
      rep.MilisProgres := 100;
    listener.StopStage := AStage;
    listener.StopAfter := AAfter;
    listener.StopPage := APage;
    listener.StopRecord := ARecord;
    SysUtils.DeleteFile(Folder + 'stop.pdf');
    error := PrintIt(rep, 'stop.pdf');
    took := Integer(Ticks - listener.Asked);
    Check((error = 'ERpOperationAborted: ' + SRpOperationAborted) and (listener.Asked <> 0) and (took < 2000),
      'Stop ' + AName, error + ', ' + IntToStr(took) + ' ms, ' + IntToStr(listener.Calls) + ' calls');
    Check(not FileExists(Folder + 'stop.pdf'), '   no file is left');
    // The same report and its connection, again
    rep.DataInfo.Items[0].SQL := Rows(20);
    rep.OnProgress := nil;
    error := PrintIt(rep, 'again.pdf');
    Check(error = '', '   and it can be printed again', error);
  finally
    listener.Free;
    rep.Free;
  end;
end;

// What the preview does: a page, and then the last one
procedure TestPreview(AAsync: Boolean);
var
  rep: TRpReport;
  listener: TListener;
  driver: TRpPDFDriver;
  error, name: string;
  took, pages: Integer;
begin
  if AAsync then
    name := 'Asynchronous: '
  else
    name := 'Preview: ';
  rep := NewReport;
  listener := TListener.Create;
  driver := TRpPDFDriver.Create;
  try
    AddData(rep, 'ITEMS', SlowRows);
    AddMain(rep, 'ITEMS');
    rep.OnProgress := listener.Progress;
    rep.MilisProgres := 100;
    rep.AsyncExecution := AAsync;
    rep.BeginPrint(driver);
    rep.Metafile.RequestPage(0);
    Check(rep.Metafile.CurrentPageCount >= 1, name + 'the first page', IntToStr(rep.Metafile.CurrentPageCount));
    listener.StopStage := rpProgressProcessing;
    listener.StopAfter := 3000;
    listener.LastStage := -1;
    error := '';
    try
      rep.Metafile.RequestPage(MAX_PAGECOUNT);
    except
      on E: Exception do
        error := E.ClassName;
    end;
    took := Integer(Ticks - listener.Asked);
    pages := rep.Metafile.CurrentPageCount;
    Check((error = 'ERpOperationAborted') and (took < 2000), name + 'stop going to the last page',
      error + ', ' + IntToStr(took) + ' ms');
    Check((pages >= 1) and rep.LastPage and rep.Stopped, name + 'the pages calculated stay', IntToStr(pages));
    error := '';
    try
      rep.Metafile.RequestPage(pages + 5);
    except
      on E: Exception do
        error := E.Message;
    end;
    Check((error = '') and (rep.Metafile.CurrentPageCount = pages), name + 'there are no more', error);
    Check(not listener.OtherThread, name + 'the event only in the thread that asks for the pages');
    rep.EndPrint;
  finally
    driver.Free;
    listener.Free;
    rep.Free;
  end;
end;

procedure TestDirect;
var
  rep: TRpReport;
  driver: TRpPDFDriver;
  listener: TListener;
  rowsread: Integer;
  start: Int64;
  times: array[0..1] of Int64;
  i: Integer;
begin
  rep := NewReport;
  driver := TRpPDFDriver.Create;
  listener := TListener.Create;
  try
    AddData(rep, 'ITEMS', Rows(100));
    AddMain(rep, 'ITEMS');
    rep.BeginPrint(driver);
    Check(not Assigned(rep.DataInfo.OnDataWait), 'Without a listener the queries run in this thread');
    rep.EndPrint;
    rep.OnProgress := listener.Progress;
    rep.BeginPrint(driver);
    Check(Assigned(rep.DataInfo.OnDataWait), 'With a listener they run in the helper one');
    rep.EndPrint;
    // What it costs to read the rows
    rep.DataInfo.Items[0].SQL := Rows(200000);
    for i := 0 to 1 do
    begin
      rowsread := 0;
      rep.OnProgress := nil;
      if i = 1 then
        rep.OnProgress := listener.Progress;
      rep.BeginPrint(driver);
      start := Ticks;
      while not rep.DataInfo.Items[0].Dataset.Eof do
      begin
        rep.DataInfo.Items[0].NextRecord;
        Inc(rowsread);
      end;
      times[i] := Ticks - start;
      rep.EndPrint;
    end;
    Check(rowsread = 200000, 'Reading 200000 rows, direct and with a listener',
      IntToStr(times[0]) + ' ms, ' + IntToStr(times[1]) + ' ms');
  finally
    listener.Free;
    driver.Free;
    rep.Free;
  end;
end;

procedure Export(AMeta: TRpMetafileReport; AKind: Integer; const AFile: string);
begin
  case AKind of
    0: SaveMetafileToPDF(AMeta, AFile, False, False);
    1: ExportMetafileToHtml(AMeta, 'test', AFile, True, True, 1, 9999);
    2: ExportMetafileToHtmlSingle(AMeta, 'test', AFile);
    3: ExportMetafileToSVG(AMeta, 'test', AFile, True, True, 1, 9999);
    4: ExportMetafileToCSV(AMeta, AFile, True, True, 1, 9999, ',');
    5: ExportMetafileToTextPro(AMeta, AFile, True, True, 1, 9999);
    6: SaveMetafileToTextFile(AMeta, AFile);
    7: AMeta.SaveToFile(AFile);
  end;
end;

procedure TestExports;
const
  KindNames: array[0..7] of string = ('pdf', 'html', 'single.html', 'svg', 'csv', 'pro.txt', 'txt', 'rpmf');
var
  rep: TRpReport;
  listener: TListener;
  driver: TRpPDFDriver;
  kind, left: Integer;
  error, last: string;
  search: TSearchRec;
begin
  rep := NewReport;
  listener := TListener.Create;
  driver := TRpPDFDriver.Create;
  try
    // One pass, and seen whole in the preview
    AddData(rep, 'ITEMS', Rows(60000));
    AddMain(rep, 'ITEMS', False);
    rep.BeginPrint(driver);
    rep.Metafile.RequestPage(MAX_PAGECOUNT);
    rep.Metafile.OnWorkProgress := listener.DrawProgress;
    for kind := 0 to 7 do
    begin
      ForceDirectories(Folder + 'out');
      listener.Log.Clear;
      // In the second event, with a page already written; these ones only have one
      listener.StopPage := 2;
      if kind in [2, 5, 7] then
        listener.StopPage := 1;
      error := '';
      try
        Export(rep.Metafile, kind, Folder + 'out' + PathDelim + 'a.' + KindNames[kind]);
      except
        on E: Exception do
          error := E.ClassName;
      end;
      last := '';
      if listener.Log.Count > 0 then
        last := listener.Log[listener.Log.Count - 1];
      left := 0;
      if FindFirst(Folder + 'out' + PathDelim + '*.*', faAnyFile, search) = 0 then
      begin
        repeat
          if (search.Attr and faDirectory) = 0 then
          begin
            Inc(left);
            SysUtils.DeleteFile(Folder + 'out' + PathDelim + search.Name);
          end;
        until FindNext(search) <> 0;
        SysUtils.FindClose(search);
      end;
      Check((error = 'ERpOperationAborted') and (left = 0) and
        (Part(last, 1) = IntToStr(rep.Metafile.CurrentPageCount)), 'Stop exporting to ' + KindNames[kind],
        error + ', page ' + last + ', files left ' + IntToStr(left));
    end;
    rep.Metafile.OnWorkProgress := nil;
    rep.EndPrint;
  finally
    driver.Free;
    listener.Free;
    rep.Free;
  end;
end;

// The queries that still run in the server
procedure CheckServer;
{$IFDEF FPC}
begin
  Writeln('       (the queries of the server are not looked at)');
end;
{$ELSE}
var
  conn: TFDConnection;
  running: Integer;
begin
  if Firebird = '' then
    Exit;
  Sleep(300);
  conn := TFDConnection.Create(nil);
  try
    conn.Params.LoadFromFile(ChangeFileExt(IniFile, '.params'));
    conn.LoginPrompt := False;
    conn.Connected := True;
    running := conn.ExecSQLScalar('SELECT COUNT(*) FROM MON$STATEMENTS WHERE MON$STATE=1 AND ' +
      'MON$ATTACHMENT_ID<>CURRENT_CONNECTION');
    Check(running = 0, 'No query is left running in the server', IntToStr(running));
  finally
    conn.Free;
  end;
end;
{$ENDIF}

procedure WriteConnection;
var
  lines, params: TStringList;
  server, port, database: string;
begin
  server := Copy(Firebird, 1, Pos('/', Firebird) - 1);
  database := Copy(Firebird, Pos('/', Firebird) + 1, Length(Firebird));
  port := Copy(database, 1, Pos(':', database) - 1);
  database := Copy(database, Pos(':', database) + 1, Length(database));
  lines := TStringList.Create;
  params := TStringList.Create;
  try
    lines.Add('[MAIN]');
{$IFDEF FPC}
    params.Add('DriverName=ZeosLib');
    params.Add('LibraryLocation=' + ClientLibrary);
    if Firebird <> '' then
    begin
      params.Add('Database Protocol=firebird');
      params.Add('HostName=' + server);
      params.Add('Port=' + port);
      params.Add('Database=' + database);
      params.Add('User_Name=' + GetEnvironmentVariable('ISC_USER'));
      params.Add('Password=' + GetEnvironmentVariable('ISC_PASSWORD'));
      params.Add('Property2=controls_cp=CP_UTF8');
    end
    else
    begin
      params.Add('Database Protocol=sqlite');
      params.Add('Database=:memory:');
    end;
{$ELSE}
    lines.Add('DriverName=FireDac');
    if Firebird <> '' then
    begin
      params.Add('DriverID=FB');
      params.Add('Server=' + server);
      params.Add('Port=' + port);
      params.Add('Database=' + database);
      params.Add('OSAuthent=Yes');
      params.SaveToFile(ChangeFileExt(IniFile, '.params'));
    end
    else
    begin
      params.Add('DriverID=SQLite');
      params.Add('Database=:memory:');
    end;
{$ENDIF}
    lines.AddStrings(params);
    lines.SaveToFile(IniFile);
  finally
    params.Free;
    lines.Free;
  end;
end;

begin
  MainThread := ThisThread;
  Folder := ExtractFilePath(ParamStr(0));
  IniFile := Folder + 'report_cancel_test.ini';
  if ParamCount >= 2 then
  begin
    if not SameText(ParamStr(1), 'sqlite') then
      Firebird := ParamStr(1);
    ClientLibrary := ParamStr(2);
{$IFNDEF FPC}
    with TFDPhysFBDriverLink.Create(nil) do
      VendorLib := ClientLibrary;
{$ENDIF}
  end;
  try
    WriteConnection;
    DBXConnectionsFileOverride := IniFile;
    TestRecords;
    TestDirect;
    TestStop('while the query opens', SlowOpen, rpProgressOpening, 700, -1, -1, False);
    TestStop('while its rows are slow', SlowRows, rpProgressProcessing, 1500, -1, -1, False);
    TestStop('while it is calculated', Rows(100000), rpProgressProcessing, -1, -1, 5000, False);
    TestStop('while it is drawn', Rows(2000), rpProgressRendering, -1, 5, -1, True);
    TestPreview(False);
    TestPreview(True);
    TestExports;
    CheckServer;
  except
    on E: Exception do
      Check(False, 'Unexpected', E.ClassName + ': ' + E.Message);
  end;
  Writeln;
  if Failures = 0 then
    Writeln('ALL PASSED')
  else
    Writeln(Failures, ' FAILED');
  if Failures > 0 then
    Halt(1);
end.
