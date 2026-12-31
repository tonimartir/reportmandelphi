{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       The report base component, it contains          }
{       subreports, pagesetup, printer selection...     }
{                                                       }
{                                                       }
{       Copyright (c) 1994-2019 Toni Martir             }
{       toni@reportman.es                                   }
{                                                       }
{       This file is under the MPL license              }
{       If you enhace this file you must provide        }
{       source code                                     }
{                                                       }
{                                                       }
{*******************************************************}
// One report is composed of subreports, the report has
// page setup properties and a subreport list
// The subreports are printed in order and can have
// diferent datasources, grouping, sections etc

unit rpbasereport;

interface

{$I rpconf.inc}

uses Classes,sysutils,rptypes,rpsubreport,rpsection,rpsecutil,rpmdconsts,
 rpdatainfo,rpparams,rpeval,rptypeval,rpprintitem,rpmdbarcode,
 rpmetafile,
{$IFDEF USEVARIANTS}
 types,dateutils,Variants,
{$ENDIF}
 rpalias,db,
{$IFDEF USEZLIB}
{$IFDEF DELPHI2009UP}
 zlib,
{$ENDIF}
{$IFNDEF DELPHI2009UP}
 rpmzlib,
{$ENDIF}
{$ENDIF}
{$IFDEF USERPDATASET}
 rpdataset,
{$ENDIF}
{$IFDEF LINUX}
 {$IFNDEF FPC}
  // Libc,
 {$ENDIF}
{$ENDIF}
{$IFDEF MSWINDOWS}
  mmsystem,windows,
{$ENDIF}
 rpmunits;


const
 MILIS_PROGRESS_DEFAULT=500;
 // 1 cms=574
 // 0.5 cms=287
 CONS_DEFAULT_GRIDWIDTH=115;
 CONS_DEFAULT_GRIDCOLOR=$FF0000;
 CONS_MIN_GRID_WIDTH=10;
 // 29,7/2.54*1440
 DEFAULT_PAGEHEIGHT=16837;
 DEFAULT_PAGEWIDTH=11906;
 // default Margins
 // Left 1 cm, Right 1 cm, Top 1 cm Bottom 1.5 cm
 DEFAULT_LEFTMARGIN=574;
 DEFAULT_RIGHTMARGIN=574;
 DEFAULT_BOTTOMMARGIN=861;
 DEFAULT_TOPMARGIN=574;
 // Minimum grid

type
 TRpBaseReport=class;
 TRpReportBlockChangesEvent=function(Sender:TRpBaseReport;const AReason:string):Boolean of object;
 ERpReportChangesBlocked=class(EAbort);
 TRpSubReportListItem=class;
 TRpProgressEvent=procedure (Sender:TRpBaseReport;var docancel:boolean) of object;
 TRpSubReportList=class(TCollection)
  private
   FReport:TRpBaseReport;
   function GetItem(Index:Integer):TRpSubReportListItem;
   procedure SetItem(index:integer;Value:TRpSubReportListItem);
  public
   constructor Create(rp:TRpBaseReport);
   function Add:TRpSubReportListItem;
   function IndexOf(Value:TRpSubReport):integer;
   property Items[index:integer]:TRpSubReportListItem read GetItem write SetItem;default;
 end;
 TRpSubReportListItem=class(TCollectionItem)
  private
   FSubReport:TRpSubReport;
   procedure SetSubReport(Value:TRpSubReport);
  public
   procedure Assign(Source:TPersistent);override;
  published
   property SubReport:TRpSubReport read FSubReport write SetSubReport;
 end;

 TIdenReportVar=class(TIdenFunction)
  private
   FReport:TRpBaseReport;
  protected
   function GetRpValue:TRpValue;override;
  public
   varname:string;
  end;

 TIdenEOF=class(TIdenFunction)
  private
   FReport:TRpBaseReport;
  protected
   function GetRpValue:TRpValue;override;
  public
   constructor Create(AOwner:TComponent);override;
  end;

 TThreadExecReport=class;

 TRpBaseReport=class(TComponent, IPropertiesItem)
  private
   FSubReports:TRpSubReportList;
   FPageOrientation:TRpOrientation;
   FPagesize:TRpPagesize;
   FPageSizeQt:integer;
   FPageWidth:TRpTwips;
   FPageHeight:TRpTwips;
   FCustomPageWidth:TRpTwips;
   FCustomPageHeight:TRpTwips;
   FPageBackColor:TRpColor;
   FPreviewStyle:TRpPreviewStyle;
   FPreviewWindow:TRpPreviewWindowStyle;
   FPreviewMargins:Boolean;
   FOnReadError:TReaderError;
   FDataInfo:TRpDataInfoList;
   FDatabaseInfo:TRpDatabaseInfoList;
   FParams:TRpParamList;
   FGridVisible:Boolean;
   FGridEnabled:Boolean;
   FGridColor:integer;
   FGridLines:Boolean;
   FGridWidth:integer;
   FGridHeight:integer;
   FLanguage:integer;
   FMetafile:TRpMetafileReport;
   FOnProgress:TRpProgressEvent;
   FLeftMargin,FTopMargin,FRightMargin,FBottomMargin:TRpTwips;
   FCopies:integer;
   FCollateCopies:boolean;
   FTwoPass:boolean;
   FMilisProgres:integer;
   FPrinterFonts:TRpPrinterFontsOption;
   difmilis:int64;
   FPrinterSelect:TRpPrinterSelect;
   FPrintOnlyIfDataAvailable:Boolean;
   FStreamFormat:TRpStreamFormat;
   FReportAction:TRpReportActions;
   FPreviewAbout:Boolean;
   FUndoCue:TObject;
   FReportFolder:string;
    FBlockChangesCount:Integer;
    FBlockChangesSource:TRpBaseReport;
    FOnBlockChanges:TRpReportBlockChangesEvent;
   // Default font properties
   FWFontName:widestring;
   FLFontName:widestring;
   FFontSize:smallint;
   FFontSizeHundredths:smallint;
   FFontRotation:smallint;
   FFontStyle:integer;
   FFontColor:integer;
   FBackColor:integer;
   FTransparent:Boolean;
   FCutText:Boolean;
   FWordWrap:Boolean;
   FAlignMent:integer;
   FVAlignMent:integer;
   FSingleLine:boolean;
   FType1Font:TRpType1Font;
   FBidiModes:TStrings;
   FMultiPage:Boolean;
   FPrintStep:TRpSelectFontStep;
   FPaperSource:Integer;
   FDuplex:Integer;
   FForcePaperName:String;
   FLinesPerInch:Word;
   fintpageindex:integer;
   FOnWorkAsyncError:TWorkAsyncError;
   FOnWorkProgress:TMetaFileWorkProgress;
   FProgressStage:TRpProgressStage;
   // Not its alias: an asynchronous report writes it in its thread
   FProgressItem:TRpDataInfoItem;
   FProgressRecord:integer;
   FProgressRecordCount:integer;
   FProgressPage:integer;
   FProgressPageCount:integer;
   FProgressSubReport:TRpSubReport;
   FInProgress:Boolean;
   FStopped:Boolean;
  FModified:Boolean;
   procedure FInternalOnReadError(Reader: TReader; const Message: string;
    var Handled: Boolean);
   procedure SetSubReports(Value:TRpSubReportList);
   procedure SetDataInfo(Value:TRpDataInfoList);
   procedure SetDatabaseInfo(Value:TRpDatabaseInfoList);
   procedure SetParams(Value:TRpParamList);
   procedure SetGridWidth(Value:TRpTwips);
   procedure SetGridHeight(Value:TRpTwips);
  function GetBlockChanges:Boolean;
  procedure SetBlockChanges(Value:Boolean);
   procedure SetFontSize(Value:smallint);
   procedure SetFontSizeHundredths(Value:smallint);
   function GetFontSizeDecimal:double;
   procedure SetFontSizeDecimal(Value:double);
   procedure ReadWFontName(Reader:TReader);
   procedure WriteWFontName(Writer:TWriter);
   procedure ReadLFontName(Reader:TReader);
   procedure WriteLFontName(Writer:TWriter);
   procedure ReadEmbeddedFiles(Reader:TReader);
   procedure WriteEmbeddedFiles(Writer:TWriter);
   procedure SetBidiModes(Value:TStrings);
   function Newlanguage(alanguage:integer):integer;
   procedure StopWork;
   function Listening:Boolean;
   procedure CallProgress;
   procedure DataWait(Sender:TObject;var docancel:boolean);
   procedure DataRead(Sender:TObject;const datasetalias:string;count:integer);
   procedure WaitAsyncPage(pageindex:integer);
   procedure WaitAsyncEnd;
   function InAsyncThread:Boolean;
   function GetProgressDataset:string;
  protected
    oldprintedsectionext:TPoint;
    oldprintedsection:TRpSection;
    printingonepass:boolean;
    AbortingThread:Boolean;
    FThreadExec:TThreadExecReport;
    FExecuting:Boolean;
    FUpdatePageSize:Boolean;
    currentorientation:TRpOrientation;
    oldorientation: TRpOrientation;
    lasterrorprocessing:WideString;
    FTotalPagesList:TList;
    FEvaluator:TRpEvaluator;
    FIdentifiers:TStringList;
    FAliasList:TRpAlias;
    FCompose:Boolean;
    FPendingSections:TStringList;
    section:TRpSection;
    subreport:TRpSubreport;
    FRecordCount:integer;
    FDriver:TRpPrintDriver;
    // Identifiers
    Fidenpagenum:TIdenReportVar;
    Fidenlanguage:TIdenReportVar;
    Fidenpagenumgroup:TIdenReportVar;
    FidenEof:TIdenEof;
    Fidenfreespace:TIdenReportVar;
    Fidenpagewidth:TIdenReportVar;
    Fidenpageheight:TIdenReportVar;
    Fidenfreespacecms:TIdenReportVar;
    Fidenfreespaceinch:TIdenReportVar;
    Fidencurrentgroup:TIdenReportVar;
    FIdenfirstsection:TIdenReportVar;
    // Other
    FInternalPageWidth:TRpTwips;
    FInternalPageHeight:TRpTwips;
    FDataAlias:TRpAlias;
    pageposy,pageposx:integer;
    freespace:integer;
    printedsomething:Boolean;
    gheaders,gfooters:TList;
    FGroupHeaders:TStringList;
    FPDFConformance:TPDFConformanceType;
    FPDFCompressed: boolean;
    FDocAuthor:string;
    FDocTitle:string;
    FDocCreator:string;
    FDocKeywords:string;
    FDocSubject:string;
    FDocProducer:string;
    FDocCreationDate: string;
    FDocModificationDate: string;
    FDocXMPContent: string;
{$IFDEF MSWINDOWS}
   mmfirst,mmlast:DWORD;
{$ENDIF}
{$IFDEF LINUX}
   milifirst,mililast:TDatetime;
{$ENDIF}
    rPageSizeQt:TPageSizeQt;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent);override;
    procedure UpdateCachedSources(alias:string);
    procedure CheckProgress(finished:Boolean);
    // The progress: the queries that open, the record reached in the dataset of
    // the main subreport (the child subreports do not change it) and the pages
    procedure ProgressOpening(item:TRpDataInfoItem);
    procedure ProgressProcessing;
    procedure ProgressRecordReached(subrep:TRpSubReport;newrecord:Boolean);
    procedure ProgressDrawing(page,pagecount:integer);
    procedure ProgressFinishing;
    // The queries run in the helper thread when somebody listens
    procedure UpdateDataWait;
    // Stops the thread of an asynchronous report and waits for its end
    procedure AbortAsyncThread;
    // It was stopped: the report ends in the last whole page
    procedure EndStopped;
    procedure ClearProgress;
    // The progress event is being called
    property InProgress:Boolean read FInProgress;
    procedure  FillGlobalHeaders;
    procedure ClearTotalPagesList;
    function OnGraphicOp(Top,Left,Width,Height:integer;
     DrawStyle:integer;BrushStyle:integer;BrushColor:integer;
     PenStyle:integer;PenWidth:integer; PenColor:integer):Boolean;
    function OnPageOp(indexqt:integer;custom:Boolean;
     customwidth,customheight,papersource:integer;
     ForcePaperName:String;duplex:integer):Boolean;
    function OnOrienationOp(orientation:integer):Boolean;
    function OnImageOp(Top,Left,Width,Height:integer;
     DrawStyle,DPIRes:integer;PreviewOnly:Boolean;Image:WideString):Boolean;
    function OnBarcodeOp (Top,Left,Width,Height:integer;
     Expression,DisplayFormat:WideString;BarType,Modul:Integer;Ratio,Rotation:Currency;
     CalcChecksum:Boolean;BrushColor:Integer):Boolean;
    function OnTextOp(Top,Left,Width,Height:integer;
     Text,LFontName,WFontName:WideString;
     FontSize,FontRotation,FontStyle,FontColor,Type1Font:integer;
     CutText:boolean;Alignment:integer;WordWrap,RightToLeft:Boolean;
     PrintStep,BackColor:integer;transparent:boolean):Boolean;
    function OnTextheight(Text,LFontName,WFontName:WideString;
     RectWidth,FontSize,FontStyle,Type1Font:integer;
     PrintStep:integer):integer;
    function ReOpenOp(datasetname:String;sql:Widestring):BOolean;
    function OnParamInfo(ParamName:String;index:integer):String;
    procedure CheckIfDataAvailable;
    procedure UpdateParamsBeforeOpen(index:integer;doeval:boolean);
    procedure UpdateAliasDataset(index:integer);
    procedure DefineProperties(Filer:TFiler);override;
    procedure  DoPrintInternal;
    property OnWorkProgress:TMetaFileWorkProgress read FOnWorkProgress write
     FOnWorkProgress;
  public
   Errorprocessing:Boolean;
   FailIfLoadExternalError:Boolean;
   printing:boolean;
   CurrentSubReportIndex:integer;
   CurrentSectionIndex:integer;
   PageNum:integer;
   PageNumGroup:integer;
   LastPage:Boolean;
   ProgressToStdOut:Boolean;
   AdoNetDriver:integer;
   AsyncExecution:boolean;
   maximum_width:integer;
   maximum_height:integer;
   TouchEnabled:Boolean;
   EmbeddedFiles: array of TEmbeddedFile;
   procedure Clear;
  procedure BeginBlockChanges;
  procedure EndBlockChanges;
  function CanModify(const AReason:string=''):Boolean;
  procedure AssertCanModify(const AReason:string='');
   procedure LoadExternals;virtual;
   procedure AddReportItemsToEvaluator(eval:TRpEvaluator);
   procedure InitEvaluator;
   procedure BeginPrint(Driver:TRpPrintDriver);virtual;abstract;
   procedure EndPrint;virtual;abstract;
   function PrintNextPage:boolean;virtual;abstract;
   procedure PrintAll(Driver:TRpPrintDriver);
   property RecordCount:integer read FRecordCount;
   property Metafile:TRpMetafileReport read FMetafile;
   property Identifiers:TStringList read FIdentifiers;
   constructor Create(AOwner:TComponent);override;
   destructor Destroy;override;
   procedure FreeSubreports;
   function AddSubReport:TRpSubReport;
   procedure DeleteSubReport(subr:TRpSubReport);
   // Streaming functions and properties
   procedure SaveToStream(Stream:TStream);
   procedure SaveToFile(Filename:string);
   procedure LoadFromStream(Stream:TStream);
   procedure LoadFromFile(FileName:string);
   // Folder of the file the report was loaded from or saved to, with the path
   // delimiter (the designers set it too): a relative SQLite database of a
   // connection is looked for there first. Not saved with the report.
   property ReportFolder:string read FReportFolder write FReportFolder;
   property OnReadError:TReaderError read FOnReadError write FOnReadError;
   // The font size in points with its decimals, two at most
   property FontSizeDecimal:double read GetFontSizeDecimal write SetFontSizeDecimal;
   // Design functions
   procedure Createnew;
   // Print functions
   procedure ActivateDatasets;
  procedure ActivateDatasetsTolerant(AOpenErrors: TStrings);
   procedure DeActivateDatasets;
  procedure PrepareLiveContext(AOpenErrors: TStrings);
   procedure AddTotalPagesItem(apageindex,aobjectindex:integer;
    adisplayformat:widestring);
   function IsDotNet:boolean;
   property OnWorkAsyncError:TWorkAsyncError read FOnWorkAsyncError write FOnWorkAsyncError;
   property Evaluator:TRpEvaluator read FEvaluator;
   procedure Compose(PrevReport:TRpBaseReport;execute:Boolean;ADriver:TRpPrintDriver);
   property OnProgress:TRpProgressEvent read FOnProgress write FOnProgress;
   // The progress, for OnProgress and for the OnWorkProgress of the metafile
   property ProgressStage:TRpProgressStage read FProgressStage;
   // The dataset that opens, is read or prints ('' when there is none)
   property ProgressDataset:string read GetProgressDataset;
   // The record reached of it, that never goes back; below 1 when it has none
   property ProgressRecord:integer read FProgressRecord;
   // Its records when they were all in memory already; -1 when it is not known
   property ProgressRecordCount:integer read FProgressRecordCount;
   property ProgressPage:integer read FProgressPage;
   // The pages of the report when they were all calculated before drawing
   // began; -1 while they are being calculated
   property ProgressPageCount:integer read FProgressPageCount;
   // It was stopped: the pages that it has are not the whole report
   property Stopped:Boolean read FStopped;
   // The progress as a text for the user, in his language
   function ProgressText:widestring;
   property AliasList:TRpAlias read FAliasList write FAliasList;
   property idenpagenum:TIdenReportVar read fidenpagenum;
   property idenlanguage:TIdenReportVar read fidenlanguage;
   property ideneof:TIdenEof read fideneof;
   property idenfreespace:TIdenReportVar read fidenfreespace;
   property idenfreespacecms:TIdenReportVar read fidenfreespacecms;
   property idenfreespaceinch:TIdenReportVar read fidenfreespaceinch;
   property idencurrentgroup:TIdenReportVar read fidencurrentgroup;
   property MilisProgres:integer read FMilisProgres write FMilisProgres
    default MILIS_PROGRESS_DEFAULT;
   procedure AlignSectionsTo(linesperinch:integer);
   procedure SetLanguage(index:integer);
   procedure PrepareParamsBeforeOpen;
   procedure AssignDefaultFontTo(aitem:TRpGenTextComponent);
   procedure GetDefaultFontFrom(aitem:TRpGenTextComponent);
   function GetSQLValue(connectionname,sql:String):Variant;
   function RequestPage(pageindex:integer):boolean;
   function CheckParameters(paramlist:TRpParamList;var paramname,amessage:string):Boolean;
   function FindReporItemByName(itemName: string):TObject;
  property Modified:Boolean read FModified write FModified;
    property BlockChanges:Boolean read GetBlockChanges write SetBlockChanges;
  property BlockChangesSource:TRpBaseReport read FBlockChangesSource write FBlockChangesSource;
    property OnBlockChanges:TRpReportBlockChangesEvent read FOnBlockChanges write FOnBlockChanges;
   // Default Font properties
   property WFontName:widestring read FWFontName write FWFontName;
   property LFontName:widestring read FLFontName write FLFontName;
   procedure SetItemProperty(const propName: string; const value: Variant); virtual;
   function GetItemProperty(const propName: string): Variant; virtual;

  published
   property GridVisible:Boolean read FGridVisible write FGridVisible default true;
   property GridLines:Boolean read FGridLines write FGridLines default false;
   property GridEnabled:Boolean read FGridEnabled write FGridEnabled default true;
   property GridColor:integer read FGridColor write FGridColor default CONS_DEFAULT_GRIDCOLOR;
   property GridWidth:TRpTwips read FGridWidth write SetGridWidth default CONS_DEFAULT_GRIDWIDTH;
   property GridHeight:TRpTwips read FGridHeight write SetGridHeight default CONS_DEFAULT_GRIDWIDTH;
   // PageSetup properties
   property PageOrientation:TRpOrientation read FPageOrientation
    write FPageOrientation default rpOrientationDefault;
   property Pagesize:TRpPageSize read FPagesize write FPageSize
     default rpPageSizeDefault;
   property PagesizeQt:integer read FPagesizeQt write FPageSizeQt
     default 0;
   property PageHeight:TRpTwips read FPageHeight write FPageHeight
    default DEFAULT_PAGEHEIGHT;
   property PageWidth:TRpTwips read FPageWidth write FPageWidth
    default DEFAULT_PAGEWIDTH;
   property CustomPageHeight:TRpTwips read FCustomPageHeight write FCustomPageHeight
    default DEFAULT_PAGEHEIGHT;
   property CustomPageWidth:TRpTwips read FCustomPageWidth write FCustomPageWidth
    default DEFAULT_PAGEWIDTH;
   property PageBackColor:TRpColor read FPageBackColor write FPageBackColor;
   property PreviewStyle:TRpPreviewStyle read FPreviewStyle
    write FPreviewStyle default spWide;
   property PreviewMargins:Boolean read FPreviewMargins
    write FPreviewMargins default false;
   property PreviewWindow:TRpPreviewWindowStyle read FPreviewWindow
    write FPreviewWindow default spwNormal;
   property LeftMargin:TRpTwips read FLeftMargin write FLeftMargin
    default DEFAULT_LEFTMARGIN;
   property TopMargin:TRpTwips read FTopMargin write FTopMargin
    default DEFAULT_TOPMARGIN;
   property RightMargin:TRpTwips read FRightMargin write FRightMargin
    default DEFAULT_RIGHTMARGIN;
   property BottomMargin:TRpTwips read FBottomMargin write FBottomMargin
    default DEFAULT_BOTTOMMARGIN;
   property PrinterSelect:TRpPrinterSelect read FPrinterSelect write FPrinterSelect
    default pRpDefaultPrinter;
   // Subreports
   property SubReports:TRpSubReportList read FSubReports write SetSubReports;
   property DataInfo:TRpDataInfoList read FDataInfo write SetDataInfo;
   property DatabaseInfo:TRpDatabaseInfoList read FDatabaseInfo write SetDatabaseInfo;
   property Params:TRpParamList read FParams write SetParams;
   // Language
   property Language:integer read FLanguage write SetLanguage default -1;
   // Other
   property Copies:integer read FCopies write FCopies default 1;
   property CollateCopies:boolean read FCollateCopies write FCollateCopies default false;
   property TwoPass:boolean read FTwoPass write FTwoPass default false;
   property PrinterFonts:TRpPrinterFontsOption read FPrinterFonts
    write FPrinterFonts default rppfontsdefault;
   property PrintOnlyIfDataAvailable:Boolean read FPrintOnlyIfDataAvailable
    write FPrintOnlyIfDataAvailable default false;
   property StreamFormat:TRpStreamFormat read FStreamFormat
    write FStreamFormat;
   property UndoCue:TObject read FUndoCue write FUndoCue;
   property ReportAction:TRpReportActions read FReportAction write FReportAction;
   property PreviewAbout:Boolean read FPreviewAbout write FPreviewAbout
    default true;
   // Default font props
   property Type1Font:TRpType1Font read FType1Font write FType1Font;
   // Setting the whole points leaves the size without decimals. The hundredths of a point
   // are saved after them, only when there are any
   property FontSize:smallint read FFontSize write SetFontSize default 10;
   property FontSizeHundredths:smallint read FFontSizeHundredths write SetFontSizeHundredths default 0;
   property FontRotation:smallint read FFontRotation write FFontRotation default 0;
   property FontStyle:integer read FFontStyle write FFontStyle default 0;
   property FontColor:integer read FFontColor write FFontColor default 0;
   property BackColor:integer read FBackColor write FBackColor default $FFFFFF;
   property Transparent:Boolean read FTransparent write FTransparent default true;
   property CutText:Boolean read FCutText write FCutText default false;
   property Alignment:integer read FAlignment write FAlignment default 0;
   property VAlignment:integer read FVAlignment write FVAlignment default 0;
   property WordWrap:Boolean read FWordWrap write FWordWrap default false;
   property SingleLine:boolean read FSingleLine write FSingleLine default false;
   property BidiModes:TStrings read FBidiModes write SetBidiModes;
   property MultiPage:Boolean read FMultiPage write FMultiPage default false;
   property PrintStep:TRpSelectFontStep read FPrintStep write FPrintStep
    default rpselectsize;
   // Paper source
   property PaperSource:Integer read FPaperSource write FPaperSource default 0;
   property Duplex:Integer read FDuplex write FDuplex default 0;
   property ForcePaperName:String read FForcePaperName write FForcePaperName;
   // Interline
   property LinesPerInch:Word read FLinesPerInch write FLinesPerInch default 600;
   property PDFConformance:TPDFConformanceType read FPDFConformance write FPDFConformance default PDF_1_4;
   property PDFCompressed:boolean read FPDFCompressed write FPDFCompressed  default false;
   // Metadata
   property DocAuthor:string read FDocAuthor write FDocAuthor;
   property DocTitle:string read FDocTitle write FDocTitle;
   property DocSubject:string read FDocSubject write FDocSubject;
   property DocProducer:string read FDocProducer write FDocProducer;
   property DocCreator:string read FDocCreator write FDocCreator;
   property DocCreationDate:string read FDocCreationDate write FDocCreationDate;
   property DocModificationDate:string read FDocModificationDate write FDocModificationDate;
   property DocKeywords:string read FDocKeywords write FDocKeywords;
   property DocXMPContent:string read FDocXMPContent write FDocXMPContent;
 end;

 TThreadExecReport=class(TThread)
  public
   report:TRpBaseReport;
   docancel:boolean;
   procedure Execute;override;
   procedure DoProgress;
  end;

implementation

uses rpxmlstream,rplabelitem,rpmdchart{$IFDEF FPC},rpstreamfpc{$ENDIF};




function TIdenReportVar.GeTRpValue:TRpValue;
var
 subrep:TRpSubReport;
begin
 Result:=Null;
 if ((varname='PAGE') or (varname='PAGINA')) then
  Result:=freport.PageNum+1
 else
  if ((varname='PAGENUM') or (varname='NUMPAGINA')) then
   Result:=freport.PageNumGroup+1
  else
  if varname='FREE_SPACE_TWIPS' then
   Result:=freport.freespace
  else
   if varname='FREE_SPACE_CMS' then
    Result:=twipstocms(freport.freespace)
   else
    if varname='FREE_SPACE_INCH' then
     Result:=twipstoinchess(freport.freespace)
    else
     if varname='CURRENTGROUP' then
     begin
      if freport.CurrentSubreportIndex>=freport.Subreports.Count then
       subrep:=freport.Subreports.Items[freport.CurrentSubreportIndex-1].SubReport
      else
        subrep:=freport.Subreports.Items[freport.CurrentSubreportIndex].SubReport;
      if subrep.LastRecord then
       Result:=subrep.GroupCount
      else
       Result:=subrep.CurrentGroupIndex;
     end
     else
     if varname='FIRSTSECTION' then
     begin
      Result:=not freport.printedsomething;
     end
     else
     if varname='PAGEWIDTH' then
     begin
      Result:=freport.FInternalPageWidth;
     end
     else
     if varname='PAGEHEIGHT' then
     begin
      Result:=freport.FInternalPageHeight;
     end
     else
     if varname='LANGUAGE' then
     begin
      Result:=freport.FLanguage;
     end;
end;

// Constructors and destructors
constructor TRpBaseReport.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);

 FLinesPerInch:=600;
 FPaperSource:=0;
 FDuplex:=0;
 FPreviewMargins:=false;
 FGroupHeaders:=TStringList.Create;
 FPreviewAbout:=true;
 FStreamFormat:=rpStreamtext;
 gheaders:=TList.Create;
 gfooters:=TList.Create;
 FailIfLoadExternalError:=True;
 FMilisProgres:=MILIS_PROGRESS_DEFAULT;
 FLanguage:=-1;
 FCopies:=1;
 FPageOrientation:=rpOrientationDefault;
 // Means default pagesize
 FPagesize:=rpPageSizeDefault;
 FLeftMargin:=DEFAULT_LEFTMARGIN;
 FRightMargin:=DEFAULT_RIGHTMARGIN;
 FBottomMargin:=DEFAULT_BOTTOMMARGIN;
 FTopMargin:=DEFAULT_TOPMARGIN;
  // Means white
 FPageBackColor:=$FFFFFF;

 FPageWidth:=DEFAULT_PAGEWIDTH;
 FPageheight:=DEFAULT_PAGEHEIGHT;
 FCustomPageWidth:=DEFAULT_PAGEWIDTH;
 FCustomPageheight:=DEFAULT_PAGEHEIGHT;
 FPreviewStyle:=spWide;
 // Def values of grid
 FGridVisible:=True;
 FGridEnabled:=True;
 FGridColor:=CONS_DEFAULT_GRIDCOLOR;
 FGridLines:=False;
 FGridWidth:=CONS_DEFAULT_GRIDWIDTH;
 FGridHeight:=CONS_DEFAULT_GRIDWIDTH;
 FPendingSections:=TStringList.Create;
 // Subreports
 FSubReports:=TRpSubReportList.Create(Self);
 // Data Info
 FDataInfo:=TRpDataInfoList.Create(Self);
 FDatabaseInfo:=TRpDatabaseInfoList.Create(Self);
 FParams:=TRpParamList.Create(Self);
 // Identifiers
 FIdentifiers:=TStringList.Create;
 FIdentifiers.Sorted:=true;
 FIdentifiers.Duplicates:=dupError;
 // Pagenum
 FIdenPagenum:=TIdenReportVar.Create(nil);
 Fidenpagenum.FReport:=self;
 Fidenpagenum.model:='M.PAGE';
 Fidenpagenum.AIHelp:='Global page number';
 FidenPagenum.varname:='PAGE';
 FIdenLanguage:=TIdenReportVar.Create(nil);
 FIdenLanguage.FReport:=self;
 FIdenLanguage.varname:='LANGUAGE';
 FIdenPagenumgroup:=TIdenReportVar.Create(nil);
 Fidenpagenumgroup.FReport:=self;
 Fidenpagenumgroup.model:='M.PAGENUM';
 Fidenpagenumgroup.AIHelp:='Page number inside the current group (not page count)';
 FidenPagenumgroup.varname:='PAGENUM';
 FIdenfreespace:=TIdenReportVar.Create(nil);
 Fidenfreespace.varname:='FREE_SPACE_TWIPS';
 Fidenfreespace.FReport:=self;
 FIdenpagewidth:=TIdenReportVar.Create(nil);
 Fidenpagewidth.varname:='PAGEWIDTH';
 Fidenpagewidth.FReport:=self;
 FIdenpageheight:=TIdenReportVar.Create(nil);
 Fidenpageheight.varname:='PAGEHEIGHT';
 Fidenpageheight.FReport:=self;
 FIdenfreespacecms:=TIdenReportVar.Create(nil);
 Fidenfreespacecms.varname:='FREE_SPACE_CMS';
 Fidenfreespacecms.FReport:=self;
 FIdenfreespaceinch:=TIdenReportVar.Create(nil);
 Fidenfreespaceinch.varname:='FREE_SPACE_INCH';
 Fidenfreespaceinch.FReport:=self;
 FIdencurrentgroup:=TIdenReportVar.Create(nil);
 Fidencurrentgroup.varname:='CURRENTGROUP';
 Fidencurrentgroup.FReport:=self;
 FIdenfirstsection:=TIdenReportVar.Create(nil);
 Fidenfirstsection.varname:='FIRSTSECTION';
 FidenFirstSection.FReport:=self;
 FIdeneof:=TIdenEOF.Create(nil);
 Fideneof.FReport:=self;
 // Metafile
 FMetafile:=TRpMetafileReport.Create(nil);
 metafile.OnRequestPage:=RequestPage;
 FOnWorkProgress:=metafile.WorkProgress;
 OnWorkAsyncError:=metafile.WorkAsyncError;
 metafile.OnStopWork:=StopWork;
 metafile.OnProgressText:=ProgressText;

 FDataAlias:=TRpAlias.Create(nil);
 FTotalPagesList:=TList.Create;
 // Other
 FPrinterFonts:=rppfontsdefault;
 FReportAction:=[];
 // Default font
 FLFontName:='Helvetica';
 FWFontName:='Arial';
 FontSize:=10;
 FontRotation:=0;
 FontStyle:=0;
 FontColor:=0;
 FBackColor:=$FFFFFF;
 FTransparent:=true;
 FCutText:=false;
 FBidiModes:=TStringList.Create;
 FUndoCue:=nil;
 FBlockChangesCount:=0;
 FBlockChangesSource:=nil;
 FOnBlockChanges:=nil;
 //
 InitEvaluator;
end;

function TRpBaseReport.GetBlockChanges:Boolean;
begin
 Result:=FBlockChangesCount>0;
 if (not Result) and Assigned(FBlockChangesSource) and (FBlockChangesSource<>Self) then
  Result:=FBlockChangesSource.BlockChanges;
end;

procedure TRpBaseReport.SetBlockChanges(Value:Boolean);
begin
 if Value then
  BeginBlockChanges
 else
  FBlockChangesCount:=0;
end;

procedure TRpBaseReport.BeginBlockChanges;
begin
 Inc(FBlockChangesCount);
end;

procedure TRpBaseReport.EndBlockChanges;
begin
 if FBlockChangesCount>0 then
  Dec(FBlockChangesCount);
end;

function TRpBaseReport.CanModify(const AReason:string):Boolean;
begin
 Result:=True;
 if FBlockChangesCount>0 then
 begin
  if Assigned(FOnBlockChanges) then
   Result:=FOnBlockChanges(Self,AReason)
  else
   Result:=False;
  Exit;
 end;
 if Assigned(FBlockChangesSource) and (FBlockChangesSource<>Self) then
  Result:=FBlockChangesSource.CanModify(AReason);
end;

procedure TRpBaseReport.AssertCanModify(const AReason:string);
var
 LMessage:string;
begin
 if CanModify(AReason) then
  Exit;
 LMessage:='Report changes are blocked';
 if AReason<>'' then
  LMessage:=LMessage+': '+AReason;
 raise ERpReportChangesBlocked.Create(LMessage);
end;

procedure  TRpBaseReport.FillGlobalHeaders;
var
 subrep:TRpSubReport;
 i,j:integer;
 k:integer;
begin
 gheaders.clear;
 gfooters.clear;
 for i:=0 to Subreports.Count-1 do
 begin
  subrep:=SubReports.Items[i].SubReport;
  j:=subrep.FirstPageHeader;
  for k:=0 to subrep.PageHeaderCount-1 do
  begin
   if subrep.Sections[j+k].Section.Global then
    gheaders.Add(subrep.Sections[j+k].Section);
  end;
  j:=subrep.FirstPageFooter;
  for k:=0 to subrep.PageFooterCount-1 do
  begin
   if subrep.Sections[j+k].Section.Global then
    gfooters.Add(subrep.Sections[j+k].Section);
  end;
 end;
end;


procedure TRpBaseReport.SetGridWidth(Value:TRpTwips);
begin
 AssertCanModify('GridWidth');
 if Value<CONS_MIN_GRID_WIDTH then
  Value:=CONS_MIN_GRID_WIDTH;
 FGridWidth:=Value;
end;

procedure TRpBaseReport.SetGridHeight(Value:TRpTwips);
begin
 AssertCanModify('GridHeight');
 if Value<CONS_MIN_GRID_WIDTH then
  Value:=CONS_MIN_GRID_WIDTH;
 FGridHeight:=Value;
end;


procedure TRpBaseReport.AddTotalPagesItem(apageindex,aobjectindex:integer;
 adisplayformat:widestring);
var
 aobject:TTotalPagesObject;
begin
 aobject:=TTotalPagesObject.Create;
 FTotalPagesList.Add(aobject);
 aobject.PageIndex:=apageindex;
 aobject.ObjectIndex:=aobjectindex;
 aobject.DisplayFormat:=adisplayformat;
end;


procedure TRpBaseReport.ClearTotalPagesList;
var
 i:integer;
begin
 for i:=0 to FTotalPagesList.Count-1 do
 begin
  TObject(FTotalPagesList.Items[i]).Free;
 end;
 FTotalPagesList.Clear;
end;


destructor TRpBaseReport.Destroy;
var
 i:integer;
begin
 AbortAsyncThread;
 FGroupHeaders.free;
 gheaders.free;
 gfooters.free;
 FPendingSections.Free;
 FSubReports.free;
 FDataInfo.free;
 FDatabaseInfo.free;
 FParams.free;
 FIdentifiers.free;
 FMetafile.Free;
 FDataAlias.Free;
 FIdenPagenum.free;
 FIdenPagenumgroup.free;
 Fidenfreespace.free;
 FIdenPagewidth.free;
 FIdenPageHeight.free;
 FIdenCurrentGroup.free;
 FIdenFirstSection.free;
 Fidenfreespacecms.free;
 FBidiModes.free;
 Fidenfreespaceinch.free;
 FIdenLanguage.free;
 FIdenEof.free;
 ClearTotalPagesList;
 FTotalPagesList.free;
 if Assigned(FUndoCue) then
 begin
  FUndoCue.Free;
  FUndoCue:=nil;
 end;
 if Assigned(FEvaluator) then
 begin
  FEvaluator.free;
  FEvaluator:=nil;
 end;
 // The report owns its embedded files (and their streams)
 for i:=0 to Length(EmbeddedFiles)-1 do
  EmbeddedFiles[i].Free;
 SetLength(EmbeddedFiles,0);
 inherited destroy;
end;


// Streaming procedures

// GetChildren helps streaming the subreports
procedure TRpBaseReport.GetChildren(Proc: TGetChildProc; Root: TComponent);
var
  I: Integer;
  OwnedComponent: TComponent;
//  rpsubreport:TRpSubReport;
begin
 inherited GetChildren(Proc, Root);
 if Root = Self then
  for I := 0 to ComponentCount - 1 do
  begin
   OwnedComponent := Components[I];
   if not OwnedComponent.HasParent then
    Proc(OwnedComponent);
//   if OwnedComponent is TRpSubReport then
//   begin
//    if subreport.
//      Proc(OwnedComponent);
//   end;
  end;
end;


procedure TRpBaseReport.SaveToStream(Stream:TStream);
var
{$IFDEF USEZLIB}
 zstream:TCompressionStream;
{$ENDIF}
 theformat:TRpStreamFormat;
 memstream:TMemoryStream;
 forcexml:boolean;
 i:integer;
begin
 // restore parameters initial values
 Params.RestoreInitialValues;
 theformat:=FStreamFormat;
 forcexml:=false;
 for i:=0 to DatabaseInfo.Count-1 do
 begin
  if DatabaseInfo.Items[i].Driver in [rpdatadriver,rpdotnet2driver] then
  begin
   forcexml:=true;
   break;
  end;
 end;
 if (forcexml) then
  if ((theformat<>rpStreamXML) AND (theformat<>rpStreamXMLZLib)) then
   theformat:=rpStreamXML;

 if (Subreports.Count<1) then
 begin
  AddSubReport;
 end;
{$IFNDEF USEZLIB}
 if theformat=rpStreamZLib then
  theformat:=rpStreambinary;
{$ENDIF}
{$IFDEF USEZLIB}
 if theformat=rpStreamZLib then
 begin
  zstream:=TCompressionStream.Create(clDefault,Stream);
  try
    {$IFDEF FPC}RpWriteComponent(zstream,Self){$ELSE}zstream.WriteComponent(Self){$ENDIF};
  finally
   zstream.free;
  end;
 end
 else
 if theformat=rpStreamXMLZLib then
 begin
  zstream:=TCompressionStream.Create(clDefault,Stream);
  try
    memstream:=TMemorystream.Create;
    try
     WriteReportXML(Self,memstream);
     memstream.Seek(0,soFromBeginning);
     CopyStreamContent(memstream, zstream);
     // zstream.CopyFrom(memstream,memstream.size);
    finally
     memstream.free;
    end;
  finally
   zstream.free;
  end;
 end
 else
{$ENDIF}
 if theformat=rpStreamBinary then
 begin
  {$IFDEF FPC}RpWriteComponent(Stream,Self){$ELSE}Stream.WriteComponent(Self){$ENDIF};
 end
 else
 if theformat=rpStreamXML then
 begin
  WriteReportXML(Self,Stream);
 end
 else
 begin
  memstream:=TMemoryStream.Create;
  try
   {$IFDEF FPC}RpWriteComponent(memstream,Self){$ELSE}memstream.WriteComponent(Self){$ENDIF};
   memstream.Seek(0,soFromBeginning);
{$IFDEF FPC}
   // Null, Single, Currency, Date and non ASCII strings (see rpstreamfpc)
   RpObjectBinaryToText(memstream,Stream);
{$ELSE}
   ObjectBinaryToText(memstream,Stream);
{$ENDIF}
  finally
   memstream.free;
  end;
 end;
end;

procedure TRpBaseReport.FreeSubreports;
var
 i:integer;
begin
 // If it's destroying left do the work
 if (csDestroying in ComponentState) then
  exit;
 // Frees all the reports
 for i:=0 to FSubreports.Count-1 do
 begin
  FSubReports.Items[i].FSubReport.Free;
 end;
 FSubReports.Clear;
end;


function TRpBaseReport.AddSubReport:TRpSubReport;
var
 it:TRpSubReportListItem;
begin
 AssertCanModify('AddSubReport');
 it:=SubReports.Add;
 it.FSubReport:=TRpSubreport.Create(Self);
 Generatenewname(it.FSubReport);
 it.FSubReport.CreateNew;
 Result:=it.FSubReport;
end;

procedure TRpBaseReport.CreateNew;
begin
 AssertCanModify('CreateNew');
 // Creates a new default report
 FreeSubreports;
 AddSubReport;
 // A new report is saved as XML, the format every engine reads (the .NET
 // and TypeScript ones read only XML); a report that is loaded keeps the
 // format it was saved in, and the format can be changed in the page setup
 FStreamFormat:=rpStreamXML;
end;

procedure TRpBaseReport.SaveToFile(Filename:string);
var
 fstream:TFileStream;
begin
 fstream:=TFileStream.Create(Filename,fmCreate);
 try
  SaveToStream(fstream);
 finally
  fstream.free;
 end;
 FReportFolder:=ExtractFilePath(ExpandFileName(Filename));
end;


procedure TRpBaseReport.LoadFromFile(FileName:string);
var
 stream:TFileStream;
begin
 stream:=TFileStream.Create(Filename,fmOpenRead or fmShareDenyWrite);
 try
  LoadFromStream(stream);
 finally
  stream.free;
 end;
 FReportFolder:=ExtractFilePath(ExpandFileName(FileName));
end;

procedure TRpBaseReport.Clear();
begin
 AssertCanModify('Clear');
 DeActivateDatasets;
 FreeSubreports;
 DataInfo.Clear;
 DatabaseInfo.Clear;
 Params.Clear;
 while (ComponentCount>0) do
 begin
  RemoveComponent(Components[0]);
 end;
end;

{$IFDEF FPC}
// The name TReader.ReadRootComponent gives a root saved without a name: "_"
// and a number
function IsReaderUniqueName(const AName:string):Boolean;
var
 i:integer;
begin
 Result:=(Length(AName)>1) and (AName[1]='_');
 if Result then
  for i:=2 to Length(AName) do
   if not (AName[i] in ['0'..'9']) then
   begin
    Result:=false;
    exit;
   end;
end;
{$ENDIF}

procedure TRpBaseReport.LoadFromStream(Stream:TStream);
var
 reader:TReader;
 memstream,amemstream:TMemoryStream;
 readed:integer;
 buf:array of Byte;
{$IFDEF USEZLIB}
 zlibs:TDeCompressionStream;
{$ENDIF}
 theformat:TRpStreamFormat;
 firstchar:char;
 first:boolean;
begin
 AssertCanModify('LoadFromStream');
 // FreeSubrepots
 FreeSubreports;
 MemStream:=TMemoryStream.Create;
 try
  firstchar:=chr(0);
  first:=false;
  // Copy to memory stream
  SetLength(buf,120000);
  repeat
 {$IFDEF DOTNETD}
   readed:=Stream.Read(buf,120000);
   memstream.Write(buf,readed);
 {$ENDIF}
 {$IFNDEF DOTNETD}
   readed:=Stream.Read(buf[0],120000);
   memstream.Write(buf[0],readed);
 {$ENDIF}
   if ((readed>0) and (not first)) then
   begin
    first:=true;
    firstchar:=char(buf[0]);
   end;
  until readed<120000;
  memstream.Seek(0,soFrombeginning);
  // Looks stream type
  if (memstream.size<1) then
   Raise Exception.Create(SRpStreamFormat);
  if firstchar='x' then
   theformat:=rpStreamzlib
  else
   if firstchar='o' then
    theformat:=rpStreamText
   else
    if firstchar='<' then
     theformat:=rpStreamXML
    else
     theformat:=rpStreambinary;
{$IFNDEF USEZLIB}
  if theformat=rpStreamzlib then
   Raise Exception.Create(SRpZLibNotSupported);
{$ENDIF}
{$IFDEF USEZLIB}
  if theformat=rpStreamzlib then
  begin
   amemstream:=TMemoryStream.Create;
   try
    zlibs:=TDeCompressionStream.Create(MemStream);
    try
     // Decompress
     repeat
      readed:=zlibs.Read(buf[0],120000);
      amemstream.Write(buf[0],readed);
     until readed<120000;
     amemstream.Seek(0,soFromBeginning);
     // Check if is xml
     if PAnsiChar(amemstream.memory)^='<' then
     begin
      ReadReportXML(self,amemstream);
     end
     else
     begin
      reader:={$IFDEF FPC}TRpReader{$ELSE}TReader{$ENDIF}.Create(amemstream,1000);
      try
       reader.OnError:=FInternalOnReadError;
       reader.ReadRootComponent(Self);
      finally
       reader.free;
      end;
     end;
    finally
     zlibs.Free;
    end;
   finally
    amemstream.free;
   end;
  end
  else
{$ENDIF}
  if theformat=rpStreambinary then
  begin
   reader:={$IFDEF FPC}TRpReader{$ELSE}TReader{$ENDIF}.Create(memstream,1000);
   try
    reader.OnError:=FInternalOnReadError;
    reader.ReadRootComponent(Self);
   finally
    reader.free;
   end;
  end
  else
  if theformat=rpStreamXML then
  begin
   ReadReportXML(self,memstream);
  end
  else
  begin
   amemstream:=TMemoryStream.Create;
   try
{$IFDEF FPC}
    RpObjectTextToBinary(memstream,amemstream);
{$ELSE}
    ObjectTextToBinary(memstream,amemstream);
{$ENDIF}
    amemstream.Seek(0,soFromBeginning);
    reader:={$IFDEF FPC}TRpReader{$ELSE}TReader{$ENDIF}.Create(amemstream,1000);
    try
     reader.OnError:=FInternalOnReadError;
     reader.ReadRootComponent(Self);
    finally
     reader.free;
    end;
   finally
    amemstream.free;
   end;
  end;
 finally
  MemStream.free;
 end;
{$IFDEF FPC}
 // A report is saved without a name. The FPC TReader gives the root a
 // unique name ("_1") when a component without a name is global, as the LCL
 // designer form (created with CreateNew): the report would be saved with
 // that name and two copies with the same owner would clash. A report saved
 // with such a name is repaired.
 if IsReaderUniqueName(Name) then
  Name:='';
{$ENDIF}
 EnsureReportItemNames(Self);
end;

procedure TRpBaseReport.FInternalOnReadError(Reader: TReader; const Message: string;
    var Handled: Boolean);
begin
 Handled:=false;
// if Pos('AllText',Message)>0 then
//  Handled:=True;
 if Assigned(FOnReadError) then
  reader.OnError:=FOnReadError
end;

procedure TRpBaseReport.SetSubReports(Value:TRpSubReportList);
begin
 AssertCanModify('SubReports');
 FSubReports.Assign(Value);
end;

procedure TRpBaseReport.SetDataInfo(Value:TRpDataInfoList);
begin
 AssertCanModify('DataInfo');
 FDataInfo.Assign(Value);
end;

procedure TRpBaseReport.SetDatabaseInfo(Value:TRpDatabaseInfoList);
begin
 AssertCanModify('DatabaseInfo');
 FDatabaseInfo.Assign(Value);
end;

// Report collections

constructor TRpSubReportList.Create(rp:TRpBaseReport);
begin
 inherited Create(TRpSubReportListItem);
 FReport:=rp;
end;

procedure TRpSubReportListItem.SetSubReport(Value:TRpSubReport);
begin
 FSubReport:=Value;
 Changed(False);
end;

procedure TRpSubReportListItem.Assign(Source:TPersistent);
begin
 if Source is TRpSubReportListItem then
 begin
  FSubReport:=TRpSubReportListItem(Source).FSubReport;
 end
 else
  inherited Assign(Source);
end;


function TRpSubReportList.Add:TRpSubReportListItem;
begin
 Result:=TRpSubReportListItem(inherited Add);
end;

function TRpSubReportList.IndexOf(Value:TRpSubReport):integer;
var
 i:integer;
begin
 Result:=-1;
 i:=0;
 While i<count do
 begin
  if items[i].FSubReport=vALUE then
  begin
   Result:=i;
   break;
  end;
  inc(i);
 end;
end;

function TRpSubReportList.GetItem(Index:Integer):TRpSubReportListItem;
begin
 Result:=TRpSubReportListItem(inherited GetItem(index));
end;

procedure TRpSubReportList.SetItem(index:integer;Value:TRpSubReportListItem);
begin
 inherited SetItem(Index,Value);
end;

procedure TRpBaseReport.DeleteSubReport(subr:TRpSubReport);
var
 i:integer;
begin
 AssertCanModify('DeleteSubReport');
 if FSubReports.Count<2 then
  Raise Exception.Create(SRpAtLeastOneSubreport);
 i:=0;
 while (FSubReports.Items[i].FSubReport<>subr) do
 begin
  inc(i);
  if (i>FSubReports.count-1) then
   Raise Exception.Create(SRpSubReportNotFound);
 end;
 FSubReports.Items[i].FSubReport.FreeSections;
 FSubReports.Items[i].FSubReport.Free;
// FSubReports.Delete(i);
 FSubReports.Items[i].Free;
end;

procedure TRpBaseReport.SetParams(Value:TRpParamList);
begin
 AssertCanModify('Params');
 FParams.Assign(Value);
end;

procedure TRpBaseReport.ActivateDatasets;
var
 i,index:integer;
 alias:string;
 dbinfo:TRpDatabaseInfoItem;
 dbalias:string;
begin
 if FDataInfo.Count<1 then
  exit;
 try
  for i:=0 to FDataInfo.Count-1 do
  begin
   FDataInfo.Items[i].Cached:=false;
   FDataInfo.Items[i].SQLOverride:='';
  end;
  // The main datasets must be cached
  for i:=0 to SubReports.Count-1 do
  begin
   alias:=SubReports.items[i].Subreport.Alias;
   if Length(alias)>0 then
   begin
    index:=DataInfo.IndexOf(alias);
    if index<0 then
      Raise Exception.Create(SRpSubreportAliasNotFound+':'+alias);
    dbalias:=UpperCase(FDataInfo.Items[index].DatabaseAlias);
    index:=DatabaseInfo.IndexOf(dbalias);
    if index<0 then
     Raise Exception.Create(SRpSubreportAliasNotFound+':'+alias);
    dbinfo:=DatabaseInfo.Items[index];
    index:=DataInfo.IndexOf(alias);
    if (Not (dbinfo.Driver in [rpfiredac,rpdataibx,rpdatamybase,rpdatazeos])) then
    begin
     FDataInfo.Items[index].Cached:=true;
    end;
   end;
  end;

  for i:=0 to FDataInfo.Count-1 do
  begin
   // Watch if external dataset
   if Assigned(FAliasList) then
   begin
    index:=FAliasList.List.indexof(FDataInfo.Items[i].Alias);
    if index>=0 then
    begin
     if Assigned(FAliasList.List.Items[index].dataset) then
     begin
      FDataInfo.Items[i].Cached:=false;
      FDataInfo.Items[i].Dataset:=FAliasList.List.Items[index].dataset;
     end;
    end;
   end;
   CheckProgress(false);
  end;
  for i:=0 to FDataInfo.Count-1 do
  begin
   if FDataInfo.Items[i].OpenOnStart then
   begin
    ProgressOpening(FDataInfo.Items[i]);
    UpdateParamsBeforeOpen(i,true);
    FDataInfo.Items[i].Connect(DatabaseInfo,Params);
    CheckProgress(false);
   end;
  end;
 except
  for i:=0 to FDataInfo.Count-1 do
  begin
   FDataInfo.Items[i].Disconnect;
  end;
  Raise;
 end;
end;

  procedure TRpBaseReport.ActivateDatasetsTolerant(AOpenErrors: TStrings);
  var
   i,index:integer;
   alias:string;
   dbinfo:TRpDatabaseInfoItem;
   dbalias:string;
   LErrorKey: string;
  begin
   if AOpenErrors <> nil then
    AOpenErrors.Clear;
   if FDataInfo.Count<1 then
    exit;

   for i:=0 to FDataInfo.Count-1 do
   begin
    FDataInfo.Items[i].Cached:=false;
    FDataInfo.Items[i].SQLOverride:='';
   end;
   // The main datasets must be cached
   for i:=0 to SubReports.Count-1 do
   begin
    alias:=SubReports.items[i].Subreport.Alias;
    if Length(alias)>0 then
    begin
     index:=DataInfo.IndexOf(alias);
     if index<0 then
     begin
      if AOpenErrors <> nil then
        AOpenErrors.Values[alias] := SRpSubreportAliasNotFound+':'+alias;
      Continue;
     end;
     dbalias:=UpperCase(FDataInfo.Items[index].DatabaseAlias);
     index:=DatabaseInfo.IndexOf(dbalias);
     if index<0 then
     begin
      if AOpenErrors <> nil then
        AOpenErrors.Values[alias] := SRpSubreportAliasNotFound+':'+alias;
      Continue;
     end;
     dbinfo:=DatabaseInfo.Items[index];
     index:=DataInfo.IndexOf(alias);
     if (Not (dbinfo.Driver in [rpfiredac,rpdataibx,rpdatamybase,rpdatazeos])) then
     begin
      FDataInfo.Items[index].Cached:=true;
     end;
    end;
   end;

   for i:=0 to FDataInfo.Count-1 do
   begin
    // Watch if external dataset
    if Assigned(FAliasList) then
    begin
     index:=FAliasList.List.indexof(FDataInfo.Items[i].Alias);
     if index>=0 then
     begin
      if Assigned(FAliasList.List.Items[index].dataset) then
      begin
       FDataInfo.Items[i].Cached:=false;
       FDataInfo.Items[i].Dataset:=FAliasList.List.Items[index].dataset;
      end;
     end;
    end;
    CheckProgress(false);
   end;

   for i:=0 to FDataInfo.Count-1 do
   begin
    if not FDataInfo.Items[i].OpenOnStart then
      Continue;
    try
     UpdateParamsBeforeOpen(i,true);
     FDataInfo.Items[i].Connect(DatabaseInfo,Params);
    except
     on E: Exception do
     begin
      if AOpenErrors <> nil then
      begin
       LErrorKey := Trim(FDataInfo.Items[i].Alias);
       if LErrorKey = '' then
         LErrorKey := Trim(FDataInfo.Items[i].Name);
       if LErrorKey = '' then
         LErrorKey := IntToStr(i + 1);
       AOpenErrors.Values[LErrorKey] := E.Message;
      end;
     end;
    end;
   end;
  end;

  procedure TRpBaseReport.PrepareLiveContext(AOpenErrors: TStrings);
  var
   i,index:integer;
   item:TRpAliaslistItem;
   paramname:string;
   param1: TRpParam;
  begin
   DeActivateDatasets;

   InitEvaluator;
   AddReportItemsToEvaluator(FEvaluator);

   // Evaluate parameter expressions needed before datasource open.
   for i:=0 to Params.Count-1 do
   begin
    param1:=params.Items[i];
    if param1.ParamType=rpParamExpreB then
    begin
     paramname:=param1.Name;
     try
      if Not VarIsNull(param1.Value) then
      begin
       FEvaluator.EvaluateText(paramname+':=('+String(param1.Value)+')');
       param1.LastValue:=FEvaluator.EvaluateText(paramname);
      end;
     except
      on E:Exception do
      begin
  {$IFDEF DOTNETD}
       Raise Exception.Create(E.Message+SRpParameter+'-'+paramname);
  {$ENDIF}
  {$IFNDEF DOTNETD}
       E.Message:=E.Message+SRpParameter+'-'+paramname;
       Raise;
  {$ENDIF}
      end;
     end;
    end
    else
    begin
     param1.LastValue:=param1.ListValue;
    end;
   end;

  for i:=0 to DataInfo.Count-1 do
  begin
   DataInfo.Items[i].OnConnect:=nil;
   DataInfo.Items[i].OnDisConnect:=nil;
  end;

  FDataAlias.List.Clear;
   for i:=0 to DataInfo.Count-1 do
   begin
    item:=FDataAlias.List.Add;
    item.Alias:=DataInfo.Items[i].Alias;
    DataInfo.Items[i].OnConnect:=item.CacheFields;
    DataInfo.Items[i].OnDisConnect:=item.UnCacheFields;
   end;

   ActivateDatasetsTolerant(AOpenErrors);

   for i:=0 to DataInfo.Count-1 do
   begin
    index:=FDataAlias.List.indexof(DataInfo.Items[i].Alias);
    if index<0 then
      Continue;
    item:=FDataAlias.List.Items[index];
  {$IFDEF USERPDATASET}
    if Datainfo.Items[i].Cached then
     item.Dataset:=DataInfo.Items[i].CachedDataset
    else
  {$ENDIF}
     item.Dataset:=DataInfo.Items[i].Dataset;
   end;
   FEvaluator.Rpalias:=FDataAlias;
  end;

procedure TRpBaseReport.DeActivateDatasets;
var
 i:integer;
begin
 // Nothing of the connections can be closed while a query runs
 FDataInfo.EndDataCalls;
 for i:=0 to FDataInfo.Count-1 do
 begin
  try
   FDataInfo.Items[i].DisConnect;
  except
   // Some drivers say again, when it is closed, that the query was cut (Zeos
   // with SQLite): what the report says is that it was stopped
   if not FStopped then
    Raise;
   FDataInfo.Items[i].DropQuery;
  end;

   {$IFDEF USERPDATASET}
  //if Assigned(FDataInfo.Items[i].CachedDataset) then
  // FDataInfo.Items[i].CachedDataset.DoClose;
   {$ENDIF}

 end;
 for i:=0 to FDatabaseInfo.Count-1 do
 begin
  try
   FDatabaseInfo.Items[i].DisConnect;
  except
   if not FStopped then
    Raise;
  end;
 end;
end;


procedure TRpBaseReport.UpdateCachedSources(alias:string);
var
 i:integer;
begin
 for i:=0 to datainfo.Count-1 do
 begin
  if datainfo.Items[i].DataSource=alias then
  begin
   if datainfo.Items[i].Cached then
   begin
{$IFDEF USERPDATASET}
//    datainfo.Items[i].CachedDataset.DoClose;
    datainfo.Items[i].CachedDataset.DoOpen;
{$ENDIF}
   end
   else
    if Not datainfo.Items[i].Dataset.Active then
     datainfo.Items[i].Connect(databaseinfo,params);
   UpdateCachedSources(datainfo.items[i].alias);
  end;
 end;
end;



// Somebody shows the progress, and may stop the report
function TRpBaseReport.Listening:Boolean;
begin
 Result:=Assigned(FOnProgress) or Assigned(metafile.OnWorkProgress);
end;

// This is the thread of an asynchronous report, that can not call the events:
// the one that waits for its pages does it
function TRpBaseReport.InAsyncThread:Boolean;
begin
 Result:=false;
 if Assigned(FThreadExec) then
{$IFDEF MSWINDOWS}
  Result:=GetCurrentThreadId=FThreadExec.ThreadID;
{$ELSE}
{$IFDEF FPC}
  Result:=GetCurrentThreadId=FThreadExec.ThreadID;
{$ELSE}
  Result:=TThread.CurrentThread.ThreadID=FThreadExec.ThreadID;
{$ENDIF}
{$ENDIF}
end;

function TRpBaseReport.GetProgressDataset:string;
begin
 Result:='';
 if Assigned(FProgressItem) then
  Result:=FProgressItem.Alias;
end;

procedure TRpBaseReport.UpdateDataWait;
begin
 if Listening and (not InAsyncThread) then
 begin
  FDataInfo.OnDataWait:=DataWait;
  FDataInfo.OnDataRead:=DataRead;
 end
 else
 begin
  FDataInfo.OnDataWait:=nil;
  FDataInfo.OnDataRead:=nil;
 end;
end;

// A query runs in the helper thread: the progress as in the calculation
procedure TRpBaseReport.DataWait(Sender:TObject;var docancel:boolean);
begin
 try
  CheckProgress(false);
 except
  on E:ERpOperationAborted do
   docancel:=true;
 end;
end;

procedure TRpBaseReport.DataRead(Sender:TObject;const datasetalias:string;count:integer);
var
 oldstage:TRpProgressStage;
 oldrecord,oldcount:integer;
 olditem:TRpDataInfoItem;
begin
 oldstage:=FProgressStage;
 olditem:=FProgressItem;
 oldrecord:=FProgressRecord;
 oldcount:=FProgressRecordCount;
 FProgressStage:=rpProgressReading;
 FProgressItem:=FDataInfo.Items[FDataInfo.IndexOf(datasetalias)];
 FProgressRecord:=count;
 FProgressRecordCount:=-1;
 try
  CheckProgress(false);
 finally
  FProgressStage:=oldstage;
  FProgressItem:=olditem;
  FProgressRecord:=oldrecord;
  FProgressRecordCount:=oldcount;
 end;
end;

procedure TRpBaseReport.ProgressOpening(item:TRpDataInfoItem);
begin
 FProgressStage:=rpProgressOpening;
 FProgressItem:=item;
 FProgressRecord:=-1;
 FProgressRecordCount:=-1;
 FProgressSubReport:=nil;
 // The window says what opens before the wait, not after it
 if Listening and (not InAsyncThread) then
  CallProgress;
end;

procedure TRpBaseReport.ProgressProcessing;
begin
 FProgressStage:=rpProgressProcessing;
 FProgressPage:=PageNum+1;
 FProgressPageCount:=-1;
end;

procedure TRpBaseReport.ProgressRecordReached(subrep:TRpSubReport;newrecord:Boolean);
var
 index:integer;
begin
 if Assigned(subrep.ParentSubReport) then
  exit;
 if FProgressSubReport<>subrep then
 begin
  FProgressSubReport:=subrep;
  FProgressItem:=nil;
  FProgressRecord:=-1;
  FProgressRecordCount:=-1;
  index:=-1;
  if Length(subrep.Alias)>0 then
   index:=FDataInfo.IndexOf(subrep.Alias);
  if index>=0 then
  begin
   FProgressItem:=FDataInfo.Items[index];
   FProgressRecordCount:=FProgressItem.MemoryRecordCount;
   FProgressRecord:=1;
   if Assigned(FProgressItem.Dataset) then
    if FProgressItem.Dataset.Active and FProgressItem.Dataset.Bof and
     FProgressItem.Dataset.Eof then
     FProgressRecord:=0;
  end;
 end;
 if newrecord then
  inc(FProgressRecord);
end;

procedure TRpBaseReport.ProgressDrawing(page,pagecount:integer);
begin
 FProgressStage:=rpProgressRendering;
 FProgressPage:=page;
 FProgressPageCount:=pagecount;
 CheckProgress(false);
end;

procedure TRpBaseReport.ProgressFinishing;
begin
 FProgressStage:=rpProgressFinishing;
 CheckProgress(false);
end;

function TRpBaseReport.ProgressText:widestring;
begin
 Result:=RpProgressText(FProgressStage,ProgressDataset,FProgressRecord,
  FProgressRecordCount,FProgressPage,FProgressPageCount);
end;

procedure TRpBaseReport.ClearProgress;
begin
 FStopped:=false;
 FProgressStage:=rpProgressOpening;
 FProgressItem:=nil;
 FProgressSubReport:=nil;
 FProgressRecord:=-1;
 FProgressRecordCount:=-1;
 FProgressPage:=0;
 FProgressPageCount:=-1;
end;

procedure TRpBaseReport.EndStopped;
var
 i:integer;
begin
 // The page that was being calculated is not whole
 if (not printingonepass) and (PageNum>0) and
  (metafile.CurrentPageCount-1=PageNum) then
 begin
  metafile.DeletePage(PageNum);
  for i:=FTotalPagesList.Count-1 downto 0 do
   if TTotalPagesObject(FTotalPagesList.Items[i]).PageIndex>=PageNum then
   begin
    TObject(FTotalPagesList.Items[i]).Free;
    FTotalPagesList.Delete(i);
   end;
 end;
 LastPage:=true;
 metafile.Finish;
 EndPrint;
end;

procedure TRpBaseReport.CallProgress;
var
 docancel:boolean;
begin
 // The windows process their messages in the event: nothing calls it again
 // from there
 if FInProgress then
  exit;
 // Get the time
{$IFDEF MSWINDOWS}
 mmfirst:=TimeGetTime;
{$ENDIF}
{$IFDEF LINUX}
 milifirst:=now;
{$ENDIF}
 docancel:=false;
 FInProgress:=true;
 metafile.InProgress:=true;
 try
  if Assigned(FOnProgress) then
   FOnProgress(Self,docancel);
  if Assigned(metafile.OnWorkProgress) then
   metafile.WorkProgress(Self,recordcount,metafile.CurrentPageCount,docancel);
 finally
  metafile.InProgress:=false;
  FInProgress:=false;
 end;
 if docancel then
 begin
  FStopped:=true;
  Raise ERpOperationAborted.Create;
 end;
end;

procedure TRpBaseReport.CheckProgress(finished:Boolean);
begin
  if InAsyncThread then
  begin
   if AbortingThread then
   begin
    FStopped:=true;
    Raise ERpOperationAborted.Create;
   end;
   exit;
  end;
  if Listening then
  begin
{$IFDEF MSWINDOWS}
   mmlast:=TimeGetTime;
   difmilis:=(mmlast-mmfirst);
{$ENDIF}
{$IFDEF LINUX}
   mililast:=now;
   difmilis:=MillisecondsBetween(mililast,milifirst);
{$ENDIF}
   if ((difmilis>FMilisProgres) or finished) then
    CallProgress;
  end;
end;



procedure TRpBaseReport.CheckIfDataAvailable;
var
 dataavail:boolean;
 dinfo:TRpDatainfoItem;
 i,index:integer;
begin
 if Not FPrintOnlyIfDataAvailable then
  exit;
 dataavail:=false;
 for i:=0 to SubReports.Count-1 do
 begin
  if Length(SubReports.Items[i].SubReport.Alias)>0 then
  begin
   index:=datainfo.IndexOf(SubReports.Items[i].SubReport.Alias);
   if index>=0 then
   begin
    dinfo:=datainfo.Items[index];
    if dinfo.Dataset.Active then
    begin
     if Not dinfo.Dataset.Eof then
     begin
      dataavail:=true;
      break;
     end;
    end;
   end;
  end;
 end;
 if not dataavail then
  Raise Exception.Create(SRpNoDataAvailableToPrint);
end;


constructor TIdenEOF.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);
 FParamcount:=1;
 IdenName:='Eof';
// Help:=SRpInt;
 model:='function '+'Eof'+'(alias:string):Boolean';
// aParams:=SRpEof;
end;

function TIdenEof.GeTRpValue:TRpValue;
var
 aliasname:string;
 index:integer;
 dataset:TDataset;
begin
  if (not VarIsString(Params[0])) then
   Raise TRpNamedException.Create(SRpEvalType,
         IdenName);
 Result:=true;
 aliasname:=String(Params[0]);
 index:=FReport.DataInfo.IndexOf(aliasname);
 if index<0 then
  exit;
{$IFDEF USERPDATASET}
 if FReport.DataInfo.Items[index].Cached then
  dataset:=FReport.DataInfo.Items[index].CachedDataset
 else
{$ENDIF}
  dataset:=FReport.DataInfo.Items[index].Dataset;
 if Not dataset.Active then
  exit;
 Result:=dataset.Eof;
end;

procedure TRpBaseReport.Compose(PrevReport:TRpBaseReport;execute:Boolean;ADriver:TRpPrintDriver);
var
 i:integer;
 aobject:TTotalPagesObject;
begin
 if PrevReport.Metafile.CurrentPageCount<1 then
  exit;
 ClearTotalPagesList;
 metafile.Assign(PrevReport.Metafile);
 for i:=0 to PrevReport.FTotalPagesList.Count-1 do
 begin
  aobject:=TTotalPagesObject(PrevReport.FTotalPagesList.Items[i]);
  AddTotalPagesItem(aobject.PageIndex,aobject.ObjectIndex,aobject.DisplayFormat);
 end;
 freespace:=PrevReport.freespace;
 pageposy:=PrevReport.pageposy;
// pageposx:=FLeftMargin;
 pageposx:=PrevReport.pageposx;
 oldprintedsection:=PrevReport.oldprintedsection;
 oldprintedsectionext:=PrevReport.oldprintedsectionext;
 FCompose:=True;
 TwoPass:=true;
 if execute then
 begin
  PrintAll(ADriver);
 end;
end;



procedure TRpBaseReport.AlignSectionsTo(linesperinch:integer);
var
 subrep:TRpSubreport;
 sec:TRpSection;
 i,j:integer;
begin
 FTopMargin:=Round((TWIPS_PER_INCHESS/(linesperinch/100))*Round(FTopMargin/(TWIPS_PER_INCHESS/(linesperinch/100))));
 for i:=0 to SubReports.Count-1 do
 begin
  subrep:=Subreports.Items[i].Subreport;
  for j:=0 to subrep.Sections.Count-1 do
  begin
   sec:=subrep.Sections.Items[j].Section;
   sec.Height:=Round((TWIPS_PER_INCHESS/(linesperinch/100))*Round(sec.Height/(TWIPS_PER_INCHESS/(linesperinch/100))));
  end;
 end;
end;

function TRpBaseReport.OnPageOp(indexqt:integer;custom:Boolean;
     customwidth,customheight,papersource:integer;
     ForcePaperName:String;duplex:integer):Boolean;
begin
 rpagesizeqt.Indexqt:=indexqt;
 rpagesizeqt.Custom:=custom;
 rPageSizeQt.CustomHeight:=customheight;
 rPageSizeQt.CustomWidth:=customwidth;
 rPageSizeQt.papersource:=papersource;
 SetForcePaperName(rpagesizeqt,forcepapername);
 Result:=true;
 FUpdatePageSize:=true;
end;

function TRpBaseReport.OnOrienationOp(orientation:integer):Boolean;
begin
 if Not orientation in [0..2] then
 begin
  Result:=false
 end
 else
 begin
  oldorientation:=currentorientation;
  currentorientation:=TRpOrientation(orientation);
  Result:=true;
 end;
 FUpdatePageSize:=true;
end;

function TRpBaseReport.OnGraphicOp(Top,Left,Width,Height:integer;
    DrawStyle:integer;BrushStyle:integer;BrushColor:integer;
    PenStyle:integer;PenWidth:integer; PenColor:integer):Boolean;
begin
 Result:=true;
 metafile.Pages[metafile.CurrentPage].NewDrawObject(Top,Left,Width,Height,
  DrawStyle,BrushStyle,BrushColor,PenStyle,PenWidth,PenColor, '');
end;

function TRpBaseReport.OnImageOp(Top,Left,Width,Height:integer;
     DrawStyle,DPIRes:integer;PreviewOnly:Boolean;Image:WideString):Boolean;
var
 astream:TMemoryStream;
begin
 // Search for the image
 Result:=false;
 astream:=Evaluator.GetStreamFromExpression(image);
 if assigned(astream) then
 begin
  try
   Result:=True;
   metafile.Pages[metafile.CurrentPage].NewImageObject(Top,Left,Width,Height,0,
    DrawStyle,DPIRes,astream,previewonly, '');
  finally
   astream.free;
  end;
 end;
end;

function TRpBaseReport.OnBarcodeOp (Top,Left,Width,Height:integer;
     Expression,DisplayFormat:WideString;BarType,Modul:Integer;Ratio,Rotation:Currency;
     CalcChecksum:Boolean;BrushColor:Integer):Boolean;
var
 barcode:TRpBarcode;
 FValue:Variant;
 data:string;
begin
 barcode:=TRpBarcode.Create(Self);
 try
  barcode.Width:=Width;
  barcode.Height:=Height;
  barcode.Typ:=TRpBarcodeType(BarType);
  barcode.Modul:=Modul;
  barcode.Ratio:=Ratio;
  barcode.Rotation:=Round(Rotation*10);
  barcode.Checksum:=CalcChecksum;
  FValue:=Evaluator.EvaluateText(Expression);
  // The WideString keeps the FNC1 mark (U+00BF) as one character on Linux too
  barcode.CurrentTextW:=FormatVariant(displayformat,FValue,rpParamUnknown,true);
  barcode.CurrentText:=AnsiString(barcode.CurrentTextW);
  try
   data:=String(barcode.Calculatebarcode);
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SrpSCalculatingBarcode+' ',barcode,SRpSBarcode);
   end;
  end;
  // Draws Barcode
  barcode.PrintHeight:=Height;
  barcode.BColor:=BrushColor;
  barcode.DoLines(AnsiString(data), Left,Top,metafile);    // draw the barcode
  Result:=true;
 finally
  barcode.Free;
 end;
end;

function TRpBaseReport.OnTextheight(Text,LFontName,WFontName:WideString;
     RectWidth,FontSize,FontStyle,Type1Font:integer;
     PrintStep:integer):integer;
var
 textr:TRpTextObject;
 extent:TPoint;
begin
 textr.Text:=Text;
 textr.LFontName:=LFontName;
 textr.WFontName:=WFontName;
 textr.FontSize:=FontSize;
 textr.FontRotation:=0;
 textr.FontStyle:=FontStyle;
 textr.FontColor:=0;;
 textr.Type1Font:=Type1Font;
 textr.CutText:=false;
 textr.Alignment:=0;
 textr.WordWrap:=true;
 textr.RightToLeft:=false;
 textr.PrintStep:=TRpSelectFontStep(PrintStep);
 textr.IsHtml:=false;
 extent.Y:=0;
 extent.x:=rectwidth;
 FDriver.TextExtent(textr,extent);
 Result:=extent.Y;
end;

function TRpBaseReport.OnTextOp(Top,Left,Width,Height:integer;
    Text,LFontName,WFontName:WideString;
    FontSize,FontRotation,FontStyle,FontColor,Type1Font:integer;
    CutText:boolean;Alignment:integer;WordWrap,RightToLeft:Boolean;
    PrintStep,BackColor:integer;transparent:boolean):Boolean;
var
 textr:TRpTextObject;
begin
 Result:=true;
 textr.Text:=Text;
 textr.LFontName:=LFontName;
 textr.WFontName:=WFontName;
 textr.FontSize:=FontSize;
 textr.FontRotation:=FontRotation;
 textr.FontStyle:=FontStyle;
 textr.FontColor:=FontColor;
 textr.Type1Font:=Type1Font;
 textr.CutText:=CutText;
 textr.Alignment:=Alignment;
 textr.WordWrap:=WordWrap;
 textr.RightToLeft:=RightToLeft;
 textr.PrintStep:=TRpSelectFontStep(PrintStep);
 textr.IsHtml:=false;
 metafile.Pages[metafile.CurrentPage].NewTextObject(Top,Left,Width,Height,
  textr,BackColor,transparent);
end;

// Print all generaties the metafile, it's capable also
// of evaluate the totalpages expression
procedure TRpBaseReport.PrintAll(Driver:TRpPrintDriver);
var
 ncopies:integer;
begin
 ncopies:=copies;
 if ncopies=0 then
  ncopies:=1;
 BeginPrint(Driver);
 try
  Driver.NewDocument(metafile,ncopies,CollateCopies);
  try
   while Not PrintNextPage do;
  except
   on E:ERpOperationAborted do
   begin
    Driver.AbortDocument;
    Raise;
   end;
   else
   begin
    Driver.EndDocument;
    Raise;
   end;
  end;
  Driver.EndDocument;
 finally
  EndPrint;
 end;
end;


procedure TRpBaseReport.UpdateParamsBeforeOpen(index:integer;doeval:boolean);
var
 i:integer;
 paramname:string;
 avalue:Variant;
begin
 for i:=0 to Params.Count-1 do
 begin
  if Params.Items[i].Datasets.IndexOf(datainfo.Items[index].Alias)>=0 then
  if (params.items[i].ParamType in [rpParamExpreB,rpParamList]) then
  begin
   paramname:=params.items[i].Name;
   try
    if Not VarIsNull(params.items[i].Value) then
    begin
     if doeval then
     begin
      avalue := params.items[i].Value;
      // Wroing if contains ' the '' duplicates
      //if (VarIsString(avalue)) then
      //  avalue := QuotedStr(avalue);
      FEvaluator.EvaluateText(paramname+':=('+String(avalue)+')');
      params.items[i].LastValue:=FEvaluator.EvaluateText(paramname);
     end
     else
     begin
      params.items[i].LastValue:=FEvaluator.EvaluateText(String(params.items[i].Value));
     end;
    end;
   except
    on E:Exception do
    begin
{$IFDEF DOTNETD}
     Raise Exception.Create(E.Message+SRpParameter+'-'+paramname);
{$ENDIF}
{$IFNDEF DOTNETD}
     E.Message:=E.Message+SRpParameter+'-'+paramname;
     Raise;
{$ENDIF}
    end;
   end;
  end;
 end;
 for i:=0 to Params.Count-1 do
 begin
  if (params.items[i].ParamType in [rpParamSubstE,rpParamSubstList]) then
  begin
   paramname:=params.items[i].Name;
   try
    if Not VarIsNull(params.items[i].Value) then
    begin
     if doeval then
     begin
      avalue := params.items[i].Value;
      if (VarIsString(avalue)) then
        avalue := QuotedStr(avalue);
      FEvaluator.EvaluateText('M.'+paramname+':=('+String(avalue)+')');
      params.items[i].LastValue:=FEvaluator.EvaluateText('M.'+paramname);
     end
     else
     begin
      params.items[i].LastValue:=FEvaluator.EvaluateText(String(params.items[i].Value));
     end;
    end;
   except
    on E:Exception do
    begin
{$IFDEF DOTNETD}
     Raise Exception.Create(E.Message+SRpParameter+'-'+paramname);
{$ENDIF}
{$IFNDEF DOTNETD}
     E.Message:=E.Message+SRpParameter+'-'+paramname;
     Raise;
{$ENDIF}
    end;
   end;
  end;
 end;
end;

procedure TRpBaseReport.PrepareParamsBeforeOpen;
var
 i:integer;
begin
 for i:=0 to DataInfo.Count-1 do
  UpdateParamsBeforeOpen(i,false);
end;

procedure TRpBaseReport.InitEvaluator;
begin
 if Assigned(FEvaluator) then
 begin
  FEvaluator.free;
  FEvaluator:=nil;
 end;
 FEvaluator:=TRpEvaluator.Create(nil);
 FEvaluator.Language:=Language;
 FEvaluator.OnNewLanguage:=Newlanguage;
 FEvaluator.OnGraphicOp:=OnGraphicOp;
 FEvaluator.OnOrientationOp:=OnOrienationOp;
 FEvaluator.OnpageOp:=OnPageOp;
 FEvaluator.OnImageOp:=OnImageOp;
 FEvaluator.OnBarcodeOp:=OnBarcodeOp;
 FEvaluator.OnTextOp:=OnTextOp;
 FEvaluator.OnParamInfo:=OnParamInfo;
 FEvaluator.OnTextHeight:=OnTextHeight;
 FEvaluator.OnReOpenOp:=ReOpenOp;
 FEvaluator.OnGetSQLValue:=GetSQLValue;
end;

procedure TRpBaseReport.SetBidiModes(Value:TStrings);
begin
 AssertCanModify('BidiModes');
 FBidiModes.Assign(Value);
end;


procedure TRpBaseReport.WriteWFontName(Writer:TWriter);
begin
 WriteWideString(Writer, FWFontName);
end;

procedure TRpBaseReport.WriteLFontName(Writer:TWriter);
begin
 WriteWideString(Writer, FLFontName);
end;

procedure TRpBaseReport.ReadEmbeddedFiles(Reader:TReader);
var i:integer;
 efile: TEmbeddedFile;
 fileCount: integer;
 abufdest:PAnsiChar;
 readed:integer;
 hes:AnsiString;
 fileSize:integer;
 memStream:TMemoryStream;
 ssize:INteger;
 bytes:TBytes;
begin
 memStream:=TMemoryStream.Create;
 try
  hes:=AnsiString(ReadWideString(Reader));
  fileSize:=Length(hes) div 2;
  abufdest:=AllocMem(fileSize+1);
  try
   readed:=HexToBin(PAnsiChar(hes),abufdest,fileSize);
   if readed<>fileSize then
    Raise Exception.Create('Expected: '+IntToStr(fileSize)+' Found: '
    +INtToStr(readed));
   memStream.Write(abufdest^,fileSize);
   memStream.Seek(0,soFromBeginning);
  finally
   FreeMem(abufdest);
  end;
  memStream.Position:=0;
  memStream.Read(fileCOunt,sizeOf(fileCount));
  for i:=0 to fileCount-1 do
  begin
   efile:=TEmbeddedFile.Create;
   memStream.Read(ssize,sizeof(ssize));
   SetLength(bytes,ssize);
{$IFDEF FPC}
   // FPC TStream.Read has no TBytes overload
   memStream.Read(Pointer(bytes)^,ssize);
{$ELSE}
   memStream.Read(bytes,ssize);
{$ENDIF}
   efile.FileName:=TEncoding.UTF8.GetString(bytes);

   memStream.Read(ssize,sizeof(ssize));
   SetLength(bytes,ssize);
{$IFDEF FPC}
   // FPC TStream.Read has no TBytes overload
   memStream.Read(Pointer(bytes)^,ssize);
{$ELSE}
   memStream.Read(bytes,ssize);
{$ENDIF}
   efile.MimeType:=TEncoding.UTF8.GetString(bytes);

   memStream.Read(ssize,sizeof(ssize));
   SetLength(bytes,ssize);
{$IFDEF FPC}
   // FPC TStream.Read has no TBytes overload
   memStream.Read(Pointer(bytes)^,ssize);
{$ELSE}
   memStream.Read(bytes,ssize);
{$ENDIF}
   efile.Description:=TEncoding.UTF8.GetString(bytes);
   memStream.Read(ssize,sizeof(ssize));
   SetLength(bytes,ssize);
{$IFDEF FPC}
   // FPC TStream.Read has no TBytes overload
   memStream.Read(Pointer(bytes)^,ssize);
{$ELSE}
   memStream.Read(bytes,ssize);
{$ENDIF}
   efile.CreationDate:=TEncoding.UTF8.GetString(bytes);
   memStream.Read(ssize,sizeof(ssize));
   SetLength(bytes,ssize);
{$IFDEF FPC}
   // FPC TStream.Read has no TBytes overload
   memStream.Read(Pointer(bytes)^,ssize);
{$ELSE}
   memStream.Read(bytes,ssize);
{$ENDIF}
   efile.ModificationDate:=TEncoding.UTF8.GetString(bytes);

   memStream.Read(ssize,sizeof(ssize));
   efile.AFRelationShip:=TPDFAFRelationShip(ssize);

   memStream.Read(ssize,sizeof(ssize));
   efile.Stream:=TMemoryStream.Create;
   efile.Stream.SetSize(Int64(ssize));
   memStream.Read(efile.Stream.Memory^,ssize);

   SetLength(EmbeddedFiles,Length(EmbeddedFiles)+1);
   EmbeddedFiles[Length(EmbeddedFiles)-1]:=efile;
  end;
 finally
  memStream.Free;
 end;
end;

procedure TRpBaseReport.WriteEmbeddedFiles(Writer:TWriter);
var i:integer;
 efile: TEmbeddedFile;
 abufDest:PAnsiChar;
 abufSource:PAnsiChar;
 bhes: WideString;
 memStream: TMemoryStream;
 fileCount: integer;
 bytes:TBytes;
 asize:integer;
begin
 memStream:=TMemoryStream.Create;
 try
  fileCount:=Length(EmbeddedFiles);
  memStream.Write(fileCount,sizeOf(fileCount));
  for i:=0 to Length(EmbeddedFiles)-1 do
  begin
   efile:=EmbeddedFiles[i];
   bytes:=TEncoding.UTF8.GetBytes(efile.FileName);
   asize:=Length(bytes);
   memStream.Write(asize,sizeOf(asize));
{$IFDEF FPC}
   // FPC TStream.Write has no TBytes overload
   memStream.Write(Pointer(bytes)^,asize);
{$ELSE}
   memStream.Write(bytes,asize);
{$ENDIF}
   bytes:=TEncoding.UTF8.GetBytes(efile.MimeType);
   asize:=Length(bytes);
   memStream.Write(asize,sizeOf(asize));
{$IFDEF FPC}
   // FPC TStream.Write has no TBytes overload
   memStream.Write(Pointer(bytes)^,asize);
{$ELSE}
   memStream.Write(bytes,asize);
{$ENDIF}

   bytes:=TEncoding.UTF8.GetBytes(efile.Description);
   asize:=Length(bytes);
   memStream.Write(asize,sizeOf(asize));
{$IFDEF FPC}
   // FPC TStream.Write has no TBytes overload
   memStream.Write(Pointer(bytes)^,asize);
{$ELSE}
   memStream.Write(bytes,asize);
{$ENDIF}
   bytes:=TEncoding.UTF8.GetBytes(efile.CreationDate);
   asize:=Length(bytes);
   memStream.Write(asize,sizeOf(asize));
{$IFDEF FPC}
   // FPC TStream.Write has no TBytes overload
   memStream.Write(Pointer(bytes)^,asize);
{$ELSE}
   memStream.Write(bytes,asize);
{$ENDIF}
   bytes:=TEncoding.UTF8.GetBytes(efile.ModificationDate);
   asize:=Length(bytes);
   memStream.Write(asize,sizeOf(asize));
{$IFDEF FPC}
   // FPC TStream.Write has no TBytes overload
   memStream.Write(Pointer(bytes)^,asize);
{$ELSE}
   memStream.Write(bytes,asize);
{$ENDIF}
   asize:=Integer(efile.AFRelationShip);
   memStream.Write(asize,sizeOf(asize));


   // A file without contents (made by code) is written empty
   if efile.Stream=nil then
   begin
    asize:=0;
    memStream.Write(asize,sizeOf(asize));
   end
   else
   begin
    efile.Stream.Position:=0;
    asize:=efile.Stream.Size;
    memStream.Write(asize,sizeOf(asize));
    memStream.Write(efile.Stream.Memory^,asize);
   end;
  end;
  memStream.Position:=0;
  abufsource:=AllocMem(memStream.Size);
  try
   memStream.Read(abufsource^,memStream.size);
   abufdest:=AllocMem(memStream.Size*2+1);
   try
    BinToHex(abufsource,abufdest,memStream.Size);
    bhes:=WideString(AnsiString(abufdest));
    WriteWideString(Writer,bhes);
   finally
   FreeMem(abufdest);
   end;
  finally
   FreeMem(abufsource);
  end;
 finally
   memStream.Free;
 end;
end;


procedure TRpBaseReport.ReadLFontName(Reader:TReader);
begin
 FLFontName:=ReadWideString(Reader);
end;

procedure TRpBaseReport.ReadWFontName(Reader:TReader);
begin
 FWFontName:=ReadWideString(Reader);
end;

procedure TRpBaseReport.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('WFontName',ReadWFontName,WriteWFontName,True);
 Filer.DefineProperty('LFontName',ReadLFontName,WriteLFontName,True);
 Filer.DefineProperty('EmbeddedFiles',ReadEmbeddedFiles,WriteEmbeddedFiles,Length(EmbeddedFiles)>0);
end;

procedure TRpBaseReport.SetFontSize(Value:smallint);
begin
 FFontSize:=Value;
 FFontSizeHundredths:=0;
end;

procedure TRpBaseReport.SetFontSizeHundredths(Value:smallint);
begin
 FFontSizeHundredths:=RpFontSizeHundredths(Value);
end;

function TRpBaseReport.GetFontSizeDecimal:double;
begin
 Result:=RpJoinFontSize(FFontSize,FFontSizeHundredths);
end;

procedure TRpBaseReport.SetFontSizeDecimal(Value:double);
begin
 RpSplitFontSize(Value,FFontSize,FFontSizeHundredths);
end;

procedure TRpBaseReport.AssignDefaultFontTo(aitem:TRpGenTextComponent);
begin
 aitem.Type1Font:=Type1Font;
 aitem.FontSizeDecimal:=FontSizeDecimal;
 aitem.FontStyle:=FontStyle;
 aitem.FontRotation:=FontRotation;
 aitem.FontColor:=FontColor;
 aitem.BackColor:=BackColor;
 aitem.Transparent:=Transparent;
 aitem.CutText:=CutText;
 aitem.Alignment:=Alignment;
 aitem.VAlignment:=VAlignment;
 aitem.Wordwrap:=Wordwrap;
 aitem.SingleLine:=SingleLine;
 aitem.BidiModes:=BidiModes;
 aitem.Multipage:=Multipage;
 aitem.PrintStep:=PrintStep;
 aitem.LFontName:=LFontName;
 aitem.WFontName:=WFontName;
end;

procedure TRpBaseReport.GetDefaultFontFrom(aitem:TRpGenTextComponent);
begin
 Type1Font:=aitem.Type1Font;
 FontSizeDecimal:=aitem.FontSizeDecimal;
 FontStyle:=aitem.FontStyle;
 FontRotation:=aitem.FontRotation;
 FontColor:=aitem.FontColor;
 BackColor:=aitem.BackColor;
 Transparent:=aitem.Transparent;
 CutText:=aitem.CutText;
 Alignment:=aitem.Alignment;
 VAlignment:=aitem.VAlignment;
 Wordwrap:=aitem.Wordwrap;
 SingleLine:=aitem.SingleLine;
 BidiModes:=aitem.BidiModes;
 Multipage:=aitem.Multipage;
 PrintStep:=aitem.PrintStep;
 LFontName:=aitem.LFontName;
 WFontName:=aitem.WFontName;
end;

function TRpBaseReport.GetSQLValue(connectionname,sql:String):Variant;
var
 adataset:TDataset;
begin
 Result:=Null;
 adataset:=databaseinfo.ItemByName(connectionname).OpenDatasetFromSQL(sql,nil,false,params);
 try
  if Not adataset.Eof then
  begin
   Result:=adataset.Fields[0].AsVariant;
  end;
 finally
  adataset.free;
 end;
end;

// A dataset that is not opened on start has no object when the aliases of the
// evaluator are assigned: its fields were unknown when it was opened later
procedure TRpBaseReport.UpdateAliasDataset(index:integer);
var
 aliasindex:integer;
begin
 aliasindex:=FDataAlias.List.IndexOf(DataInfo.Items[index].Alias);
 if aliasindex<0 then
  exit;
{$IFDEF USERPDATASET}
 if DataInfo.Items[index].Cached then
  FDataAlias.List.Items[aliasindex].Dataset:=DataInfo.Items[index].CachedDataset
 else
{$ENDIF}
  FDataAlias.List.Items[aliasindex].Dataset:=DataInfo.Items[index].Dataset;
end;

function TRpBaseReport.ReOpenOp(datasetname:String;sql:Widestring):BOolean;
var
 adata:TRpDatainfoItem;
 index,i:integer;
begin
 Result:=false;
 index:=datainfo.IndexOf(datasetname);
 if index<0 then
  exit;
 adata:=datainfo.Items[index];
 adata.Disconnect;
 // Evaluates from evaluator all parameters
 for i:=0 to params.Count-1 do
 begin
  params.Items[i].LastValue:=evaluator.EvaluateText('M.'+params.Items[i].Name);
 end;
 adata.SQLOverride:=sql;
 adata.Connect(DatabaseInfo,Params);
 UpdateAliasDataset(index);
end;

function TRpBaseReport.Newlanguage(alanguage:integer):integer;
begin
 Result:=FLanguage;
 // Setting the property, sets the new language
 // for the evaluator and the parameters
 Language:=aLanguage;
end;

function TRpBaseReport.OnParamInfo(ParamName:String;index:integer):String;
var
 param:TRpParam;
 i,ind:integer;
begin
 Result:='';
 param:=Params.FindParam(UpperCase(ParamName));
 if Assigned(param) then
 begin
  if param.ParamType in  [rpparammultiple,rpparamlist,rpparamsubstlist] then
  begin
   case index of
    0:
     // Parameter value as string
     Result:=param.AsString;
    1:
     begin
      // Parameter value as multiple line string, real values
      if param.ParamType=rpparammultiple then
      begin
       for i:=0 to param.Selected.Count-1 do
       begin
        ind:=StrToInt(param.Selected.Strings[i]);
        if param.Values.Count>ind then
        begin
         if Length(Result)>0 then
          Result:=Result+#10+param.Values.Strings[ind]
         else
          Result:=param.Values.Strings[ind];
        end;
       end;
      end
      else
      begin
       if ((param.ParamType=rpparamlist) or (param.ParamType=rpparamsubstlist))  then
        Result:=param.ListValue;
      end;
     end;
    2:
     begin
      // Parameter value as multiple line string, indexes selected
      if param.ParamType=rpparammultiple then
      begin
       for i:=0 to param.Selected.Count-1 do
       begin
        ind:=StrToInt(param.Selected.Strings[i]);
        if Length(Result)>0 then
         Result:=Result+#10+IntToStr(ind)
        else
         Result:=IntToStr(ind);
       end;
      end
      else
      begin
       Result:=param.AsString;
      end;
     end;
    3:
     begin
      // Parameter value as multiple line string, user selection
      if param.ParamType=rpparammultiple then
      begin
       for i:=0 to param.Selected.Count-1 do
       begin
        ind:=StrToInt(param.Selected.Strings[i]);
        if param.Items.Count>ind then
        begin
         if Length(Result)>0 then
          Result:=Result+#10+param.Items.Strings[ind]
         else
          Result:=param.Items.Strings[ind];
        end;
       end;
      end
      else
      begin
       Result:=param.AsString;
      end;
     end;
    4:
     begin
      // Parameter value as multiple line string, possible values as user see
      for i:=0 to param.Items.Count-1 do
      begin
       if Length(Result)>0 then
        Result:=Result+#10+param.Items.Strings[i]
       else
        Result:=param.Items.Strings[i];
      end;
     end;
    5:
     begin
      // Parameter value as multiple line string, possible values as real values
      for i:=0 to param.Values.Count-1 do
      begin
       if Length(Result)>0 then
        Result:=Result+#10+param.Values.Strings[i]
       else
        Result:=param.Values.Strings[i];
      end;
     end;
    6:
     begin
     // Datasets related to the param
      for i:=0 to param.Datasets.Count-1 do
      begin
       if Length(Result)>0 then
        Result:=Result+#10+param.Datasets.Strings[i]
       else
        Result:=param.Datasets.Strings[i];
      end;
     end;
    7:
     begin
      // Description
      Result:=param.Description;
     end;
    8:
     begin
      // Description
      Result:=param.Hint;
     end;
    9:
     begin
      // Description
      Result:=param.ErrorMessage;
     end;
    10:
     begin
      // Description
      Result:=param.Validation;
     end;
   end;
  end
  else
  begin
   case index of
    6:
      begin
       for i:=0 to param.Datasets.Count-1 do
       begin
        if Length(Result)>0 then
         Result:=Result+#10+param.Datasets.Strings[i]
        else
         Result:=param.Datasets.Strings[i];
       end;
      end;
    7:
     begin
      // Description
      Result:=param.Description;
     end;
    8:
     begin
      // Description
      Result:=param.Hint;
     end;
    9:
     begin
      // Description
      Result:=param.ErrorMessage;
     end;
    10:
     begin
      // Description
      Result:=param.Validation;
     end;
     else
       Result:=param.AsString;
   end;
  end;
 end;
end;

// The thread of an asynchronous report calculates the pages: here the progress
// is shown, and it can be stopped
procedure TRpBaseReport.WaitAsyncPage(pageindex:integer);
begin
 while ((FExecuting) AND  (metafile.CurrentPageCount<=pageindex)) do
 begin
{$IFDEF MSWINDOWS}
  WaitForSingleObject(FThreadExec.Handle,50);
{$ENDIF}
{$IFDEF LINUX}
  sleep(50);
{$ENDIF}
  try
   CheckProgress(false);
  except
   on E:Exception do
   begin
    AbortAsyncThread;
    Raise;
   end;
  end;
 end;
 if not FExecuting then
  WaitAsyncEnd;
end;

procedure TRpBaseReport.WaitAsyncEnd;
var
 i:integer;
 ended:Boolean;
begin
 if not Assigned(FThreadExec) then
  exit;
 repeat
  // Its query is cut too
  if AbortingThread then
   for i:=0 to FDatabaseInfo.Count-1 do
    FDatabaseInfo.Items[i].AbortCalls;
{$IFDEF MSWINDOWS}
  ended:=WaitForSingleObject(FThreadExec.Handle,50)<>WAIT_TIMEOUT;
{$ENDIF}
{$IFDEF LINUX}
  ended:=FThreadExec.Finished;
  if not ended then
   sleep(20);
{$ENDIF}
 until ended;
 FreeAndNil(FThreadExec);
 FExecuting:=false;
end;

procedure TRpBaseReport.AbortAsyncThread;
begin
 if (not Assigned(FThreadExec)) or InAsyncThread then
  exit;
 if FExecuting then
  AbortingThread:=true;
 WaitAsyncEnd;
end;

function TRpBaseReport.RequestPage(pageindex:integer):boolean;
var
 asyncexec:Boolean;
begin
 // The window asks for a page from the progress event (it is painted or
 // resized while the report is being calculated)
 if FInProgress then
 begin
  Result:=LastPage;
  exit;
 end;
 AsyncExec:=AsyncExecution;;
 if (LastPage) then
 begin
  Result:=true;
  exit;
 end;
 if (TwoPass) then
 begin
  AsyncExec:=false;
  if (MAX_PAGECOUNT<>pageindex) then
  begin
   Result:=RequestPage(MAX_PAGECOUNT);
   exit;
  end;
 end;
 if (pageindex<(metafile.CurrentPageCount-1)) then
 begin
  Result:=LastPage;
  exit;
 end;
 if (FExecuting) then
 begin
   WaitAsyncPage(pageindex);
   Result:=LastPage;
   exit;
 end;
 if (AsyncExec) then
 begin
  Printingonepass:=false;
  PrintNextPage();
  if not LastPage then
  begin
   fintpageindex:=MAX_PAGECOUNT;
   FExecuting:=true;
   try
     FThreadExec:=TThreadExecReport.Create(true);
     FThreadExec.Report:=self;
     AbortingThread:=false;
     FThreadExec.Start;
   except
    FExecuting:=false;
    FThreadExec.free;
    FThreadExec:=nil;
    raise;
   end;
   WaitAsyncPage(pageindex);
  end;
 end
 else
 begin
  WaitAsyncEnd;
  fintpageindex:=pageindex;
  DoPrintInternal();
 end;
 Result:=LastPage;
end;

procedure TRpBaseReport.DoPrintInternal;
begin
 try
  if (not LastPage) then
  begin
   CheckProgress(false);
   while (not PrintNextPage()) do
   begin
    CheckProgress(false);
    if (PageNum>MAX_PAGECOUNT) then
     Raise Exception.Create(SRpMaximumPages+' - '+IntToStr(MAX_PAGECOUNT));
    if (PageNum>=fintpageindex) then
     break;
    if (LastPage) then
     break;
    if AbortingThread then
     break;
   end;
  end;
  FExecuting:=false;
  CheckProgress(false);
 except
  on E:Exception do
  begin
   FExecuting:=false;
   if not InAsyncThread then
    raise;
   if (not (AbortingThread)) then
   begin
    if Assigned(OnWorkAsyncError) then
     OnWorkAsyncError(E.Message)
    else
     raise;
   end;
  end;
 end;
end;

procedure TRpBaseReport.StopWork;
begin
 AbortAsyncThread;
end;

procedure TRpBaseReport.SetLanguage(index:integer);
begin
 AssertCanModify('Language');
 if index > 256 then
  index := -1;
 FLanguage:=index;
 Params.Language:=index;
 if Assigned(FEvaluator) then
  FEvaluator.Language:=FLanguage;
end;

procedure TThreadExecReport.DoProgress;
begin
 docancel:=false;
 report.FOnProgress(report,docancel);
end;

procedure TThreadExecReport.Execute;
begin
 report.DoPrintInternal;
end;


procedure TRpBaseReport.AddReportItemsToEvaluator(eval:TRpEvaluator);
var
 i:integeR;
begin
 // Insert params into rpEvaluator
 for i:=0 to Params.Count-1 do
 begin
  if eval.Searchidentifier(params.items[i].Name)=nil then
   eval.NewVariable(params.items[i].Name,params.items[i].Value);
 end;
 // Here identifiers are added to evaluator
 for i:=0 to Identifiers.Count-1 do
 begin
  if FIdentifiers.Objects[i] is TRpExpression then
  begin
   eval.AddVariable(FIdentifiers.Strings[i],
    TRpExpression(FIdentifiers.Objects[i]).IdenExpression);
  end
  else
  if FIdentifiers.Objects[i] is TRpChart then
  begin
   eval.AddVariable(FIdentifiers.Strings[i],
    TRpChart(FIdentifiers.Objects[i]).IdenChart);
  end
 end;
 // Compatibility with earlier versions
 eval.AddVariable('PAGINA',fidenpagenum);
 eval.AddVariable('NUMPAGINA',fidenpagenumgroup);
 // Insert page number and other variables
 eval.AddVariable('PAGE',fidenpagenum);
 eval.AddVariable('PAGENUM',fidenpagenumgroup);
 eval.AddVariable('LANGUAGE',fidenlanguage);
 // Free space and sizes
 eval.AddVariable('FREE_SPACE_TWIPS',fidenfreespace);
 eval.AddVariable('PAGEWIDTH',fidenpagewidth);
 eval.AddVariable('PAGEHEIGHT',fidenpageheight);
 eval.AddVariable('CURRENTGROUP',fidencurrentgroup);
 eval.AddVariable('FIRSTSECTION',fidenfirstsection);
 eval.AddVariable('FREE_SPACE_CMS',fidenfreespacecms);
 eval.AddVariable('FREE_SPACE_INCH',fidenfreespaceinch);
 eval.AddIden('EOF',fideneof);
end;

procedure TRpBaseReport.LoadExternals;
begin

end;


function TRpBaseReport.CheckParameters(paramlist:TRpParamList;var paramname,amessage:string):Boolean;
var
 i:integer;
 validation:widestring;
 errormessage:widestring;
 aresult:Variant;
 paramtemp:TRpParamList;
begin
 paramtemp:=nil;
 if paramlist<>params then
  paramtemp:=TRpParamList.Create(nil);
 try
  if Assigned(paramtemp) then
   paramtemp.Assign(params);
  try
   if Assigned(paramtemp) then
    params.Assign(paramlist);
   InitEvaluator;
   AddReportItemsToEvaluator(FEvaluator);
   Result:=true;
   for i:=0 to Params.Count-1 do
   begin
    validation:=Params.Items[i].Validation;
    errormessage:=Params.Items[i].ErrorMessage;
    if Length(validation)>0 then
    begin
     aresult:=Evaluator.EvaluateText(validation);
     if not VarIsNull(aresult) then
     begin
      if VarIsBoolean(aresult) then
      begin
       if not aresult then
       begin
        paramname:=Params.Items[i].Name;
        amessage:=errormessage;
        Result:=false;
        break;
       end;
      end;
     end;
    end;
   end;
  finally
   if Assigned(paramtemp) then
    params.Assign(paramtemp);
  end;
 finally
  if Assigned(paramtemp) then
   paramtemp.free;
 end;
end;

function TRpBaseReport.IsDotNet:boolean;
begin
 Result:=false;
 if Databaseinfo.Count>0 then
  if (Databaseinfo.Items[0].Driver in [rpdatadriver,rpdotnet2driver]) then
   Result:=true;
end;

function TRpBaseReport.FindReporItemByName(itemName: string):TObject;
var
 i:integer;
 colItem: TCollectionItem;
 colItem2: TCollectionItem;
 colItem3: TCollectionItem;
 secItem: TRpSectionListItem;
 dbInfoItem: TRpDatabaseInfoItem;
 dInfoItem: TRpDataInfoItem;
 paramItem: TRpParam;
 subItem: TRpSubReportListItem;
 subreport:TRpSubreport;
 compItem: TRpCommonListItem;
begin
 Result:=nil;
 for colItem in DatabaseInfo do
 begin
  dbInfoItem:=colItem as TRpDatabaseInfoItem;
  if (dbInfoItem.Name = itemName) then
  begin
   Result:=dbinfoItem;
   exit;
  end
 end;
 for colItem in DataInfo do
 begin
  dInfoItem:=colItem as TRpDataInfoItem;
  if (dInfoItem.Name = itemName) then
  begin
   Result:=dInfoItem;
   exit;
  end
 end;
 for i:=0 to Params.Count-1 do
 begin
  paramItem:=Params.Items[i];
  if SameText(paramItem.IntName,itemName) then
  begin
   Result:=paramItem;
   exit;
  end;
 end;
 for colItem in SubReports do
 begin
  subItem:=colItem as TrpSubreportListItem;
  subreport:=subItem.SubReport;
  if (subreport.Name = itemName) then
  begin
   Result:=subreport;
   exit;
  end;
  for colItem2 in subreport.Sections do
  begin
    secItem:=colItem2 as TrpSectionListItem;
    if (secItem.Section.Name = itemName) then
    begin
     Result:=secItem.Section;
     exit;
    end;
    for colItem3 in secItem.Section.ReportComponents do
    begin
     compItem:=colItem3 as TRpCommonListItem;
     if (compItem.Component.Name = itemName) then
     begin
      Result:=compItem.Component;
      exit;
     end;
    end;
  end;
 end;
end;

{ TRpBaseReport - IPropertiesItem }

procedure TRpBaseReport.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify('report.'+propName);
 // Web-compatible report aliases
 if propName = 'gridVisible' then begin FGridVisible := value; exit; end;
 if propName = 'gridLines' then begin FGridLines := value; exit; end;
 if propName = 'gridEnabled' then begin FGridEnabled := value; exit; end;
 if propName = 'gridColor' then begin FGridColor := value; exit; end;
 if propName = 'gridWidth' then begin SetGridWidth(value); exit; end;
 if propName = 'gridHeight' then begin SetGridHeight(value); exit; end;
 if propName = 'pageOrientation' then begin FPageOrientation := TRpOrientation(Integer(value)); exit; end;
 if propName = 'pageSize' then begin FPagesize := TRpPageSize(Integer(value)); exit; end;
 if propName = 'pageSizeIndex' then begin FPagesizeQt := value; exit; end;
 if propName = 'pageHeight' then begin FPageHeight := value; exit; end;
 if propName = 'pageWidth' then begin FPageWidth := value; exit; end;
 if propName = 'customPageHeight' then begin FCustomPageHeight := value; exit; end;
 if propName = 'customPageWidth' then begin FCustomPageWidth := value; exit; end;
 if propName = 'pageBackColor' then begin FPageBackColor := value; exit; end;
 if propName = 'autoScale' then begin FPreviewStyle := TRpPreviewStyle(Integer(value)); exit; end;
 if propName = 'previewMargings' then begin FPreviewMargins := value; exit; end;
 if propName = 'previewWindow' then begin FPreviewWindow := TRpPreviewWindowStyle(Integer(value)); exit; end;
 if propName = 'leftMargin' then begin FLeftMargin := value; exit; end;
 if propName = 'topMargin' then begin FTopMargin := value; exit; end;
 if propName = 'rightMargin' then begin FRightMargin := value; exit; end;
 if propName = 'bottomMargin' then begin FBottomMargin := value; exit; end;
 if propName = 'printerSelect' then begin FPrinterSelect := TRpPrinterSelect(Integer(value)); exit; end;
 if propName = 'language' then begin SetLanguage(Integer(value)-1); exit; end;
 if propName = 'copies' then begin FCopies := value; exit; end;
 if propName = 'collateCopies' then begin FCollateCopies := value; exit; end;
 if propName = 'twoPass' then begin FTwoPass := value; exit; end;
 if propName = 'printerFonts' then begin FPrinterFonts := TRpPrinterFontsOption(Integer(value)); exit; end;
 if propName = 'printOnlyIfDataAvailable' then begin FPrintOnlyIfDataAvailable := value; exit; end;
 if propName = 'previewAbout' then begin FPreviewAbout := value; exit; end;
 if propName = 'wFontName' then begin FWFontName := value; exit; end;
 if propName = 'lFontName' then begin FLFontName := value; exit; end;
 if propName = 'type1Font' then begin FType1Font := TRpType1Font(Integer(value)); exit; end;
 if propName = 'fontSize' then begin FontSizeDecimal := value; exit; end;
 if propName = 'fontRotation' then begin FFontRotation := value; exit; end;
 if propName = 'fontStyle' then begin FFontStyle := value; exit; end;
 if propName = 'fontColor' then begin FFontColor := value; exit; end;
 if propName = 'backColor' then begin FBackColor := value; exit; end;
 if propName = 'transparent' then begin FTransparent := value; exit; end;
 if propName = 'cutText' then begin FCutText := value; exit; end;
 if propName = 'alignment' then begin FAlignment := value; exit; end;
 if propName = 'vAlignment' then begin FVAlignment := value; exit; end;
 if propName = 'wordWrap' then begin FWordWrap := value; exit; end;
 if propName = 'singleLine' then begin FSingleLine := value; exit; end;
 if propName = 'multiPage' then begin FMultiPage := value; exit; end;
 if propName = 'printStep' then begin FPrintStep := TRpSelectFontStep(Integer(value)); exit; end;
 if propName = 'paperSource' then begin FPaperSource := value; exit; end;
 if propName = 'duplex' then begin FDuplex := value; exit; end;
 if propName = 'forcePaperName' then begin FForcePaperName := value; exit; end;
 // Do not touch linesPerInch in this compatibility sweep without a dedicated cross-model decision.
 if propName = 'linesPerInch' then begin if Integer(value)=0 then FLinesPerInch := 600 else FLinesPerInch := 800; exit; end;
 if propName = 'pdfConformance' then begin FPDFConformance := TPDFConformanceType(Integer(value)); exit; end;
 if propName = 'pdfCompressed' then begin FPDFCompressed := value; exit; end;
 if propName = 'streamFormat' then begin FStreamFormat := TRpStreamFormat(Integer(value)); exit; end;
 if propName = 'docAuthor' then begin FDocAuthor := value; exit; end;
 if propName = 'docTitle' then begin FDocTitle := value; exit; end;
 if propName = 'docSubject' then begin FDocSubject := value; exit; end;
 if propName = 'docProducer' then begin FDocProducer := value; exit; end;
 if propName = 'docCreator' then begin FDocCreator := value; exit; end;
 if propName = 'docCreationDate' then begin FDocCreationDate := value; exit; end;
 if propName = 'docModificationDate' then begin FDocModificationDate := value; exit; end;
 if propName = 'docKeywords' then begin FDocKeywords := value; exit; end;
 if propName = 'docXmpContent' then begin FDocXMPContent := value; exit; end;
 // Grid properties
 if propName = 'GridVisible' then begin FGridVisible := value; exit; end;
 if propName = 'GridLines' then begin FGridLines := value; exit; end;
 if propName = 'GridEnabled' then begin FGridEnabled := value; exit; end;
 if propName = 'GridColor' then begin FGridColor := value; exit; end;
 if propName = 'GridWidth' then begin SetGridWidth(value); exit; end;
 if propName = 'GridHeight' then begin SetGridHeight(value); exit; end;
 // Page setup
 if propName = 'PageOrientation' then begin FPageOrientation := TRpOrientation(Integer(value)); exit; end;
 if propName = 'Pagesize' then begin FPagesize := TRpPageSize(Integer(value)); exit; end;
 if propName = 'PagesizeQt' then begin FPagesizeQt := value; exit; end;
 if propName = 'PageHeight' then begin FPageHeight := value; exit; end;
 if propName = 'PageWidth' then begin FPageWidth := value; exit; end;
 if propName = 'CustomPageHeight' then begin FCustomPageHeight := value; exit; end;
 if propName = 'CustomPageWidth' then begin FCustomPageWidth := value; exit; end;
 if propName = 'PageBackColor' then begin FPageBackColor := value; exit; end;
 if propName = 'PreviewStyle' then begin FPreviewStyle := TRpPreviewStyle(Integer(value)); exit; end;
 if propName = 'PreviewMargins' then begin FPreviewMargins := value; exit; end;
 if propName = 'PreviewWindow' then begin FPreviewWindow := TRpPreviewWindowStyle(Integer(value)); exit; end;
 // Margins
 if propName = 'LeftMargin' then begin FLeftMargin := value; exit; end;
 if propName = 'TopMargin' then begin FTopMargin := value; exit; end;
 if propName = 'RightMargin' then begin FRightMargin := value; exit; end;
 if propName = 'BottomMargin' then begin FBottomMargin := value; exit; end;
 // Printer
 if propName = 'PrinterSelect' then begin FPrinterSelect := TRpPrinterSelect(Integer(value)); exit; end;
 if propName = 'Language' then begin SetLanguage(value); exit; end;
 if propName = 'Copies' then begin FCopies := value; exit; end;
 if propName = 'CollateCopies' then begin FCollateCopies := value; exit; end;
 if propName = 'TwoPass' then begin FTwoPass := value; exit; end;
 if propName = 'PrinterFonts' then begin FPrinterFonts := TRpPrinterFontsOption(Integer(value)); exit; end;
 if propName = 'PrintOnlyIfDataAvailable' then begin FPrintOnlyIfDataAvailable := value; exit; end;
 if propName = 'PreviewAbout' then begin FPreviewAbout := value; exit; end;
 // Default font properties
 if (propName = 'WFontName') or (propName = SRpSWFontName) then begin FWFontName := value; exit; end;
 if (propName = 'LFontName') or (propName = SRpSLFontName) then begin FLFontName := value; exit; end;
 if (propName = 'Type1Font') or (propName = SRpSType1Font) then begin FType1Font := TRpType1Font(Integer(value)); exit; end;
 if (propName = 'FontSize') or (propName = SRpSFontSize) then begin FontSizeDecimal := value; exit; end;
 if (propName = 'FontRotation') or (propName = SRpSFontRotation) then begin FFontRotation := value; exit; end;
 if (propName = 'FontStyle') or (propName = SRpSFontStyle) then begin FFontStyle := value; exit; end;
 if (propName = 'FontColor') or (propName = SRpSFontColor) then begin FFontColor := value; exit; end;
 if (propName = 'BackColor') or (propName = SRpSBackColor) then begin FBackColor := value; exit; end;
 if (propName = 'Transparent') or (propName = SRpSTransparent) then begin FTransparent := value; exit; end;
 if (propName = 'CutText') or (propName = SRpSCutText) then begin FCutText := value; exit; end;
 if (propName = 'Alignment') or (propName = SRpSAlignment) then begin FAlignment := value; exit; end;
 if (propName = 'VAlignment') or (propName = SRpSVAlignment) then begin FVAlignment := value; exit; end;
 if (propName = 'WordWrap') or (propName = SRpSWordWrap) then begin FWordWrap := value; exit; end;
 if (propName = 'SingleLine') or (propName = SRpSSingleLine) then begin FSingleLine := value; exit; end;
 if propName = 'MultiPage' then begin FMultiPage := value; exit; end;
 if (propName = 'PrintStep') or (propName = SRpSFontStep) then begin FPrintStep := TRpSelectFontStep(Integer(value)); exit; end;
 // Paper
 if propName = 'PaperSource' then begin FPaperSource := value; exit; end;
 if propName = 'Duplex' then begin FDuplex := value; exit; end;
 if propName = 'ForcePaperName' then begin FForcePaperName := value; exit; end;
 if propName = 'LinesPerInch' then begin FLinesPerInch := value; exit; end;
 // PDF
 if propName = 'PDFConformance' then begin FPDFConformance := TPDFConformanceType(Integer(value)); exit; end;
 if propName = 'PDFCompressed' then begin FPDFCompressed := value; exit; end;
 if (propName = 'actionBefore') or (propName = 'ActionBefore') then
 begin
  if value then
   Include(FReportAction, rpDrawerBefore)
  else
   Exclude(FReportAction, rpDrawerBefore);
  exit;
 end;
 if (propName = 'actionAfter') or (propName = 'ActionAfter') then
 begin
  if value then
   Include(FReportAction, rpDrawerAfter)
  else
   Exclude(FReportAction, rpDrawerAfter);
  exit;
 end;
if propName = 'StreamFormat' then begin FStreamFormat := TRpStreamFormat(Integer(value)); exit; end;
if propName = 'ReportAction' then begin FReportAction := TRpReportActions(Byte(Integer(value))); exit; end;
 // Metadata
 if propName = 'DocAuthor' then begin FDocAuthor := value; exit; end;
 if propName = 'DocTitle' then begin FDocTitle := value; exit; end;
 if propName = 'DocSubject' then begin FDocSubject := value; exit; end;
 if propName = 'DocProducer' then begin FDocProducer := value; exit; end;
 if propName = 'DocCreator' then begin FDocCreator := value; exit; end;
 if propName = 'DocCreationDate' then begin FDocCreationDate := value; exit; end;
 if propName = 'DocModificationDate' then begin FDocModificationDate := value; exit; end;
 if propName = 'DocKeywords' then begin FDocKeywords := value; exit; end;
 if propName = 'DocXMPContent' then begin FDocXMPContent := value; exit; end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

function TRpBaseReport.GetItemProperty(const propName: string): Variant;
begin
 // Web-compatible report aliases
 if propName = 'gridVisible' then begin Result := FGridVisible; exit; end;
 if propName = 'gridLines' then begin Result := FGridLines; exit; end;
 if propName = 'gridEnabled' then begin Result := FGridEnabled; exit; end;
 if propName = 'gridColor' then begin Result := FGridColor; exit; end;
 if propName = 'gridWidth' then begin Result := FGridWidth; exit; end;
 if propName = 'gridHeight' then begin Result := FGridHeight; exit; end;
 if propName = 'pageOrientation' then begin Result := Integer(FPageOrientation); exit; end;
 if propName = 'pageSize' then begin Result := Integer(FPagesize); exit; end;
 if propName = 'pageSizeIndex' then begin Result := FPagesizeQt; exit; end;
 if propName = 'pageHeight' then begin Result := FPageHeight; exit; end;
 if propName = 'pageWidth' then begin Result := FPageWidth; exit; end;
 if propName = 'customPageHeight' then begin Result := FCustomPageHeight; exit; end;
 if propName = 'customPageWidth' then begin Result := FCustomPageWidth; exit; end;
 if propName = 'pageBackColor' then begin Result := FPageBackColor; exit; end;
 if propName = 'autoScale' then begin Result := Integer(FPreviewStyle); exit; end;
 if propName = 'previewMargings' then begin Result := FPreviewMargins; exit; end;
 if propName = 'previewWindow' then begin Result := Integer(FPreviewWindow); exit; end;
 if propName = 'leftMargin' then begin Result := FLeftMargin; exit; end;
 if propName = 'topMargin' then begin Result := FTopMargin; exit; end;
 if propName = 'rightMargin' then begin Result := FRightMargin; exit; end;
 if propName = 'bottomMargin' then begin Result := FBottomMargin; exit; end;
 if propName = 'printerSelect' then begin Result := Integer(FPrinterSelect); exit; end;
 if propName = 'language' then begin Result := FLanguage + 1; exit; end;
 if propName = 'copies' then begin Result := FCopies; exit; end;
 if propName = 'collateCopies' then begin Result := FCollateCopies; exit; end;
 if propName = 'twoPass' then begin Result := FTwoPass; exit; end;
 if propName = 'printerFonts' then begin Result := Integer(FPrinterFonts); exit; end;
 if propName = 'printOnlyIfDataAvailable' then begin Result := FPrintOnlyIfDataAvailable; exit; end;
 if propName = 'previewAbout' then begin Result := FPreviewAbout; exit; end;
 if propName = 'wFontName' then begin Result := FWFontName; exit; end;
 if propName = 'lFontName' then begin Result := FLFontName; exit; end;
 if propName = 'type1Font' then begin Result := Integer(FType1Font); exit; end;
 if propName = 'fontSize' then begin if FFontSizeHundredths=0 then Result := FFontSize else Result := FontSizeDecimal; exit; end;
 if propName = 'fontRotation' then begin Result := FFontRotation; exit; end;
 if propName = 'fontStyle' then begin Result := FFontStyle; exit; end;
 if propName = 'fontColor' then begin Result := FFontColor; exit; end;
 if propName = 'backColor' then begin Result := FBackColor; exit; end;
 if propName = 'transparent' then begin Result := FTransparent; exit; end;
 if propName = 'cutText' then begin Result := FCutText; exit; end;
 if propName = 'alignment' then begin Result := FAlignment; exit; end;
 if propName = 'vAlignment' then begin Result := FVAlignment; exit; end;
 if propName = 'wordWrap' then begin Result := FWordWrap; exit; end;
 if propName = 'singleLine' then begin Result := FSingleLine; exit; end;
 if propName = 'multiPage' then begin Result := FMultiPage; exit; end;
 if propName = 'printStep' then begin Result := Integer(FPrintStep); exit; end;
 if propName = 'paperSource' then begin Result := FPaperSource; exit; end;
 if propName = 'duplex' then begin Result := FDuplex; exit; end;
 if propName = 'forcePaperName' then begin Result := FForcePaperName; exit; end;
 // Do not touch linesPerInch in this compatibility sweep without a dedicated cross-model decision.
 if propName = 'linesPerInch' then begin if FLinesPerInch = 600 then Result := 0 else Result := 1; exit; end;
 if propName = 'pdfConformance' then begin Result := Integer(FPDFConformance); exit; end;
 if propName = 'pdfCompressed' then begin Result := FPDFCompressed; exit; end;
 if propName = 'streamFormat' then begin Result := Integer(FStreamFormat); exit; end;
 if propName = 'docAuthor' then begin Result := FDocAuthor; exit; end;
 if propName = 'docTitle' then begin Result := FDocTitle; exit; end;
 if propName = 'docSubject' then begin Result := FDocSubject; exit; end;
 if propName = 'docProducer' then begin Result := FDocProducer; exit; end;
 if propName = 'docCreator' then begin Result := FDocCreator; exit; end;
 if propName = 'docCreationDate' then begin Result := FDocCreationDate; exit; end;
 if propName = 'docModificationDate' then begin Result := FDocModificationDate; exit; end;
 if propName = 'docKeywords' then begin Result := FDocKeywords; exit; end;
 if propName = 'docXmpContent' then begin Result := FDocXMPContent; exit; end;
 // Grid properties
 if propName = 'GridVisible' then begin Result := FGridVisible; exit; end;
 if propName = 'GridLines' then begin Result := FGridLines; exit; end;
 if propName = 'GridEnabled' then begin Result := FGridEnabled; exit; end;
 if propName = 'GridColor' then begin Result := FGridColor; exit; end;
 if propName = 'GridWidth' then begin Result := FGridWidth; exit; end;
 if propName = 'GridHeight' then begin Result := FGridHeight; exit; end;
 // Page setup
 if propName = 'PageOrientation' then begin Result := Integer(FPageOrientation); exit; end;
 if propName = 'Pagesize' then begin Result := Integer(FPagesize); exit; end;
 if propName = 'PagesizeQt' then begin Result := FPagesizeQt; exit; end;
 if propName = 'PageHeight' then begin Result := FPageHeight; exit; end;
 if propName = 'PageWidth' then begin Result := FPageWidth; exit; end;
 if propName = 'CustomPageHeight' then begin Result := FCustomPageHeight; exit; end;
 if propName = 'CustomPageWidth' then begin Result := FCustomPageWidth; exit; end;
 if propName = 'PageBackColor' then begin Result := FPageBackColor; exit; end;
 if propName = 'PreviewStyle' then begin Result := Integer(FPreviewStyle); exit; end;
 if propName = 'PreviewMargins' then begin Result := FPreviewMargins; exit; end;
 if propName = 'PreviewWindow' then begin Result := Integer(FPreviewWindow); exit; end;
 // Margins
 if propName = 'LeftMargin' then begin Result := FLeftMargin; exit; end;
 if propName = 'TopMargin' then begin Result := FTopMargin; exit; end;
 if propName = 'RightMargin' then begin Result := FRightMargin; exit; end;
 if propName = 'BottomMargin' then begin Result := FBottomMargin; exit; end;
 // Printer
 if propName = 'PrinterSelect' then begin Result := Integer(FPrinterSelect); exit; end;
 if propName = 'Language' then begin Result := FLanguage; exit; end;
 if propName = 'Copies' then begin Result := FCopies; exit; end;
 if propName = 'CollateCopies' then begin Result := FCollateCopies; exit; end;
 if propName = 'TwoPass' then begin Result := FTwoPass; exit; end;
 if propName = 'PrinterFonts' then begin Result := Integer(FPrinterFonts); exit; end;
 if propName = 'PrintOnlyIfDataAvailable' then begin Result := FPrintOnlyIfDataAvailable; exit; end;
 if propName = 'PreviewAbout' then begin Result := FPreviewAbout; exit; end;
 // Default font properties
 if (propName = 'WFontName') or (propName = SRpSWFontName) then begin Result := FWFontName; exit; end;
 if (propName = 'LFontName') or (propName = SRpSLFontName) then begin Result := FLFontName; exit; end;
 if (propName = 'Type1Font') or (propName = SRpSType1Font) then begin Result := Integer(FType1Font); exit; end;
 if (propName = 'FontSize') or (propName = SRpSFontSize) then begin if FFontSizeHundredths=0 then Result := FFontSize else Result := FontSizeDecimal; exit; end;
 if (propName = 'FontRotation') or (propName = SRpSFontRotation) then begin Result := FFontRotation; exit; end;
 if (propName = 'FontStyle') or (propName = SRpSFontStyle) then begin Result := FFontStyle; exit; end;
 if (propName = 'FontColor') or (propName = SRpSFontColor) then begin Result := FFontColor; exit; end;
 if (propName = 'BackColor') or (propName = SRpSBackColor) then begin Result := FBackColor; exit; end;
 if (propName = 'Transparent') or (propName = SRpSTransparent) then begin Result := FTransparent; exit; end;
 if (propName = 'CutText') or (propName = SRpSCutText) then begin Result := FCutText; exit; end;
 if (propName = 'Alignment') or (propName = SRpSAlignment) then begin Result := FAlignment; exit; end;
 if (propName = 'VAlignment') or (propName = SRpSVAlignment) then begin Result := FVAlignment; exit; end;
 if (propName = 'WordWrap') or (propName = SRpSWordWrap) then begin Result := FWordWrap; exit; end;
 if (propName = 'SingleLine') or (propName = SRpSSingleLine) then begin Result := FSingleLine; exit; end;
 if propName = 'MultiPage' then begin Result := FMultiPage; exit; end;
 if (propName = 'PrintStep') or (propName = SRpSFontStep) then begin Result := Integer(FPrintStep); exit; end;
 // Paper
 if propName = 'PaperSource' then begin Result := FPaperSource; exit; end;
 if propName = 'Duplex' then begin Result := FDuplex; exit; end;
 if propName = 'ForcePaperName' then begin Result := FForcePaperName; exit; end;
 if propName = 'LinesPerInch' then begin Result := FLinesPerInch; exit; end;
 // PDF
 if propName = 'PDFConformance' then begin Result := Integer(FPDFConformance); exit; end;
 if propName = 'PDFCompressed' then begin Result := FPDFCompressed; exit; end;
 if (propName = 'actionBefore') or (propName = 'ActionBefore') then begin Result := rpDrawerBefore in FReportAction; exit; end;
 if (propName = 'actionAfter') or (propName = 'ActionAfter') then begin Result := rpDrawerAfter in FReportAction; exit; end;
if propName = 'StreamFormat' then begin Result := Integer(FStreamFormat); exit; end;
if propName = 'ReportAction' then begin Result := Integer(Byte(FReportAction)); exit; end;
 // Metadata
 if propName = 'DocAuthor' then begin Result := FDocAuthor; exit; end;
 if propName = 'DocTitle' then begin Result := FDocTitle; exit; end;
 if propName = 'DocSubject' then begin Result := FDocSubject; exit; end;
 if propName = 'DocProducer' then begin Result := FDocProducer; exit; end;
 if propName = 'DocCreator' then begin Result := FDocCreator; exit; end;
 if propName = 'DocCreationDate' then begin Result := FDocCreationDate; exit; end;
 if propName = 'DocModificationDate' then begin Result := FDocModificationDate; exit; end;
 if propName = 'DocKeywords' then begin Result := FDocKeywords; exit; end;
 if propName = 'DocXMPContent' then begin Result := FDocXMPContent; exit; end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;


end.
