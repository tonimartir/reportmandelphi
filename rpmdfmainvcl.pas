{*******************************************************}
{                                                       }
{       Report Manager Designer                         }
{                                                       }
{       rpmdfmainvcl                                    }
{       Main form of report manager designer            }
{                                                       }
{                                                       }
{                                                       }
{       Copyright (c) 1994-2019 Toni Martir             }
{                                                       }
{       This file is under the MPL license              }
{       If you enhace this file you must provide        }
{       source code                                     }
{                                                       }
{*******************************************************}

unit rpmdfmainvcl;

interface

{$I rpconf.inc}

uses
  SysUtils,
{$IFDEF ISDELPHI7}
  XPMan,
{$ENDIF}
{$IFDEF USEVARIANTS}
  Types,
{$ENDIF}
{$IFDEF EMPTYCOMBOBUG}
  D7ComboBoxStringsGetPatch,
{$ENDIF}
  Classes,Graphics,rpvgraphutils, DBLogDlg,
  rpgdidriver,rpvpreview,rprfvparams,windows,
  Messages,
  Controls, Forms,
  StdCtrls, ComCtrls, ActnList, ImgList, Menus,ExtCtrls,
  Clipbrd,Printers,Consts, Dialogs,ShellApi,
  rpreport,rpmdshfolder,rpbasereport,
  rpmdfdesignvcl,rpmdfaboutvcl,rppagesetupvcl,
  rpmdobjinspvcl, rplastsav, ToolWin,rpmdfdinfovcl,rpmdfsectionintvcl,
  rpmdfgridvcl,rpmdfstrucvcl,rpmdobinsintvcl,rpfparamsvcl,
  rpmdconsts,rptypes, rpsubreport,rplabelitem,rppreviewcontrol,
  IniFiles,rpdatainfo,
{$IFDEF USEINDY}
  rpfmainmetaviewvcl,
{$ENDIF}
{$IFDEF USEVARIANTS}
  Variants,
{$ENDIF}
{$IFDEF DOTNETD}
 System.ComponentModel,
{$ENDIF}
{$IFDEF DELPHI2009UP}
 //System.Actions, System.ImageList,
 //System.ImageList,
 Vcl.Styles,
 Vcl.Themes,
{$ENDIF}
{$IFDEF XE3UP}
  System.UITypes,
{$ENDIF}
  System.JSON,
  rpmdsysinfo,rppdfdriver,
  rpsection,rpprintitem,rpmdfopenlibvcl,rpeditconnvcl,
  DB,rpmunits,rpgraphutilsvcl,rpmdfwizardvcl,rpmdfnewreportwizardvcl, rpalias, System.Actions,
  System.ImageList, Vcl.BaseImageCollection, Vcl.ImageCollection,
  Vcl.VirtualImageList,
  rpmdundocue, rpmdcueviewvcl, rpfrmchatvcl, Vcl.Buttons, System.Generics.Collections,
  rpdatahttp, rpauthmanager, rpreportdesignercontracts, rpxmlstream,
  rpchatmodernstyle;

const
  // File name in menu width
  C_FILENAME_WIDTH=40;
  C_DISABLE_DESIGNER_CHAT_FOR_PERF_TEST = False;
type
  TRpQueuedDesignChatPayloadKind = (
    rpqdcUpdateStreamingResponse,
    rpqdcAddAssistantMessage,
    rpqdcApplyDesignResult
  );

  TRpQueuedDesignChatPayload = class(TObject)
  public
    Kind: TRpQueuedDesignChatPayloadKind;
    RequestVersion: Integer;
    Actor1: string;
    ProgressId1: string;
    ChunkType1: string;
    Text1: string;
    LogText1: string;
    Text2: string;
    PrefillPercent: Integer;
    InputTokens: Integer;
    OutputTokens: Integer;
    ErrorMessage: string;
    Explanation: string;
    ModifiedReportDocument: string;
    UserProfileJson: string;
  end;

  TRpDesignChatStreamContext = class(TObject)
  public
    RequestVersion: Integer;
  end;

  TRpQueuedDesignContextPayload = class(TObject)
  public
    RequestVersion: Integer;
    ErrorMessage: string;
    OpenErrors: TStringList;
    SchemaOnlyFields: TStringList;
    SchemaOnlyErrors: TStringList;
    destructor Destroy; override;
  end;

  TFRpMainFVCL = class(TForm)
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    ActionList1: TActionList;
    iconlist: TImageList;
    ToolBar1: TToolBar;
    ANew: TAction;
    AOpen: TAction;
    ToolButton1: TToolButton;
    ToolButton2: TToolButton;
    New1: TMenuItem;
    Open1: TMenuItem;
    N1: TMenuItem;
    AExit: TAction;
    Exit1: TMenuItem;
    ToolButton3: TToolButton;
    ASave: TAction;
    BSave: TToolButton;
    N2: TMenuItem;
    Save1: TMenuItem;
    SaveDialog1: TSaveDialog;
    ASaveas: TAction;
    Saveas1: TMenuItem;
    APageSetup: TAction;
    Pagesetup1: TMenuItem;
    N3: TMenuItem;
    OpenDialog1: TOpenDialog;
    mainscrollbox: TPanel;
    leftpanel: TPanel;
    Splitter1: TSplitter;
    Lastusedfiles: TRpLastUsedStrings;
    MReport: TMenuItem;
    ANewPageHeader: TAction;
    Newpageheader1: TMenuItem;
    MAdd: TMenuItem;
    ANewPageFooter: TAction;
    ANewGroup: TAction;
    Pagefooter1: TMenuItem;
    Groupheaderandfooter1: TMenuItem;
    ANewSubreport: TAction;
    Subreport1: TMenuItem;
    ADeleteSelection: TAction;
    ADeleteSelection1: TMenuItem;
    ANewDetail: TAction;
    Detail1: TMenuItem;
    ADataConfig: TAction;
    Dataaccessconfiguration1: TMenuItem;
    AParams: TAction;
    Parameters1: TMenuItem;
    APrint: TAction;
    APreview: TAction;
    AUndo: TAction;
    ARedo: TAction;
    ToolButton4: TToolButton;
    ToolButton5: TToolButton;
    ToolButton7: TToolButton;
    ToolButton8: TToolButton;
    BUndoToolbar: TToolButton;
    BRedoToolbar: TToolButton;
    ToolButton26: TToolButton;
    ToolButton9: TToolButton;
    BLabel: TToolButton;
    BArrow: TToolButton;
    BExpression: TToolButton;
    BShape: TToolButton;
    BImage: TToolButton;
    BChart: TToolButton;
    MDisplay: TMenuItem;
    AGridOptions: TAction;
    Grid1: TMenuItem;
    Splitter2: TSplitter;
    MEdit: TMenuItem;
    PrintPreview1: TMenuItem;
    Print1: TMenuItem;
    ACut: TAction;
    ACopy: TAction;
    APaste: TAction;
    Cut1: TMenuItem;
    Copy1: TMenuItem;
    APaste1: TMenuItem;
    ToolButton10: TToolButton;
    ToolButton11: TToolButton;
    ToolButton12: TToolButton;
    ToolButton13: TToolButton;
    AAbout: TAction;
    MHelp: TMenuItem;
    MAbout: TMenuItem;
    ADocumentation: TAction;
    MDoc: TMenuItem;
    APrintSetup: TAction;
    Printersetup1: TMenuItem;
    AUnitCms: TAction;
    AUnitsinchess: TAction;
    MPreferences: TMenuItem;
    MMeasurement: TMenuItem;
    Cms1: TMenuItem;
    Inchess1: TMenuItem;
    AUserParams: TAction;
    Userparameters1: TMenuItem;
    MDriverSelect: TMenuItem;
    MQtDriver: TMenuItem;
    MGDIDriver: TMenuItem;
    ADriverQT: TAction;
    ADriverGDI: TAction;
    ASystemPrintDialog: TAction;
    MSystemPrint: TMenuItem;
    AkylixPrintBug: TAction;
    MKylixPrintBug: TMenuItem;
    AHide: TAction;
    N4: TMenuItem;
    Hide1: TMenuItem;
    AShowAll: TAction;
    Showall1: TMenuItem;
    ASelectAll: TAction;
    ASelectAllText: TAction;
    N5: TMenuItem;
    MSelect: TMenuItem;
    ASelectAll1: TMenuItem;
    ASelectAllText1: TMenuItem;
    ToolButton14: TToolButton;
    ALeft: TAction;
    ToolButton15: TToolButton;
    ARight: TAction;
    AUp: TAction;
    ADown: TAction;
    ToolButton16: TToolButton;
    ToolButton17: TToolButton;
    ToolButton18: TToolButton;
    MMove: TMenuItem;
    Left1: TMenuItem;
    Right1: TMenuItem;
    Up1: TMenuItem;
    Down1: TMenuItem;
    ToolButton19: TToolButton;
    AAlignLeft: TAction;
    AAlignRight: TAction;
    AAlignUp: TAction;
    AAlignDown: TAction;
    AAlignHorz: TAction;
    AAlignVert: TAction;
    MAlign: TMenuItem;
    Left2: TMenuItem;
    Right2: TMenuItem;
    Up2: TMenuItem;
    Down2: TMenuItem;
    Horizontalspace1: TMenuItem;
    Verticalspace1: TMenuItem;
    ToolButton20: TToolButton;
    ToolButton21: TToolButton;
    ToolButton22: TToolButton;
    ToolButton23: TToolButton;
    ToolButton24: TToolButton;
    ToolButton25: TToolButton;
    ToolButton27: TToolButton;
    BBarcode: TToolButton;
    BStatus: TStatusBar;
    AStatusBar: TAction;
    Statusbar1: TMenuItem;
    ADriverPDF: TAction;
    Nativedriver1: TMenuItem;
    ASysInfo: TAction;
    MSysInfo: TMenuItem;
    RpAlias1: TRpAlias;
    ALibraries: TAction;
    N6: TMenuItem;
    MLibraries: TMenuItem;
    Malign1_6: TMenuItem;
    ADelete: TAction;
    BDelete: TToolButton;
    Delete1: TMenuItem;
    Configure1: TMenuItem;
    Openfrom1: TMenuItem;
    Saveto1: TMenuItem;
    AOpenFrom: TAction;
    ASaveTo: TAction;
    MAppFont: TMenuItem;
    MObjFont: TMenuItem;
    FontDialog1: TFontDialog;
    MTypeInfo: TMenuItem;
    MAsync: TMenuItem;
    APrintDialog: TAction;
    APrintDialog1: TMenuItem;
    ComboScale: TComboBox;
    menutheme: TMenuItem;
    VirtualImageList1: TVirtualImageList;
    ImageCollection1: TImageCollection;
    AChatIA: TAction;
    procedure ANewExecute(Sender: TObject);
    procedure AExitExecute(Sender: TObject);
    procedure AOpenExecute(Sender: TObject);
    procedure ASaveExecute(Sender: TObject);
    procedure ASaveasExecute(Sender: TObject);
    procedure APageSetupExecute(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure ANewPageHeaderExecute(Sender: TObject);
    procedure ANewPageFooterExecute(Sender: TObject);
    procedure ANewGroupExecute(Sender: TObject);
    procedure ANewSubreportExecute(Sender: TObject);
    procedure ADeleteSelectionExecute(Sender: TObject);
    procedure ANewDetailExecute(Sender: TObject);
    procedure ADataConfigExecute(Sender: TObject);
    procedure AParamsExecute(Sender: TObject);
    procedure AGridOptionsExecute(Sender: TObject);
    procedure ACutExecute(Sender: TObject);
    procedure ACopyExecute(Sender: TObject);
    procedure APasteExecute(Sender: TObject);
    procedure Splitter1Moved(Sender: TObject);
    procedure APreviewExecute(Sender: TObject);
    procedure AAboutExecute(Sender: TObject);
    procedure APrintExecute(Sender: TObject);
    procedure ShowHelp(AURL:string);
    procedure ShowDoc(document:String);
    procedure ADocumentationExecute(Sender: TObject);
    procedure AFeaturesExecute(Sender: TObject);
    procedure APrintSetupExecute(Sender: TObject);
    procedure AUnitCmsExecute(Sender: TObject);
    procedure AUnitsinchessExecute(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure AUserParamsExecute(Sender: TObject);
    procedure ADriverQTExecute(Sender: TObject);
    procedure ADriverGDIExecute(Sender: TObject);
    procedure ASystemPrintDialogExecute(Sender: TObject);
    procedure AkylixPrintBugExecute(Sender: TObject);
    procedure AHideExecute(Sender: TObject);
    procedure AShowAllExecute(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure ASelectAllExecute(Sender: TObject);
    procedure ASelectAllTextExecute(Sender: TObject);
    procedure ALeftExecute(Sender: TObject);
    procedure ARightExecute(Sender: TObject);
    procedure AUpExecute(Sender: TObject);
    procedure ADownExecute(Sender: TObject);
    procedure AAlignLeftExecute(Sender: TObject);
    procedure AAlignRightExecute(Sender: TObject);
    procedure AAlignUpExecute(Sender: TObject);
    procedure AAlignDownExecute(Sender: TObject);
    procedure AAlignHorzExecute(Sender: TObject);
    procedure AAlignVertExecute(Sender: TObject);
    procedure AStatusBarExecute(Sender: TObject);
    procedure ADriverPDFExecute(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ASysInfoExecute(Sender: TObject);
    procedure ALibrariesExecute(Sender: TObject);
    procedure AAlign1_6Execute(Sender: TObject);
    procedure ADeleteExecute(Sender: TObject);
    procedure AOpenFromExecute(Sender: TObject);
    procedure ASaveToExecute(Sender: TObject);
    procedure MAppFontClick(Sender: TObject);
    procedure MObjFontClick(Sender: TObject);
    procedure MTypeInfoClick(Sender: TObject);
    procedure MAsyncClick(Sender: TObject);
    procedure APrintDialogExecute(Sender: TObject);
    procedure ComboScaleClick(Sender: TObject);
    procedure BUndoToolbarClick(Sender: TObject);
    procedure BRedoToolbarClick(Sender: TObject);
    procedure AUndoExecute(Sender: TObject);
    procedure ARedoExecute(Sender: TObject);
    procedure AChatIAExecute(Sender: TObject);
  private
    { Private declarations }
    fdesignframe:TFRpDesignFrameVCL;
    MHelpItem:TMenuItem;
    MSamples:TMenuItem;
    fobjinsp:TFRpObjInspVCL;
    configfile,configfilelib:string;
    oldonException:TExceptionEvent;
    oldonhint:TNotifyEvent;
    alibrary:String;
    areportname:WideString;
    prcontrol:TRpPreviewControl;
    oldappidle:TIdleEvent;
    FAppFontName:String;
    FAppFontSize:integer;
    FAppFontStyle:integer;
    FAppFontColor:Integer;
    FObjFontName:String;
    FObjFontSize:integer;
    FObjFontStyle:integer;
    FObjFontColor:Integer;
    previewmodify:boolean;
    ThemeName:string;
    fcueview:TFRpCueViewVCL;
    fcuepanel:TPanel;
    fcuesplitter:TSplitter;
    fcuepages:TPageControl;
    fchattab:TTabSheet;
    fhistorytab:TTabSheet;
    fchatframe:TFRpChatFrame;
    frightpanel:TPanel;
    FHoveredCueTabIndex: Integer;
    FCuePanelWidth: Integer;
    FDesignChatRequestVersion: Integer;
    FDesignContextRefreshVersion: Integer;
    FDesignChatContextJson: string;
    FDesignChatContextInitialized: Boolean;
    FDesignChatPendingPrompt: string;
    FDesignChatValidatedPrompt: string;
    FDesignContextRefreshRunning: Boolean;
    FDesignContextProgress: TProgressBar;
    procedure FreeInterface;
    procedure CreateInterface;
    function checkmodified:boolean;
    procedure DoSave;
    procedure DoEnable;
    procedure DoDisable;
    function CheckSave:Boolean;
    procedure UpdateFileMenu;
    procedure OnFileClick(Sender:TObject);
    procedure DoOpen(newfilename:string;showopendialog:boolean);
    procedure OnReadError(Reader: TReader; const Message: string;
     var Handled: Boolean);
    procedure LoadConfig;
    procedure SaveConfig;
    procedure UpdateUnits;
    procedure CorrectScrollBoxes;
    procedure UpdateStyle;
    procedure MyExceptionHandler(Sender:TObject;E:Exception);
    procedure AppHint(Sender:TObject);
    procedure DeleteSelection;
    procedure DoOpenStream(astream:TStream);
    procedure DoOpenFromLib(alibname:String;arepname:WideString);
    procedure IdleMaximize(Sender:TObject;var done:Boolean);
    procedure UpdateFonts;
    function GetScale:double;
    procedure menuthemeClick(Sender: TObject);
    function GetShortcutFocusedControl: TWinControl;
    function IsEditableTextShortcutTarget(AControl: TWinControl): Boolean;
    function ShouldHandleDesignerUndoShortcut: Boolean;
    procedure ConfigureReportChangeBlocking;
    function ReportBlockChanges(Sender: TRpBaseReport; const AReason: string): Boolean;
    procedure DesignInferenceBegin(Sender: TObject);
    procedure DesignInferenceEnd(Sender: TObject);
    procedure EnsureUndoCue;
    procedure DoUndo;
    procedure DoRedo;
    procedure OnUndoRedo(Sender: TObject);
    procedure UpdateUndoToolbarButtons;
    procedure ApplyChatPanelVisibility;
    procedure CuePagesDrawTab(Control: TCustomTabControl; TabIndex: Integer;
      const Rect: TRect; Active: Boolean);
    procedure CuePagesMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure CuePagesMouseLeave(Sender: TObject);
    procedure CuePagesChange(Sender: TObject);
    function BuildDesignChatRequestForFrame(Sender: TObject;
      const APrompt: string): TRpApiModifyReportRequest;
    function BuildPreprocessSqlContextRequestForFrame(Sender: TObject):
      TRpApiPreprocessSqlContextRequest;
    procedure ApplyModifiedReportDocumentFromFrame(Sender: TObject;
      const AModifiedReportDocument: string);
    function BuildDesignChatRequest(const APrompt: string): TRpApiModifyReportRequest;
    function BuildPreprocessSqlContextRequest: TRpApiPreprocessSqlContextRequest;
    procedure ApplyPreprocessSqlContextResult(
      AResult: TRpApiPreprocessSqlContextResult);
    procedure ApplyPreprocessSqlContextResultFromFrame(Sender: TObject;
      AResult: TRpApiPreprocessSqlContextResult);
    procedure ApplyModifiedReportDocument(const AModifiedReportDocument: string);
    // The Hub database of a schema of the design chat (connection wizard)
    function HubDatabaseOfSchema(AHubSchemaId: Int64): Int64;
    procedure StopDesignChatRequest(Sender: TObject);
    procedure RefreshDesignChatContext(Sender: TObject);
    procedure InitializeDesignChatSchemaSelection;
    // The direct connections of the report (and their local subschemas) in
    // the schema selector of the design chat
    procedure UpdateDesignChatLocalSchemas;
    procedure ConfigureDesignChatLocalSchemas(Sender: TObject;
      const AAlias, ASchemaName: string; AAddNew: Boolean);
    procedure ResolveInitialDesignChatSchemaContext(out AHubDatabaseId,
      AHubSchemaId: Int64; out ASchemaApiKey: string; out ALocalAlias,
      ALocalSchemaName: string);
    procedure PostDesignContextPayload(APayload: TRpQueuedDesignContextPayload);
    procedure ResetDesignChatContextCache;
    procedure BeginDesignChatContextRefresh(const APendingPrompt: string;
      ANotifyOnSuccess: Boolean);
    function BuildDesignDatasetErrorMessage(AOpenErrors: TStrings;
      const AErrorMessage: string): string;
    function ConfirmDesignPromptWithDatasetErrors(
      const ADatasetErrorMessage: string): Boolean;
    procedure UpdateDesignContextProgress(AActive: Boolean; const AStatus: string);
    function SaveReportAsXml: string;
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure WMHandleDesignChatPayload(var Message: TMessage); message WM_USER + 206;
    procedure WMHandleDesignContextPayload(var Message: TMessage); message WM_USER + 207;
    procedure MHelpItemClick(Sender:TObject);
    procedure MSamplesClick(Sender:TObject);
    procedure ShowWelcome(AtStartup:Boolean);
    procedure ShowContextHelp;
  public
    { Public declarations }
    report:TRpReport;
    filename:string;
    freportstructure:TFRpStructureVCL;
    browsecommandline:boolean;
    procedure RefreshInterface(Sender: TObject);
    procedure RefreshCueView;
    procedure SyncActiveDesignSelection;
    constructor Create(AOwner:TComponent);override;
    destructor Destroy;override;
    function GetExpressionText:string;
  end;

var
 FRpMainFVCL:TFRpMainFVCL;

procedure ExecuteReportDotNet(report:TRpReport;preview:boolean;Version:integer);

implementation

uses rpmdfdatasetsvcl, rpchatdialogvcl, System.Contnrs, rplocalschemas,
  rpfrmlocalschemasvcl, rpfrmwelcomevcl, rpsamplesutil;

{$R *.dfm}

// The connection of a dataset, nil when it does not exist (deleted, or the
// dataset has none): TRpDatabaseInfoList.ItemByName raises instead
function FindDatabaseInfo(AList: TRpDatabaseInfoList;
  const AAlias: string): TRpDatabaseInfoItem;
var
 LIndex: Integer;
begin
 LIndex := AList.IndexOf(AAlias);
 if LIndex >= 0 then
  Result := AList.Items[LIndex]
 else
  Result := nil;
end;

destructor TRpQueuedDesignContextPayload.Destroy;
begin
 OpenErrors.Free;
 SchemaOnlyFields.Free;
 SchemaOnlyErrors.Free;
 inherited Destroy;
end;

destructor TFRpMainFVCL.Destroy;
begin
 inherited Destroy;
end;


procedure TFRpMainFVCL.UpdateFonts;
begin
  Screen.IconFont.Name:=FAppFontName;
  Screen.IconFont.Size:=FAppFontSize;
  Screen.IconFont.Style:=CLXIntegerToFontStyle(FAppFontStyle);
  Graphics.DefFontData.Name:=TFontDataName(Screen.IconFont.Name);
  Graphics.DefFontData.Height:=Screen.IconFont.Height;
  Graphics.DefFontData.Style:=Screen.IconFont.Style;
  Self.Font.Assign(Screen.IconFont);
  if assigned(freportstructure) then
  begin
   RefreshInterface(Self);
  end;
end;


constructor TFRpMainFVCL.Create(AOwner:TComponent);
var
 s:string;
 mitem:TMenuItem;
 i:integer;
 parentMenu:TMenuItem;
begin
 configfile:=Obtainininameuserconfig('','','repmand');
 configfilelib:=Obtainininameuserconfig('','','repmandlib');
 inherited Create(AOwner);
 LoadConfig;
{$IFDEF DELPHI2009UP}
 i:=0;
 parentMenu:=menutheme;
 for s in TStyleManager.StyleNames do
 begin
  mitem := TMenuItem.Create(self);
  mitem.AutoHotkeys:=maManual;
  mitem.Caption:=s;
  if SameText(TStyleManager.ActiveStyle.Name, s) then
    mitem.Checked:=true;
  mitem.OnClick:=menuthemeClick;
  Inc(i);
  if (i>10) then
  begin
   parentMenu:=TMenuItem.Create(Self);
   parentMenu.Caption:='...';
   menutheme.Add(parentMenu);
   i:=0;
  end;
  parentMenu.Add(mitem);
 end;
{$ELSE}
 menutheme.Visible:=false;
{$ENDIF}
end;


// Check if it is saved and return true if all is ok
function TFRpMainFVCL.CheckSave:Boolean;
var
 res:TMessageButton;
begin
 Result:=true;
 if report=nil then
  exit;
 if Not ASave.Visible then
  exit;
 if report<>nil then
 begin
  try
  SyncActiveDesignSelection;
  except

  end;
  if Not CheckModified then
   exit;
  res:=RpMessageBox(SRpReportChanged,SRpWarning,[smbYes,smbNo,smbCancel],
   smsWarning,smbYes,smbCancel);

  if (res=smbCancel) then
   Raise EAbort.Create(SRpSaveAborted);
  if res=smbNo then
   exit;
  ASaveExecute(Self);
 end;
end;

procedure TFRpMainFVCL.ANewExecute(Sender: TObject);
var
  LPendingPrompt: string;
  LHubDatabaseId, LHubSchemaId: Int64;
  LHubApiKey: string;
  LLocalAlias, LLocalSchemaName: string;
  LNewReport: TRpReport;
  LAccepted: Boolean;
begin
 if Not checksave then
  exit;
 // The wizard fills a new report: the current one stays when it is
 // cancelled (or fails)
 LNewReport:=TRpReport.Create(Self);
 try
  LNewReport.AsyncExecution:=MAsync.Checked;
  LNewReport.IsDesignTime:=true;
  LNewReport.OnReadError:=OnReadError;
  LNewReport.FailIfLoadExternalError:=false;
  LAccepted:=NewModernReportWizard(LNewReport, LPendingPrompt,
      LHubDatabaseId, LHubSchemaId, LHubApiKey, LLocalAlias, LLocalSchemaName);
 except
  LNewReport.Free;
  raise;
 end;
 if not LAccepted then
 begin
  LNewReport.Free;
  Exit;
 end;
 DoDisable;
 report:=LNewReport;
 filename:='';
 alibrary:='';
 areportname:='';
 ResetDesignChatContextCache;

 DoEnable;
 FormResize(Self);
 if Assigned(fchatframe) then
 begin
  UpdateDesignChatLocalSchemas;
  fchatframe.SetHubContext(LHubDatabaseId, LHubSchemaId, LHubApiKey);
  // The subschema chosen in the wizard: the copilot starts with it
  if (LLocalAlias <> '') and (LLocalSchemaName <> '') then
   fchatframe.SelectLocalSchema(LLocalAlias, LLocalSchemaName);
  fchatframe.StartOnlineInitialization;
 end;
 if Trim(LPendingPrompt) <> '' then
   BeginDesignChatContextRefresh(LPendingPrompt, False);
end;

procedure TFRpMainFVCL.SyncActiveDesignSelection;
begin
 if Assigned(fdesignframe) then
  fdesignframe.UpdateSelection(True);
end;

procedure TFRpMainFVCL.DoEnable;
begin
 report.Modified:=False;

 ConfigureReportChangeBlocking;
 EnsureUndoCue;
 CreateInterface;
end;

procedure TFRpMainFVCL.DoDisable;
begin
 // A refresh of the design context (or of the expression dialog) must end
 // before the report is freed; the answer of the design context is dropped
 if Assigned(report) then
  RpWaitReportRefreshes(report);
 if FDesignContextRefreshRunning then
 begin
  Inc(FDesignContextRefreshVersion);
  FDesignContextRefreshRunning := False;
  FDesignChatPendingPrompt := '';
  UpdateDesignContextProgress(False, '');
  if Assigned(fchatframe) then
   fchatframe.SetBusy(False);
 end;
 FreeInterface;
 if Assigned(report) then
 begin
  report.BlockChanges:=False;
  report.free;
  report:=nil;
 end;
end;

procedure TFRpMainFVCL.AExitExecute(Sender: TObject);
begin
 Close;
end;


procedure TFRpMainFVCL.AOpenExecute(Sender: TObject);
begin
 DoOpen(filename,true);
 FormResize(Self);
end;

procedure TFRpMainFVCL.ASaveExecute(Sender: TObject);
begin
 Assert(report<>nil,'Called Save without a report assigned');
 // Saves the current report
 if ((Length(filename)>0) or (Length(alibrary)>0)) then
 begin
  DoSave;
 end
 else
 begin
  ASaveAsExecute(Self);
 end;
end;


procedure TFRpMainFVCL.FreeInterface;
begin
 // Frees the interface for the report
 ASave.Enabled:=false;
 ASaveas.Enabled:=false;
 MReport.Enabled:=false;
 ANewPageHeader.Enabled:=false;
 ANewPageFooter.Enabled:=false;
 ANewGroup.Enabled:=false;
 ANewSubReport.Enabled:=false;
 ADeleteSelection.Enabled:=false;
 AnewDetail.Enabled:=false;
 ADataConfig.Enabled:=false;
 APreview.Enabled:=false;
 ACut.Enabled:=False;
 ADelete.Enabled:=False;
 ACopy.Enabled:=FalsE;
 APaste.Enabled:=False;
 AShowAll.Enabled:=False;
 AHide.Enabled:=False;
 APrint.Enabled:=false;
 AGridOptions.Enabled:=false;
 MDisplay.Enabled:=false;
 MEdit.Enabled:=false;

 // Palette
 BArrow.Enabled:=false;
 BLabel.Enabled:=false;
 BExpression.Enabled:=false;
 BShape.Enabled:=false;
 BImage.Enabled:=false;
 BBarcode.Enabled:=false;
 BChart.Enabled:=false;
 BArrow.Down:=false;
 BLabel.Down:=false;
 BExpression.Down:=false;
 BShape.Down:=false;
 BImage.Down:=false;
 BBarcode.Down:=false;
 BChart.Down:=false;
 AUndo.Enabled:=false;
 ARedo.Enabled:=false;

 AParams.Enabled:=False;
 APageSetup.Enabled:=false;
 Caption:=SRpRepman;

 if Assigned(fcuesplitter) then
 begin
  fcuesplitter.Free;
  fcuesplitter:=nil;
 end;
 if Assigned(fcuepanel) then
 begin
  fcuepanel.Free;
  fcuepanel:=nil;
  fcuepages:=nil;
  fchattab:=nil;
  fhistorytab:=nil;
  fchatframe:=nil;
  fcueview:=nil;
 end;
 if Assigned(fdesignframe) then
 begin
  fdesignframe.Free;
  fdesignframe:=nil;
 end;
 if Assigned(frightpanel) then
 begin
  frightpanel.Free;
  frightpanel:=nil;
 end;
 freportstructure.free;
 fobjinsp.free;
 fobjinsp:=nil;
 freportstructure:=nil;
 mainscrollbox.Visible:=false;
end;

function TFRpMainFVCL.GetScale:double;
begin
 Result:=StrToFloat(Copy(ComboScale.Text,1,Length(ComboScale.Text)-1))/100;
end;


procedure TFRpMainFVCL.CreateInterface;
begin
 // Creates an interface for the report
 ASave.Enabled:=true;
 ASaveas.Enabled:=True;
 APageSetup.Enabled:=True;
 MReport.Enabled:=True;
 ANewPageHeader.Enabled:=True;
 ANewPageFooter.Enabled:=True;
 ANewGroup.Enabled:=true;
 ANewSubReport.Enabled:=True;
 ADeleteSelection.Enabled:=true;
 AnewDetail.Enabled:=true;
 ADataConfig.Enabled:=true;
 APreview.Enabled:=true;
 ACut.Enabled:=False;
 ADelete.Enabled:=False;
 ACopy.Enabled:=FalsE;
 AHide.Enabled:=False;
 APaste.Enabled:=true;
 AShowAll.Enabled:=True;
 APrint.Enabled:=true;
 AGridOptions.Enabled:=true;
 MDisplay.Enabled:=true;
 MEdit.Enabled:=true;

 // Palette
 BArrow.Enabled:=true;
 BLabel.Enabled:=true;
 BExpression.Enabled:=true;
 BShape.Enabled:=true;
 BImage.Enabled:=true;
 BBarcode.Enabled:=true;
 BChart.Enabled:=true;
 BArrow.Down:=true;
 AUndo.Enabled:=true;
 ARedo.Enabled:=true;

 AParams.Enabled:=True;
 if length(filename)>0 then
 begin
  Caption:=SRpRepman+'-'+filename;
 end
 else
 begin
  if Length(alibrary)>0 then
   Caption:=SRpRepman+'-'+alibrary+'->'+areportname
  else
   Caption:=SRpRepman+'-'+SRpUntitled
 end;
 // Create the report structure frame
 fobjinsp:=TFRpObjInspVCL.Create(Self);
 fobjinsp.Parent:=leftpanel;
 fobjinsp.Font.Style:=CLXIntegerToFontStyle(FObjFontStyle);
 fobjinsp.Font.Name:=FObjFontName;
 fobjinsp.Font.Size:=FObjFontSize;
 fobjinsp.Font.Color:=FObjFontColor;
 fobjinsp.Align:=alclient;
 freportstructure:=TFRpStructureVCL.Create(Self);
 freportstructure.browser.showdatatypes:=MTypeInfo.Checked;
 freportstructure.Align:=alTop;
 freportstructure.Parent:=leftPanel;
 //  freportstructure.ScaleForPPI(self.CurrentPPI);
 fdesignframe:=TFRpDesignFrameVCL.Create(Self);

 fdesignframe.Scale:=GetScale;

 fobjinsp.DesignFrame:=fdesignframe;

 frightpanel:=TPanel.Create(Self);
 frightpanel.Align:=alClient;
 frightpanel.BevelOuter:=bvNone;
 frightpanel.Parent:=MainScrollBox;

 fdesignframe.Align:=alclient;
 fdesignframe.Parent:=frightpanel;
 fdesignframe.freportstructure:=freportstructure;
 freportstructure.designframe:=fdesignframe;
 splitter2.Top:=freportstructure.Height+10;

 fdesignframe.objinsp:=fobjinsp;
 freportstructure.objinsp:=fobjinsp;
 freportstructure.report:=report;
 fdesignframe.report:=report;

 // Create right panel with chat and history tabs
 fcuepanel:=TPanel.Create(Self);
 fcuepanel.Width:=420;
 fcuepanel.Align:=alRight;
 fcuepanel.BevelOuter:=bvNone;
 fcuepanel.Parent:=frightpanel;

 fcuesplitter:=TSplitter.Create(Self);
 fcuesplitter.Align:=alRight;
 fcuesplitter.Width:=5;
 fcuesplitter.Beveled:=True;
 fcuesplitter.Parent:=frightpanel;

 fcuepages:=TPageControl.Create(fcuepanel);
 fcuepages.Align:=alClient;
 fcuepages.Parent:=fcuepanel;
  fcuepages.OwnerDraw := True;
  fcuepages.Style := tsTabs;
  fcuepages.TabHeight := 32;
  fcuepages.TabWidth := 0;
  fcuepages.DoubleBuffered := True;
  // Do NOT touch fcuepages.Font: ParentFont propagates to every child of the
  // page control (chat frame, combos, memos...). Tab text color is handled
  // directly on the canvas in CuePagesDrawTab / DrawUnderlineTab.
  fcuepages.OnDrawTab := CuePagesDrawTab;
  fcuepages.OnMouseMove := CuePagesMouseMove;
  fcuepages.OnMouseLeave := CuePagesMouseLeave;
  fcuepages.OnChange := CuePagesChange;
  FHoveredCueTabIndex := -1;

 if not C_DISABLE_DESIGNER_CHAT_FOR_PERF_TEST then
 begin
  fchattab:=TTabSheet.Create(fcuepages);
  fchattab.PageControl:=fcuepages;
  fchattab.Caption:='Chat';
 end;

 fhistorytab:=TTabSheet.Create(fcuepages);
 fhistorytab.PageControl:=fcuepages;
 fhistorytab.Caption:=TranslateStr(1483,'History');

 if Assigned(fchattab) then
 begin
  fchatframe:=TFRpChatFrame.Create(fchattab);
  fchatframe.Align:=alClient;
  fchatframe.Parent:=fchattab;
  fchatframe.OnBuildDesignRequest:=BuildDesignChatRequestForFrame;
  fchatframe.OnBuildPreprocessSqlContextRequest:=BuildPreprocessSqlContextRequestForFrame;
  fchatframe.OnApplyDesignResult:=ApplyModifiedReportDocumentFromFrame;
  fchatframe.OnApplyPreprocessSqlContextResult:=ApplyPreprocessSqlContextResultFromFrame;
  fchatframe.OnDesignInferenceBegin:=DesignInferenceBegin;
  fchatframe.OnDesignInferenceEnd:=DesignInferenceEnd;
  fchatframe.OnStopRequest:=StopDesignChatRequest;
  fchatframe.OnRefreshContext:=RefreshDesignChatContext;
  fchatframe.OnConfigureLocalSchemas:=ConfigureDesignChatLocalSchemas;
  fchatframe.SetRefreshAction(True);
  fchatframe.Initialize('',
    TranslateStr(1640, 'Describe report changes here or ask for assistance. Any change can be undone.'));
  InitializeDesignChatSchemaSelection;
 end;

 if FDesignContextProgress = nil then
 begin
  FDesignContextProgress := TProgressBar.Create(Self);
  FDesignContextProgress.Parent := BStatus;
  FDesignContextProgress.Visible := False;
  FDesignContextProgress.Min := 0;
  FDesignContextProgress.Max := 100;
  FDesignContextProgress.Position := 0;
  FDesignContextProgress.Style := pbstMarquee;
 end;

 fcueview:=TFRpCueViewVCL.Create(fhistorytab);
 fcueview.Align:=alClient;
 fcueview.Parent:=fhistorytab;
 fcueview.OnUndoRedo:=OnUndoRedo;
 fcueview.Report:=report;
 fcueview.BUndo.Visible:=False;
 fcueview.BRedo.Visible:=False;
 fcueview.BClear.Left:=0;
 fcueview.LTitle.Left:=42;
 fcueview.LTitle.Caption:=TranslateStr(1483,'History');

 if Assigned(fchattab) then
  fcuepages.ActivePage:=fchattab
 else
  fcuepages.ActivePage:=fhistorytab;
 ApplyChatPanelVisibility;
 UpdateUndoToolbarButtons;

 mainscrollbox.Visible:=true;
 TThread.Queue(nil,
  procedure
  begin
   if (fcuepanel <> nil) and Assigned(fcuepages) and mainscrollbox.Visible then
   begin
    MainScrollBox.Realign;
    frightpanel.Realign;
    fcuepanel.Realign;
    fcuepages.Realign;
    if Assigned(fchattab) then
     fchattab.Realign;
    if Assigned(fchatframe) then
     fchatframe.RefreshLayout;
   end;
  end);
end;

procedure TFRpMainFVCL.ApplyChatPanelVisibility;
begin
 if not AChatIA.Checked then
 begin
  if (fcuepanel <> nil) and fcuepanel.Visible and (fcuepanel.Width > 0) then
   FCuePanelWidth := fcuepanel.Width;
 end;

 if fcuepanel <> nil then
 begin
  if AChatIA.Checked and (FCuePanelWidth > 0) then
   fcuepanel.Width := FCuePanelWidth;
  fcuepanel.Visible := AChatIA.Checked;
 end;

 if fcuesplitter <> nil then
  fcuesplitter.Visible := AChatIA.Checked;

 if MainScrollBox <> nil then
  MainScrollBox.Realign;
 if frightpanel <> nil then
  frightpanel.Realign;

 if AChatIA.Checked and (fchatframe <> nil) then
  fchatframe.RefreshLayout;
end;

procedure TFRpMainFVCL.AChatIAExecute(Sender: TObject);
begin
 ApplyChatPanelVisibility;
 SaveConfig;
end;

type
  TPageControlAccess = class(TPageControl);

procedure TFRpMainFVCL.CuePagesDrawTab(Control: TCustomTabControl;
  TabIndex: Integer; const Rect: TRect; Active: Boolean);
var
  LCaption: string;
  LHover: Boolean;
  LPage: TPageControl;
begin
  if (Control = nil) or not (Control is TPageControl) then
    Exit;
  LPage := TPageControl(Control);
  if (TabIndex < 0) or (TabIndex >= LPage.PageCount) then
    Exit;
  LCaption := LPage.Pages[TabIndex].Caption;
  LHover := (FHoveredCueTabIndex = TabIndex) and not Active;
  TRpChatStyle.DrawUnderlineTab(TPageControlAccess(LPage).Canvas, Rect,
    LCaption, Active, LHover);
end;

procedure TFRpMainFVCL.CuePagesMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  LIdx: Integer;
begin
  if fcuepages = nil then
    Exit;
  LIdx := fcuepages.IndexOfTabAt(X, Y);
  if LIdx <> FHoveredCueTabIndex then
  begin
    FHoveredCueTabIndex := LIdx;
    fcuepages.Invalidate;
  end;
end;

procedure TFRpMainFVCL.CuePagesMouseLeave(Sender: TObject);
begin
  if FHoveredCueTabIndex >= 0 then
  begin
    FHoveredCueTabIndex := -1;
    if fcuepages <> nil then
      fcuepages.Invalidate;
  end;
end;

procedure TFRpMainFVCL.CuePagesChange(Sender: TObject);
begin
  if fcuepages <> nil then
    fcuepages.Invalidate;
end;

procedure TFRpMainFVCL.ResolveInitialDesignChatSchemaContext(
  out AHubDatabaseId, AHubSchemaId: Int64; out ASchemaApiKey: string;
  out ALocalAlias, ALocalSchemaName: string);
var
  LDataInfo: TRpDataInfoItem;
  LDatabaseInfo: TRpDatabaseInfoItem;
  LConnectionParams: TStringList;
  I: Integer;
  LHasPersistedSchema: Boolean;
begin
  AHubDatabaseId := 0;
  AHubSchemaId := 0;
  ASchemaApiKey := '';
  ALocalAlias := '';
  ALocalSchemaName := '';
  LHasPersistedSchema := False;

  if not Assigned(report) then
    Exit;

  // The first dataset on a direct connection: the subschema of a dataset of
  // that connection while it is in the schema file (SchemaName, D3), else
  // none (the chat takes the one chosen before or the first one)
  if report.DataInfo.Count > 0 then
  begin
    LDataInfo := report.DataInfo.Items[0];
    LDatabaseInfo := FindDatabaseInfo(report.DatabaseInfo, LDataInfo.DatabaseAlias);
    if RpIsLocalSqlDatabase(LDatabaseInfo) then
    begin
      ALocalAlias := LDatabaseInfo.Alias;
      for I := 0 to report.DataInfo.Count - 1 do
        if SameText(report.DataInfo.Items[I].DatabaseAlias, ALocalAlias) and
          (Trim(report.DataInfo.Items[I].SchemaName) <> '') then
        begin
          ALocalSchemaName := RpExistingLocalSubSchema(LDatabaseInfo,
            report.DataInfo.Items[I].SchemaName);
          if ALocalSchemaName <> '' then
            Break;
        end;
      Exit;
    end;
    // A Reportman AI Agent connection with the local subschema of one of its
    // datasets in the file: that one; else its Hub schema (below)
    if RpCanHaveLocalSchema(LDatabaseInfo) then
      for I := 0 to report.DataInfo.Count - 1 do
        if SameText(report.DataInfo.Items[I].DatabaseAlias, LDatabaseInfo.Alias) and
          (Trim(report.DataInfo.Items[I].SchemaName) <> '') then
        begin
          ALocalSchemaName := RpExistingLocalSubSchema(LDatabaseInfo,
            report.DataInfo.Items[I].SchemaName);
          if ALocalSchemaName <> '' then
          begin
            ALocalAlias := LDatabaseInfo.Alias;
            Exit;
          end;
        end;
  end;

  // Try to find context from the first DataInfo if it has a schema
  if report.DataInfo.Count > 0 then
  begin
    LDataInfo := report.DataInfo.Items[0];
    if (LDataInfo <> nil) and (LDataInfo.HubSchemaId > 0) then
    begin
      LHasPersistedSchema := True;
      AHubSchemaId := LDataInfo.HubSchemaId;
      LDatabaseInfo := FindDatabaseInfo(report.DatabaseInfo, LDataInfo.DatabaseAlias);
      if (LDatabaseInfo <> nil) and (LDatabaseInfo.Driver = rpdbHttp) then
      begin
        LConnectionParams := TStringList.Create;
        try
          LDatabaseInfo.LoadConnectionParams(LConnectionParams);
          AHubDatabaseId := StrToInt64Def(LConnectionParams.Values['HubDatabaseId'], 0);
          ASchemaApiKey := Trim(LConnectionParams.Values['ApiKey']);
        finally
          LConnectionParams.Free;
        end;
        if AHubDatabaseId > 0 then
          Exit;
      end;
    end;
  end;

  // If no context found from datasets, try to find the first "Reportman Agent" connection
  for I := 0 to report.DatabaseInfo.Count - 1 do
  begin
    LDatabaseInfo := report.DatabaseInfo.Items[I];
    if (LDatabaseInfo <> nil) and (LDatabaseInfo.Driver = rpdbHttp) then
    begin
      LConnectionParams := TStringList.Create;
      try
        LDatabaseInfo.LoadConnectionParams(LConnectionParams);
        AHubDatabaseId := StrToInt64Def(LConnectionParams.Values['HubDatabaseId'], 0);
        ASchemaApiKey := Trim(LConnectionParams.Values['ApiKey']);
      finally
        LConnectionParams.Free;
      end;

      if AHubDatabaseId > 0 then
      begin
        if not LHasPersistedSchema then
          AHubSchemaId := 0; // Let the UI pick the first schema only when none is saved
        Exit;
      end;
    end;
  end;
end;

procedure TFRpMainFVCL.InitializeDesignChatSchemaSelection;
var
  LHubDatabaseId: Int64;
  LHubSchemaId: Int64;
  LSchemaApiKey: string;
  LLocalAlias, LLocalSchemaName: string;
begin
  if not Assigned(fchatframe) then
    Exit;

  ResolveInitialDesignChatSchemaContext(LHubDatabaseId, LHubSchemaId,
    LSchemaApiKey, LLocalAlias, LLocalSchemaName);
  UpdateDesignChatLocalSchemas;
  fchatframe.SetHubContext(LHubDatabaseId, LHubSchemaId, LSchemaApiKey);
  if LLocalAlias <> '' then
    fchatframe.SelectLocalSchema(LLocalAlias, LLocalSchemaName);
  fchatframe.StartOnlineInitialization;
end;

procedure TFRpMainFVCL.UpdateDesignChatLocalSchemas;
var
  I: Integer;
  LDatabase: TRpDatabaseInfoItem;
  LEntries, LSizes: TStringList;
  LPreferred: string;
begin
  if not Assigned(fchatframe) then
    Exit;
  LEntries := TStringList.Create;
  LSizes := TStringList.Create;
  try
    LPreferred := '';
    if Assigned(report) then
    begin
      for I := 0 to report.DatabaseInfo.Count - 1 do
      begin
        LDatabase := report.DatabaseInfo.Items[I];
        if not RpCanHaveLocalSchema(LDatabase) then
          Continue;
        // The subschemas, with their sizes (never all the tables)
        RpListLocalSchemaEntries(LDatabase, LEntries, LSizes);
        if LPreferred = '' then
          LPreferred := LDatabase.Alias;
      end;
      // The connection of the first dataset, when it has local schemas
      if report.DataInfo.Count > 0 then
      begin
        LDatabase := FindDatabaseInfo(report.DatabaseInfo,
          report.DataInfo.Items[0].DatabaseAlias);
        if RpCanHaveLocalSchema(LDatabase) then
          LPreferred := LDatabase.Alias;
      end;
    end;
    fchatframe.SetLocalSchemas(LEntries, LPreferred, LSizes);
  finally
    LSizes.Free;
    LEntries.Free;
  end;
end;

procedure TFRpMainFVCL.ConfigureDesignChatLocalSchemas(Sender: TObject;
  const AAlias, ASchemaName: string; AAddNew: Boolean);
var
  LSchemaName: string;
  LSaved: Boolean;
begin
  if not Assigned(report) then
    Exit;
  LSchemaName := ASchemaName;
  try
    LSaved := RpShowLocalSchemasDialog(report, AAlias, LSchemaName, AAddNew,
      fchatframe);
  finally
    UpdateDesignChatLocalSchemas;
  end;
  // After a Save, the subschema of the utility (a new one: the one added)
  if LSaved then
    fchatframe.SelectLocalSchema(AAlias, LSchemaName);
end;

procedure TFRpMainFVCL.ASaveasExecute(Sender: TObject);
begin
 Assert(report<>nil,'Called Save without a report assigned');
 // Saves the report
 if SaveDialog1.Execute then
 begin
  filename:=SaveDialog1.filename;
  alibrary:='';
  areportname:='';
  DoSave;
 end
 else
  Raise EAbort.Create(SRpSaveAborted);
end;


procedure TFRpMainFVCL.APageSetupExecute(Sender: TObject);
begin
 Assert(report<>nil,'Called Page setup without a report assigned');

 if ExecutePageSetup(report) then
 begin
  RefreshCueView;
  fdesignframe.UpdateInterface(true);
  fdesignframe.UpdateSelection(false);
 end;
end;


function TFRpMainFVCL.checkmodified:boolean;
begin
 Result:=Assigned(report) and report.Modified;
end;

procedure TFRpMainFVCL.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
 try
  canclose:=CheckSave;
 except
  on E:EAbort do
   // The user cancelled
   canclose:=false;
  on E:Exception do
  begin
   // A failed save keeps the designer open and shows why, as any other
   // error (MyExceptionHandler selects the component of a report error)
   canclose:=false;
   Application.HandleException(Self);
  end;
 end;
end;

procedure TFRpMainFVCL.FormCreate(Sender: TObject);
begin
 // ScaleToolBar(ToolBar1);
 FCuePanelWidth := 420;
 AChatIA.AutoCheck := True;
 if AChatIA.Caption = '' then
  AChatIA.Caption := 'AI chat';
 if AChatIA.Hint = '' then
  AChatIA.Hint := 'Show or hide the AI chat panel';
 ComboScale.ItemIndex:=ComboScale.Items.IndexOf('100%');
 Application.UpdateFormatSettings:=false;
 // Inits Bools Arrays
 BoolToStr(True,True);
 KeyPreview:=True;
 OnKeyDown:=FormKeyDown;
 // Help on the selected item (F1), after Documentation
 MHelpItem:=TMenuItem.Create(Self);
 MHelpItem.Caption:=TranslateStr(2007,'Help on the selected item');
 MHelpItem.Hint:=TranslateStr(2008,'Shows the documentation page of the selected item, or of the property being edited');
 MHelpItem.ShortCut:=ShortCut(VK_F1,[]);
 MHelpItem.OnClick:=MHelpItemClick;
 MHelp.Insert(MHelp.IndexOf(MDoc)+1,MHelpItem);
 MHelpItem.Visible:=MDoc.Visible;
 // The welcome window with the sample reports, first in Help
 MSamples:=TMenuItem.Create(Self);
 MSamples.Caption:=TranslateStr(2012,'Sample reports...');
 MSamples.Hint:=TranslateStr(2013,'Shows the welcome window, with the sample reports');
 MSamples.OnClick:=MSamplesClick;
 MHelp.Insert(0,MSamples);
 MHelp.InsertNewLineAfter(MSamples);
 ALeft.ShortCut:=ShortCut(VK_LEFT,[ssCtrl]);
 ARight.ShortCut:=ShortCut(VK_RIGHT,[ssCtrl]);
 AUp.ShortCut:=ShortCut(VK_UP,[ssCtrl]);
 ADown.ShortCut:=ShortCut(VK_DOWN,[ssCtrl]);
// Shortcuts disabled, must check if there is a TEdit active

 ACut.ShortCut:=ShortCut(Ord('X'),[ssAlt]);
 ADelete.ShortCut:=ShortCut(VK_DELETE,[ssCtrl]);
 ACopy.ShortCut:=ShortCut(Ord('C'),[ssAlt]);
 APaste.ShortCut:=ShortCut(Ord('V'),[ssAlt]);
 ASelectAll.ShortCut:=ShortCut(Ord('A'),[ssAlt]);
 MSystemPrint.Visible:=false;

 OpenDialog1.Filter := SRpRepFile+'|*.rep';
 SaveDialog1.Filter := SRpRepFile+'|*.rep|'+SRpAnyFile+'|*.*';
 // Sets on exception event
 oldonexception:=Application.OnException;
 Forms.Application.OnException:=MyExceptionHandler;
 FDesignChatContextJson := '';
 FDesignChatContextInitialized := False;
 FDesignChatPendingPrompt := '';
 FDesignChatValidatedPrompt := '';
 FDesignContextRefreshVersion := 0;
 FDesignContextRefreshRunning := False;
 FDesignContextProgress := nil;


  LastUsedFiles.CaseSensitive:=False;
  // Visible driver selection
 LastUsedFiles.LoadFromConfigFile(configfile);
 UpdateFileMenu;
// LoadConfig;
 // A bug in Kylix loading decimal sep, and thousand sep
 // Translate menus and actions
 MAppFont.Caption:=TranslateStr(1347,MAppFont.Caption);
 MObjFont.Caption:=TranslateStr(1348,MAppFont.Caption);
 MTypeInfo.Caption:=SRpTypeInfo;
 MAsync.Caption:=SRpAsyncExecution;
 File1.Caption:=TranslateStr(0,File1.Caption);
 Caption:=TranslateStr(1,Caption);
 MReport.Caption:=TranslateStr(2,MReport.Caption);
 MEdit.Caption:=TranslateStr(3,MEdit.Caption);
 MDisplay.Caption:=TranslateStr(4,MDisplay.Caption);
 AGridOptions.Caption:=TranslateStr(7,AGridOptions.Caption);
 AGridOptions.Hint:=TranslateStr(8,AGridOptions.Hint);
 ACut.Caption:=TranslateStr(9,ACut.Caption);
 ADelete.Caption:=TranslateStr(150,ADelete.Caption);
 ADelete.Hint:=TranslateStr(1106,ADelete.Hint);
 ACopy.Caption:=TranslateStr(10,ACopy.Caption);
 APaste.Caption:=TranslateStr(11,APaste.Caption);
 ACut.Hint:=TranslateStr(12,ACut.Hint);
 ACopy.Hint:=TranslateStr(13,ACopy.Hint);
 APaste.Hint:=TranslateStr(14,APaste.Hint);
 AHide.Caption:=TranslateStr(15,AHide.Caption);
 AHide.Hint:=TranslateStr(16,AHide.Hint);
 AShowAll.Caption:=TranslateStr(17,AShowAll.Caption);
 AShowAll.Hint:=TranslateStr(18,AShowAll.Hint);
 ASelectAll.Caption:=TranslateStr(19,ASelectAll.Caption);
 ASelectAllText.Caption:=TranslateStr(117,ASelectAllText.Caption);
 ASelectAllText.Hint:=TranslateStr(118,ASelectAllText.Hint);
 ASelectAll.Hint:=TranslateStr(20,ASelectAll.Hint);
 MSelect.Caption:=TranslateStr(21,MSelect.Caption);
 MMove.Caption:=TranslateStr(22,MMove.Caption);
 ALeft.Caption:=TranslateStr(23,ALeft.Caption);
 ALeft.Hint:=TranslateStr(24,ALeft.Hint);
 ARight.Caption:=TranslateStr(25,ARight.Caption);
 ARight.Hint:=TranslateStr(26,ARight.Hint);
 AUp.Caption:=TranslateStr(27,AUp.Caption);
 AUp.Hint:=TranslateStr(28,AUp.Hint);
 ADown.Caption:=TranslateStr(29,ADown.Caption);
 ADown.Hint:=TranslateStr(30,ADown.Hint);
 MAlign.Caption:=TranslateStr(31,MAlign.Caption);
 AAlignLeft.Caption:=TranslateStr(23,AAlignLeft.Caption);
 AAlignRight.Caption:=TranslateStr(25,AAlignRight.Caption);
 AAlignUp.Caption:=TranslateStr(27,AAlignUp.Caption);
 AAlignDown.Caption:=TranslateStr(29,AAlignDown.Caption);
 AAlignLeft.Hint:=TranslateStr(32,AAlignLeft.Hint);
 AAlignRight.Hint:=TranslateStr(33,AAlignRight.Hint);
 AAlignUp.Hint:=TranslateStr(34,AAlignUp.Hint);
 AAlignDown.Hint:=TranslateStr(35,AAlignDown.Hint);
 // 36/37 are the vertical space texts and 38/39 the horizontal ones
 AAlignHorz.Caption:=TranslateStr(38,AAlignHorz.Caption);
 AAlignHorz.Hint:=TranslateStr(39,AAlignHorz.Hint);
 AAlignVert.Caption:=TranslateStr(36,AAlignVert.Caption);
 AAlignVert.Hint:=TranslateStr(37,AAlignVert.Hint);
 ANew.Caption:=TranslateStr(40,ANew.Caption);
 ANew.Hint:=TranslateStr(41,ANew.Hint);
 AOpen.Caption:=TranslateStr(42,AOpen.Caption);
 AOpen.Hint:=TranslateStr(43,AOpen.Hint);
 AExit.Caption:=TranslateStr(44,AExit.Caption);
 AExit.Hint:=TranslateStr(45,AExit.Hint);
 ASave.Caption:=TranslateStr(46,ASave.Caption);
 ASave.Hint:=TranslateStr(47,ASave.Hint);
 ASaveas.Caption:=TranslateStr(48,ASaveas.Caption);
 ASaveas.Hint:=TranslateStr(49,ASaveas.Hint);
 APageSetup.Caption:=TranslateStr(50,APageSetup.Caption);
 APageSetup.Hint:=TranslateStr(51,APageSetup.Hint);
 APrint.Caption:=TranslateStr(52,APrint.Caption);
 APrint.Hint:=TranslateStr(53,APrint.Hint);
 APreview.Caption:=TranslateStr(54,APreview.Caption);
 APreview.Hint:=TranslateStr(55,APreview.Hint);
 APrintSetup.Caption:=TranslateStr(56,APrintSetup.Caption);
 APrintSetup.Hint:=TranslateStr(57,APrintSetup.Hint);
 MHelp.Caption:=TranslateStr(6,MHelp.Caption);
 AAbout.Caption:=TranslateStr(58,AAbout.Caption);
 AAbout.Hint:=TranslateStr(59,AABout.Hint);
 ADocumentation.Caption:=TranslateStr(60,ADocumentation.Caption);
 ADocumentation.Hint:=TranslateStr(61,ADocumentation.Hint);
 MMeasurement.Caption:=TranslateStr(62,MMeasurement.Caption);
 AUnitcms.Caption:=TranslateStr(63,AUnitcms.Caption);
 AUnitcms.Hint:=TranslateStr(64,AUnitcms.Hint);
 AUnitsinchess.Caption:=TranslateStr(65,AUnitsinchess.Caption);
 AUnitsinchess.Hint:=TranslateStr(66,AUnitsinchess.Hint);
 ADocumentation.Caption:=TranslateStr(60,ADocumentation.Caption);
 ADocumentation.Hint:=TranslateStr(61,ADocumentation.Hint);
 MDriverSelect.Caption:=TranslateStr(67,MDriverSelect.Caption);
 ADriverQt.Caption:=TranslateStr(68,ADriverQt.Caption);
 ADriverQt.Hint:=TranslateStr(69,ADriverQt.Hint);
 ADriverGDI.Caption:=TranslateStr(70,ADriverGDI.Caption);
 ADriverGDI.Hint:=TranslateStr(71,ADriverGDI.Hint);
 ADriverPDF.Caption:=TranslateStr(936,ADriverPDF.Caption);
 APrintDialog.Caption:=SRpShowPrintDialog;
 ADriverPDF.Hint:=TranslateStr(939,ADriverPDF.Hint);
 AKylixPrintBug.Caption:=TranslateStr(74,AKylixPrintBug.Caption);
 AKylixPrintBug.Hint:=TranslateStr(75,AKylixPrintBug.Hint);
 AStatusBar.Caption:=TranslateStr(76,AStatusBar.Caption);
 AStatusBar.Hint:=TranslateStr(77,AStatusBar.Hint);
 MPreferences.Caption:=TranslateStr(5,MPreferences.Caption);
 ASystemPrintDialog.Caption:=TranslateStr(72,ASystemPrintDialog.Caption);
 ASystemPrintDialog.Hint:=TranslateStr(73,ASystemPrintDialog.Hint);
 BArrow.Hint:=TranslateStr(81,BArrow.Hint);
 BLabel.Hint:=TranslateStr(82,BLabel.Hint);
 BExpression.Hint:=TranslateStr(83,BExpression.Hint);
 BShape.Hint:=TranslateStr(84,BShape.Hint);
 BImage.Hint:=TranslateStr(85,BImage.Hint);
 BBarCode.Hint:=TranslateStr(86,BBarCode.Hint);
 BChart.Hint:=TranslateStr(87,BChart.Hint);
 AUndo.Hint:=TranslateStr(1481,'Undo');
 ARedo.Hint:=TranslateStr(1482,'Redo');
 MAlign1_6.Caption:=TranslateStr(1059,MAlign1_6.Caption);
 MAlign1_6.Hint:=TranslateStr(1060,MAlign1_6.Hint);
 MLibraries.Caption:=TranslateStr(1080,MLibraries.Caption);
 MLibraries.Hint:=TranslateStr(1081,MLibraries.Hint);
 MSysInfo.Caption:=TranslateStr(976,MSysInfo.Caption);
 MSysInfo.Hint:=TranslateStr(977,MSysInfo.Hint);

 ALibraries.Caption:=SRpConfigLib;
 ALibraries.Hint:=SRpConfigLibH;
 AOpenFrom.Caption:=SRpOpenFrom;
 AOpenFrom.Hint:=SRpOpenFromH;
 ASaveTo.Caption:=SRpSaveTo;
 ASaveTo.Hint:=SRpSaveToH;

 ANewPageHeader.Caption:=TranslateStr(119,ANewPageHeader.Caption);
 ANewPageHeader.Hint:=TranslateStr(120,ANewPageHeader.Hint);
 ANewPageFooter.Caption:=TranslateStr(121,ANewPageFooter.Caption);
 ANewPageFooter.Hint:=TranslateStr(122,ANewPageFooter.Hint);
 ANewGroup.Caption:=TranslateStr(123,ANewGroup.Caption);
 ANewGroup.Hint:=TranslateStr(124,ANewGroup.Hint);
 ANewSubReport.Caption:=TranslateStr(125,ANewSubreport.Caption);
 ANewSubReport.Hint:=TranslateStr(126,ANewSubreport.Hint);
 ADeleteSelection.Caption:=TranslateStr(127,ADeleteSelection.Caption);
 ADeleteSelection.Hint:=TranslateStr(128,ADeleteSelection.Hint);
 ANewDetail.Caption:=TranslateStr(129,ANewDetail.Caption);
 ANewDetail.Hint:=TranslateStr(130,ANewDetail.Hint);
 ADataConfig.Caption:=TranslateStr(131,ADataConfig.Caption);
 ADataConfig.Hint:=TranslateStr(132,ADataConfig.Hint);
 AParams.Caption:=TranslateStr(133,Aparams.Caption);
 AParams.Hint:=TranslateStr(134,Aparams.Hint);
 AUserParams.Caption:=TranslateStr(135,AUserparams.Caption);
 AUserParams.Hint:=TranslateStr(136,AUserparams.Hint);
 MAdd.Caption:=TranslateStr(149,MAdd.Caption);
 SaveDialog1.Title:=TranslateStr(213,SaveDialog1.Title);
 OpenDialog1.Title:=TranslateStr(214,OpenDialog1.Title);
 ASysInfo.Caption:=SRpSsysInfo;
 ASysInfo.Hint:=SRpSsysInfoH;
 menutheme.Caption:=SRpTheme;


 {$IFNDEF USEINDY}
 ADriverPDF.Enabled:=false;
{$ENDIF}

 // Activates OnHint
 oldonhint:=Application.OnHint;
 Application.OnHint:=AppHint;
end;


procedure TFRpMainFVCL.menuthemeClick(Sender: TObject);
var
 selecteditem:TMenuItem;
 i:integer;
 menuname:string;
begin
{$IFDEF DELPHI2009UP}
 for i:=0 to  menutheme.Count-1 do
   menutheme.Items[i].Checked := false;
 selecteditem:=TMenuItem(Sender);
 menuname:=StringReplace(selecteditem.Caption,'&','',[rfReplaceAll]);
 TStyleManager.SetStyle(menuname);
 ThemeName:=menuname;
 selecteditem.Checked:=true;
 SaveConfig;
{$ENDIF}
end;

procedure TFRpMainFVCL.FormClose(Sender: TObject; var Action: TCloseAction);
begin
 // The report is freed with the form: no refresh may still prepare it
 if Assigned(report) then
  RpWaitReportRefreshes(report);
 LastUsedFiles.SaveToConfigFile(configfile);
 SaveConfig;
end;

procedure TFRpMainFVCL.UpdateFileMenu;
var
 exitindex:integer;
 alist:TStringlist;
 aitem:TmenuItem;
 i:integer;
begin
 // Search the last menu item
 exitindex:=0;
 While File1.Items[exitindex].Action<>AExit do
 begin
  inc(exitindex);
  if exitindex>=File1.Count then
   raise Exception.Create(SrpErrorProcesingFileMenu);
 end;
 // Remove all the last items
 inc(exitindex);
 While exitindex<(File1.count) do
  File1.Items[exitindex].Free;
 // Add the files and the on click
 alist:=TStringList.create;
 try
  Lastusedfiles.FillWidthShortNames(alist,C_FILENAME_WIDTH);
  // Creation of menu items
  aItem:=TMenuItem.Create(Self);
  File1.Add(aitem);
  aItem.Caption:='-';
  for i:=0 to alist.count-1 do
  begin
   aItem:=TMenuItem.Create(Self);
   File1.Add(aitem);
   aItem.Caption:=alist.strings[i];
   aItem.Tag:=i;
   aItem.OnClick:=OnFileClick;
  end;
 finally
  alist.free;
 end;
end;



procedure TFRpMainFVCL.RefreshInterface(Sender: TObject);
begin
 FreeInterface;
 CreateInterface;
 FormResize(self);
end;

procedure TFRpMainFVCL.ANewPageHeaderExecute(Sender: TObject);
var
 asection:TRPSection;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 // Inserts a new page header
 Assert(report<>nil,'Called AddNew PageHeader without a report assigned');
 asection:=freportstructure.FindSelectedSubreport.AddPageHeader;
 EnsureUndoCue;
 cue:=TUndoCue(report.UndoCue);
 op:=TChangeObjectOperation.Create(otAdd, cue.GetGroupId);
 op.componentName:=asection.Name;
 op.componentClass:='TRPSECTION';
 op.parentName:=freportstructure.FindSelectedSubreport.Name;
 cue.AddSectionProperties(asection, op);
 cue.AddOperation(op);
 RefreshCueView;
 RefreshInterface(Self);
 freportstructure.SelectDataItem(asection);
end;

procedure TFRpMainFVCL.ANewPageFooterExecute(Sender: TObject);
var
 asection:TRPSection;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 // Inserts a new page footer
 Assert(report<>nil,'Called AddNewPageFooter without a report assigned');

 asection:=freportstructure.FindSelectedSubreport.AddPageFooter;
 EnsureUndoCue;
 cue:=TUndoCue(report.UndoCue);
 op:=TChangeObjectOperation.Create(otAdd, cue.GetGroupId);
 op.componentName:=asection.Name;
 op.componentClass:='TRPSECTION';
 op.parentName:=freportstructure.FindSelectedSubreport.Name;
 cue.AddSectionProperties(asection, op);
 cue.AddOperation(op);
 RefreshCueView;
 RefreshInterface(Self);
 freportstructure.SelectDataItem(asection);
end;

procedure TFRpMainFVCL.ANewGroupExecute(Sender: TObject);
var
 newgroupname:string;
 asection,footersec:TRPSection;
 cue:TUndoCue;
 op:TChangeObjectOperation;
 subrep:TRpSubReport;
 i,headerIndex,footerIndex:integer;
 groupId:integer;
begin
 // Inserts a new group header and footer
 Assert(report<>nil,'Called AddNewGroupout a report unassigned');

 newgroupname:=Uppercase(Trim(RpInputBox(SRpNewGroup,SRpSGroupName,'')));
 if length(newgroupname)>0 then
 begin
  subrep:=freportstructure.FindSelectedSubreport;
  asection:=subrep.AddGroup(newgroupname);
  
  // Find header and footer indices after AddGroup creates them
  headerIndex:=-1;
  footerIndex:=-1;
  footersec:=nil;
  for i := 0 to subrep.Sections.Count - 1 do
  begin
   if (subrep.Sections.Items[i].Section.SectionType = rpsecgheader) and
       (SameText(subrep.Sections.Items[i].Section.GroupName, newgroupname)) then
    begin
     headerIndex:=i;
     asection:=subrep.Sections.Items[i].Section;
    end;
   if (subrep.Sections.Items[i].Section.SectionType = rpsecgfooter) and
       (SameText(subrep.Sections.Items[i].Section.GroupName, newgroupname)) then
    begin
     footerIndex:=i;
     footersec:=subrep.Sections.Items[i].Section;
    end;
  end;
  
  EnsureUndoCue;
  cue:=TUndoCue(report.UndoCue);
  // Capture groupId ONCE so both header and footer share the same undo group
  groupId:=cue.GetGroupId;
  
  // Register header section with its index
   if (headerIndex >= 0) and Assigned(asection) then
   begin
    op:=TChangeObjectOperation.Create(otAdd, groupId);
    op.componentName:=asection.Name;
    op.componentClass:='TRPSECTION';
    op.parentName:=subrep.Name;
    op.oldItemIndex:=headerIndex;
    cue.AddSectionProperties(asection, op);
    cue.AddOperation(op);
   end;
  
  // Register footer section with its index (same groupId!)
   if (footerIndex >= 0) and Assigned(footersec) then
   begin
    op:=TChangeObjectOperation.Create(otAdd, groupId);
    op.componentName:=footersec.Name;
    op.componentClass:='TRPSECTION';
    op.parentName:=subrep.Name;
    op.oldItemIndex:=footerIndex;
    cue.AddSectionProperties(footersec, op);
    cue.AddOperation(op);
   end;
  
  RefreshCueView;
  RefreshInterface(Self);
  freportstructure.SelectDataItem(asection);
 end;
end;

procedure TFRpMainFVCL.ANewSubreportExecute(Sender: TObject);
var
 subrep:TRpSubReport;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 // Inserts a new group header and footer
 Assert(report<>nil,'Called AddSubReport a report unassigned');

 subrep:=report.AddSubReport;
 EnsureUndoCue;
 cue:=TUndoCue(report.UndoCue);
 op:=TChangeObjectOperation.Create(otAdd, cue.GetGroupId);
 op.componentName:=subrep.Name;
 op.componentClass:='TRPSUBREPORT';
 cue.AddOperation(op);
 RefreshInterface(Self);
 freportstructure.SelectDataItem(subrep);
end;

procedure TFRpMainFVCL.ADeleteSelectionExecute(Sender: TObject);
var
 currentsubrep:TRpSubReport;
 secorsub:TObject;
 sec:TRpSection;
 subrep:TRpSubReport;
 cue:TUndoCue;
 op:TChangeObjectOperation;
 groupname:string;
 i,j,sectionIndex,removedSections,subrepIndex:integer;
 secToDelete:TList<TRpSection>;
 asec:TRpSection;
 refSubrep:TRpSubReport;
 refSection:TRpSection;
 pitem:TRpCommonPosComponent;
 groupId:integer;
  procedure DeleteSectionComponentsWithUndo(ASection: TRpSection);
  begin
   while ASection.ReportComponents.Count>0 do
   begin
    pitem:=TRpCommonPosComponent(ASection.ReportComponents.Items[0].Component);
    op:=TChangeObjectOperation.Create(otRemove, groupId);
    op.componentName:=pitem.Name;
    op.componentClass:=UpperCase(pitem.ClassName);
    op.parentName:=ASection.Name;
    // No oldParentName: this is not a parent change (undo would move every
    // restored component to the end of the section, reversing their order)
    op.oldItemIndex:=0;
    cue.AddAllComponentProperties(pitem, op);
    cue.AddOperation(op);
    ASection.DeleteComponent(pitem);
   end;
  end;
begin
 // Deletes section
 Assert(report<>nil,'Called ADeleteSection a report unassigned');

 if RpMessageBox(SRpSureDeleteSection,SRpWarning,[smbok,smbcancel],smsWarning,smbCancel)=smbOk then
 begin
  currentsubrep:=nil;
  secorsub:=freportstructure.FindSelectedObject;
  
  // Register undo operation before deleting
  EnsureUndoCue;
  cue:=TUndoCue(report.UndoCue);
  // Capture groupId ONCE - all operations in this delete action share the same undo group
  groupId:=cue.GetGroupId;
  
  if (secorsub is TRpSubReport) then
  begin
    subrep:=TRpSubReport(secorsub);
    subrepIndex:=-1;
    for i := 0 to report.SubReports.Count - 1 do
    begin
     if report.SubReports.Items[i].SubReport = subrep then
     begin
      subrepIndex:=i;
      break;
     end;
    end;

    for i := 0 to report.SubReports.Count - 1 do
    begin
     refSubrep:=report.SubReports.Items[i].SubReport;
     for j := 0 to refSubrep.Sections.Count - 1 do
     begin
      refSection:=refSubrep.Sections.Items[j].Section;
      if Assigned(refSection) and (refSection.ChildSubReport = subrep) then
      begin
      op:=TChangeObjectOperation.Create(otModify, groupId);
      op.componentName:=refSection.Name;
      op.componentClass:='TRPSECTION';
      op.AddProperty('childSubreportName', ptString, subrep.Name, '');
      cue.AddOperation(op);
      refSection.ChildSubReport:=nil;
      end;
     end;
    end;

    for i := 0 to subrep.Sections.Count - 1 do
    begin
     asec:=subrep.Sections.Items[i].Section;
     if not Assigned(asec) then
      continue;
     DeleteSectionComponentsWithUndo(asec);
     op:=TChangeObjectOperation.Create(otRemove, groupId);
     op.componentName:=asec.Name;
     op.componentClass:='TRPSECTION';
     op.parentName:=subrep.Name;
     op.oldItemIndex:=0;
     cue.AddSectionProperties(asec, op);
     cue.AddOperation(op);
    end;

    op:=TChangeObjectOperation.Create(otRemove, groupId);
    op.componentName:=subrep.Name;
    op.componentClass:='TRPSUBREPORT';
    op.oldItemIndex:=subrepIndex;
    cue.AddSubreportProperties(subrep, op);
    cue.AddOperation(op);
   currentsubrep:=nil;
  end
  else if (secorsub is TRpSection) then
  begin
   sec:=TRpSection(secorsub);
   subrep:=freportstructure.FindSelectedSubreport;
   
   // For group sections, register both header and footer in same undo group
   if sec.SectionType in [rpsecgheader, rpsecgfooter] then
   begin
    groupname:=sec.GroupName;
    secToDelete:=TList<TRpSection>.Create;
    try
     for i := 0 to subrep.Sections.Count - 1 do
     begin
      asec:=subrep.Sections.Items[i].Section;
      if Assigned(asec) and SameText(asec.GroupName, groupname) and
      (asec.SectionType in [rpsecgheader, rpsecgfooter]) then
       secToDelete.Add(asec);
     end;

     removedSections:=0;
    for i := 0 to secToDelete.Count - 1 do
    begin
     sectionIndex:=-1;
      for j := 0 to subrep.Sections.Count - 1 do
     begin
       if subrep.Sections.Items[j].Section = secToDelete[i] then
      begin
        sectionIndex:=j-removedSections;
       break;
      end;
     end;
      if sectionIndex < 0 then
       continue;
        DeleteSectionComponentsWithUndo(secToDelete[i]);
      op:=TChangeObjectOperation.Create(otRemove, groupId);
      op.componentName:=secToDelete[i].Name;
      op.componentClass:='TRPSECTION';
      op.parentName:=subrep.Name;
      op.oldItemIndex:=sectionIndex;
      cue.AddSectionProperties(secToDelete[i], op);
      cue.AddOperation(op);
      inc(removedSections);
     end;
    finally
     secToDelete.Free;
    end;
    
    currentsubrep:=nil;
   end
   else
   begin
    // Regular section (detail, page header, page footer) - find its index
    for i := 0 to subrep.Sections.Count - 1 do
    begin
     if subrep.Sections.Items[i].Section = sec then
     begin
      DeleteSectionComponentsWithUndo(sec);
      op:=TChangeObjectOperation.Create(otRemove, groupId);
      op.componentName:=sec.Name;
      op.componentClass:='TRPSECTION';
      op.parentName:=subrep.Name;
      op.oldItemIndex:=i;
      cue.AddSectionProperties(sec, op);
      cue.AddOperation(op);
      break;
     end;
    end;
    
    currentsubrep:=nil;
   end;
  end;
  
  // Now perform the deletion
  freportstructure.DeleteSelectedNode;
  RefreshCueView;
  RefreshInterface(Self);
  
  if Assigned(currentsubrep) then
   freportstructure.SelectDataItem(currentsubrep);
 end;
end;

procedure TFRpMainFVCL.ANewDetailExecute(Sender: TObject);
var
 asection:TRPSection;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 // Inserts a new group header and footer
 Assert(report<>nil,'Called ADeleteSection a report unassigned');

 asection:=freportstructure.FindSelectedSubreport.AddDetail;
 EnsureUndoCue;
 cue:=TUndoCue(report.UndoCue);
 op:=TChangeObjectOperation.Create(otAdd, cue.GetGroupId);
 op.componentName:=asection.Name;
 op.componentClass:='TRPSECTION';
 op.parentName:=freportstructure.FindSelectedSubreport.Name;
 cue.AddOperation(op);
 RefreshInterface(Self);
 freportstructure.SelectDataItem(asection);
end;

procedure TFRpMainFVCL.ADataConfigExecute(Sender: TObject);
begin
 // Data info configuration dialog
 ShowDataConfig(report);
 // The connections may have changed: the local ones of the design chat
 UpdateDesignChatLocalSchemas;
 fobjinsp.ClearMultiSelect;
 fdesignframe.UpdateSelection(true);
 fdesignframe.freportstructure.Report:=report;
end;

procedure TFRpMainFVCL.AParamsExecute(Sender: TObject);
begin
 ShowParamDef(report.Params,report.DataInfo,report);
 fdesignframe.freportstructure.Report:=report;
end;

procedure TFRpMainFVCL.AGridOptionsExecute(Sender: TObject);
begin
 fobjinsp.ClearMultiSelect;
 ModifyGridProperties(report);
 RefreshCueView;
 fdesignframe.UpdateSelection(true);
end;

procedure TFRpMainFVCL.DeleteSelection;
var
 sectionintf:TRpSectionInterface;
 aitem:TRpSizePosInterface;
 alist:TStringList;
 i:integer;
 cue:TUndoCue;
 op:TChangeObjectOperation;
 gid:Integer;
 pitem:TRpCommonPosComponent;
begin
 alist:=TStringList.Create;
 try
  sectionintf:=nil;
  alist.Assign(fobjinsp.SelectedItems);
  fobjinsp.ClearMultiSelect;
  EnsureUndoCue;
  cue:=TUndoCue(report.UndoCue);
  gid:=cue.GetGroupId;
  for i:=0 to alist.count-1 do
  begin
   aitem:=TRpSizePosInterface(alist.Objects[i]);
   sectionintf:=TRpSectionInterface(aitem.SectionInt);
   pitem:=TRpCommonPosComponent(aitem.printitem);
   // Record remove operation
   op:=TChangeObjectOperation.Create(otRemove, gid);
   op.componentName:=pitem.Name;
   op.componentClass:=UpperCase(pitem.ClassName);
   op.parentName:=TRpSection(sectionintf.printitem).Name;
   // No oldParentName (not a parent change): undo re-inserts each component
   // at its recorded index, newest first, restoring the original order
   op.oldItemIndex:=TRpSection(sectionintf.printitem).ReportComponents.IndexOf(pitem);
   cue.AddAllComponentProperties(pitem, op);
   cue.AddOperation(op);
   TRpSection(sectionintf.printitem).DeleteComponent(aitem.printitem);
   sectionintf.DeleteChild(aitem);
  end;
  if assigned(sectionintf) then
   fobjinsp.AddCompItem(sectionintf,true);
  RefreshCueView;
 finally
  alist.free;
 end;
// fdesignframe.UpdateSelection(true);
end;

procedure TFRpMainFVCL.ACutExecute(Sender: TObject);
begin
 // Delete current selection
 if fobjinsp.SelectedItems.Count<1 then
  exit;
 if (Not (fobjinsp.SelectedItems.Objects[0] is TRpSizePosInterface)) then
  exit;
 ACopy.Execute;
 DeleteSelection;
end;

procedure TFRpMainFVCL.ACopyExecute(Sender: TObject);
var
 pitem:TRpCommonComponent;
 acompo:TComponent;
 i:integer;
begin
 if fobjinsp.SelectedItems.Count<1 then
  exit;
 if (Not (fobjinsp.SelectedItems.Objects[0] is TRpSizePosInterface)) then
  exit;
 acompo:=TRpReport.Create(nil);
 try
  report.IsDesignTime:=true;
  acompo.Name:='TheOwner';
  for i:=0 to fobjinsp.SelectedItems.Count-1 do
  begin
   pitem:=TRpSizePosInterface(fobjinsp.SelectedItems.Objects[i]).printitem;
   pitem.oldowner:=pitem.owner;
   pitem.owner.Removecomponent(pitem);
   acompo.InsertComponent(pitem);
  end;
  Clipboard.SetComponent(acompo);
  for i:=0 to fobjinsp.SelectedItems.Count-1 do
  begin
   pitem:=TRpSizePosInterface(fobjinsp.SelectedItems.Objects[i]).printitem;
   acompo.RemoveComponent(pitem);
   pitem.oldowner.Insertcomponent(pitem);
  end;
 finally
  acompo.free;
 end;
end;

procedure TFRpMainFVCL.APasteExecute(Sender: TObject);
var
 section:TRpSection;
 secint:TRpSectionInterface;
 compo:TComponent;
 acompo:TComponent;
 i:integer;
 alist:TList;
 pitem:TRpCommonPosComponent;
 ident:String;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 if fobjinsp.SelectedItems.Count<1 then
  exit;
 if (fobjinsp.SelectedItems.Objects[0] is TRpSectionInterface) then
 begin
  secint:=TRpSectionInterface(fobjinsp.CompItem);
 end
 else
 begin
  secint:=TRpSectionInterface(TRpSizePosInterface(fobjinsp.SelectedItems.Objects[0]).SectionInt);
 end;
 fobjinsp.ClearMultiSelect;
 section:=TrpSection(secint.printitem);
 acompo:=TRpReport.Create(nil);
 try
  report.IsDesignTime:=true;
  acompo.Name:='AOwner';
  compo:=Clipboard.GetComponent(acompo,acompo);
  alist:=TList.Create;
  try
   for i:=0 to compo.ComponentCount-1 do
   begin
    alist.Add(compo.Components[i]);
    if compo.Components[i] is TRpExpression then
    begin
     ident:=TRpExpression(compo.Components[i]).Identifier;
     if Length(ident)>0 then
     begin
      if report.Identifiers.IndexOf(ident)>=0 then
       TRpExpression(compo.Components[i]).Identifier:='';
     end;
    end;
   end;
   for i:=0 to alist.Count-1 do
   begin
    if (not (TObject(alist.items[i]) is TrpCommonPosComponent)) then
    begin
     Raise Exception.Create(SRpInvalidClipboardFormat+':'+TObject(alist.items[i]).ClassName);
    end;
    pitem:=TrpCommonPosComponent(alist.Items[i]);
    compo.RemoveComponent(pitem);
    pitem.Name:='';
    (section.ReportComponents.Add).Component:=pitem;
    if section.IsExternal then
     section.InsertComponent(pitem)
    else
     report.InsertComponent(pitem);
    Generatenewname(pitem);
    TFRpObjInspVCL(fobjinsp).AddCompItem(secint.CreateChild(pitem),false);
    // Record undo for pasted component
    if Assigned(report.UndoCue) then
    begin
     cue:=TUndoCue(report.UndoCue);
     op:=TChangeObjectOperation.Create(otAdd, cue.GetGroupId);
     op.componentName:=pitem.Name;
     op.componentClass:=UpperCase(pitem.ClassName);
     op.parentName:=section.Name;
    cue.AddAllComponentProperties(pitem, op);
     cue.AddOperation(op);
    end;
   end;
   if Assigned(report.UndoCue) then
    RefreshCueView;
//   fdesignframe.UpdateSelection(true);
   // Select the items
  finally
   alist.Free;
  end;
 finally
  acompo.Free;
 end;
end;

procedure TFRpMainFVCL.Splitter1Moved(Sender: TObject);
//var
// olditem:TRpSizeInterface;
begin
 // Assigns then objinsp
{ fobjinsp.InvalidatePanels;
 olditem:=fobjinsp.CompItem;
 fobjinsp.AddCompItem(nil,true);
 fobjinsp.AddCompItem(olditem,true);
} // Correct scrollboxes
 CorrectScrollBoxes;
end;

procedure TFRpMainFVCL.OnReadError(Reader: TReader; const Message: string;
    var Handled: Boolean);
begin
 Handled:=RpMessageBox(SRpErrorReadingReport+#10+Message+#10+SRpIgnoreError,SRpWarning,[smbYes,smbNo],smsWarning,smbYes)=smbYes;
end;

function TFRpMainFVCL.HubDatabaseOfSchema(AHubSchemaId: Int64): Int64;
begin
 Result:=0;
 if Assigned(fchatframe) then
  Result:=fchatframe.HubDatabaseOfSchema(AHubSchemaId);
end;

procedure TFRpMainFVCL.APreviewExecute(Sender: TObject);
var
 pconfig:TPrinterConfig;
begin
 // A Reportman AI Agent connection not configured on this computer: the
 // connection wizard first
 if not RpCheckAgentConnections(report.DatabaseInfo,report.DataInfo,nil,
  HubDatabaseOfSchema) then
  exit;
 if (report.DatabaseInfo.Count>0) then
 begin
  if report.DatabaseInfo.Items[0].Driver in [rpdatadriver,rpdotnet2driver] then
  begin
   if (report.DatabaseInfo.Items[0].Driver=rpdatadriver) then
    ExecuteReportDotNet(report,true,1)
   else
    ExecuteReportDotNet(report,true,2);
   exit;
  end;
 end;
 pconfig.changed:=false;
 rpgdidriver.PrinterSelection(report.PrinterSelect,report.papersource,report.duplex,pconfig);
 rpgdidriver.OrientationSelection(report.PageOrientation);
 try
 // Previews the report
 if ADriverPDF.Checked then
 begin
{$IFDEF USEINDY}
  if rpgdidriver.CalcReportWidthProgressPDF(report, true) then
   rpfmainmetaviewvcl.PreviewMetafile(report.metafile,nil,true,true);
{$ENDIF}
 end
 else
 begin
  previewmodify:=false;
  prcontrol:=TRpPreviewControl.Create(nil);
  try
   prcontrol.DelayReport(Report);
   rpvpreview.ShowPreview(prcontrol,caption);
   if previewmodify then
   begin
    fdesignframe.UpdateInterface(true);
    fdesignframe.UpdateSelection(false);
   end;
  finally
   prcontrol.free;
  end;
 end;
 finally
  SetPrinterConfig(pconfig);
 end;
end;

procedure TFRpMainFVCL.AAboutExecute(Sender: TObject);
begin
 ShowAbout;
end;

procedure TFRpMainFVCL.APrintExecute(Sender: TObject);
var
 allpages,collate:boolean;
 frompage,topage,copies:integer;
 doprint:boolean;
 pconfig:TPrinterConfig;
 astream:TMemoryStream;
begin
 // A Reportman AI Agent connection not configured on this computer: the
 // connection wizard first
 if not RpCheckAgentConnections(report.DatabaseInfo,report.DataInfo,nil,
  HubDatabaseOfSchema) then
  exit;

 pconfig.Changed:=false;
 try
 if (report.DatabaseInfo.Count>0) then
 begin
  if report.DatabaseInfo.Items[0].Driver in [rpdatadriver,rpdotnet2driver] then
  begin
   if report.DatabaseInfo.Items[0].Driver=rpdatadriver then
    ExecuteReportDotNet(report,false,1)
   else
    ExecuteReportDotNet(report,false,2);
   exit;
  end;
 end;
  allpages:=true;
  collate:=report.CollateCopies;
  frompage:=1; topage:=MAX_PAGECOUNT;
  copies:=report.Copies;
  rpgdidriver.PrinterSelection(report.PrinterSelect,report.papersource,report.duplex,pconfig);
  rpgdidriver.OrientationSelection(report.PageOrientation);
  doprint:=true;
  if APrintDialog.Checked then
  begin
   doprint:=rpgdidriver.DoShowPrintDialog(allpages,frompage,topage,copies,collate);
   if (doprint) then
    report.Metafile.BlockPrinterSelection:=true;
  end
  else
   report.Metafile.BlockPrinterSelection:=true;
  if doprint then
  begin
   try
    if ADriverPDF.Checked then
    begin
     rpgdidriver.CalcReportWidthProgressPDF(report, true);
     rpgdidriver.PrintMetafile(report.Metafile,Caption,true,allpages,frompage,topage,copies,collate,false,
      report.Metafile.PrinterSelect);
    end
    else
    begin
       astream:=TMemoryStream.Create;
      astream.Clear;
     //rpgdidriver.ExportReportToPDFMetaStream(report,'',
     //  false,true,1,9999,1,false,astream,true,false,true);
      rpgdidriver.PrintReport(report,Caption,true,allpages,frompage,topage,copies,collate);
    end;
    finally
     report.Metafile.BlockPrinterSelection:=false;
    end;
  end;
 finally
  SetPrinterConfig(pconfig);
 end;
end;






function TFRpMainFVCL.GetExpressionText:string;
var
 anode:TTreeNode;
begin
 Result:='2+2';
 if Assigned(freportstructure) then
 begin
  anode:=freportstructure.browser.ATree.Selected;
  if assigned(anode) then
  begin
   Result:=ExtractFieldNameEx(anode.Text);
  end;
 end;
end;

procedure TFRpMainFVCL.ShowHelp(AURL:string);
begin
 // Starts the default explorer
{$IFNDEF DOTNETD}
 ShellExecute(Self.handle,Pchar('open'),Pchar(AURL),nil,nil,SW_SHOWNORMAL);
{$ENDIF}
end;


procedure TFRpMainFVCL.ShowDoc(document:String);
var
 aurl:string;
 Directorysep:string;
begin
 if not MDoc.Visible then
  exit;
 aurl:=ExtractFilePath(Application.Exename);
 Directorysep:='\';
 aurl:=aurl+'doc'+Directorysep+document;
 if FileExists(aurl) then
  ShowHelp(aurl)
 else
  ShowHelp('https://reportman.es/doc/'+document);
end;

procedure TFRpMainFVCL.MHelpItemClick(Sender:TObject);
begin
 ShowContextHelp;
end;

// THE HELP OF WHAT IS BEING EDITED (12-10-2026): the page of the property whose editor has the
// focus in the object inspector, else the page of the selected item, else the documentation
procedure TFRpMainFVCL.ShowContextHelp;
var
 page:string;
begin
 page:='';
 if Assigned(fobjinsp) then
 begin
  page:=fobjinsp.HelpPageForControl(Screen.ActiveControl);
  if Length(page)=0 then
   page:=fobjinsp.ElementHelpPage;
 end;
 if Length(page)>0 then
  ShowDoc(page)
 else
  ADocumentationExecute(nil);
end;

procedure TFRpMainFVCL.ADocumentationExecute(Sender: TObject);
var
 aurl:string;
 Directorysep:string;
begin
 GetDefaultDocumentProperties;
 aurl:=ExtractFilePath(Application.Exename);
 Directorysep:='\';
 aurl:=aurl+'doc'+Directorysep+
  'index.html';
 if FileExists(aurl) then
  ShowHelp(aurl)
 else
  ShowHelp('https://reportman.es');
end;

procedure TFRpMainFVCL.AFeaturesExecute(Sender: TObject);
var
 aurl:string;
 Directorysep:string;
begin
 aurl:=ExtractFilePath(Application.Exename);
 Directorysep:='\';
 aurl:=aurl+'doc'+Directorysep+'features.html';
 ShowHelp(aurl);
end;

procedure TFRpMainFVCL.APrintSetupExecute(Sender: TObject);
var
 psetup:TPrinterSetupDialog;
begin
  psetup:=TPrinterSetupDialog.Create(nil);
  try
   psetup.execute;
  finally
   psetup.free;
  end;
end;

procedure TFRpMainFVCL.LoadConfig;
var
 inif:TInifile;
begin
 inif:=TIniFile.Create(ChangeFileExt(Application.ExeName,'.ini'));
 try
  MDoc.Visible:=inif.ReadBool('CONFIG','ShowAboutBox',true);
  if Assigned(MHelpItem) then
   MHelpItem.Visible:=MDoc.Visible;
  MAbout.Visible:=inif.ReadBool('CONFIG','ShowDocumentation',true);
 finally
  inif.free;
 end;
 inif:=TIniFile.Create(configfile);
 try
  MTypeInfo.Checked:=inif.ReadBool('Preferences','TypeInfo',true);
  MAsync.Checked:=inif.ReadBool('Preferences','Async',false);
  FAppFontName:=inif.ReadString('Preferences','AppFontName',Screen.IconFont.Name);
  FAppFontSize:=inif.ReadInteger('Preferences','AppFontSize',Screen.IconFont.Size);
  FAppFontColor:=inif.ReadInteger('Preferences','AppFontColor',Screen.IconFont.Color);
  if FAppFontSize<3 then
   FAppFontSize:=8;
  FAppFontStyle:=inif.ReadInteger('Preferences','AppFontStyle',FontStyleTOCLXInteger(Screen.IconFont.Style));

  FObjFontName:=inif.ReadString('Preferences','ObjFontName',Screen.IconFont.Name);
  FObjFontSize:=inif.ReadInteger('Preferences','ObjFontSize',7);
  FObjFontColor:=inif.ReadInteger('Preferences','ObjFontColor',Screen.IconFont.Color);
  if FObjFontSize<3 then
   FObjFontSize:=8;
  FObjFontStyle:=inif.ReadInteger('Preferences','ObjFontStyle',FontStyleTOCLXInteger(Screen.IconFont.Style));
  ThemeName:=inif.ReadString('Preferences','ThemeName','');
  if (Length(ThemeName)>0) then
  begin
   try
{$IFDEF DELPHI2009UP}
    TStyleManager.SetStyle(ThemeName);
{$ENDIF}
   except

   end;
  end;

  UpdateFonts;

  AUnitCms.Checked:=inif.ReadBool('Preferences','UnitCms',true);
  ADriverPDF.Checked:=inif.ReadBool('Preferences','DriverPDF',false);
  APrintDialog.Checked:=inif.ReadBool('Preferences','ShowPrintDialog',true);
  AChatIA.Checked:=inif.ReadBool('Preferences','ShowAIChat',True);
  ADriverQt.Checked:=False;
  ADriverGDI.Checked:=Not ADriverPDF.Checked;
  AsystemPrintDialog.Checked:=True;
  BStatus.Visible:=inif.ReadBool('Preferences','StatusBar',True);
  AStatusBar.Checked:=BStatus.Visible;
  AUnitsinchess.Checked:=Not AUnitCms.Checked;
  UpdateStyle;
  UpdateUnits;
  // Read library configuration
  RpAlias1.Connections.LoadFromFile(configfilelib);
 finally
  inif.free;
 end;
end;

procedure TFRpMainFVCL.SaveConfig;
var
 inif:TInifile;
begin
 inif:=TIniFile.Create(configfile);
 try
  inif.WriteBool('Preferences','ShowPrintDialog',APrintDialog.Checked);
  inif.WriteBool('Preferences','TypeInfo', MTypeInfo.Checked);
  inif.WriteBool('Preferences','Async', MAsync.Checked);
  inif.WriteString('Preferences','AppFontName',FAppFontName);
  inif.WriteInteger('Preferences','AppFontSize',FAppFontSize);
  inif.WriteInteger('Preferences','AppFontColor',FAppFontColor);
  inif.WriteInteger('Preferences','AppFontStyle',FAppFontStyle);
  inif.WriteString('Preferences','ObjFontName',FObjFontName);
  inif.WriteInteger('Preferences','ObjFontSize',FObjFontSize);
  inif.WriteInteger('Preferences','ObjFontColor',FObjFontColor);
  inif.WriteInteger('Preferences','ObjFontStyle',FObjFontStyle);

  inif.WriteBool('Preferences','UnitCms',AUnitCms.Checked);
  inif.WriteBool('Preferences','DriverQT',ADriverQT.Checked);
  inif.WriteBool('Preferences','DriverPDF',ADriverPDF.Checked);
  inif.WriteBool('Preferences','SystemPrintDialog',AsystemPrintDialog.Checked);
  inif.WriteBool('Preferences','StatusBar',BStatus.Visible);
  inif.WriteBool('Preferences','ShowAIChat',AChatIA.Checked);
  inif.WriteBool('Preferences','KylixPrintBug',AKylixPrintBug.Checked);
  inif.WriteString('Preferences','ThemeName',ThemeName);

  inif.UpdateFile;
 finally
  inif.free;
 end;
 RpAlias1.Connections.SaveToFile(configfilelib);
end;


procedure TFRpMainFVCL.UpdateUnits;
begin
 if assigned(fobjinsp) then
  fobjinsp.ClearMultiSelect;
 if AUnitCms.Checked then
  rpmunits.defaultunit:=rpUnitcms
 else
  rpmunits.defaultunit:=rpUnitinchess;
 if assigned(fdesignframe) then
 begin
  fdesignframe.UpdateInterface(true);
  fdesignframe.UpdateSelection(true);
 end;
end;


procedure TFRpMainFVCL.AUnitCmsExecute(Sender: TObject);
begin
 AUnitCms.Checked:=true;
 AUnitsInchess.Checked:=false;
 UpdateUnits;
end;

procedure TFRpMainFVCL.AUnitsinchessExecute(Sender: TObject);
begin
 AUnitCms.Checked:=false;
 AUnitsInchess.Checked:=true;
 UpdateUnits;
end;

procedure TFRpMainFVCL.CorrectScrollBoxes;
begin
 if assigned(fdesignframe) then
 begin
  // A bug in aligments CLX Windows and Linux Still present in D7/K3
  // forced me to include this corrections
  // To reproduce the bug
  // Maximize, open a report, select text control and restore
  // the top ruler will disapear
//   fdesignframe.SectionScrollBox.HorzScrollBar.Position:=0;
//   fdesignframe.SectionScrollBox.VertScrollBar.Position:=0;
//   fdesignframe.SectionScrollBox.Align:=alnone;
//   fdesignframe.HorzScrollBar.Position:=0;
//   fdesignframe.VertScrollBar.Position:=0;
//   fdesignframe.SectionScrollBox.Align:=alClient;
//   HorzScrollBar.Position:=0;
//   VertScrollBar.Position:=0;
//   MainScrollBox.HorzScrollBar.Position:=0;
//   MainScrollBox.VertScrollBar.Position:=0;
//   LeftPanel.Left:=0;
//   Splitter1.Left:=20;
//   ToolBar1.Left:=0;
 end;
end;


procedure TFRpMainFVCL.FormResize(Sender: TObject);
begin
// The bug in form resize is not present in VCL
// if assigned(fdesignframe) then
// begin
//  fdesignframe.UpdateInterface;
//  CorrectScrollBoxes;
// end;
end;

procedure TFRpMainFVCL.AUserParamsExecute(Sender: TObject);
begin
  rprfvparams.ShowUserParams(report.params);
end;

procedure TFRpMainFVCL.ADriverQTExecute(Sender: TObject);
begin
 ADriverQT.Checked:=true;
 ADriverGDI.Checked:=false;
 ADriverPDF.Checked:=false;
end;

procedure TFRpMainFVCL.ADriverGDIExecute(Sender: TObject);
begin
 ADriverGDI.Checked:=true;
 ADriverQT.Checked:=false;
 ADriverPDF.Checked:=false;
end;

procedure TFRpMainFVCL.ASystemPrintDialogExecute(Sender: TObject);
begin
 ASystemPrintDialog.Checked:=Not ASystemPrintDialog.Checked;
end;

procedure TFRpMainFVCL.AkylixPrintBugExecute(Sender: TObject);
begin
 AKylixPrintBug.Checked:=Not AKylixPrintBug.Checked;
end;


procedure TFRpMainFVCL.UpdateStyle;
begin
end;


procedure TFRpMainFVCL.AHideExecute(Sender: TObject);
var
 i:integer;
begin
 if fobjinsp.SelectedItems.Count<1 then
  exit;
 if (Not (fobjinsp.SelectedItems.Objects[0] is TRpSizePosInterface)) then
  exit;
 for i:=0 to fobjinsp.SelectedItems.Count-1 do
 begin
  TRpSizePosInterface(fobjinsp.SelectedItems.Objects[i]).Visible:=false;
  TRpSizePosInterface(fobjinsp.SelectedItems.Objects[i]).printitem.Visible:=false;
 end;
 fobjinsp.ClearMultiselect;
 fobjinsp.fchangesize.Control:=nil;
end;

procedure TFRpMainFVCL.AShowAllExecute(Sender: TObject);
begin
 // Shows all components
 fdesignframe.ShowAllHiden;
end;


procedure TFRpMainFVCL.MyExceptionHandler(Sender:TObject;E:Exception);
var
 compo:TComponent;
 subrep:TRpSubreport;
 sec,secsel:TRpSection;
 secint:TRpSectionInterface;
 printitem:TRpCommonComponent;
 i,j,k:integer;
 secintitem:TRpSizePosInterface;
 amessage:string;
begin
 // Looks the exception type
 if ((E is TRpReportException) And Assigned(fdesignframe) )then
 begin
  compo:=TRpReportException(E).Component;
  if compo is TRpSubReport then
  begin
   subrep:=TRpSubReport(compo);
   freportstructure.SelectDataItem(subrep);
   fobjinsp.SelectProperty(TRpReportException(E).PropertyName);
  end
  else
  begin
   // If is a section
   if compo is TRpSection then
   begin
    sec:=TRpSection(compo);
    freportstructure.SelectDataItem(sec);
    fobjinsp.SelectProperty(TRpReportException(E).PropertyName);
   end
   else
   begin
    if (compo is TRpCommonComponent) then
    begin
     printitem:=TRpCommonComponent(compo);
     secsel:=nil;
     for i:=0 to report.SubReports.Count-1 do
     begin
      subrep:=report.SubReports.Items[i].SubReport;
      for j:=0 to subrep.Sections.Count-1 do
      begin
       sec:=subrep.Sections.Items[j].Section;
       for k:=0 to sec.ReportComponents.Count-1 do
       begin
        if printitem=sec.ReportComponents.Items[k].Component then
        begin
         secsel:=sec;
         break;
        end;
       end;
       if Assigned(secsel) then
        break;
      end;
      if Assigned(secsel) then
      begin
       freportstructure.SelectDataItem(secsel);
       if Assigned(fobjinsp.CompItem) then
        if (fobjinsp.CompItem is TRpSectionInterface) then
        begin
         secint:=TRpSectionInterface(fobjinsp.CompItem);
         for j:=0 to secint.childlist.Count-1 do
         begin
          secintitem:=TRpSizePosInterface(secint.Childlist.Items[j]);
          if secintitem.printitem=printitem then
          begin
           secintitem.DoSelect;
           fobjinsp.SelectProperty(TRpReportException(E).PropertyName);
           break;
          end;
         end;
        end;
      end;
     end;
    end;
   end;
  end;

 end;
 if assigned(oldonexception) then
 begin
  oldonexception(Sender,E);
 end
 else
 begin
  amessage:=E.Message;
  if Length(E.StackTrace)>0 then
  begin
   amessage := amessage+#10+E.StackTrace;
   RpMessageBox(amessage,SRpError,[smbok],TMessageStyle.smsCritical,TMessageButton.smbOK,TMessageButton.smbOk,true);
  end
  else
    // Titled Error (the style gives the title), Ctrl+C copies the message
    RpMessageBox(amessage,SRpError,[smbok],smsCritical);
 end;
end;


procedure TFRpMainFVCL.FormDestroy(Sender: TObject);
begin
 Application.OnException:=oldonexception;
 Application.OnHint:=oldonhint;
end;

procedure TFRpMainFVCL.ASelectAllExecute(Sender: TObject);
begin
 // Selects all objects of the report
 fobjinsp.SelectAllClass('TRpSizePosInterface');
end;


procedure TFRpMainFVCL.ASelectAllTextExecute(Sender: TObject);
begin
 // Selects all objects of the report
 fobjinsp.SelectAllClass('TRpGenTextInterface');
end;

procedure TFRpMainFVCL.ALeftExecute(Sender: TObject);
begin
 fobjinsp.MoveSelected(1,false);
end;

procedure TFRpMainFVCL.ARightExecute(Sender: TObject);
begin
 fobjinsp.MoveSelected(2,false);
end;

procedure TFRpMainFVCL.AUpExecute(Sender: TObject);
begin
 fobjinsp.MoveSelected(3,false);
end;

procedure TFRpMainFVCL.ADownExecute(Sender: TObject);
begin
 fobjinsp.MoveSelected(4,false);
end;

procedure TFRpMainFVCL.AAlignLeftExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(1);
end;

procedure TFRpMainFVCL.AAlignRightExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(2);
end;

procedure TFRpMainFVCL.AAlignUpExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(3);
end;

procedure TFRpMainFVCL.AAlignDownExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(4);
end;

procedure TFRpMainFVCL.AAlignHorzExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(5);
end;

procedure TFRpMainFVCL.AAlignVertExecute(Sender: TObject);
begin
 fobjinsp.AlignSelected(6);
end;

procedure TFRpMainFVCL.AppHint(Sender:TObject);
begin
 BStatus.Panels.Items[0].Text:=Application.Hint;
end;

procedure TFRpMainFVCL.AStatusBarExecute(Sender: TObject);
begin
 AStatusBar.Checked:=Not AStatusBar.Checked;
 BStatus.Visible:=ASTatusBar.Checked;
end;

procedure TFRpMainFVCL.ADriverPDFExecute(Sender: TObject);
begin
 ADriverQT.Checked:=false;
 ADriverGDI.Checked:=false;
 ADriverPDF.Checked:=true;
end;

procedure TFRpMainFVCL.FormShow(Sender: TObject);
var
 i:integer;
 fileparam:string;
begin
 // -dbxconnectionfile <file>: the connections (and the local schemas next to
 // them) from that file instead of the shared dbxconnections.ini, as
 // printreptopdf and the server allow
 fileparam:='';
 i:=1;
 while i<=ParamCount do
 begin
  if SameText(ParamStr(i),'-dbxconnectionfile') or SameText(ParamStr(i),'--dbxconnectionfile') then
  begin
   if i<ParamCount then
    DBXConnectionsFileOverride:=ParamStr(i+1);
   inc(i,2);
   continue;
  end;
  if (Length(fileparam)=0) and (Length(ParamStr(i))>0) and (ParamStr(i)[1]<>'-') then
   fileparam:=ParamStr(i);
  inc(i);
 end;
 if browsecommandline then
 begin
  if Length(fileparam)>0 then
  begin
   DoOpen(fileparam,false);
  end;
 end;
 oldappidle:=Application.OnIdle;
 Application.OnIdle:=IdleMaximize;
end;

procedure TFRpMainFVCL.IdleMaximize(Sender:TObject;var done:Boolean);
begin
 done:=false;
 Application.OnIdle:=oldappidle;

 WindowState:=wsMaximized;
 // The local schema of the sample reports for the copilot, on a computer
 // that does not have it yet (rpsamplesutil)
 if browsecommandline then
  RpInstallSamplesSchema(RpInstalledSamplesFolder);
 // The designer itself (not inside the IDE) without a report to open: the
 // welcome window with the sample reports, unless the user hid it
 if browsecommandline and (Length(filename)=0) then
  ShowWelcome(true);
end;

procedure TFRpMainFVCL.MSamplesClick(Sender:TObject);
begin
 ShowWelcome(false);
end;

// The welcome window ([Preferences] ShowWelcome of repmand.ini, shared with
// the Lazarus and .NET designers) and what the user chooses there
procedure TFRpMainFVCL.ShowWelcome(AtStartup:Boolean);
var
 inif:TIniFile;
 oldshow,showatstartup:Boolean;
 action:TRpWelcomeAction;
 samplepath:string;
begin
 inif:=TIniFile.Create(configfile);
 try
  oldshow:=inif.ReadBool('Preferences','ShowWelcome',True);
  if AtStartup and (not oldshow) then
   exit;
  showatstartup:=oldshow;
  action:=RpShowWelcomeVCL(Self,showatstartup,samplepath);
  if showatstartup<>oldshow then
  begin
   inif.WriteBool('Preferences','ShowWelcome',showatstartup);
   inif.UpdateFile;
  end;
 finally
  inif.free;
 end;
 case action of
  rwaOpenSample:
   begin
    DoOpen(samplepath,false);
    FormResize(Self);
    // A change of its dataset and its report for the copilot, checked with
    // the AI: the user sends it as it is or changes it
    if Assigned(fchatframe) then
     fchatframe.SetPromptText(RpSamplePrompt(samplepath));
   end;
  rwaNewReport:
   ANewExecute(Self);
  rwaOpenReport:
   AOpenExecute(Self);
 end;
end;

procedure TFRpMainFVCL.ASysInfoExecute(Sender: TObject);
begin
 RpShowSystemInfo;
end;


procedure TFRpMainFVCL.ALibrariesExecute(Sender: TObject);
begin
 ShowModifyConnections(RPalias1.Connections);
 SaveConfig;
end;


procedure TFRpMainFVCL.AAlign1_6Execute(Sender: TObject);
var
 oldtop,i,j,k,gid:integer;
 oldheights:TList<Integer>;
 subrep:TRpSubReport;
 sec:TRpSection;
 cue:TUndoCue;
 op:TChangeObjectOperation;
begin
 if not Assigned(report) then
  exit;
 // The changes are recorded as one undo step: they mark the report
 // modified (they were lost on close without asking) and can be undone
 oldtop:=report.TopMargin;
 oldheights:=TList<Integer>.Create;
 try
  for i:=0 to report.SubReports.Count-1 do
  begin
   subrep:=report.SubReports.Items[i].SubReport;
   for j:=0 to subrep.Sections.Count-1 do
    oldheights.Add(subrep.Sections.Items[j].Section.Height);
  end;
  report.AlignSectionsTo(report.LinesPerInch);
  EnsureUndoCue;
  cue:=TUndoCue(report.UndoCue);
  gid:=-1;
  if oldtop<>report.TopMargin then
  begin
   gid:=cue.GetGroupId;
   op:=TChangeObjectOperation.Create(otModify,gid);
   op.componentName:='REPORT';
   op.componentClass:='TRPREPORT';
   op.parentName:='';
   op.AddProperty('topMargin',ptInteger,oldtop,report.TopMargin);
   cue.AddOperation(op);
  end;
  k:=0;
  for i:=0 to report.SubReports.Count-1 do
  begin
   subrep:=report.SubReports.Items[i].SubReport;
   for j:=0 to subrep.Sections.Count-1 do
   begin
    sec:=subrep.Sections.Items[j].Section;
    if oldheights[k]<>sec.Height then
    begin
     if gid<0 then
      gid:=cue.GetGroupId;
     op:=TChangeObjectOperation.Create(otModify,gid);
     op.componentName:=sec.Name;
     op.componentClass:=UpperCase(sec.ClassName);
     op.AddProperty('height',ptInteger,oldheights[k],sec.Height);
     cue.AddOperation(op);
    end;
    inc(k);
   end;
  end;
 finally
  oldheights.Free;
 end;
 RefreshInterface(Self);
 RefreshCueView;
end;

procedure TFRpMainFVCL.ADeleteExecute(Sender: TObject);
begin
 // Delete current selection
 if fobjinsp.SelectedItems.Count<1 then
  exit;
 if (Not (fobjinsp.SelectedItems.Objects[0] is TRpSizePosInterface)) then
  exit;
 DeleteSelection;
end;


procedure TFRpMainFVCL.DoOpenFromLib(alibname:String;arepname:WideString);
var
 oldfilename:String;
 oldreportname:WideString;
 oldlibraryname:String;
 astream:TStream;
begin
 if Not checksave then
  exit;
 oldfilename:=filename;
 oldreportname:=areportname;
 oldlibraryname:=alibrary;
 try
  alibrary:=alibname;
  areportname:=arepname;
  astream:=rpalias1.Connections.GetReportStream(alibrary,areportname,nil);
  try
   filename:='';
   DoOpenStream(astream);
   Savedialog1.filename:='';
   LastUsedFiles.UseString(alibrary+'->'+areportname);
   UpdateFileMenu;
  finally
   astream.free;
  end;
 except
  alibrary:=oldlibraryname;
  areportname:=oldreportname;
  filename:=oldfilename;
  raise;
 end;
end;

procedure TFRpMainFVCL.AOpenFromExecute(Sender: TObject);
var
 alibname:String;
 arepname:WideString;
begin
 if Not checksave then
  exit;
 arepname:=SelectReportFromLibrary(rpalias1.Connections,alibname);
 if Length(arepname)<1 then
  exit;
 DoOpenFromLib(alibname,arepname);
end;

procedure TFRpMainFVCL.ASaveToExecute(Sender: TObject);
var
 arepname,oldrepname:WideString;
 alibname,oldlibname,oldfilename:String;
begin
 arepname:=SelectReportFromLibrary(rpalias1.Connections,alibname);
 if Length(arepname)<1 then
  exit;
 try
  oldlibname:=alibrary;
  oldrepname:=areportname;
  oldfilename:=filename;
  filename:='';
  alibrary:=alibname;
  areportname:=arepname;
  DoSave;
 except
  alibrary:=oldlibname;
  areportname:=oldrepname;
  filename:=oldfilename;
  raise;
 end;
end;


procedure TFRpMainFVCL.OnFileClick(Sender:TObject);
var
 newfilename:string;
 apos:integer;
begin
 newfilename:=LastusedFiles.LastUsed.Strings[TComponent(Sender).tag];
 if Length(newfilename)<1 then
  exit;
 // Try to open the file
 apos:=Pos('->',newfilename);
 // Check if it's a database library report
 if apos=0 then
  DoOpen(newfilename,false)
 else
 begin
  DoOpenFromLib(Copy(newfilename,1,apos-1),Copy(newfilename,apos+2,Length(newfilename)));
 end;
end;

procedure TFRpMainFVCL.DoSave;
var
 astream:TStream;
begin
 Assert(report<>nil,'Called DoSave without a report assigned');

 SyncActiveDesignSelection;

 if Length(filename)>0 then
 begin
  report.SaveToFile(savedialog1.filename);
  Caption:=SRpRepman+'-'+filename;
  filename:=savedialog1.filename;
  LastUsedFiles.UseString(filename);
 end
 else
 begin
  astream:=TMemoryStream.Create;
  try
   report.SaveToStream(astream);
   astream.Seek(0,soFromBeginning);
   RpAlias1.Connections.SaveReportStream(alibrary,areportname,astream,nil);
  finally
   astream.free;
  end;
  Caption:=SRpRepman+'-'+alibrary+'->'+areportname;
  filename:='';
  LastUsedFiles.UseString(alibrary+'->'+areportname);
 end;

 report.Modified:=False;

 UpdateFileMenu;
end;

procedure TFRpMainFVCL.DoOpenStream(astream:TStream);
begin
 // Creates a new report
 DoDisable;
 report:=TRpReport.Create(Self);
 try
  report.AsyncExecution:=MAsync.Checked;
  report.IsDesignTime:=true;
  report.OnReadError:=OnReadError;
  report.FailIfLoadExternalError:=false;
  report.LoadFromStream(astream);
  ResetDesignChatContextCache;
  DoEnable;
 except
  report.free;
  report:=nil;
  filename:='';
  raise;
 end;
end;

procedure TFRpMainFVCL.DoOpen(newfilename:string;showopendialog:boolean);
var
 astream:TFileStream;
 oldfilename:String;
begin
 if Not checksave then
  exit;
 // Opens an existing report
 if Showopendialog then
 begin
  if Not OpenDialog1.execute then
   Raise EAbort.Create(SRpAbort);
  newfilename:=OpenDialog1.Filename;
 end
 else
  OpenDialog1.Filename:=newfilename;
 astream:=TFileStream.Create(OpenDialog1.Filename,fmOpenRead);
 try
  oldfilename:=filename;
  filename:=newfilename;
  try
   DoOpenStream(astream);
  except
   filename:=oldfilename;
   raise;
  end;
  // A relative SQLite database of the report is looked for in its folder,
  // also by the copies of the report the AI works on (RpReportFolder): the
  // welcome window opens a sample without changing the current folder
  report.ReportFolder:=ExtractFilePath(ExpandFileName(filename));
  RpReportFolder:=report.ReportFolder;
  alibrary:='';
  areportname:='';
  Savedialog1.filename:=filename;
  LastUsedFiles.UseString(filename);
  UpdateFileMenu;
 finally
  astream.free;
 end;
end;

procedure TFRpMainFVCL.MAppFontClick(Sender: TObject);
begin
 FontDialog1.Font.Assign(Screen.IconFont);
 if FontDialog1.Execute then
 begin
  FAppFontName:=FontDialog1.Font.Name;
  FAppFontSize:=FontDialog1.Font.Size;
  FAppFontColor:=FontDialog1.Font.Color;
  if FAppFontSize<3 then
   FAppFontSize:=8;
  FAppFontStyle:=FontStyleTOCLXInteger(FontDialog1.Font.Style);
  UpdateFonts;
 end;
end;

procedure TFRpMainFVCL.MObjFontClick(Sender: TObject);
begin
 FontDialog1.Font.Name:=FObjFontName;
 FontDialog1.Font.Size:=FObjFontSize;
 FontDialog1.Font.Color:=FObjFontColor;
 FontDialog1.Font.Style:=CLXIntegerToFontStyle(FObjFontStyle);
 if FontDialog1.Execute then
 begin
  FObjFontName:=FontDialog1.Font.Name;
  FObjFontSize:=FontDialog1.Font.Size;
  FObjFontColor:=FontDialog1.Font.Color;
  if FObjFontSize<3 then
   FObjFontSize:=8;
  FObjFontStyle:=FontStyleTOCLXInteger(FontDialog1.Font.Style);
  UpdateFonts;
 end;
end;

procedure TFRpMainFVCL.MTypeInfoClick(Sender: TObject);
begin
 MTypeInfo.Checked:=Not MTypeInfo.Checked;

 if Assigned(freportstructure) then
 begin
  freportstructure.browser.showdatatypes:=MTypeInfo.Checked;
 end;
end;

procedure ExecuteReportDotNet(report:TRpReport;preview:boolean;Version:integer);
var
 startinfo:TStartupinfo;
 linecount:string;
 FExename,FCommandLine:string;
 procesinfo:TProcessInformation;
 astring:string;
begin
  linecount:='';
    with startinfo do
    begin
     cb:=sizeof(startinfo);
     lpReserved:=nil;
     lpDesktop:=nil;
     lpTitle:=PChar('Report manager');
     dwX:=0;
     dwY:=0;
     dwXSize:=400;
     dwYSize:=400;
     dwXCountChars:=80;
     dwYCountChars:=25;
     dwFillAttribute:=FOREGROUND_RED or BACKGROUND_RED or BACKGROUND_GREEN or BACKGROUND_BLUe;
     dwFlags:=STARTF_USECOUNTCHARS or STARTF_USESHOWWINDOW;
     cbReserved2:=0;
     lpreserved2:=nil;
    end;
    if version=1 then
     FExename:=ExtractFilePath(Application.exename)+'net\printreport.exe'
    else
     FExename:=ExtractFilePath(Application.exename)+'net2\printreport.exe';
    astring:=RpTempFileName;
    report.StreamFormat:=rpStreamXML;
    report.SaveToFile(astring);
    if preview then
     FCommandLine:=' -deletereport -preview "'+astring+'"'
    else
     FCommandLine:=' -deletereport -printdialog "'+astring+'"';

    if Not CreateProcess(Pchar(FExename),Pchar(Fcommandline),nil,nil,True,NORMAL_PRIORITY_CLASS or CREATE_NEW_PROCESS_GROUP,nil,nil,
    startinfo,procesinfo) then
     RaiseLastOSError;
end;

procedure TFRpMainFVCL.MAsyncClick(Sender: TObject);
begin
 MAsync.Checked:=not MAsync.Checked;
 if Assigned(report) then
 begin
  report.AsyncExecution:=MAsync.Checked;
 end;

end;



procedure TFRpMainFVCL.APrintDialogExecute(Sender: TObject);
begin
 APrintDialog.Checked:=not APrintDialog.Checked;
end;

procedure TFRpMainFVCL.ComboScaleClick(Sender: TObject);
begin
 if Assigned(fdesignframe) then
 begin
  fdesignframe.Scale:=GetScale;
 end;
end;

procedure TFRpMainFVCL.EnsureUndoCue;
begin
 if not Assigned(report) then
  Exit;
 if not Assigned(report.UndoCue) then
  report.UndoCue := TUndoCue.Create(report);
end;

procedure TFRpMainFVCL.ConfigureReportChangeBlocking;
begin
 if not Assigned(report) then
  Exit;
 report.OnBlockChanges:=ReportBlockChanges;
end;

procedure TFRpMainFVCL.DesignInferenceBegin(Sender: TObject);
begin
 if Assigned(report) then
  report.BeginBlockChanges;
end;

procedure TFRpMainFVCL.DesignInferenceEnd(Sender: TObject);
begin
 if Assigned(report) then
  report.EndBlockChanges;
end;

function TFRpMainFVCL.ReportBlockChanges(Sender: TRpBaseReport;
 const AReason: string): Boolean;
begin
 Result:=False;
 if RpMessageBox('Hay una inferencia de IA en curso. Para modificar el informe ahora se cancelara la inferencia. ¿Desea cancelarla y aplicar el cambio?',
  SRpWarning,[smbYes,smbNo],smsWarning,smbYes,smbNo)=smbYes then
 begin
  if Assigned(fchatframe) then
   fchatframe.AISelectionStopRequest(Self);
  Sender.BlockChanges:=False;
  Result:=True;
 end;
end;

function TFRpMainFVCL.GetShortcutFocusedControl: TWinControl;
begin
 Result:=nil;
 if Assigned(Screen.ActiveCustomForm) then
  Result:=Screen.ActiveCustomForm.ActiveControl;
 if (Result=nil) and Assigned(Screen.ActiveForm) then
  Result:=Screen.ActiveForm.ActiveControl;
 if Result=nil then
  Result:=ActiveControl;
end;

function TFRpMainFVCL.IsEditableTextShortcutTarget(AControl: TWinControl): Boolean;
begin
 Result:=False;
 if not Assigned(AControl) then
  Exit;
 if AControl is TCustomEdit then
 begin
  Result:=not TCustomEdit(AControl).ReadOnly;
  Exit;
 end;
 if AControl is TComboBox then
  Result:=TComboBox(AControl).Style<>csDropDownList;
end;

function TFRpMainFVCL.ShouldHandleDesignerUndoShortcut: Boolean;
begin
 Result:=not IsEditableTextShortcutTarget(GetShortcutFocusedControl);
end;

procedure TFRpMainFVCL.DoUndo;
var
 cue: TUndoCue;
 ops: TObjectList<TChangeObjectOperation>;
begin
 if not Assigned(report) then
  Exit;
 report.AssertCanModify('Undo');
 EnsureUndoCue;
 cue := TUndoCue(report.UndoCue);
 if cue.UndoOperations.Count = 0 then
  Exit;
 ops := nil;
 try
  ops := cue.Undo;
 finally
  ops.Free;
  // Also when undo fails: the operations already undone changed the report
  OnUndoRedo(Self);
 end;
end;

procedure TFRpMainFVCL.DoRedo;
var
 cue: TUndoCue;
 ops: TObjectList<TChangeObjectOperation>;
begin
 if not Assigned(report) then
  Exit;
 report.AssertCanModify('Redo');
 EnsureUndoCue;
 cue := TUndoCue(report.UndoCue);
 if cue.RedoOperations.Count = 0 then
  Exit;
 ops := nil;
 try
  ops := cue.Redo;
 finally
  ops.Free;
  // Also when redo fails: the operations already redone changed the report
  OnUndoRedo(Self);
 end;
end;

procedure TFRpMainFVCL.OnUndoRedo(Sender: TObject);
begin
 if Assigned(freportstructure) then
  freportstructure.report := report;
 if Assigned(fdesignframe) then
 begin
  fdesignframe.UpdateInterface(true);
  fdesignframe.UpdateSelection(false);
 end;

 if Assigned(fcueview) then
 begin
  fcueview.RefreshList;
  fcueview.UpdateButtons;
 end;

   UpdateUndoToolbarButtons;
  end;

  procedure TFRpMainFVCL.UpdateUndoToolbarButtons;
  var
   cue: TUndoCue;
  begin
  AUndo.Enabled:=False;
  ARedo.Enabled:=False;
   if not Assigned(report) then
    Exit;
   EnsureUndoCue;
   cue:=TUndoCue(report.UndoCue);
  AUndo.Enabled:=cue.UndoOperations.Count>0;
  ARedo.Enabled:=cue.RedoOperations.Count>0;
  end;

  procedure TFRpMainFVCL.AUndoExecute(Sender: TObject);
  begin
  DoUndo;
  end;

  procedure TFRpMainFVCL.ARedoExecute(Sender: TObject);
  begin
  DoRedo;
  end;

  procedure TFRpMainFVCL.BUndoToolbarClick(Sender: TObject);
  begin
  AUndoExecute(Sender);
  end;

  procedure TFRpMainFVCL.BRedoToolbarClick(Sender: TObject);
  begin
  ARedoExecute(Sender);
  end;



procedure TFRpMainFVCL.StopDesignChatRequest(Sender: TObject);
begin
 if not Assigned(fchatframe) then
  Exit;

 Inc(FDesignContextRefreshVersion);
 FDesignContextRefreshRunning := False;
 FDesignChatPendingPrompt := '';
 FDesignChatValidatedPrompt := '';
 if Assigned(report) then
  report.BlockChanges:=False;
 UpdateDesignContextProgress(False, '');
end;



procedure TFRpMainFVCL.PostDesignContextPayload(APayload: TRpQueuedDesignContextPayload);
begin
 if APayload = nil then
  Exit;
 if HandleAllocated then
  PostMessage(Handle, WM_USER + 207, WPARAM(APayload), 0)
 else
  APayload.Free;
end;

function TFRpMainFVCL.SaveReportAsXml: string;
var
 LStream: TStringStream;
begin
 Result := '';
 if not Assigned(report) then
  Exit;

 LStream := TStringStream.Create('', TEncoding.UTF8);
 try
  WriteReportXML(report, LStream);
  Result := LStream.DataString;
 finally
  LStream.Free;
 end;
end;

function TFRpMainFVCL.BuildDesignChatRequest(
  const APrompt: string): TRpApiModifyReportRequest;
begin
 Result := TRpApiModifyReportRequest.Create;
 Result.AITier := RpAITierTypeFromString(fchatframe.GetAITier);
 Result.Mode := RpReportDesignerModeFromString(fchatframe.GetAIMode);
 Result.ReportDocument := SaveReportAsXml;
 Result.ReportFormat := rdfXml;
 Result.ExistingContextJson := FDesignChatContextJson;
 Result.ReturnModifiedDocument := True;
 Result.SimplifiedPrompt := False;
 Result.UserLanguage := TRpAuthManager.Instance.AILanguage;
 Result.ApiKey := fchatframe.GetSchemaApiKey;
 Result.Config.HubDatabaseId := fchatframe.GetHubDatabaseId;
 Result.Config.HubSchemaId := fchatframe.GetHubSchemaId;
 // A direct connection: its local schema travels inline and the SQL of the
 // assistant runs here (rpdesignerclientsql, in the worker of the chat)
 if (Result.Config.HubDatabaseId = 0) and (Result.Config.HubSchemaId = 0) then
 begin
  Result.Config.LocalAlias := fchatframe.GetLocalSchemaAlias;
  Result.Config.LocalSchemaName := fchatframe.GetLocalSchemaName;
  // Sent with the inline schema: the cloud gives it to the datasets it
  // makes (RpResolveLocalSchemaConfig refuses one that left the file)
  if Result.Config.LocalAlias <> '' then
   Result.Config.SchemaName := Result.Config.LocalSchemaName;
 end;
 TRpAuthManager.Instance.Log(
  'Main BuildDesignChatRequest: HubDatabaseId=' + IntToStr(Result.Config.HubDatabaseId) +
  ' HubSchemaId=' + IntToStr(Result.Config.HubSchemaId) +
  ' LocalAlias=' + Result.Config.LocalAlias +
  ' SchemaApiKey=' + RpMaskSecret(Result.ApiKey));
 Result.UserInstructions.Add(APrompt);
 if Result.AITier = ratLocalAgent then
 begin
  Result.AgentSecret := fchatframe.GetAgentSecret;
  Result.AgentAiId := fchatframe.GetAgentAiId;
  Result.ReasoningEffort := RpAIModeEffort(fchatframe.GetAIMode);
  Result.HasAgentAiId := Result.AgentAiId <> 0;
 end;
end;

  function TFRpMainFVCL.BuildPreprocessSqlContextRequest: TRpApiPreprocessSqlContextRequest;
  var
   I: Integer;
   LConnectionParams: TStringList;
   LDataInfo: TRpDataInfoItem;
   LDataSource: TRpApiPreprocessSqlContextDataSource;
   LDatabaseInfo: TRpDatabaseInfoItem;
   LDataInfoName: string;
  begin
   Result := nil;
   if (not Assigned(report)) or (not Assigned(fchatframe)) then
    Exit;

   LConnectionParams := TStringList.Create;
   try
    for I := 0 to report.DataInfo.Count - 1 do
    begin
     LDataInfo := report.DataInfo.Items[I];
     if Trim(LDataInfo.SQL) = '' then
      Continue;
     if Trim(LDataInfo.SQLExplanation) <> '' then
      Continue;
     if Trim(LDataInfo.SQLExplanationError) <> '' then
      Continue;

     if Result = nil then
     begin
      Result := TRpApiPreprocessSqlContextRequest.Create;
      Result.AITier := RpAITierTypeFromString(fchatframe.GetAITier);
      Result.Mode := RpReportDesignerModeFromString(fchatframe.GetAIMode);
      Result.UserLanguage := TRpAuthManager.Instance.AILanguage;
      Result.ApiKey := fchatframe.GetSchemaApiKey;
      Result.Config.HubDatabaseId := fchatframe.GetHubDatabaseId;
      Result.Config.HubSchemaId := fchatframe.GetHubSchemaId;
      if Result.AITier = ratLocalAgent then
      begin
       Result.AgentSecret := fchatframe.GetAgentSecret;
       Result.AgentAiId := fchatframe.GetAgentAiId;
       Result.ReasoningEffort := RpAIModeEffort(fchatframe.GetAIMode);
       Result.HasAgentAiId := Result.AgentAiId <> 0;
      end;
     end;

     LDataSource := TRpApiPreprocessSqlContextDataSource.Create;
     LDataInfoName := Trim(LDataInfo.Name);
     if LDataInfoName = '' then
      LDataInfoName := Trim(LDataInfo.Alias);
     LDataSource.DataInfoName := LDataInfoName;
     LDataSource.DatabaseAlias := LDataInfo.DatabaseAlias;
     LDataSource.Sql := LDataInfo.SQL;

     LDatabaseInfo := FindDatabaseInfo(report.DatabaseInfo, LDataInfo.DatabaseAlias);
     if (LDatabaseInfo <> nil) and (LDatabaseInfo.Driver = rpdbHttp) then
     begin
      LConnectionParams.Clear;
      LDatabaseInfo.LoadConnectionParams(LConnectionParams);
      LDataSource.Config.HubDatabaseId := StrToInt64Def(LConnectionParams.Values['HubDatabaseId'], 0);
        LDataSource.Config.HubSchemaId := LDataInfo.HubSchemaId;
     end;

     Result.DataSources.Add(LDataSource);
    end;

    if (Result <> nil) and (Result.DataSources.Count = 0) then
    begin
     Result.Free;
     Result := nil;
    end;
   finally
    LConnectionParams.Free;
   end;
  end;

  procedure TFRpMainFVCL.ApplyPreprocessSqlContextResult(
    AResult: TRpApiPreprocessSqlContextResult);
  var
   I: Integer;
   J: Integer;
   LDataInfo: TRpDataInfoItem;
   LDataInfoName: string;
   LResultItem: TRpApiPreprocessSqlContextDataSourceResult;
  begin
   if (not Assigned(report)) or (AResult = nil) then
    Exit;

   for I := 0 to AResult.DataSources.Count - 1 do
   begin
    if not (AResult.DataSources[I] is TRpApiPreprocessSqlContextDataSourceResult) then
     Continue;

    LResultItem := TRpApiPreprocessSqlContextDataSourceResult(AResult.DataSources[I]);
    for J := 0 to report.DataInfo.Count - 1 do
    begin
     LDataInfo := report.DataInfo.Items[J];
     LDataInfoName := Trim(LDataInfo.Name);
     if LDataInfoName = '' then
      LDataInfoName := Trim(LDataInfo.Alias);
     if not SameText(LDataInfoName, LResultItem.DataInfoName) then
      Continue;

     if Trim(LResultItem.SqlExplanation) <> '' then
     begin
      LDataInfo.SQLExplanation := LResultItem.SqlExplanation;
      LDataInfo.SQLExplanationError := '';
     end
     else
     begin
      LDataInfo.SQLExplanation := '';
      LDataInfo.SQLExplanationError := LResultItem.ErrorMessage;
     end;
     Break;
    end;
   end;
  end;

  function TFRpMainFVCL.BuildDesignChatRequestForFrame(Sender: TObject;
    const APrompt: string): TRpApiModifyReportRequest;
  var
   LPrompt: string;
  begin
   Result := nil;
   if (not Assigned(fchatframe)) or (not Assigned(report)) then
    Exit;

   LPrompt := Trim(APrompt);
   if LPrompt = '' then
    Exit;

   if SameText(FDesignChatValidatedPrompt, LPrompt) then
   begin
    Result := BuildDesignChatRequest(LPrompt);
    Exit;
   end;

   if not FDesignContextRefreshRunning then
   begin
    BeginDesignChatContextRefresh(LPrompt, False);
   end;
  end;

function TFRpMainFVCL.BuildDesignDatasetErrorMessage(AOpenErrors: TStrings;
  const AErrorMessage: string): string;
var
 I: Integer;
 LName: string;
 LValue: string;
begin
 Result := Trim(AErrorMessage);
 if (AOpenErrors = nil) or (AOpenErrors.Count = 0) then
  Exit;

 if Result <> '' then
  Result := Result + sLineBreak + sLineBreak;
 Result := Result + 'Some datasets could not be opened:';
 for I := 0 to AOpenErrors.Count - 1 do
 begin
  LName := Trim(AOpenErrors.Names[I]);
  LValue := Trim(AOpenErrors.ValueFromIndex[I]);
  if LName <> '' then
   Result := Result + sLineBreak + '- ' + LName + ': ' + LValue
  else
   Result := Result + sLineBreak + '- ' + LValue;
 end;
end;

function TFRpMainFVCL.ConfirmDesignPromptWithDatasetErrors(
  const ADatasetErrorMessage: string): Boolean;
var
 LMessage: string;
begin
 LMessage := Trim(ADatasetErrorMessage);
 if LMessage = '' then
  Exit(True);

 LMessage := 'Opening datasets failed.' + sLineBreak + sLineBreak +
  LMessage + sLineBreak + sLineBreak +
  'Do you want to send the design request to the assistant anyway?';
 Result := RpMessageBox(LMessage, SRpWarning, [smbYes, smbNo], smsWarning,
  smbYes, smbNo, True) = smbYes;
end;

  function TFRpMainFVCL.BuildPreprocessSqlContextRequestForFrame(
    Sender: TObject): TRpApiPreprocessSqlContextRequest;
  begin
   Result := BuildPreprocessSqlContextRequest;
  end;

  procedure TFRpMainFVCL.ApplyPreprocessSqlContextResultFromFrame(
    Sender: TObject; AResult: TRpApiPreprocessSqlContextResult);
  begin
   ApplyPreprocessSqlContextResult(AResult);
  end;

  procedure TFRpMainFVCL.ApplyModifiedReportDocumentFromFrame(Sender: TObject;
    const AModifiedReportDocument: string);
  begin
   ApplyModifiedReportDocument(AModifiedReportDocument);
  end;

procedure TFRpMainFVCL.ResetDesignChatContextCache;
begin
 FDesignChatContextJson := '';
 FDesignChatContextInitialized := False;
 FDesignChatPendingPrompt := '';
 FDesignChatValidatedPrompt := '';
end;

procedure TFRpMainFVCL.UpdateDesignContextProgress(AActive: Boolean;
  const AStatus: string);
begin
 if Assigned(BStatus) and (BStatus.Panels.Count > 0) then
  BStatus.Panels.Items[0].Text := AStatus;

 if Assigned(fchatframe) then
 begin
  if AActive then
  begin
   if not FDesignContextRefreshRunning then
    fchatframe.BeginProgress('System', AStatus)
   else
    fchatframe.UpdateProgress(AStatus);
  end
  else
   fchatframe.FinishProgress;
 end;

 if FDesignContextProgress = nil then
  Exit;

 FDesignContextProgress.Visible := AActive;
 if AActive and Assigned(BStatus) then
 begin
  FDesignContextProgress.SetBounds(BStatus.Width - 190, 2, 180, BStatus.Height - 4);
  FDesignContextProgress.BringToFront;
 end;
end;

procedure TFRpMainFVCL.BeginDesignChatContextRefresh(const APendingPrompt: string;
  ANotifyOnSuccess: Boolean);
var
 LWorker: TThread;
 LRequestVersion: Integer;
 LReport: TRpReport;
 LStatusMessage: string;
 LDone: IRpRefreshDone;
begin
 if (not Assigned(fchatframe)) or (not Assigned(report)) then
  Exit;

 if FDesignContextRefreshRunning then
  Exit;
 // Not at the same time as a refresh of the expression dialog
 RpWaitReportRefreshes(report);

 fchatframe.SetBusy(True);
 FDesignChatPendingPrompt := APendingPrompt;
 Inc(FDesignContextRefreshVersion);
 LRequestVersion := FDesignContextRefreshVersion;
 LReport := report;
 FDesignContextRefreshRunning := True;
 LDone := RpNewRefreshDone;
 RpRegisterReportRefresh(LReport, LDone);
 if Trim(APendingPrompt) <> '' then
  LStatusMessage := 'Opening datasets...'
 else if ANotifyOnSuccess then
  LStatusMessage := 'Refreshing design context...'
 else
  LStatusMessage := 'Initializing design context...';
 UpdateDesignContextProgress(True, LStatusMessage);

 LWorker := TThread.CreateAnonymousThread(
   procedure
   var
    LPayload: TRpQueuedDesignContextPayload;
      LOpenErrors: TStringList;
      LSchemaOnlyFields: TStringList;
      LSchemaOnlyErrors: TStringList;
   begin
    LPayload := TRpQueuedDesignContextPayload.Create;
      LOpenErrors := TStringList.Create;
      LSchemaOnlyFields := TStringList.Create;
      LSchemaOnlyErrors := TStringList.Create;
    try
      LPayload.RequestVersion := LRequestVersion;
      try
          LReport.PrepareLiveContext(LOpenErrors);
          CollectAgentSchemaOnlyContext(LReport, LSchemaOnlyFields, LSchemaOnlyErrors);
          LPayload.OpenErrors := TStringList.Create;
          LPayload.OpenErrors.Assign(LOpenErrors);
          LPayload.SchemaOnlyFields := TStringList.Create;
          LPayload.SchemaOnlyFields.Assign(LSchemaOnlyFields);
          LPayload.SchemaOnlyErrors := TStringList.Create;
          LPayload.SchemaOnlyErrors.Assign(LSchemaOnlyErrors);
      except
        on E: Exception do
          LPayload.ErrorMessage := E.Message;
      end;

      PostDesignContextPayload(LPayload);
      LPayload := nil;
    finally
        LSchemaOnlyErrors.Free;
        LSchemaOnlyFields.Free;
        LOpenErrors.Free;
      LPayload.Free;
      LDone.SetDone;
    end;
   end);
 LWorker.FreeOnTerminate := True;
 LWorker.Start;
end;

procedure TFRpMainFVCL.RefreshDesignChatContext(Sender: TObject);
begin
 BeginDesignChatContextRefresh('', True);
end;

procedure TFRpMainFVCL.ApplyModifiedReportDocument(
  const AModifiedReportDocument: string);
var
 LStream: TStringStream;
 LOldItems: TObjectList;
 LOldFiles: TList;
 I: Integer;
 LApplied: Boolean;
begin
 if (not Assigned(report)) or (Trim(AModifiedReportDocument) = '') then
  Exit;
 LApplied := False;
 // No refresh may be preparing the report that is replaced
 RpWaitReportRefreshes(report);

 report.BlockChanges:=False;
 // Clear takes the sections and items out of the report without freeing
 // them, and the design frame, the structure and the inspector show them
 // until they are pointed to the loaded report below: they are freed at the
 // end. The XML reader appends the embedded files of the document (the Hub
 // returns them): the report keeps its own ones only if it brings none.
 LOldItems := TObjectList.Create(True);
 LOldFiles := TList.Create;
 LStream := TStringStream.Create(AModifiedReportDocument, TEncoding.UTF8);
 try
  for I := 0 to report.ComponentCount - 1 do
   if report.Components[I] is TRpCommonComponent then
    LOldItems.Add(report.Components[I]);
  for I := 0 to Length(report.EmbeddedFiles) - 1 do
   LOldFiles.Add(report.EmbeddedFiles[I]);
  SetLength(report.EmbeddedFiles, 0);
  try
   report.Clear();
   report.LoadFromStream(LStream);
  finally
   if (LOldFiles.Count > 0) and (Length(report.EmbeddedFiles) = 0) then
   begin
    SetLength(report.EmbeddedFiles, LOldFiles.Count);
    for I := 0 to LOldFiles.Count - 1 do
     report.EmbeddedFiles[I] := TEmbeddedFile(LOldFiles[I]);
    LOldFiles.Clear;
   end;
  end;
  report.AsyncExecution := MAsync.Checked;
  report.IsDesignTime := True;
  report.OnReadError := OnReadError;
  report.FailIfLoadExternalError := False;
  report.Modified := True;
  ConfigureReportChangeBlocking;
  EnsureUndoCue;
  // The Hub adds the Agent connections by name only: without an entry in
  // the connections file the data could not be opened
  if Assigned(fchatframe) and
    (RpEnsureAgentConnections(report.DatabaseInfo, fchatframe.GetHubDatabaseId,
      fchatframe.GetSchemaApiKey) > 0) then
    TRpAuthManager.Instance.Log(
      'Design chat: Reportman AI Agent connections written to the connections file');
  UpdateDesignChatLocalSchemas;

  if Assigned(freportstructure) then
    freportstructure.Report := report;
  if Assigned(fdesignframe) then
  begin
    fdesignframe.report := report;
    fdesignframe.UpdateInterface(True);
    fdesignframe.UpdateSelection(False);
  end;
  if Assigned(fcueview) then
    fcueview.Report := report;

  RefreshCueView;
  FormResize(Self);
  LApplied := True;
 finally
  LStream.Free;
  for I := 0 to LOldFiles.Count - 1 do
   TObject(LOldFiles[I]).Free;
  LOldFiles.Free;
  // If the load failed the interface still shows the old items: keep them
  if not LApplied then
   LOldItems.OwnsObjects := False;
  LOldItems.Free;
 end;
end;

procedure TFRpMainFVCL.WMHandleDesignChatPayload(var Message: TMessage);
var
 LPayload: TRpQueuedDesignChatPayload;
 LProfile: TJSONObject;
 LMessage: string;
begin
 LPayload := TRpQueuedDesignChatPayload(Message.WParam);
 try
  if LPayload = nil then
    Exit;
  if LPayload.RequestVersion <> FDesignChatRequestVersion then
    Exit;

  if Assigned(fchatframe) then
  begin
    case LPayload.Kind of
      rpqdcUpdateStreamingResponse:
        begin
          fchatframe.UpdateStreamingResponse(LPayload.Actor1,
            LPayload.ChunkType1, LPayload.Text1, LPayload.PrefillPercent,
            LPayload.LogText1, LPayload.ProgressId1);
          fchatframe.UpdateStreamingTokens(LPayload.InputTokens,
            LPayload.OutputTokens, LPayload.ProgressId1,
            LPayload.PrefillPercent);
          fchatframe.CompleteStreamingProgress(LPayload.Actor1,
            LPayload.ChunkType1, LPayload.ProgressId1);
          Exit;
        end;
      rpqdcAddAssistantMessage:
        begin
          FDesignChatValidatedPrompt := '';
          fchatframe.FinishStreamingResponse;
          fchatframe.SetBusy(False);
          fchatframe.AddAssistantMessage(LPayload.Text1);
          Exit;
        end;
    end;
  end;

  FDesignChatValidatedPrompt := '';
  if Assigned(fchatframe) then
  begin
    if (LPayload.InputTokens > 0) or (LPayload.OutputTokens > 0) then
      fchatframe.UpdateStreamingTokens(LPayload.InputTokens, LPayload.OutputTokens);
    fchatframe.FinishStreamingResponse;
    fchatframe.SetBusy(False);
  end;

  if (Trim(LPayload.UserProfileJson) <> '') and
    (not SameText(Trim(LPayload.UserProfileJson), 'null')) then
  begin
    LProfile := TJSONObject.ParseJSONValue(LPayload.UserProfileJson) as TJSONObject;
    try
      if (LProfile <> nil) and Assigned(fchatframe) then
        fchatframe.UpdateUserProfile(LProfile);
    finally
      LProfile.Free;
    end;
  end;

  if Trim(LPayload.ErrorMessage) <> '' then
  begin
    if Assigned(fchatframe) then
      fchatframe.AddAssistantMessage(LPayload.ErrorMessage);
    Exit;
  end;

  if Trim(LPayload.Text1) <> '' then
  begin
    try
      ApplyModifiedReportDocument(LPayload.Text1);
    except
      on E: Exception do
      begin
        if Assigned(fchatframe) then
          fchatframe.AddAssistantMessage('The server returned a modified report, but it could not be loaded: ' + E.Message);
        Exit;
      end;
    end;
  end;

  LMessage := Trim(LPayload.Text2);
  if LMessage = '' then
  begin
    if Trim(LPayload.Text1) <> '' then
      LMessage := 'Report updated.'
    else
      LMessage := 'No report changes were returned.';
  end;

  if Assigned(fchatframe) then
    fchatframe.AddAssistantMessage(LMessage);
 finally
  LPayload.Free;
 end;
end;

  procedure TFRpMainFVCL.WMHandleDesignContextPayload(var Message: TMessage);
  var
   LPayload: TRpQueuedDesignContextPayload;
   LErrorMessage: string;
   LPendingPrompt: string;
    LDatasetErrorMessage: string;
  begin
   LPayload := TRpQueuedDesignContextPayload(Message.WParam);
   try
    if LPayload = nil then
      Exit;
    if LPayload.RequestVersion <> FDesignContextRefreshVersion then
      Exit;

    FDesignContextRefreshRunning := False;
    if Trim(LPayload.ErrorMessage) <> '' then
    begin
      FDesignChatContextJson := '';
      FDesignChatContextInitialized := False;
      LErrorMessage := LPayload.ErrorMessage
    end
    else
    begin
      FDesignChatContextJson := BuildDesignExpressionContextJson(report,
        RpAlias1,
        LPayload.OpenErrors,
        LPayload.SchemaOnlyFields,
        LPayload.SchemaOnlyErrors,
        LErrorMessage);
      FDesignChatContextInitialized := Trim(FDesignChatContextJson) <> '';
    end;

    UpdateDesignContextProgress(False, '');
    if Assigned(fchatframe) then
      fchatframe.SetBusy(False);

    LPendingPrompt := Trim(FDesignChatPendingPrompt);
    FDesignChatPendingPrompt := '';
    LDatasetErrorMessage := BuildDesignDatasetErrorMessage(LPayload.OpenErrors,
      LErrorMessage);

    if LPendingPrompt <> '' then
    begin
      if not ConfirmDesignPromptWithDatasetErrors(LDatasetErrorMessage) then
      begin
        FDesignChatValidatedPrompt := '';
        if Assigned(fchatframe) then
          fchatframe.AddAssistantMessage('Design request canceled after dataset validation.');
        Exit;
      end;

      FDesignChatValidatedPrompt := LPendingPrompt;
      fchatframe.StartDesignPrompt(LPendingPrompt);
      Exit;
    end;

    if Trim(LErrorMessage) <> '' then
    begin
      if Assigned(fchatframe) then
        fchatframe.AddAssistantMessage('Context refresh failed: ' + LErrorMessage);
      Exit;
    end;

    if Assigned(fchatframe) then
    begin
      if Trim(LDatasetErrorMessage) <> '' then
        fchatframe.AddAssistantMessage('Context refreshed with dataset errors.' +
          sLineBreak + LDatasetErrorMessage)
      else
        fchatframe.AddAssistantMessage('Context refreshed.');
    end;
   finally
    LPayload.Free;
   end;
  end;

procedure TFRpMainFVCL.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
 if (Shift = [ssCtrl]) and (Key = Ord('Z')) and ShouldHandleDesignerUndoShortcut then
 begin
  Key := 0;
  DoUndo;
 end
 else if (Shift = [ssCtrl]) and (Key = Ord('Y')) and ShouldHandleDesignerUndoShortcut then
 begin
  Key := 0;
  DoRedo;
 end;
end;

procedure TFRpMainFVCL.RefreshCueView;
begin
 if Assigned(fcueview) then
 begin
  fcueview.RefreshList;
  fcueview.UpdateButtons;
 end;
   UpdateUndoToolbarButtons;
end;

end.
