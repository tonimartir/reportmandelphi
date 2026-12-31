{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rplabelitem                                     }
{       TRpLabel printable component constant text      }
{       TRpExpression printable expression              }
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


unit rplabelitem;

interface


{$I rpconf.inc}

uses Sysutils,Classes,rptypes,rpprintitem,rpmdconsts,
 rpmetafile,rpeval,rpparams,
{$IFDEF MSWINDOWS}
 windows,
{$ENDIF}
{$IFDEF USEVARIANTS}
  Variants,Types,
{$ENDIF}
 rptypeval;

const
 AlignmentFlags_SingleLine=64;

type
 TRpLabel=class(TRpGenTextComponent)
  private
   FAllText:TStrings;
   FAllStrings:TRpWideStrings;
   FWideText:WideString;
   procedure SetText(Value:WideString);
   function GetText:WideString;
   procedure SetAllText(Value:TStrings);
   procedure WriteWideText(Writer:TWriter);
   procedure ReadWideText(Reader:TReader);
   function GetTextObject:TRpTextObject;
  protected
   procedure DefineProperties(Filer:TFiler);override;
   procedure DoPrint(adriver:TRpPrintDriver;
    aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);override;
   procedure Loaded;override;
  public
   procedure UpdateWideText;
   procedure UpdateAllStrings;
   function GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;override;
   property AllStrings:TRpWideStrings read FAllStrings write FAllStrings;
   constructor Create(AOwner:TComponent);override;
   property Text:widestring read GetText write SetText;
   destructor Destroy;override;
   property WideText:WideString read FWideText write FWideText;
   procedure SetItemProperty(const propName: string; const value: Variant); override;
   function GetItemProperty(const propName: string): Variant; override;
  published
   // Compatibility with RC1,RC2
   property AllText:TStrings read FAllText write SetAllText;
  end;

 TIdenRpExpression=class;

 TRpExpression=class(TRpGenTextComponent)
  private
   FExpression:widestring;
   FGroupName:string;
   FAggregate:TRpAggregate;
   FAgType:TRpAggregateType;
   FIdentifier:string;
   FAutoExpand:Boolean;
   FAutoContract:Boolean;
   FDisplayFormat:Widestring;
   FExportDisplayFormat:Widestring;
   FDataType:TRpParamType;
   FValue:Variant;
   FExportValue:Variant;
   FSumValue:Variant;
   FDataCount:integeR;
   FUpdated:boolean;
   FAgIniValue:widestring;
   FValues:array of Double;
   FPrintOnlyOne:boolean;
   FIdenExpression:TIdenRpExpression;
   FOldString:widestring;
   FPrintNulls:boolean;
   FIsPartial:Boolean;
   FPartialPos:Integer;
  FHtmlPartialText:WideString;
   FExportExpression:WideString;
   FExportLine:Integer;
   FExportPosition:Integer;
   FExportSize:Integer;
   FExportDoNewLine:Boolean;
   FIsPageCount:Boolean;
   FIsGroupPageCount:Boolean;
   forcedpartial:boolean;
  function TrySplitHtmlForMultipage(adriver:TRpPrintDriver;const TextObj:TRpTextObject;
   MaxExtent:TPoint;out CurrentHtml,RemainingHtml:WideString):Boolean;
   procedure SetIdentifier(Value:string);
   procedure Evaluate;
   procedure WriteExpression(Writer:TWriter);
   procedure ReadExpression(Reader:TReader);
   procedure WriteDispFormat(Writer:TWriter);
   procedure ReadDispFormat(Reader:TReader);
   procedure WriteExpDispFormat(Writer:TWriter);
   procedure ReadExpDispFormat(Reader:TReader);
   procedure WriteExpExpression(Writer:TWriter);
   procedure ReadExpExpression(Reader:TReader);
   procedure WriteAgIniValue(Writer:TWriter);
   procedure ReadAgIniValue(Reader:TReader);
   procedure SetExpression(avalue:WideString);
   procedure UpdateIsPageCount;
  protected
   procedure DefineProperties(Filer:TFiler);override;
   procedure DoPrint(adriver:TRpPrintDriver;aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);override;
   procedure Loaded;override;
  public
   LastMetaIndex:integer;
   constructor Create(AOwner:TComponent);override;
   procedure SubReportChanged(newstate:TRpReportChanged;newgroup:string='');override;
   function GetTextObject:TRpTextObject;
   function GetText:widestring;
   property IdenExpression:TIdenRpExpression read FIdenExpression;
   function GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;override;
   property Expression:widestring read FExpression write SetExpression;
   property AgIniValue:widestring read FAgIniValue write FAgIniValue;
   property IsPartial:Boolean read FIsPartial;
   //
   property ExportExpression:widestring read FExportExpression write FExportExpression;
   property IsGroupPageCount:Boolean read FIsGroupPageCount write FIsGroupPageCount;
   procedure SetItemProperty(const propName: string; const value: Variant); override;
   function GetItemProperty(const propName: string): Variant; override;
  published
   property DataType:TRpParamType read FDataType write FDataType default rpParamUnknown;
   property DisplayFormat:Widestring read FDisplayformat write FDisplayFormat;
   property Identifier:string read FIdentifier write SetIdentifier;
   property Aggregate:TRpAggregate read FAggregate write FAggregate
    default rpagNone;
   property GroupName:string read FGroupName write FGroupName;
   property AgType:TRpAggregateType read FAgType write FAgType
    default rpAgSum;
   property AutoExpand:Boolean read FAutoExpand write FAutoExpand;
   property AutoContract:Boolean read FAutoContract write FAutoContract;
   property PrintOnlyOne:Boolean read FPrintOnlyOne write FPrintOnlyOne
    default false;
   property PrintNulls:Boolean read FPrintNulls write FPrintNulls default true;
   //
   property ExportDisplayFormat:Widestring read FExportDisplayformat write FExportDisplayFormat;
   property ExportLine:Integer read FExportLine write FExportLine default 0;
   property ExportPosition:Integer read FExportPosition write FExportPosition default 1;
   property ExportSize:Integer read FExportSize write FExportSize default 20;
   property ExportDoNewLine:Boolean read FExportDoNewLine write FExportDoNewLine;
  end;

  TIdenRpExpression=class(TIdenFunction)
  private
   FExpreitem:TRpExpression;
  protected
   function GetRpValue:TRpValue;override;
  public
  end;


implementation


uses rpbasereport,Math,rphtmlparser;

function CloneHtmlSegment(Segment:THtmlSegment):THtmlSegment;
begin
 Result:=Segment.CloneWithText(Segment.Text);
end;

function GetTotalPlainTextLength(Segments:THtmlSegmentList):Integer;
var
 Segment:THtmlSegment;
begin
 Result:=0;
 for Segment in Segments do
  Inc(Result,Length(Segment.Text));
end;

procedure SplitHtmlSegments(Segments:THtmlSegmentList;VisibleLength:Integer;
 CurrentSegments,RemainingSegments:THtmlSegmentList);
var
 Segment,CurrentSegment,NextSegment:THtmlSegment;
 RunText:WideString;
 RemainingVisibleLength:Integer;
begin
 RemainingVisibleLength:=VisibleLength;
 for Segment in Segments do
 begin
  RunText:=Segment.Text;
  if RemainingVisibleLength<=0 then
  begin
   if Length(RunText)>0 then
    RemainingSegments.Add(CloneHtmlSegment(Segment));
   continue;
  end;

  if Length(RunText)<=RemainingVisibleLength then
  begin
   if Length(RunText)>0 then
    CurrentSegments.Add(CloneHtmlSegment(Segment));
   RemainingVisibleLength:=RemainingVisibleLength-Length(RunText);
   continue;
  end;

  CurrentSegment:=CloneHtmlSegment(Segment);
  CurrentSegment.Text:=Copy(RunText,1,RemainingVisibleLength);
  CurrentSegments.Add(CurrentSegment);

  NextSegment:=CloneHtmlSegment(Segment);
  NextSegment.Text:=Copy(RunText,RemainingVisibleLength+1,Length(RunText));
  RemainingSegments.Add(NextSegment);
  RemainingVisibleLength:=0;
 end;
end;

procedure SkipLeadingPartialWhitespace(Segments:THtmlSegmentList);
var
 Index:Integer;
 Segment:THtmlSegment;
 FirstChar:WideChar;
begin
 for Index:=0 to Segments.Count-1 do
 begin
  Segment:=Segments[Index];
  if Length(Segment.Text)=0 then
   continue;

  FirstChar:=Segment.Text[1];
  if (FirstChar=' ') or (FirstChar=#10) then
  begin
   Segment.Text:=Copy(Segment.Text,2,Length(Segment.Text));
   if Length(Segment.Text)=0 then
    Segments.Delete(Index);
  end;
  break;
 end;
end;

function HasPrintableHtmlContent(Segments:THtmlSegmentList):Boolean;
var
 Segment:THtmlSegment;
 Index:Integer;
 Character:WideChar;
begin
 Result:=False;
 for Segment in Segments do
 begin
  for Index:=1 to Length(Segment.Text) do
  begin
   Character:=Segment.Text[Index];
   if not CharInSet(Character,[#9,#10,#11,#12,#13,' ',#160]) then
   begin
    Result:=True;
    exit;
   end;
  end;
 end;
end;

function EncodeHtmlText(const Text:WideString):WideString;
var
 Index:Integer;
 Character:WideChar;
begin
 Result:='';
 for Index:=1 to Length(Text) do
 begin
  Character:=Text[Index];
  case Character of
   '&': Result:=Result+'&amp;';
   '<': Result:=Result+'&lt;';
   '>': Result:=Result+'&gt;';
   '"': Result:=Result+'&quot;';
   #13: ;
   #10: Result:=Result+'<br>';
   WideChar($00A0): Result:=Result+'&nbsp;';
  else
   Result:=Result+Character;
  end;
 end;
end;

function EncodeHtmlAttribute(const Value:WideString):WideString;
begin
 Result:=StringReplace(Value,'&','&amp;',[rfReplaceAll]);
 Result:=StringReplace(Result,'"','&quot;',[rfReplaceAll]);
 Result:=StringReplace(Result,'<','&lt;',[rfReplaceAll]);
 Result:=StringReplace(Result,'>','&gt;',[rfReplaceAll]);
end;

function HtmlSegmentToTextStyle(Segment:THtmlSegment):WideString;
begin
 Result:='';
 if Segment.HasFontSize then
  Result:='font-size:'+StringReplace(FormatFloat('0.##',Segment.FontSize),',','.',[rfReplaceAll])+'pt';
end;

function HtmlOfSegments(Segments:THtmlSegmentList):WideString;
var
 Segment:THtmlSegment;
 HtmlSegment,StyleText:WideString;
 ColorValue:Longint;
begin
 Result:='';
 for Segment in Segments do
 begin
  if Length(Segment.Text)=0 then
   continue;

  HtmlSegment:=EncodeHtmlText(Segment.Text);
  if Length(HtmlSegment)=0 then
   continue;

  if Segment.HasColor then
  begin
   ColorValue:=Longint(Segment.Color);
   HtmlSegment:='<font color="#'
    +IntToHex(ColorValue and $FF,2)
    +IntToHex((ColorValue shr 8) and $FF,2)
    +IntToHex((ColorValue shr 16) and $FF,2)+'">'
    +HtmlSegment+'</font>';
  end;

  if Segment.HasBackColor then
   HtmlSegment:='<span style="background-color:'+HtmlColorText(Segment.BackColor)+'">'+HtmlSegment+'</span>';

  StyleText:=HtmlSegmentToTextStyle(Segment);
  if Length(StyleText)>0 then
   HtmlSegment:='<span style="'+StyleText+'">'+HtmlSegment+'</span>';

  if Length(Segment.FontFamily)>0 then
   HtmlSegment:='<font face="'+EncodeHtmlAttribute(Segment.FontFamily)+'">'+HtmlSegment+'</font>';

  if hsStrikeOut in Segment.Styles then
   HtmlSegment:='<strike>'+HtmlSegment+'</strike>';
  if hsUnderline in Segment.Styles then
   HtmlSegment:='<u>'+HtmlSegment+'</u>';
  if hsItalic in Segment.Styles then
   HtmlSegment:='<i>'+HtmlSegment+'</i>';
  if hsBold in Segment.Styles then
   HtmlSegment:='<b>'+HtmlSegment+'</b>';

  Result:=Result+HtmlSegment;
 end;
end;

// The segments as HTML again. The lines of the paragraphs with an alignment go in
// a block that says it, whose end is the line feed of its last line
function BuildHtmlFromSegments(Segments:THtmlSegmentList):WideString;
var
 Block:THtmlSegmentList;
 Segment,Part:THtmlSegment;
 Align:TRpTextAlign;
 LineStart:Boolean;
 Index,First:Integer;

 procedure AddPart(Last:Integer);
 begin
  if Last>=First then
  begin
   Part:=Segment.CloneWithText(Copy(Segment.Text,First,Last-First+1));
   Block.Add(Part);
  end;
 end;

 procedure FlushBlock;
 begin
  if Block.Count=0 then
   exit;
  if Align=rtaNone then
   Result:=Result+HtmlOfSegments(Block)
  else
  begin
   Part:=Block[Block.Count-1];
   if Copy(Part.Text,Length(Part.Text),1)=#10 then
    Part.Text:=Copy(Part.Text,1,Length(Part.Text)-1);
   if Copy(Part.Text,Length(Part.Text),1)=#13 then
    Part.Text:=Copy(Part.Text,1,Length(Part.Text)-1);
   Result:=Result+'<div style="text-align:'+HtmlAlignText(Align)+'">'+HtmlOfSegments(Block)+'</div>';
  end;
  Block.Clear;
 end;

begin
 Result:='';
 Align:=rtaNone;
 LineStart:=True;
 Block:=THtmlSegmentList.Create(True);
 try
  for Segment in Segments do
  begin
   First:=1;
   for Index:=1 to Length(Segment.Text) do
   begin
    if LineStart and (Segment.Align<>Align) then
    begin
     AddPart(Index-1);
     First:=Index;
     FlushBlock;
     Align:=Segment.Align;
    end;
    LineStart:=Segment.Text[Index]=#10;
   end;
   AddPart(Length(Segment.Text));
  end;
  FlushBlock;
 finally
  Block.Free;
 end;
end;

function TIdenRpExpression.GeTRpValue:TRpValue;
begin
 if Not Assigned(FExpreItem) then
  Raise Exception.Create(SRpErrorIdenExpression);
 FExpreitem.Evaluate;
 Result:=FExpreitem.FValue;
end;

constructor TRpLabel.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);

 Height:=275;
 Width:=1440;
 FAllText:=TStringList.Create;
 FAllStrings:=TRpWideStrings.Create;
end;

destructor TRpLabel.Destroy;
begin
 FAllText.free;
 FAllStrings.Free;
 inherited destroy;
end;



procedure TRpLabel.SetText(Value:WideString);
var
 langindex:integer;
 acopy:WideString;
begin
 AssertCanModify(ClassName+'.Text');
 langindex:=TRpBaseReport(GetReport).Language+1;
 if langindex<0 then
  langindex:=0
 else if langindex>256 then
  langindex:=0;
 acopy:='';
 if FAllStrings.Count>0 then
  acopy:=FAllStrings.Strings[0];
 while ((FAllStrings.Count-1)<langindex) do
 begin
  FAllStrings.Add(acopy);
 end;
 FAllStrings.Strings[langindex]:=Value;
 UpdateWideText;
end;


function TRpLabel.GetText:WideString;
var
 langindex:integer;
 acopy:WideString;
begin
 langindex:=TRpBaseReport(GetReport).Language+1;
 if langindex<0 then
  langindex:=0
 else if langindex>256 then
  langindex:=0;
 acopy:='';
 if FAllStrings.Count>0 then
  acopy:=FAllStrings.Strings[0];
 if FAllStrings.Count>langindex then
  Result:=FAllStrings.Strings[langindex]
 else
  Result:=acopy;
end;

procedure TRpLabel.SetAllText(Value:TStrings);
var
 i:integer;
begin
 FAllText.Assign(Value);
 if FAllText.Count>0 then
 begin
  FAllStrings.Clear;
  for i:=0 to FAllText.Count-1 do
  begin
   FAllStrings.Add(FAllText.Strings[i]);
  end;
  FAllText.Clear;
  UpdateWideText;
 end
end;



procedure TRpLabel.Loaded;
var
 i:integer;
begin
 inherited Loaded;
 if FAllText.Count>0 then
 begin
  FAllStrings.Clear;
  for i:=0 to FAllText.Count-1 do
  begin
   FAllStrings.Add(FAllText.Strings[i]);
  end;
  FAllText.Clear;
  UpdateWideText;
 end
 else
  UpdateAllStrings;
end;


procedure TRpLabel.UpdateWideText;
var
 i:integer;
begin
 FWideText:='';
 for i:=0 to FAllStrings.Count-1 do
 begin
  FWideText:=FWideText+FAllStrings.Strings[i];
  if i<FAllStrings.Count-1 then
   FWideText:=FWideText+WideChar(chr(10));
 end;
end;

procedure TRpLabel.UpdateAllStrings;
var
 i:integer;
 tempwide:WideString;
 alength:integer;
begin
 FAllStrings.Clear;
 i:=1;
 tempwide:='';
 alength:=Length(FWideText);
 while i<=alength do
 begin
  if FWideText[i]=WideChar(chr(10)) then
  begin
   FAllStrings.Add(tempwide);
   tempwide:='';
  end
  else
  // The .Net engine separates the languages with CR LF: that CR is not part of the text
  if (FWideText[i]<>WideChar(chr(13))) or (i=alength) or (FWideText[i+1]<>WideChar(chr(10))) then
   tempwide:=tempwide+FWideText[i];
  inc(i);
 end;
 // A text that ends with the separator has an empty last language (UpdateWideText writes it so)
 if (Length(tempwide)>0) or ((alength>0) and (FWideText[alength]=WideChar(chr(10)))) then
  FAllStrings.Add(tempwide);
end;


constructor TRpExpression.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);
 FPrintNulls:=true;
 Height:=275;
 FAgIniValue:='0';
 Width:=1440;
 FIdenExpression:=TIdenRpExpression.Create(Self);
 FIdenExpression.FExpreitem:=Self;
 FDataType:=rpParamUnknown;
 FExportLine:=0;
 FExportSize:=20;
 FExportSize:=1;
 FExportDoNewLine:=false;
 FExportDisplayFormat:='';
 FIsPageCount:=false;
 FIsGroupPageCount:=false;
 FExportValue:=Null;
end;

procedure TRpLabel.DoPrint(adriver:TRpPrintDriver;aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);
var
 aalign:integer;
 aTextObj:TRpTextObject;
 apage: TRpMetaFilePage;
begin
 inherited DoPrint(adriver,aposx,aposy,newwidth,newheight,metafile,MaxExtent,PartialPrint);
 apage:=metafile.Pages[metafile.CurrentPage];
 if IsHtml then
  aTextObj.Text:=EvaluateHtmlExpressions(Text)
 else
  aTextObj.Text:=Text;
 aTextObj.LFontName:=LFontName;
 aTextObj.WFontName:=WFontName;
 aTextObj.FontSize:=FontSizeDecimal;
 aTextObj.FontRotation:=FontRotation;
 aTextObj.FontStyle:=FontStyle;
 aTextObj.FontColor:=FontColor;
 aTextObj.Type1Font:=integer(Type1Font);
 aTextObj.CutText:=CutText;
 aTextObj.WordWrap:=WordWrap;
 aTextObj.RightToLeft:=RightToLeft;
 aTextObj.PrintStep:=PrintStep;
 aTextObj.IsHtml:=IsHtml;
 aalign:=PrintAlignment or VAlignment;
 if SingleLine then
  aalign:=aalign or AlignmentFlags_SingleLine;
 aTextObj.Alignment:=aalign;
 atextObj.Annotation := GetAnnotation;


 apage.NewTextObject(aposy,
  aposx,Printwidth,Printheight,aTextObj,BackColor,Transparent);
end;


procedure TRpExpression.SetIdentifier(Value:string);
var
 fidens:TStringList;
 index:integer;
begin
 if (csloading in componentstate) then
 begin
  FIdentifier:=Value;
  exit;
 end;
 // Check if the identifier is used
 Value:=UpperCase(Trim(Value));
 if Value=FIdentifier then
  exit;
 fidens:=TRpBaseReport(GetReport).Identifiers;
 index:=fidens.IndexOf(Value);
 if index>=0 then
  Raise Exception.Create(SRpIdentifierAlreadyExists);
 // Erases previous identifier
 index:=fidens.IndexOf(FIdentifier);
 if index>=0 then
  fidens.Delete(index);
 FIdentifier:=Value;
 if Length(FIdentifier)>0 then
 begin
  fidens.AddObject(FIdentifier,self);
 end;
end;

procedure TRpExpression.Evaluate;
var
 fevaluator:TRpEvaluator;
begin
 if FUpdated then
  exit;
 try
  fevaluator:=TRpBaseReport(GetReport).Evaluator;
//  fevaluator.Expression:=FExpression;
//  fevaluator.Evaluate;
//  FValue:=fevaluator.EvalResult;
  FValue:=fevaluator.EvaluateText(FExpression);
  FUpdated:=true;
 except
  on E:Exception do
  begin
   Raise TRpReportException.Create(E.Message+':'+SRpSExpression+' '+Name,self,SRpSExpression);
  end;
 end;
 FExportValue:=Null;
 if Length(FExportExpression)>0 then
 begin
  try
   fevaluator:=TRpBaseReport(GetReport).Evaluator;
   FExportValue:=fevaluator.EvaluateText(FExportExpression);
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SRpSExportExpression+' '+Name,self,SRpSExportExpression);
   end;
  end;
 end
 else
 begin
  FExportValue:=Null;
 end;
end;

function TRpExpression.GetText:widestring;
var
 expre:WideString;
begin
 expre:=Trim(Expression);
 if Length(expre)<1 then
 begin
  Result:='';
  exit;
 end;
 // Is Total pages variable?
 if (FIsPageCount or FIsGroupPageCount) then
 begin
  // 20 spaces
  Result:='                    ';
 end
 else
 begin
  Evaluate;
  try
   Result:=FormatVariant(displayformat,FValue,FDataType,FPrintNulls);
   if IsHtml then
    Result:=EvaluateHtmlExpressions(Result);
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SRpSDisplayFormat+' '+Name,self,SRpSDisplayFormat);
   end;
  end;
  if IsHtml and FIsPartial and (Length(FHtmlPartialText)>0) then
  begin
   Result:=FHtmlPartialText;
   exit;
  end;
  if FIsPartial then
  begin
   // Skip one space if necessary. Guard the index: if the evaluated text is
   // shorter on a later pass (e.g. two-pass / total-pages substitution),
   // FPartialPos may exceed Length(Result) -> ERangeError under {$R+}.
   if (FPartialPos>=1) and (FPartialPos<=Length(Result)) and
      ((Result[FPartialPos]=Widechar(' ')) or (Result[FPartialPos]=chr(10))) then
    FPartialPos:=FPartialPos+1;
   Result:=Copy(Result,FPartialPos,Length(Result));
  end;
 end;
end;

procedure TRpExpression.DoPrint(adriver:TRpPrintDriver;aposx,aposy,newwidth,newheight:integer;metafile:TRpMetafileReport;
    MaxExtent:TPoint;var PartialPrint:Boolean);
var
 expre:WideString;
 Textobj:TRpTextObject;
 newposition:Integer;
 avalue:WideString;
 CurrentHtml,RemainingHtml:WideString;
begin
 inherited DoPrint(adriver,aposx,aposy,newwidth,newheight,metafile,MaxExtent,PartialPrint);
 LastMetaIndex:=-1;
 expre:=Trim(Expression);
 Textobj:=GetTextObject;
 if PrintOnlyOne then
 begin
  if FOldString=Textobj.Text then
   exit;
  FOldString:=Textobj.Text;
 end;
 if (MultiPage or forcedpartial) then
 begin
  maxextent.X:=PrintWidth;
  if IsHtml then
  begin
   if not TrySplitHtmlForMultipage(adriver,TextObj,MaxExtent,CurrentHtml,RemainingHtml) then
   begin
    CurrentHtml:=TextObj.Text;
    RemainingHtml:='';
   end;

   TextObj.Text:=CurrentHtml;
   if Length(RemainingHtml)>0 then
   begin
    FIsPartial:=true;
    PartialPrint:=true;
    FHtmlPartialText:=RemainingHtml;
   end
   else
   begin
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
   end;
  end
  else
  begin
   FHtmlPartialText:='';
   newposition:=CalcTextExtent(adriver.GetFontDriver,maxextent,Textobj);

   if newposition<Length(TextObj.Text) then
   begin
    if Not FIsPartial then
     FPartialPos:=1;
    FIsPartial:=true;
    PartialPrint:=true;
    FPartialPos:=FPartialPos+newposition;
    // Next page partial: skip one boundary space/newline so the continuation does
    // not start with it. The boundary char must be tested in the CURRENT (remaining)
    // text domain at newposition+1 -- NOT at FPartialPos, which indexes the full
    // original string and overruns TextObj.Text (the remaining substring) on the
    // 2nd and later continuation pages -> ERangeError under {$R+}.
    if (newposition+1<=Length(TextObj.Text)) and
       ((TextObj.Text[newposition+1]=chr(10)) or (TextObj.Text[newposition+1]=' ')) then
     Inc(FPartialpos);
    TextObj.Text:=Copy(TextObj.Text,1,newposition);
   end
   else
   begin
    FIsPartial:=false;
    forcedpartial:=false;
   end;
  end;
 end;
 metafile.Pages[metafile.CurrentPage].NewTextObject(aposy,
   aposx,Printwidth,Printheight,Textobj,BackColor,Transparent);
 LastMetaIndex:=metafile.Pages[metafile.CurrentPage].ObjectCount-1;
 // Is Total pages variable?
 if (FIsPageCount) then
 begin
  TRpBaseReport(GetReport).AddTotalPagesItem(metafile.currentpage,metafile.Pages[metafile.currentpage].ObjectCount-1,displayformat);
 end;
 if Not VarIsNull(FExportValue) then
 begin
  try
   avalue:=FormatVariant(exportdisplayformat,FExportValue,rpParamunknown,true);
  except
   on E:Exception do
   begin
    Raise TRpReportException.Create(E.Message+':'+SRpSExportFormat+' '+Name,self,SRpSExportFormat);
   end;
  end;
  metafile.Pages[metafile.CurrentPage].NewExportObject(aposy,aposx,
   PrintWidth,PrintHeight,avalue,FExportLine,FExportPosition,FExportSize,
   FExportDoNewLine);
 end;
end;

type
 TArrayExtended=array of Extended;
 
function ToArrayExtended(avalues:array of double):TArrayExtended;
var
 i:integer;
 c:integer;
begin
 c:=0;
 SetLength(REsult,Length(avalues));
 for i:=Low(avalues) to High(avalues) do
 begin
  Result[c]:=avalues[i];
  c:=c+1;
 end;
 
end;

procedure TRpExpression.SubReportChanged(newstate:TRpReportChanged;newgroup:string='');
var
 eval:TRpEvaluator;
begin
 inherited SubReportChanged(newstate,newgroup);
 case newstate of
  rpReportStart:
   begin
    FExportValue:=Null;
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
    FOldString:='';
    FUpdated:=false;
    FDataCount:=0;
    if (FAggregate<>rpAgNone) then
    begin
     // Update with the initial value
     try
      eval:=TRpBaseReport(GetReport).Evaluator;
      eval.Expression:=FAgIniValue;
      eval.Evaluate;
      FValue:=eval.EvalResult;
      FSumValue:=FValue;
      FUpdated:=true;
     except
      on E:Exception do
      begin
       Raise TRpReportException.Create(E.Message+':'+SrpSIniValue+' '+Name,self,SrpSIniValue);
      end;
     end;
    end;
   end;
  rpSubReportStart:
   begin
    FExportValue:=Null;
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
    FOldString:='';
    FUpdated:=false;
    FDataCount:=0;
    if ((FAggregate<>rpAgNone) AND (FAggregate<>rpAgGeneral)) then
    begin
     // Update with the initial value
     try
      eval:=TRpBaseReport(GetReport).Evaluator;
      eval.Expression:=FAgIniValue;
      eval.Evaluate;
      FValue:=eval.EvalResult;
      FSumValue:=FValue;
      FUpdated:=true;
     except
      on E:Exception do
      begin
       Raise TRpReportException.Create(E.Message+':'+SrpSIniValue+' '+Name,self,SrpSIniValue);
      end;
     end;
    end;
   end;
  rpDataChange:
   begin
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
    FUpdated:=false;
    inc(FDataCount);
    if (FAggregate<>rpAgNone) then
    begin
     try
      // Update with the initial value
      eval:=TRpBaseReport(GetReport).Evaluator;
      eval.Expression:=FExpression;
      eval.Evaluate;
      // Do the operation
      case AgType of
       rpagSum:
        begin
         if Not VarIsNull(eval.EvalResult) then
          FValue:=FValue+eval.EvalResult;
        end;
       rpagMin:
        begin
         if FDataCount=1 then
          FValue:=eval.EvalResult
         else
         begin
          if FValue>eval.EvalResult then
           FValue:=eval.EvalResult;
         end;
        end;
       rpagMax:
        begin
         if FDataCount=1 then
          FValue:=eval.EvalResult
         else
         begin
          if FValue<eval.EvalResult then
           FValue:=eval.EvalResult;
         end;
        end;
       rpagAvg:
        begin
         if VarIsNull(eval.EvalResult) then
          Dec(FDataCount)
         else
         begin
          FSumValue:=FSumValue+eval.EvalResult;
          FValue:=FSumValue/FDataCount;
         end;
        end;
       rpagStdDev:
        begin
         if VarIsNull(eval.EvalResult) then
          Dec(FDataCount)
         else
         begin
          SetLength(FValues,FDataCount);
          FValues[FDatacount-1]:=eval.EvalResult;
          if High(FValues)=Low(FValues) then
           FValue:=0
          else
{$IFDEF FPC}
           FValue:=StdDev(ToArrayExtended(FValues));
{$ENDIF}
{$IFNDEF FPC}
           FValue:=StdDev(FValues);
{$ENDIF}
         end;
        end;
      end;
      FUpdated:=true;
     except
      on E:Exception do
      begin
       Raise TRpReportException.Create(E.Message+':'+SrpSExpression+' '+Name,self,SrpSExpression);
      end;
     end;
    end;
   end;
  rpGroupChange:
   begin
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
    FUpdated:=false;
    FOldString:='';
    if (FAggregate=rpAgGroup) then
    begin
     if Uppercase(GroupName)=UpperCase(newgroup) then
     begin
      // Update with the initial value
      try
       eval:=TRpBaseReport(GetReport).Evaluator;
       eval.Expression:=FAgIniValue;
       eval.Evaluate;
      except
       on E:Exception do
       begin
        Raise TRpReportException.Create(E.Message+':'+SrpSIniValue+' '+Name,self,SrpSIniValue);
       end;
      end;
      FValue:=eval.EvalResult;
      FSumValue:=FValue;
      FDataCount:=0;
      FUpdated:=true;
     end;
    end;
   end;
  rpPageChange:
   begin
    FOldString:='';
    if (FAggregate=rpAgNone) then
    begin
     // Page variable must be recalculated
     FUpdated:=False;
    end;
    if (FAggregate=rpAgPage) then
    begin
     // Update with the initial value
     try
      eval:=TRpBaseReport(GetReport).Evaluator;
      eval.Expression:=FAgIniValue;
      eval.Evaluate;
     except
      on E:Exception do
      begin
       Raise TRpReportException.Create(E.Message+':'+SrpSIniValue+' '+Name,self,SrpSIniValue);
      end;
     end;
     FValue:=eval.EvalResult;
     FSumValue:=FValue;
     FDataCount:=0;
     FUpdated:=true;
     SubReportChanged(rpDataChange);
    end;
   end;
  rpInvalidateValue:
   begin
    FIsPartial:=false;
    forcedpartial:=false;
    FHtmlPartialText:='';
    FOldString:='';
    FUpdated:=false;
   end;
 end;
end;

function TRpExpression.GetTextObject:TRpTextObject;
var
 aalign:Integer;
begin
 Result.Text:=GetText;
 Result.LFontName:=LFontName;
 Result.WFontName:=WFontName;
 Result.FontSize:=FontSizeDecimal;
 Result.FontRotation:=FontRotation;
 Result.FontStyle:=FontStyle;
 Result.Type1Font:=integer(Type1Font);
 Result.FontColor:=FontColor;
 Result.CutText:=CutText;
 aalign:=PrintAlignment or VAlignment;
 if SingleLine then
  aalign:=aalign or AlignmentFlags_SingleLine;
 Result.Alignment:=aalign;
 Result.WordWrap:=WordWrap;
 Result.RightToLeft:=RightToLeft;
 Result.PrintStep:=PrintStep;
 Result.IsHtml:=IsHtml;
 Result.Annotation:=GetAnnotation;
end;

function TRpExpression.GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;
var
 aText:TRpTextObject;
 aposition:integer;
 IsPartial:Boolean;
 CurrentHtml,RemainingHtml:WideString;
begin
 aText:=GetTextObject;
 if PrintOnlyOne then
 begin
  if FOldString=aText.Text then
  begin
   Result.x:=0;
   Result.y:=0;
   exit;
  end;
 end;

 IsPartial:=False;
 Result:=inherited GetExtension(adriver,MaxExtent,forcepartial);


 if (MultiPage or forcepartial) then
 begin
  maxextent.X:=Result.X;
  if IsHtml then
  begin
   if not TrySplitHtmlForMultipage(adriver,aText,MaxExtent,CurrentHtml,RemainingHtml) then
   begin
    CurrentHtml:=aText.Text;
    RemainingHtml:='';
   end;
   IsPartial:=Length(RemainingHtml)>0;
   aText.Text:=CurrentHtml;
   adriver.TextExtent(aText,Result);
  end
  else
  begin
   aposition:=CalcTextExtent(adriver.GetFontDriver,maxextent,aText);
   if aposition<Length(aText.Text) then
    ispartial:=true;
   aText.Text:=Copy(aText.Text,1,aposition);
   adriver.TextExtent(aText,Result);
  end;

  if ispartial then
  begin
   // Max extent could be negative
   if (MaxExtent.Y>Result.Y) then
   begin
    Result.Y:=MaxExtent.Y;
   end;
   if forcepartial then
    forcedpartial:=true;
  end;
 end
 else
  adriver.TextExtent(aText,Result);
 LastExtent:=Result;
end;


procedure TRpExpression.WriteExpression(Writer:TWriter);
begin
 WriteWideString(Writer, FExpression);
end;

procedure TRpExpression.ReadExpression(Reader:TReader);
begin
 FExpression:=ReadWideString(Reader);
end;

procedure TRpExpression.WriteDispFormat(Writer:TWriter);
begin
 WriteWideString(Writer, FDisplayFormat);
end;

procedure TRpExpression.ReadDispFormat(Reader:TReader);
begin
 FDisplayFormat:=ReadWideString(Reader);
end;

procedure TRpExpression.WriteExpDispFormat(Writer:TWriter);
begin
 WriteWideString(Writer, FExportDisplayFormat);
end;

procedure TRpExpression.ReadExpDispFormat(Reader:TReader);
begin
 FExportDisplayFormat:=ReadWideString(Reader);
end;


procedure TRpExpression.WriteExpExpression(Writer:TWriter);
begin
 WriteWideString(Writer, FExportExpression);
end;

procedure TRpExpression.ReadExpExpression(Reader:TReader);
begin
 FExportExpression:=ReadWideString(Reader);
end;

procedure TRpExpression.WriteAgIniValue(Writer:TWriter);
begin
 WriteWideString(Writer, FAgIniValue);
end;

procedure TRpExpression.ReadAgIniValue(Reader:TReader);
begin
 FAgIniValue:=ReadWideString(Reader);
end;

procedure TRpExpression.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('Expression',ReadExpression,WriteExpression,True);
 Filer.DefineProperty('DisplayFormat',ReadDispFormat,WriteDispFormat,True);
 Filer.DefineProperty('ExportDisplayFormat',ReadExpDispFormat,WriteExpDispFormat,True);
 Filer.DefineProperty('AgIniValue',ReadAgIniValue,WriteAgIniValue,True);
 Filer.DefineProperty('ExportExpression',ReadExpExpression,
  WriteExpExpression,True);
end;

procedure TRpLabel.WriteWideText(Writer:TWriter);
begin
 WriteWideString(Writer, FWideText);
end;

procedure TRpLabel.ReadWideText(Reader:TReader);
begin
 FWideText:=ReadWideString(Reader);
end;

procedure TRpLabel.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('WideText',ReadWideText,WriteWideText,True);
end;

function TRpLabel.GetTextObject:TRpTextObject;
var
 aalign:Integer;
begin
 if IsHtml then
  Result.Text:=EvaluateHtmlExpressions(GetText)
 else
  Result.Text:=GetText;
 Result.LFontName:=LFontName;
 Result.WFontName:=WFontName;
 Result.FontSize:=FontSizeDecimal;
 Result.FontRotation:=FontRotation;
 Result.FontStyle:=FontStyle;
 Result.Type1Font:=integer(Type1Font);
 Result.FontColor:=FontColor;
 Result.CutText:=CutText;
 aalign:=PrintAlignment or VAlignment;
 if SingleLine then
  aalign:=aalign or AlignmentFlags_SingleLine;
 Result.Alignment:=aalign;
 Result.WordWrap:=WordWrap;
 Result.RightToLeft:=RightToLeft;
 Result.PrintStep:=PrintStep;
 Result.IsHtml:=IsHtml;
end;


function TRpLabel.GetExtension(adriver:TRpPrintDriver;MaxExtent:TPoint;forcepartial:boolean):TPoint;
var
 aText:TRpTextObject;
begin
 Result:=inherited GetExtension(adriver,MaxExtent,forcepartial);
 aText:=GetTextObject;
 adriver.TextExtent(aText,Result);
 LastExtent:=Result;
end;

function TRpExpression.TrySplitHtmlForMultipage(adriver:TRpPrintDriver;const TextObj:TRpTextObject;
 MaxExtent:TPoint;out CurrentHtml,RemainingHtml:WideString):Boolean;
var
 MeasureExtent:TPoint;
 Lines:TRpLineInfoArray;
 VisibleLength:Integer;
 ConsumedHeight:Integer;
 LineHeight:Integer;
 LineEnd:Integer;
 Index:Integer;
 Segments,CurrentSegments,RemainingSegments:THtmlSegmentList;
 TotalPlainLength:Integer;
begin
 CurrentHtml:=TextObj.Text;
 RemainingHtml:='';
 Result:=True;

 if (Length(TextObj.Text)=0) or (MaxExtent.Y<=0) then
  exit;

 // Measure at the width the caller asks for: DoPrint passes PrintWidth,
 // GetExtension the item width. PrintWidth alone is only valid once the item
 // has been printed: when a section is measured before that, it is 0 (or the
 // width of the previous record), every character becomes a line, the text
 // never fits, and an AutoExpand section takes the rest of the page, pushing
 // what follows onto the next one (18-10-2026, as the C# port)
 MeasureExtent:=MaxExtent;
 if MeasureExtent.X<=0 then
  MeasureExtent.X:=PrintWidth;
 Lines:=adriver.TextExtentLineInfo(TextObj,MeasureExtent);
 if Length(Lines)=0 then
 begin
  Result:=False;
  exit;
 end;

 VisibleLength:=0;
 ConsumedHeight:=0;
 for Index:=Low(Lines) to High(Lines) do
 begin
  if Lines[Index].Height>0 then
   LineHeight:=Lines[Index].Height
  else
   LineHeight:=Round(Lines[Index].LineHeight);
  if LineHeight<=0 then
   continue;
  if (ConsumedHeight+LineHeight)>MaxExtent.Y then
   break;

  ConsumedHeight:=ConsumedHeight+LineHeight;
  LineEnd:=Lines[Index].Position+Lines[Index].Size-1;
  if LineEnd>VisibleLength then
   VisibleLength:=LineEnd;
 end;

 if VisibleLength<=0 then
 begin
  Result:=False;
  exit;
 end;

 Segments:=ParseHtml(TextObj.Text,WFontName);
 try
  TotalPlainLength:=GetTotalPlainTextLength(Segments);
  if TotalPlainLength<=0 then
   exit;

  if VisibleLength>=TotalPlainLength then
   exit;

  CurrentSegments:=THtmlSegmentList.Create(True);
  try
   RemainingSegments:=THtmlSegmentList.Create(True);
   try
    SplitHtmlSegments(Segments,VisibleLength,CurrentSegments,RemainingSegments);
    SkipLeadingPartialWhitespace(RemainingSegments);

    if not HasPrintableHtmlContent(RemainingSegments) then
     exit;

    CurrentHtml:=BuildHtmlFromSegments(CurrentSegments);
    RemainingHtml:=BuildHtmlFromSegments(RemainingSegments);

    if (Length(CurrentHtml)=0) or (Length(RemainingHtml)=0) then
    begin
      Result:=False;
      exit;
    end;
   finally
    RemainingSegments.Free;
   end;
  finally
   CurrentSegments.Free;
  end;
 finally
  Segments.Free;
 end;
end;

procedure TRpExpression.UpdateIsPageCount;
begin
 FIsPageCount:=false;
 FIsGroupPageCount:=false;
 if UpperCase(Trim(FExpression))='PAGECOUNT' then
  FIsPageCount:=true;
 if UpperCase(Trim(FExpression))='GROUPPAGECOUNT' then
  FIsGroupPageCount:=true;
end;

procedure TRpExpression.SetExpression(avalue:WideString);
begin
 AssertCanModify(ClassName+'.Expression');
 FExpression:=avalue;
 UpdateIsPageCount;
end;

procedure TRpExpression.Loaded;
begin
 inherited Loaded;
 UpdateIsPageCount;
end;

{ TRpLabel - IPropertiesItem }

procedure TRpLabel.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify(ClassName+'.'+propName);
 if SameText(propName, 'Text') or SameText(propName, SRpSText) then
 begin
  FWideText := value;
  UpdateAllStrings;
  exit;
 end;
 inherited;
end;

function TRpLabel.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'Text') or SameText(propName, SRpSText) then
 begin
  Result := FWideText;
  exit;
 end;
 Result := inherited GetItemProperty(propName);
end;

{ TRpExpression - IPropertiesItem }

procedure TRpExpression.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify(ClassName+'.'+propName);
 if SameText(propName, 'Expression') or SameText(propName, SRpSExpression) then
 begin
  // Through the setter so PAGECOUNT/GROUPPAGECOUNT flags follow the new text
  // (undo/redo and the inspector set the expression here)
  SetExpression(value);
  exit;
 end;
 if SameText(propName, 'DisplayFormat') or SameText(propName, SRpSDisplayFormat) then
 begin
  FDisplayFormat := value;
  exit;
 end;
 if SameText(propName, 'DataType') or SameText(propName, SRpSDataType) then
 begin
  FDataType := TRpParamType(Integer(value));
  exit;
 end;
 if SameText(propName, 'Identifier') or SameText(propName, SRpSIdentifier) then
 begin
  SetIdentifier(value);
  exit;
 end;
 if SameText(propName, 'Aggregate') or SameText(propName, SRpSAggregate) then
 begin
  FAggregate := TRpAggregate(Integer(value));
  exit;
 end;
 if SameText(propName, 'GroupName') or SameText(propName, SRpSGroupName) then
 begin
  FGroupName := value;
  exit;
 end;
 if SameText(propName, 'AgType') or SameText(propName, SRpSAgeType) then
 begin
  FAgType := TRpAggregateType(Integer(value));
  exit;
 end;
 if SameText(propName, 'AgIniValue') then
 begin
  FAgIniValue := value;
  exit;
 end;
 if SameText(propName, 'AutoExpand') or SameText(propName, SRpSAutoExpand) then
 begin
  FAutoExpand := value;
  exit;
 end;
 if SameText(propName, 'AutoContract') or SameText(propName, SRpSAutoContract) then
 begin
  FAutoContract := value;
  exit;
 end;
 if SameText(propName, 'PrintOnlyOne') or SameText(propName, SRpSOnlyOne) then
 begin
  FPrintOnlyOne := value;
  exit;
 end;
 if SameText(propName, 'PrintNulls') then
 begin
  FPrintNulls := value;
  exit;
 end;
 if SameText(propName, 'ExportDisplayFormat') then
 begin
  FExportDisplayFormat := value;
  exit;
 end;
 if SameText(propName, 'ExportExpression') then
 begin
  FExportExpression := value;
  exit;
 end;
 if SameText(propName, 'ExportLine') then
 begin
  FExportLine := value;
  exit;
 end;
 if SameText(propName, 'ExportPosition') then
 begin
  FExportPosition := value;
  exit;
 end;
 if SameText(propName, 'ExportSize') then
 begin
  FExportSize := value;
  exit;
 end;
 if SameText(propName, 'ExportDoNewLine') then
 begin
  FExportDoNewLine := value;
  exit;
 end;
 inherited;
end;

function TRpExpression.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'Expression') or SameText(propName, SRpSExpression) then
 begin
  Result := FExpression;
  exit;
 end;
 if SameText(propName, 'DisplayFormat') or SameText(propName, SRpSDisplayFormat) then
 begin
  Result := FDisplayFormat;
  exit;
 end;
 if SameText(propName, 'DataType') or SameText(propName, SRpSDataType) then
 begin
  Result := Integer(FDataType);
  exit;
 end;
 if SameText(propName, 'Identifier') or SameText(propName, SRpSIdentifier) then
 begin
  Result := FIdentifier;
  exit;
 end;
 if SameText(propName, 'Aggregate') or SameText(propName, SRpSAggregate) then
 begin
  Result := Integer(FAggregate);
  exit;
 end;
 if SameText(propName, 'GroupName') or SameText(propName, SRpSGroupName) then
 begin
  Result := FGroupName;
  exit;
 end;
 if SameText(propName, 'AgType') or SameText(propName, SRpSAgeType) then
 begin
  Result := Integer(FAgType);
  exit;
 end;
 if SameText(propName, 'AgIniValue') then
 begin
  Result := FAgIniValue;
  exit;
 end;
 if SameText(propName, 'AutoExpand') or SameText(propName, SRpSAutoExpand) then
 begin
  Result := FAutoExpand;
  exit;
 end;
 if SameText(propName, 'AutoContract') or SameText(propName, SRpSAutoContract) then
 begin
  Result := FAutoContract;
  exit;
 end;
 if SameText(propName, 'PrintOnlyOne') or SameText(propName, SRpSOnlyOne) then
 begin
  Result := FPrintOnlyOne;
  exit;
 end;
 if SameText(propName, 'PrintNulls') then
 begin
  Result := FPrintNulls;
  exit;
 end;
 if SameText(propName, 'ExportDisplayFormat') then
 begin
  Result := FExportDisplayFormat;
  exit;
 end;
 if SameText(propName, 'ExportExpression') then
 begin
  Result := FExportExpression;
  exit;
 end;
 if SameText(propName, 'ExportLine') then
 begin
  Result := FExportLine;
  exit;
 end;
 if SameText(propName, 'ExportPosition') then
 begin
  Result := FExportPosition;
  exit;
 end;
 if SameText(propName, 'ExportSize') then
 begin
  Result := FExportSize;
  exit;
 end;
 if SameText(propName, 'ExportDoNewLine') then
 begin
  Result := FExportDoNewLine;
  exit;
 end;
 Result := inherited GetItemProperty(propName);
end;

end.
