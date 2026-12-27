{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rpfrmaiselectionvcl                             }
{       AI Provider, Mode and Credit Gauge Frame        }
{                                                       }
{       Copyright (c) 1994-2025 Toni Martir             }
{       toni@reportman.es                               }
{                                                       }
{*******************************************************}

unit rpfrmaiselectionvcl;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, CommCtrl, System.JSON,
  rpauthmanager, rpchatmodernstyle, rpmdconsts, rpreportdesignercontracts;

  const
    CRpStartupNetworkDelayMs = 0;

type

  TRpProgressTokenEntry = class(TObject)
  public
    ProgressId: string;
    InputTokens: Integer;
    OutputTokens: Integer;
    PrefillPercent: Integer;
    RowLabel: TLabel;
    destructor Destroy; override;
  end;

  // Mirrors Desktop NLToSQLProvider: Standard, Precision, Agent
  TRpAITierType = (rpaitStandard, rpaitPrecision, rpaitAgent);

  TAgentEndpointInfo = record
    Id: Int64;
    AgentSecret: string;
    DisplayName: string;
    IsOnline: Boolean;
    // The reasoning levels of its model, separated by commas, and its own one
    Levels: string;
    DefaultLevel: string;
  end;

  // Shared by the frame and the threads that load the agents: cancelled
  // when the frame is destroyed, so a late answer never touches it
  IRpAISelectionGuard = interface
    ['{6D3F2B1A-8C4E-4F7A-9B2D-1E5C7A9F3B60}']
    function IsCancelled: Boolean;
    procedure Invalidate;
  end;

  TFRpAISelectionVCL = class(TFrame)
    PAI: TPanel;
    PNonInference: TPanel;
    GridAI: TGridPanel;
    PProviderHost: TPanel;
    PModeHost: TPanel;
    ComboAIProvider: TComboBox;
    ComboAIMode: TComboBox;
    PInferenceProgress: TPanel;
    GridInference: TGridPanel;
    BStopInference: TButton;
    PTokensHost: TPanel;
    LTokensInfo: TLabel;
    PProgressHost: TPanel;
    PGaugeHost: TPanel;
    PaintBoxGauge: TPaintBox;
    PaintBoxProgress: TPaintBox;
    SpinnerTimer: TTimer;
    procedure PaintBoxGaugePaint(Sender: TObject);
    procedure PaintBoxProgressPaint(Sender: TObject);
    procedure ComboAIModeChange(Sender: TObject);
    procedure ComboAIProviderChange(Sender: TObject);
    procedure BStopInferenceClick(Sender: TObject);
    procedure SpinnerTimerTimer(Sender: TObject);
  private
    FGaugeValue: Double; // 0.0 to 1.0
    FSpinnerAngle: Integer;
    FAgentEndpoints: array of TAgentEndpointInfo;
    // What ComboAIMode offers and what is chosen, by its position
    FReasoning: TRpAIReasoning;
    FFillingModes: Boolean;
    FProgressTokens: TStringList;
    FOnStopRequest: TNotifyEvent;
    FOnProviderChange: TNotifyEvent;
    FShowGauge: Boolean;
    FLblProvider: TLabel;
    FLblMode: TLabel;
    // LoadUserAgents: the load that counts (an older answer is dropped), the
    // choice to restore and the provider shown while the list comes
    FAgentsGuard: IRpAISelectionGuard;
    FAgentsVersion: Integer;
    FAgentsTier: string;
    FAgentsAgentAiId: Int64;
    FAgentsShownIndex: Integer;
    procedure ApplyUserAgents(AAgents: TStrings; AVersion: Integer);
    procedure ClearProgressTokens;
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
    function EnsureProgressTokenEntry(const AProgressId: string): TRpProgressTokenEntry;
    function FormatProgressTokenId(const AProgressId: string): string;
    function GetProgressTokenKey(const AProgressId: string): string;
    procedure UpdateProgressTokenLabel(AEntry: TRpProgressTokenEntry);
    procedure RefreshTokensCaption;
    procedure LayoutNonInferenceControls;
    procedure LayoutGaugeControls;
    procedure UpdateGaugeVisibility;
    procedure SetGaugeValue(const Value: Double);
    procedure SetShowGauge(const Value: Boolean);
    procedure UpdateSpinnerState;
    procedure UpdateDropDownWidths;
    procedure ApplyModernStyling;
    function GetAITier: string;
    function GetAIMode: string;
    function GetAIModeChoice: string;
    procedure FillModes;
    procedure KeepMode;
    function GetAgentSecret: string;
    function GetAgentAiId: Int64;
    procedure UpdateGaugeDisplay;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Resize; override;
    function PreferredHeight: Integer;
    procedure RefreshLayout;
    procedure RefreshStatusInBackground(ADelayBeforeRequestMs: Cardinal = 0);
    procedure RefreshState;
    procedure UpdateFromUserProfile(AProfile: TJSONObject);
    procedure AddAgentEndpoint(AId: Int64; const ASecret, AName: string; AOnline: Boolean); overload;
    // An agent of TRpDatabaseHttp.GetUserAgents: ignored when it is not online
    // (only the online agents can answer)
    procedure AddAgentEndpoint(const AName, AValue: string); overload;
    procedure ClearAgentEndpoints;
    procedure RestoreProviderSelection(const AAITier: string; AAgentAiId: Int64);
    // For a host that does not load the agents itself: the online agents of
    // the signed-in user (TRpDatabaseHttp.GetUserAgents) are loaded in a
    // thread and then AAITier / AAgentAiId is chosen (the choice of the user
    // when it changed meanwhile). Without the arguments, what is chosen now.
    // Without a session there are no agents: chosen at once
    procedure LoadUserAgents; overload;
    procedure LoadUserAgents(const AAITier: string; AAgentAiId: Int64); overload;
    // Chooses the mode of the cloud ('Reasoning', anything else Fast) and, in
    // an AIModeChoice, the levels of the models of the Agents
    procedure SelectAIMode(const AAIMode: string);
    function AgentEndpointCount: Integer;
    procedure SetInferenceProgress(AActive: Boolean);
    procedure TouchProgressToken(const AProgressId: string);
    procedure FinishProgressToken(const AProgressId: string);
    procedure UpdateTokens(AInTokens, AOutTokens: Integer;
      const AProgressId: string; APrefillPercent: Integer = 0);
    property GaugeValue: Double read FGaugeValue write SetGaugeValue;
    property ShowGauge: Boolean read FShowGauge write SetShowGauge;
    property OnStopRequest: TNotifyEvent read FOnStopRequest write FOnStopRequest;
    // The provider (AITier) changed: chosen or restored
    property OnProviderChange: TNotifyEvent read FOnProviderChange write FOnProviderChange;
    // Properties for the HTTP driver
    property AITier: string read GetAITier;
    // With an Agent, with its reasoning level: 'Reasoning;high' (RpAIModeName)
    property AIMode: string read GetAIMode;
    // What a screen keeps for the next time (SelectAIMode)
    property AIModeChoice: string read GetAIModeChoice;
    property AgentSecret: string read GetAgentSecret;
    property AgentAiId: Int64 read GetAgentAiId;
  end;

implementation

uses
  rpdatahttp;

{$R *.dfm}

type
  TRpAISelectionGuard = class(TInterfacedObject, IRpAISelectionGuard)
  private
    FCancelled: Boolean;
  public
    function IsCancelled: Boolean;
    procedure Invalidate;
  end;

function TRpAISelectionGuard.IsCancelled: Boolean;
begin
  Result := FCancelled;
end;

procedure TRpAISelectionGuard.Invalidate;
begin
  FCancelled := True;
end;

const
  CAISelectionLabelHeight = 16;
  CAISelectionSpacingV = 2;
  CAISelectionVerticalPadding = 6;
  CAISelectionGaugeSize = 30;
  CAISelectionLegacyNormalHeight = 50;
  CAISelectionInferenceLineHeight = 18;

destructor TRpProgressTokenEntry.Destroy;
begin
  RowLabel.Free;
  inherited;
end;

constructor TFRpAISelectionVCL.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGaugeValue := 0.0;
  FSpinnerAngle := 270;
  FShowGauge := True;
  FProgressTokens := TStringList.Create;
  FReasoning := TRpAIReasoning.Create;
  Height := PreferredHeight;
  ComboAIProvider.Align := alTop;
  ComboAIMode.Align := alTop;
  // The tier goes by position (GetAITier): the texts are the user's language
  ComboAIProvider.Items[0] := TranslateStr(1518, 'Standard');
  ComboAIProvider.Items[1] := TranslateStr(1519, 'Precision');
  BStopInference.Caption := TranslateStr(1522, 'Stop');
  ComboAIProvider.ItemIndex := 0; // Standard
  FillModes;
  SpinnerTimer.Enabled := False;
  ApplyModernStyling;
  UpdateGaugeVisibility;
  LayoutGaugeControls;
  UpdateDropDownWidths;
  RefreshState;
end;

destructor TFRpAISelectionVCL.Destroy;
begin
  // A list of agents still coming is dropped
  if FAgentsGuard <> nil then
    FAgentsGuard.Invalidate;
  ClearProgressTokens;
  FProgressTokens.Free;
  FReasoning.Free;
  inherited Destroy;
end;

procedure TFRpAISelectionVCL.ApplyModernStyling;
begin
  // Inherit font from parent (ParentFont stays True). Only background/colors
  // and label styles are tweaked so size/name match the rest of the chat UI.

  TRpChatStyle.StylePanelBg(PAI);
  TRpChatStyle.StylePanelBg(PNonInference);
  TRpChatStyle.StylePanelBg(PInferenceProgress);
  TRpChatStyle.StylePanelBg(PProviderHost);
  TRpChatStyle.StylePanelBg(PModeHost);
  TRpChatStyle.StylePanelBg(PGaugeHost);
  TRpChatStyle.StylePanelBg(PTokensHost);
  TRpChatStyle.StylePanelBg(PProgressHost);

  // Micro labels above combos
  if FLblProvider = nil then
  begin
    FLblProvider := TLabel.Create(Self);
    FLblProvider.Parent := PProviderHost;
    FLblProvider.Caption := AnsiUpperCase(TranslateStr(1516, 'Provider'));
    FLblProvider.Align := alTop;
    FLblProvider.AutoSize := True;
    FLblProvider.Alignment := taLeftJustify;
    FLblProvider.Layout := tlBottom;
    FLblProvider.Transparent := True;
  end;

  if FLblMode = nil then
  begin
    FLblMode := TLabel.Create(Self);
    FLblMode.Parent := PModeHost;
    FLblMode.Caption := AnsiUpperCase(TranslateStr(1517, 'Mode'));
    FLblMode.Align := alTop;
    FLblMode.AutoSize := True;
    FLblMode.Alignment := taLeftJustify;
    FLblMode.Layout := tlBottom;
    FLblMode.Transparent := True;
  end;

  // Defeat IDE Vcl style washout on combos (keeps ParentFont intact).
  TRpChatStyle.StyleInputControl(ComboAIProvider);
  TRpChatStyle.StyleInputControl(ComboAIMode);

  // Tokens label
  if LTokensInfo <> nil then
  begin
    LTokensInfo.AutoSize := False;
    LTokensInfo.Alignment := taLeftJustify;
    LTokensInfo.Layout := tlTop;
    LTokensInfo.Transparent := True;
    LTokensInfo.WordWrap := True;
  end;
end;

procedure TFRpAISelectionVCL.RefreshStatusInBackground(
  ADelayBeforeRequestMs: Cardinal = 0);
var
  LWorker: TThread;
begin
  LWorker := TThread.CreateAnonymousThread(
    procedure
    begin
      if ADelayBeforeRequestMs > 0 then
      begin
        TRpAuthManager.Instance.Log(
          'RefreshStatusInBackground: delaying startup auth status request by ' +
          IntToStr(ADelayBeforeRequestMs) + ' ms for testing.');
        Sleep(ADelayBeforeRequestMs);
      end;
      TRpAuthManager.Instance.CheckStatus;
    end);
  LWorker.FreeOnTerminate := True;
  LWorker.Start;
end;

procedure TFRpAISelectionVCL.Resize;
begin
  inherited;
  RefreshLayout;
end;

procedure TFRpAISelectionVCL.RefreshLayout;
var
  LPreferredHeight: Integer;
begin
  LPreferredHeight := PreferredHeight;
  if Height <> LPreferredHeight then
    Height := LPreferredHeight;
  if PAI <> nil then
    PAI.SetBounds(0, 0, ClientWidth, ClientHeight);
  if PNonInference <> nil then
    PNonInference.SetBounds(0, 0, PAI.ClientWidth, PAI.ClientHeight);
  if PInferenceProgress <> nil then
    PInferenceProgress.SetBounds(0, 0, PAI.ClientWidth, PAI.ClientHeight);
  if GridAI <> nil then
  begin
    GridAI.SetBounds(0, 0, PNonInference.ClientWidth, PNonInference.ClientHeight);
    GridAI.Realign;
  end;
  if GridInference <> nil then
  begin
    GridInference.SetBounds(0, 0, PInferenceProgress.ClientWidth, PInferenceProgress.ClientHeight);
    GridInference.Realign;
  end;
  UpdateGaugeVisibility;
  LayoutNonInferenceControls;
  LayoutGaugeControls;
  if (PInferenceProgress <> nil) and PInferenceProgress.Visible then
    RefreshTokensCaption;
  UpdateDropDownWidths;
  Invalidate;
end;

function TFRpAISelectionVCL.PreferredHeight: Integer;
var
  LContentHeight: Integer;
  LGaugeSize: Integer;
  LLineCount: Integer;
  LLineHeight: Integer;
  LNormalHeight: Integer;
  LVerticalPadding: Integer;
begin
  LNormalHeight := Scale(CAISelectionLegacyNormalHeight);
  LVerticalPadding := Scale(CAISelectionVerticalPadding);
  LGaugeSize := Scale(CAISelectionGaugeSize);
  LLineHeight := Scale(CAISelectionInferenceLineHeight);

  if (PInferenceProgress <> nil) and PInferenceProgress.Visible then
  begin
    LLineCount := FProgressTokens.Count;
    if LLineCount <= 0 then
      LLineCount := 1;
    LContentHeight := LLineCount * LLineHeight;
    if LGaugeSize > LContentHeight then
      LContentHeight := LGaugeSize;
    Result := LContentHeight + (LVerticalPadding * 2);
    if Result < LNormalHeight then
      Result := LNormalHeight;
    Exit;
  end;

  Result := LNormalHeight;
end;

procedure TFRpAISelectionVCL.LayoutNonInferenceControls;
var
  LabelH: Integer;
  SpacingV: Integer;
  LComboHeight: Integer;
  LComboTop: Integer;
  LHost: TPanel;

  procedure PositionPair(AHost: TPanel; ALabel: TLabel; ACombo: TComboBox);
  begin
    if (AHost = nil) or (ACombo = nil) then Exit;
    if AHost.ClientWidth <= 0 then Exit;
    if ALabel <> nil then
    begin
      ALabel.Align := alNone;
      ALabel.SetBounds(0, 0, AHost.ClientWidth, LabelH);
    end;
    ACombo.Align := alNone;
    LComboTop := LabelH + SpacingV;
    if (AHost.ClientHeight - LComboTop) < LComboHeight then
      LComboTop := AHost.ClientHeight - LComboHeight;
    if LComboTop < 0 then LComboTop := 0;
    ACombo.SetBounds(0, LComboTop, AHost.ClientWidth, LComboHeight);
  end;

begin
  LabelH := Scale(CAISelectionLabelHeight);
  SpacingV := Scale(CAISelectionSpacingV);
  LHost := PProviderHost;
  if LHost = nil then Exit;
  LComboHeight := ComboAIProvider.Height;
  if ComboAIMode.Height > LComboHeight then
    LComboHeight := ComboAIMode.Height;
  if LComboHeight <= 0 then
    LComboHeight := 22;

  PositionPair(PProviderHost, FLblProvider, ComboAIProvider);
  PositionPair(PModeHost, FLblMode, ComboAIMode);
end;

procedure TFRpAISelectionVCL.LayoutGaugeControls;
var
  GaugeSize: Integer;
  LLeft: Integer;
  LTop: Integer;
begin
  GaugeSize := Scale(CAISelectionGaugeSize);
  if (PGaugeHost <> nil) and PGaugeHost.Visible then
  begin
    LLeft := (PGaugeHost.ClientWidth - GaugeSize) div 2;
    LTop := (PGaugeHost.ClientHeight - GaugeSize) div 2;
    if LLeft < 0 then
      LLeft := 0;
    if LTop < 0 then
      LTop := 0;
    PaintBoxGauge.SetBounds(LLeft, LTop, GaugeSize, GaugeSize);
  end;
  if PProgressHost <> nil then
  begin
    LLeft := (PProgressHost.ClientWidth - GaugeSize) div 2;
    LTop := (PProgressHost.ClientHeight - GaugeSize) div 2;
    if LLeft < 0 then
      LLeft := 0;
    if LTop < 0 then
      LTop := 0;
    PaintBoxProgress.SetBounds(LLeft, LTop, GaugeSize, GaugeSize);
  end;
end;

procedure TFRpAISelectionVCL.UpdateGaugeVisibility;
var
  LShowGauge: Boolean;
begin
  LShowGauge := FShowGauge and (ComboAIProvider.ItemIndex < 2);

  if GridAI <> nil then
  begin
    if GridAI.ColumnCollection.Count >= 3 then
    begin
      GridAI.ColumnCollection[2].SizeStyle := ssAbsolute;
      if LShowGauge then
        GridAI.ColumnCollection[2].Value := 44
      else
        GridAI.ColumnCollection[2].Value := 0;
    end;
    GridAI.Realign;
  end;

  if PGaugeHost <> nil then
    PGaugeHost.Visible := LShowGauge;
  if PaintBoxGauge <> nil then
    PaintBoxGauge.Visible := LShowGauge;
end;

procedure TFRpAISelectionVCL.RefreshState;
begin
  LayoutGaugeControls;
  UpdateGaugeDisplay;
end;

procedure TFRpAISelectionVCL.UpdateGaugeDisplay;
var
  LProfile: TRpProfile;
  LUsed, LMax, LLeft: Int64;
  LPct: Double;
  LHint: string;
  LAuth: TRpAuthManager;
begin
  LAuth := TRpAuthManager.Instance;
  LProfile := LAuth.Profile;

  LUsed := LAuth.GetCreditsConsumed;
  LMax := LAuth.GetCreditsMax;
  FGaugeValue := LAuth.GetCreditsRatio;
  LPct := FGaugeValue * 100;

  if LMax > 0 then
  begin
    if LAuth.UsesFreeCredits or LAuth.UsingBag then
    begin
      // Free credits (a guest, the Free tier) do not renew, nor does the
      // credit bag a paid tier spends once its day is spent: what is left
      LLeft := LMax - LUsed;
      if LLeft < 0 then
        LLeft := 0;
      if LAuth.UsingBag then
        LHint := TranslateStr(2054, 'Credit bag')
      else
        LHint := TranslateStr(2054, 'Credit bag');
      LHint := LHint + #13#10 +
        Format(TranslateStr(1835, 'Left: %s of %s'),
        [FormatFloat('#,##0', LLeft), FormatFloat('#,##0', LMax)]);
    end
    else
    begin
      LHint := TranslateStr(1525, 'Daily Credit Usage') + #13#10;
      LHint := LHint + TranslateStr(1526, 'Used') + ': ' + FormatFloat('#,##0', LUsed) +
        ' (' + FormatFloat('0', LPct) + '%)' + #13#10;
      LHint := LHint + TranslateStr(1527, 'Max') + ': ' + FormatFloat('#,##0', LMax);
      if LProfile.ServerDay > 0 then
        LHint := LHint + #13#10 + DateToStr(LProfile.ServerDay);
    end;
  end
  else
  begin
    LHint := TranslateStr(2054, 'Credit bag') + #13#10 +
      TranslateStr(1526, 'Used') + ': 0 (0%)' + #13#10 +
      TranslateStr(1527, 'Max') + ': 0';
    FGaugeValue := 0.0;
  end;

  // A guest also reads what signing in gives: the login gift, credits that never expire
  if not LAuth.IsLoggedIn then
    LHint := LHint + #13#10 + Format(TranslateStr(1833, 'Sign in and get %s free credits that never expire'),
      [FormatFloat('#,##0', LAuth.GetLoginGiftCredits)]);

  PaintBoxGauge.Hint := LHint;
  // Enable hints
  PaintBoxGauge.ShowHint := True;
  SetGaugeValue(FGaugeValue);
end;

procedure TFRpAISelectionVCL.UpdateFromUserProfile(AProfile: TJSONObject);
begin
  TRpAuthManager.Instance.UpdateProfileFromJson(AProfile);
end;

procedure TFRpAISelectionVCL.SetGaugeValue(const Value: Double);
begin
  FGaugeValue := Value;
  if PaintBoxGauge <> nil then
    PaintBoxGauge.Invalidate;
end;

procedure TFRpAISelectionVCL.ClearProgressTokens;
var
  I: Integer;
begin
  if FProgressTokens = nil then
    Exit;
  for I := 0 to FProgressTokens.Count - 1 do
    FProgressTokens.Objects[I].Free;
  FProgressTokens.Clear;
end;

function TFRpAISelectionVCL.GetProgressTokenKey(const AProgressId: string): string;
begin
  Result := Trim(AProgressId);
  if Result = '' then
    Result := '__default__';
end;

function TFRpAISelectionVCL.FormatProgressTokenId(
  const AProgressId: string): string;
var
  LId: string;
begin
  LId := Trim(AProgressId);
  if (LId = '') or SameText(LId, '__default__') then
    Exit('');

  if Length(LId) > 18 then
    LId := Copy(LId, 1, 8) + '...' + Copy(LId, Length(LId) - 3, 4);

  Result := '  #' + LId;
end;

function TFRpAISelectionVCL.EnsureProgressTokenEntry(
  const AProgressId: string): TRpProgressTokenEntry;
var
  LIndex: Integer;
  LKey: string;
begin
  LKey := GetProgressTokenKey(AProgressId);
  LIndex := FProgressTokens.IndexOf(LKey);
  if LIndex >= 0 then
    Exit(TRpProgressTokenEntry(FProgressTokens.Objects[LIndex]));

  Result := TRpProgressTokenEntry.Create;
  Result.ProgressId := LKey;
  Result.RowLabel := TLabel.Create(Self);
  Result.RowLabel.Parent := PTokensHost;
  Result.RowLabel.AutoSize := False;
  Result.RowLabel.Alignment := taLeftJustify;
  Result.RowLabel.Layout := tlCenter;
  Result.RowLabel.Transparent := True;
  Result.RowLabel.WordWrap := False;
  Result.RowLabel.Visible := False;
  UpdateProgressTokenLabel(Result);
  FProgressTokens.AddObject(LKey, Result);
end;

procedure TFRpAISelectionVCL.UpdateProgressTokenLabel(
  AEntry: TRpProgressTokenEntry);
var
  LIndex: Integer;
  LPrefix: string;
  LIdText: string;
  LInputText: string;
begin
  if (AEntry = nil) or (AEntry.RowLabel = nil) then
    Exit;

  LIndex := FProgressTokens.IndexOf(AEntry.ProgressId);
  if LIndex = 0 then
    LPrefix := IntToStr(FProgressTokens.Count) + '- '
  else
    LPrefix := '';

  if (AEntry.PrefillPercent > 0) and (AEntry.OutputTokens = 0) then
    LInputText := IntToStr(AEntry.PrefillPercent) + '% prefill'
  else
    LInputText := IntToStr(AEntry.InputTokens);

  LIdText := FormatProgressTokenId(AEntry.ProgressId);

  AEntry.RowLabel.Caption := LPrefix + 'Input/Output: ' + LInputText +
    ' / ' + IntToStr(AEntry.OutputTokens) + LIdText;
end;

procedure TFRpAISelectionVCL.RefreshTokensCaption;
var
  I: Integer;
  LEntry: TRpProgressTokenEntry;
  LLineHeight: Integer;
  LTop: Integer;
begin
  LLineHeight := Scale(CAISelectionInferenceLineHeight);
  if LTokensInfo <> nil then
  begin
    LTokensInfo.SetBounds(0, 0, PTokensHost.ClientWidth, PTokensHost.ClientHeight);
    LTokensInfo.Visible := FProgressTokens.Count = 0;
    if LTokensInfo.Visible then
      LTokensInfo.Caption := TranslateStr(1523, 'Waiting for inference progress...');
  end;

  LTop := 0;
  for I := 0 to FProgressTokens.Count - 1 do
  begin
    LEntry := TRpProgressTokenEntry(FProgressTokens.Objects[I]);
    if (LEntry = nil) or (LEntry.RowLabel = nil) then
      Continue;

    UpdateProgressTokenLabel(LEntry);
    LEntry.RowLabel.SetBounds(0, LTop, PTokensHost.ClientWidth,
      LLineHeight);
    LEntry.RowLabel.Visible := True;
    Inc(LTop, LLineHeight);
  end;
end;

procedure TFRpAISelectionVCL.SetShowGauge(const Value: Boolean);
begin
  if FShowGauge = Value then
    Exit;
  FShowGauge := Value;
  UpdateGaugeVisibility;
  LayoutGaugeControls;
  Invalidate;
end;

procedure TFRpAISelectionVCL.PaintBoxGaugePaint(Sender: TObject);
var
  R: TRect;
  IndicatorColor, TextColor: TColor;
  DisplayValue: Double;
  PercentageValue: Integer;
  PercentageText: string;
begin
  R := PaintBoxGauge.ClientRect;
  // Clear background
  PaintBoxGauge.Canvas.Brush.Color := ClrBg;
  PaintBoxGauge.Canvas.Brush.Style := bsSolid;
  PaintBoxGauge.Canvas.FillRect(R);

  DisplayValue := FGaugeValue;
  if DisplayValue < 0 then DisplayValue := 0;
  if DisplayValue > 1 then DisplayValue := 1;

  if TRpAuthManager.Instance.UsingBag then IndicatorColor := RGB(126, 87, 194) // violet: the credit bag
  else if DisplayValue < 0.5 then IndicatorColor := ClrSuccess
  else if DisplayValue < 0.75 then IndicatorColor := RGB(255, 193, 7) // amber (RGB takes r, g, b: it orders the bytes itself)
  else if DisplayValue < 0.9 then IndicatorColor := RGB(255, 152, 0)  // orange
  else IndicatorColor := ClrDanger;

  // The number takes the colour of the arc; at 0 it is grey, except while
  // spending the credit bag: a violet 0 says the day is spent and the bag
  // has started
  if (DisplayValue > 0) or TRpAuthManager.Instance.UsingBag then
    TextColor := IndicatorColor
  else
    TextColor := ClrSubText;

  PercentageValue := Round(DisplayValue * 100);
  if PercentageValue < 0 then
    PercentageValue := 0
  else if PercentageValue > 100 then
    PercentageValue := 100;
  PercentageText := IntToStr(PercentageValue);

  TRpChatStyle.DrawCircularGauge(PaintBoxGauge.Canvas, R, DisplayValue,
    PercentageText, ClrBorder, IndicatorColor, TextColor);
end;

procedure TFRpAISelectionVCL.PaintBoxProgressPaint(Sender: TObject);
var
  R: TRect;
begin
  R := PaintBoxProgress.ClientRect;
  PaintBoxProgress.Canvas.Brush.Color := ClrBg;
  PaintBoxProgress.Canvas.Brush.Style := bsSolid;
  PaintBoxProgress.Canvas.FillRect(R);
  InflateRect(R, -3, -3);

  // Track
  TRpChatStyle.DrawAntialiasedArc(PaintBoxProgress.Canvas, R, 0, 360, ClrBorder, 3);
  // Spinner arc
  TRpChatStyle.DrawAntialiasedArc(PaintBoxProgress.Canvas, R, FSpinnerAngle, -110, ClrAccent, 3);
end;

procedure TFRpAISelectionVCL.ComboAIModeChange(Sender: TObject);
begin
  KeepMode;
end;

// The line of the list is what is chosen
procedure TFRpAISelectionVCL.KeepMode;
begin
  if (not FFillingModes) and (ComboAIMode.ItemIndex >= 0) and
    (ComboAIMode.ItemIndex <> FReasoning.ItemIndex) then
    FReasoning.Choose(ComboAIMode.ItemIndex);
end;

// Fast and Reasoning, or the reasoning levels of the model of the Agent
procedure TFRpAISelectionVCL.FillModes;
var
  LIdx: Integer;
begin
  LIdx := ComboAIProvider.ItemIndex - 2;
  // No provider while the list of agents changes: it is restored later
  if (ComboAIProvider.ItemIndex < 0) or (LIdx >= Length(FAgentEndpoints)) then
    Exit;
  if LIdx < 0 then
    FReasoning.SelectCloud
  else
    FReasoning.SelectAgent(FAgentEndpoints[LIdx].Id, FAgentEndpoints[LIdx].Levels,
      FAgentEndpoints[LIdx].DefaultLevel);
  FFillingModes := True;
  try
    FReasoning.FillNames(ComboAIMode.Items);
    ComboAIMode.ItemIndex := FReasoning.ItemIndex;
  finally
    FFillingModes := False;
  end;
end;

procedure TFRpAISelectionVCL.ComboAIProviderChange(Sender: TObject);
begin
  KeepMode;
  FillModes;
  UpdateDropDownWidths;
  UpdateGaugeVisibility;
  LayoutGaugeControls;
  if Assigned(FOnProviderChange) then
    FOnProviderChange(Self);
end;

procedure TFRpAISelectionVCL.CMVisibleChanged(var Message: TMessage);
begin
  inherited;
  UpdateSpinnerState;
end;

procedure TFRpAISelectionVCL.UpdateDropDownWidths;

  procedure UpdateWidth(ACombo: TComboBox);
  var
    I: Integer;
    LTextWidth: Integer;
    LMaxWidth: Integer;
  begin
    if not ACombo.HandleAllocated then
      Exit;
    LMaxWidth := ACombo.Width;
    ACombo.Canvas.Font.Assign(ACombo.Font);
    for I := 0 to ACombo.Items.Count - 1 do
    begin
      LTextWidth := ACombo.Canvas.TextWidth(ACombo.Items[I]) + 32;
      if LTextWidth > LMaxWidth then
        LMaxWidth := LTextWidth;
    end;
    SendMessage(ACombo.Handle, CB_SETDROPPEDWIDTH, LMaxWidth, 0);
  end;

begin
  UpdateWidth(ComboAIProvider);
  UpdateWidth(ComboAIMode);
end;

function TFRpAISelectionVCL.GetAITier: string;
begin
  case ComboAIProvider.ItemIndex of
    0: Result := 'Standard';
    1: Result := 'Precision';
  else
    Result := 'LocalAgent';
  end;
end;

function TFRpAISelectionVCL.GetAIMode: string;
begin
  KeepMode;
  Result := FReasoning.AIMode;
end;

function TFRpAISelectionVCL.GetAIModeChoice: string;
begin
  KeepMode;
  Result := FReasoning.Choice;
end;

function TFRpAISelectionVCL.GetAgentSecret: string;
var
  LIdx: Integer;
begin
  Result := '';
  LIdx := ComboAIProvider.ItemIndex - 2;
  if (LIdx >= 0) and (LIdx < Length(FAgentEndpoints)) then
    Result := FAgentEndpoints[LIdx].AgentSecret;
end;

function TFRpAISelectionVCL.GetAgentAiId: Int64;
var
  LIdx: Integer;
begin
  Result := 0;
  LIdx := ComboAIProvider.ItemIndex - 2;
  if (LIdx >= 0) and (LIdx < Length(FAgentEndpoints)) then
    Result := FAgentEndpoints[LIdx].Id;
end;

procedure TFRpAISelectionVCL.AddAgentEndpoint(AId: Int64; const ASecret, AName: string; AOnline: Boolean);
var
  LLen: Integer;
begin
  LLen := Length(FAgentEndpoints);
  SetLength(FAgentEndpoints, LLen + 1);
  FAgentEndpoints[LLen].Id := AId;
  FAgentEndpoints[LLen].AgentSecret := ASecret;
  FAgentEndpoints[LLen].DisplayName := AName;
  FAgentEndpoints[LLen].IsOnline := AOnline;
  ComboAIProvider.Items.Add(AName);
  UpdateDropDownWidths;
end;

procedure TFRpAISelectionVCL.AddAgentEndpoint(const AName, AValue: string);
var
  LLast: Integer;
  LParts: TStringList;
begin
  LParts := TStringList.Create;
  try
    LParts.Delimiter := '|';
    LParts.StrictDelimiter := True;
    LParts.DelimitedText := AValue;
    if (LParts.Count < 3) or (LParts[2] <> '1') then
      Exit;
    AddAgentEndpoint(StrToInt64Def(LParts[0], 0), LParts[1], AName, True);
    LLast := High(FAgentEndpoints);
    if LParts.Count > 3 then
      FAgentEndpoints[LLast].Levels := LParts[3];
    if LParts.Count > 4 then
      FAgentEndpoints[LLast].DefaultLevel := LParts[4];
  finally
    LParts.Free;
  end;
end;

procedure TFRpAISelectionVCL.ClearAgentEndpoints;
begin
  SetLength(FAgentEndpoints, 0);
  while ComboAIProvider.Items.Count > 2 do
    ComboAIProvider.Items.Delete(ComboAIProvider.Items.Count - 1);
  if ComboAIProvider.ItemIndex >= ComboAIProvider.Items.Count then
    ComboAIProvider.ItemIndex := 0;
  ComboAIProviderChange(ComboAIProvider);
end;

function TFRpAISelectionVCL.AgentEndpointCount: Integer;
begin
  Result := Length(FAgentEndpoints);
end;

procedure TFRpAISelectionVCL.RestoreProviderSelection(const AAITier: string; AAgentAiId: Int64);
var
  I: Integer;
begin
  if SameText(AAITier, 'Precision') then
    ComboAIProvider.ItemIndex := 1
  else if SameText(AAITier, 'LocalAgent') and (AAgentAiId <> 0) then
  begin
    ComboAIProvider.ItemIndex := 0;
    for I := 0 to High(FAgentEndpoints) do
    begin
      if FAgentEndpoints[I].Id = AAgentAiId then
      begin
        ComboAIProvider.ItemIndex := I + 2;
        Break;
      end;
    end;
  end
  else
    ComboAIProvider.ItemIndex := 0;

  ComboAIProviderChange(ComboAIProvider);
end;

procedure TFRpAISelectionVCL.LoadUserAgents;
begin
  LoadUserAgents(AITier, AgentAiId);
end;

procedure TFRpAISelectionVCL.LoadUserAgents(const AAITier: string;
  AAgentAiId: Int64);
var
  LGuard: IRpAISelectionGuard;
  LInstallId, LToken: string;
  LVersion: Integer;
  LWorker: TThread;
begin
  Inc(FAgentsVersion);
  LVersion := FAgentsVersion;
  FAgentsTier := AAITier;
  FAgentsAgentAiId := AAgentAiId;
  // What can be chosen now; an agent once the list is here
  RestoreProviderSelection(AAITier, AAgentAiId);
  FAgentsShownIndex := ComboAIProvider.ItemIndex;
  LToken := TRpAuthManager.Instance.Token;
  if LToken = '' then
  begin
    ClearAgentEndpoints;
    RestoreProviderSelection(AAITier, AAgentAiId);
    Exit;
  end;
  LInstallId := TRpAuthManager.Instance.InstallId;
  if FAgentsGuard = nil then
    FAgentsGuard := TRpAISelectionGuard.Create;
  LGuard := FAgentsGuard;
  LWorker := TThread.CreateAnonymousThread(
    procedure
    var
      LAgents: TStringList;
      LHttp: TRpDatabaseHttp;
    begin
      LAgents := TStringList.Create;
      try
        LHttp := TRpDatabaseHttp.Create;
        try
          LHttp.Token := LToken;
          LHttp.InstallId := LInstallId;
          if not LHttp.GetUserAgents(LAgents) then
            LAgents.Clear;
        finally
          LHttp.Free;
        end;
      except
        LAgents.Clear;
      end;
      // Not tied to this thread: it may end before the main thread runs it
      TThread.Queue(nil,
        procedure
        begin
          try
            if not LGuard.IsCancelled then
              ApplyUserAgents(LAgents, LVersion);
          finally
            LAgents.Free;
          end;
        end);
    end);
  LWorker.FreeOnTerminate := True;
  LWorker.Start;
end;

procedure TFRpAISelectionVCL.ApplyUserAgents(AAgents: TStrings;
  AVersion: Integer);
var
  I: Integer;
  LAgentAiId: Int64;
  LTier: string;
begin
  // A newer load is on its way
  if AVersion <> FAgentsVersion then
    Exit;
  // The user chose another one while the list came: that one stays
  if ComboAIProvider.ItemIndex <> FAgentsShownIndex then
  begin
    LTier := AITier;
    LAgentAiId := AgentAiId;
  end
  else
  begin
    LTier := FAgentsTier;
    LAgentAiId := FAgentsAgentAiId;
  end;
  ClearAgentEndpoints;
  for I := 0 to AAgents.Count - 1 do
    AddAgentEndpoint(AAgents.Names[I], AAgents.ValueFromIndex[I]);
  RestoreProviderSelection(LTier, LAgentAiId);
end;

procedure TFRpAISelectionVCL.SelectAIMode(const AAIMode: string);
begin
  KeepMode;
  FReasoning.Choice := AAIMode;
  FillModes;
end;

procedure TFRpAISelectionVCL.SetInferenceProgress(AActive: Boolean);
begin
  PNonInference.Visible := not AActive;
  PInferenceProgress.Visible := AActive;
  ClearProgressTokens;
  RefreshTokensCaption;
  if PProgressHost <> nil then
    PProgressHost.Constraints.MinWidth := 30;
  if PInferenceProgress <> nil then
    PInferenceProgress.Realign;
  UpdateSpinnerState;
  LayoutGaugeControls;
end;

procedure TFRpAISelectionVCL.TouchProgressToken(const AProgressId: string);
var
  LEntry: TRpProgressTokenEntry;
  LKey: string;
begin
  LKey := GetProgressTokenKey(AProgressId);
  if FProgressTokens.IndexOf(LKey) >= 0 then
    Exit;

  LEntry := EnsureProgressTokenEntry(AProgressId);
  UpdateProgressTokenLabel(LEntry);
  RefreshTokensCaption;
  if (PInferenceProgress <> nil) and PInferenceProgress.Visible then
    RefreshLayout;
end;

procedure TFRpAISelectionVCL.FinishProgressToken(const AProgressId: string);
var
  LIndex: Integer;
  LKey: string;
begin
  LKey := GetProgressTokenKey(AProgressId);
  LIndex := FProgressTokens.IndexOf(LKey);
  if LIndex < 0 then
    Exit;

  FProgressTokens.Objects[LIndex].Free;
  FProgressTokens.Delete(LIndex);
  RefreshTokensCaption;
  if (PInferenceProgress <> nil) and PInferenceProgress.Visible then
    RefreshLayout;
end;

procedure TFRpAISelectionVCL.UpdateTokens(AInTokens, AOutTokens: Integer;
  const AProgressId: string; APrefillPercent: Integer = 0);
var
  LEntry: TRpProgressTokenEntry;
  LKey: string;
begin
  LKey := GetProgressTokenKey(AProgressId);
  if (AInTokens <= 0) and (AOutTokens <= 0) and (APrefillPercent <= 0) and
    (FProgressTokens.IndexOf(LKey) < 0) then
    Exit;

  LEntry := EnsureProgressTokenEntry(AProgressId);
  if AInTokens > LEntry.InputTokens then
    LEntry.InputTokens := AInTokens;
  if AOutTokens > LEntry.OutputTokens then
    LEntry.OutputTokens := AOutTokens;
  if APrefillPercent > LEntry.PrefillPercent then
    LEntry.PrefillPercent := APrefillPercent;
  UpdateProgressTokenLabel(LEntry);
  RefreshTokensCaption;
end;

procedure TFRpAISelectionVCL.BStopInferenceClick(Sender: TObject);
begin
  if Assigned(FOnStopRequest) then
    FOnStopRequest(Self);
end;

procedure TFRpAISelectionVCL.SpinnerTimerTimer(Sender: TObject);
begin
  if not SpinnerTimer.Enabled then
    Exit;
  FSpinnerAngle := (FSpinnerAngle + 24) mod 360;
  if PaintBoxProgress.Visible then
    PaintBoxProgress.Invalidate;
end;

procedure TFRpAISelectionVCL.UpdateSpinnerState;
var
  LShouldAnimate: Boolean;
begin
  LShouldAnimate := Visible and Assigned(PaintBoxProgress) and
    PaintBoxProgress.Visible and Assigned(PInferenceProgress) and
    PInferenceProgress.Visible;
  SpinnerTimer.Enabled := LShouldAnimate;
  if not LShouldAnimate then
  begin
    FSpinnerAngle := 270;
    if Assigned(PaintBoxProgress) then
      PaintBoxProgress.Invalidate;
  end;
end;

end.
