{*******************************************************}
{                                                       }
{       Report Manager Designer LCL                     }
{                                                       }
{       rpfrmlocalschemaslcl                            }
{                                                       }
{       The local schema of a direct connection for     }
{       the AI: its dictionary, its subschemas and      }
{       what the AI understands of them                 }
{                                                       }
{       Copyright (c) 1994-2026 Toni Martir             }
{       toni@reportman.es                               }
{                                                       }
{       This file is under the MPL license              }
{                                                       }
{*******************************************************}

unit rpfrmlocalschemaslcl;

{$mode delphi}

{ The local schema screens of the AI chat (docs/esquemas-locales-pantalla-
  plan.md 5.5.1), on the schema file of a direct connection (rplocalschemas,
  dbxschemas/<ALIAS>.json):

  - Left: "All the tables" (the dictionary: every table is described, none
    is chosen) and the subschemas, with Add, Duplicate, Rename, Delete,
    Export and Import (the file of the Reportman AI web, 5.6: what travels
    of the subschema goes out, a new subschema comes in), "From the
    library..." (the same import from a schema of the library of Reportman
    AI, 5.7.1 C2), "Generate with AI..." (the AI reads the database and
    proposes a subschema for a domain, docs/generar-esquema-con-ia-plan.md:
    its progress goes to the log of Validation and the result comes in as a
    new subschema, not saved) and the description of the subschema.
  - Tabs: Connection (read only, "Refresh from the database" reads the
    catalog again and keeps what people wrote), Tables (a table enters with
    its primary key), Columns (the columns that travel, their description
    and allowed values in the dictionary, "Also in", a preview of 5 rows),
    Relations (the ones that travel, the suggested ones and the ones the
    database does not declare) and Validation ("Analyze with AI", only with
    a subschema: the dictionary never goes to the AI, 5.7, with the AI
    chosen there: provider, mode and credits, TFRpAISelectionLCL).
  - Relations (spec R3-R8 of 17-10-2026): Delete works with every relation:
    in a subschema it leaves the subschema (its excludedRelations), in all
    the tables one by hand leaves the dictionary and one of the database is
    excluded from every subschema; Discard leaves a suggestion out of the
    subschema; the Delete of the suggestions deletes one by hand from the
    dictionary. Selecting a relation by hand loads it in the controls of the
    new relation, and "Update relation" changes it; adding a relation that
    was excluded brings it back.
  - The counters of the plan warn, never block. Nothing is saved until Save;
    closing with changes asks.

  Built in code, no form file; rpfrmlocalschemasvcl is the VCL twin.
  Where the plan says nothing: Save and Close are at the bottom of every
  tab; Save keeps the screen open; the link mark of a column whose relation
  does not travel says "(does not travel)" instead of being dimmed; a
  relation by hand goes from a table of the subschema to any table and is
  completed as a suggested one; Export and Import say what they did in the
  line at the bottom, and what was not imported in a message too. }

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls, CheckLst,
  ComCtrls, Grids, Dialogs, Contnrs, DB, rpjsonfpc,
  rpreport, rpdatainfo, rplocalschemas, rpdatahttp, rpfrmchatlcl,
  rpfrmaiselectionlcl;

// The local schema of the connection AAlias of the report. ASchemaName is
// the subschema to show and, when something was saved, the one selected
// at the end ('' = all the tables). With AAddNew it starts adding a
// subschema (its name first; cancelling it shows nothing). The AI of
// "Analyze with AI" and "Generate with AI" is the one of the scope "schemas"
// (TRpAuthManager.GetSchemaAI, Precision and Fast at first), whatever the
// chat AChat uses; the one chosen to analyze or to generate is kept there.
// True when the file was saved
function RpShowLocalSchemasDialog(AReport: TRpReport; const AAlias: string;
  var ASchemaName: string; AAddNew: Boolean = False;
  AChat: TFRpChatFrame = nil): Boolean;

implementation

uses
  DateUtils, rpmdconsts, rpauthmanager, rpreportdesignercontracts,
  rpwebmarkdownlcl, rpgraphutilslcl, rpdesignerclientsql;

const
  CKey = ' '#$F0#$9F#$94#$91;
  CLink = ' '#$F0#$9F#$94#$97' ';
  CArrow = ' '#$E2#$86#$92' ';
  CLeftArrow = #$E2#$86#$90' ';
  CPreviewRows = 5;

type
  TFRpLocalSchemasLCL = class(TForm)
  private
    FAnalysis: IRpSchemaAnalysis;
    FAnalysisTimer: TTimer;
    // "Generate with AI": the generation running, its timer and the name a
    // schema without one takes (the domain)
    FGeneration: IRpSchemaGeneration;
    FGenerationTimer: TTimer;
    FGenerationName: string;
    FDatabase: TRpDatabaseInfoItem;
    FDatabases: TRpDatabaseInfoList;
    FFile: TRpLocalSchemaFile;
    FFileName: string;
    FReport: TRpReport;
    FUpdating: Boolean;
    FModified: Boolean;
    FSaved: Boolean;
    FAvailable: TStringList;
    FChosen: TStringList;
    FColumnTables: TStringList;
    // The thread that reads the database for the screen (spec P)
    FWorker: TRpReadWorker;
    FStackTop: Integer;
    // The table of the Tables tab whose description is shown, the table and
    // the column of the Columns tab
    FTablesTable: string;
    FColumnsTable: string;
    FColumn: string;
    // The column names of CheckColumns (its texts carry the marks)
    FShownColumns: TStringList;
    FRelations: TObjectList;
    FSuggestions: TObjectList;
    FPairSource: TStringList;
    FPairTarget: TStringList;
    // The relation by hand loaded in the controls of the new relation
    // ("Update relation"): its source table and its foreign key, in the
    // tables of the file (forgotten whenever the relations are listed again)
    FEditSource: string;
    FEditForeignKey: TJSONObject;
    // Left
    ListSchemas: TListBox;
    BAdd: TButton;
    BDuplicate: TButton;
    BRename: TButton;
    BDelete: TButton;
    BExport: TButton;
    BImport: TButton;
    BExportAll: TButton;
    BImportAll: TButton;
    BLibrary: TButton;
    BGenerate: TButton;
    MemoDescription: TMemo;
    // Bottom
    StatusInfo: TStatusBar;
    LTablesCounter: TLabel;
    LColumnsCounter: TLabel;
    LPlanWarning: TLabel;
    BSave: TButton;
    BClose: TButton;
    Pages: TPageControl;
    LAllInfo: TLabel;
    // Connection
    LConnection: TLabel;
    BRefresh: TButton;
    // Tables
    EFilterAvailable: TEdit;
    // Their items are FAvailable, FChosen and FColumnTables, the first
    // 2.000 painted (no widgetset of the LCL implements lbVirtual): the
    // labels under them say there are more, and the filter finds them
    ListAvailable: TListBox;
    LAvailableMore: TLabel;
    LChosenMore: TLabel;
    LColumnTablesMore: TLabel;
    EFilterChosen: TEdit;
    ListChosen: TListBox;
    BAddTable: TButton;
    BRemoveTable: TButton;
    LTableContext: TLabel;
    MemoTableContext: TMemo;
    // Columns
    EFilterColumnTables: TEdit;
    ListColumnTables: TListBox;
    EFilterColumns: TEdit;
    CheckColumns: TCheckListBox;
    BAddAll: TButton;
    BClearColumns: TButton;
    EColumnName: TEdit;
    EColumnType: TEdit;
    MemoColumnContext: TMemo;
    LAlsoIn: TLabel;
    GridValues: TStringGrid;
    BAddValue: TButton;
    BDeleteValue: TButton;
    BPreview: TButton;
    GridPreview: TStringGrid;
    // Relations
    LabelRelations: TLabel;
    ListRelations: TListBox;
    MemoRelationContext: TMemo;
    BDeleteRelation: TButton;
    ListSuggestions: TListBox;
    BComplete: TButton;
    BDiscard: TButton;
    BDeleteSuggestion: TButton;
    ComboSource: TComboBox;
    ComboTarget: TComboBox;
    ComboSourceColumn: TComboBox;
    ComboTargetColumn: TComboBox;
    BAddPair: TButton;
    ListPairs: TListBox;
    BRemovePair: TButton;
    ENewContext: TEdit;
    BAddRelation: TButton;
    BUpdateRelation: TButton;
    // Validation: the AI that analyzes
    FAISelection: TFRpAISelectionLCL;
    BAnalyze: TButton;
    BStop: TButton;
    LStatus: TLabel;
    // Next to "Analyze with AI" with all the tables: choose a subschema
    LAnalyzeNote: TLabel;
    FWebResult: TRpWebMarkdownView;
    function S(AValue: Integer): Integer;
    function NewPanel(AParent: TWinControl; AAlign: TAlign;
      ASize: Integer): TPanel;
    function NewLabel(AParent: TWinControl; const ACaption: string): TLabel;
    function NewButton(AParent: TWinControl; const ACaption: string;
      AOnClick: TNotifyEvent; AWidth: Integer): TButton;
    function NewEdit(AParent: TWinControl; AOnChange: TNotifyEvent): TEdit;
    function NewMemo(AParent: TWinControl; AHeight: Integer;
      AOnChange: TNotifyEvent): TMemo;
    procedure StackTop(AControl: TControl);
    procedure BuildControls;
    procedure BuildConnectionTab(ATab: TTabSheet);
    procedure BuildTablesTab(ATab: TTabSheet);
    procedure BuildColumnsTab(ATab: TTabSheet);
    procedure BuildRelationsTab(ATab: TTabSheet);
    procedure BuildValidationTab(ATab: TTabSheet);
    // False when the user cancelled the read of the catalog
    function LoadFile(ARefresh: Boolean): Boolean;
    // A read of the database in the thread of the screen, with the window of
    // its progress after 300 ms (spec P). True when it ended (ATask has its
    // result or its error; the caller frees it); False when the user
    // cancelled it (the task is not the caller's any more)
    function RunRead(ATask: TRpReadTask; const ATitle: string): Boolean;
    function SelectedSchema: TRpLocalSubSchema;
    function SchemaTables: TStringList;
    function PlanApplies: Boolean;
    procedure Changed;
    procedure FillSchemas(const ASelected: string);
    procedure FillAll;
    procedure FillConnection;
    procedure FillTables;
    procedure FillTableContext;
    procedure FillColumnTables;
    function ColumnCaption(const AColumn: string): string;
    procedure FillColumns;
    procedure RefreshColumnChecks;
    procedure FillColumnDetails;
    procedure FillRelations;
    procedure FillRelationTables;
    procedure UpdateCounters;
    procedure SaveAllowedValues;
    procedure ClearPreview;
    // Asks the name of a new subschema and selects it; False when cancelled
    function AddNewSchema: Boolean;
    procedure SaveFile;
    procedure StopAnalysis;
    // "Analyze with AI" only with a subschema, and not while one runs
    procedure UpdateAnalyzeButton;
    // Stop, and the progress of the AI in place of its choice
    procedure ShowAnalysisRunning(ARunning: Boolean);
    // A relation by hand goes to the controls of the new relation and
    // "Update relation" changes it; another relation leaves them as they are
    procedure EditRelation(ARelation: TRpLocalRelation);
    // The line at the bottom (what Export and Import did)
    procedure ShowInfo(const AText: string);
    // After an import (a file or the library): the new subschema chosen and
    // not saved, what was not imported and the values of the templates
    procedure ImportDone(ACount: Integer; const AName: string;
      ASkipped, AValues: TStrings);
    procedure ListSchemasClick(Sender: TObject);
    procedure BAddClick(Sender: TObject);
    procedure BDuplicateClick(Sender: TObject);
    procedure BRenameClick(Sender: TObject);
    procedure BDeleteClick(Sender: TObject);
    procedure BExportClick(Sender: TObject);
    procedure BImportClick(Sender: TObject);
    procedure BExportAllClick(Sender: TObject);
    procedure BImportAllClick(Sender: TObject);
    procedure BLibraryClick(Sender: TObject);
    procedure MemoDescriptionChange(Sender: TObject);
    procedure BRefreshClick(Sender: TObject);
    procedure FilterTablesChange(Sender: TObject);
    procedure BAddTableClick(Sender: TObject);
    procedure BRemoveTableClick(Sender: TObject);
    procedure ListTablesClick(Sender: TObject);
    procedure MemoTableContextChange(Sender: TObject);
    procedure ListColumnTablesClick(Sender: TObject);
    procedure FilterColumnTablesChange(Sender: TObject);
    function NewMoreLabel(AParent: TWinControl): TLabel;
    // A list shows the names of ANames: the first 2.000, and its label says
    // when there are more
    procedure ShowList(AList: TListBox; ANames: TStrings);
    // The columns of the tables a large catalog did not read, read now;
    // False when some could not be read (it is said)
    function EnsureColumns(ANames: TStrings): Boolean;
    function EnsureTableColumns(const ATable: string): Boolean;
    procedure FilterColumnsChange(Sender: TObject);
    procedure CheckColumnsClickCheck(Sender: TObject);
    procedure CheckColumnsClick(Sender: TObject);
    procedure BAddAllClick(Sender: TObject);
    procedure BClearColumnsClick(Sender: TObject);
    procedure MemoColumnContextChange(Sender: TObject);
    procedure GridValuesFit(Sender: TObject);
    procedure GridValuesSetEditText(Sender: TObject; ACol, ARow: Integer;
      const Value: string);
    procedure BAddValueClick(Sender: TObject);
    procedure BDeleteValueClick(Sender: TObject);
    procedure BPreviewClick(Sender: TObject);
    procedure ListRelationsClick(Sender: TObject);
    procedure MemoRelationContextChange(Sender: TObject);
    procedure BDeleteRelationClick(Sender: TObject);
    procedure ListSuggestionsClick(Sender: TObject);
    procedure BCompleteClick(Sender: TObject);
    procedure BDiscardClick(Sender: TObject);
    procedure BDeleteSuggestionClick(Sender: TObject);
    procedure ComboSourceChange(Sender: TObject);
    procedure ComboTargetChange(Sender: TObject);
    procedure BAddPairClick(Sender: TObject);
    procedure BRemovePairClick(Sender: TObject);
    procedure BAddRelationClick(Sender: TObject);
    procedure BUpdateRelationClick(Sender: TObject);
    procedure BAnalyzeClick(Sender: TObject);
    procedure BStopClick(Sender: TObject);
    procedure AISelectionStopRequest(Sender: TObject);
    procedure AISelectionProviderChange(Sender: TObject);
    procedure AnalysisTimerTick(Sender: TObject);
    // "Generate with AI...": asks the domain, the name and the AI, and runs
    // the generation with its progress in the log of the Validation tab
    procedure BGenerateClick(Sender: TObject);
    procedure GenerationTimerTick(Sender: TObject);
    procedure StopGeneration;
    // The final frame of a generation: its schema as a new subschema, not
    // saved, and what the AI says
    procedure GenerationDone(const AResultJson: string);
    procedure BSaveClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  public
    constructor CreateFor(AOwner: TComponent; AReport: TRpReport;
      const AAlias: string; AChat: TFRpChatFrame);
    destructor Destroy; override;
  end;

// 'n / max' ('n' without a limit)
function CounterText(AValue, AMax: Integer): string;
begin
  Result := IntToStr(AValue);
  if AMax > 0 then
    Result := Result + ' / ' + IntToStr(AMax);
end;

function JsonText(AObject: TJSONObject; const AName: string): string;
var
  LValue: TJSONValue;
begin
  Result := '';
  if AObject = nil then
    Exit;
  LValue := AObject.Values[AName];
  if (LValue <> nil) and not (LValue is TJSONNull) then
    Result := LValue.Value;
end;

function RelationCaption(ARelation: TRpLocalRelation): string;
begin
  Result := ARelation.SourceTable + ' (' + ARelation.SourceColumnsText + ')' +
    CArrow + ARelation.TargetTable + ' (' + ARelation.TargetColumnsText + ')';
  if ARelation.IsManual then
    Result := Result + ' - ' + string(TranslateStr(1875, 'by hand'));
end;

{ The progress of a read }

type
  // The window of a read of the database: what is read, an indeterminate
  // bar, the phase with its seconds and the rows, and Cancel, always there.
  // A read that does not stop (a blocking open of a driver) is given up
  // half a second after Cancel: the window closes anyway
  TFRpReadProgressLCL = class(TForm)
  private
    FTask: TRpReadTask;
    FWorker: TRpReadWorker;
    FCancelAt: TDateTime;
    FCancelRequested: Boolean;
    FGivenUp: Boolean;
    LStatus: TLabel;
    FTimer: TTimer;
    function S(AValue: Integer): Integer;
    procedure ShowStatus;
    procedure TimerTick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  public
    constructor CreateFor(AOwner: TComponent; ATask: TRpReadTask;
      AWorker: TRpReadWorker; const ATitle: string);
    property CancelRequested: Boolean read FCancelRequested;
    property GivenUp: Boolean read FGivenUp;
  end;

function TFRpReadProgressLCL.S(AValue: Integer): Integer;
begin
  Result := (AValue * Screen.PixelsPerInch) div 96;
end;

constructor TFRpReadProgressLCL.CreateFor(AOwner: TComponent;
  ATask: TRpReadTask; AWorker: TRpReadWorker; const ATitle: string);
var
  LBar: TProgressBar;
  LBottom, LBody: TPanel;
  LButton: TButton;
  LTitle: TLabel;
begin
  inherited CreateNew(AOwner);
  FTask := ATask;
  FWorker := AWorker;
  Caption := ATitle;
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  BorderIcons := [];
  ClientWidth := S(420);
  ClientHeight := S(130);
  LBottom := TPanel.Create(Self);
  LBottom.Parent := Self;
  LBottom.BevelOuter := bvNone;
  LBottom.Caption := '';
  LBottom.Align := alBottom;
  LBottom.Height := S(42);
  LButton := TButton.Create(Self);
  LButton.Parent := LBottom;
  LButton.Caption := TranslateStr(94, 'Cancel');
  LButton.Cancel := True;
  LButton.OnClick := CancelClick;
  LButton.SetBounds(S(420) - S(106), S(8), S(96), S(26));
  LBody := TPanel.Create(Self);
  LBody.Parent := Self;
  LBody.BevelOuter := bvNone;
  LBody.Caption := '';
  LBody.Align := alClient;
  LBody.BorderWidth := S(10);
  LTitle := TLabel.Create(Self);
  LTitle.Parent := LBody;
  LTitle.Align := alTop;
  LTitle.Caption := ATitle;
  LTitle.Font.Style := [fsBold];
  LBar := TProgressBar.Create(Self);
  LBar.Parent := LBody;
  LBar.Top := S(1000);
  LBar.Align := alTop;
  LBar.Height := S(18);
  LBar.Style := pbstMarquee;
  LStatus := TLabel.Create(Self);
  LStatus.Parent := LBody;
  LStatus.Top := S(2000);
  LStatus.Align := alTop;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 250;
  FTimer.OnTimer := TimerTick;
  ShowStatus;
end;

procedure TFRpReadProgressLCL.ShowStatus;
var
  LSeconds: string;
begin
  if FCancelRequested then
  begin
    LStatus.Caption := TranslateStr(2042, 'Cancelling...');
    Exit;
  end;
  LSeconds := IntToStr(FTask.Progress.Seconds);
  case FTask.Progress.Phase of
    rrpConnecting:
      LStatus.Caption := Format(string(TranslateStr(2037, 'Connecting (%s s)')),
        [LSeconds]);
    rrpExecuting:
      LStatus.Caption := Format(string(TranslateStr(2038, 'Executing (%s s)')),
        [LSeconds]);
  else
    LStatus.Caption := Format(string(TranslateStr(2039, 'Fetching %s rows (%s s)')),
      [FormatFloat('#,##0', FTask.Progress.Rows), LSeconds]);
  end;
end;

procedure TFRpReadProgressLCL.TimerTick(Sender: TObject);
begin
  if FTask.Done then
  begin
    FTimer.Enabled := False;
    ModalResult := mrOk;
    Exit;
  end;
  // Cancelled and still busy (connecting or in a query of a driver that
  // does not stop): given up, it ends on its own
  if FCancelRequested and (MilliSecondsBetween(Now, FCancelAt) >= 500) then
  begin
    FTimer.Enabled := False;
    FGivenUp := FWorker.Abandon(FTask);
    ModalResult := mrCancel;
    Exit;
  end;
  ShowStatus;
end;

procedure TFRpReadProgressLCL.CancelClick(Sender: TObject);
begin
  if not FCancelRequested then
  begin
    FCancelRequested := True;
    FCancelAt := Now;
    FTask.Progress.Cancel;
    ShowStatus;
  end
  else
    // A second Cancel does not wait
    FCancelAt := IncMilliSecond(Now, -500);
end;

{ TFRpLocalSchemasLCL }

function TFRpLocalSchemasLCL.S(AValue: Integer): Integer;
begin
  Result := (AValue * Screen.PixelsPerInch) div 96;
end;

constructor TFRpLocalSchemasLCL.CreateFor(AOwner: TComponent;
  AReport: TRpReport; const AAlias: string; AChat: TFRpChatFrame);
var
  LIndex: Integer;
  LAgentAiId: Int64;
  LMode, LTier: string;
begin
  inherited CreateNew(AOwner);
  FReport := AReport;
  FFile := TRpLocalSchemaFile.Create;
  FShownColumns := TStringList.Create;
  FAvailable := TStringList.Create;
  FChosen := TStringList.Create;
  FColumnTables := TStringList.Create;
  FRelations := TObjectList.Create(True);
  FSuggestions := TObjectList.Create(True);
  FPairSource := TStringList.Create;
  FPairTarget := TStringList.Create;
  LIndex := AReport.DatabaseInfo.IndexOf(AAlias);
  if LIndex < 0 then
    raise Exception.Create('The report has no connection ' + AAlias);
  // A copy: the designer may be opening the datasets of the report
  FDatabases := RpCopyDatabaseInfo(AReport.DatabaseInfo.Items[LIndex]);
  FDatabase := FDatabases.Items[0];
  FFileName := RpLocalSchemaFileName(FDatabase);
  Caption := Format(TranslateStr(1845, 'Local schema of %s'), [FDatabase.Alias]);
  Position := poScreenCenter;
  BorderIcons := [biSystemMenu, biMaximize];
  Width := S(1000);
  Height := S(660);
  Constraints.MinWidth := S(820);
  Constraints.MinHeight := S(540);
  OnCloseQuery := FormCloseQuery;
  FAnalysisTimer := TTimer.Create(Self);
  FAnalysisTimer.Enabled := False;
  FAnalysisTimer.Interval := 200;
  FAnalysisTimer.OnTimer := AnalysisTimerTick;
  FGenerationTimer := TTimer.Create(Self);
  FGenerationTimer.Enabled := False;
  FGenerationTimer.Interval := 200;
  FGenerationTimer.OnTimer := GenerationTimerTick;
  BuildControls;
  // The AI that validates and generates: the one of the scope "schemas"
  // ([SchemaAI] of reportman_auth.ini, Precision and Fast at first; the
  // frame starts in Standard and Reasoning); the agents of the user come in
  // the background
  TRpAuthManager.Instance.GetSchemaAI(LTier, LMode, LAgentAiId);
  FAISelection.SelectAIMode(LMode);
  FAISelection.LoadUserAgents(LTier, LAgentAiId);
end;

destructor TFRpLocalSchemasLCL.Destroy;
begin
  // No event of a control being destroyed touches the file
  FUpdating := True;
  StopAnalysis;
  StopGeneration;
  FRelations.Free;
  FSuggestions.Free;
  FPairSource.Free;
  FPairTarget.Free;
  FShownColumns.Free;
  FColumnTables.Free;
  FChosen.Free;
  FAvailable.Free;
  FFile.Free;
  // It ends after its read, if any, and frees itself with its connection
  if FWorker <> nil then
    FWorker.Retire;
  if FDatabase <> nil then
  begin
    try
      FDatabase.DisConnect;
    except
      // Closing, a connection that fails to close is no news
    end;
  end;
  FDatabases.Free;
  inherited Destroy;
end;

{ Building }

function TFRpLocalSchemasLCL.NewPanel(AParent: TWinControl; AAlign: TAlign;
  ASize: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.BevelOuter := bvNone;
  Result.Caption := '';
  // In the order they are made: each one below (alTop) or to the right
  // (alLeft) of the previous one, in the VCL and in the LCL
  if AAlign = alTop then
    Result.Top := FStackTop
  else if AAlign = alLeft then
    Result.Left := FStackTop;
  Inc(FStackTop, S(1000));
  Result.Parent := AParent;
  Result.Align := AAlign;
  if AAlign in [alTop, alBottom] then
    Result.Height := S(ASize)
  else if AAlign in [alLeft, alRight] then
    Result.Width := S(ASize);
end;

procedure TFRpLocalSchemasLCL.StackTop(AControl: TControl);
begin
  // alTop in the order they are made: each one below the previous one
  AControl.Top := FStackTop;
  Inc(FStackTop, S(1000));
  AControl.Align := alTop;
end;

function TFRpLocalSchemasLCL.NewLabel(AParent: TWinControl;
  const ACaption: string): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.Caption := ACaption;
  Result.WordWrap := True;
  StackTop(Result);
end;

function TFRpLocalSchemasLCL.NewButton(AParent: TWinControl;
  const ACaption: string; AOnClick: TNotifyEvent; AWidth: Integer): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := AParent;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
  Result.Width := S(AWidth);
  Result.Height := S(26);
end;

function TFRpLocalSchemasLCL.NewEdit(AParent: TWinControl;
  AOnChange: TNotifyEvent): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := AParent;
  Result.OnChange := AOnChange;
  StackTop(Result);
end;

function TFRpLocalSchemasLCL.NewMemo(AParent: TWinControl; AHeight: Integer;
  AOnChange: TNotifyEvent): TMemo;
begin
  Result := TMemo.Create(Self);
  Result.Parent := AParent;
  Result.Height := S(AHeight);
  Result.ScrollBars := ssVertical;
  Result.WantReturns := True;
  Result.OnChange := AOnChange;
  StackTop(Result);
end;

procedure TFRpLocalSchemasLCL.BuildControls;
var
  LBottom, LButtons, LCounters, LLeft, LLeftBottom: TPanel;
  LTab: TTabSheet;
begin
  FStackTop := 0;
  // The line at the very bottom, below the counters
  StatusInfo := TStatusBar.Create(Self);
  StatusInfo.Parent := Self;
  StatusInfo.SimplePanel := True;
  StatusInfo.ShowHint := True;
  StatusInfo.Top := S(9000);
  StatusInfo.Align := alBottom;
  // Bottom: the counters of the plan, Save and Close
  LBottom := NewPanel(Self, alBottom, 52);
  LButtons := NewPanel(LBottom, alRight, 230);
  BSave := NewButton(LButtons, TranslateStr(46, 'Save'), BSaveClick, 100);
  BSave.SetBounds(S(10), S(13), S(100), S(26));
  BClose := NewButton(LButtons, TranslateStr(1891, 'Close'), nil, 100);
  BClose.SetBounds(S(120), S(13), S(100), S(26));
  BClose.ModalResult := mrCancel;
  BClose.Cancel := True;
  LCounters := NewPanel(LBottom, alClient, 0);
  LCounters.BorderWidth := S(6);
  LTablesCounter := TLabel.Create(Self);
  LTablesCounter.Parent := LCounters;
  LTablesCounter.Left := S(6);
  LTablesCounter.Top := S(4);
  LColumnsCounter := TLabel.Create(Self);
  LColumnsCounter.Parent := LCounters;
  LColumnsCounter.Left := S(220);
  LColumnsCounter.Top := S(4);
  LPlanWarning := TLabel.Create(Self);
  LPlanWarning.Parent := LCounters;
  LPlanWarning.Left := S(6);
  LPlanWarning.Top := S(24);
  LPlanWarning.Font.Color := clRed;
  LPlanWarning.Caption := TranslateStr(1885, 'This schema can only run with ' +
    'a higher plan or with the AI on your Agent.');
  LPlanWarning.Visible := False;

  // Left: all the tables and the subschemas; below, the description of the
  // subschema and its buttons
  LLeft := NewPanel(Self, alLeft, 230);
  LLeft.BorderWidth := S(6);
  NewLabel(LLeft, TranslateStr(1846, 'Subschemas'));
  LLeftBottom := NewPanel(LLeft, alBottom, 282);
  NewLabel(LLeftBottom, TranslateStr(197, 'Description'));
  MemoDescription := NewMemo(LLeftBottom, 70, MemoDescriptionChange);
  LButtons := NewPanel(LLeftBottom, alClient, 0);
  BAdd := NewButton(LButtons, TranslateStr(149, 'Add') + '...', BAddClick, 104);
  BAdd.SetBounds(0, S(4), S(104), S(26));
  BDuplicate := NewButton(LButtons, TranslateStr(1847, 'Duplicate...'),
    BDuplicateClick, 104);
  BDuplicate.SetBounds(S(110), S(4), S(104), S(26));
  BRename := NewButton(LButtons, TranslateStr(151, 'Rename') + '...',
    BRenameClick, 104);
  BRename.SetBounds(0, S(34), S(104), S(26));
  BDelete := NewButton(LButtons, TranslateStr(150, 'Delete'), BDeleteClick, 104);
  BDelete.SetBounds(S(110), S(34), S(104), S(26));
  // With the Reportman AI web (Export works with all the tables too)
  BExport := NewButton(LButtons, string(TranslateStr(1931, 'Export...')),
    BExportClick, 104);
  BExport.SetBounds(0, S(64), S(104), S(26));
  BExport.Hint := string(TranslateStr(1933, 'Saves what travels of the ' +
    'subschema in the format the Reportman AI web imports'));
  BExport.ShowHint := True;
  BImport := NewButton(LButtons, string(TranslateStr(1932, 'Import...')),
    BImportClick, 104);
  BImport.SetBounds(S(110), S(64), S(104), S(26));
  BImport.Hint := string(TranslateStr(1934, 'Creates a subschema from a ' +
    'schema exported by the Reportman AI web or by another local schema'));
  BImport.ShowHint := True;
  // The whole file of the connection, to another installation (spec X)
  BExportAll := NewButton(LButtons, string(TranslateStr(2043, 'Export all...')),
    BExportAllClick, 104);
  BExportAll.SetBounds(0, S(94), S(104), S(26));
  BExportAll.Hint := string(TranslateStr(2045, 'Saves every subschema, ' +
    'description and relation of the connection to a file, to bring them to ' +
    'another installation'));
  BExportAll.ShowHint := True;
  BImportAll := NewButton(LButtons, string(TranslateStr(2044, 'Import all...')),
    BImportAllClick, 104);
  BImportAll.SetBounds(S(110), S(94), S(104), S(26));
  BImportAll.Hint := string(TranslateStr(2046, 'Brings the subschemas, ' +
    'descriptions and relations of a file saved with Export all'));
  BImportAll.ShowHint := True;
  // The same import with a schema of the library of Reportman AI
  BLibrary := NewButton(LButtons, string(TranslateStr(1986,
    'From the library...')), BLibraryClick, 214);
  BLibrary.SetBounds(0, S(124), S(214), S(26));
  BLibrary.Hint := string(TranslateStr(1987, 'Creates a subschema from a ' +
    'schema of the Reportman AI library'));
  BLibrary.ShowHint := True;
  // A subschema the AI proposes for a domain, read from the database
  BGenerate := NewButton(LButtons, string(TranslateStr(2057,
    'Generate with AI...')), BGenerateClick, 214);
  BGenerate.SetBounds(0, S(154), S(214), S(26));
  BGenerate.Hint := string(TranslateStr(2059, 'The AI reads the tables of ' +
    'the connection, their columns, their relations and 10 rows of the ones ' +
    'of the domain, and proposes a subschema with its descriptions. It is ' +
    'not saved by itself: review it and press Save.'));
  BGenerate.ShowHint := True;
  ListSchemas := TListBox.Create(Self);
  ListSchemas.Parent := LLeft;
  ListSchemas.Align := alClient;
  ListSchemas.OnClick := ListSchemasClick;

  // Right: the tabs
  Pages := TPageControl.Create(Self);
  Pages.Parent := Self;
  Pages.Align := alClient;
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := Pages;
  LTab.Caption := TranslateStr(154, 'Connection');
  BuildConnectionTab(LTab);
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := Pages;
  LTab.Caption := TranslateStr(1848, 'Tables');
  BuildTablesTab(LTab);
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := Pages;
  LTab.Caption := TranslateStr(1849, 'Columns');
  BuildColumnsTab(LTab);
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := Pages;
  LTab.Caption := TranslateStr(1850, 'Relations');
  BuildRelationsTab(LTab);
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := Pages;
  LTab.Caption := TranslateStr(1401, 'Validation');
  BuildValidationTab(LTab);
  Pages.ActivePageIndex := 0;
end;

procedure TFRpLocalSchemasLCL.BuildConnectionTab(ATab: TTabSheet);
var
  LPanel, LRow: TPanel;
begin
  LPanel := NewPanel(ATab, alClient, 0);
  LPanel.BorderWidth := S(8);
  LConnection := NewLabel(LPanel, '');
  LRow := NewPanel(LPanel, alTop, 44);
  BRefresh := NewButton(LRow, TranslateStr(1851, 'Refresh from the database'),
    BRefreshClick, 240);
  BRefresh.SetBounds(0, S(12), S(240), S(26));
end;

procedure TFRpLocalSchemasLCL.BuildTablesTab(ATab: TTabSheet);
var
  LPanel, LAvailable, LChosen, LArrows, LContext: TPanel;
begin
  LPanel := NewPanel(ATab, alClient, 0);
  LPanel.BorderWidth := S(6);
  LAllInfo := NewLabel(LPanel, TranslateStr(1890, 'All the tables: every ' +
    'table and column travels. Here they are described, not chosen.'));
  LAllInfo.Font.Style := [fsItalic];
  // The description of the table, below
  LContext := NewPanel(LPanel, alBottom, 100);
  LTableContext := NewLabel(LContext, TranslateStr(1860,
    'Description of the table (the same in every subschema)'));
  MemoTableContext := TMemo.Create(Self);
  MemoTableContext.Parent := LContext;
  MemoTableContext.ScrollBars := ssVertical;
  MemoTableContext.OnChange := MemoTableContextChange;
  MemoTableContext.Align := alClient;
  // Available | arrows | chosen
  LAvailable := NewPanel(LPanel, alLeft, 300);
  NewLabel(LAvailable, TranslateStr(1857, 'Available tables'));
  EFilterAvailable := NewEdit(LAvailable, FilterTablesChange);
  EFilterAvailable.TextHint := TranslateStr(1859, 'Filter');
  EFilterAvailable.Hint := TranslateStr(2035, 'Words of the name or the ' +
    'description, in any order');
  EFilterAvailable.ShowHint := True;
  ListAvailable := TListBox.Create(Self);
  ListAvailable.Parent := LAvailable;
  ListAvailable.Align := alClient;
  ListAvailable.MultiSelect := True;
  LAvailableMore := NewMoreLabel(LAvailable);
  ListAvailable.OnClick := ListTablesClick;
  ListAvailable.OnDblClick := BAddTableClick;
  LArrows := NewPanel(LPanel, alLeft, 110);
  BAddTable := NewButton(LArrows, string(TranslateStr(149, 'Add')) + CArrow, BAddTableClick, 98);
  BAddTable.SetBounds(S(6), S(60), S(98), S(26));
  BRemoveTable := NewButton(LArrows, CLeftArrow + string(TranslateStr(1892, 'Remove')),
    BRemoveTableClick, 98);
  BRemoveTable.SetBounds(S(6), S(94), S(98), S(26));
  LChosen := NewPanel(LPanel, alClient, 0);
  NewLabel(LChosen, TranslateStr(1858, 'Tables of the subschema'));
  EFilterChosen := NewEdit(LChosen, FilterTablesChange);
  EFilterChosen.TextHint := TranslateStr(1859, 'Filter');
  EFilterChosen.Hint := EFilterAvailable.Hint;
  EFilterChosen.ShowHint := True;
  ListChosen := TListBox.Create(Self);
  ListChosen.Parent := LChosen;
  ListChosen.Align := alClient;
  ListChosen.MultiSelect := True;
  LChosenMore := NewMoreLabel(LChosen);
  ListChosen.OnClick := ListTablesClick;
  ListChosen.OnDblClick := BRemoveTableClick;
end;

procedure TFRpLocalSchemasLCL.BuildColumnsTab(ATab: TTabSheet);
var
  LPanel, LTables, LColumns, LButtons, LDetails, LValues, LValueButtons,
    LPreview: TPanel;
begin
  LPanel := NewPanel(ATab, alClient, 0);
  LPanel.BorderWidth := S(6);
  // The tables
  LTables := NewPanel(LPanel, alLeft, 170);
  NewLabel(LTables, TranslateStr(1848, 'Tables'));
  EFilterColumnTables := NewEdit(LTables, FilterColumnTablesChange);
  EFilterColumnTables.TextHint := TranslateStr(1859, 'Filter');
  EFilterColumnTables.Hint := TranslateStr(2035, 'Words of the name or the ' +
    'description, in any order');
  EFilterColumnTables.ShowHint := True;
  ListColumnTables := TListBox.Create(Self);
  ListColumnTables.Parent := LTables;
  ListColumnTables.Align := alClient;
  LColumnTablesMore := NewMoreLabel(LTables);
  ListColumnTables.OnClick := ListColumnTablesClick;
  // The columns of the table
  LColumns := NewPanel(LPanel, alLeft, 250);
  LColumns.BorderWidth := S(4);
  NewLabel(LColumns, TranslateStr(1849, 'Columns'));
  EFilterColumns := NewEdit(LColumns, FilterColumnsChange);
  EFilterColumns.TextHint := TranslateStr(1859, 'Filter');
  EFilterColumns.Hint := EFilterAvailable.Hint;
  EFilterColumns.ShowHint := True;
  LButtons := NewPanel(LColumns, alBottom, 34);
  BAddAll := NewButton(LButtons, TranslateStr(1861, 'Add all'), BAddAllClick, 110);
  BAddAll.SetBounds(0, S(6), S(110), S(26));
  BClearColumns := NewButton(LButtons, TranslateStr(1532, 'Clear'),
    BClearColumnsClick, 110);
  BClearColumns.SetBounds(S(116), S(6), S(110), S(26));
  CheckColumns := TCheckListBox.Create(Self);
  CheckColumns.Parent := LColumns;
  CheckColumns.Align := alClient;
  CheckColumns.OnClickCheck := CheckColumnsClickCheck;
  CheckColumns.OnClick := CheckColumnsClick;
  // The column: name, type, description, allowed values; the preview below
  LDetails := NewPanel(LPanel, alClient, 0);
  LDetails.BorderWidth := S(4);
  NewLabel(LDetails, TranslateStr(544, 'Name'));
  EColumnName := NewEdit(LDetails, nil);
  EColumnName.ReadOnly := True;
  EColumnName.Color := clBtnFace;
  NewLabel(LDetails, TranslateStr(193, 'Data type'));
  EColumnType := NewEdit(LDetails, nil);
  EColumnType.ReadOnly := True;
  EColumnType.Color := clBtnFace;
  NewLabel(LDetails, TranslateStr(1862, 'Description (the same in every subschema)'));
  MemoColumnContext := NewMemo(LDetails, 56, MemoColumnContextChange);
  LAlsoIn := NewLabel(LDetails, '');
  LAlsoIn.Font.Style := [fsItalic];
  NewLabel(LDetails, TranslateStr(1864, 'Allowed values'));
  LValues := NewPanel(LDetails, alTop, 104);
  LValueButtons := NewPanel(LValues, alRight, 40);
  BAddValue := NewButton(LValueButtons, '+', BAddValueClick, 32);
  BAddValue.SetBounds(S(6), 0, S(32), S(26));
  BDeleteValue := NewButton(LValueButtons, '-', BDeleteValueClick, 32);
  BDeleteValue.SetBounds(S(6), S(30), S(32), S(26));
  GridValues := TStringGrid.Create(Self);
  GridValues.Parent := LValues;
  GridValues.Align := alClient;
  GridValues.ColCount := 2;
  GridValues.FixedCols := 0;
  GridValues.RowCount := 2;
  GridValues.FixedRows := 1;
  GridValues.DefaultRowHeight := S(20);
  GridValues.Options := [goFixedVertLine, goFixedHorzLine, goVertLine,
    goHorzLine, goEditing, goTabs];
  GridValues.ColWidths[0] := S(90);
  GridValues.ColWidths[1] := S(220);
  GridValues.Cells[0, 0] := TranslateStr(1896, 'Value');
  GridValues.Cells[1, 0] := TranslateStr(1897, 'Label');
  GridValues.OnSetEditText := GridValuesSetEditText;
  LValues.OnResize := GridValuesFit;
  LPreview := NewPanel(LDetails, alTop, 34);
  BPreview := NewButton(LPreview, TranslateStr(1865, 'Show 5 rows'),
    BPreviewClick, 150);
  BPreview.SetBounds(0, S(6), S(150), S(26));
  GridPreview := TStringGrid.Create(Self);
  GridPreview.Parent := LDetails;
  GridPreview.Align := alClient;
  GridPreview.FixedCols := 0;
  GridPreview.ColCount := 1;
  GridPreview.RowCount := 1;
  GridPreview.DefaultRowHeight := S(20);
  GridPreview.Options := [goFixedVertLine, goFixedHorzLine, goVertLine,
    goHorzLine, goColSizing];
end;

procedure TFRpLocalSchemasLCL.BuildRelationsTab(ATab: TTabSheet);
var
  LPanel, LTop, LList, LContext, LSuggested, LNew, LRow, LPairs: TPanel;
begin
  LPanel := NewPanel(ATab, alClient, 0);
  LPanel.BorderWidth := S(6);
  // The relations that travel and their description
  LTop := NewPanel(LPanel, alTop, 200);
  LList := NewPanel(LTop, alClient, 0);
  LabelRelations := NewLabel(LList, TranslateStr(1893, 'Relations of the subschema'));
  ListRelations := TListBox.Create(Self);
  ListRelations.Parent := LList;
  ListRelations.Align := alClient;
  ListRelations.OnClick := ListRelationsClick;
  LContext := NewPanel(LTop, alRight, 300);
  LContext.BorderWidth := S(4);
  NewLabel(LContext, TranslateStr(1894,
    'Description of the relation (the same in every subschema)'));
  // Every relation: out of the subschema, or of all the tables
  BDeleteRelation := NewButton(LContext, TranslateStr(150, 'Delete'),
    BDeleteRelationClick, 100);
  BDeleteRelation.Top := S(9000);
  BDeleteRelation.Align := alBottom;
  BDeleteRelation.Hint := TranslateStr(2024, 'In a subschema the relation ' +
    'leaves it (the other subschemas keep it). In all the tables a relation ' +
    'by hand is deleted and one of the database leaves every subschema. ' +
    'Adding it again brings it back.');
  BDeleteRelation.ShowHint := True;
  MemoRelationContext := TMemo.Create(Self);
  MemoRelationContext.Parent := LContext;
  MemoRelationContext.Align := alClient;
  MemoRelationContext.ScrollBars := ssVertical;
  MemoRelationContext.OnChange := MemoRelationContextChange;
  // The suggested ones
  LSuggested := NewPanel(LPanel, alTop, 120);
  NewLabel(LSuggested, TranslateStr(1866, 'Suggested relations: they do ' +
    'not travel yet (a table or a column of one end is not chosen). Complete ' +
    'adds what they need.'));
  LRow := NewPanel(LSuggested, alRight, 220);
  BComplete := NewButton(LRow, TranslateStr(1867, 'Complete'), BCompleteClick, 100);
  BComplete.SetBounds(S(6), S(4), S(100), S(26));
  // Out of this subschema for good (its excludedRelations)
  BDiscard := NewButton(LRow, TranslateStr(2020, 'Discard'), BDiscardClick, 100);
  BDiscard.SetBounds(S(112), S(4), S(100), S(26));
  BDiscard.Hint := TranslateStr(2021, 'Leaves the suggestion out of this ' +
    'subschema: it is not suggested again here');
  BDiscard.ShowHint := True;
  // A relation by hand that does not travel here, out of the dictionary
  BDeleteSuggestion := NewButton(LRow, TranslateStr(150, 'Delete'),
    BDeleteSuggestionClick, 100);
  BDeleteSuggestion.SetBounds(S(6), S(34), S(100), S(26));
  BDeleteSuggestion.Hint := TranslateStr(2025, 'Deletes the relation by ' +
    'hand: it leaves every subschema');
  BDeleteSuggestion.ShowHint := True;
  ListSuggestions := TListBox.Create(Self);
  ListSuggestions.Parent := LSuggested;
  ListSuggestions.Align := alClient;
  ListSuggestions.OnClick := ListSuggestionsClick;
  ListSuggestions.OnDblClick := BCompleteClick;
  // A relation the database does not declare
  LNew := NewPanel(LPanel, alClient, 0);
  NewLabel(LNew, TranslateStr(1868, 'New relation (one the database does not declare)'));
  LRow := NewPanel(LNew, alTop, 50);
  with TLabel.Create(Self) do
  begin
    Parent := LRow;
    Caption := TranslateStr(1869, 'Source table');
    SetBounds(0, S(4), S(200), S(16));
  end;
  ComboSource := TComboBox.Create(Self);
  ComboSource.Parent := LRow;
  ComboSource.Style := csDropDownList;
  ComboSource.SetBounds(0, S(22), S(200), S(24));
  ComboSource.OnChange := ComboSourceChange;
  with TLabel.Create(Self) do
  begin
    Parent := LRow;
    Caption := TranslateStr(1870, 'Target table');
    SetBounds(S(210), S(4), S(200), S(16));
  end;
  ComboTarget := TComboBox.Create(Self);
  ComboTarget.Parent := LRow;
  ComboTarget.Style := csDropDownList;
  ComboTarget.SetBounds(S(210), S(22), S(200), S(24));
  ComboTarget.OnChange := ComboTargetChange;
  LRow := NewPanel(LNew, alTop, 50);
  with TLabel.Create(Self) do
  begin
    Parent := LRow;
    Caption := TranslateStr(1871, 'Source column');
    SetBounds(0, S(4), S(200), S(16));
  end;
  ComboSourceColumn := TComboBox.Create(Self);
  ComboSourceColumn.Parent := LRow;
  ComboSourceColumn.Style := csDropDownList;
  ComboSourceColumn.SetBounds(0, S(22), S(200), S(24));
  with TLabel.Create(Self) do
  begin
    Parent := LRow;
    Caption := TranslateStr(1872, 'Target column');
    SetBounds(S(210), S(4), S(200), S(16));
  end;
  ComboTargetColumn := TComboBox.Create(Self);
  ComboTargetColumn.Parent := LRow;
  ComboTargetColumn.Style := csDropDownList;
  ComboTargetColumn.SetBounds(S(210), S(22), S(200), S(24));
  BAddPair := NewButton(LRow, TranslateStr(1873, 'Add pair'), BAddPairClick, 120);
  BAddPair.SetBounds(S(420), S(21), S(120), S(26));
  LPairs := NewPanel(LNew, alClient, 0);
  LRow := NewPanel(LPairs, alBottom, 34);
  with TLabel.Create(Self) do
  begin
    Parent := LRow;
    Caption := TranslateStr(197, 'Description');
    SetBounds(0, S(10), S(90), S(16));
  end;
  ENewContext := TEdit.Create(Self);
  ENewContext.Parent := LRow;
  ENewContext.SetBounds(S(94), S(6), S(200), S(24));
  BAddRelation := NewButton(LRow, TranslateStr(1874, 'Add relation'),
    BAddRelationClick, 130);
  BAddRelation.SetBounds(S(300), S(5), S(130), S(26));
  // The relation by hand selected above, loaded in these controls
  BUpdateRelation := NewButton(LRow, TranslateStr(2022, 'Update relation'),
    BUpdateRelationClick, 140);
  BUpdateRelation.SetBounds(S(436), S(5), S(140), S(26));
  BUpdateRelation.Hint := TranslateStr(2023, 'Changes the relation by hand ' +
    'selected above: its tables and pairs of columns');
  BUpdateRelation.ShowHint := True;
  BUpdateRelation.Enabled := False;
  LRow := NewPanel(LPairs, alRight, 130);
  BRemovePair := NewButton(LRow, TranslateStr(1892, 'Remove'), BRemovePairClick, 120);
  BRemovePair.SetBounds(S(6), S(4), S(120), S(26));
  ListPairs := TListBox.Create(Self);
  ListPairs.Parent := LPairs;
  ListPairs.Align := alClient;
end;

procedure TFRpLocalSchemasLCL.BuildValidationTab(ATab: TTabSheet);
var
  LPanel, LButtons, LAIRow, LAIHost: TPanel;
begin
  LPanel := NewPanel(ATab, alClient, 0);
  LPanel.BorderWidth := S(6);
  NewLabel(LPanel, TranslateStr(1877, 'The AI reads the schema as the copilot ' +
    'sends it and says what it does not understand: describe the tables and ' +
    'columns it marks.'));
  // The AI that analyzes (provider, mode and credits, as in the chat); its
  // progress and its Stop take its place while it works
  FAISelection := TFRpAISelectionLCL.Create(Self);
  LAIRow := NewPanel(LPanel, alTop, 0);
  LAIRow.Height := FAISelection.PreferredHeight + S(6);
  LAIHost := NewPanel(LAIRow, alLeft, 460);
  FAISelection.Parent := LAIHost;
  // alTop as in the chat: the selection sets its own height
  FAISelection.Align := alTop;
  FAISelection.OnStopRequest := AISelectionStopRequest;
  FAISelection.OnProviderChange := AISelectionProviderChange;
  LButtons := NewPanel(LPanel, alTop, 38);
  BAnalyze := NewButton(LButtons, TranslateStr(1876, 'Analyze with AI'),
    BAnalyzeClick, 170);
  BAnalyze.SetBounds(0, S(6), S(170), S(26));
  BStop := NewButton(LButtons, TranslateStr(1522, 'Stop'), BStopClick, 100);
  BStop.SetBounds(S(176), S(6), S(100), S(26));
  BStop.Enabled := False;
  LStatus := TLabel.Create(Self);
  LStatus.Parent := LButtons;
  LStatus.SetBounds(S(290), S(11), S(400), S(16));
  // Where the status goes, with all the tables (no analysis then)
  LAnalyzeNote := TLabel.Create(Self);
  LAnalyzeNote.Parent := LButtons;
  LAnalyzeNote.SetBounds(S(290), S(11), S(400), S(16));
  LAnalyzeNote.Font.Color := clGrayText;
  LAnalyzeNote.Caption := string(TranslateStr(1985,
    'Choose a subschema to analyze it.'));
  LAnalyzeNote.Visible := False;
  FWebResult := TRpWebMarkdownView.Create(Self);
  FWebResult.Parent := LPanel;
  FWebResult.Align := alClient;
end;

{ The file }

function TFRpLocalSchemasLCL.LoadFile(ARefresh: Boolean): Boolean;
var
  LExists: Boolean;
  LLoaded: TRpLocalSchemaFile;
  LTask: TRpCatalogReadTask;
begin
  Result := True;
  if not ARefresh then
  begin
    LLoaded := TRpLocalSchemaFile.Create;
    try
      LExists := LLoaded.LoadFromFile(FFileName);
    except
      LLoaded.Free;
      raise;
    end;
    FFile.Free;
    FFile := LLoaded;
    if FFile.Alias = '' then
      FFile.Alias := UpperCase(FDatabase.Alias);
    if FFile.Dialect = '' then
      FFile.Dialect := RpLocalDatabaseDialect(FDatabase);
    // Read from the database (and saved) the first time
    if LExists then
      Exit;
  end;
  // A large catalog reads again the columns of the tables in use
  LTask := TRpCatalogReadTask.Create(FReport.Params);
  RpLocalSchemaKeepList(FFile, LTask.Keep);
  if not RunRead(LTask, Format(string(TranslateStr(2040,
    'Reading the catalog of %s')), [FDatabase.Alias])) then
    Exit(False);
  try
    if LTask.Failed then
      raise Exception.Create(LTask.ErrorText);
    if ARefresh then
    begin
      // In memory, with what is being edited: Save writes it. The relations
      // pointed to the tables read before
      FRelations.Clear;
      FSuggestions.Clear;
      FEditForeignKey := nil;
    end;
    FFile.SetCatalog(LTask.Tables, LTask.Dialect);
    // The file owns them now
    LTask.Tables := nil;
    if FFile.Alias = '' then
      FFile.Alias := UpperCase(FDatabase.Alias);
    if not ARefresh then
      FFile.SaveToFile(FFileName);
  finally
    LTask.Free;
  end;
end;

function TFRpLocalSchemasLCL.RunRead(ATask: TRpReadTask;
  const ATitle: string): Boolean;
var
  LCursor: TCursor;
  LForm: TFRpReadProgressLCL;
  LStart: TDateTime;
  LCancelled: Boolean;
begin
  if FWorker = nil then
    FWorker := TRpReadWorker.Create(FDatabase);
  FWorker.Post(ATask);
  // A fast read shows no window
  LCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  try
    LStart := Now;
    while not ATask.Done and (MilliSecondsBetween(Now, LStart) < 300) do
      Sleep(10);
  finally
    Screen.Cursor := LCursor;
  end;
  LCancelled := False;
  if not ATask.Done then
  begin
    LForm := TFRpReadProgressLCL.CreateFor(Self, ATask, FWorker, ATitle);
    try
      LForm.ShowModal;
      LCancelled := LForm.CancelRequested;
      if LForm.GivenUp then
      begin
        // The worker frees the task when it ends, and then itself: the
        // next read takes a new one
        FWorker.Retire;
        FWorker := nil;
        Exit(False);
      end;
    finally
      LForm.Free;
    end;
  end;
  // Cancelled (stopped between rows, or read anyway after Cancel): as if
  // it had not been read
  Result := not (LCancelled or ATask.Cancelled);
  if not Result then
    ATask.Free;
end;

procedure TFRpLocalSchemasLCL.SaveFile;
begin
  if FFile.Alias = '' then
    FFile.Alias := UpperCase(FDatabase.Alias);
  FFile.SaveToFile(FFileName);
  FModified := False;
  FSaved := True;
end;

procedure TFRpLocalSchemasLCL.ShowInfo(const AText: string);
begin
  StatusInfo.SimpleText := AText;
  StatusInfo.Hint := AText;
end;

procedure TFRpLocalSchemasLCL.UpdateAnalyzeButton;
var
  LHasSchema: Boolean;
begin
  // All the tables (the dictionary) never go to the AI (5.7)
  LHasSchema := SelectedSchema <> nil;
  BAnalyze.Enabled := LHasSchema and (FAnalysis = nil) and (FGeneration = nil);
  // One request of the AI at a time
  if BGenerate <> nil then
    BGenerate.Enabled := (FAnalysis = nil) and (FGeneration = nil);
  LAnalyzeNote.Visible := not LHasSchema and (FGeneration = nil);
  LStatus.Visible := LHasSchema or (FGeneration <> nil);
end;

procedure TFRpLocalSchemasLCL.ShowAnalysisRunning(ARunning: Boolean);
begin
  BStop.Enabled := ARunning;
  FAISelection.SetInferenceProgress(ARunning);
  UpdateAnalyzeButton;
end;

procedure TFRpLocalSchemasLCL.Changed;
begin
  FModified := True;
  UpdateCounters;
end;

function TFRpLocalSchemasLCL.SelectedSchema: TRpLocalSubSchema;
begin
  Result := nil;
  if (ListSchemas.ItemIndex > 0) and (ListSchemas.ItemIndex <= FFile.SchemaCount) then
    Result := FFile.Schemas[ListSchemas.ItemIndex - 1];
end;

// The tables of the subschema (all of them without one); the caller frees it
function TFRpLocalSchemasLCL.SchemaTables: TStringList;
begin
  Result := TStringList.Create;
  Result.CaseSensitive := False;
  if SelectedSchema <> nil then
    Result.Assign(SelectedSchema.Tables)
  else
    FFile.GetTableNames(Result);
end;

// The plan of the account, not with the AI of an Agent (the one chosen in
// Validation)
function TFRpLocalSchemasLCL.PlanApplies: Boolean;
begin
  Result := (FAISelection = nil) or not SameText(FAISelection.AITier, 'LocalAgent');
end;

{ Filling }

procedure TFRpLocalSchemasLCL.FillSchemas(const ASelected: string);
var
  I: Integer;
begin
  FUpdating := True;
  try
    ListSchemas.Items.BeginUpdate;
    try
      ListSchemas.Items.Clear;
      ListSchemas.Items.Add(TranslateStr(1843, 'All the tables'));
      for I := 0 to FFile.SchemaCount - 1 do
        ListSchemas.Items.Add(FFile.Schemas[I].Name);
    finally
      ListSchemas.Items.EndUpdate;
    end;
    ListSchemas.ItemIndex := FFile.IndexOfSchema(ASelected) + 1;
  finally
    FUpdating := False;
  end;
  FillAll;
end;

procedure TFRpLocalSchemasLCL.FillAll;
var
  LSchema: TRpLocalSubSchema;
begin
  LSchema := SelectedSchema;
  FUpdating := True;
  try
    BDuplicate.Enabled := LSchema <> nil;
    BRename.Enabled := LSchema <> nil;
    BDelete.Enabled := LSchema <> nil;
    MemoDescription.Enabled := LSchema <> nil;
    if LSchema <> nil then
      MemoDescription.Text := LSchema.Description
    else
      MemoDescription.Text := '';
    LAllInfo.Visible := LSchema = nil;
    BAddTable.Enabled := LSchema <> nil;
    BRemoveTable.Enabled := LSchema <> nil;
    BAddAll.Enabled := LSchema <> nil;
    BClearColumns.Enabled := LSchema <> nil;
    if LSchema <> nil then
      LabelRelations.Caption := TranslateStr(1893, 'Relations of the subschema')
    else
      LabelRelations.Caption := TranslateStr(1850, 'Relations');
  finally
    FUpdating := False;
  end;
  UpdateAnalyzeButton;
  FillConnection;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
  UpdateCounters;
end;

procedure TFRpLocalSchemasLCL.FillConnection;
begin
  LConnection.Caption :=
    TranslateStr(1852, 'Alias') + ': ' + FDatabase.Alias + sLineBreak +
    TranslateStr(1853, 'Dialect') + ': ' + FFile.CloudDialect + sLineBreak +
    TranslateStr(1854, 'Read from the database') + ': ' + FFile.GeneratedUtc + sLineBreak +
    TranslateStr(1855, 'Tables in the catalog') + ': ' + IntToStr(FFile.TableCount) + sLineBreak +
    TranslateStr(1856, 'Schema file') + ': ' + FFileName;
  if FFile.UnreadTableCount > 0 then
    LConnection.Caption := LConnection.Caption + sLineBreak + sLineBreak +
      Format(string(TranslateStr(2032, 'Large catalog: %s tables. The columns ' +
      'of a table are read when it is used.')), [IntToStr(FFile.TableCount)]);
end;

procedure TFRpLocalSchemasLCL.FillTables;
var
  I: Integer;
  LChosen, LWords: TStringList;
  LName: string;
  LTable: TJSONObject;

  function SelectIn(AList: TListBox; ANames: TStrings): Boolean;
  var
    LIndex: Integer;
  begin
    LIndex := ANames.IndexOf(FTablesTable);
    Result := (FTablesTable <> '') and (LIndex >= 0);
    if Result and (LIndex < AList.Count) then
      AList.Selected[LIndex] := True;
  end;

  // Every word of the filter in the name or in the description
  function Matches(const AName: string; ATable: TJSONObject): Boolean;
  begin
    Result := (LWords.Count = 0) or RpWordsMatch(LWords, RpFoldText(AName),
      RpFoldText(JsonText(ATable, 'context')));
  end;

begin
  LChosen := SchemaTables;
  LWords := TStringList.Create;
  FUpdating := True;
  try
    // All the tables, walked once: the ones not chosen that match
    FAvailable.Clear;
    if SelectedSchema <> nil then
    begin
      LChosen.Sorted := True;
      RpFilterWords(EFilterAvailable.Text, LWords);
      for I := 0 to FFile.Tables.Count - 1 do
      begin
        if not (FFile.Tables.Items[I] is TJSONObject) then
          Continue;
        LTable := TJSONObject(FFile.Tables.Items[I]);
        LName := JsonText(LTable, 'name');
        if (LName <> '') and (LChosen.IndexOf(LName) < 0) and
          Matches(LName, LTable) then
          FAvailable.Add(LName);
      end;
      LChosen.Free;
      LChosen := SchemaTables;
    end;
    RpFilterWords(EFilterChosen.Text, LWords);
    FChosen.Clear;
    for I := 0 to LChosen.Count - 1 do
      if Matches(LChosen[I], FFile.FindTable(LChosen[I])) then
        FChosen.Add(LChosen[I]);
    ShowList(ListAvailable, FAvailable);
    ShowList(ListChosen, FChosen);
  finally
    FUpdating := False;
    LWords.Free;
    LChosen.Free;
  end;
  // The table described below is selected in the list it is in, and
  // forgotten when it is in neither: a new subschema showed the
  // description of the table chosen before with no table selected, and
  // typing there changed that table
  if not SelectIn(ListChosen, FChosen) and
    not SelectIn(ListAvailable, FAvailable) then
    FTablesTable := '';
  FillTableContext;
end;

procedure TFRpLocalSchemasLCL.FillTableContext;
var
  LTable: TJSONObject;
begin
  LTable := FFile.FindTable(FTablesTable);
  FUpdating := True;
  try
    MemoTableContext.Enabled := LTable <> nil;
    MemoTableContext.Text := JsonText(LTable, 'context');
    if LTable <> nil then
      LTableContext.Caption := TranslateStr(1860,
        'Description of the table (the same in every subschema)') + ': ' +
        JsonText(LTable, 'name')
    else
      LTableContext.Caption := TranslateStr(1860,
        'Description of the table (the same in every subschema)');
  finally
    FUpdating := False;
  end;
end;

procedure TFRpLocalSchemasLCL.FillColumnTables;
var
  I: Integer;
  LTables, LWords: TStringList;
begin
  LTables := SchemaTables;
  LWords := TStringList.Create;
  FUpdating := True;
  try
    // The words of the filter in the name or the description
    RpFilterWords(EFilterColumnTables.Text, LWords);
    if LWords.Count > 0 then
      for I := LTables.Count - 1 downto 0 do
        if not RpWordsMatch(LWords, RpFoldText(LTables[I]),
          RpFoldText(JsonText(FFile.FindTable(LTables[I]), 'context'))) then
          LTables.Delete(I);
    FColumnTables.Assign(LTables);
    ShowList(ListColumnTables, FColumnTables);
    if LTables.IndexOf(FColumnsTable) < 0 then
    begin
      // The first table read: in a large catalog opening the screen reads
      // nothing (a table is read when it is chosen)
      FColumnsTable := '';
      for I := 0 to LTables.Count - 1 do
        if FFile.ColumnsRead(LTables[I]) then
        begin
          FColumnsTable := LTables[I];
          Break;
        end;
      FColumn := '';
      ClearPreview;
    end;
    I := LTables.IndexOf(FColumnsTable);
    if I >= ListColumnTables.Count then
      I := -1;
    ListColumnTables.ItemIndex := I;
  finally
    FUpdating := False;
    LWords.Free;
    LTables.Free;
  end;
  FillColumns;
end;

// The text of a column of the Columns tab: the key mark and, for each
// relation it is a source of, the link mark, its target and whether it does
// not travel (the dimmed mark of the plan)
function TFRpLocalSchemasLCL.ColumnCaption(const AColumn: string): string;
var
  J, K: Integer;
  LForeignKey: TJSONObject;
  LForeignKeys, LSources: TJSONArray;
begin
  Result := AColumn;
  if SameText(JsonText(FFile.FindColumn(FColumnsTable, AColumn), 'isPrimaryKey'), 'true') then
    Result := Result + CKey;
  LForeignKeys := nil;
  if FFile.FindTable(FColumnsTable) <> nil then
    LForeignKeys := FFile.FindTable(FColumnsTable).Values['foreignKeys'] as TJSONArray;
  if LForeignKeys = nil then
    Exit;
  for J := 0 to LForeignKeys.Count - 1 do
    if LForeignKeys.Items[J] is TJSONObject then
    begin
      LForeignKey := TJSONObject(LForeignKeys.Items[J]);
      LSources := LForeignKey.Values['sourceColumns'] as TJSONArray;
      if LSources = nil then
        Continue;
      for K := 0 to LSources.Count - 1 do
        if SameText(LSources.Items[K].Value, AColumn) then
        begin
          Result := Result + CLink + JsonText(LForeignKey, 'targetTable');
          if not FFile.ForeignKeyTravels(SelectedSchema, FColumnsTable, LForeignKey) then
            Result := Result + ' (' + string(TranslateStr(1895, 'does not travel')) + ')';
          Break;
        end;
    end;
end;

procedure TFRpLocalSchemasLCL.FillColumns;
var
  I, LIndex: Integer;
  LNames, LWords: TStringList;
begin
  // A table of a large catalog shows its columns once read
  if (FColumnsTable <> '') and not FFile.ColumnsRead(FColumnsTable) then
    EnsureTableColumns(FColumnsTable);
  LNames := TStringList.Create;
  LWords := TStringList.Create;
  FUpdating := True;
  try
    FFile.GetColumnNames(FColumnsTable, LNames);
    RpFilterWords(EFilterColumns.Text, LWords);
    FShownColumns.Clear;
    CheckColumns.Items.BeginUpdate;
    try
      CheckColumns.Items.Clear;
      for I := 0 to LNames.Count - 1 do
      begin
        if (LWords.Count > 0) and not RpWordsMatch(LWords,
          RpFoldText(LNames[I]), RpFoldText(JsonText(FFile.FindColumn(
          FColumnsTable, LNames[I]), 'context'))) then
          Continue;
        LIndex := CheckColumns.Items.Add(ColumnCaption(LNames[I]));
        FShownColumns.Add(LNames[I]);
        CheckColumns.Checked[LIndex] := FFile.ColumnTravels(SelectedSchema,
          FColumnsTable, LNames[I]);
      end;
    finally
      CheckColumns.Items.EndUpdate;
    end;
    if FShownColumns.IndexOf(FColumn) < 0 then
      FColumn := '';
    CheckColumns.ItemIndex := FShownColumns.IndexOf(FColumn);
  finally
    FUpdating := False;
    LWords.Free;
    LNames.Free;
  end;
  FillColumnDetails;
end;

// After a column is chosen or left: the checks and the marks in place (the
// list is not made again inside its own event)
procedure TFRpLocalSchemasLCL.RefreshColumnChecks;
var
  I: Integer;
  LText: string;
begin
  FUpdating := True;
  try
    for I := 0 to FShownColumns.Count - 1 do
    begin
      LText := ColumnCaption(FShownColumns[I]);
      if CheckColumns.Items[I] <> LText then
        CheckColumns.Items[I] := LText;
      CheckColumns.Checked[I] := FFile.ColumnTravels(SelectedSchema,
        FColumnsTable, FShownColumns[I]);
    end;
  finally
    FUpdating := False;
  end;
end;

procedure TFRpLocalSchemasLCL.FillColumnDetails;
var
  I: Integer;
  LColumn: TJSONObject;
  LLabels, LSchemas, LValues: TStringList;
  LType: string;
begin
  LColumn := FFile.FindColumn(FColumnsTable, FColumn);
  LValues := TStringList.Create;
  LLabels := TStringList.Create;
  LSchemas := TStringList.Create;
  FUpdating := True;
  try
    // The editor of a cell would keep the text of the column shown before
    GridValues.EditorMode := False;
    EColumnName.Text := JsonText(LColumn, 'name');
    LType := JsonText(LColumn, 'dataType');
    if JsonText(LColumn, 'detectedType') <> '' then
      LType := LType + ' (' + JsonText(LColumn, 'detectedType') + ')';
    EColumnType.Text := LType;
    MemoColumnContext.Enabled := LColumn <> nil;
    MemoColumnContext.Text := JsonText(LColumn, 'context');
    GridValues.Enabled := LColumn <> nil;
    BAddValue.Enabled := LColumn <> nil;
    BDeleteValue.Enabled := LColumn <> nil;
    if LColumn <> nil then
    begin
      FFile.GetAllowedValues(FColumnsTable, FColumn, LValues, LLabels);
      FFile.GetSchemasWithColumn(FColumnsTable, FColumn, SelectedSchema, LSchemas);
    end;
    if LSchemas.Count > 0 then
    begin
      LType := '';
      for I := 0 to LSchemas.Count - 1 do
      begin
        if LType <> '' then
          LType := LType + ', ';
        LType := LType + LSchemas[I];
      end;
      LAlsoIn.Caption := Format(TranslateStr(1863, 'Also in: %s'), [LType]);
    end
    else
      LAlsoIn.Caption := '';
    GridValues.RowCount := LValues.Count + 2;
    for I := 0 to LValues.Count - 1 do
    begin
      GridValues.Cells[0, I + 1] := LValues[I];
      GridValues.Cells[1, I + 1] := LLabels[I];
    end;
    GridValues.Cells[0, LValues.Count + 1] := '';
    GridValues.Cells[1, LValues.Count + 1] := '';
    BPreview.Enabled := FColumnsTable <> '';
  finally
    FUpdating := False;
    LSchemas.Free;
    LLabels.Free;
    LValues.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.FillRelations;
var
  I: Integer;
begin
  FRelations.Clear;
  FSuggestions.Clear;
  FFile.GetRelations(SelectedSchema, FRelations);
  FFile.GetSuggestedRelations(SelectedSchema, FSuggestions);
  FUpdating := True;
  try
    ListRelations.Items.BeginUpdate;
    try
      ListRelations.Items.Clear;
      for I := 0 to FRelations.Count - 1 do
        ListRelations.Items.Add(RelationCaption(TRpLocalRelation(FRelations[I])));
    finally
      ListRelations.Items.EndUpdate;
    end;
    ListSuggestions.Items.BeginUpdate;
    try
      ListSuggestions.Items.Clear;
      for I := 0 to FSuggestions.Count - 1 do
        ListSuggestions.Items.Add(RelationCaption(TRpLocalRelation(FSuggestions[I])));
    finally
      ListSuggestions.Items.EndUpdate;
    end;
    BComplete.Enabled := FSuggestions.Count > 0;
    BDiscard.Enabled := False;
    BDeleteSuggestion.Enabled := False;
    MemoRelationContext.Text := '';
    MemoRelationContext.Enabled := False;
    BDeleteRelation.Enabled := False;
    // The relation being changed may be gone: chosen again to change it
    FEditSource := '';
    FEditForeignKey := nil;
    BUpdateRelation.Enabled := False;
  finally
    FUpdating := False;
  end;
end;

procedure TFRpLocalSchemasLCL.FillRelationTables;
var
  I: Integer;
  LTables: TStringList;
begin
  // From a table of the subschema to any table of the dictionary (Add
  // relation brings the target, as Complete does). In a large catalog, the
  // tables read (100.000 items in a combo take seconds and can not be
  // used): a table is read when it is added or chosen in Columns
  LTables := SchemaTables;
  try
    if FFile.UnreadTableCount > 0 then
      for I := LTables.Count - 1 downto 0 do
        if not FFile.ColumnsRead(LTables[I]) then
          LTables.Delete(I);
    LTables.Sort;
    ComboSource.Items.Assign(LTables);
    FFile.GetTableNames(LTables);
    if FFile.UnreadTableCount > 0 then
      for I := LTables.Count - 1 downto 0 do
        if not FFile.ColumnsRead(LTables[I]) then
          LTables.Delete(I);
    LTables.Sort;
    ComboTarget.Items.Assign(LTables);
    ComboSourceColumn.Items.Clear;
    ComboTargetColumn.Items.Clear;
    FPairSource.Clear;
    FPairTarget.Clear;
    ListPairs.Items.Clear;
  finally
    LTables.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.UpdateCounters;
var
  LTables, LWidest, LMaxTables, LMaxColumns: Integer;
  LTablesOver, LColumnsOver: Boolean;
begin
  if SelectedSchema <> nil then
    FFile.GetSchemaSize(SelectedSchema.Name, LTables, LWidest)
  else
    FFile.GetSchemaSize('', LTables, LWidest);
  LMaxTables := 0;
  LMaxColumns := 0;
  // No limit with the AI of an Agent
  if PlanApplies then
    TRpAuthManager.Instance.GetSchemaLimits(LMaxTables, LMaxColumns);
  LTablesOver := (LMaxTables > 0) and (LTables > LMaxTables);
  LColumnsOver := (LMaxColumns > 0) and (LWidest > LMaxColumns);
  LTablesCounter.Caption := Format(TranslateStr(1883, 'Tables: %s'),
    [CounterText(LTables, LMaxTables)]);
  LColumnsCounter.Caption := Format(TranslateStr(1884,
    'Columns of the widest table: %s'), [CounterText(LWidest, LMaxColumns)]);
  if LTablesOver then
    LTablesCounter.Font.Color := clRed
  else
    LTablesCounter.Font.Color := clWindowText;
  if LColumnsOver then
    LColumnsCounter.Font.Color := clRed
  else
    LColumnsCounter.Font.Color := clWindowText;
  LPlanWarning.Visible := LTablesOver or LColumnsOver;
end;

{ Left: the subschemas }

procedure TFRpLocalSchemasLCL.ListSchemasClick(Sender: TObject);
begin
  if FUpdating then
    Exit;
  // What the last import or export said is about another subschema
  ShowInfo('');
  if ListSchemas.ItemIndex < 0 then
    ListSchemas.ItemIndex := 0;
  FillAll;
end;

function TFRpLocalSchemasLCL.AddNewSchema: Boolean;
var
  LName: string;
begin
  Result := False;
  ShowInfo('');
  LName := '';
  LName := RpInputBox(TranslateStr(1887, 'New subschema'), TranslateStr(544, 'Name'), LName);
  if LName = '' then
    Exit;
  LName := Trim(LName);
  if LName = '' then
    Exit;
  FFile.AddSchema(LName);
  FModified := True;
  FillSchemas(LName);
  Pages.ActivePageIndex := 1;
  Result := True;
end;

procedure TFRpLocalSchemasLCL.BAddClick(Sender: TObject);
begin
  AddNewSchema;
end;

procedure TFRpLocalSchemasLCL.BDuplicateClick(Sender: TObject);
var
  LName: string;
begin
  ShowInfo('');
  if SelectedSchema = nil then
    Exit;
  LName := SelectedSchema.Name + ' (2)';
  LName := RpInputBox(TranslateStr(1847, 'Duplicate...'), TranslateStr(544, 'Name'), LName);
  if LName = '' then
    Exit;
  LName := Trim(LName);
  if LName = '' then
    Exit;
  FFile.DuplicateSchema(ListSchemas.ItemIndex - 1, LName);
  FModified := True;
  FillSchemas(LName);
end;

procedure TFRpLocalSchemasLCL.BRenameClick(Sender: TObject);
var
  LName: string;
begin
  ShowInfo('');
  if SelectedSchema = nil then
    Exit;
  LName := SelectedSchema.Name;
  LName := RpInputBox(TranslateStr(151, 'Rename'), TranslateStr(544, 'Name'), LName);
  if LName = '' then
    Exit;
  LName := Trim(LName);
  if (LName = '') or (LName = SelectedSchema.Name) then
    Exit;
  FFile.RenameSchema(ListSchemas.ItemIndex - 1, LName);
  FModified := True;
  FillSchemas(LName);
end;

procedure TFRpLocalSchemasLCL.BDeleteClick(Sender: TObject);
begin
  ShowInfo('');
  if SelectedSchema = nil then
    Exit;
  if RpMessageBox(Format(TranslateStr(1888, 'Delete the subschema %s?'),
    [SelectedSchema.Name]), '', [smbYes, smbNo], smsWarning, smbNo, smbNo) <> smbYes then
    Exit;
  FFile.DeleteSchema(ListSchemas.ItemIndex - 1);
  FModified := True;
  FillSchemas('');
end;

function SchemaFileFilter: string;
begin
  Result := string(TranslateStr(1939, 'Schema files')) + ' (*.json)|*.json';
end;

// The dialog is titled as the button that opens it, without its dots
function DialogTitle(const ACaption: string): string;
begin
  Result := Trim(StringReplace(ACaption, '...', '', [rfReplaceAll]));
end;

procedure TFRpLocalSchemasLCL.BExportClick(Sender: TObject);
var
  LDialog: TSaveDialog;
  LSchemaName: string;
begin
  // What travels, as it is on screen (saved or not); all the tables are
  // named after the alias
  LSchemaName := '';
  if SelectedSchema <> nil then
    LSchemaName := SelectedSchema.Name;
  if FFile.Alias = '' then
    FFile.Alias := UpperCase(FDatabase.Alias);
  LDialog := TSaveDialog.Create(Self);
  try
    LDialog.Title := DialogTitle(BExport.Caption);
    LDialog.Filter := SchemaFileFilter;
    LDialog.DefaultExt := 'json';
    LDialog.FileName := RpExportSchemaFileName(FFile, LSchemaName);
    LDialog.Options := LDialog.Options + [ofOverwritePrompt, ofPathMustExist];
    if not LDialog.Execute then
      Exit;
    RpExportSchemaToFile(FFile, LSchemaName, LDialog.FileName);
    ShowInfo(Format(string(TranslateStr(1935, 'Exported to %s.')),
      [LDialog.FileName]));
  finally
    LDialog.Free;
  end;
end;

{ The values of the templates }

// The value of a placeholder of the templates of a schema to import that
// the catalog has several values of, chosen by the user: '' when cancelled
function ChooseTemplateValue(AOwner: TComponent; const APlaceholder: string;
  AValues: TStrings): string;
var
  LBottom, LButtons: TPanel;
  LButton: TButton;
  LForm: TForm;
  LLabel: TLabel;
  LList: TListBox;

  function S(AValue: Integer): Integer;
  begin
    Result := (AValue * Screen.PixelsPerInch) div 96;
  end;

begin
  Result := '';
  LForm := TForm.CreateNew(AOwner);
  try
    LForm.Caption := string(TranslateStr(2029, 'Template value'));
    LForm.Position := poScreenCenter;
    LForm.BorderIcons := [biSystemMenu];
    LForm.Width := S(460);
    LForm.Height := S(320);
    LForm.Constraints.MinWidth := S(320);
    LForm.Constraints.MinHeight := S(220);
    LBottom := TPanel.Create(LForm);
    LBottom.Parent := LForm;
    LBottom.BevelOuter := bvNone;
    LBottom.Caption := '';
    LBottom.Align := alBottom;
    LBottom.Height := S(44);
    LButtons := TPanel.Create(LForm);
    LButtons.Parent := LBottom;
    LButtons.BevelOuter := bvNone;
    LButtons.Caption := '';
    LButtons.Align := alRight;
    LButtons.Width := S(216);
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(93, 'OK'));
    LButton.ModalResult := mrOk;
    LButton.Default := True;
    LButton.SetBounds(S(4), S(9), S(96), S(26));
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(94, 'Cancel'));
    LButton.ModalResult := mrCancel;
    LButton.Cancel := True;
    LButton.SetBounds(S(110), S(9), S(96), S(26));
    LLabel := TLabel.Create(LForm);
    LLabel.Parent := LForm;
    LLabel.Align := alTop;
    LLabel.BorderSpacing.Left := S(10);
    LLabel.BorderSpacing.Top := S(10);
    LLabel.BorderSpacing.Right := S(10);
    LLabel.BorderSpacing.Bottom := S(4);
    LLabel.AutoSize := False;
    LLabel.WordWrap := True;
    LLabel.Height := S(54);
    LLabel.Caption := Format(string(TranslateStr(2030, 'The schema builds ' +
      'the names of its tables with %s, and this database has several ' +
      'values. Choose one:')), ['{' + APlaceholder + '}']);
    LList := TListBox.Create(LForm);
    LList.Parent := LForm;
    LList.Align := alClient;
    LList.BorderSpacing.Left := S(10);
    LList.BorderSpacing.Top := S(4);
    LList.BorderSpacing.Right := S(10);
    LList.Items.Assign(AValues);
    LList.ItemIndex := 0;
    if (LForm.ShowModal = mrOk) and (LList.ItemIndex >= 0) then
      Result := LList.Items[LList.ItemIndex];
  finally
    LForm.Free;
  end;
end;

// AChosen gets the values for the templates of a schema to import that the
// catalog has several values of ('NAME=value'): the user chooses them, the
// others are not asked. False when the user cancels one
function ChooseTemplateValues(AOwner: TComponent; AFile: TRpLocalSchemaFile;
  const AJson: string; AChosen: TStrings): Boolean;
var
  I: Integer;
  LNames, LValues: TStringList;
  LValue: string;
begin
  Result := True;
  AChosen.Clear;
  LNames := TStringList.Create;
  LValues := TStringList.Create;
  try
    RpImportPlaceholders(AFile, AJson, LNames);
    for I := 0 to LNames.Count - 1 do
    begin
      RpImportPlaceholderValues(AFile, AJson, LNames[I], LValues);
      if LValues.Count < 2 then
        Continue;
      LValue := ChooseTemplateValue(AOwner, LNames[I], LValues);
      if LValue = '' then
        Exit(False);
      AChosen.Add(LNames[I] + '=' + LValue);
    end;
  finally
    LValues.Free;
    LNames.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.BImportClick(Sender: TObject);
var
  LCount: Integer;
  LDialog: TOpenDialog;
  LJson, LName: string;
  LSkipped, LValues: TStringList;
begin
  LDialog := TOpenDialog.Create(Self);
  LSkipped := TStringList.Create;
  LValues := TStringList.Create;
  try
    LDialog.Title := DialogTitle(BImport.Caption);
    LDialog.Filter := SchemaFileFilter;
    LDialog.DefaultExt := 'json';
    LDialog.Options := LDialog.Options + [ofFileMustExist];
    if not LDialog.Execute then
      Exit;
    LJson := RpReadSchemaFile(LDialog.FileName);
    if not ChooseTemplateValues(Self, FFile, LJson, LValues) then
      Exit;
    // A large catalog reads the columns of the tables it uses first
    RpImportTableNames(FFile, LJson, LValues, LSkipped);
    if not EnsureColumns(LSkipped) then
      Exit;
    LCount := RpImportSchemaJson(FFile, LJson, LDialog.FileName, LName,
      LSkipped, LValues);
    if LCount < 0 then
    begin
      RpMessageBox(string(TranslateStr(1938,
        'The file is not a schema exported by Reportman AI.')), '', [smbOK], smsCritical);
      Exit;
    end;
    ImportDone(LCount, LName, LSkipped, LValues);
  finally
    LValues.Free;
    LSkipped.Free;
    LDialog.Free;
  end;
end;

{ Export all / Import all (spec X) }

// What Import all does when the connection has something written already:
// 0 cancel, 1 merge, 2 replace
function ChooseImportAllMode(AOwner: TComponent; AHave, ABrings: Integer): Integer;
var
  LBottom, LButtons: TPanel;
  LButton: TButton;
  LForm: TForm;
  LLabel: TLabel;

  function S(AValue: Integer): Integer;
  begin
    Result := (AValue * Screen.PixelsPerInch) div 96;
  end;

  // Below the ones before it: a Top past them before aligning (the same
  // order in both designers)
  function NewText(const AText: string; AHeight: Integer): TLabel;
  begin
    Result := TLabel.Create(LForm);
    Result.Parent := LForm;
    Result.Top := LForm.ClientHeight;
    Result.Align := alTop;
    Result.BorderSpacing.Left := S(10);
    Result.BorderSpacing.Top := S(10);
    Result.BorderSpacing.Right := S(10);
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Height := S(AHeight);
    Result.Caption := AText;
  end;

begin
  Result := 0;
  LForm := TForm.CreateNew(AOwner);
  try
    LForm.Caption := StringReplace(string(TranslateStr(2044, 'Import all...')),
      '...', '', []);
    LForm.Position := poScreenCenter;
    LForm.BorderIcons := [biSystemMenu];
    LForm.Width := S(520);
    LForm.Height := S(300);
    LForm.Constraints.MinWidth := S(420);
    LForm.Constraints.MinHeight := S(260);
    LBottom := TPanel.Create(LForm);
    LBottom.Parent := LForm;
    LBottom.BevelOuter := bvNone;
    LBottom.Caption := '';
    LBottom.Align := alBottom;
    LBottom.Height := S(44);
    LButtons := TPanel.Create(LForm);
    LButtons.Parent := LBottom;
    LButtons.BevelOuter := bvNone;
    LButtons.Caption := '';
    LButtons.Align := alRight;
    LButtons.Width := S(326);
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(2048, 'Merge'));
    LButton.ModalResult := mrYes;
    LButton.Default := True;
    LButton.SetBounds(S(4), S(9), S(100), S(26));
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(2049, 'Replace'));
    LButton.ModalResult := mrNo;
    LButton.SetBounds(S(112), S(9), S(100), S(26));
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(94, 'Cancel'));
    LButton.ModalResult := mrCancel;
    LButton.Cancel := True;
    LButton.SetBounds(S(220), S(9), S(100), S(26));
    // The question, then what each answer does
    LLabel := NewText(Format(string(TranslateStr(2047, 'This connection ' +
      'already has local schemas (%s subschemas) and the file brings %s. What ' +
      'do you want to do?')), [IntToStr(AHave), IntToStr(ABrings)]), 40);
    LLabel.Font.Style := [fsBold];
    NewText(string(TranslateStr(2050, 'Merge: the subschemas of the ' +
      'file are added, and one with the name of one you have replaces it. In ' +
      'descriptions and allowed values the file wins where it has them; the ' +
      'rest of yours stays.')), 54);
    NewText(string(TranslateStr(2051, 'Replace: your subschemas, ' +
      'descriptions, allowed values and relations by hand go, and those of the ' +
      'file come in. The tables and columns are always those of this database.')), 54);
    case LForm.ShowModal of
      mrYes:
        Result := 1;
      mrNo:
        Result := 2;
    end;
  finally
    LForm.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.BExportAllClick(Sender: TObject);
var
  LDialog: TSaveDialog;
begin
  if FFile.Alias = '' then
    FFile.Alias := UpperCase(FDatabase.Alias);
  LDialog := TSaveDialog.Create(Self);
  try
    LDialog.Title := DialogTitle(BExportAll.Caption);
    LDialog.Filter := SchemaFileFilter;
    LDialog.DefaultExt := 'json';
    // The name of the file of the connection (dbxschemas/<ALIAS>.json)
    LDialog.FileName := ExtractFileName(RpLocalSchemaFileName(FDatabase));
    LDialog.Options := LDialog.Options + [ofOverwritePrompt, ofPathMustExist];
    if not LDialog.Execute then
      Exit;
    // What is on screen, saved or not
    RpExportAllToFile(FFile, LDialog.FileName);
    ShowInfo(Format(string(TranslateStr(1935, 'Exported to %s.')),
      [LDialog.FileName]));
  finally
    LDialog.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.BImportAllClick(Sender: TObject);
var
  LAdded, LReplaced, LMode: Integer;
  LDialog: TOpenDialog;
  LJson, LText: string;
  LNames, LSkipped: TStringList;
begin
  ShowInfo('');
  LDialog := TOpenDialog.Create(Self);
  LNames := TStringList.Create;
  LSkipped := TStringList.Create;
  try
    LDialog.Title := DialogTitle(BImportAll.Caption);
    LDialog.Filter := SchemaFileFilter;
    LDialog.DefaultExt := 'json';
    LDialog.Options := LDialog.Options + [ofFileMustExist];
    if not LDialog.Execute then
      Exit;
    LJson := RpReadSchemaFile(LDialog.FileName);
    if not RpIsLocalSchemaFileJson(LJson) then
    begin
      RpMessageBox(string(TranslateStr(2053, 'The file is not a file of ' +
        'local schemas saved with Export all (a subschema is brought with ' +
        'Import...).')), '', [smbOK], smsCritical);
      Exit;
    end;
    RpImportAllSchemaNames(LJson, LNames);
    // Something written here already: merge, replace or nothing
    LMode := 1;
    if RpLocalSchemaHasContent(FFile) then
      LMode := ChooseImportAllMode(Self, FFile.SchemaCount, LNames.Count);
    if LMode = 0 then
      Exit;
    // A large catalog reads the columns of the tables of the file first
    RpImportAllUnreadTables(FFile, LJson, LSkipped);
    if not EnsureColumns(LSkipped) then
      Exit;
    LSkipped.Clear;
    RpImportAllSchemas(FFile, LJson, LMode = 2, LSkipped, LAdded, LReplaced);
    // Not saved: Save writes it, closing asks
    FModified := True;
    if LNames.Count > 0 then
      FillSchemas(LNames[0])
    else
      FillSchemas('');
    LText := Format(string(TranslateStr(2052, 'Imported %s subschemas (%s ' +
      'replaced one with the same name). Save to keep them.')),
      [IntToStr(LAdded), IntToStr(LReplaced)]);
    if LSkipped.Count > 0 then
      LText := LText + ' ' + Format(string(TranslateStr(1937,
        'Not in the database, not imported: %s')), [RpShortNameList(LSkipped, 8)]);
    ShowInfo(LText);
    if LSkipped.Count > 0 then
      RpMessageBox(LText);
  finally
    LSkipped.Free;
    LNames.Free;
    LDialog.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.ImportDone(ACount: Integer; const AName: string;
  ASkipped, AValues: TStrings);
var
  LText: string;
begin
  // None of its tables is in this database: nothing was created, and the
  // user is told it does not match
  if ACount = 0 then
  begin
    RpMessageBox(Format(string(TranslateStr(1993, 'None of the tables of %s ' +
      'is in this database: it does not match it, so no subschema was ' +
      'created.')), [AName]), '', [smbOK], smsWarning);
    Exit;
  end;
  // A new subschema, chosen and not saved: Save writes it, closing asks
  FModified := True;
  FillSchemas(AName);
  Pages.ActivePageIndex := 1;
  LText := Format(string(TranslateStr(1936,
    'Imported as %s: %s tables. Save to keep it.')), [AName, IntToStr(ACount)]);
  // The values a template took (the company of a Dynamics BC) are said with
  // what was left out
  if AValues.Count > 0 then
    LText := LText + ' ' + Format(string(TranslateStr(2031,
      'Template values: %s')), [RpTemplateValuesText(AValues)]) + '.';
  if ASkipped.Count > 0 then
    LText := LText + ' ' + Format(string(TranslateStr(1937,
      'Not in the database, not imported: %s')), [RpShortNameList(ASkipped, 8)]);
  ShowInfo(LText);
  if (ASkipped.Count > 0) or (AValues.Count > 0) then
    RpMessageBox(LText);
end;

{ The library of Reportman AI }

type
  // The categories of the library and their schemas: one is chosen. Each
  // schema says how many of its tables this database has, and the one that
  // matches it best is chosen at first (spec D2)
  TFRpSchemaLibraryLCL = class(TForm)
  private
    FLibrary: TJSONArray;
    // 'id=matched,total' of the schemas read
    FCoverage: TStringList;
    ComboCategory: TComboBox;
    LDescription: TLabel;
    LDetected: TLabel;
    LSchemaLabel: TLabel;
    ListSchemas: TListView;
    BOK: TButton;
    function S(AValue: Integer): Integer;
    function Coverage(ASchema: TJSONObject; out AMatched,
      ATotal: Integer): Boolean;
    procedure ChooseDetected;
    procedure FillSchemas;
    procedure ComboCategoryChange(Sender: TObject);
    procedure ListSchemasSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure ListSchemasDblClick(Sender: TObject);
  public
    // AIds and AFullSchemas: the schemas read and their fullSchema, to
    // measure them against the catalog of AFile
    constructor CreateFor(AOwner: TComponent; ALibrary: TJSONArray;
      AFile: TRpLocalSchemaFile; AIds, AFullSchemas: TStrings);
    destructor Destroy; override;
    function SelectedId: Int64;
    function SelectedName: string;
  end;

function TFRpSchemaLibraryLCL.S(AValue: Integer): Integer;
begin
  Result := (AValue * Screen.PixelsPerInch) div 96;
end;

constructor TFRpSchemaLibraryLCL.CreateFor(AOwner: TComponent;
  ALibrary: TJSONArray; AFile: TRpLocalSchemaFile; AIds,
  AFullSchemas: TStrings);
var
  I, LMatched, LTotal: Integer;
  LTop, LBottom, LButtons: TPanel;
  LLabel: TLabel;
  LColumn: TListColumn;
  LCancel: TButton;
begin
  inherited CreateNew(AOwner);
  FLibrary := ALibrary;
  FCoverage := TStringList.Create;
  for I := 0 to AIds.Count - 1 do
  begin
    RpImportCoverage(AFile, AFullSchemas[I], LMatched, LTotal);
    FCoverage.Add(AIds[I] + '=' + IntToStr(LMatched) + ',' + IntToStr(LTotal));
  end;
  Caption := string(TranslateStr(1988, 'Schema library'));
  Position := poScreenCenter;
  BorderIcons := [biSystemMenu];
  Width := S(620);
  Height := S(460);
  Constraints.MinWidth := S(420);
  Constraints.MinHeight := S(320);
  // Bottom: OK and Cancel at the right
  LBottom := TPanel.Create(Self);
  LBottom.Parent := Self;
  LBottom.BevelOuter := bvNone;
  LBottom.Caption := '';
  LBottom.Align := alBottom;
  LBottom.Height := S(44);
  LButtons := TPanel.Create(Self);
  LButtons.Parent := LBottom;
  LButtons.BevelOuter := bvNone;
  LButtons.Caption := '';
  LButtons.Align := alRight;
  LButtons.Width := S(216);
  BOK := TButton.Create(Self);
  BOK.Parent := LButtons;
  BOK.Caption := string(TranslateStr(93, 'OK'));
  BOK.ModalResult := mrOk;
  BOK.Default := True;
  BOK.Enabled := False;
  BOK.SetBounds(S(4), S(9), S(96), S(26));
  LCancel := TButton.Create(Self);
  LCancel.Parent := LButtons;
  LCancel.Caption := string(TranslateStr(94, 'Cancel'));
  LCancel.ModalResult := mrCancel;
  LCancel.Cancel := True;
  LCancel.SetBounds(S(110), S(9), S(96), S(26));
  // Top: the category and its description (alTop, in the order they are
  // made)
  LTop := TPanel.Create(Self);
  LTop.Parent := Self;
  LTop.BevelOuter := bvNone;
  LTop.Caption := '';
  LTop.Align := alTop;
  LTop.Height := S(104);
  LTop.BorderWidth := S(8);
  LLabel := TLabel.Create(Self);
  LLabel.Parent := LTop;
  LLabel.Caption := string(TranslateStr(241, 'Category'));
  LLabel.Top := 0;
  LLabel.Align := alTop;
  ComboCategory := TComboBox.Create(Self);
  ComboCategory.Parent := LTop;
  ComboCategory.Style := csDropDownList;
  ComboCategory.Top := S(1000);
  ComboCategory.Align := alTop;
  ComboCategory.OnChange := ComboCategoryChange;
  LDescription := TLabel.Create(Self);
  LDescription.Parent := LTop;
  LDescription.AutoSize := False;
  LDescription.WordWrap := True;
  LDescription.Font.Color := clGrayText;
  LDescription.Height := S(30);
  LDescription.Top := S(2000);
  LDescription.Align := alTop;
  // The schema that matches this database (ChooseDetected)
  LDetected := TLabel.Create(Self);
  LDetected.Parent := LTop;
  LDetected.AutoSize := False;
  LDetected.WordWrap := True;
  LDetected.Font.Style := [fsBold];
  LDetected.Height := S(22);
  LDetected.Top := S(2500);
  LDetected.Align := alTop;
  LDetected.Visible := False;
  LSchemaLabel := TLabel.Create(Self);
  LSchemaLabel.Parent := LTop;
  LSchemaLabel.Caption := string(TranslateStr(1528, 'Schema'));
  LSchemaLabel.Top := S(3000);
  LSchemaLabel.Align := alTop;
  ListSchemas := TListView.Create(Self);
  ListSchemas.Parent := Self;
  ListSchemas.Align := alClient;
  ListSchemas.BorderSpacing.Left := S(10);
  ListSchemas.BorderSpacing.Right := S(10);
  ListSchemas.ViewStyle := vsReport;
  ListSchemas.ReadOnly := True;
  ListSchemas.RowSelect := True;
  ListSchemas.HideSelection := False;
  LColumn := ListSchemas.Columns.Add;
  LColumn.Caption := string(TranslateStr(544, 'Name'));
  LColumn.Width := S(310);
  LColumn := ListSchemas.Columns.Add;
  LColumn.Caption := string(TranslateStr(91, 'Version'));
  LColumn.Width := S(90);
  LColumn := ListSchemas.Columns.Add;
  LColumn.Caption := string(TranslateStr(2026, 'In this database'));
  LColumn.Width := S(150);
  ListSchemas.OnSelectItem := ListSchemasSelectItem;
  ListSchemas.OnDblClick := ListSchemasDblClick;
  for I := 0 to FLibrary.Count - 1 do
    if FLibrary.Items[I] is TJSONObject then
      ComboCategory.Items.AddObject(JsonText(TJSONObject(FLibrary.Items[I]),
        'name'), FLibrary.Items[I]);
  if ComboCategory.Items.Count > 0 then
    ComboCategory.ItemIndex := 0;
  FillSchemas;
  ChooseDetected;
  if LDetected.Visible then
    LTop.Height := LTop.Height + LDetected.Height;
end;

destructor TFRpSchemaLibraryLCL.Destroy;
begin
  FCoverage.Free;
  inherited Destroy;
end;

function TFRpSchemaLibraryLCL.Coverage(ASchema: TJSONObject; out AMatched,
  ATotal: Integer): Boolean;
var
  LText: string;
begin
  AMatched := 0;
  ATotal := 0;
  LText := FCoverage.Values[JsonText(ASchema, 'id')];
  Result := LText <> '';
  if Result then
  begin
    AMatched := StrToIntDef(Copy(LText, 1, Pos(',', LText) - 1), 0);
    ATotal := StrToIntDef(Copy(LText, Pos(',', LText) + 1, Length(LText)), 0);
  end;
end;

// The schema written for this database chosen, and said: the detected one
// with more tables in it, then the one with more of its own, then the first
// in the library
procedure TFRpSchemaLibraryLCL.ChooseDetected;
var
  I, J, LBestCategory, LBestMatched, LBestTotal, LMatched, LTotal: Integer;
  LBest, LSchema: TJSONObject;
  LSchemas: TJSONValue;
begin
  LBest := nil;
  LBestCategory := -1;
  LBestMatched := 0;
  LBestTotal := 1;
  for I := 0 to ComboCategory.Items.Count - 1 do
  begin
    LSchemas := TJSONObject(ComboCategory.Items.Objects[I]).Values['schemas'];
    if not (LSchemas is TJSONArray) then
      Continue;
    for J := 0 to TJSONArray(LSchemas).Count - 1 do
    begin
      if not (TJSONArray(LSchemas).Items[J] is TJSONObject) then
        Continue;
      LSchema := TJSONObject(TJSONArray(LSchemas).Items[J]);
      if not Coverage(LSchema, LMatched, LTotal) or
        not RpImportCoverageDetected(LMatched, LTotal) then
        Continue;
      if (LMatched > LBestMatched) or ((LMatched = LBestMatched) and
        (LMatched * LBestTotal > LBestMatched * LTotal)) then
      begin
        LBest := LSchema;
        LBestCategory := I;
        LBestMatched := LMatched;
        LBestTotal := LTotal;
      end;
    end;
  end;
  if LBest = nil then
    Exit;
  ComboCategory.ItemIndex := LBestCategory;
  FillSchemas;
  for I := 0 to ListSchemas.Items.Count - 1 do
    if ListSchemas.Items[I].Data = Pointer(LBest) then
    begin
      ListSchemas.Items[I].Selected := True;
      ListSchemas.Items[I].Focused := True;
      Break;
    end;
  LDetected.Caption := Format(string(TranslateStr(2028, 'Detected: %s, ' +
    'schema %s (%s of %s tables are in this database)')),
    [ComboCategory.Items[LBestCategory], JsonText(LBest, 'name'),
    IntToStr(LBestMatched), IntToStr(LBestTotal)]);
  // Shown above "Schema" (a control of alTop shown later goes where its Top
  // says)
  LDetected.Top := LSchemaLabel.Top - 1;
  LDetected.Visible := True;
  BOK.Enabled := ListSchemas.Selected <> nil;
end;

procedure TFRpSchemaLibraryLCL.FillSchemas;
var
  I, LMatched, LTotal: Integer;
  LCategory, LSchema: TJSONObject;
  LSchemas: TJSONValue;
  LItem: TListItem;
begin
  ListSchemas.Items.BeginUpdate;
  try
    ListSchemas.Items.Clear;
    LDescription.Caption := '';
    if ComboCategory.ItemIndex < 0 then
      Exit;
    LCategory := TJSONObject(ComboCategory.Items.Objects[ComboCategory.ItemIndex]);
    LDescription.Caption := JsonText(LCategory, 'description');
    LSchemas := LCategory.Values['schemas'];
    if not (LSchemas is TJSONArray) then
      Exit;
    for I := 0 to TJSONArray(LSchemas).Count - 1 do
    begin
      if not (TJSONArray(LSchemas).Items[I] is TJSONObject) then
        Continue;
      LSchema := TJSONObject(TJSONArray(LSchemas).Items[I]);
      LItem := ListSchemas.Items.Add;
      LItem.Caption := JsonText(LSchema, 'name');
      LItem.SubItems.Add(JsonText(LSchema, 'version'));
      if Coverage(LSchema, LMatched, LTotal) then
        LItem.SubItems.Add(Format(string(TranslateStr(2027, '%s of %s')),
          [IntToStr(LMatched), IntToStr(LTotal)]))
      else
        LItem.SubItems.Add('');
      LItem.Data := Pointer(LSchema);
    end;
  finally
    ListSchemas.Items.EndUpdate;
  end;
  BOK.Enabled := ListSchemas.Selected <> nil;
end;

procedure TFRpSchemaLibraryLCL.ComboCategoryChange(Sender: TObject);
begin
  FillSchemas;
end;

procedure TFRpSchemaLibraryLCL.ListSchemasSelectItem(Sender: TObject;
  Item: TListItem; Selected: Boolean);
begin
  BOK.Enabled := ListSchemas.Selected <> nil;
end;

procedure TFRpSchemaLibraryLCL.ListSchemasDblClick(Sender: TObject);
begin
  if ListSchemas.Selected <> nil then
    ModalResult := mrOk;
end;

function TFRpSchemaLibraryLCL.SelectedId: Int64;
begin
  Result := 0;
  if ListSchemas.Selected <> nil then
    Result := StrToInt64Def(JsonText(TJSONObject(ListSchemas.Selected.Data),
      'id'), 0);
end;

function TFRpSchemaLibraryLCL.SelectedName: string;
begin
  Result := '';
  if ListSchemas.Selected <> nil then
    Result := ListSchemas.Selected.Caption;
end;

// The schemas of the library read (AIds, their fullSchema in AFullSchemas),
// to say how many of their tables each database has: one that can not be
// read says nothing, and is read again if it is chosen
procedure ReadLibrarySchemas(AHttp: TRpDatabaseHttp; ALibrary: TJSONArray;
  AIds, AFullSchemas: TStrings);
var
  I, J: Integer;
  LId: string;
  LSchemas: TJSONValue;
begin
  for I := 0 to ALibrary.Count - 1 do
  begin
    if not (ALibrary.Items[I] is TJSONObject) then
      Continue;
    LSchemas := TJSONObject(ALibrary.Items[I]).Values['schemas'];
    if not (LSchemas is TJSONArray) then
      Continue;
    for J := 0 to TJSONArray(LSchemas).Count - 1 do
    begin
      if not (TJSONArray(LSchemas).Items[J] is TJSONObject) then
        Continue;
      LId := JsonText(TJSONObject(TJSONArray(LSchemas).Items[J]), 'id');
      if (StrToInt64Def(LId, 0) <= 0) or (AIds.IndexOf(LId) >= 0) then
        Continue;
      try
        AFullSchemas.Add(AHttp.GetLibrarySchema(StrToInt64(LId)));
        AIds.Add(LId);
      except
        // Without its coverage
      end;
    end;
  end;
end;

procedure TFRpLocalSchemasLCL.BLibraryClick(Sender: TObject);
var
  LCount, LIndex: Integer;
  LCursor: TCursor;
  LDialog: TFRpSchemaLibraryLCL;
  LFullSchema, LName, LSchemaName: string;
  LHttp: TRpDatabaseHttp;
  LId: Int64;
  LLibrary: TJSONArray;
  LFullSchemas, LIds, LSkipped, LValues: TStringList;
begin
  ShowInfo('');
  LLibrary := nil;
  LHttp := TRpDatabaseHttp.Create;
  LSkipped := TStringList.Create;
  LValues := TStringList.Create;
  LIds := TStringList.Create;
  LFullSchemas := TStringList.Create;
  try
    LHttp.Token := TRpAuthManager.Instance.Token;
    LHttp.InstallId := TRpAuthManager.Instance.InstallId;
    LCursor := Screen.Cursor;
    Screen.Cursor := crHourGlass;
    try
      try
        LLibrary := LHttp.GetSchemaLibrary;
      except
        on E: Exception do
        begin
          Screen.Cursor := LCursor;
          RpMessageBox(Format(string(TranslateStr(1989,
            'The library could not be read: %s')), [E.Message]), '', [smbOK],
            smsCritical);
          Exit;
        end;
      end;
      ReadLibrarySchemas(LHttp, LLibrary, LIds, LFullSchemas);
    finally
      Screen.Cursor := LCursor;
    end;
    LDialog := TFRpSchemaLibraryLCL.CreateFor(Self, LLibrary, FFile, LIds,
      LFullSchemas);
    try
      if LDialog.ShowModal <> mrOk then
        Exit;
      LId := LDialog.SelectedId;
      LSchemaName := LDialog.SelectedName;
    finally
      LDialog.Free;
    end;
    if LId <= 0 then
      Exit;
    LIndex := LIds.IndexOf(IntToStr(LId));
    if LIndex >= 0 then
      LFullSchema := LFullSchemas[LIndex]
    else
    begin
      Screen.Cursor := crHourGlass;
      try
        try
          LFullSchema := LHttp.GetLibrarySchema(LId);
        except
          on E: Exception do
          begin
            Screen.Cursor := LCursor;
            RpMessageBox(Format(string(TranslateStr(1989,
              'The library could not be read: %s')), [E.Message]), '', [smbOK],
              smsCritical);
            Exit;
          end;
        end;
      finally
        Screen.Cursor := LCursor;
      end;
    end;
    // The values of its templates (the company of a Dynamics BC), when the
    // catalog has several
    if not ChooseTemplateValues(Self, FFile, LFullSchema, LValues) then
      Exit;
    // A large catalog reads the columns of the tables it uses first
    RpImportTableNames(FFile, LFullSchema, LValues, LSkipped);
    if not EnsureColumns(LSkipped) then
      Exit;
    // The import of a file (F7), named after the schema of the library
    LCount := RpImportLibrarySchemaJson(FFile, LFullSchema, LSchemaName, LName,
      LSkipped, LValues);
    if LCount < 0 then
    begin
      RpMessageBox(Format(string(TranslateStr(1989,
        'The library could not be read: %s')), [string(TranslateStr(1938,
        'The file is not a schema exported by Reportman AI.'))]), '', [smbOK],
        smsCritical);
      Exit;
    end;
    ImportDone(LCount, LName, LSkipped, LValues);
  finally
    LFullSchemas.Free;
    LIds.Free;
    LValues.Free;
    LSkipped.Free;
    LHttp.Free;
    LLibrary.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.MemoDescriptionChange(Sender: TObject);
begin
  if FUpdating or (SelectedSchema = nil) then
    Exit;
  SelectedSchema.Description := MemoDescription.Text;
  FModified := True;
end;

{ Connection }

procedure TFRpLocalSchemasLCL.BRefreshClick(Sender: TObject);
var
  LSelected: string;
begin
  LSelected := '';
  if SelectedSchema <> nil then
    LSelected := SelectedSchema.Name;
  if not LoadFile(True) then
    Exit;
  FModified := True;
  FillSchemas(LSelected);
end;

{ Tables }

procedure TFRpLocalSchemasLCL.FilterTablesChange(Sender: TObject);
begin
  if not FUpdating then
    FillTables;
end;

procedure TFRpLocalSchemasLCL.BAddTableClick(Sender: TObject);
var
  I: Integer;
  LAdded: TStringList;
begin
  if SelectedSchema = nil then
    Exit;
  LAdded := TStringList.Create;
  try
    for I := 0 to ListAvailable.Count - 1 do
      if ListAvailable.Selected[I] then
        LAdded.Add(FAvailable[I]);
    // A table of a large catalog comes in with its columns
    EnsureColumns(LAdded);
    for I := 0 to LAdded.Count - 1 do
      FFile.AddSchemaTable(SelectedSchema, LAdded[I]);
  finally
    LAdded.Free;
  end;
  Changed;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
end;

procedure TFRpLocalSchemasLCL.BRemoveTableClick(Sender: TObject);
var
  I: Integer;
begin
  if SelectedSchema = nil then
    Exit;
  for I := ListChosen.Count - 1 downto 0 do
    if ListChosen.Selected[I] then
      FFile.RemoveSchemaTable(SelectedSchema, FChosen[I]);
  Changed;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
end;

procedure TFRpLocalSchemasLCL.ListTablesClick(Sender: TObject);
var
  LList: TListBox;
begin
  if FUpdating then
    Exit;
  LList := TListBox(Sender);
  if LList.ItemIndex < 0 then
    Exit;
  if LList = ListChosen then
    FTablesTable := FChosen[LList.ItemIndex]
  else
    FTablesTable := FAvailable[LList.ItemIndex];
  FillTableContext;
end;

function TFRpLocalSchemasLCL.NewMoreLabel(AParent: TWinControl): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.Align := alBottom;
  Result.WordWrap := True;
  Result.Font.Color := clGrayText;
  Result.Visible := False;
end;

procedure TFRpLocalSchemasLCL.ShowList(AList: TListBox; ANames: TStrings);
const
  CMaxShown = 2000;
var
  I: Integer;
  LMore: TLabel;
begin
  AList.Items.BeginUpdate;
  try
    AList.Items.Clear;
    for I := 0 to ANames.Count - 1 do
    begin
      if I >= CMaxShown then
        Break;
      AList.Items.Add(ANames[I]);
    end;
  finally
    AList.Items.EndUpdate;
  end;
  if AList = ListAvailable then
    LMore := LAvailableMore
  else if AList = ListChosen then
    LMore := LChosenMore
  else
    LMore := LColumnTablesMore;
  if ANames.Count > CMaxShown then
    LMore.Caption := Format(string(TranslateStr(2034, 'Showing %s of %s: ' +
      'type in the filter to find the others.')), [IntToStr(CMaxShown),
      IntToStr(ANames.Count)]);
  LMore.Visible := ANames.Count > CMaxShown;
end;

procedure TFRpLocalSchemasLCL.FilterColumnTablesChange(Sender: TObject);
begin
  if not FUpdating then
    FillColumnTables;
end;

function TFRpLocalSchemasLCL.EnsureColumns(ANames: TStrings): Boolean;
var
  LTask: TRpColumnsReadTask;
  LUnread: TStringList;
begin
  Result := True;
  LUnread := TStringList.Create;
  try
    FFile.GetUnreadTables(ANames, LUnread);
    if LUnread.Count = 0 then
      Exit;
    LTask := TRpColumnsReadTask.Create(FReport.Params);
    LTask.Names.Assign(LUnread);
    // A cancel leaves the tables unread, and says nothing
    if not RunRead(LTask, Format(string(TranslateStr(2033,
      'Reading the columns of %s...')), [RpShortNameList(LUnread, 5)])) then
      Exit(False);
    try
      if LTask.Failed then
      begin
        Result := False;
        RpMessageBox(Format(string(TranslateStr(2036, 'The columns of %s ' +
          'could not be read: %s')), [RpShortNameList(LUnread, 5),
          LTask.ErrorText]), '', [smbOK], smsCritical);
        Exit;
      end;
      // What was read is not a change of the person: it is saved with the
      // next one, and read again otherwise
      FFile.MergeColumns(LTask.Tables);
    finally
      LTask.Free;
    end;
  finally
    LUnread.Free;
  end;
end;

function TFRpLocalSchemasLCL.EnsureTableColumns(const ATable: string): Boolean;
var
  LNames: TStringList;
begin
  LNames := TStringList.Create;
  try
    LNames.Add(ATable);
    Result := EnsureColumns(LNames);
  finally
    LNames.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.MemoTableContextChange(Sender: TObject);
begin
  if FUpdating or (FTablesTable = '') then
    Exit;
  FFile.SetTableContext(FTablesTable, MemoTableContext.Text);
  FModified := True;
end;

{ Columns }

procedure TFRpLocalSchemasLCL.ListColumnTablesClick(Sender: TObject);
begin
  if FUpdating or (ListColumnTables.ItemIndex < 0) then
    Exit;
  FColumnsTable := FColumnTables[ListColumnTables.ItemIndex];
  FColumn := '';
  ClearPreview;
  FillColumns;
end;

procedure TFRpLocalSchemasLCL.FilterColumnsChange(Sender: TObject);
begin
  if not FUpdating then
    FillColumns;
end;

procedure TFRpLocalSchemasLCL.CheckColumnsClickCheck(Sender: TObject);
var
  I: Integer;
begin
  if FUpdating then
    Exit;
  // "All the tables" chooses nothing: every column travels
  if SelectedSchema <> nil then
  begin
    for I := 0 to FShownColumns.Count - 1 do
      if CheckColumns.Checked[I] <> FFile.ColumnTravels(SelectedSchema,
        FColumnsTable, FShownColumns[I]) then
        FFile.SetColumnChosen(SelectedSchema, FColumnsTable, FShownColumns[I],
          CheckColumns.Checked[I]);
    Changed;
    FillRelations;
  end;
  // An empty list is the primary key again
  RefreshColumnChecks;
  if CheckColumns.ItemIndex >= 0 then
  begin
    FColumn := FShownColumns[CheckColumns.ItemIndex];
    FillColumnDetails;
  end;
end;

procedure TFRpLocalSchemasLCL.CheckColumnsClick(Sender: TObject);
begin
  if FUpdating or (CheckColumns.ItemIndex < 0) then
    Exit;
  FColumn := FShownColumns[CheckColumns.ItemIndex];
  FillColumnDetails;
end;

procedure TFRpLocalSchemasLCL.BAddAllClick(Sender: TObject);
var
  I: Integer;
begin
  if SelectedSchema = nil then
    Exit;
  for I := 0 to FShownColumns.Count - 1 do
    FFile.SetColumnChosen(SelectedSchema, FColumnsTable, FShownColumns[I], True);
  Changed;
  FillColumns;
  FillRelations;
end;

procedure TFRpLocalSchemasLCL.BClearColumnsClick(Sender: TObject);
var
  I: Integer;
begin
  // The descriptions and allowed values stay in the dictionary: nothing to ask
  if SelectedSchema = nil then
    Exit;
  for I := 0 to FShownColumns.Count - 1 do
    FFile.SetColumnChosen(SelectedSchema, FColumnsTable, FShownColumns[I], False);
  Changed;
  FillColumns;
  FillRelations;
end;

procedure TFRpLocalSchemasLCL.MemoColumnContextChange(Sender: TObject);
begin
  if FUpdating or (FColumn = '') then
    Exit;
  FFile.SetColumnContext(FColumnsTable, FColumn, MemoColumnContext.Text);
  FModified := True;
end;

procedure TFRpLocalSchemasLCL.SaveAllowedValues;
var
  I: Integer;
  LLabels, LValues: TStringList;
begin
  if FColumn = '' then
    Exit;
  LValues := TStringList.Create;
  LLabels := TStringList.Create;
  try
    for I := 1 to GridValues.RowCount - 1 do
    begin
      LValues.Add(GridValues.Cells[0, I]);
      LLabels.Add(GridValues.Cells[1, I]);
    end;
    FFile.SetAllowedValues(FColumnsTable, FColumn, LValues, LLabels);
    FModified := True;
  finally
    LLabels.Free;
    LValues.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.GridValuesSetEditText(Sender: TObject; ACol,
  ARow: Integer; const Value: string);
begin
  if FUpdating then
    Exit;
  // The grid already has the text in the cell: assigning it again reloaded
  // the editor with its text selected, so every key replaced the text
  // typed before it and only the last character of a value was kept
  SaveAllowedValues;
end;

// The two columns fill the grid: wider than it, editing the label scrolled
// the value out of sight
procedure TFRpLocalSchemasLCL.GridValuesFit(Sender: TObject);
var
  LWidth: Integer;
begin
  LWidth := GridValues.ClientWidth - 2 * GridValues.GridLineWidth;
  if LWidth < S(120) then
    Exit;
  GridValues.ColWidths[0] := LWidth * 35 div 100;
  GridValues.ColWidths[1] := LWidth - GridValues.ColWidths[0];
end;

procedure TFRpLocalSchemasLCL.BAddValueClick(Sender: TObject);
begin
  // The last row is the one for a new value: "+" goes to it while it is
  // empty (it added a second empty row under the first one) and adds
  // another only once it has something
  if (Trim(GridValues.Cells[0, GridValues.RowCount - 1]) <> '') or
    (Trim(GridValues.Cells[1, GridValues.RowCount - 1]) <> '') then
  begin
    GridValues.RowCount := GridValues.RowCount + 1;
    GridValues.Cells[0, GridValues.RowCount - 1] := '';
    GridValues.Cells[1, GridValues.RowCount - 1] := '';
  end;
  GridValues.Row := GridValues.RowCount - 1;
  GridValues.Col := 0;
  GridValues.SetFocus;
end;

procedure TFRpLocalSchemasLCL.BDeleteValueClick(Sender: TObject);
var
  I: Integer;
begin
  if (GridValues.Row < 1) or (GridValues.Row >= GridValues.RowCount) then
    Exit;
  for I := GridValues.Row to GridValues.RowCount - 2 do
  begin
    GridValues.Cells[0, I] := GridValues.Cells[0, I + 1];
    GridValues.Cells[1, I] := GridValues.Cells[1, I + 1];
  end;
  if GridValues.RowCount > 2 then
    GridValues.RowCount := GridValues.RowCount - 1
  else
  begin
    GridValues.Cells[0, 1] := '';
    GridValues.Cells[1, 1] := '';
  end;
  SaveAllowedValues;
end;

procedure TFRpLocalSchemasLCL.ClearPreview;
begin
  GridPreview.FixedRows := 0;
  GridPreview.RowCount := 1;
  GridPreview.ColCount := 1;
  GridPreview.Cells[0, 0] := '';
end;

procedure TFRpLocalSchemasLCL.BPreviewClick(Sender: TObject);
var
  I, J: Integer;
  LRow: TStringList;
  LTask: TRpRowsReadTask;
begin
  if FColumnsTable = '' then
    Exit;
  ClearPreview;
  LTask := TRpRowsReadTask.Create(FReport.Params);
  LTask.Sql := RpLocalSchemaPreviewSql(FFile.Dialect, FColumnsTable, CPreviewRows);
  LTask.MaxRows := CPreviewRows;
  if not RunRead(LTask, Format(string(TranslateStr(2041,
    'Reading the first rows of %s')), [FColumnsTable])) then
    Exit;
  try
    if LTask.Failed then
      raise Exception.Create(LTask.ErrorText);
    if LTask.Header.Count > 0 then
      GridPreview.ColCount := LTask.Header.Count;
    for I := 0 to LTask.Header.Count - 1 do
    begin
      GridPreview.Cells[I, 0] := LTask.Header[I];
      GridPreview.ColWidths[I] := S(110);
    end;
    for J := 0 to LTask.Rows.Count - 1 do
    begin
      LRow := TStringList(LTask.Rows[J]);
      GridPreview.RowCount := J + 2;
      for I := 0 to LRow.Count - 1 do
        GridPreview.Cells[I, J + 1] := LRow[I];
    end;
    if GridPreview.RowCount > 1 then
      GridPreview.FixedRows := 1;
  finally
    LTask.Free;
  end;
end;

{ Relations }

procedure TFRpLocalSchemasLCL.ListRelationsClick(Sender: TObject);
var
  LRelation: TRpLocalRelation;
begin
  if FUpdating or (ListRelations.ItemIndex < 0) then
    Exit;
  LRelation := TRpLocalRelation(FRelations[ListRelations.ItemIndex]);
  FUpdating := True;
  try
    MemoRelationContext.Enabled := True;
    MemoRelationContext.Text := LRelation.Context;
    // Every relation: of the database or by hand
    BDeleteRelation.Enabled := True;
  finally
    FUpdating := False;
  end;
  EditRelation(LRelation);
end;

procedure TFRpLocalSchemasLCL.EditRelation(ARelation: TRpLocalRelation);
var
  I: Integer;
  LSource, LTarget: TStringList;
begin
  // The ones of the database mirror it: only their description changes
  if (ARelation = nil) or not ARelation.IsManual then
  begin
    FEditSource := '';
    FEditForeignKey := nil;
    BUpdateRelation.Enabled := False;
    Exit;
  end;
  FEditSource := ARelation.SourceTable;
  FEditForeignKey := ARelation.ForeignKey;
  LSource := TStringList.Create;
  LTarget := TStringList.Create;
  try
    ARelation.GetSourceColumns(LSource);
    ARelation.GetTargetColumns(LTarget);
    ComboSource.ItemIndex := ComboSource.Items.IndexOf(ARelation.SourceTable);
    ComboTarget.ItemIndex := ComboTarget.Items.IndexOf(ARelation.TargetTable);
    FFile.GetColumnNames(ComboSource.Text, ComboSourceColumn.Items);
    FFile.GetColumnNames(ComboTarget.Text, ComboTargetColumn.Items);
    FPairSource.Clear;
    FPairTarget.Clear;
    ListPairs.Items.Clear;
    for I := 0 to LSource.Count - 1 do
      if I < LTarget.Count then
      begin
        FPairSource.Add(LSource[I]);
        FPairTarget.Add(LTarget[I]);
        ListPairs.Items.Add(LSource[I] + CArrow + LTarget[I]);
      end;
    // Its description is the one above
    ENewContext.Text := '';
  finally
    LTarget.Free;
    LSource.Free;
  end;
  BUpdateRelation.Enabled := True;
end;

procedure TFRpLocalSchemasLCL.MemoRelationContextChange(Sender: TObject);
begin
  if FUpdating or (ListRelations.ItemIndex < 0) then
    Exit;
  TRpLocalRelation(FRelations[ListRelations.ItemIndex]).SetContext(
    MemoRelationContext.Text);
  FModified := True;
end;

procedure TFRpLocalSchemasLCL.BDeleteRelationClick(Sender: TObject);
begin
  if ListRelations.ItemIndex < 0 then
    Exit;
  // No question, as the web: adding it again brings it back
  FFile.RemoveRelation(SelectedSchema,
    TRpLocalRelation(FRelations[ListRelations.ItemIndex]));
  Changed;
  FillRelations;
  FillColumns;
end;

procedure TFRpLocalSchemasLCL.ListSuggestionsClick(Sender: TObject);
var
  LRelation: TRpLocalRelation;
begin
  if FUpdating or (ListSuggestions.ItemIndex < 0) then
    Exit;
  LRelation := TRpLocalRelation(FSuggestions[ListSuggestions.ItemIndex]);
  BDiscard.Enabled := SelectedSchema <> nil;
  BDeleteSuggestion.Enabled := LRelation.IsManual;
  EditRelation(LRelation);
end;

procedure TFRpLocalSchemasLCL.BDiscardClick(Sender: TObject);
begin
  if (SelectedSchema = nil) or (ListSuggestions.ItemIndex < 0) then
    Exit;
  FFile.ExcludeRelation(SelectedSchema,
    TRpLocalRelation(FSuggestions[ListSuggestions.ItemIndex]));
  Changed;
  FillRelations;
  FillColumns;
end;

procedure TFRpLocalSchemasLCL.BDeleteSuggestionClick(Sender: TObject);
var
  LRelation: TRpLocalRelation;
begin
  if ListSuggestions.ItemIndex < 0 then
    Exit;
  LRelation := TRpLocalRelation(FSuggestions[ListSuggestions.ItemIndex]);
  // Discard is the one for a relation of the database
  if not LRelation.IsManual then
    Exit;
  FFile.DeleteRelation(LRelation);
  Changed;
  FillRelations;
  FillColumns;
end;

procedure TFRpLocalSchemasLCL.BCompleteClick(Sender: TObject);
begin
  if (SelectedSchema = nil) or (ListSuggestions.ItemIndex < 0) then
    Exit;
  // The table it brings, with its columns
  if not EnsureTableColumns(TRpLocalRelation(
    FSuggestions[ListSuggestions.ItemIndex]).TargetTable) then
    Exit;
  FFile.CompleteRelation(SelectedSchema,
    TRpLocalRelation(FSuggestions[ListSuggestions.ItemIndex]));
  Changed;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
end;

procedure TFRpLocalSchemasLCL.ComboSourceChange(Sender: TObject);
begin
  EnsureTableColumns(ComboSource.Text);
  FFile.GetColumnNames(ComboSource.Text, ComboSourceColumn.Items);
  FPairSource.Clear;
  FPairTarget.Clear;
  ListPairs.Items.Clear;
end;

procedure TFRpLocalSchemasLCL.ComboTargetChange(Sender: TObject);
begin
  EnsureTableColumns(ComboTarget.Text);
  FFile.GetColumnNames(ComboTarget.Text, ComboTargetColumn.Items);
  FPairSource.Clear;
  FPairTarget.Clear;
  ListPairs.Items.Clear;
end;

procedure TFRpLocalSchemasLCL.BAddPairClick(Sender: TObject);
begin
  if (ComboSourceColumn.ItemIndex < 0) or (ComboTargetColumn.ItemIndex < 0) then
    Exit;
  FPairSource.Add(ComboSourceColumn.Text);
  FPairTarget.Add(ComboTargetColumn.Text);
  ListPairs.Items.Add(ComboSourceColumn.Text + CArrow + ComboTargetColumn.Text);
end;

procedure TFRpLocalSchemasLCL.BRemovePairClick(Sender: TObject);
var
  LIndex: Integer;
begin
  LIndex := ListPairs.ItemIndex;
  if LIndex < 0 then
    Exit;
  FPairSource.Delete(LIndex);
  FPairTarget.Delete(LIndex);
  ListPairs.Items.Delete(LIndex);
end;

procedure TFRpLocalSchemasLCL.BAddRelationClick(Sender: TObject);
var
  LRelation: TRpLocalRelation;
begin
  if (ComboSource.ItemIndex < 0) or (ComboTarget.ItemIndex < 0) or
    (FPairSource.Count = 0) then
  begin
    RpMessageBox(TranslateStr(1889, 'Choose the two tables and at least one ' +
      'pair of columns.'));
    Exit;
  end;
  LRelation := TRpLocalRelation.Create;
  try
    LRelation.SourceTable := ComboSource.Text;
    // One deleted or discarded before comes back
    LRelation.ForeignKey := FFile.AddRelation(ComboSource.Text,
      ComboTarget.Text, FPairSource, FPairTarget, ENewContext.Text,
      SelectedSchema);
    // In a subschema it travels: completed as a suggested one
    FFile.CompleteRelation(SelectedSchema, LRelation);
  finally
    LRelation.Free;
  end;
  ENewContext.Text := '';
  Changed;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
end;

procedure TFRpLocalSchemasLCL.BUpdateRelationClick(Sender: TObject);
var
  LRelation: TRpLocalRelation;
begin
  if FEditForeignKey = nil then
    Exit;
  if (ComboSource.ItemIndex < 0) or (ComboTarget.ItemIndex < 0) or
    (FPairSource.Count = 0) then
  begin
    RpMessageBox(TranslateStr(1889, 'Choose the two tables and at least one ' +
      'pair of columns.'));
    Exit;
  end;
  LRelation := TRpLocalRelation.Create;
  try
    LRelation.SourceTable := FEditSource;
    LRelation.ForeignKey := FEditForeignKey;
    FFile.UpdateRelation(LRelation, ComboSource.Text, ComboTarget.Text,
      FPairSource, FPairTarget, SelectedSchema);
    // In a subschema it travels, as an added one
    FFile.CompleteRelation(SelectedSchema, LRelation);
  finally
    LRelation.Free;
  end;
  Changed;
  FillTables;
  FillColumnTables;
  FillRelations;
  FillRelationTables;
end;

{ Validation }

procedure TFRpLocalSchemasLCL.BAnalyzeClick(Sender: TObject);
var
  LConfig: TRpApiDatabaseConfig;
  LSchemaName: string;
begin
  if (FAnalysis <> nil) or (FGeneration <> nil) then
    Exit;
  // Only a subschema goes to the AI, never all the tables (5.7)
  if SelectedSchema = nil then
  begin
    UpdateAnalyzeButton;
    Exit;
  end;
  FWebResult.ClearAll;
  if Trim(TRpAuthManager.Instance.Token) = '' then
  begin
    LStatus.Caption := '';
    FWebResult.AppendMessage('system', TranslateStr(1882,
      'Sign in to Reportman AI to analyze the schema.'));
    Exit;
  end;
  // The AI chosen is the one of the scope "schemas" from now on
  TRpAuthManager.Instance.SetSchemaAI(FAISelection.AITier,
    FAISelection.AIModeChoice, FAISelection.AgentAiId);
  // What the copilot would send of the subschema, as it is now on screen,
  // to the AI chosen above
  LConfig := TRpApiDatabaseConfig.Create;
  try
    LConfig.Name := FDatabase.Alias;
    LConfig.Dialect := FFile.CloudDialect;
    LConfig.SchemaTablesJson := RpSubSchemaTablesJson(FFile, FDatabase.Alias,
      SelectedSchema.Name, LSchemaName);
    LConfig.SchemaName := LSchemaName;
    FAnalysis := RpStartSchemaAnalysis(LConfig, FAISelection.AITier,
      FAISelection.AIMode, FAISelection.AgentSecret, FAISelection.AgentAiId);
  finally
    LConfig.Free;
  end;
  LStatus.Caption := TranslateStr(1878,
    'Analyzing the schema... (this may take a while)');
  ShowAnalysisRunning(True);
  FAnalysisTimer.Enabled := True;
end;

procedure TFRpLocalSchemasLCL.StopAnalysis;
begin
  if FAnalysisTimer <> nil then
    FAnalysisTimer.Enabled := False;
  if FAnalysis <> nil then
    FAnalysis.Cancel;
  FAnalysis := nil;
end;

procedure TFRpLocalSchemasLCL.BStopClick(Sender: TObject);
begin
  if FGeneration <> nil then
  begin
    StopGeneration;
    LStatus.Caption := TranslateStr(1536, 'Generation stopped.');
    FWebResult.AppendLogLine(LStatus.Caption);
    ShowAnalysisRunning(False);
    Exit;
  end;
  StopAnalysis;
  LStatus.Caption := TranslateStr(1881, 'Analysis cancelled.');
  ShowAnalysisRunning(False);
end;

// The Stop of the selection while the AI works: the one of the tab
procedure TFRpLocalSchemasLCL.AISelectionStopRequest(Sender: TObject);
begin
  if (FAnalysis <> nil) or (FGeneration <> nil) then
    BStopClick(Sender);
end;

// With the AI of an Agent the plan does not limit the schema
procedure TFRpLocalSchemasLCL.AISelectionProviderChange(Sender: TObject);
begin
  if LTablesCounter <> nil then
    UpdateCounters;
end;

procedure TFRpLocalSchemasLCL.AnalysisTimerTick(Sender: TObject);
var
  LJson: TJSONValue;
  LProfile, LResult: TJSONValue;
  LState: TRpSchemaAnalysisState;
  LMessage: string;
begin
  if FAnalysis = nil then
  begin
    FAnalysisTimer.Enabled := False;
    Exit;
  end;
  LState := FAnalysis.GetState;
  if not LState.Finished then
  begin
    if (LState.InputTokens > 0) or (LState.OutputTokens > 0) then
    begin
      LStatus.Caption := Format(TranslateStr(1879,
        'Analyzing... Tokens: %d in, %d out'), [LState.InputTokens,
        LState.OutputTokens]);
      FAISelection.UpdateTokens(LState.InputTokens, LState.OutputTokens, '');
    end;
    Exit;
  end;
  FAnalysisTimer.Enabled := False;
  FAnalysis := nil;
  ShowAnalysisRunning(False);
  if LState.Cancelled then
  begin
    LStatus.Caption := TranslateStr(1881, 'Analysis cancelled.');
    Exit;
  end;
  if LState.ErrorMessage <> '' then
  begin
    LStatus.Caption := '';
    FWebResult.AppendMessage('system', LState.ErrorMessage);
    Exit;
  end;
  LJson := TJSONObject.ParseJSONValue(LState.ResultJson);
  try
    if not (LJson is TJSONObject) then
    begin
      LStatus.Caption := '';
      Exit;
    end;
    // The credits of the account, as the chat refreshes them, and its gauge
    LProfile := TJSONObject(LJson).Values['userProfile'];
    if LProfile is TJSONObject then
    begin
      TRpAuthManager.Instance.UpdateProfileFromJson(TJSONObject(LProfile));
      FAISelection.RefreshState;
    end;
    LMessage := JsonText(TJSONObject(LJson), 'errorMessage');
    if Trim(LMessage) <> '' then
    begin
      // The plan error as the cloud says it: its numbers and the way out
      LStatus.Caption := '';
      FWebResult.AppendMessage('system', RpComposeApiErrorMessage(LMessage,
        JsonText(TJSONObject(LJson), 'errorCode'), ''));
      Exit;
    end;
    LResult := TJSONObject(LJson).Values['result'];
    if LResult is TJSONObject then
      FWebResult.AppendMessage('assistant',
        JsonText(TJSONObject(LResult), 'explanation'));
    LStatus.Caption := TranslateStr(1880, 'Analysis completed.');
  finally
    LJson.Free;
  end;
  UpdateCounters;
end;

{ Generate with AI (docs/generar-esquema-con-ia-plan.md 2.3-2.4) }

// "Generate with AI...": the domain (always asked), the name of the
// subschema and the AI of the scope "schemas" with its credits. False when
// cancelled; ARequest gets what was chosen
function ChooseGenerateOptions(AOwner: TComponent;
  ARequest: TRpSchemaGenerationRequest): Boolean;
var
  LAgentAiId: Int64;
  LAI: TFRpAISelectionLCL;
  LAIHost, LBottom, LButtons: TPanel;
  LButton: TButton;
  LDomain, LName: TEdit;
  LForm: TForm;
  LMode, LTier: string;
  LTop: Integer;

  function S(AValue: Integer): Integer;
  begin
    Result := (AValue * Screen.PixelsPerInch) div 96;
  end;

  // Each one below the ones before it (the same order in both designers)
  procedure StackTop(AControl: TControl; AMarginTop: Integer);
  begin
    AControl.Top := LTop;
    Inc(LTop, S(1000));
    AControl.Align := alTop;
    AControl.BorderSpacing.Left := S(10);
    AControl.BorderSpacing.Top := S(AMarginTop);
    AControl.BorderSpacing.Right := S(10);
  end;

  function NewText(const AText: string; AHeight: Integer): TLabel;
  begin
    Result := TLabel.Create(LForm);
    Result.Parent := LForm;
    StackTop(Result, 8);
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Height := S(AHeight);
    Result.Caption := AText;
  end;

  function NewEdit: TEdit;
  begin
    Result := TEdit.Create(LForm);
    Result.Parent := LForm;
    StackTop(Result, 2);
  end;

begin
  Result := False;
  LTop := 0;
  LForm := TForm.CreateNew(AOwner);
  try
    LForm.Caption := string(TranslateStr(2058, 'Generate the schema with AI'));
    LForm.Position := poScreenCenter;
    LForm.BorderIcons := [biSystemMenu];
    LForm.BorderStyle := bsDialog;
    LBottom := TPanel.Create(LForm);
    LBottom.Parent := LForm;
    LBottom.BevelOuter := bvNone;
    LBottom.Caption := '';
    LBottom.Align := alBottom;
    LBottom.Height := S(44);
    LButtons := TPanel.Create(LForm);
    LButtons.Parent := LBottom;
    LButtons.BevelOuter := bvNone;
    LButtons.Caption := '';
    LButtons.Align := alRight;
    LButtons.Width := S(220);
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(2062, 'Generate'));
    LButton.ModalResult := mrOk;
    LButton.Default := True;
    LButton.SetBounds(S(4), S(9), S(100), S(26));
    LButton := TButton.Create(LForm);
    LButton.Parent := LButtons;
    LButton.Caption := string(TranslateStr(94, 'Cancel'));
    LButton.ModalResult := mrCancel;
    LButton.Cancel := True;
    LButton.SetBounds(S(112), S(9), S(100), S(26));
    NewText(string(TranslateStr(2059, 'The AI reads the tables of the ' +
      'connection, their columns, their relations and 10 rows of the ones of ' +
      'the domain, and proposes a subschema with its descriptions. It is not ' +
      'saved by itself: review it and press Save.')), 48);
    NewText(string(TranslateStr(2060, 'Enter the domain (sales, purchases, ' +
      'sales+purchases... or everything):')), 18).Font.Style := [fsBold];
    LDomain := NewEdit;
    NewText(string(TranslateStr(2061, 'Name of the subschema (optional):')), 18);
    LName := NewEdit;
    // The AI that generates (provider, mode and credits, as in Validation)
    LAI := TFRpAISelectionLCL.Create(LForm);
    LAIHost := TPanel.Create(LForm);
    LAIHost.BevelOuter := bvNone;
    LAIHost.Caption := '';
    LAIHost.Parent := LForm;
    StackTop(LAIHost, 10);
    LAIHost.Height := LAI.PreferredHeight + S(6);
    LAI.Parent := LAIHost;
    LAI.Align := alTop;
    TRpAuthManager.Instance.GetSchemaAI(LTier, LMode, LAgentAiId);
    LAI.SelectAIMode(LMode);
    LAI.LoadUserAgents(LTier, LAgentAiId);
    LForm.ClientWidth := S(520);
    LForm.ClientHeight := S(48 + 18 + 18 + 26 + 26 + 8 * 5 + 10 + 6 + 44 + 16) +
      LAI.PreferredHeight;
    LForm.ActiveControl := LDomain;
    // The domain is always asked
    repeat
      if LForm.ShowModal <> mrOk then
        Exit;
      if Trim(LDomain.Text) <> '' then
        Break;
      RpMessageBox(string(TranslateStr(2063, 'Enter the domain.')), '',
        [smbOK], smsWarning);
    until False;
    ARequest.Domain := Trim(LDomain.Text);
    ARequest.SchemaName := Trim(LName.Text);
    ARequest.AITier := LAI.AITier;
    ARequest.AIMode := LAI.AIMode;
    ARequest.AgentSecret := LAI.AgentSecret;
    ARequest.AgentAiId := LAI.AgentAiId;
    // The AI chosen is the one of the scope "schemas" from now on
    TRpAuthManager.Instance.SetSchemaAI(LAI.AITier, LAI.AIModeChoice, LAI.AgentAiId);
    Result := True;
  finally
    LForm.Free;
  end;
end;

procedure TFRpLocalSchemasLCL.BGenerateClick(Sender: TObject);
var
  LAgentAiId: Int64;
  LDomain: string;
  LMode: string;
  LRequest: TRpSchemaGenerationRequest;
  LTier: string;
begin
  if (FAnalysis <> nil) or (FGeneration <> nil) then
    Exit;
  if Trim(TRpAuthManager.Instance.Token) = '' then
  begin
    RpMessageBox(string(TranslateStr(2070, 'Sign in to Reportman AI to ' +
      'generate the schema with AI.')), '', [smbOK], smsWarning);
    Exit;
  end;
  LRequest := TRpSchemaGenerationRequest.Create;
  try
    if not ChooseGenerateOptions(Self, LRequest) then
      Exit;
    // The AI chosen there is the one the Validation tab shows
    TRpAuthManager.Instance.GetSchemaAI(LTier, LMode, LAgentAiId);
    FAISelection.SelectAIMode(LMode);
    FAISelection.LoadUserAgents(LTier, LAgentAiId);
    LDomain := LRequest.Domain;
    FGenerationName := LRequest.SchemaName;
    if FGenerationName = '' then
      FGenerationName := LDomain;
    // On a copy of the connection, in a thread: the screen stays usable and
    // the progress goes to the log of the Validation tab
    FGeneration := RpStartSchemaGeneration(LRequest, FDatabase, FReport.Params);
  finally
    LRequest.Free;
  end;
  Pages.ActivePageIndex := Pages.PageCount - 1;
  FWebResult.ClearAll;
  LStatus.Caption := TranslateStr(2064, 'Generating the schema...');
  FWebResult.AppendLogLine(LStatus.Caption + ' ' + LDomain);
  ShowAnalysisRunning(True);
  FGenerationTimer.Enabled := True;
end;

procedure TFRpLocalSchemasLCL.StopGeneration;
begin
  if FGenerationTimer <> nil then
    FGenerationTimer.Enabled := False;
  if FGeneration <> nil then
    FGeneration.Cancel;
  FGeneration := nil;
end;

procedure TFRpLocalSchemasLCL.GenerationTimerTick(Sender: TObject);
var
  I: Integer;
  LLines: TStringList;
  LState: TRpSchemaGenerationState;
begin
  if FGeneration = nil then
  begin
    FGenerationTimer.Enabled := False;
    Exit;
  end;
  // The state first: once finished, every line came before it
  LState := FGeneration.GetState;
  LLines := TStringList.Create;
  try
    FGeneration.TakeLines(LLines);
    for I := 0 to LLines.Count - 1 do
      FWebResult.AppendLogLine(LLines[I]);
  finally
    LLines.Free;
  end;
  if not LState.Finished then
  begin
    if (LState.InputTokens > 0) or (LState.OutputTokens > 0) then
      FAISelection.UpdateTokens(LState.InputTokens, LState.OutputTokens, '');
    Exit;
  end;
  FGenerationTimer.Enabled := False;
  FGeneration := nil;
  ShowAnalysisRunning(False);
  if LState.Cancelled then
  begin
    LStatus.Caption := TranslateStr(1536, 'Generation stopped.');
    Exit;
  end;
  if LState.ErrorMessage <> '' then
  begin
    LStatus.Caption := '';
    FWebResult.AppendMessage('system', Format(string(TranslateStr(2066,
      'The schema could not be generated: %s')), [LState.ErrorMessage]));
    Exit;
  end;
  GenerationDone(LState.ResultJson);
end;

procedure TFRpLocalSchemasLCL.GenerationDone(const AResultJson: string);
var
  I, LCount, LCredits, LRelations, LTables, LTurns: Integer;
  LError, LExplanation, LJson, LMarkdown, LName, LText: string;
  LFrame, LProfile: TJSONValue;
  LNames, LSkipped, LValues, LWarnings: TStringList;
begin
  LStatus.Caption := '';
  LFrame := TJSONObject.ParseJSONValue(AResultJson);
  LNames := TStringList.Create;
  LSkipped := TStringList.Create;
  LValues := TStringList.Create;
  LWarnings := TStringList.Create;
  try
    if not (LFrame is TJSONObject) then
      Exit;
    // The credits of the account, as the chat refreshes them, and its gauge
    LProfile := TJSONObject(LFrame).Values['userProfile'];
    if LProfile is TJSONObject then
    begin
      TRpAuthManager.Instance.UpdateProfileFromJson(TJSONObject(LProfile));
      FAISelection.RefreshState;
    end;
    RpGeneratedSchemaInfo(TJSONObject(LFrame), LError, LExplanation, LWarnings,
      LCredits, LTurns);
    LJson := RpGeneratedSchemaJson(TJSONObject(LFrame), FGenerationName,
      LTables, LRelations);
    if (LError <> '') or (LJson = '') then
    begin
      if LError = '' then
        LError := 'Failed';
      // The plan error as the cloud says it: its numbers and the way out
      FWebResult.AppendMessage('system', Format(string(TranslateStr(2066,
        'The schema could not be generated: %s')), [RpComposeApiErrorMessage(
        LError, JsonText(TJSONObject(LFrame), 'errorCode'), '')]));
      Exit;
    end;
    // A large catalog reads the columns of the tables it uses first
    RpImportTableNames(FFile, LJson, LValues, LNames);
    if not EnsureColumns(LNames) then
      Exit;
    LCount := RpImportGeneratedSchemaJson(FFile, LJson, LName, LSkipped, LValues);
    if LCount <= 0 then
    begin
      FWebResult.AppendMessage('system', TranslateStr(2069,
        'None of the tables the AI proposed is in this database.'));
      Exit;
    end;
    // A new subschema, chosen and not saved: Save writes it, closing asks
    FModified := True;
    FillSchemas(LName);
    LText := Format(string(TranslateStr(2065, 'Schema generated: %s tables ' +
      'and %s relations. Review it and press Save to keep it.')),
      [IntToStr(LCount), IntToStr(LRelations)]);
    LMarkdown := '**' + LName + '**: ' + LText;
    if Trim(LExplanation) <> '' then
      LMarkdown := LMarkdown + sLineBreak + sLineBreak + LExplanation;
    if LWarnings.Count > 0 then
    begin
      LMarkdown := LMarkdown + sLineBreak + sLineBreak + '**' +
        string(TranslateStr(2067, 'Warnings')) + '**' + sLineBreak;
      for I := 0 to LWarnings.Count - 1 do
        LMarkdown := LMarkdown + sLineBreak + '- ' + LWarnings[I];
    end;
    if LSkipped.Count > 0 then
      LMarkdown := LMarkdown + sLineBreak + sLineBreak + Format(string(
        TranslateStr(1937, 'Not in the database, not imported: %s')),
        [RpShortNameList(LSkipped, 8)]);
    LMarkdown := LMarkdown + sLineBreak + sLineBreak + '_' + Format(string(
      TranslateStr(2068, '%s credits, %s turns')), [IntToStr(LCredits),
      IntToStr(LTurns)]) + '_';
    FWebResult.AppendMessage('assistant', LMarkdown);
    ShowInfo(LText);
  finally
    LWarnings.Free;
    LValues.Free;
    LSkipped.Free;
    LNames.Free;
    LFrame.Free;
  end;
  UpdateCounters;
end;

{ Closing }

procedure TFRpLocalSchemasLCL.BSaveClick(Sender: TObject);
begin
  SaveFile;
end;

procedure TFRpLocalSchemasLCL.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  if not FModified then
    Exit;
  case RpMessageBox(TranslateStr(1886, 'The schema has changed. Save the changes?'),
    '', [smbYes, smbNo, smbCancel], smsWarning, smbYes, smbCancel) of
    smbYes:
      SaveFile;
    smbNo:
      ;
  else
    CanClose := False;
  end;
end;

function RpShowLocalSchemasDialog(AReport: TRpReport; const AAlias: string;
  var ASchemaName: string; AAddNew: Boolean; AChat: TFRpChatFrame): Boolean;
var
  LForm: TFRpLocalSchemasLCL;
begin
  Result := False;
  LForm := TFRpLocalSchemasLCL.CreateFor(Application, AReport, AAlias, AChat);
  try
    // A read of the catalog cancelled: nothing to show
    if not LForm.LoadFile(False) then
      Exit;
    LForm.FillSchemas(ASchemaName);
    if AAddNew and not LForm.AddNewSchema then
      Exit;
    LForm.ShowModal;
    Result := LForm.FSaved;
    if Result then
    begin
      if LForm.SelectedSchema <> nil then
        ASchemaName := LForm.SelectedSchema.Name
      else
        ASchemaName := '';
    end;
  finally
    LForm.Free;
  end;
end;

end.
