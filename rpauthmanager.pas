{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rpauthmanager                                   }
{       Authentication and Tiers Manager for Hub        }
{                                                       }
{       Copyright (c) 1994-2025 Toni Martir             }
{       toni@reportman.es                               }
{                                                       }
{*******************************************************}

unit rpauthmanager;

interface

{$I rpconf.inc}

{$IFDEF FPC}
// In this unit FIREDAC selects the System.Net HTTP client code (Delphi
// XE8 and later); in FPC rphttpclientfpc provides that client
{$DEFINE FIREDAC}
{$ENDIF}

uses
{$IFDEF FPC}
{$IFDEF MSWINDOWS}
  Windows,
{$ENDIF}
  SysUtils, Classes, SyncObjs, rpjsonfpc, rpnetencodingfpc, DateUtils, rpsysutilsfpc,
  rphttpclientfpc, rptypes, Generics.Collections
{$IFDEF DARWIN}
  , rpdarwinlibs
{$ENDIF}
  ;
{$ELSE}
{$IFDEF MSWINDOWS}
  Winapi.Windows, Winapi.Messages,
{$ENDIF}
  SysUtils, Classes, System.SyncObjs, System.JSON, System.NetEncoding, System.DateUtils,
{$IFDEF FIREDAC}
  System.Net.HttpClient, System.Net.HttpClientComponent, System.Net.URLClient,
{$ELSE}
  IdHTTP,
{$ENDIF}
{$IFDEF MSWINDOWS}
  ShellAPI,
{$ENDIF}
  rptypes, System.Generics.Collections;
{$ENDIF}

type
  { TRpTier }
  TRpTier = record
    Id: Int64;
    Name: string;
    MonthlyPrice: Double;
    YearlyPrice: Double;
    MaxCreditsDay: Int64;
    MaxFreeCredits: Int64;
    MaxConnections: Integer;
    MaxTables: Integer;
    MaxColumnsPerTable: Integer;
    MaxKpis: Integer;
  end;

  TRpProfile = record
    UserId: Int64;
    InstallId: string;
    UserName: string;
    Email: string;
    AvatarUrl: string;
    AccountType: Integer;
    TierId: Int64;
    TierName: string;
    DailyMax: Int64;
    DailyConsumed: Int64;
    FreeInitial: Int64;
    FreeRemaining: Int64;
    ServerDay: TDateTime;
    Credits: Int64; // Deprecated but kept for compatibility
  end;

  { TRpAuthEvent }
  TRpAuthEvent = procedure(ASuccess: Boolean) of object;
  { TRpAuthLog }
  TRpAuthLog = procedure(const AMsg: string) of object;

  TRpQueuedAuthListenerPayload = class(TObject)
  public
    Listener: TRpAuthEvent;
    Success: Boolean;
{$IFDEF FPC}
    // Runs in the main thread (TThread.Synchronize) and frees the payload
    procedure Execute;
{$ENDIF}
  end;

  { TRpAuthManager }
  TRpAuthManager = class
  private
    // The main thread and the workers (CheckStatus, the logins, rpdatahttp)
    // share the session: FLock guards the fields below and the listener
    // lists. Readers get copies, the answers are parsed into local values
    // and then published, and no listener is called with the lock held.
    FLock: TCriticalSection;
    FToken: string;
    FInstallId: string;
    FProfile: TRpProfile;
    FTiers: TArray<TRpTier>;
    FIsLoggedIn: Boolean;
    FAIEnabled: Boolean;
    FAILanguage: string;
    FOnLog: TRpAuthLog;
    FLogListeners: TList<TRpAuthLog>;
    FAuthListeners: TList<TRpAuthEvent>;
  {$IFDEF FPC}
    // FPC: OAuth login on every platform; listeners are queued with
    // TThread.Synchronize instead of a hidden window
    FOAuthCode: string;
    FOAuthError: string;
    FOAuthGotCallback: Boolean;
    FOAuthState: string;
    FOAuthExpectedState: string;
    // Sign in with Apple: the API sends its own token back, not a code
    FOAuthToken: string;
    FPendingAuthUrl: string;
  {$ELSE}
  {$IFDEF MSWINDOWS}
    FDispatchHandle: HWND;
    FOAuthCode: string;
    FOAuthError: string;
    FOAuthGotCallback: Boolean;
    FOAuthState: string;
    FOAuthExpectedState: string;
    // Sign in with Apple: the API sends its own token back, not a code
    FOAuthToken: string;
  {$ENDIF}
  {$ENDIF}
    // Why the last login failed when the server said so (empty otherwise)
    FLastLoginError: string;
    procedure DispatchAuthListener(AListener: TRpAuthEvent; ASuccess: Boolean);
  {$IFDEF MSWINDOWS}
  {$IFNDEF FPC}
    procedure DispatchWndProc(var Msg: TMessage);
  {$ENDIF}
  {$ENDIF}

    class var FInstance: TRpAuthManager;
    constructor Create;
    function GetToken: string;
    procedure SetToken(const Value: string);
    function GetInstallId: string;
    procedure SetInstallId(const Value: string);
    function GetProfile: TRpProfile;
    function GetTiers: TArray<TRpTier>;
    function GetIsLoggedIn: Boolean;
    function GetAIEnabled: Boolean;
    function GetAILanguage: string;
    function GetOnLog: TRpAuthLog;
    procedure SetOnLog(Value: TRpAuthLog);
    function GetAuthListeners: TArray<TRpAuthEvent>;
    // The profile and tiers of an answer, without touching the session
    function ReadProfile(AProfileObj: TJSONObject; const ABase: TRpProfile): TRpProfile;
    function ReadTiers(ATiersArray: TJSONArray): TArray<TRpTier>;
    // Read and publish
    procedure ParseTiers(ATiersArray: TJSONArray);
    procedure ParseProfile(AProfileObj: TJSONObject);
    procedure NotifyListeners(ASuccess: Boolean);
    function GenerateInstallId: string;
    procedure SetIsLoggedIn(Value: Boolean);
    procedure SetAIEnabled(Value: Boolean);
    procedure SetAILanguage(const Value: string);
    // The URL that starts Sign in with Apple on the API, answered at once with
    // a redirect to Apple; otherwise the answer of the API ('' = redirect)
    function ApiLoginRefusal(const AUrl: string): string;
    // Signs in with the token the API sent to the loopback listener
    function LoginWithApiToken(const AToken: string): Boolean;
  {$IFDEF FPC}
    function WaitForOAuthCallback(APort: Integer; const AAuthUrl: string): Boolean;
    procedure OpenPendingAuthUrl(Sender: TObject);
    function PickLoopbackPort: Integer;
    function NewOAuthState: string;
    function OAuthStateMatches: Boolean;
    procedure HandleOAuthLoopbackRequest(const APath, AQuery: string;
      var AStatusCode: Integer; var AContentType, AResponseBody: string;
      var ADone: Boolean);
    function ExchangeGoogleCode(const ACode, ARedirectUri: string): Boolean;
    function ExchangeMicrosoftCode(const ACode, ARedirectUri: string): Boolean;
  {$ELSE}
  {$IFDEF MSWINDOWS}
    function WaitForOAuthCallback(APort: Integer; const AAuthUrl: string): Boolean;
    function PickLoopbackPort: Integer;
    function NewOAuthState: string;
    function OAuthStateMatches: Boolean;
    function ExchangeGoogleCode(const ACode, ARedirectUri: string): Boolean;
    function ExchangeMicrosoftCode(const ACode, ARedirectUri: string): Boolean;
  {$ENDIF}
  {$ENDIF}
{$IFDEF FIREDAC}
{$IFDEF DEBUG}
    procedure AcceptAnyServerCertificate(const Sender: TObject;
      const ARequest: TURLRequest; const Certificate: TCertificate;
      var Accepted: Boolean);
{$ENDIF}
{$ENDIF}
    
    // Persistence
    function GetConfigFileName: string;
    procedure SaveConfig;
    procedure LoadConfig;
    procedure ClearConfig;
    class function ResolveDefaultAILanguage: string; static;
    class function NormalizeAILanguageValue(const AValue: string): string; static;

  public
    class function Instance: TRpAuthManager;
    destructor Destroy; override;
    class function GetSupportedAILanguages: TArray<string>; static;
    class function GetAILanguageDisplayName(const AValue: string): string; static;

{$IFDEF FIREDAC}
    procedure ConfigureDebugHttpClient(AHttpClient: TNetHTTPClient);
{$ENDIF}

    function RequestLoginCode(const AEmail: string): Boolean;
    function LoginWithCode(const AEmail, ACode: string): Boolean;
    procedure Logout;
    function RefreshTiers: Boolean;
    function GetCheckoutUrl(ATierId: Int64; AIsYearly: Boolean): string;
    function GetPortalUrl: string;

    procedure OpenUrl(const AUrl: string);
    // Download page of the Reportman Agent on ai.reportman.es in the AI
    // language (the site has the same eight languages)
    function AgentDownloadUrl: string;
    procedure OpenAgentDownloadPage;

    // AI/OAuth additions
    function LoginGoogle: Boolean;
    function LoginMicrosoft: Boolean;
    // Sign in with Apple, through the API's web flow (Apple only returns to a
    // registered https address, with a form POST): the API hands its token to
    // a listener of this program on 127.0.0.1
    function LoginApple: Boolean;
    // Why the last login failed when the server said so (empty otherwise)
    property LastLoginError: string read FLastLoginError;
    procedure CheckStatus;
    procedure UpdateProfileFromJson(AProfileObj: TJSONObject);
    function UsesFreeCredits: Boolean;
    // The credit bag (29-10-2026): a paid tier whose day is spent spends its
    // piggy bank (FreeRemaining, bought credits that never expire); the gauge
    // then shows the bag, in violet
    function UsingBag: Boolean;
    function GetCreditsRatio: Double;
    // Credits the Free tier gives on the first sign-in (the login gift), read
    // from the tiers the API sends with the profile; 2000 until they arrive
    function GetLoginGiftCredits: Int64;
    function GetCreditsConsumed: Int64;
    function GetCreditsMax: Int64;
    // A schema of ATables tables whose widest one has AWidestColumns columns
    // is too large for a guest or a Free account with the AI in the cloud
    // (GetSchemaLimits; a limit <= 0 is no limit)
    function SchemaExceedsTier(ATables, AWidestColumns: Integer): Boolean;
    // The limits of a guest or a Free account with the AI in the cloud:
    // tables and columns of the widest table (<= 0 is no limit). False, with
    // no limits, with a paid plan (of a large schema the cloud searches the
    // tables each request needs) and while the plan is not known
    function GetSchemaLimits(out AMaxTables, AMaxColumnsPerTable: Integer): Boolean;
    // The AI of the local schema screens ("Analyze with AI" and "Generate
    // with AI"), the scope "schemas" of docs/generar-esquema-con-ia-plan.md
    // 2.3.1: the section [SchemaAI] of reportman_auth.ini, shared with the C#
    // designer. Tier: Standard, Precision or LocalAgent; Mode: Fast or
    // Reasoning; AgentAiId: the agent with LocalAgent (0 otherwise). Without
    // the section, Precision and Fast. Written key by key: the rest of the
    // file stays
    // AMode is the mode of the cloud and, behind a ';', the reasoning levels
    // chosen for the models of the Agents (TRpAIReasoning.Choice)
    procedure GetSchemaAI(out ATier, AMode: string; out AAgentAiId: Int64);
    procedure SetSchemaAI(const ATier, AMode: string; AAgentAiId: Int64);

    procedure RegisterAuthListener(AListener: TRpAuthEvent);
    procedure UnregisterAuthListener(AListener: TRpAuthEvent);
    procedure RegisterLogListener(AListener: TRpAuthLog);
    procedure UnregisterLogListener(AListener: TRpAuthLog);
    procedure Log(const AMsg: string);

    // Copies of the current values (any thread)
    property Token: string read GetToken;
    property InstallId: string read GetInstallId write SetInstallId;
    property Profile: TRpProfile read GetProfile;
    property Tiers: TArray<TRpTier> read GetTiers;
    property IsLoggedIn: Boolean read GetIsLoggedIn;
    property AIEnabled: Boolean read GetAIEnabled write SetAIEnabled;
    property AILanguage: string read GetAILanguage write SetAILanguage;
    property OnLog: TRpAuthLog read GetOnLog write SetOnLog;
  end;

// An API key or token for the log: only its first characters
function RpMaskSecret(const AValue: string): string;

implementation

uses
{$IFDEF FPC}
  IniFiles, rpioutilsfpc;
{$ELSE}
{$IFDEF MSWINDOWS}
  Winapi.WinSock,
{$ENDIF}
  IniFiles, IOUtils;
{$ENDIF}

{$IFDEF MSWINDOWS}
{$IFNDEF FPC}
const
  WM_RP_AUTH_DISPATCH = WM_USER + 210;
{$ENDIF}
{$ENDIF}

function RpMaskSecret(const AValue: string): string;
begin
  if AValue = '' then
    Result := ''
  else if Length(AValue) <= 8 then
    Result := '***'
  else
    Result := Copy(AValue, 1, 4) + '***';
end;

{$IFDEF FPC}
{ TRpQueuedAuthListenerPayload }

procedure TRpQueuedAuthListenerPayload.Execute;
begin
  try
    if Assigned(Listener) then
      Listener(Success);
  finally
    Free;
  end;
end;
{$ENDIF}

{ TRpAuthManager }

constructor TRpAuthManager.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FIsLoggedIn := False;
  FAIEnabled := True;
  FAILanguage := ResolveDefaultAILanguage;
  FLogListeners := TList<TRpAuthLog>.Create;
  FAuthListeners := TList<TRpAuthEvent>.Create;
{$IFDEF MSWINDOWS}
{$IFNDEF FPC}
  FDispatchHandle := AllocateHWnd(DispatchWndProc);
{$ENDIF}
{$ENDIF}
  FInstallId := GenerateInstallId;
  LoadConfig;
end;

function TRpAuthManager.GenerateInstallId: string;
{$IFDEF MSWINDOWS}
var
  VolumeSerialNumber: DWORD;
  MaximumComponentLength, FileSystemFlags: DWORD;
  ComputerName: array[0..MAX_COMPUTERNAME_LENGTH] of Char;
  Size: DWORD;
begin
  Size := MAX_COMPUTERNAME_LENGTH + 1;
  if not GetComputerName(ComputerName, Size) then
    ComputerName := 'UNKNOWN';

  GetVolumeInformation('C:\', nil, 0, @VolumeSerialNumber,
    MaximumComponentLength, FileSystemFlags, nil, 0);

  Result := 'repman-' + IntToHex(VolumeSerialNumber, 8) + '-' +
    LowerCase(string(ComputerName));
end;
{$ELSE}
{$IFDEF LINUX}
var
  LMachineId: string;
  LLines: TStringList;
begin
  LMachineId := '';
  LLines := TStringList.Create;
  try
    if FileExists('/etc/machine-id') then
      LLines.LoadFromFile('/etc/machine-id')
    else if FileExists('/var/lib/dbus/machine-id') then
      LLines.LoadFromFile('/var/lib/dbus/machine-id');
    if LLines.Count>0 then
      LMachineId := Trim(LLines.Strings[0]);
  finally
    LLines.Free;
  end;
  if LMachineId='' then
    LMachineId := Trim(GetEnvironmentVariable('HOSTNAME'));
  if LMachineId='' then
    LMachineId := Trim(GetEnvironmentVariable('USER'));
  if LMachineId='' then
    LMachineId := 'unknown';
  Result := 'repman-linux-' + LowerCase(LMachineId);
end;
{$ENDIF}
{$IFNDEF LINUX}
begin
  Result := 'repman-' + LowerCase(Trim(GetEnvironmentVariable('USER')));
  if Result='repman-' then
    Result := 'repman-unknown';
end;
{$ENDIF}
{$ENDIF}

{$IFDEF FIREDAC}
{$IFDEF DEBUG}
procedure TRpAuthManager.AcceptAnyServerCertificate(const Sender: TObject;
  const ARequest: TURLRequest; const Certificate: TCertificate;
  var Accepted: Boolean);
begin
  Accepted := True;
end;
{$ENDIF}

procedure TRpAuthManager.ConfigureDebugHttpClient(AHttpClient: TNetHTTPClient);
begin
  if AHttpClient = nil then
    Exit;
{$IFDEF DEBUG}
  AHttpClient.SynchronizeEvents := False;
  AHttpClient.OnValidateServerCertificate := Self.AcceptAnyServerCertificate;
{$ENDIF}
end;
{$ENDIF}

destructor TRpAuthManager.Destroy;
begin
{$IFDEF MSWINDOWS}
{$IFNDEF FPC}
  if FDispatchHandle <> 0 then
    DeallocateHWnd(FDispatchHandle);
{$ENDIF}
{$ENDIF}
  FLogListeners.Free;
  FAuthListeners.Free;
  FLock.Free;
  inherited Destroy;
end;

function TRpAuthManager.GetToken: string;
begin
  FLock.Enter;
  try
    Result := FToken;
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.SetToken(const Value: string);
begin
  FLock.Enter;
  try
    FToken := Value;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetInstallId: string;
begin
  FLock.Enter;
  try
    Result := FInstallId;
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.SetInstallId(const Value: string);
begin
  FLock.Enter;
  try
    FInstallId := Value;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetProfile: TRpProfile;
begin
  FLock.Enter;
  try
    Result := FProfile;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetLoginGiftCredits: Int64;
const
  DefaultLoginGift = 2000;
var
  LTier: TRpTier;
begin
  Result := DefaultLoginGift;
  for LTier in GetTiers do
    if (LTier.Id = 2) or SameText(LTier.Name, 'Free') then
    begin
      if LTier.MaxFreeCredits > 0 then
        Result := LTier.MaxFreeCredits;
      Exit;
    end;
end;

function TRpAuthManager.SchemaExceedsTier(ATables,
  AWidestColumns: Integer): Boolean;
var
  LMaxTables, LMaxColumns: Integer;
begin
  Result := GetSchemaLimits(LMaxTables, LMaxColumns) and
    (((LMaxTables > 0) and (ATables > LMaxTables)) or
    ((LMaxColumns > 0) and (AWidestColumns > LMaxColumns)));
end;

function TRpAuthManager.GetSchemaLimits(out AMaxTables,
  AMaxColumnsPerTable: Integer): Boolean;
var
  LTier: TRpTier;
  LProfile: TRpProfile;
begin
  Result := False;
  AMaxTables := 0;
  AMaxColumnsPerTable := 0;
  LProfile := GetProfile;
  // The rule of the AI.Api: a plan over Free, or the credits of the day that
  // the plan of another product gives
  if (LProfile.TierId > 2) or (LProfile.DailyMax > 0) then
    Exit;
  for LTier in GetTiers do
    if LTier.Id = LProfile.TierId then
    begin
      AMaxTables := LTier.MaxTables;
      AMaxColumnsPerTable := LTier.MaxColumnsPerTable;
      Exit(True);
    end;
end;

function TRpAuthManager.GetTiers: TArray<TRpTier>;
begin
  FLock.Enter;
  try
    Result := Copy(FTiers);
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetIsLoggedIn: Boolean;
begin
  FLock.Enter;
  try
    Result := FIsLoggedIn;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetAIEnabled: Boolean;
begin
  FLock.Enter;
  try
    Result := FAIEnabled;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetAILanguage: string;
begin
  FLock.Enter;
  try
    Result := FAILanguage;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetOnLog: TRpAuthLog;
begin
  FLock.Enter;
  try
    Result := FOnLog;
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.SetOnLog(Value: TRpAuthLog);
begin
  FLock.Enter;
  try
    FOnLog := Value;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.GetAuthListeners: TArray<TRpAuthEvent>;
begin
  FLock.Enter;
  try
    Result := FAuthListeners.ToArray;
  finally
    FLock.Leave;
  end;
end;

{$IFDEF MSWINDOWS}
{$IFNDEF FPC}
procedure TRpAuthManager.DispatchWndProc(var Msg: TMessage);
var
  LPayload: TRpQueuedAuthListenerPayload;
begin
  if Msg.Msg = WM_RP_AUTH_DISPATCH then
  begin
    LPayload := TRpQueuedAuthListenerPayload(Msg.WParam);
    try
      if (LPayload <> nil) and Assigned(LPayload.Listener) then
        LPayload.Listener(LPayload.Success);
    finally
      LPayload.Free;
    end;
  end
  else
    Msg.Result := DefWindowProc(FDispatchHandle, Msg.Msg, Msg.WParam, Msg.LParam);
end;
{$ENDIF}
{$ENDIF}

procedure TRpAuthManager.Log(const AMsg: string);
var
  LListener: TRpAuthLog;
  LOnLog: TRpAuthLog;
  LListeners: TArray<TRpAuthLog>;
begin
{$IFDEF MSWINDOWS}
  OutputDebugString(PChar('RpAuth: ' + AMsg));
{$ENDIF}
  // The workers log while the main thread registers listeners: a copy
  FLock.Enter;
  try
    LOnLog := FOnLog;
    LListeners := FLogListeners.ToArray;
  finally
    FLock.Leave;
  end;
  if Assigned(LOnLog) then
    LOnLog(AMsg);
  for LListener in LListeners do
    LListener(AMsg);
end;

class function TRpAuthManager.Instance: TRpAuthManager;
begin
  if FInstance = nil then
    FInstance := TRpAuthManager.Create;
  Result := FInstance;
end;

function TRpAuthManager.ReadProfile(AProfileObj: TJSONObject;
  const ABase: TRpProfile): TRpProfile;
var
  LValue: TJSONValue;
begin
  Result := ABase;
  if AProfileObj = nil then Exit;
  Log('Parsing User Profile...');
  
  LValue := AProfileObj.GetValue('userId');
  if LValue = nil then LValue := AProfileObj.GetValue('UserId');
  if LValue = nil then LValue := AProfileObj.GetValue('userid');
  if LValue <> nil then 
  begin
    Result.UserId := StrToInt64Def(LValue.Value, 0);
    Log('UserId: ' + IntToStr(Result.UserId));
  end;

  LValue := AProfileObj.GetValue('email');
  if LValue = nil then LValue := AProfileObj.GetValue('Email');
  if LValue = nil then LValue := AProfileObj.GetValue('email'); // redundant but consistent
  if LValue <> nil then Result.Email := LValue.Value;

  LValue := AProfileObj.GetValue('userName');
  if LValue = nil then LValue := AProfileObj.GetValue('UserName');
  if LValue = nil then LValue := AProfileObj.GetValue('username');
  if LValue <> nil then Result.UserName := LValue.Value;

  LValue := AProfileObj.GetValue('profileImageUrl');
  if LValue = nil then LValue := AProfileObj.GetValue('ProfileImageUrl');
  if LValue = nil then LValue := AProfileObj.GetValue('profileimageurl');
  if LValue <> nil then Result.AvatarUrl := LValue.Value;

  LValue := AProfileObj.GetValue('accountType');
  if LValue = nil then LValue := AProfileObj.GetValue('AccountType');
  if LValue = nil then LValue := AProfileObj.GetValue('accounttype');
  if LValue <> nil then Result.AccountType := StrToIntDef(LValue.Value, 0);

  LValue := AProfileObj.GetValue('tierId');
  if LValue = nil then LValue := AProfileObj.GetValue('TierId');
  if LValue = nil then LValue := AProfileObj.GetValue('tierid');
  if LValue <> nil then 
  begin
    Result.TierId := StrToInt64Def(LValue.Value, 1);
    Log('TierId: ' + IntToStr(Result.TierId));
  end;

  LValue := AProfileObj.GetValue('tierName');
  if LValue = nil then LValue := AProfileObj.GetValue('TierName');
  if LValue = nil then LValue := AProfileObj.GetValue('tiername');
  if LValue <> nil then 
  begin
    Result.TierName := LValue.Value;
    Log('TierName: ' + Result.TierName);
  end;

  LValue := AProfileObj.GetValue('dailyMax');
  if LValue = nil then LValue := AProfileObj.GetValue('DailyMax');
  if LValue = nil then LValue := AProfileObj.GetValue('dailymax');
  if LValue <> nil then Result.DailyMax := StrToInt64Def(LValue.Value, 0);

  LValue := AProfileObj.GetValue('dailyConsumed');
  if LValue = nil then LValue := AProfileObj.GetValue('DailyConsumed');
  if LValue = nil then LValue := AProfileObj.GetValue('dailyconsumed');
  if LValue <> nil then Result.DailyConsumed := StrToInt64Def(LValue.Value, 0);

  LValue := AProfileObj.GetValue('freeInitial');
  if LValue = nil then LValue := AProfileObj.GetValue('FreeInitial');
  if LValue = nil then LValue := AProfileObj.GetValue('freeinitial');
  if LValue <> nil then Result.FreeInitial := StrToInt64Def(LValue.Value, 0);

  LValue := AProfileObj.GetValue('freeRemaining');
  if LValue = nil then LValue := AProfileObj.GetValue('FreeRemaining');
  if LValue = nil then LValue := AProfileObj.GetValue('freeremaining');
  if LValue <> nil then Result.FreeRemaining := StrToInt64Def(LValue.Value, 0);

  LValue := AProfileObj.GetValue('serverDay');
  if LValue = nil then LValue := AProfileObj.GetValue('ServerDay');
  if LValue = nil then LValue := AProfileObj.GetValue('serverday');
  // Simple ISO date parsing for Delphi
  if LValue <> nil then Result.ServerDay := ISO8601ToDate(LValue.Value);

  LValue := AProfileObj.GetValue('credits');
  if LValue = nil then LValue := AProfileObj.GetValue('Credits');
  if LValue <> nil then Result.Credits := StrToInt64Def(LValue.Value, 0);

  Log('Profile Parsed: ' + Result.Email + ' Tier: ' + Result.TierName +
    ' (Daily: ' + IntToStr(Result.DailyConsumed) + '/' + IntToStr(Result.DailyMax) +
    ', Free: ' + IntToStr(Result.FreeRemaining) + '/' + IntToStr(Result.FreeInitial) + ')');
end;

// The fields of the answer over the current profile, then published
procedure TRpAuthManager.ParseProfile(AProfileObj: TJSONObject);
var
  LProfile: TRpProfile;
begin
  if AProfileObj = nil then Exit;
  LProfile := ReadProfile(AProfileObj, GetProfile);
  FLock.Enter;
  try
    FProfile := LProfile;
  finally
    FLock.Leave;
  end;
end;

// The credits are computed from one copy of the profile (a worker may
// publish a new one meanwhile)
function ProfileUsesFreeCredits(const AProfile: TRpProfile): Boolean;
begin
  Result := (AProfile.Email = '') or (AProfile.TierId <= 2);
end;

// The credit bag: a paid tier with the day spent and credits left in its
// piggy bank, which the API spends after the day
function ProfileUsingBag(const AProfile: TRpProfile): Boolean;
begin
  Result := (AProfile.Email <> '') and (AProfile.TierId > 2) and
    (AProfile.DailyMax - AProfile.DailyConsumed <= 0) and
    (AProfile.FreeRemaining > 0);
end;

// The gauge measures the piggy bank (free credits or the bag) or the day
function ProfileShowsPiggyBank(const AProfile: TRpProfile): Boolean;
begin
  Result := ProfileUsesFreeCredits(AProfile) or ProfileUsingBag(AProfile);
end;

function ProfileCreditsConsumed(const AProfile: TRpProfile): Int64;
begin
  if ProfileShowsPiggyBank(AProfile) then
    Result := AProfile.FreeInitial - AProfile.FreeRemaining
  else
    Result := AProfile.DailyConsumed;
end;

function ProfileCreditsMax(const AProfile: TRpProfile): Int64;
begin
  if ProfileShowsPiggyBank(AProfile) then
    Result := AProfile.FreeInitial
  else
    Result := AProfile.DailyMax;
end;

function TRpAuthManager.UsesFreeCredits: Boolean;
begin
  Result := ProfileUsesFreeCredits(GetProfile);
end;

function TRpAuthManager.UsingBag: Boolean;
begin
  Result := ProfileUsingBag(GetProfile);
end;

function TRpAuthManager.GetCreditsRatio: Double;
var
  LProfile: TRpProfile;
  LMax: Int64;
begin
  LProfile := GetProfile;
  LMax := ProfileCreditsMax(LProfile);
  if LMax > 0 then
    Result := ProfileCreditsConsumed(LProfile) / LMax
  else
    Result := 0.0;
end;

function TRpAuthManager.GetCreditsConsumed: Int64;
begin
  Result := ProfileCreditsConsumed(GetProfile);
end;

function TRpAuthManager.GetCreditsMax: Int64;
begin
  Result := ProfileCreditsMax(GetProfile);
end;

procedure TRpAuthManager.CheckStatus;
var
  LClient: TNetHTTPClient;
  LResponse: IHTTPResponse;
  LRoot: TJSONObject;
  LPicture: TStream;
  LValue: TJSONValue;
  LRequestStartedAt: TDateTime;
  LAvatarStartedAt: TDateTime;
  LToken, LInstallId, LAvatarUrl: string;
  LProfile: TRpProfile;
  LTiers: TArray<TRpTier>;
  LHasProfile, LHasTiers, LApplied: Boolean;
begin
  // Usually in a worker thread: the session of the request
  LToken := GetToken;
  LInstallId := GetInstallId;
  if LInstallId = '' then Exit;
  LRequestStartedAt:=Now;
  LClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(LClient);
    if LToken <> '' then
      LClient.CustomHeaders['Authorization'] := 'Bearer ' + LToken;
    LClient.CustomHeaders['X-Reportman-WebInstallId'] := LInstallId;
    try
      // Use lowercase URL and cast nil to TStream to avoid ambiguous overload
      LRequestStartedAt := Now;
      LResponse := LClient.Post(HUB_API_URL + '/api/userprofile/status', TStream(nil), TStream(nil));
      Log('CheckStatus: Response Status ' + IntToStr(LResponse.StatusCode) +
        ' (' + IntToStr(MilliSecondsBetween(Now, LRequestStartedAt)) + ' ms)');

      if (LResponse.StatusCode = 200) then
      begin
        LRoot := TJSONObject.ParseJSONValue(LResponse.ContentAsString) as TJSONObject;
        if LRoot <> nil then
        try
          LValue := LRoot.GetValue('profile');
          if LValue = nil then LValue := LRoot.GetValue('Profile');
          LHasProfile := (LValue <> nil) and (LValue is TJSONObject);
          if LHasProfile then
            LProfile := ReadProfile(LValue as TJSONObject, GetProfile);

          LValue := LRoot.GetValue('tiers');
          if LValue = nil then LValue := LRoot.GetValue('Tiers');
          LHasTiers := (LValue <> nil) and (LValue is TJSONArray);
          if LHasTiers then
            LTiers := ReadTiers(LValue as TJSONArray);

          // The answer belongs to the session of the request: after a logout
          // or another login meanwhile it would bring back an old profile
          FLock.Enter;
          try
            LApplied := FToken = LToken;
            if LApplied then
            begin
              if LHasProfile then
                FProfile := LProfile;
              if LHasTiers then
                FTiers := LTiers;
            end;
            LAvatarUrl := FProfile.AvatarUrl;
          finally
            FLock.Leave;
          end;
          if not LApplied then
          begin
            Log('CheckStatus: the session changed during the request, its answer is not applied.');
            Exit;
          end;
          SaveConfig;

          NotifyListeners(True);

          // Refresh Avatar if changed
          if LAvatarUrl <> '' then
          begin
             LPicture := TMemoryStream.Create;
             try
               LAvatarStartedAt := Now;
               LResponse := LClient.Get(LAvatarUrl);
               Log('CheckStatus Avatar GET: Response Status ' + IntToStr(LResponse.StatusCode) +
                 ' (' + IntToStr(MilliSecondsBetween(Now, LAvatarStartedAt)) + ' ms)');
               if LResponse.StatusCode = 200 then
               begin
                 LPicture.CopyFrom(LResponse.ContentStream, 0);
                 LPicture.Position := 0;
               end;
             finally
               LPicture.Free;
             end;
          end;
        finally
          LRoot.Free;
        end;
      end
      else if LResponse.StatusCode = 401 then
      begin
        if LToken = '' then
          Log('CheckStatus: Guest status not available (401).')
        else
        if GetToken = LToken then
        begin
          Log('CheckStatus: Unauthorized (401). Token expired or invalid. Logging out.');
          Logout;
        end
        else
          Log('CheckStatus: Unauthorized (401) with a token no longer in use, ignored.');
      end
      else
      begin
        Log('CheckStatus: Unexpected status ' + IntToStr(LResponse.StatusCode) + ': ' + LResponse.ContentAsString);
      end;
    except
      on E: Exception do
        Log('CheckStatus Error after ' + IntToStr(MilliSecondsBetween(Now, LRequestStartedAt)) +
          ' ms: ' + E.Message);
    end;
  finally
    LClient.Free;
  end;
end;

procedure TRpAuthManager.UpdateProfileFromJson(AProfileObj: TJSONObject);
begin
  if AProfileObj = nil then
    Exit;

  ParseProfile(AProfileObj);
  SaveConfig;
  NotifyListeners(True);
end;

{$IFDEF FPC}
procedure TRpAuthManager.DispatchAuthListener(AListener: TRpAuthEvent; ASuccess: Boolean);
var
  LPayload: TRpQueuedAuthListenerPayload;
begin
  // Listeners (usually forms) run in the main thread, as in Delphi/Windows
  if GetCurrentThreadId = MainThreadID then
    AListener(ASuccess)
  else
  begin
    LPayload := TRpQueuedAuthListenerPayload.Create;
    LPayload.Listener := AListener;
    LPayload.Success := ASuccess;
    // Synchronize, not Queue: FPC 3.2.2 TThread.Destroy removes the events
    // queued from that thread (RemoveQueuedEvents compares the ThreadID), so a
    // worker that ends right after logging in dropped the notification and
    // leaked the payload. The main thread must process synchronizations
    // (LCL message loop, or CheckSynchronize/WaitFor in console programs)
    TThread.Synchronize(nil, LPayload.Execute);
  end;
end;
{$ELSE}
procedure TRpAuthManager.DispatchAuthListener(AListener: TRpAuthEvent; ASuccess: Boolean);
{$IFDEF MSWINDOWS}
var
  LPayload: TRpQueuedAuthListenerPayload;
{$ENDIF}
begin
{$IFDEF MSWINDOWS}
  if GetCurrentThreadId = MainThreadID then
    AListener(ASuccess)
  else
  begin
    LPayload := TRpQueuedAuthListenerPayload.Create;
    LPayload.Listener := AListener;
    LPayload.Success := ASuccess;
    if not PostMessage(FDispatchHandle, WM_RP_AUTH_DISPATCH, WPARAM(LPayload), 0) then
      LPayload.Free;
  end;
{$ELSE}
  AListener(ASuccess);
{$ENDIF}
end;
{$ENDIF}

procedure TRpAuthManager.NotifyListeners(ASuccess: Boolean);
var
  LListener: TRpAuthEvent;
  LListeners: TArray<TRpAuthEvent>;
begin
  LListeners := GetAuthListeners;
  for LListener in LListeners do
    DispatchAuthListener(LListener, ASuccess);
end;

procedure TRpAuthManager.ParseTiers(ATiersArray: TJSONArray);
var
  LTiers: TArray<TRpTier>;
begin
  if ATiersArray = nil then Exit;
  LTiers := ReadTiers(ATiersArray);
  FLock.Enter;
  try
    FTiers := LTiers;
  finally
    FLock.Leave;
  end;
end;

function TRpAuthManager.ReadTiers(ATiersArray: TJSONArray): TArray<TRpTier>;
var
  I: Integer;
  TierObj: TJSONObject;
  LValue: TJSONValue;
begin
  Result := nil;
  if ATiersArray = nil then Exit;
  Log('Parsing Tiers (' + IntToStr(ATiersArray.Count) + ' found)...');
  SetLength(Result, ATiersArray.Count);
  for I := 0 to ATiersArray.Count - 1 do
  begin
    TierObj := ATiersArray.Items[I] as TJSONObject;
    
    LValue := TierObj.GetValue('id');
    if LValue = nil then LValue := TierObj.GetValue('Id');
    if LValue <> nil then Result[I].Id := StrToInt64Def(LValue.Value, 0);

    LValue := TierObj.GetValue('name');
    if LValue = nil then LValue := TierObj.GetValue('Name');
    if LValue <> nil then Result[I].Name := LValue.Value;

    LValue := TierObj.GetValue('monthlyPrice');
    if LValue = nil then LValue := TierObj.GetValue('MonthlyPrice');
    // JSON numbers always use '.' as decimal separator, whatever the locale
    if LValue <> nil then Result[I].MonthlyPrice := StrToFloatDef(LValue.Value, 0, TFormatSettings.Invariant);

    LValue := TierObj.GetValue('yearlyPrice');
    if LValue = nil then LValue := TierObj.GetValue('YearlyPrice');
    if LValue <> nil then Result[I].YearlyPrice := StrToFloatDef(LValue.Value, 0, TFormatSettings.Invariant);

    LValue := TierObj.GetValue('maxCreditsDay');
    if LValue = nil then LValue := TierObj.GetValue('MaxCreditsDay');
    if LValue <> nil then Result[I].MaxCreditsDay := StrToInt64Def(LValue.Value, 0);

    LValue := TierObj.GetValue('maxFreeCredits');
    if LValue = nil then LValue := TierObj.GetValue('MaxFreeCredits');
    if LValue <> nil then Result[I].MaxFreeCredits := StrToInt64Def(LValue.Value, 0);

    LValue := TierObj.GetValue('maxConnections');
    if LValue = nil then LValue := TierObj.GetValue('MaxConnections');
    if LValue <> nil then Result[I].MaxConnections := StrToIntDef(LValue.Value, 0);

    LValue := TierObj.GetValue('maxTables');
    if LValue = nil then LValue := TierObj.GetValue('MaxTables');
    if LValue <> nil then Result[I].MaxTables := StrToIntDef(LValue.Value, 0);

    LValue := TierObj.GetValue('maxColumnsPerTable');
    if LValue = nil then LValue := TierObj.GetValue('MaxColumnsPerTable');
    if LValue <> nil then Result[I].MaxColumnsPerTable := StrToIntDef(LValue.Value, 0);

    LValue := TierObj.GetValue('maxKpis');
    if LValue = nil then LValue := TierObj.GetValue('MaxKpis');
    if LValue <> nil then Result[I].MaxKpis := StrToIntDef(LValue.Value, 0);
  end;
end;

function TRpAuthManager.RequestLoginCode(const AEmail: string): Boolean;
{$IFDEF FIREDAC}
var
  HttpClient: TNetHTTPClient;
  RequestBody: TJSONObject;
  SourceStream: TStringStream;
  Response: IHTTPResponse;
begin
  Result := False;
  HttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(HttpClient);
    RequestBody := TJSONObject.Create;
    RequestBody.AddPair('email', AEmail);
    SourceStream := TStringStream.Create(RequestBody.ToJSON, TEncoding.UTF8);
    try
      HttpClient.ContentType := 'application/json';
      if GetInstallId <> '' then
        HttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
      try
        Response := HttpClient.Post(HUB_API_URL + '/api/LoginResend/send', SourceStream, TStream(nil));
        Log('Hub API Response Code (Resend): ' + IntToStr(Response.StatusCode));
        Result := Response.StatusCode = 200;
      except
        on E: Exception do
          Log('HTTP Hub Exception (Resend): ' + E.Message);
      end;
    finally
      SourceStream.Free;
      RequestBody.Free;
    end;
  finally
    HttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function TRpAuthManager.LoginWithCode(const AEmail, ACode: string): Boolean;
{$IFDEF FIREDAC}
var
  HttpClient: TNetHTTPClient;
  RequestBody: TJSONObject;
  SourceStream: TStringStream;
  Response: IHTTPResponse;
  ResponseJson: TJSONObject;
  LValue: TJSONValue;
begin
  Result := False;
  HttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(HttpClient);
    RequestBody := TJSONObject.Create;
    RequestBody.AddPair('email', AEmail);
    RequestBody.AddPair('emailCode', ACode);
    RequestBody.AddPair('installId', GetInstallId);
    
    SourceStream := TStringStream.Create(RequestBody.ToJSON, TEncoding.UTF8);
    try
      HttpClient.ContentType := 'application/json';
      if GetInstallId <> '' then
        HttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
      Response := HttpClient.Post(HUB_API_URL + '/api/Login/email', SourceStream, TStream(nil));
      if Response.StatusCode = 200 then
      begin
        ResponseJson := TJSONObject.ParseJSONValue(Response.ContentAsString) as TJSONObject;
        if ResponseJson <> nil then
        try
          LValue := ResponseJson.GetValue('token');
          if LValue = nil then LValue := ResponseJson.GetValue('Token');
          if LValue <> nil then
            SetToken(LValue.Value);

          LValue := ResponseJson.GetValue('profile');
          if LValue = nil then LValue := ResponseJson.GetValue('Profile');
          if (LValue <> nil) and (LValue is TJSONObject) then
            ParseProfile(LValue as TJSONObject);

          LValue := ResponseJson.GetValue('tiers');
          if LValue = nil then LValue := ResponseJson.GetValue('Tiers');
          if (LValue <> nil) and (LValue is TJSONArray) then
            ParseTiers(LValue as TJSONArray);

          SetIsLoggedIn(GetToken <> '');
          Result := GetToken <> '';
          if Result then SaveConfig;
        finally
          ResponseJson.Free;
        end;
      end;
    finally
      SourceStream.Free;
      RequestBody.Free;
    end;
  finally
    HttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

procedure TRpAuthManager.Logout;
begin
  FLock.Enter;
  try
    FToken := '';
    FProfile.UserId := 0;
    FProfile.Email := '';
    FProfile.UserName := '';
    FProfile.AvatarUrl := '';
    FProfile.AccountType := 0;
    FProfile.Credits := 0;
    FTiers := [];
  finally
    FLock.Leave;
  end;
  ClearConfig;
  SetIsLoggedIn(False);
end;

procedure TRpAuthManager.SetIsLoggedIn(Value: Boolean);
var
  LListener: TRpAuthEvent;
  LListeners: TArray<TRpAuthEvent>;
begin
  FLock.Enter;
  try
    FIsLoggedIn := Value;
  finally
    FLock.Leave;
  end;
  LListeners := GetAuthListeners;
  for LListener in LListeners do
    DispatchAuthListener(LListener, Value);
end;

procedure TRpAuthManager.SetAIEnabled(Value: Boolean);
begin
  FLock.Enter;
  try
    if FAIEnabled = Value then
      Exit;
    FAIEnabled := Value;
  finally
    FLock.Leave;
  end;
  SaveConfig;
end;

procedure TRpAuthManager.SetAILanguage(const Value: string);
var
  LNormalized: string;
begin
  LNormalized := NormalizeAILanguageValue(Value);
  FLock.Enter;
  try
    if SameText(FAILanguage, LNormalized) then
      Exit;
    FAILanguage := LNormalized;
  finally
    FLock.Leave;
  end;
  SaveConfig;
end;

class function TRpAuthManager.GetSupportedAILanguages: TArray<string>;
begin
  Result := TArray<string>.Create(
    'English',
    'Spanish',
    'Italian',
    'French',
    'German',
    'Portuguese',
    'Chinese',
    'Catalan');
end;

class function TRpAuthManager.GetAILanguageDisplayName(const AValue: string): string;
begin
  Result := NormalizeAILanguageValue(AValue);
end;

class function TRpAuthManager.ResolveDefaultAILanguage: string;
var
{$IFDEF MSWINDOWS}
  LBuffer: array[0..15] of Char;
{$ELSE}
  LPos: Integer;
{$ENDIF}
  LCode: string;
begin
{$IFDEF MSWINDOWS}
  LCode := '';
  if GetLocaleInfo(LOCALE_USER_DEFAULT, LOCALE_SISO639LANGNAME, LBuffer,
    Length(LBuffer)) > 0 then
    LCode := LowerCase(string(LBuffer));
{$ELSE}
  LCode := LowerCase(Trim(GetEnvironmentVariable('LANG')));
{$IFDEF DARWIN}
  // macOS gives no LANG to the applications started from the Finder
  if LCode = '' then
    LCode := LowerCase(RpDarwinUserLanguage);
{$ENDIF}
  LPos := Pos('.', LCode);
  if LPos > 0 then
    LCode := Copy(LCode, 1, LPos - 1);
  LCode := StringReplace(LCode, '_', '-', [rfReplaceAll]);
{$ENDIF}

  Result := NormalizeAILanguageValue(LCode);
end;

class function TRpAuthManager.NormalizeAILanguageValue(const AValue: string): string;
var
  LValue: string;
begin
  LValue := Trim(AValue);
  if LValue = '' then
    Exit('English');

  if SameText(LValue, 'English') or SameText(LValue, 'en') or SameText(LValue, 'en-US') or SameText(LValue, 'en-GB') then
    Exit('English');
  if SameText(LValue, 'Spanish') or SameText(LValue, 'es') or SameText(LValue, 'es-ES') then
    Exit('Spanish');
  if SameText(LValue, 'Italian') or SameText(LValue, 'it') or SameText(LValue, 'it-IT') then
    Exit('Italian');
  if SameText(LValue, 'French') or SameText(LValue, 'fr') or SameText(LValue, 'fr-FR') then
    Exit('French');
  if SameText(LValue, 'German') or SameText(LValue, 'de') or SameText(LValue, 'de-DE') then
    Exit('German');
  if SameText(LValue, 'Portuguese') or SameText(LValue, 'pt') or SameText(LValue, 'pt-PT') or SameText(LValue, 'pt-BR') then
    Exit('Portuguese');
  if SameText(LValue, 'Chinese') or SameText(LValue, 'zh') or SameText(LValue, 'zh-CN') or SameText(LValue, 'zh-TW') then
    Exit('Chinese');
  if SameText(LValue, 'Catalan') or SameText(LValue, 'ca') or SameText(LValue, 'ca-ES') then
    Exit('Catalan');

  Result := 'English';
end;

procedure TRpAuthManager.RegisterAuthListener(AListener: TRpAuthEvent);
begin
  FLock.Enter;
  try
    if FAuthListeners.IndexOf(AListener) < 0 then
      FAuthListeners.Add(AListener);
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.UnregisterAuthListener(AListener: TRpAuthEvent);
begin
  FLock.Enter;
  try
    FAuthListeners.Remove(AListener);
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.RegisterLogListener(AListener: TRpAuthLog);
begin
  FLock.Enter;
  try
    if FLogListeners.IndexOf(AListener) < 0 then
      FLogListeners.Add(AListener);
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.UnregisterLogListener(AListener: TRpAuthLog);
begin
  FLock.Enter;
  try
    FLogListeners.Remove(AListener);
  finally
    FLock.Leave;
  end;
end;

{$IF DEFINED(FPC) OR DEFINED(MSWINDOWS)}
// OAuth "state": an unpredictable value (CreateGUID uses the system random
// generator; Random was never seeded, so it repeated on every start) that the
// login page must send back unchanged, or the callback is rejected
function TRpAuthManager.NewOAuthState: string;
var
  LGuid: TGUID;
begin
  CreateGUID(LGuid);
  Result := GUIDToString(LGuid);
  Result := StringReplace(Result, '{', '', []);
  Result := StringReplace(Result, '}', '', []);
  Result := StringReplace(Result, '-', '', [rfReplaceAll]);
  FOAuthExpectedState := Result;
end;

function TRpAuthManager.OAuthStateMatches: Boolean;
begin
  Result := (FOAuthExpectedState <> '') and (FOAuthState = FOAuthExpectedState);
  if not Result then
    Log('OAuth: the state returned by the login page does not match the request, login rejected');
end;
{$IFEND}

{$IFDEF FPC}
// Loopback port for the OAuth redirect: a random one in the dynamic range that
// can really be opened (Windows reserves ranges of it for Hyper-V, WSL...)
function TRpAuthManager.PickLoopbackPort: Integer;
var
  I: Integer;
  LGuid: TGUID;
begin
  Result := 0;
  for I := 1 to 32 do
  begin
    CreateGUID(LGuid);
    Result := 49152 + Integer(LGuid.D1 mod 16384);
    if RpLoopbackPortAvailable(Result) then
      Exit;
  end;
  Log('Auth: no free loopback port found, trying ' + IntToStr(Result));
end;

// Called by RpWaitForLoopbackRequest once the port is listening
procedure TRpAuthManager.OpenPendingAuthUrl(Sender: TObject);
begin
  if not RpOpenUrlInBrowser(FPendingAuthUrl) then
    Log('Could not open the browser, open this URL: ' + FPendingAuthUrl);
end;

// Same flow as the Windows version below, with a portable loopback listener.
// The browser is opened once the listener exists (its redirect may be fast)
function TRpAuthManager.WaitForOAuthCallback(APort: Integer; const AAuthUrl: string): Boolean;
var
  LError: string;
begin
  FOAuthCode := '';
  FOAuthError := '';
  FOAuthState := '';
  FOAuthToken := '';
  FOAuthGotCallback := False;
  FPendingAuthUrl := AAuthUrl;
  Log('Loopback server listening on port ' + IntToStr(APort) + '...');
  if not RpWaitForLoopbackRequest(APort, 5 * 60 * 1000, HandleOAuthLoopbackRequest, LError,
    OpenPendingAuthUrl) then
    if LError <> '' then
      Log('Loopback server: ' + LError);
  Result := FOAuthGotCallback and ((FOAuthCode <> '') or (FOAuthToken <> '')) and
    OAuthStateMatches;
end;

procedure TRpAuthManager.HandleOAuthLoopbackRequest(const APath, AQuery: string;
  var AStatusCode: Integer; var AContentType, AResponseBody: string;
  var ADone: Boolean);
var
  LPairs: TStringList;
  I: Integer;
begin
  AStatusCode := 400;
  AResponseBody := '';
  if AQuery = '' then
    Exit;
  LPairs := TStringList.Create;
  try
    LPairs.Delimiter := '&';
    LPairs.StrictDelimiter := True;
    LPairs.DelimitedText := AQuery;
    FOAuthCode := '';
    FOAuthError := '';
    FOAuthState := '';
    FOAuthToken := '';
    for I := 0 to LPairs.Count - 1 do
    begin
      if SameText(LPairs.Names[I], 'code') then
        FOAuthCode := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[I])
      else if SameText(LPairs.Names[I], 'token') then
        FOAuthToken := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[I])
      else if SameText(LPairs.Names[I], 'state') then
        FOAuthState := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[I])
      else if SameText(LPairs.Names[I], 'error') then
        FOAuthError := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[I]);
    end;
  finally
    LPairs.Free;
  end;
  if ((FOAuthCode <> '') or (FOAuthToken <> '')) and (FOAuthError = '') and
    (FOAuthState <> FOAuthExpectedState) then
    FOAuthError := 'The response does not belong to this login request (state)';
  if (FOAuthCode <> '') or (FOAuthToken <> '') or (FOAuthError <> '') then
  begin
    FOAuthGotCallback := True;
    ADone := True;
    AStatusCode := 200;
    AContentType := 'text/html; charset=utf-8';
    if FOAuthError <> '' then
      AResponseBody := '<html><body><h1>Login failed</h1><p>' +
        TNetEncoding.HTML.Encode(FOAuthError) + '</p></body></html>'
    else
      AResponseBody := '<html><body><h1>Login successful!</h1><p>You can close this window.</p>' +
        '<script>window.close();</script></body></html>';
  end;
end;
{$ELSE}
{$IFDEF MSWINDOWS}
// Loopback port for the OAuth redirect: a random one in the dynamic range that
// can really be opened (Windows reserves ranges of it for Hyper-V, WSL...).
// WinSock is already started by the caller
function TRpAuthManager.PickLoopbackPort: Integer;
var
  I: Integer;
  LGuid: TGUID;
  LSocket: TSocket;
  LAddr: sockaddr_in;
begin
  for I := 1 to 32 do
  begin
    CreateGUID(LGuid);
    Result := 49152 + Integer(LGuid.D1 mod 16384);
    LSocket := Winapi.WinSock.socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if LSocket = INVALID_SOCKET then
      Exit;
    try
      FillChar(LAddr, SizeOf(LAddr), 0);
      LAddr.sin_family := AF_INET;
      LAddr.sin_addr.S_addr := htonl(INADDR_LOOPBACK);
      LAddr.sin_port := htons(Result);
      if bind(LSocket, TSockAddr(LAddr), SizeOf(LAddr)) <> SOCKET_ERROR then
        Exit;
    finally
      closesocket(LSocket);
    end;
  end;
  Log('Auth: no free loopback port found, trying ' + IntToStr(Result));
end;

// The browser is opened once the loopback socket listens: its redirect could
// otherwise arrive before the listener exists and be refused
function TRpAuthManager.WaitForOAuthCallback(APort: Integer; const AAuthUrl: string): Boolean;
var
  LListenSocket, LClientSocket: TSocket;
  LAddr: sockaddr_in;
  LAddrLen: Integer;
  LStartTime: TDateTime;
  LFDSet: TFDSet;
  LTimeout: TTimeVal;
  LBuf: array[0..4095] of AnsiChar;
  LBytesRead: Integer;
  LRequest, LQueryString, LResponseHtml: string;
  LPosQ, LPosSpace, i: Integer;
  LPairs: TStringList;
begin
  Result := False;
  FOAuthCode := '';
  FOAuthError := '';
  FOAuthState := '';
  FOAuthToken := '';
  FOAuthGotCallback := False;

  LListenSocket := Winapi.WinSock.socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  if LListenSocket = INVALID_SOCKET then Exit;
  try
    FillChar(LAddr, SizeOf(LAddr), 0);
    LAddr.sin_family := AF_INET;
    LAddr.sin_addr.S_addr := htonl(INADDR_LOOPBACK);
    LAddr.sin_port := htons(APort);

    Log('Loopback server listening on port ' + IntToStr(APort) + '...');
    if (bind(LListenSocket, TSockAddr(LAddr), SizeOf(LAddr)) = SOCKET_ERROR) or
      (listen(LListenSocket, 1) = SOCKET_ERROR) then
    begin
      Log('Loopback server: cannot listen on port ' + IntToStr(APort));
      Exit;
    end;
    ShellExecute(0, 'open', PChar(AAuthUrl), nil, nil, SW_SHOWNORMAL);

    LStartTime := Now;
    while (not FOAuthGotCallback) and ((Now - LStartTime) < (5 / 24 / 60)) do
    begin
      FD_ZERO(LFDSet);
      FD_SET(LListenSocket, LFDSet);
      LTimeout.tv_sec := 0;
      LTimeout.tv_usec := 200000;

      if select(0, @LFDSet, nil, nil, @LTimeout) > 0 then
      begin
        LAddrLen := SizeOf(LAddr);
        LClientSocket := accept(LListenSocket, PSockAddr(@LAddr), @LAddrLen);
        if LClientSocket <> INVALID_SOCKET then
        try
          LBytesRead := recv(LClientSocket, LBuf[0], SizeOf(LBuf) - 1, 0);
          if LBytesRead > 0 then
          begin
            LBuf[LBytesRead] := #0;
            LRequest := string(PAnsiChar(@LBuf[0]));

            if Pos('/favicon.ico', LRequest) > 0 then
            begin
              LResponseHtml := 'HTTP/1.1 404 Not Found'#13#10'Content-Length: 0'#13#10#13#10;
              send(LClientSocket, PAnsiChar(AnsiString(LResponseHtml))^, Length(AnsiString(LResponseHtml)), 0);
            end
            else
            begin
              LPosQ := Pos('?', LRequest);
            if LPosQ > 0 then
            begin
              LPosSpace := Pos(' ', LRequest, LPosQ);
              if LPosSpace = 0 then LPosSpace := Length(LRequest) + 1;
              LQueryString := Copy(LRequest, LPosQ + 1, LPosSpace - LPosQ - 1);

              LPairs := TStringList.Create;
              try
                LPairs.Delimiter := '&';
                LPairs.StrictDelimiter := True;
                LPairs.DelimitedText := LQueryString;
                FOAuthCode := '';
                FOAuthError := '';
                FOAuthState := '';
                FOAuthToken := '';
                for i := 0 to LPairs.Count - 1 do
                begin
                  if SameText(LPairs.Names[i], 'code') then
                    Self.FOAuthCode := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[i])
                  else if SameText(LPairs.Names[i], 'token') then
                    Self.FOAuthToken := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[i])
                  else if SameText(LPairs.Names[i], 'state') then
                    Self.FOAuthState := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[i])
                  else if SameText(LPairs.Names[i], 'error') then
                    Self.FOAuthError := TNetEncoding.URL.Decode(LPairs.ValueFromIndex[i]);
                end;
              finally
                LPairs.Free;
              end;
              if ((FOAuthCode <> '') or (FOAuthToken <> '')) and (FOAuthError = '') and
                (FOAuthState <> FOAuthExpectedState) then
                FOAuthError := 'The response does not belong to this login request (state)';

              if (FOAuthCode <> '') or (FOAuthToken <> '') or (FOAuthError <> '') then
              begin
                FOAuthGotCallback := True;
                if FOAuthError <> '' then
                  LResponseHtml := '<html><body><h1>Login failed</h1><p>' + FOAuthError + '</p></body></html>'
                else
                  LResponseHtml := '<html><body><h1>Login successful!</h1><p>You can close this window.</p><script>window.close();</script></body></html>';
                
                LResponseHtml := 'HTTP/1.1 200 OK'#13#10 +
                  'Content-Type: text/html; charset=utf-8'#13#10 +
                  'Content-Length: ' + IntToStr(Length(UTF8Encode(LResponseHtml))) + #13#10 +
                  'Connection: close'#13#10#13#10 +
                  LResponseHtml;
                send(LClientSocket, PAnsiChar(AnsiString(LResponseHtml))^, Length(AnsiString(LResponseHtml)), 0);
              end;
            end;
          end;
        end; // end else begin at 452
      finally
          closesocket(LClientSocket);
        end;
      end;
    end; // end while
    Result := FOAuthGotCallback and ((FOAuthCode <> '') or (FOAuthToken <> '')) and
      OAuthStateMatches;
  finally
    closesocket(LListenSocket);
  end;
end;
{$ENDIF}
{$ENDIF}

{$IFDEF FPC}
{$IFNDEF MSWINDOWS}
// The two code exchanges below only use HTTP, so FPC compiles them on every
// platform (Delphi only offers the OAuth login on Windows). MSWINDOWS is
// defined just around them and removed right after.
{$DEFINE MSWINDOWS}
{$DEFINE RPAUTHOAUTHALLPLATFORMS}
{$ENDIF}
{$ENDIF}
{$IFDEF MSWINDOWS}
function TRpAuthManager.ExchangeGoogleCode(const ACode, ARedirectUri: string): Boolean;
{$IFDEF FIREDAC}
var
  LHttpClient: TNetHTTPClient;
  LRequest: TJSONObject;
  LSourceStream: TStringStream;
  LResponse: IHTTPResponse;
  LResponseJson: TJSONObject;
  LValue: TJSONValue;
begin
  Result := False;
  LHttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(LHttpClient);
    LRequest := TJSONObject.Create;
    try
      LRequest.AddPair('code', ACode);
      LRequest.AddPair('redirectUri', ARedirectUri);
      LRequest.AddPair('installId', GetInstallId);
      LSourceStream := TStringStream.Create(LRequest.ToJSON, TEncoding.UTF8);
      try
        LHttpClient.ContentType := 'application/json';
        Log('Step 1: Sending Google Authorization Code to Hub API...');
        try
          if GetInstallId <> '' then
            LHttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
          // All API calls use the global HUB_API_URL from rptypes
          LResponse := LHttpClient.Post(HUB_API_URL + '/api/Login/google', LSourceStream, TStream(nil));
          Log('Hub API Response Code: ' + IntToStr(LResponse.StatusCode));
          if (LResponse.StatusCode >= 200) and (LResponse.StatusCode < 300) then
          begin
            Log('Hub API accepted Google login.');
            LResponseJson := TJSONObject.ParseJSONValue(LResponse.ContentAsString) as TJSONObject;
            if LResponseJson <> nil then
            try
              LValue := LResponseJson.GetValue('token');
              if LValue = nil then LValue := LResponseJson.GetValue('Token');
              if LValue <> nil then
                SetToken(LValue.Value);

              LValue := LResponseJson.GetValue('profile');
              if LValue = nil then LValue := LResponseJson.GetValue('Profile');
              if (LValue <> nil) and (LValue is TJSONObject) then
                ParseProfile(LValue as TJSONObject);

              LValue := LResponseJson.GetValue('tiers');
              if LValue = nil then LValue := LResponseJson.GetValue('Tiers');
              if (LValue <> nil) and (LValue is TJSONArray) then
                ParseTiers(LValue as TJSONArray);

              SetIsLoggedIn(GetToken <> '');
              CheckStatus;
              Result := GetToken <> '';
              if Result then SaveConfig;
            finally
              LResponseJson.Free;
            end;
          end
          else
            Log('Hub API Hub Error: ' + LResponse.ContentAsString);
        except
          on E: Exception do
            Log('HTTP Hub Exception (' + E.ClassName + '): ' + E.Message);
        end;
      finally
        LSourceStream.Free;
      end;
    finally
      LRequest.Free;
    end;
  finally
    LHttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}
{$ENDIF}

{$IFDEF MSWINDOWS}
function TRpAuthManager.ExchangeMicrosoftCode(const ACode, ARedirectUri: string): Boolean;
{$IFDEF FIREDAC}
var
  LHttpClient: TNetHTTPClient;
  LRequest: TJSONObject;
  LSourceStream: TStringStream;
  LResponse: IHTTPResponse;
  LResponseJson: TJSONObject;
  LValue: TJSONValue;
  LAccessToken: string;
begin
  Result := False;
  LAccessToken := '';
  LHttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(LHttpClient);
    Log('Step 1: Requesting Microsoft Access Token...');
    LSourceStream := TStringStream.Create(
      'client_id=' + TURLEncoding.URL.Encode('bc88d289-ded3-4389-a62b-2f12ad635dac') +
      '&code=' + TURLEncoding.URL.Encode(ACode) +
      '&redirect_uri=' + TURLEncoding.URL.Encode(ARedirectUri) +
      '&grant_type=authorization_code',
      TEncoding.UTF8);
    try
      LHttpClient.ContentType := 'application/x-www-form-urlencoded';
      if GetInstallId <> '' then
        LHttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
      LResponse := LHttpClient.Post('https://login.microsoftonline.com/common/oauth2/v2.0/token', LSourceStream);
      if LResponse.StatusCode = 200 then
      begin
        Log('Microsoft token received.');
        LResponseJson := TJSONObject.ParseJSONValue(LResponse.ContentAsString) as TJSONObject;
        if LResponseJson <> nil then
        try
          LValue := LResponseJson.GetValue('access_token');
          if LValue <> nil then LAccessToken := LValue.Value;
        finally
          LResponseJson.Free;
        end;
      end;
    finally
      LSourceStream.Free;
    end;

    if LAccessToken = '' then Exit;

    Log('Step 2: Sending Microsoft Access Token to Hub API...');
    LRequest := TJSONObject.Create;
    try
      LRequest.AddPair('microsoftCode', LAccessToken);
      LRequest.AddPair('installId', GetInstallId);
      LSourceStream := TStringStream.Create(LRequest.ToJSON, TEncoding.UTF8);
      try
        LHttpClient.ContentType := 'application/json';
        if GetInstallId <> '' then
          LHttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
        Log('Step 2: Sending Microsoft Access Token to Hub API...');
        try
          LResponse := LHttpClient.Post(HUB_API_URL + '/api/Login/microsoft', LSourceStream, TStream(nil));
          Log('Hub API Response Code: ' + IntToStr(LResponse.StatusCode));
          if (LResponse.StatusCode >= 200) and (LResponse.StatusCode < 300) then
          begin
            Log('Hub API accepted Microsoft login.');
            LResponseJson := TJSONObject.ParseJSONValue(LResponse.ContentAsString) as TJSONObject;
            if LResponseJson <> nil then
            try
              LValue := LResponseJson.GetValue('token');
              if LValue = nil then LValue := LResponseJson.GetValue('Token');
              if LValue <> nil then SetToken(LValue.Value);

              LValue := LResponseJson.GetValue('profile');
              if LValue = nil then LValue := LResponseJson.GetValue('Profile');
              if (LValue <> nil) and (LValue is TJSONObject) then
                ParseProfile(LValue as TJSONObject);

              LValue := LResponseJson.GetValue('tiers');
              if LValue = nil then LValue := LResponseJson.GetValue('Tiers');
              if (LValue <> nil) and (LValue is TJSONArray) then
                ParseTiers(LValue as TJSONArray);

              SetIsLoggedIn(GetToken <> '');
              CheckStatus;
              Result := GetToken <> '';
              if Result then SaveConfig;
            finally
              LResponseJson.Free;
            end;
          end
          else
            Log('Hub API Hub Error: ' + LResponse.ContentAsString);
        except
          on E: Exception do
            Log('HTTP Hub Exception (' + E.ClassName + '): ' + E.Message);
        end;
      finally
        LSourceStream.Free;
      end;
    finally
      LRequest.Free;
    end;
  finally
    LHttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}
{$ENDIF}
{$IFDEF FPC}
{$IFDEF RPAUTHOAUTHALLPLATFORMS}
{$UNDEF MSWINDOWS}
{$UNDEF RPAUTHOAUTHALLPLATFORMS}
{$ENDIF}
{$ENDIF}

{$IFDEF FPC}
// Same flow as the Windows version below: the browser is opened with
// ShellExecute or xdg-open and the redirect is received on 127.0.0.1
function TRpAuthManager.LoginGoogle: Boolean;
const
  GOOGLE_CLIENT_ID = '446365228848-pn415lkvsetqa7v7fi7ftg96m61ccl5p.apps.googleusercontent.com';
var
  LPort: Integer;
  LRedirectUri, LState, LAuthUrl: string;
begin
  Result := False;
  LPort := PickLoopbackPort;
  LRedirectUri := 'http://localhost:' + IntToStr(LPort) + '/';
  Log('Auth: Port=' + IntToStr(LPort) + ' RedirectUri=' + LRedirectUri);
  LState := NewOAuthState;
  LAuthUrl := 'https://accounts.google.com/o/oauth2/v2/auth?response_type=code&scope=openid%20profile%20email&redirect_uri=' + TURLEncoding.URL.Encode(LRedirectUri) + '&client_id=' + GOOGLE_CLIENT_ID + '&state=' + LState;
  if WaitForOAuthCallback(LPort, LAuthUrl) then Result := ExchangeGoogleCode(FOAuthCode, LRedirectUri);
end;

function TRpAuthManager.LoginMicrosoft: Boolean;
const
  MS_CLIENT_ID = 'bc88d289-ded3-4389-a62b-2f12ad635dac';
var
  LPort: Integer;
  LRedirectUri, LState, LAuthUrl: string;
begin
  Result := False;
  LPort := PickLoopbackPort;
  LRedirectUri := 'http://localhost:' + IntToStr(LPort) + '/';
  Log('Auth: Port=' + IntToStr(LPort) + ' RedirectUri=' + LRedirectUri);
  LState := NewOAuthState;
  LAuthUrl := 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize?response_type=code&scope=openid%20profile%20email%20user.read&redirect_uri=' + TURLEncoding.URL.Encode(LRedirectUri) + '&client_id=' + MS_CLIENT_ID + '&state=' + LState;
  if WaitForOAuthCallback(LPort, LAuthUrl) then Result := ExchangeMicrosoftCode(FOAuthCode, LRedirectUri);
end;
{$ELSE}
function TRpAuthManager.LoginGoogle: Boolean;
{$IFDEF MSWINDOWS}
const
  GOOGLE_CLIENT_ID = '446365228848-pn415lkvsetqa7v7fi7ftg96m61ccl5p.apps.googleusercontent.com';
var
  LPort: Integer;
  LRedirectUri, LState, LAuthUrl: string;
  LWSAData: TWSAData;
begin
  Result := False;
  if WSAStartup(MakeWord(2, 2), LWSAData) <> 0 then Exit;
  try
    LPort := PickLoopbackPort;
    LRedirectUri := 'http://localhost:' + IntToStr(LPort) + '/';
    Log('Auth: Port=' + IntToStr(LPort) + ' RedirectUri=' + LRedirectUri);
    LState := NewOAuthState;
    LAuthUrl := 'https://accounts.google.com/o/oauth2/v2/auth?response_type=code&scope=openid%20profile%20email&redirect_uri=' + TURLEncoding.URL.Encode(LRedirectUri) + '&client_id=' + GOOGLE_CLIENT_ID + '&state=' + LState;
    if WaitForOAuthCallback(LPort, LAuthUrl) then Result := ExchangeGoogleCode(FOAuthCode, LRedirectUri);
  finally
    WSACleanup;
  end;
end;
{$ELSE}
begin
  Result := False;
  Log('Google OAuth login is not supported on this platform.');
end;
{$ENDIF}

function TRpAuthManager.LoginMicrosoft: Boolean;
{$IFDEF MSWINDOWS}
const
  MS_CLIENT_ID = 'bc88d289-ded3-4389-a62b-2f12ad635dac';
var
  LPort: Integer;
  LRedirectUri, LState, LAuthUrl: string;
  LWSAData: TWSAData;
begin
  Result := False;
  if WSAStartup(MakeWord(2, 2), LWSAData) <> 0 then Exit;
  try
    LPort := PickLoopbackPort;
    LRedirectUri := 'http://localhost:' + IntToStr(LPort) + '/';
    Log('Auth: Port=' + IntToStr(LPort) + ' RedirectUri=' + LRedirectUri);
    LState := NewOAuthState;
    LAuthUrl := 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize?response_type=code&scope=openid%20profile%20email%20user.read&redirect_uri=' + TURLEncoding.URL.Encode(LRedirectUri) + '&client_id=' + MS_CLIENT_ID + '&state=' + LState;
    if WaitForOAuthCallback(LPort, LAuthUrl) then Result := ExchangeMicrosoftCode(FOAuthCode, LRedirectUri);
  finally
    WSACleanup;
  end;
end;
{$ELSE}
begin
  Result := False;
  Log('Microsoft OAuth login is not supported on this platform.');
end;
{$ENDIF}
{$ENDIF}
// A query value with everything but the unreserved characters of RFC 3986
// percent-encoded: the '?', '=', '&' and ':' of a return address stay in it
function RpEncodeQueryValue(const AValue: string): string;
var
  LUtf8: UTF8String;
  I: Integer;
  B: Byte;
begin
  Result := '';
  LUtf8 := UTF8Encode(AValue);
  for I := 1 to Length(LUtf8) do
  begin
    B := Ord(LUtf8[I]);
    if B in [Ord('A')..Ord('Z'), Ord('a')..Ord('z'), Ord('0')..Ord('9'),
      Ord('-'), Ord('_'), Ord('.'), Ord('~')] then
      Result := Result + Char(B)
    else
      Result := Result + '%' + IntToHex(B, 2);
  end;
end;

function TRpAuthManager.ApiLoginRefusal(const AUrl: string): string;
var
  LClient: TNetHTTPClient;
  LResponse: IHTTPResponse;
begin
  LClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(LClient);
    LClient.HandleRedirects := False;
    try
      LResponse := LClient.Get(AUrl);
      if (LResponse.StatusCode >= 300) and (LResponse.StatusCode < 400) then
        Result := ''
      else
      begin
        Result := Trim(LResponse.ContentAsString);
        if Result = '' then
          Result := 'HTTP ' + IntToStr(LResponse.StatusCode);
      end;
    except
      on E: Exception do
        Result := E.Message;
    end;
  finally
    LClient.Free;
  end;
end;

function TRpAuthManager.LoginWithApiToken(const AToken: string): Boolean;
begin
  SetToken(AToken);
  SetIsLoggedIn(GetToken <> '');
  // The profile and tiers of the new session (a token the API refuses logs out)
  CheckStatus;
  Result := GetToken <> '';
  if Result then
    SaveConfig;
end;

// SIGN IN WITH APPLE (15-10-2026), as the WPF and Avalonia designers do: the
// browser opens api/login/apple/web, Apple answers the API with a form POST
// and the API sends the browser to the return address of this program with
// its token (or an error). The state goes in that address: the API keeps its
// query and adds token=, email= or error= to it.
function TRpAuthManager.LoginApple: Boolean;
{$IF DEFINED(FPC) OR DEFINED(MSWINDOWS)}
var
  LPort: Integer;
  LReturnUrl, LLoginUrl: string;
{$IFNDEF FPC}
  LWSAData: TWSAData;
{$ENDIF}
begin
  Result := False;
  FLastLoginError := '';
{$IFNDEF FPC}
  if WSAStartup(MakeWord(2, 2), LWSAData) <> 0 then Exit;
  try
{$ENDIF}
    LPort := PickLoopbackPort;
    LReturnUrl := 'http://127.0.0.1:' + IntToStr(LPort) + '/?state=' + NewOAuthState;
    LLoginUrl := HUB_API_URL + '/api/login/apple/web?returnUrl=' +
      RpEncodeQueryValue(LReturnUrl) + '&installId=' + RpEncodeQueryValue(GetInstallId);
    Log('Auth: Apple, return address ' + LReturnUrl);
    // Asked first, without following its redirect: a server where Sign in
    // with Apple is not configured says so at once, instead of leaving the
    // browser on an error page while this program waits
    FLastLoginError := ApiLoginRefusal(LLoginUrl);
    if FLastLoginError <> '' then
    begin
      Log('Sign in with Apple is not available: ' + FLastLoginError);
      Exit;
    end;
    if WaitForOAuthCallback(LPort, LLoginUrl) then
      Result := LoginWithApiToken(FOAuthToken)
    else
      FLastLoginError := FOAuthError;
{$IFNDEF FPC}
  finally
    WSACleanup;
  end;
{$ENDIF}
end;
{$ELSE}
begin
  Result := False;
  Log('Sign in with Apple is not supported on this platform.');
end;
{$IFEND}

function TRpAuthManager.RefreshTiers: Boolean;
{$IFDEF FIREDAC}
var
  HttpClient: TNetHTTPClient;
  Response: IHTTPResponse;
  ResponseJsonValue: TJSONValue;
begin
  Result := False;
  HttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(HttpClient);
    try
      if GetToken <> '' then
        HttpClient.CustomHeaders['Authorization'] := 'Bearer ' + GetToken;
      if GetInstallId <> '' then
        HttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
      Response := HttpClient.Get(HUB_API_URL + '/api/Tiers');
      Log('Hub API Response Code (Tiers): ' + IntToStr(Response.StatusCode));
      if Response.StatusCode = 200 then
      begin
        ResponseJsonValue := TJSONObject.ParseJSONValue(Response.ContentAsString);
        if (ResponseJsonValue <> nil) and (ResponseJsonValue is TJSONArray) then
        begin
          ParseTiers(TJSONArray(ResponseJsonValue));
          Result := True;
        end;
        if ResponseJsonValue <> nil then ResponseJsonValue.Free;
      end;
    except
      on E: Exception do
        Log('HTTP Hub Exception (Tiers): ' + E.Message);
    end;
  finally
    HttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function TRpAuthManager.GetCheckoutUrl(ATierId: Int64; AIsYearly: Boolean): string;
{$IFDEF FIREDAC}
var
  HttpClient: TNetHTTPClient;
  RequestBody: TJSONObject;
  SourceStream: TStringStream;
  Response: IHTTPResponse;
begin
  Result := '';
  HttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(HttpClient);
    if GetToken <> '' then HttpClient.CustomHeaders['Authorization'] := 'Bearer ' + GetToken;
    RequestBody := TJSONObject.Create;
    RequestBody.AddPair('tierId', TJSONNumber.Create(ATierId));
    RequestBody.AddPair('isYearly', TJSONBool.Create(AIsYearly));
    RequestBody.AddPair('userEmail', GetProfile.Email);
    SourceStream := TStringStream.Create(RequestBody.ToJSON, TEncoding.UTF8);
    try
      HttpClient.ContentType := 'application/json';
      if GetInstallId <> '' then
        HttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
      try
        Response := HttpClient.Post(HUB_API_URL + '/api/stripe/subscribe', SourceStream, TStream(nil));
        Log('Hub API Response Code (Stripe): ' + IntToStr(Response.StatusCode));
        if Response.StatusCode = 200 then Result := Response.ContentAsString;
      except
        on E: Exception do
          Log('HTTP Hub Exception (Stripe): ' + E.Message);
      end;
    finally
      SourceStream.Free;
      RequestBody.Free;
    end;
  finally
    HttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := '';
end;
{$ENDIF}

function TRpAuthManager.GetPortalUrl: string;
{$IFDEF FIREDAC}
var
  HttpClient: TNetHTTPClient;
  Response: IHTTPResponse;
begin
  Result := '';
  HttpClient := TNetHTTPClient.Create(nil);
  try
    ConfigureDebugHttpClient(HttpClient);
    if GetToken <> '' then HttpClient.CustomHeaders['Authorization'] := 'Bearer ' + GetToken;
    if GetInstallId <> '' then HttpClient.CustomHeaders['X-Reportman-WebInstallId'] := GetInstallId;
    try
      Response := HttpClient.Post(HUB_API_URL + '/api/stripe/portal', TStream(nil), TStream(nil));
      Log('Hub API Response Code (Portal): ' + IntToStr(Response.StatusCode));
      if Response.StatusCode = 200 then Result := Response.ContentAsString;
    except
      on E: Exception do
        Log('HTTP Hub Exception (Portal): ' + E.Message);
    end;
  finally
    HttpClient.Free;
  end;
end;
{$ELSE}
begin
  Result := '';
end;
{$ENDIF}

procedure TRpAuthManager.OpenUrl(const AUrl: string);
begin
{$IFDEF FPC}
  if AUrl <> '' then
    if not RpOpenUrlInBrowser(AUrl) then
      Log('Could not open the browser: ' + AUrl);
{$ELSE}
{$IFDEF MSWINDOWS}
  if AUrl <> '' then ShellExecute(0, 'open', PChar(AUrl), nil, nil, SW_SHOWNORMAL);
{$ELSE}
  if AUrl <> '' then
    Log('OpenUrl is not supported on this platform: '+AUrl);
{$ENDIF}
{$ENDIF}
end;

function TRpAuthManager.AgentDownloadUrl: string;
var
  LLanguage, LCode: string;
begin
  LLanguage := GetAILanguage;
  if SameText(LLanguage, 'Spanish') then
    LCode := 'es'
  else if SameText(LLanguage, 'Italian') then
    LCode := 'it'
  else if SameText(LLanguage, 'French') then
    LCode := 'fr'
  else if SameText(LLanguage, 'German') then
    LCode := 'de'
  else if SameText(LLanguage, 'Portuguese') then
    LCode := 'pt'
  else if SameText(LLanguage, 'Chinese') then
    LCode := 'zh'
  else if SameText(LLanguage, 'Catalan') then
    LCode := 'ca'
  else
    LCode := '';
  // English has no language folder
  if LCode = '' then
    Result := 'https://ai.reportman.es/download'
  else
    Result := 'https://ai.reportman.es/' + LCode + '/download';
end;

procedure TRpAuthManager.OpenAgentDownloadPage;
begin
  OpenUrl(AgentDownloadUrl);
end;

function TRpAuthManager.GetConfigFileName: string;
var
  LPath: string;
begin
  LPath := GetEnvironmentVariable('LOCALAPPDATA');
  if LPath = '' then LPath := TPath.GetHomePath;
  LPath := TPath.Combine(LPath, 'Reportman');
  if not TDirectory.Exists(LPath) then
    TDirectory.CreateDirectory(LPath);
  Result := TPath.Combine(LPath, 'reportman_auth.ini');
end;

procedure TRpAuthManager.SaveConfig;
var
  LIni: TIniFile;
begin
  // Under the lock: a consistent copy of the session and one writer of the
  // file at a time (the workers save it after an answer)
  FLock.Enter;
  try
    LIni := TIniFile.Create(GetConfigFileName);
    try
      LIni.WriteString('Auth', 'Token', FToken);
      LIni.WriteString('Auth', 'InstallId', FInstallId);

      LIni.WriteString('Profile', 'UserId', IntToStr(FProfile.UserId));
      LIni.WriteString('Profile', 'Email', FProfile.Email);
      LIni.WriteString('Profile', 'UserName', FProfile.UserName);
      LIni.WriteString('Profile', 'AvatarUrl', FProfile.AvatarUrl);
      LIni.WriteInteger('Profile', 'AccountType', FProfile.AccountType);
      LIni.WriteString('Profile', 'TierId', IntToStr(FProfile.TierId));
      LIni.WriteString('Profile', 'TierName', FProfile.TierName);
      LIni.WriteString('Profile', 'DailyMax', IntToStr(FProfile.DailyMax));
      LIni.WriteString('Profile', 'DailyConsumed', IntToStr(FProfile.DailyConsumed));
      LIni.WriteString('Profile', 'FreeInitial', IntToStr(FProfile.FreeInitial));
      LIni.WriteString('Profile', 'FreeRemaining', IntToStr(FProfile.FreeRemaining));
      LIni.WriteString('Profile', 'Credits', IntToStr(FProfile.Credits));
      LIni.WriteBool('Preferences', 'AIEnabled', FAIEnabled);
      LIni.WriteString('Preferences', 'AILanguage', FAILanguage);
      LIni.UpdateFile;
    finally
      LIni.Free;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.LoadConfig;
var
  LIni: TIniFile;
begin
  FLock.Enter;
  try
    LIni := TIniFile.Create(GetConfigFileName);
    try
      FToken := LIni.ReadString('Auth', 'Token', '');
      FInstallId := LIni.ReadString('Auth', 'InstallId', FInstallId);

      FProfile.UserId := StrToInt64Def(LIni.ReadString('Profile', 'UserId', '0'), 0);
      FProfile.Email := LIni.ReadString('Profile', 'Email', '');
      FProfile.UserName := LIni.ReadString('Profile', 'UserName', '');
      FProfile.AvatarUrl := LIni.ReadString('Profile', 'AvatarUrl', '');
      FProfile.AccountType := LIni.ReadInteger('Profile', 'AccountType', 0);
      FProfile.TierId := StrToInt64Def(LIni.ReadString('Profile', 'TierId', '1'), 1);
      FProfile.TierName := LIni.ReadString('Profile', 'TierName', 'Guest');
      FProfile.DailyMax := StrToInt64Def(LIni.ReadString('Profile', 'DailyMax', '0'), 0);
      FProfile.DailyConsumed := StrToInt64Def(LIni.ReadString('Profile', 'DailyConsumed', '0'), 0);
      FProfile.FreeInitial := StrToInt64Def(LIni.ReadString('Profile', 'FreeInitial', '0'), 0);
      FProfile.FreeRemaining := StrToInt64Def(LIni.ReadString('Profile', 'FreeRemaining', '0'), 0);
      FProfile.Credits := StrToInt64Def(LIni.ReadString('Profile', 'Credits', '0'), 0);
      FAIEnabled := LIni.ReadBool('Preferences', 'AIEnabled', True);
      FAILanguage := NormalizeAILanguageValue(
        LIni.ReadString('Preferences', 'AILanguage', FAILanguage));

      FIsLoggedIn := FToken <> '';
    finally
      LIni.Free;
    end;
  finally
    FLock.Leave;
  end;
  // Do not touch the network while constructing the singleton.
  // UI code triggers status refresh explicitly after the dialog is visible.
  if GetIsLoggedIn then
    Log('LoadConfig: deferred CheckStatus until explicit background refresh.');
end;

const
  CSchemaAISection = 'SchemaAI';

function NormalizeSchemaTier(const AValue: string): string;
begin
  if SameText(Trim(AValue), 'Standard') then
    Result := 'Standard'
  else if SameText(Trim(AValue), 'LocalAgent') then
    Result := 'LocalAgent'
  else
    Result := 'Precision';
end;

function NormalizeSchemaMode(const AValue: string): string;
begin
  if SameText(Trim(AValue), 'Reasoning') then
    Result := 'Reasoning'
  else
    Result := 'Fast';
end;

procedure TRpAuthManager.GetSchemaAI(out ATier, AMode: string;
  out AAgentAiId: Int64);
var
  LEfforts: string;
  LIni: TIniFile;
begin
  FLock.Enter;
  try
    LIni := TIniFile.Create(GetConfigFileName);
    try
      ATier := NormalizeSchemaTier(LIni.ReadString(CSchemaAISection, 'Tier', 'Precision'));
      AMode := NormalizeSchemaMode(LIni.ReadString(CSchemaAISection, 'Mode', 'Fast'));
      LEfforts := Trim(LIni.ReadString(CSchemaAISection, 'ReasoningEfforts', ''));
      if LEfforts <> '' then
        AMode := AMode + ';' + LEfforts;
      AAgentAiId := StrToInt64Def(LIni.ReadString(CSchemaAISection, 'AgentAiId', '0'), 0);
    finally
      LIni.Free;
    end;
  finally
    FLock.Leave;
  end;
  if ATier <> 'LocalAgent' then
    AAgentAiId := 0;
end;

procedure TRpAuthManager.SetSchemaAI(const ATier, AMode: string;
  AAgentAiId: Int64);
var
  LIni: TIniFile;
  LPos: Integer;
  LTier: string;
begin
  LTier := NormalizeSchemaTier(ATier);
  LPos := Pos(';', AMode);
  if LTier <> 'LocalAgent' then
    AAgentAiId := 0;
  FLock.Enter;
  try
    LIni := TIniFile.Create(GetConfigFileName);
    try
      LIni.WriteString(CSchemaAISection, 'Tier', LTier);
      if LPos > 0 then
      begin
        LIni.WriteString(CSchemaAISection, 'Mode', NormalizeSchemaMode(Copy(AMode, 1, LPos - 1)));
        LIni.WriteString(CSchemaAISection, 'ReasoningEfforts', Copy(AMode, LPos + 1, MaxInt));
      end
      else
        LIni.WriteString(CSchemaAISection, 'Mode', NormalizeSchemaMode(AMode));
      LIni.WriteString(CSchemaAISection, 'AgentAiId', IntToStr(AAgentAiId));
      LIni.UpdateFile;
    finally
      LIni.Free;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TRpAuthManager.ClearConfig;
var
  LIni: TIniFile;
begin
  FLock.Enter;
  try
    LIni := TIniFile.Create(GetConfigFileName);
    try
      LIni.EraseSection('Auth');
      LIni.EraseSection('Profile');
      LIni.WriteBool('Preferences', 'AIEnabled', FAIEnabled);
      LIni.WriteString('Preferences', 'AILanguage', FAILanguage);
      LIni.UpdateFile;
    finally
      LIni.Free;
    end;
  finally
    FLock.Leave;
  end;
end;

initialization
finalization
  if TRpAuthManager.FInstance <> nil then TRpAuthManager.FInstance.Free;
end.
