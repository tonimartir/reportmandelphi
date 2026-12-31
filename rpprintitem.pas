{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       Rpprintitem                                     }
{       TRpPrintItem: Base class for printable comps    }
{       TRpGenTextItem: Base class for text items       }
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

unit rpprintitem;

interface

{$I rpconf.inc}

uses Sysutils,Classes,rptypes,
 rpeval,
{$IFDEF MSWINDOWS}
 Windows,
{$ENDIF}
{$IFDEF USEVARIANTS}
 types,
{$ENDIF}
 rpmdconsts,rpmetafile;

// Maximum width or height of a element, that is 60 inch
const
 MAX_ELEMENT_WIDTH=86400;
 MAX_ELEMENT_HEIGHT=86400;

type
 TRpCommonComponent=class(TComponent, IPropertiesItem)
  private
   FHeight:TRpTwips;
   FWidth:TRpTwips;
   FDoBeforePrint,FDoAfterPrint:widestring;
   FPrintCondition:widestring;
   FOnBeforePrint:TNotifyEvent;
   FVisible:Boolean;
   procedure SetWidth(Value:TRpTwips);
   procedure SetHeight(Value:TRpTwips);
   procedure WritePrintCondition(Writer:TWriter);
   procedure ReadPrintCondition(Reader:TReader);
   procedure WriteDoBeforePrint(Writer:TWriter);
   procedure ReadDoBeforePrint(Reader:TReader);
   procedure WriteDoAfterPrint(Writer:TWriter);
   procedure ReadDoAfterPrint(Reader:TReader);
  protected
   procedure DefineProperties(Filer:TFiler);override;
   function GetReport:TComponent;
    procedure AssertCanModify(const AReason:string);
   procedure DoPrint(adriver:TRpPrintDriver;
    aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);virtual;
  public
   lastextent:TPoint;
   oldowner:TComponent;
   PrintWidth,PrintHeight:Integer;
   constructor Create(AOwner:TComponent);override;
   function GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;virtual;
   function EvaluatePrintCondition:boolean;
   procedure Print(adriver:TRpPrintDriver;aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);
   procedure SubReportChanged(newstate:TRpReportChanged;newgroup:string='');virtual;
   procedure SetItemProperty(const propName: string; const value: Variant); virtual;
   function GetItemProperty(const propName: string): Variant; virtual;
   property Report:TComponent read GetReport;
   property OnBeforePrint:TNotifyEvent read FOnBeforePrint write FOnBeforePrint;
   property Visible:Boolean read FVisible write FVisible;
   property PrintCondition:widestring read FPrintCondition write FPrintCondition;
   property DoBeforePrint:widestring read FDoBeforePrint write FDoBeforePrint;
   property DoAfterPrint:widestring read FDoAfterPrint write FDoAfterPrint;
  published
   property Width:TRpTwips read FWidth write SetWidth;
   property Height:TRpTwips read FHeight write SetHeight;
  end;

 TRpCommonPosComponent=class(TRpCommonComponent)
  private
   FPosY:TRpTwips;
   FPosX:TRpTwips;
   FAlign:TRpPosAlign;
   FAnnotationExpression: string;
  procedure SetPosX(Value:TRpTwips);
  procedure SetPosY(Value:TRpTwips);
  procedure SetAlign(Value:TRpPosAlign);
  procedure SetAnnotationExpression(const Value:string);
  public
   PartialFlag:boolean;
   function GetParent:TRpCommonComponent;
   function GetAnnotation(): string;
   procedure SetItemProperty(const propName: string; const value: Variant); override;
   function GetItemProperty(const propName: string): Variant; override;
  published
  property PosX:TRpTwips read FPosX write SetPosX;
  property PosY:TRpTwips read FPosY write SetPosY;
  property Align:TRpPosAlign read FAlign write SetAlign
    default rpalnone;
  property AnnotationExpression: string read FAnnotationExpression write SetAnnotationExpression;
  end;

 TRpCommonPosClass=class of TRpCommonPosComponent;

 TRpCommonListItem=class(TCollectionItem)
  private
   FComponent:TRpCommonComponent;
   procedure SetComponent(Value:TRpCommonComponent);
  public
   procedure Assign(Source:TPersistent);override;
  published
   property Component:TRpCommonComponent read FComponent write SetComponent;
 end;


 TRpCommonList=class(TCollection)
  private
   FSection:TComponent;
   function GetItem(Index:Integer):TRpCommonListItem;
   procedure SetItem(index:integer;Value:TRpCommonListItem);
  procedure AssertCanModify(const AReason:string);
  public
   function Add:TRpCommonListItem;
   function Insert(index:integer):TRpCommonListItem;
   function IndexOf(Value:TRpCommonComponent):integer;
   property Items[index:integer]:TRpCommonListItem read GetItem write SetItem;default;
   constructor Create(sec:TComponent);
 end;

 TRpGenTextComponent=class(TRpCommonPosComponent)
  private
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
   FWordBreak:Boolean;
   FInterLine:Integer;
   FAlignMent:integer;
   FVAlignMent:integer;
   FSingleLine:boolean;
   FType1Font:TRpType1Font;
   FBidiModes:TStrings;
   FMultiPage:Boolean;
   FIsHtml:Boolean;
   FPrintStep:TRpSelectFontStep;
   procedure ReadWFontName(Reader:TReader);
   procedure WriteWFontName(Writer:TWriter);
   procedure ReadLFontName(Reader:TReader);
   procedure WriteLFontName(Writer:TWriter);
   procedure SetBidiModes(Value:TStrings);
   function GetBidiMode:TRpBidiMode;
   procedure SetBidiMode(Value:TRpBidiMode);
   function GetRightToLeft:Boolean;
   function GetPrintAlignMent:integer;
  protected
   procedure DefineProperties(Filer:TFiler);override;
   procedure SetFontSize(Value:smallint);
   procedure SetFontSizeHundredths(Value:smallint);
   function GetFontSizeDecimal:double;
   procedure SetFontSizeDecimal(Value:double);
  public
   constructor Create(AOwner:TComponent);override;
   destructor Destroy;override;
   function EvaluateHtmlExpressions(const text: WideString): WideString;
   property WFontName:widestring read FWFontName write FWFontName;
   property LFontName:widestring read FLFontName write FLFontName;
   // The font size in points with its decimals, two at most
   property FontSizeDecimal:double read GetFontSizeDecimal write SetFontSizeDecimal;
   property BidiMode:TRpBidiMode read GetBidiMode write SetBidiMode;
   property RightToLeft:Boolean read GetRightToLeft;
   property PrintAlignMent:Integer read GetPrintAlignMent;
   procedure SetItemProperty(const propName: string; const value: Variant); override;
   function GetItemProperty(const propName: string): Variant; override;
  published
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
   property WordBreak:Boolean read FWordBreak write FWordBreak default false;
   property InterLine:Integer read FInterLine write FInterLine default 0;
   property SingleLine:boolean read FSingleLine write FSingleLine default false;
   property BidiModes:TStrings read FBidiModes write SetBidiModes;
   property MultiPage:Boolean read FMultiPage write FMultiPage default false;
   property PrintStep:TRpSelectFontStep read FPrintStep write FPrintStep
    default rpselectsize;
   property IsHtml:Boolean read FIsHtml write FIsHtml default false;
  end;

implementation

uses {$IFDEF USEVARIANTS}Variants,{$ENDIF}rpbasereport,rpsection,rpsubreport,StrUtils,rphtmlparser;

const
 AlignmentFlags_AlignLeft = 1 { $1 };
 AlignmentFlags_AlignRight = 2 { $2 };



constructor TRpCommonComponent.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);
 // The owner must be a report
 if Assigned(AOwner) then
  if (Not (AOwner is TRpBaseReport)) then
   if (Not (AOwner is TRpSection)) then
    Raise Exception.Create(SRpOnlyAReportOwner+classname);

 FVisible:=True;
 FHeight:=0;
 FWidth:=0;
end;

procedure TRpCommonComponent.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('PrintCondition',ReadPrintCondition,WritePrintCondition,True);
 Filer.DefineProperty('DoBeforePrint',ReadDoBeforePrint,WriteDoBeforePrint,True);
 Filer.DefineProperty('DoAfterPrint',ReadDoAfterPrint,WriteDoAfterPrint,True);
end;

procedure TRpCommonComponent.WritePrintCondition(Writer:TWriter);
begin
 WriteWideString(Writer, FPrintCondition);
end;

procedure TRpCommonComponent.ReadPrintCondition(Reader:TReader);
begin
 FPrintCondition:=ReadWideString(Reader);
end;

procedure TRpCommonComponent.WriteDoBeforePrint(Writer:TWriter);
begin
 WriteWideString(Writer, FDoBeforePrint);
end;

procedure TRpCommonComponent.ReadDoBeforePrint(Reader:TReader);
begin
 FDoBeforePrint:=ReadWideString(Reader);
end;

procedure TRpCommonComponent.WriteDoAfterPrint(Writer:TWriter);
begin
 WriteWideString(Writer, FDoAfterPrint);
end;

procedure TRpCommonComponent.ReadDoAfterPrint(Reader:TReader);
begin
 FDoAfterPrint:=ReadWideString(Reader);
end;

procedure TRpCommonComponent.AssertCanModify(const AReason:string);
var
 LReport:TComponent;
begin
 LReport:=GetReport;
 if LReport is TRpBaseReport then
  TRpBaseReport(LReport).AssertCanModify(AReason);
end;

procedure TRpCommonComponent.SetWidth(Value:TRpTwips);
begin
 AssertCanModify(ClassName+'.Width');
 if Value>MAX_ELEMENT_WIDTH then
  Value:=MAX_ELEMENT_WIDTH;
 if Value<0 then
  Value:=0;
 FWidth:=Value;
end;

procedure TRpCommonComponent.SetHeight(Value:TRpTwips);
begin
 AssertCanModify(ClassName+'.Height');
 if Value>MAX_ELEMENT_HEIGHT then
  Value:=MAX_ELEMENT_HEIGHT;
 if Value<0 then
  Value:=0;
 FHeight:=Value;
end;

function TRpCommonComponent.GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;
begin
 Result.X:=Width;
 Result.Y:=Height;
 LastExtent:=Result;
end;

function TRpCommonComponent.EvaluatePrintCondition:boolean;
var
 fevaluator:TRpEvaluator;
begin
 if Length(Trim(PrintCondition))<1 then
 begin
  Result:=true;
  exit;
 end;
 try
  fevaluator:=TRpBaseREport(GetReport).Evaluator;
  fevaluator.Expression:=PrintCondition;
  fevaluator.Evaluate;
  Result:=Boolean(fevaluator.EvalResult);
 except
  on E:Exception do
  begin
   Raise TRpReportException.Create(E.Message+':'+SRpSPrintCondition,self,SRpSPrintCondition);
  end;
 end;
end;


procedure TRpCommonComponent.DoPrint(adriver:TRpPrintDriver;aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);
begin
 // Executes OnBeforePrint
 if Assigned(FOnBeforePrint) then
 begin
  OnBeforePrint(Self);
 end;
 if newwidth>=0 then
  PrintWidth:=newwidth
 else
  PrintWidth:=Width;
 if newheight>=0 then
  PrintHeight:=newheight
 else
  PrintHeight:=Height;
 PartialPrint:=False;
end;

function TRpCommonPosComponent.GetAnnotation(): string;
var
 fevaluator: TRpEvaluator;
 newValue: Variant;
 svalue: string;
begin
  if Length(AnnotationExpression) = 0 then
   exit;
  Result:='';
  try
  fevaluator:=TRpBaseReport(GetReport).Evaluator;
  newValue:=fevaluator.EvaluateText(FAnnotationExpression);
  if  VarIsString(newValue) then
  begin
   svalue:=newValue;
   if Length(svalue) > 0 then
   begin
    Result:= svalue;
   end;
  end;
 except
  on E:Exception do
  begin
   Raise TRpReportException.Create(E.Message+':'+SRpSExpression+' '+Name,self,SRpSExpression);
  end;
 end;
end;

procedure TRpCommonPosComponent.SetPosX(Value:TRpTwips);
begin
 AssertCanModify(ClassName+'.PosX');
 FPosX:=Value;
end;

procedure TRpCommonPosComponent.SetPosY(Value:TRpTwips);
begin
 AssertCanModify(ClassName+'.PosY');
 FPosY:=Value;
end;

procedure TRpCommonPosComponent.SetAlign(Value:TRpPosAlign);
begin
 AssertCanModify(ClassName+'.Align');
 FAlign:=Value;
end;

procedure TRpCommonPosComponent.SetAnnotationExpression(const Value:string);
begin
 AssertCanModify(ClassName+'.AnnotationExpression');
 FAnnotationExpression:=Value;
end;


function TRpCommonPosComponent.GetParent:TRpCommonComponent;
var
 areport:TRpBaseReport;
 sec:TRpSection;
 subrep:TRpSubReport;
 i,j,k:integer;
begin
 Result:=nil;
 areport:=TRpBaseReport(GetReport);
 for i:=0 to areport.Subreports.Count-1 do
 begin
  subrep:=areport.Subreports.items[i].Subreport;
  for j:=0 to subrep.Sections.Count-1 do
  begin
   sec:=subrep.Sections.Items[j].Section;
   for k:=0 to sec.Components.Count-1 do
   begin
    if sec.Components.Items[k].Component=self then
    begin
     Result:=sec;
     break;
    end;
   end;
   if Assigned(Result) then
    break;
  end;
  if Assigned(Result) then
   break;
 end;
end;

procedure TRpCommonComponent.Print(adriver:TRpPrintDriver;
 aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);
var
 fevaluator:TRpEvaluator;
begin
 if Not EvaluatePrintCondition then
  exit;

 // Do Before print and doafter print
 if Length(FDoBeforePrint)>0 then
 begin
  try
   fevaluator:=TRpBaseREport(GetReport).Evaluator;
   fevaluator.Expression:=FDoBeforePrint;
   fevaluator.Evaluate;
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SRpSBeforePrint+' '+Name,self,SRpSBeforePrint);
   end;
  end;
 end;

 DoPrint(adriver,aposx,aposy,newwidth,newheight,metafile,MaxExtent,PartialPrint);

 if Length(FDoAfterPrint)>0 then
 begin
  try
   fevaluator:=TRpBaseREport(GetReport).Evaluator;
   fevaluator.Expression:=FDoAfterPrint;
   fevaluator.Evaluate;
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SRpSAfterPrint+' '+Name,self,SRpSAfterPrint);
   end;
  end;
 end;
end;

constructor TrpCOmmonList.Create(sec:TComponent);
begin
 inherited Create(TRpCommonListItem);
 FSection:=sec;
end;

procedure TRpCommonListItem.SetComponent(Value:TRpCommonComponent);
begin
 if Collection is TRpCommonList then
  TRpCommonList(Collection).AssertCanModify('section component');
 FComponent:=Value;
 Changed(False);
end;

function TRpCommonList.GetItem(Index:Integer):TRpCommonListItem;
begin
 Result:=TRpCommonListItem(inherited GetItem(index));
end;

procedure TRpCommonList.SetItem(index:integer;Value:TRpCommonListItem);
begin
 AssertCanModify('section component list');
 inherited SetItem(Index,Value);
end;

procedure TRpCommonList.AssertCanModify(const AReason:string);
begin
 if Assigned(FSection) and Assigned(FSection.Owner) and (FSection.Owner is TRpBaseReport) then
  TRpBaseReport(FSection.Owner).AssertCanModify(AReason);
end;


procedure TRpCommonListItem.Assign(Source:TPersistent);
begin
 if Source is TRpCommonListItem then
 begin
  FComponent:=TRpCommonListItem(Source).FComponent;
 end
 else
  inherited Assign(Source);
end;

function TRpCommonList.Add:TRpCommonListItem;
begin
 AssertCanModify('section component add');
 Result:=TRpCommonListItem(inherited Add);
end;

function TRpCommonList.Insert(index:integer):TRpCommonListItem;
begin
 AssertCanModify('section component insert');
 Result:=TRpCommonListItem(inherited Insert(index));
end;


function TRpCommonList.IndexOf(Value:TRpCommonComponent):integer;
var
 i:integer;
begin
 Result:=-1;
 i:=0;
 While i<count do
 begin
  if items[i].FComponent=Value then
  begin
   Result:=i;
   break;
  end;
  inc(i);
 end;
end;

constructor TRpGenTextComponent.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);

 FLFontName:='Helvetica';
 FWFontName:='Arial';
 FontSize:=10;
 FontRotation:=0;
 FontStyle:=0;
 FontColor:=0;
 FBackColor:=$FFFFFF;
 FTransparent:=true;
 FCutText:=false;
 FIsHtml:=false;
 FBidiModes:=TStringList.Create;
 FIsHtml:=false;
end;

destructor TRpGenTextComponent.Destroy;
begin
 FBidiModes.free;

 inherited Destroy;
end;

function TRpGenTextComponent.GetPrintAlignMent:integer;
begin
 // Inverse the alignment for BidiMode Full
 Result:=FAlignMent;
 if BidiMode=rpBidiFull then
 begin
  if (((FAlignMent AND AlignmentFlags_AlignLEFT)>0) or (FAlignMent=0)) then
   Result:=(Result AND (NOT (AlignmentFlags_AlignLEFT)) OR AlignmentFlags_AlignRight)
  else
   if (FAlignMent AND AlignmentFlags_AlignRight)>0 then
    Result:=(Result AND (NOT (AlignmentFlags_AlignRIGHT)) OR AlignmentFlags_AlignLEFT);
 end;
end;


function TRpGenTextComponent.GetRightToLeft:Boolean;
begin
 Result:=BidiMode<>rpBidiNo;
end;

function TRpGenTextComponent.GetBidiMode:TRpBidiMode;
var
 langindex:integer;
begin
 Result:=rpBidiNo;
 langindex:=TRpBaseReport(GetReport).Language+1;
 if langindex<0 then
  langindex:=0
 else if langindex>256 then
  langindex:=0;
 if BidiModes.Count>langindex then
 begin
  if BidiModes.Strings[langindex]='BidiPartial' then
   Result:=rpBidiPartial
  else
   if BidiModes.Strings[langindex]='BidiFull' then
    Result:=rpBidiFull;
 end;
end;

procedure TRpGenTextComponent.SetBidiMode(Value:TRpBidiMode);
var
 langindex:integer;
begin
 langindex:=TRpBaseReport(GetReport).Language+1;
 if langindex<0 then
  langindex:=0
 else if langindex>256 then
  langindex:=0;
 while (BidiModes.Count<=langindex) do
 begin
  BidiModes.Add('BidiNo');
 end;
 case Value of
  rpBidiNo:
   BidiModes.Strings[langindex]:='BidiNo';
  rpBidiPartial:
   BidiModes.Strings[langindex]:='BidiPartial';
  rpBidiFull:
   BidiModes.Strings[langindex]:='BidiFull';
 end;
end;

procedure TRpGenTextComponent.SetBidiModes(Value:TStrings);
begin
 FBidiModes.Assign(Value);
end;

function TRpCommonComponent.GetReport:TComponent;
begin
 Result:=nil;
 if (Owner is TRpBaseReport) then
 begin
  Result:=Owner;
  exit;
 end;
 if (Owner is TRpSection) then
 begin
  if (TRpSection(Owner).Owner is TRpBaseReport) then
  begin
   Result:=TRpSection(Owner).Owner;
   exit;
  end;
 end;
 if Assigned(Result) then
  Raise Exception.Create(SRpOnlyAReportOwner);
end;

procedure TRpCommonComponent.SubReportChanged(newstate:TRpReportChanged;newgroup:string='');
begin
 // Base class does nothing
end;




procedure TRpGenTextComponent.WriteWFontName(Writer:TWriter);
begin
 WriteWideString(Writer, FWFontName);
end;

procedure TRpGenTextComponent.WriteLFontName(Writer:TWriter);
begin
 WriteWideString(Writer, FLFontName);
end;



procedure TRpGenTextComponent.ReadLFontName(Reader:TReader);
begin
 FLFontName:=ReadWideString(Reader);
end;

procedure TRpGenTextComponent.ReadWFontName(Reader:TReader);
begin
 FWFontName:=ReadWideString(Reader);
end;

procedure TRpGenTextComponent.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('WFontName',ReadWFontName,WriteWFontName,True);
 Filer.DefineProperty('LFontName',ReadLFontName,WriteLFontName,True);
end;

{ TRpCommonComponent - IPropertiesItem }

procedure TRpCommonComponent.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify(ClassName+'.'+propName);
 if SameText(propName, 'Width') or SameText(propName, SRpSWidth) then
 begin
  Width := value;
  exit;
 end;
 if SameText(propName, 'Height') or SameText(propName, SRpSHeight) then
 begin
  Height := value;
  exit;
 end;
 if SameText(propName, 'PrintCondition') or SameText(propName, SRpSPrintCondition) then
 begin
  FPrintCondition := value;
  exit;
 end;
 if SameText(propName, 'DoBeforePrint') or SameText(propName, SRpSBeforePrint) then
 begin
  FDoBeforePrint := value;
  exit;
 end;
 if SameText(propName, 'DoAfterPrint') or SameText(propName, SRpSAfterPrint) then
 begin
  FDoAfterPrint := value;
  exit;
 end;
 if SameText(propName, 'Visible') then
 begin
  FVisible := value;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

function TRpCommonComponent.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'Width') or SameText(propName, SRpSWidth) then
 begin
  Result := FWidth;
  exit;
 end;
 if SameText(propName, 'Height') or SameText(propName, SRpSHeight) then
 begin
  Result := FHeight;
  exit;
 end;
 if SameText(propName, 'PrintCondition') or SameText(propName, SRpSPrintCondition) then
 begin
  Result := FPrintCondition;
  exit;
 end;
 if SameText(propName, 'DoBeforePrint') or SameText(propName, SRpSBeforePrint) then
 begin
  Result := FDoBeforePrint;
  exit;
 end;
 if SameText(propName, 'DoAfterPrint') or SameText(propName, SRpSAfterPrint) then
 begin
  Result := FDoAfterPrint;
  exit;
 end;
 if SameText(propName, 'Visible') then
 begin
  Result := FVisible;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

{ TRpCommonPosComponent - IPropertiesItem }

procedure TRpCommonPosComponent.SetItemProperty(const propName: string; const value: Variant);
begin
 if SameText(propName, 'PosX') or SameText(propName, SRpSLeft) then
 begin
  SetPosX(value);
  exit;
 end;
 if SameText(propName, 'PosY') or SameText(propName, SRpSTop) then
 begin
  SetPosY(value);
  exit;
 end;
 if SameText(propName, 'Align') or SameText(propName, SRPAlign) then
 begin
  SetAlign(TRpPosAlign(Integer(value)));
  exit;
 end;
 if SameText(propName, 'AnnotationExpression') or SameText(propName, SRpSAnnotation) then
 begin
  SetAnnotationExpression(value);
  exit;
 end;
 inherited;
end;

function TRpCommonPosComponent.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'PosX') or SameText(propName, SRpSLeft) then
 begin
  Result := FPosX;
  exit;
 end;
 if SameText(propName, 'PosY') or SameText(propName, SRpSTop) then
 begin
  Result := FPosY;
  exit;
 end;
 if SameText(propName, 'Align') or SameText(propName, SRPAlign) then
 begin
  Result := Integer(FAlign);
  exit;
 end;
 if SameText(propName, 'AnnotationExpression') or SameText(propName, SRpSAnnotation) then
 begin
  Result := FAnnotationExpression;
  exit;
 end;
 Result := inherited GetItemProperty(propName);
end;

{ TRpGenTextComponent - IPropertiesItem }

procedure TRpGenTextComponent.SetFontSize(Value:smallint);
begin
 FFontSize:=Value;
 FFontSizeHundredths:=0;
end;

procedure TRpGenTextComponent.SetFontSizeHundredths(Value:smallint);
begin
 FFontSizeHundredths:=RpFontSizeHundredths(Value);
end;

function TRpGenTextComponent.GetFontSizeDecimal:double;
begin
 Result:=RpJoinFontSize(FFontSize,FFontSizeHundredths);
end;

procedure TRpGenTextComponent.SetFontSizeDecimal(Value:double);
begin
 RpSplitFontSize(Value,FFontSize,FFontSizeHundredths);
end;

procedure TRpGenTextComponent.SetItemProperty(const propName: string; const value: Variant);
begin
 if SameText(propName, 'WFontName') or SameText(propName, SRpSWFontName) then
 begin
  FWFontName := value;
  exit;
 end;
 if SameText(propName, 'LFontName') or SameText(propName, SRpSLFontName) then
 begin
  FLFontName := value;
  exit;
 end;
 if SameText(propName, 'FontSize') or SameText(propName, SRpSFontSize) then
 begin
  FontSizeDecimal := value;
  exit;
 end;
 if SameText(propName, 'FontColor') or SameText(propName, SRpSFontColor) then
 begin
  FFontColor := value;
  exit;
 end;
 if SameText(propName, 'FontStyle') or SameText(propName, SRpSFontStyle) then
 begin
  FFontStyle := value;
  exit;
 end;
 if SameText(propName, 'BackColor') or SameText(propName, SRpSBackColor) then
 begin
  FBackColor := value;
  exit;
 end;
 if SameText(propName, 'Transparent') or SameText(propName, SRpSTransparent) then
 begin
  FTransparent := value;
  exit;
 end;
 if SameText(propName, 'CutText') or SameText(propName, SRpSCutText) then
 begin
  FCutText := value;
  exit;
 end;
 if SameText(propName, 'WordWrap') or SameText(propName, SRpSWordWrap) then
 begin
  FWordWrap := value;
  exit;
 end;
 if SameText(propName, 'WordBreak') then
 begin
  FWordBreak := value;
  exit;
 end;
 if SameText(propName, 'SingleLine') or SameText(propName, SRpSSingleLine) then
 begin
  FSingleLine := value;
  exit;
 end;
 if SameText(propName, 'Alignment') or SameText(propName, SRpSAlignment) then
 begin
  FAlignment := value;
  exit;
 end;
 if SameText(propName, 'VAlignment') or SameText(propName, SRpSVAlignment) then
 begin
  FVAlignment := value;
  exit;
 end;
 if SameText(propName, 'FontRotation') or SameText(propName, SRpSFontRotation) then
 begin
  FFontRotation := value;
  exit;
 end;
 if SameText(propName, 'Type1Font') or SameText(propName, SRpSType1Font) then
 begin
  FType1Font := TRpType1Font(Integer(value));
  exit;
 end;
 if SameText(propName, 'PrintStep') or SameText(propName, SRpSFontStep) then
 begin
  FPrintStep := TRpSelectFontStep(Integer(value));
  exit;
 end;
 if SameText(propName, 'InterLine') then
 begin
  FInterLine := value;
  exit;
 end;
 if SameText(propName, 'MultiPage') then
 begin
  FMultiPage := value;
  exit;
 end;
 if SameText(propName, 'RightToLeft') then
 begin
  if value then
   SetBidiMode(rpBidiPartial)
  else
   SetBidiMode(rpBidiNo);
  exit;
 end;
 // All languages (BidiNo/BidiPartial/BidiFull per line); RightToLeft only
 // covers the current language and cannot express BidiFull
 if SameText(propName, 'BidiModes') then
 begin
  FBidiModes.Text := value;
  exit;
 end;
 if SameText(propName, 'IsHtml') then
 begin
  FIsHtml := value;
  exit;
 end;
 inherited;
end;

function TRpGenTextComponent.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'WFontName') or SameText(propName, SRpSWFontName) then
 begin
  Result := FWFontName;
  exit;
 end;
 if SameText(propName, 'LFontName') or SameText(propName, SRpSLFontName) then
 begin
  Result := FLFontName;
  exit;
 end;
 if SameText(propName, 'FontSize') or SameText(propName, SRpSFontSize) then
 begin
  // An integer as always, or a number when it has decimals
  if FFontSizeHundredths=0 then
   Result := FFontSize
  else
   Result := FontSizeDecimal;
  exit;
 end;
 if SameText(propName, 'FontColor') or SameText(propName, SRpSFontColor) then
 begin
  Result := FFontColor;
  exit;
 end;
 if SameText(propName, 'FontStyle') or SameText(propName, SRpSFontStyle) then
 begin
  Result := FFontStyle;
  exit;
 end;
 if SameText(propName, 'BackColor') or SameText(propName, SRpSBackColor) then
 begin
  Result := FBackColor;
  exit;
 end;
 if SameText(propName, 'Transparent') or SameText(propName, SRpSTransparent) then
 begin
  Result := FTransparent;
  exit;
 end;
 if SameText(propName, 'CutText') or SameText(propName, SRpSCutText) then
 begin
  Result := FCutText;
  exit;
 end;
 if SameText(propName, 'WordWrap') or SameText(propName, SRpSWordWrap) then
 begin
  Result := FWordWrap;
  exit;
 end;
 if SameText(propName, 'WordBreak') then
 begin
  Result := FWordBreak;
  exit;
 end;
 if SameText(propName, 'SingleLine') or SameText(propName, SRpSSingleLine) then
 begin
  Result := FSingleLine;
  exit;
 end;
 if SameText(propName, 'Alignment') or SameText(propName, SRpSAlignment) then
 begin
  Result := FAlignment;
  exit;
 end;
 if SameText(propName, 'VAlignment') or SameText(propName, SRpSVAlignment) then
 begin
  Result := FVAlignment;
  exit;
 end;
 if SameText(propName, 'FontRotation') or SameText(propName, SRpSFontRotation) then
 begin
  Result := FFontRotation;
  exit;
 end;
 if SameText(propName, 'Type1Font') or SameText(propName, SRpSType1Font) then
 begin
  Result := Integer(FType1Font);
  exit;
 end;
 if SameText(propName, 'PrintStep') or SameText(propName, SRpSFontStep) then
 begin
  Result := Integer(FPrintStep);
  exit;
 end;
 if SameText(propName, 'InterLine') then
 begin
  Result := FInterLine;
  exit;
 end;
 if SameText(propName, 'MultiPage') then
 begin
  Result := FMultiPage;
  exit;
 end;
 if SameText(propName, 'RightToLeft') then
 begin
  Result := GetRightToLeft;
  exit;
 end;
 if SameText(propName, 'BidiModes') then
 begin
  Result := FBidiModes.Text;
  exit;
 end;
 if SameText(propName, 'IsHtml') then
 begin
  Result := FIsHtml;
  exit;
 end;
 Result := inherited GetItemProperty(propName);
end;

// The {{expression}} and {{{expression}}} of an HTML text replaced with their
// results. Between two braces the result is a text, printed as it is; between three
// it is HTML. The expression can be written as an HTML editor saves it (&gt; for >).
// One that can not be evaluated is left as it was, and the results are not
// evaluated again
function TRpGenTextComponent.EvaluateHtmlExpressions(const text: WideString): WideString;
var
  fevaluator: TRpEvaluator;
  pos, startPos, firstPos, endPos: Integer;
  closeMark, value: WideString;
  isHtmlValue: Boolean;
  evalResult: Variant;

  function FindMark(const AMark: WideString; AFrom: Integer): Integer;
  begin
{$IFDEF FPC}
    // FPC: a plain literal picks the AnsiString PosEx, which converts the
    // text to UTF-8 and returns byte positions; Copy counts characters
    Result := PosEx(UnicodeString(AMark), UnicodeString(text), AFrom);
{$ELSE}
    Result := PosEx(AMark, text, AFrom);
{$ENDIF}
  end;

begin
  Result := '';
  if Length(text) = 0 then
    exit;
  fevaluator := TRpBaseReport(GetReport).Evaluator;
  if not Assigned(fevaluator) then
  begin
    Result := text;
    exit;
  end;
  pos := 1;
  while pos <= Length(text) do
  begin
    startPos := FindMark('{{', pos);
    if startPos = 0 then
      Break;
    isHtmlValue := Copy(text, startPos + 2, 1) = '{';
    if isHtmlValue then
      closeMark := '}}}'
    else
      closeMark := '}}';
    firstPos := startPos + Length(closeMark);
    endPos := FindMark(closeMark, firstPos);
    if isHtmlValue and (FindMark('{{', firstPos) > 0) and (FindMark('{{', firstPos) < endPos) then
      endPos := 0; // The end of another one
    if endPos = 0 then
    begin
      if not isHtmlValue then
        Break;
      // Without its end it is text, but another one can follow
      Result := Result + Copy(text, pos, firstPos - pos);
      pos := firstPos;
      Continue;
    end;
    // Append text before {{
    Result := Result + Copy(text, pos, startPos - pos);
    pos := endPos + Length(closeMark);
    // Extract and evaluate expression
    try
      evalResult := fevaluator.EvaluateText(Trim(DecodeHtmlExpression(
        Copy(text, firstPos, endPos - firstPos))));
      value := '';
      if not VarIsNull(evalResult) then
        value := WideString(evalResult);
      if not isHtmlValue then
        value := EncodeHtmlValue(value);
    except
      // On error, keep the original placeholder
      value := Copy(text, startPos, pos - startPos);
    end;
    Result := Result + value;
  end;
  Result := Result + Copy(text, pos, Length(text) - pos + 1);
end;


end.
