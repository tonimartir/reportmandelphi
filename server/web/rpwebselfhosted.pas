unit rpwebselfhosted;

{$I rpconf.inc}

interface

procedure RunSelfHosted;

implementation

uses
  SysUtils, Classes, IniFiles, WebReq, IdHTTPWebBrokerBridge, IdSocketHandle,
  IdContext, IdCustomHTTPServer,
  rpmdshfolder, rpdatainfo, rpwebmodule, rpwebpages, rpwebserverconfigadmin,
  rpwebdbxadmin;

type
  // Knows the connection of the request that each thread answers
  TRpWebBridge = class(TIdHTTPWebBrokerBridge)
  protected
    procedure DoCommandGet(AThread: TIdContext; ARequestInfo: TIdHTTPRequestInfo;
      AResponseInfo: TIdHTTPResponseInfo); override;
  end;

threadvar
  RequestContext: TIdContext;

procedure TRpWebBridge.DoCommandGet(AThread: TIdContext;
  ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
begin
  RequestContext := AThread;
  try
    inherited DoCommandGet(AThread, ARequestInfo, AResponseInfo);
  finally
    RequestContext := nil;
  end;
end;

// The browser of the request closed the connection (rpwebpages asks it while a
// report runs)
function RequestClientGone: Boolean;
begin
  Result := False;
  if RequestContext = nil then
    Exit;
  try
    Result := not RequestContext.Connection.Connected;
  except
    Result := True;
  end;
end;

function TryGetCmdLineValue(const ASwitchName: string; out AValue: string): Boolean;
var
  I: Integer;
  LParam: string;
  LPrefix: string;
begin
  Result := False;
  AValue := '';
  LPrefix := '-' + LowerCase(ASwitchName) + '=';
  for I := 1 to ParamCount do
  begin
    LParam := ParamStr(I);
    if Pos(LPrefix, LowerCase(LParam)) = 1 then
    begin
      AValue := Copy(LParam, Length(LPrefix) + 1, Length(LParam));
      Result := True;
      Exit;
    end;
    if SameText(LParam, '-' + ASwitchName) or SameText(LParam, '/' + ASwitchName) then
    begin
      if I < ParamCount then
      begin
        AValue := ParamStr(I + 1);
        Result := True;
      end;
      Exit;
    end;
  end;
end;

function ResolveSelfHostedConfigFileName: string;
begin
  Result := ResolveReportmanServerConfigFileName;
end;

function ResolveSelfHostedPort: Integer;
var
  LFileName: string;
  LIni: TMemIniFile;
  LPortText: string;
begin
  Result := 3080;
  if TryGetCmdLineValue('port', LPortText) then
  begin
    Result := StrToIntDef(Trim(LPortText), Result);
    Exit;
  end;

  LFileName := ResolveSelfHostedConfigFileName;
  ForceDirectories(ExtractFilePath(LFileName));
  LIni := TMemIniFile.Create(LFileName);
  try
    Result := LIni.ReadInteger('CONFIG', 'TCPPORT', Result);
  finally
    LIni.Free;
  end;
end;

function ResolveSelfHostedBindAddress: string;
var
  LValue: string;
begin
  Result := '';
  if TryGetCmdLineValue('bind', LValue) then
    Result := Trim(LValue);
end;

procedure WriteSelfHostedBanner(const APort: Integer; const ABindAddress: string);
var
  LConfigFileName: string;
{$IFDEF LINUX}
  LCommonFileName: string;
{$ENDIF}
begin
  WriteLn('Reportman selfhosted mode enabled');
  WriteLn('Parameters: -selfhosted [-port=<port>] [-bind=<address>] [-configfile <file>] [-dbxconnectionfile <file>]');
  if Length(Trim(ABindAddress)) > 0 then
    WriteLn('Bind address: ' + ABindAddress)
  else
    WriteLn('Bind address: 0.0.0.0');
  WriteLn('Port: ' + IntToStr(APort));
  LConfigFileName := ResolveSelfHostedConfigFileName;
  WriteLn('Config: ' + LConfigFileName);
{$IFDEF LINUX}
  LCommonFileName := GetReportmanServerCommonConfigFileName;
  if not SameText(LConfigFileName, LCommonFileName) then
  begin
    WriteLn('System config (used by CGI mode): ' + LCommonFileName);
    WriteLn('Publishing is manual: copy the edited file over the system config when ready.');
  end;
{$ENDIF}
  WriteLn('Port precedence: command line -port overrides CONFIG/TCPPORT.');
  WriteLn('Press Ctrl+C or terminate the process to stop the server.');
end;

procedure RunSelfHosted;
var
  LServer: TRpWebBridge;
  LPort: Integer;
  LBindAddress: string;
  LBinding: TIdSocketHandle;
  LValue: string;
begin
  ReportmanWebSelfHosted := True;
  // Forced configuration files from the command line
  if TryGetCmdLineValue('configfile', LValue) then
    ReportmanWebConfigFileOverride := Trim(LValue);
  if TryGetCmdLineValue('dbxconnectionfile', LValue) then
    DBXConnectionsFileOverride := Trim(LValue);
  // The connections registry must exist so the web admin can configure a clean
  // machine; create it empty when missing (at the forced path when given).
  EnsureDbxConnectionsFileExists(DBXConnectionsFileOverride);
  LPort := ResolveSelfHostedPort;
  LBindAddress := ResolveSelfHostedBindAddress;
  if WebRequestHandler = nil then
    raise Exception.Create('WebRequestHandler is not available');

  WebRequestHandler.WebModuleClass := Trepwebmod;

  RpWebClientGone := RequestClientGone;
  LServer := TRpWebBridge.Create(nil);
  try
    LServer.DefaultPort := LPort;
    if Length(Trim(LBindAddress)) > 0 then
    begin
      LBinding := LServer.Bindings.Add;
      LBinding.IP := LBindAddress;
    end;
    LServer.Active := True;
    WriteSelfHostedBanner(LPort, LBindAddress);
    while True do
      Sleep(250);
  finally
    LServer.Active := False;
    LServer.Free;
  end;
end;

end.