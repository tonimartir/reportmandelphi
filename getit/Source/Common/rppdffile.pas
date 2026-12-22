{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       TRppdffile                                      }
{       PDF Generator                                   }
{                                                       }
{       Code Base From Nishita's PDF Creation (TNPDF)   }
{       info@nishita.com                                }
{                                                       }
{       Copyright (c) 1994-2021 Toni Martir             }
{       toni@reportman.es                                   }
{                                                       }
{       Converted to CLX (not Visual CLX)               }
{       and added lot functionality                     }
{       and bug fixes                                   }
{       Changed names to borland cFoding style           }
{       Added Canvas object                             }
{                                                       }
{       Added:                                          }
{               -Font Color                             }
{               -Text parsing                           }
{               -Filled Regions, pen color and b.color  }
{               -Pen Style                              }
{               -Resolution 1440 p.p.i                  }
{               -Exact position for text...             }
{               -Text clipping                          }
{               -Ellipse, true Rectangle                }
{               -Text alignment                         }
{               -Multiline and wordbreak                }
{               -Multiline alignment                    }
{               -Underline and strokeout                }
{               -Type1 Font selection bold/italic       }
{               -BMP and JPEG Image support             }
{               -Embedding True Type fonts              }
{               -Truetype Unicode support               }
{                                                       }
{                                                       }
{       Still Missing:                                  }
{               -Brush Patterns                         }
{               -RLE and monocrhome Bitmaps             }
{               -RoundRect                              }
{                                                       }
{       This file is under the MPL license              }
{       If you enhace the functionality of this file    }
{       you must provide source code                    }
{                                                       }
{                                                       }
{*******************************************************}

unit rppdffile;

interface

{$I rpconf.inc}

uses Classes,Sysutils,rpinfoprovid,
{$IFDEF USEVARIANTS}
 Types,
{$ENDIF}
{$IFDEF USEZLIB}
{$IFDEF DELPHI2009UP}
 zlib,
{$ENDIF}
{$IFNDEF DELPHI2009UP}
 rpmzlib,
{$ENDIF}
{$ENDIF}
{$IFDEF MSWINDOWS}
{$IFDEF WINDOWS_USEFREETYPE}
 rpinfoprovft,
{$ELSE}
 rpinfoprovgdi,
{$ENDIF}
 Windows,
{$ENDIF}
{$IFDEF DOTNETD}
 Graphics,System.Runtime.InteropServices,
{$ENDIF}
{$IFDEF LINUX}
 rpinfoprovft,
{$ENDIF}
{$IF DEFINED(FPC) AND DEFINED(DARWIN)}
 rpinfoprovct,
{$IFEND}

 rpmdconsts,rptypes,rpmunits,dateutils,
{$IFDEF FPC}
 Generics.Collections;
{$ELSE}
 System.Generics.Collections;
{$ENDIF}


const
 PDF_HEADER_1_4:string='%PDF-1.4';
 PDF_HEADER_A3:string='%PDF-1.7';
 CONS_PDFRES=POINTS_PER_INCHESS;
 CONS_UNDERLINEWIDTH=0.1;
 CONS_SRIKEOUTWIDTH=0.05;
 CONS_UNDERLINEPOS=1.1;
 CONS_STRIKEOUTPOS=0.7;
 CONS_UNICODEPREDIX='';
type


 TRpPDFFile=class;



 TPDFAnnotation = class
  public
   StreamNumber: Integer;
   PosX:integer;
   PosY:integer;
   Width: integer;
   Height: integer;
   Page: integer;
   Annotation: string;
 end;



 TRpPageInfo=class(TObject)
  public
   APageWidth,APageHeight:integer;
   PageAnnotations: array of TPDFAnnotation;
   destructor Destroy; override;
 end;

 // A color behind a stretch of an HTML line, in twips
 TRpTextBackground=record
  Left,Top,Right,Bottom,Color:integer;
 end;
 TRpTextBackgrounds=array of TRpTextBackground;

 TRpPDFCanvas=class(TObject)
  private
   FInfoProvider:TRpInfoProvider;
   FDefInfoProvider:TRpInfoProvider;
   FFont:TRpPDFFont;
   FFile:TRpPDFFile;
   FResolution:integer;

   FFontTTData:TStringList;
   FImageIndexes:TStringList;
{$IFDEF MSWINDOWS}
  {$IFDEF WINDOWS_USEFREETYPE}
  FFtInfoProvider:TRpFtInfoProvider;
  {$ELSE}
  FGDIInfoProvider:TRpGDIInfoProvider;
  {$ENDIF}
{$ENDIF}
{$IFDEF LINUX}
  FFtInfoProvider:TRpFtInfoProvider;
{$ENDIF}
   procedure SetDash;
   procedure SaveGraph;
   procedure RestoreGraph;
   procedure SetInfoProvider(aprov:TRpInfoProvider);
   function GetTTFontData:TRpTTFontData;
   procedure SWriteLine(Stream:TStream;astring:string);
  public
   PenColor:integer;
   PenStyle:integer;
   PenWidth:integer;
   BrushColor:integer;
   BrushStyle:integer;
   PDFConformance: TPDFConformanceType;
   // When true, TextExtent/TextOut shape plain (non-HTML, non-RTL) text through the
   // shaper (DirectWrite/FreeType) and write per-glyph positions, so the GDI glyph
   // rendering can match the PDF output exactly (PrinterFonts=rppfontsrecalculate or
   // TRpGDIDriver.UsePdfFonts).
   ForceComplexShaping: Boolean;
   // A metafile laid out as PDF 1.4 written as PDF/A-3 (SaveMetafileToPDF): the
   // fonts are embedded, but the lines keep the PDF 1.4 spacing and baseline they
   // were measured with, those of MeasuredFont (the font of the metafile object;
   // PDF/A-3 turns a standard one into poEmbedded). With the font height of
   // PDF/A-3 the text grew taller than its section and its last line fell under
   // the next one.
   MeasuredAsPDF14: Boolean;
   MeasuredFont: TRpType1Font;
   procedure GetStdLineSpacing(var linespacing,leading,ascent:integer);
   procedure StdLineSpacingOf(AFont:TRpType1Font;var linespacing,leading,ascent:integer);
   property InfoProvider:TRpInfoProvider read FInfoProvider write SetInfoProvider;
   function UnitsToXPos(Value:double):double;
   function UnitsToTextX(Value:double):string;
   function UnitsToTextY(Value:double):string;
   function UnitsToTextText(Value:double;FontSize:integer):string;
   function UnitsToYPosFont(Value: double;FontSize: integer):double;
   procedure Line(x1,y1,x2,y2:Integer);
   procedure TextOut(X, Y: Integer; const Text: Widestring;LineWidth,
    Rotation:integer;RightToLeft:Boolean;lInfo: TRpLineInfo;IsHtml:Boolean=False);
   procedure TextRect(ARect: TRect; Text: Widestring;
                       Alignment: integer; Clipping: boolean;
                       Wordbreak:boolean;Rotation:integer;RightToLeft:Boolean;IsHtml:Boolean=False);
   function TextBackgrounds(X,Y:integer;const Glyphs:TGlyphPosArray):TRpTextBackgrounds;
   function GlyphFontData(const Glyph:TGlyphPos;const family:WideString;
    bold,italic:boolean;out size:double):TRpTTFontData;
   procedure GetLineBox(const lInfo:TRpLineInfo;out ATop,AHeight:integer);
   procedure DrawTextBackgrounds(X,Y:integer;const Glyphs:TGlyphPosArray);
   procedure Rectangle(x1,y1,x2,y2:Integer);
   procedure DrawImage(rec:TRect;abitmap:TStream;dpires:integer;
    tile:boolean;clip:boolean;intimageindex:integer);
   procedure Ellipse(X1, Y1, X2, Y2: Integer);
   constructor Create(AFile:TRpPDFFile);
   destructor Destroy;override;
   function CalcCharWidth(charcode:Widechar;fontdata:TRpTTFontData):double;
   function UpdateFonts:TRpTTFontData;
   procedure FreeFonts;
   function PDFCompatibleTextWidthKerning(astring:WideString;adata:TRpTTFontData;pdffont:TRpPDFFont):String;
   function PDFCompatibleTextShaping(adata:TRpTTFontData;
    pdffont:TRpPDFFont;RightToLeft: boolean; posX, posY: Double;
    FontSize: integer;lInfo:TRpLineInfo):String;
   function TextExtentSimple(const Text:WideString;var Rect:TRect;
     wordbreak:boolean;singleline:boolean): TRpLineInfoArray;
   procedure PromoteToUnicodeFontIfNeeded(const Text:WideString);
  public
   function TextExtent(const Text:WideString;var Rect:TRect;
     wordbreak:boolean;singleline:boolean;rightToLeft: boolean; IsHtml: Boolean = False): TRpLineInfoArray;

   property Font:TRpPDFFont read FFOnt;
  end;



 TRpPDFFile=class(TComponent)
  private
   FPageInfos:TStringList;
   FCanvas:TRpPDFCanvas;
   FPrinting:Boolean;
   FCompressed:boolean;
   FFilename:string;
   FDocTitle:string;
   FDocAuthor:string;
   FDocCreator:string;
   FDocKeywords:string;
   FDocSubject:string;
   FDocProducer:string;
   FDocCreationDate: string;
   FDocModificationDate: string;
   FDocXMPContent: string;
   FMainPDF:TMemoryStream;
   FStreamValid:boolean;
   FTempStream:TMemoryStream;
   FTempStream2:TMemoryStream;
   FsTempStream:TMemoryStream;
   FPage:integer;
   FPages:TStringList;
   FObjectOffsets:TStringList;
   FObjectCount:integer;
   FObjectOffset:integer;
   FOutlinesNum:integer;
   FFontCount:integer;
   FFontList:TStringList;
   FParentNum:integer;
   FImageCount:integer;
   FResourceNum,FCatalogNum:integer;
   FCurrentSetPageObject:integer;
   FPDFConformance:TPDFConformanceType;
   FXMPMetadataObject: integer;
   FOutputIntentObject: integer;
   FColorSpaceObject: integer;
   FInternalFDocCreationDate: TDateTime;
   // The creation and modification dates of the document, once (ComputeDocDates):
   // as PDF dates for the Info dictionary and as ISO 8601 for the XMP metadata
   FInfoCreationDate,FInfoModDate:string;
   FXMPCreateDate,FXMPModifyDate:string;
   PageObjNum: integer;
   FResolution:integer;
   FBitmapStreams:TList;
   EmbeddedFiles: array of TEmbeddedFile;
   NumberFormatSettings: TFormatSettings;

   // Minimum page size in 72 dpi 18x18
   // Maximum page size in 72 dpi 14.400x14.400
   FPageWidth,FPageHeight:integer;
   function GetStream:TMemoryStream;
   procedure CheckPrinting;
   procedure AddToOffset(offset:LongInt);
   procedure StartStream;
   procedure EndStream;
   procedure SetOutLine;
   procedure SetFontType;
   procedure CreateFont(Subtype,BaseFont,Encoding:string);
   procedure SetPages;
   procedure AddAnnotations;
   procedure SetPageObject(index:integer);
   procedure SetArray;
   procedure WriteEmbeddedFiles;
   procedure SetCatalog;
   procedure SetXref;
   function GetOffsetNumber(offset:string):string;
   procedure SetResolution(Newres:integer);
   procedure ClearBitmaps;
   procedure WriteBitmap(index:Integer);
   procedure FreePageInfos;
   procedure SetXMPMetadata;
   procedure SetColorSpace;
{$IFDEF USEZLIB}
   function CompressStream(stream: TStream): TMemoryStream;
{$ENDIF}
   procedure WriteStream(stream, dest: TMemoryStream; FontProgram: Boolean = false);
   procedure ComputeDocDates;
   procedure SWriteLine(Stream:TStream;astring:string);
 public
   DestStream:TStream;
   procedure BeginDoc;
   procedure NewPage(NPageWidth,NPageHeight:integer);
   procedure EndDoc;
   procedure AbortDoc;
   constructor Create(AOwner:TComponent);override;
   destructor Destroy;override;
   property Canvas:TRpPDFCanvas read FCanvas;
   property Printing:Boolean read FPrinting;
   property Stream:TMemoryStream read GetStream;
   property StreamValid:Boolean read FStreamValid;
   property MainPDF:TMemoryStream read FMainPDF;
   procedure NewEmbeddedFile(fileName,mimeType: string;AFRelationShip: TPDFAFRelationShip;
     description,creationDate,ModificationDate: string;  stream: TMemoryStream);
   procedure NewAnnotation(posx,posy,width,height: integer; annotation: string);
   function EndOfLine:string;
  published
   // General properties
   property Compressed:boolean read FCompressed write FCompressed default true;
   property Filename:string read FFilename write FFilename;
   // Doc Info Props
   property DocTitle:string read FDocTitle write FDocTitle;
   property DocAuthor:string read FDocAuthor write FDocAuthor;
   property DocCreator:string read FDocCreator write FDocCreator;
   property DocKeywords:string read FDocKeywords write FDocKeywords;
   property DocSubject:string read FDocSubject write FDocSubject;
   property DocProducer:string read FDocProducer write FDocProducer;
   property DocCreationDate:string read FDocCreationDate write FDocCreationDate;
   property DocModificationDate:string read FDocModificationDate write FDocModificationDate;
   property DocXMPContent:string read FDocXMPContent write FDocXMPContent;

   // Document physic
   property PageWidth:integer read FPageWidth write FPageWidth;
   property PageHeight:integer read FPageHeight write FPageHeight;
   property Resolution:integer read FResolution write SetResolution default TWIPS_PER_INCHESS;
   property PDFConformance: TPDFConformanceType read FPDFConformance write FPDFConformance default PDF_1_4;
  end;



function PDFCompatibleText (astring:Widestring;adata:TRpTTFontData;pdffont:TRpPDFFont):String;
// The alignment flags to place a line: the ones of the item, with the horizontal
// alignment of the paragraph of the line when it has its own (HTML text)
function RpLineAlignment(const ALine:TRpLineInfo;AAlignment:integer;ARightToLeft:boolean):integer;
function NumberToText (Value:double):string;
{$IFDEF FPC}
function EncodePDFText(const text: WideString): string;
{$ELSE}
function EncodePDFText(const text: string): string;
{$ENDIF}

procedure GetBitmapInfo (stream:TStream; var width, height, imagesize:integer;FMemBits:TMemoryStream;
 var indexed:boolean;var bitsperpixel,usedcolors:integer;var palette:string);
procedure GetJPegInfo(astream:TStream;var width,height:integer;var format:string);

implementation

uses Math;

// The font data readers of the CFF fonts (below, with ShapedGlyphCode)
function SfntDirectory(m:TMemoryStream;ADirectoryOffset,AFontIndex:integer):Int64; forward;
function SfntIsCFF(m:TMemoryStream;ABase:Int64):boolean; forward;
function CFFGlyphsAreCIDs(m:TMemoryStream;ABase:Int64):boolean; forward;
function CFFGlyphsAreCIDsKeyed(m:TMemoryStream;ABase:Int64;out ACIDKeyed:boolean):boolean; forward;
function SfntCFFTable(m:TMemoryStream;ABase:Int64):TMemoryStream; forward;
// Whether a text is laid out glyph by glyph (below, with NeedsUnicodeFont)
function NeedsComplexShaping(const Text:WideString):Boolean; forward;

function IntToHex(nvalue:integer):string;
begin
 Result:=Format('%2.2x',[nvalue]);
end;

const
 AlignmentFlags_SingleLine=64;
 AlignmentFlags_AlignHCenter = 4 { $4 };
 AlignmentFlags_AlignHJustify = 1024 { $400 };
 AlignmentFlags_AlignTop = 8 { $8 };
 AlignmentFlags_AlignBottom = 16 { $10 };
 AlignmentFlags_AlignVCenter = 32 { $20 };
 AlignmentFlags_AlignLeft = 1 { $1 };
 AlignmentFlags_AlignRight = 2 { $2 };

// Font sizes (point 10)


  Helvetica_Widths: TWinAnsiWidthsArray = (
    278,278,355,556,556,889,667,191,333,333,389,584,278,333,
    278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,
    584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,
    722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,
    469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,
    556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,
    584,0,556,0,222,556,333,1000,556,556,333,1000,667,333,1000,0,
    611,0,0,222,222,333,333,350,556,1000,333,1000,500,333,944,0,
    500,667,0,333,556,556,556,556,260,556,333,737,370,556,584,0,
    737,333,400,584,333,333,333,556,537,278,333,333,365,556,834,834,
    834,611,667,667,667,667,667,667,1000,722,667,667,667,667,278,278,
    278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,
    667,611,556,556,556,556,556,556,889,500,556,556,556,556,278,278,
    278,278,556,556,556,556,556,556,556,584,611,556,556,556,556,500,
    556,500);

 Default_Font_Width:integer=600;

 Helvetica_Bold_Widths: TWinAnsiWidthsArray = (
    278,333,474,556,556,889,722,238,333,333,389,584,278,333,
    278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,
    584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,
    722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,
    584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,
    611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,
    584,0,556,0,278,556,500,1000,556,556,333,1000,667,333,1000,0,
    611,0,0,278,278,500,500,350,556,1000,333,1000,556,333,944,0,
    500,667,0,333,556,556,556,556,280,556,333,737,370,556,584,0,
    737,333,400,584,333,333,333,611,556,278,333,333,365,556,834,834,
    834,611,722,722,722,722,722,722,1000,722,667,667,667,667,278,278,
    278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,
    667,611,556,556,556,556,556,556,889,556,556,556,556,556,278,278,
    278,278,611,611,611,611,611,611,611,584,611,611,611,611,611,556,
    611,556);

 Helvetica_Italic_Widths: TWinAnsiWidthsArray = (
    278,278,355,556,556,889,667,191,333,333,389,584,278,333,
    278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,
    584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,
    722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,
    469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,
    556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,
    584,0,556,0,222,556,333,1000,556,556,333,1000,667,333,1000,0,
    611,0,0,222,222,333,333,350,556,1000,333,1000,500,333,944,0,
    500,667,0,333,556,556,556,556,260,556,333,737,370,556,584,0,
    737,333,400,584,333,333,333,556,537,278,333,333,365,556,834,834,
    834,611,667,667,667,667,667,667,1000,722,667,667,667,667,278,278,
    278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,
    667,611,556,556,556,556,556,556,889,500,556,556,556,556,278,278,
    278,278,556,556,556,556,556,556,556,584,611,556,556,556,556,500,
    556,500);

  Helvetica_BoldItalic_Widths: TWinAnsiWidthsArray = (
    278,333,474,556,556,889,722,238,333,333,389,584,278,333,
    278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,
    584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,
    722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,
    584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,
    611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,
    584,0,556,0,278,556,500,1000,556,556,333,1000,667,333,1000,0,
    611,0,0,278,278,500,500,350,556,1000,333,1000,556,333,944,0,
    500,667,0,333,556,556,556,556,280,556,333,737,370,556,584,0,
    737,333,400,584,333,333,333,611,556,278,333,333,365,556,834,834,
    834,611,722,722,722,722,722,722,1000,722,667,667,667,667,278,278,
    278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,
    667,611,556,556,556,556,556,556,889,556,556,556,556,556,278,278,
    278,278,611,611,611,611,611,611,611,584,611,611,611,611,611,556,
    611,556);

  TimesRoman_Widths: TWinAnsiWidthsArray = (
    250,333,408,500,500,833,778,180,333,333,500,564,250,333,
    250,278,500,500,500,500,500,500,500,500,500,500,278,278,564,564,
    564,444,921,722,667,667,722,611,556,722,722,333,389,722,611,889,
    722,722,556,722,667,556,611,722,722,944,722,722,611,333,278,333,
    469,500,333,444,500,444,500,444,333,500,500,278,278,500,278,778,
    500,500,500,500,333,389,278,500,500,722,500,500,444,480,200,480,
    541,0,500,0,333,500,444,1000,500,500,333,1000,556,333,889,0,
    611,0,0,333,333,444,444,350,500,1000,333,980,389,333,722,0,
    444,722,0,333,500,500,500,500,200,500,333,760,276,500,564,0,
    760,333,400,564,300,300,333,500,453,250,333,300,310,500,750,750,
    750,444,722,722,722,722,722,722,889,667,611,611,611,611,333,333,
    333,333,722,722,722,722,722,722,722,564,722,722,722,722,722,722,
    556,500,444,444,444,444,444,444,667,444,444,444,444,444,278,278,
    278,278,500,500,500,500,500,500,500,564,500,500,500,500,500,500,
    500,500);

  TimesRoman_Italic_Widths: TWinAnsiWidthsArray = (
    250,333,420,500,500,833,778,214,333,333,500,675,250,333,
    250,278,500,500,500,500,500,500,500,500,500,500,333,333,675,675,
    675,500,920,611,611,667,722,611,611,722,722,333,444,667,556,833,
    667,722,611,722,611,500,556,722,611,833,611,556,556,389,278,389,
    422,500,333,500,500,444,500,444,278,500,500,278,278,444,278,722,
    500,500,500,500,389,389,278,500,444,667,444,444,389,400,275,400,
    541,0,500,0,333,500,556,889,500,500,333,1000,500,333,944,0,
    556,0,0,333,333,556,556,350,500,889,333,980,389,333,667,0,
    389,556,0,389,500,500,500,500,275,500,333,760,276,500,675,0,
    760,333,400,675,300,300,333,500,523,250,333,300,310,500,750,750,
    750,500,611,611,611,611,611,611,889,667,611,611,611,611,333,333,
    333,333,722,667,722,722,722,722,722,675,722,722,722,722,722,556,
    611,500,500,500,500,500,500,500,667,444,444,444,444,444,278,278,
    278,278,500,500,500,500,500,500,500,675,500,500,500,500,500,444,
    500,444);

  TimesRoman_Bold_Widths: TWinAnsiWidthsArray = (
    250,333,555,500,500,1000,833,278,333,333,500,570,250,333,
    250,278,500,500,500,500,500,500,500,500,500,500,333,333,570,570,
    570,500,930,722,667,722,722,667,611,778,778,389,500,778,667,944,
    722,778,611,778,722,556,667,722,722,1000,722,722,667,333,278,333,
    581,500,333,500,556,444,556,444,333,500,556,278,333,556,278,833,
    556,500,556,556,444,389,333,556,500,722,500,500,444,394,220,394,
    520,0,500,0,333,500,500,1000,500,500,333,1000,556,333,1000,0,
    667,0,0,333,333,500,500,350,500,1000,333,1000,389,333,722,0,
    444,722,0,333,500,500,500,500,220,500,333,747,300,500,570,0,
    747,333,400,570,300,300,333,556,540,250,333,300,330,500,750,750,
    750,500,722,722,722,722,722,722,1000,722,667,667,667,667,389,389,
    389,389,722,722,778,778,778,778,778,570,778,722,722,722,722,722,
    611,556,500,500,500,500,500,500,722,444,444,444,444,444,278,278,
    278,278,500,556,500,500,500,500,500,570,500,556,556,556,556,500,
    556,500);

  TimesRoman_BoldItalic_Widths: TWinAnsiWidthsArray = (
    250,389,555,500,500,833,778,278,333,333,500,570,250,333,
    250,278,500,500,500,500,500,500,500,500,500,500,333,333,570,570,
    570,500,832,667,667,667,722,667,667,722,778,389,500,667,611,889,
    722,722,611,722,667,556,611,722,667,889,667,611,611,333,278,333,
    570,500,333,500,500,444,500,444,333,500,556,278,278,500,278,778,
    556,500,500,500,389,389,278,556,444,667,500,444,389,348,220,348,
    570,0,500,0,333,500,500,1000,500,500,333,1000,556,333,944,0,
    611,0,0,333,333,500,500,350,500,1000,333,1000,389,333,722,0,
    389,611,0,389,500,500,500,500,220,500,333,747,266,500,606,0,
    747,333,400,570,300,300,333,576,500,250,333,300,300,500,750,750,
    750,500,667,667,667,667,667,667,944,667,667,667,667,667,389,389,
    389,389,722,722,722,722,722,722,722,570,722,722,722,722,722,611,
    611,500,500,500,500,500,500,500,722,444,444,444,444,444,278,278,
    278,278,500,556,500,500,500,500,500,570,500,556,556,556,556,444,
    500,444);


procedure TrpPDFCanvas.SWriteLine(Stream:TStream;astring:string);
begin
 FFile.SWriteLine(Stream,astring);
end;





// Page annotations are created by NewAnnotation and only owned here
destructor TRpPageInfo.Destroy;
var
  i: integer;
begin
  for i := 0 to High(PageAnnotations) do
    PageAnnotations[i].Free;
  SetLength(PageAnnotations, 0);
  inherited Destroy;
end;

constructor TrpPDFCanvas.Create(AFile:TRpPDFFile);
begin
 inherited Create;

 FImageIndexes:=TStringList.Create;
 FImageIndexes.Sorted:=true;
{$IFDEF MSWINDOWS}
  {$IFDEF WINDOWS_USEFREETYPE}
  FFtInfoProvider:=TRpFtInfoProvider.Create;
  FInfoProvider:=FFtInfoProvider;
  {$ELSE}
  FGDIInfoProvider:=TRpGDIInfoProvider.Create;
  FInfoProvider:=FGDIInfoProvider;
  {$ENDIF}
{$ENDIF}
{$IFDEF LINUX}
{$IF DEFINED(FPC) AND DEFINED(DARWIN)}
  // macOS: Core Text, the text engine of the system, measures, lays out and paints
  // (docs/coretext_provider_plan.md); RP_TEXT_ENGINE=freetype goes back to HarfBuzz +
  // FreeType + fontconfig, to compare
  if not SameText(GetEnvironmentVariable('RP_TEXT_ENGINE'),'freetype') then
   FFtInfoProvider:=TRpCTInfoProvider.Create
  else
{$IFEND}
  FFtInfoProvider:=TRpFtInfoProvider.Create;
  FInfoProvider:=FFtInfoProvider;
{$ENDIF}
  FDefInfoProvider:=FInfoProvider;
  FFont:=TRpPDFFont.Create;
  FFile:=AFile;
  FFontTTData:=TStringList.Create;
  FFontTTData.Sorted:=true;
end;


destructor TrpPDFCanvas.Destroy;
begin
  FImageIndexes.free;
  FreeFonts;
  FFont.free;
  FFontTTData.free;
{$IFDEF MSWINDOWS}
  {$IFDEF WINDOWS_USEFREETYPE}
  FFtInfoProvider.free;
  {$ELSE}
  FGDIInfoProvider.free;
  {$ENDIF}
{$ENDIF}
{$IFDEF LINUX}
  FFtInfoProvider.free;
{$ENDIF}
  FInfoProvider:=nil;
  FDefInfoProvider:=nil;
  FFont:=nil;
  inherited Destroy;
end;




constructor TRpPDFFile.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);

{$IFDEF FPC}
 NumberFormatSettings:=DefaultFormatSettings;
{$ELSE}
 NumberFormatSettings:=TFormatSettings.Create;
{$ENDIF}
 NumberFormatSettings.DecimalSeparator:='.';
 FInternalFDocCreationDate:=now;
 FPageInfos:=TStringList.create;
 FCanvas:=TRpPDFCanvas.Create(Self);
 FMainPDF:=TMemoryStream.Create;
 FTempStream:=TMemoryStream.Create;
 FTempStream2:=TMemoryStream.Create;
 FsTempStream:=TMemoryStream.Create;
 FObjectOffsets:=TStringList.Create;
 FFontList:=TStringList.Create;
 FPages:=TStringList.Create;
 FPageWidth:= 12048;
 FPageHeight:= 17039;
 FResolution:=TWIPS_PER_INCHESS;
 FCanvas.FResolution:=TWIPS_PER_INCHESS;
 FBitmapStreams:=TList.Create;
 FPdfConformance:=PDF_1_4;
 FDocProducer:='Reportman';
 FDocAuthor:='Unassigned';
 FDocTitle:='Unasssigned';
end;

destructor TRpPDFFile.Destroy;
var
 i:integer;
begin
 // The streams of the embedded files belong to the metafile (NewEmbeddedFile)
 for i:=0 to Length(EmbeddedFiles)-1 do
 begin
  EmbeddedFiles[i].Stream:=nil;
  EmbeddedFiles[i].Free;
 end;
 SetLength(EmbeddedFiles,0);
 FreePageInfos;
 FPageInfos.Free;
{$IFDEF FPC}
 FPageInfos := nil;
{$ENDIF}
 FCanvas.free;
 FMainPDF.Free;
 FTempStream.Free;
 FTempStream2.Free;
 FsTempStream.Free;
 FObjectOffsets.free;
 FFOntList.Free;
 FPages.Free;
 FBitmapStreams.Free;

 inherited Destroy;
end;


function TRpPDFFile.EndOfLine:string;
var
 astring:string;
begin
 astring:='';
 if (FPDFConformance = TPDFConformanceType.PDF_1_4) then
   Result:=astring+#13+#10
 // Only EOL for better compatibility in PDF A3
 else
   Result:=astring+#10;
end;

// Writes a line into a Stream that is add #13+#10
procedure TRpPDFFile.SWriteLine(Stream:TStream;astring:string);
begin
 astring:=astring+EndOfLine;
 WriteStringToStream(AnsiString(astring),Stream);
end;

procedure TRpPDFFile.NewAnnotation(posx,posy,width,height: integer; annotation: string);
var
 ann: TPDFAnnotation;
 aobj:TRpPageInfo;
begin
 aobj:=TRpPageInfo(FPageInfos.Objects[FPage-1]);
 ann:=TPDFAnnotation.Create;
 ann.PosX:=posx;
 ann.PosY:=posy;
 ann.Width:=width;
 ann.Page:=FPage;
 ann.Height:=height;
 ann.Annotation:=annotation;
 SetLength(aobj.PageAnnotations,Length(aobj.PageAnnotations)+1);
 aobj.PageAnnotations[Length(aobj.PageAnnotations)-1]:=ann;
end;

procedure TRpPDFFile.NewEmbeddedFile(fileName,mimeType: string;AFRelationShip: TPDFAFRelationShip;
     description,creationDate,ModificationDate: string;  stream: TMemoryStream);
var embededFile: TEmbeddedFile;
begin
 embededFile:=TEmbeddedFile.Create;
 embededFile.FileName:=fileName;
 embededFile.Description:=description;
 embededFile.Stream:=stream;
 embededFile.MimeType:=mimeType;
 embededFile.AFRelationShip:=AFRelationShip;
 embededFile.CreationDate:=creationDate;
 embededFile.ModificationDate:=ModificationDate;
 SetLength(EmbeddedFiles,Length(EmbeddedFiles)+1);
 EmbeddedFiles[Length(EmbeddedFiles)-1]:=embededFile;
end;


procedure TRpPDFFile.SetResolution(Newres:integer);
begin
 FResolution:=NewRes;
 FCanvas.FResolution:=NewRes;
end;


function TrpPDFFile.GetStream:TMemoryStream;
begin
 if Not FStreamValid then
  Raise Exception.Create(SRpStreamNotValid);
 Result:=FMainPDF;
end;


// A date as the report gives it, ISO 8601 (2024-10-02T15:29:15+02:00, the format the
// designer asks for) or a PDF date (D:20241002152915+02'00'), split into its digits
// (yyyymmddhhnnss or the first ones of them) and its time zone (Z, +hh:mm, -hh:mm or
// none). False when the text is neither. The Info dictionary needs the PDF form
// (ISO 32000-1, 7.9.4) and the XMP metadata the ISO one, of the same date.
function SplitDocDate(const AText: string; out ADigits, AZone: string): Boolean;
var
 s:string;
 i,n,zeros:integer;
 c:Char;
 zonedigits:string;
 sign:Char;
begin
 Result:=false;
 ADigits:='';
 AZone:='';
 s:=Trim(AText);
 if Copy(s,1,2)='D:' then
  s:=Copy(s,3,Length(s));
 i:=1;
 sign:=' ';
 while i<=Length(s) do
 begin
  c:=s[i];
  n:=Length(ADigits);
  if (c>='0') and (c<='9') then
  begin
   if n>=14 then
    exit;
   ADigits:=ADigits+c;
  end
  else
  if (c='-') and ((n=4) or (n=6)) then
   // A date separator of ISO 8601
  else
  if ((c='T') or (c=' ')) and (n=8) then
  else
  if (c=':') and ((n=10) or (n=12)) then
  else
  if ((c='.') or (c=',')) and (n=14) then
  begin
   // The fraction of a second: not kept
   while (i<Length(s)) and (s[i+1]>='0') and (s[i+1]<='9') do
    inc(i);
  end
  else
  if ((c='Z') or (c='z')) and (n>=8) then
  begin
   // A PDF date may follow the Z with its offset, which can only be zero:
   // D:20261106102628Z00'00' (ISO 32000-1, 7.9.4)
   zeros:=0;
   inc(i);
   while i<=Length(s) do
   begin
    if s[i]='0' then
     inc(zeros)
    else
    if (s[i]<>':') and (s[i]<>'''') then
     exit;
    inc(i);
   end;
   if (zeros<>0) and (zeros<>2) and (zeros<>4) then
    exit;
   AZone:='Z';
  end
  else
  if ((c='+') or (c='-')) and (n>=8) then
  begin
   sign:=c;
   zonedigits:='';
   inc(i);
   while i<=Length(s) do
   begin
    if (s[i]>='0') and (s[i]<='9') then
     zonedigits:=zonedigits+s[i]
    else
    if (s[i]<>':') and (s[i]<>'''') then
     exit;
    inc(i);
   end;
   if (Length(zonedigits)<>2) and (Length(zonedigits)<>4) then
    exit;
   if Length(zonedigits)=2 then
    zonedigits:=zonedigits+'00';
   if (StrToInt(Copy(zonedigits,1,2))>23) or (StrToInt(Copy(zonedigits,3,2))>59) then
    exit;
   AZone:=sign+Copy(zonedigits,1,2)+':'+Copy(zonedigits,3,2);
  end
  else
   exit;
  inc(i);
 end;
 n:=Length(ADigits);
 if not ((n=4) or (n=6) or (n=8) or (n=10) or (n=12) or (n=14)) then
  exit;
 // An hour alone: ISO 8601 and XMP ask for its minutes
 if n=10 then
  ADigits:=ADigits+'00';
 if (n>=6) and ((StrToInt(Copy(ADigits,5,2))<1) or (StrToInt(Copy(ADigits,5,2))>12)) then
  exit;
 if (n>=8) and ((StrToInt(Copy(ADigits,7,2))<1) or (StrToInt(Copy(ADigits,7,2))>31)) then
  exit;
 if (n>=10) and (StrToInt(Copy(ADigits,9,2))>23) then
  exit;
 if (n>=12) and (StrToInt(Copy(ADigits,11,2))>59) then
  exit;
 if (n>=14) and (StrToInt(Copy(ADigits,13,2))>59) then
  exit;
 // A time zone needs a time
 if Length(ADigits)<10 then
  AZone:='';
 Result:=true;
end;

// D:yyyymmddhhnnss followed by Z or +hh'mm'
function PDFDateOf(const ADigits, AZone: string): string;
begin
 Result:='D:'+ADigits;
 if AZone='Z' then
  Result:=Result+'Z'
 else
 if Length(AZone)=6 then
  Result:=Result+AZone[1]+Copy(AZone,2,2)+''''+Copy(AZone,5,2)+'''';
end;

// yyyy-mm-ddThh:nn:ss followed by Z or +hh:mm (or the first parts of it)
function ISODateOf(const ADigits, AZone: string): string;
begin
 Result:=Copy(ADigits,1,4);
 if Length(ADigits)>=6 then
  Result:=Result+'-'+Copy(ADigits,5,2);
 if Length(ADigits)>=8 then
  Result:=Result+'-'+Copy(ADigits,7,2);
 if Length(ADigits)>=12 then
 begin
  Result:=Result+'T'+Copy(ADigits,9,2)+':'+Copy(ADigits,11,2);
  if Length(ADigits)>=14 then
   Result:=Result+':'+Copy(ADigits,13,2);
  Result:=Result+AZone;
 end;
end;

// The PDF date of a text date, empty when it is not a date
function PDFDateOfText(const AText: string): string;
var
 digits,zone:string;
begin
 if SplitDocDate(AText,digits,zone) then
  Result:=PDFDateOf(digits,zone)
 else
  Result:='';
end;

// The time zone of the computer at a local date, as Z or +hh:mm
function LocalZoneOf(ADate: TDateTime): string;
var
 minutes:integer;
begin
{$IFDEF FPC}
 minutes:=-GetLocalTimeOffset;
{$ELSE}
 minutes:=Round(TTimeZone.Local.GetUtcOffset(ADate).TotalMinutes);
{$ENDIF}
 if minutes=0 then
  Result:='Z'
 else
 begin
  if minutes<0 then
   Result:='-'
  else
   Result:='+';
  minutes:=Abs(minutes);
  Result:=Result+FormatFloat('00',minutes div 60)+':'+FormatFloat('00',minutes mod 60);
 end;
end;

// The tag of a font subset: six capital letters and + (ISO 32000-1, 9.6.4), from the
// name of the font and its place in the document (FNV-1a), so that two subsets of a
// document do not share it and the same document gets the same tags every time
function SubsetTagOf(const AName: string; AIndex: Integer): string;
var
 h:UInt64;
 i:integer;
begin
 h:=2166136261;
 for i:=1 to Length(AName) do
  h:=((h xor Ord(AName[i]))*16777619) and $FFFFFFFF;
 h:=((h xor Cardinal(AIndex))*16777619) and $FFFFFFFF;
 Result:='';
 for i:=1 to 6 do
 begin
  Result:=Result+Chr(Ord('A')+Integer(h mod 26));
  h:=h div 26;
 end;
 Result:=Result+'+';
end;

procedure TRpPDFFile.ComputeDocDates;
var
 digits,zone,moddigits,modzone:string;
begin
 // The local time with its zone: the date of now was written as UTC (Z) before
 if not SplitDocDate(FDocCreationDate,digits,zone) then
 begin
  FInternalFDocCreationDate:=Now;
  digits:=FormatDateTime('yyyymmddhhnnss',FInternalFDocCreationDate);
  zone:=LocalZoneOf(FInternalFDocCreationDate);
 end;
 // A new document: modified when it was created, unless the report says otherwise
 if not SplitDocDate(FDocModificationDate,moddigits,modzone) then
 begin
  moddigits:=digits;
  modzone:=zone;
 end;
 FInfoCreationDate:=PDFDateOf(digits,zone);
 FInfoModDate:=PDFDateOf(moddigits,modzone);
 FXMPCreateDate:=ISODateOf(digits,zone);
 FXMPModifyDate:=ISODateOf(moddigits,modzone);
end;


procedure TRpPDFFile.BeginDoc;
var
 aobj:TRpPageInfo;
begin
 FreePageInfos;

 FCanvas.FImageIndexes.Clear;
 FCanvas.PDFConformance:=PDFConformance;
 aobj:=TRpPageInfo.Create;
 aobj.APageWidth:=FPageWidth;
 aobj.APageHeight:=FPageHeight;
 FPageInfos.AddObject('',aobj);

 ClearBitmaps;
 FPrinting:=true;
 FStreamValid:=false;
 FMainPDF.Clear;
 FObjectOffsets.Clear;
 FObjectCount:=0;
 FObjectOffset:=0;
 FPages.Clear;
 FFontList.Clear;
 FFOntCount:=0;
 FCurrentSetPageObject:=0;
 FImageCount:=0;
 FPage:=1;
 // Writes the header
 if (FPDFConformance = PDF_A_3) then
 begin
   SWriteLine(FMainPDF,PDF_HEADER_A3);
   // The comment of binary characters (%äüöß) that PDF/A asks for after the header
   FMainPDF.Write([37,228,252,246,223,13,10],7);
 end
 else
 begin
   SWriteLine(FMainPDF,PDF_HEADER_1_4);
 end;
 // The first object starts after the header as written: counting its characters
 // left out the end of line, and every entry of the xref table pointed one byte
 // (PDF/A-3, LF) or two (PDF 1.4, CR LF) before its object
 AddToOffset(FMainPDF.Size);
 ComputeDocDates;
 // Writes Doc info. Every entry has its XMP twin in PDF/A-3 (SetXMPMetadata):
 // Title dc:title, Author dc:creator, Subject dc:description, Keywords pdf:Keywords,
 // Creator xmp:CreatorTool, Producer pdf:Producer, the dates xmp:CreateDate and
 // xmp:ModifyDate. PDF/A is declared in the XMP only (pdfaid)
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<<');
 if Length(FDocProducer)>0 then
  SWriteLine(FTempStream,'/Producer '+EncodePDFText(FDocProducer));
 SWriteLine(FTempStream,'/Author '+EncodePDFText(FDocAuthor));
 SWriteLine(FTempStream,'/CreationDate ('+FInfoCreationDate+')');
 SWriteLine(FTempStream,'/ModDate ('+FInfoModDate+')');
 if Length(FDocCreator)>0 then
  SWriteLine(FTempStream,'/Creator '+EncodePDFText(FDocCreator));
 if (Length(FDocKeywords)>0) then
  SWriteLine(FTempStream,'/Keywords '+EncodePdfText(FDocKeywords));
 SWriteLine(FTempStream,'/Subject '+EncodePdfText(FDocSubject));
 SWriteLine(FTempStream,'/Title '+EncodePdfText(FDocTitle));
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);

 if (FPDFConformance = PDF_A_3) then
 begin
  SetXMPMetadata;
  SetColorSpace;
 end;


 StartStream;
end;

{$IFDEF USEZLIB}
function TrpPDFFIle.CompressStream(stream: TStream): TMemoryStream;
var FCompressionStream: TCompressionStream;
  FMem: TMemoryStream;
begin
 FMem:=TMemoryStream.Create;
 FCompressionStream := TCompressionStream.Create(clDefault,FMem);
 try
  stream.Seek(0, soBeginning);
  CopyStreamContent(stream, FCompressionStream);
 finally
  FCompressionStream.Free;
 end;
 FMem.Position:=0;
 Result:= FMem;
end;
{$ENDIF}

// The rest of a stream object, from its /Length on. /Length1, the length of the
// decoded program, belongs to the font files only (ISO 32000-1, 9.9, table 125)
procedure TrpPDFFIle.WriteStream(stream,dest: TMemoryStream; FontProgram: Boolean);
var
 length1:string;
{$IFDEF USEZLIB}
 Fmem: TMemoryStream;
{$ENDIF}
begin
 if FontProgram then
  length1:=' /Length1 ' + IntToStr(stream.Size)
 else
  length1:='';
{$IFDEF USEZLIB}
 if (FCompressed) then
 begin
  fmem:=CompressStream(stream);
  try
   SWriteLine(dest,' /Length ' + IntToStr(fmem.Size) + length1);
   SWriteLine(dest,'/Filter [/FlateDecode]');
   SWriteLine(dest,'>>');
   SWriteLine(dest,'stream');
   fmem.Position:=0;
   fmem.SaveToStream(dest);
  finally
   fmem.free;
  end
 end
 else
{$ENDIF}
 begin
  SWriteLine(dest,' /Length ' + IntToStr(stream.Size) + length1);
  SWriteLine(dest,'>>');
  SWriteLine(dest,'stream');
  stream.SaveToStream(dest);
 end;
 SWriteLine(dest,'');
 SWriteLine(dest,'endstream');
end;

procedure TRpPDFFile.WriteEmbeddedFiles;
var i:integer;
  efile:TEmbeddedFile;
  ResourceStream: integer;
begin
 for i:=0 to Length(EmbeddedFiles)-1 do
 begin
  efile:=EmbeddedFiles[i];
  FObjectCount:=FObjectCount+1;
  ResourceStream:=FObjectCount;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  // The embedded file stream (ISO 32000-1, 7.11.4, table 45): its MIME type is the
  // Subtype, and its parameters (table 46: Size, CreationDate, ModDate) go here, not
  // in the file specification. The dates are PDF dates
  SWriteLine(FTempStream,'<< /Type /EmbeddedFile ');
  if Length(efile.MimeType)>0 then
  begin
   SWriteLine(FTempStream,'   /Subtype /'+StringReplace(efile.MimeType,'/','#2F',[rfreplaceAll]));
  end;
  SWriteLine(FTempStream,'   /Params <<');
  SWriteLine(FTempStream,'   /Size '+IntToStr(efile.Stream.Size));
  if Length(PDFDateOfText(efile.CreationDate))>0 then
   SWriteLine(FTempStream,'   /CreationDate ('+PDFDateOfText(efile.CreationDate)+')');
  if Length(PDFDateOfText(efile.ModificationDate))>0 then
   SWriteLine(FTempStream,'   /ModDate ('+PDFDateOfText(efile.ModificationDate)+')');
  SWriteLine(FTempStream,'   >>');
  efile.Stream.Position:=0;
  WriteStream(efile.Stream, FTempStream);
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.Position:=0;
  FTempStream.SaveToStream(FMainPDF);

  FObjectCount:=FObjectCount+1;
  efile.ResourceNumber:=FObjectCount;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  SWriteLine(FTempStream,'<< /Type /Filespec ');
  SWriteLine(FTempStream,'   /F ' + EncodePDFText(efile.FileName));

  SWriteLine(FTempStream,'   /Desc '+EncodePDFText(efile.Description));
  SWriteLine(FTempStream,'   /UF ' + EncodePDFText(efile.FileName));
  SWriteLine(FTempStream,'   /EF << /F ' + IntToStr(ResourceStream) + ' 0 R /UF ' +
   IntToStr(ResourceStream) + ' 0 R >>');

  SWriteLine(FTempStream,'   /AFRelationship /'+efile.AFRelationShipToString());
  SWriteLine(FTempStream,'>>');
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.Position:=0;
  FTempStream.SaveToStream(FMainPDF);
 end;
end;

procedure TRpPDFFile.SetColorSpace;
var ColorProfileObject: integer;
ICCProfile: TMemoryStream;
ResStream:TResourceStream;
begin
  // Color Space Profile
  ICCProfile:=TMemoryStream.Create;
  try
    ResStream:=TResourceStream.Create(HInstance,'srgb',RT_RCDATA);
    try
      ICCProfile.CopyFrom(ResStream,ResStream.Size);
      ICCProfile.Position:=0;
    finally
      ResStream.Free;
    end;
    FObjectCount:=FObjectCount+1;
    ColorProfileObject:=FObjectCount;
    FTempStream.Clear;
    SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
    SWriteLine(FTempStream,'<< /N 3 /Alternate /DeviceRGB ');
    WriteStream(ICCProfile, FTempStream);
    SWriteLine(FTempStream,'endobj');
    AddToOffset(FTempStream.Size);
    FTempStream.Position:=0;
    FTempStream.SaveToStream(FMainPDF);
  finally
    ICCProfile.Free;
  end;

    // Output Intent
  FObjectCount:=FObjectCount+1;
  FOutputIntentObject:=FObjectCount;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  SWriteLine(FTempStream,'<< /Type /OutputIntent');
  SWriteLine(FTempStream,'  /S /GTS_PDFA1');
  SWriteLine(FTempStream,'  /OutputConditionIdentifier (sRGB IEC61966-2.1) ');
  SWriteLine(FTempStream,'  /Info (sRGB IEC61966-2.1) ');
  SWriteLine(FTempStream,'  /DestOutputProfile '+ IntToStr(ColorProfileObject) +' 0 R');
  SWriteLine(FTempStream,'>>');
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.Position:=0;
  FTempStream.SaveToStream(FMainPDF);

  // Color Space
  FObjectCount:=FObjectCount+1;
  FColorSpaceObject:=FObjectCount;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  SWriteLine(FTempStream,'<<  /Type /ColorSpace');
  SWriteLine(FTempStream,'    /ColorSpace [/ICCBased '+IntToStr(ColorProfileObject)+' 0 R] >>');
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.Position:=0;
  FTempStream.SaveToStream(FMainPDF);


end;


procedure TRpPDFFile.SetXMPMetadata;
var
 FXMPStream: TMemoryStream;
 keywords:TArray<string>;
 keyword: string;
begin
 FXMPStream:=TMemoryStream.Create();
 try
  SWriteLine(FXMPStream, '<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>');
  SWriteLine(FXMPStream, '<x:xmpmeta xmlns:x="adobe:ns:meta/">');
  SWriteLine(FXMPStream, '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"');
  SWriteLine(FXMPStream, '    xmlns:xmp="http://ns.adobe.com/xap/1.0/"');
  SWriteLine(FXMPStream, '    xmlns:pdf="http://ns.adobe.com/pdf/1.3/"');
  SWriteLine(FXMPStream, '    xmlns:dc="http://purl.org/dc/elements/1.1/"');
  SWriteLine(FXMPStream, '    xmlns:xmpMM="http://ns.adobe.com/xap/1.0/mm/"');
  //if Length(FDocXMPSchemas)>0 then
  //begin
  // SWriteLine(FXMPStream, FDocXMPSchemas);
  //end;
  SWriteLine(FXMPStream, '    xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/">');
  SWriteLine(FXMPStream, '  <rdf:Description rdf:about="">');
  SWriteLine(FXMPStream, '    <dc:creator>');
  SWriteLine(FXMPStream, '      <rdf:Seq>');
  SWriteLine(FXMPStream, '        <rdf:li>' + EscapeXML(FDocAuthor) +'</rdf:li>');
  SWriteLine(FXMPStream, '      </rdf:Seq>');
  SWriteLine(FXMPStream, '    </dc:creator>');
  SWriteLine(FXMPStream, '    <dc:title>');
  SWriteLine(FXMPStream, '      <rdf:Alt>');
  SWriteLine(FXMPStream, '        <rdf:li xml:lang="x-default">'+EscapeXML(FDocTitle)+'</rdf:li>');
  SWriteLine(FXMPStream, '      </rdf:Alt>');
  SWriteLine(FXMPStream, '    </dc:title>');
  if (Length(FDocKeywords)>0) then
  begin
   SWriteLine(FXMPStream, '    <dc:subject>');
   SWriteLine(FXMPStream, '     <rdf:Bag>');
   keywords:=FDocKeywords.Split([',']);
   for keyword in keywords do
   begin
    SWriteLine(FXMPStream, '      <rdf:li>'+EscapeXML(keyword)+'</rdf:li>');
   end;
   SWriteLine(FXMPStream, '     </rdf:Bag>');
   SWriteLine(FXMPStream, '    </dc:subject>');
//   SWriteLine(FXMPStream, '      <rdf:Alt>');
//   SWriteLine(FXMPStream, '        <rdf:li xml:lang="x-default">'+EscapeXML(FDocKeywords)+'</rdf:li>');
//   SWriteLine(FXMPStream, '      </rdf:Alt>');
  end;
  SWriteLine(FXMPStream, '    <dc:description>');
  SWriteLine(FXMPStream, '      <rdf:Alt>');
  SWriteLine(FXMPStream, '        <rdf:li xml:lang="x-default">'+EscapeXML(FDocSubject)+'</rdf:li>');
  SWriteLine(FXMPStream, '      </rdf:Alt>');
  SWriteLine(FXMPStream, '    </dc:description>');
  // The same values as the Info dictionary (BeginDoc)
  SWriteLine(FXMPStream, '    <xmp:CreateDate>'+FXMPCreateDate+'</xmp:CreateDate>');
  SWriteLine(FXMPStream, '    <xmp:ModifyDate>'+FXMPModifyDate+'</xmp:ModifyDate>');
  if Length(FDocCreator) > 0 then
   SWriteLine(FXMPStream, '    <xmp:CreatorTool>'+EscapeXML(FDocCreator)+'</xmp:CreatorTool>');
  if Length(FDocProducer) > 0 then
   SWriteLine(FXMPStream, '    <pdf:Producer>'+EscapeXML(FDocProducer)+'</pdf:Producer>');
  if Length(FDocKeywords) > 0 then
   SWriteLine(FXMPStream, '    <pdf:Keywords>'+EscapeXML(FDocKeywords)+'</pdf:Keywords>');
  //SWriteLine(FXMPStream, '    <xmpMM:DocumentID>uuid:12345678-1234-1234-1234-1234567890ab</xmpMM:DocumentID>');
  //SWriteLine(FXMPStream, '    <xmpMM:InstanceID>uuid:12345678-1234-1234-1234-1234567890ac</xmpMM:InstanceID>');
  SWriteLine(FXMPStream, '    <pdfaid:part>3</pdfaid:part>');
  SWriteLine(FXMPStream, '    <pdfaid:conformance>B</pdfaid:conformance>');
//  if Length(FDocXMPContent)>0 then
//  begin
//   SWriteLine(FXMPStream, /FDocXMPContent);
//  end;
  // SWriteLine(FXMPStream, '    <xmp:CreatorTool>My PDF Creator Tool</xmp:CreatorTool>');


(*  if Length(EmbeddedFiles)>0 then
  begin
   SWriteLine(FXMPStream, '    <xmpMM:EmbeddedFiles>');
   SWriteLine(FXMPStream, '     <rdf:Bag>');
   for i:=0 to Length(EmbeddedFiles)-1 do
   begin
    efile:=EmbeddedFiles[i];
    SWriteLine(FXMPStream, '       <rdf:li>');
    SWriteLine(FXMPStream, '        <rdf:Description>');
    SWriteLine(FXMPStream, '         <xmpMM:FileName>'+efile.FileName+'</xmpMM:FileName>');
    SWriteLine(FXMPStream, '         <xmpMM:Format>'+efile.MimeType+'</xmpMM:Format>');
    SWriteLine(FXMPStream, '        </rdf:Description>');
    SWriteLine(FXMPStream, '       </rdf:li>');
   end;
   SWriteLine(FXMPStream, '     </rdf:Bag>');
   SWriteLine(FXMPStream, '    </xmpMM:EmbeddedFiles>');
  end;*)

  SWriteLine(FXMPStream, '  </rdf:Description>');
  if Length(FDocXMPContent)>0 then
  begin
   SWriteLine(FXMPStream, FDocXMPContent);
  end;
  SWriteLine(FXMPStream, '</rdf:RDF>');
  SWriteLine(FXMPStream, '</x:xmpmeta>');
  SWriteLine(FXMPStream, '<?xpacket end="w"?>');
  FXMPStream.Seek(0,TSeekOrigin.soBeginning);

  FObjectCount:=FObjectCount+1;
  FXMPMetadataObject:=FObjectCount;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  SWriteLine(FTempStream,'<< /Type /Metadata');
  SWriteLine(FTempStream,'   /Subtype /XML');
  SWriteLine(FTempStream,'   /Length ' + IntToStr(FXMPStream.Size-1));
  SWriteLine(FTempStream,'>>');
  SWriteLine(FTempStream,'stream');
  FXMPStream.SaveToStream(FTempStream);
  SWriteLine(FTempStream,'endstream');
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.SaveToStream(FMainPDF);
 finally
  FXMPStream.Free;
 end;
end;

procedure TRpPDFFile.StartStream;
begin
 // Starting of the stream
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;

 if (FPDFConformance = PDF_A_3) then
  PageObjNum:=FObjectCount
 else
  PageObjNum:=FObjectCount;


 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Length '+IntToStr(FObjectCount+1)+' 0 R');
{$IFDEF USEZLIB}
 if FCompressed then
  SWriteLine(FTempStream,'/Filter [/FlateDecode]');
{$ENDIF}
 SWriteLine(FTempStream,' >>');
 SWriteLine(FTempStream,'stream');
 FsTempStream.Clear;
end;

procedure TRpPDFFile.EndStream;
var StreamSize: Longint;
var CurrentSize: Longint;
{$IFDEF USEZLIB}
 FCompressionStream: TCompressionStream;
{$ENDIF}
begin
 StreamSize:=FsTempStream.Size;
 CurrentSize:=FTempStream.Size;
{$IFDEF USEZLIB}
 if FCompressed then
 begin
  FCompressionStream := TCompressionStream.Create(clDefault,FTempStream);
  try
   FsTempStream.Seek(0,soBeginning);
   CopyStreamContent(FsTempStream, FCompressionStream);
  finally
   FCompressionStream.Free;
  end;
  StreamSize:=FTempStream.Size-CurrentSize;
 end
 else
{$ENDIF}
  FsTempStream.SaveToStream(FTempStream);

 FsTempStream.Clear;

 SWriteLine(FTempStream,'');
 SWriteLine(FTempStream,'endstream');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);

 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,IntToStr(StreamSize));
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;


procedure TRpPDFFile.AddToOffset(offset:LongInt);
begin
 FObjectOffset:=FObjectOffset+offset;
 FObjectOffsets.Add(IntToStr(FObjectOffset));
end;


procedure TRpPDFFile.NewPage(NPageWidth,NPageHeight:integer);
var
// TempSize:LongInt;
 StreamSize: LongInt;
 CurrentSize: LongInt;
 aobj:TRpPageInfo;
{$IFDEF USEZLIB}
 FCompressionStream: TCompressionStream;
{$ENDIF}
begin
 CheckPrinting;

 FPageWidth:=NPageWidth;
 FPageHeight:=NPageHeight;
 aobj:=TRpPageInfo.Create;
 aobj.APageWidth:=NPageWidth;
 aobj.APageHeight:=NPageHeight;
 FPageInfos.AddObject('',aobj);

 FPage:=FPage+1;

 StreamSize:=FsTempStream.Size;
 CurrentSize:=FTempStream.Size;
{$IFDEF USEZLIB}
 if FCompressed then
 begin
  FCompressionStream := TCompressionStream.Create(clDefault,FTempStream);
  try
   FsTempStream.Seek(0, soBeginning);
   CopyStreamContent(FsTempStream, FCompressionStream);
   //FCompressionStream.CopyFrom(FsTempStream, FsTempStream.Size);
  finally
   FCompressionStream.Free;
  end;
  StreamSize:=FTempStream.Size-CurrentSize;
 end
 else
{$ENDIF}
  FsTempStream.SaveToStream(FTempStream);

 FsTempStream.Clear;
 SWriteLine(FTempStream,'');
 SWriteLine(FTempStream,'endstream');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,IntToStr(StreamSize));
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);

 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Length '+IntToStr(FObjectCount+1)+' 0 R');
{$IFDEF USEZLIB}
 if Compressed then
  SWriteLine(FTempStream,'/Filter [/FlateDecode]');
{$ENDIF}
 SWriteLine(FTempStream,' >>');

 SWriteLine(FTempStream,'stream');
end;


procedure TRpPDFFile.CheckPrinting;
begin
 if Not FPrinting then
  Raise Exception.Create(SRpNotPrintingPDF);
end;

procedure TRpPDFFile.SetOutLine;
begin
 FObjectCount:=FObjectCount+1;
 FOutLinesNum:=FObjectCount;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Type /Outlines');
 SWriteLine(FTempStream,'/Count 0');
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;

procedure TrpPDFFile.CreateFont(Subtype,BaseFont,Encoding:string);
begin
 FFontCount:=FFontCount+1;
 FObjectCount:=FObjectCount+1;
 FFontList.Add(IntToStr(FObjectCount));
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Type /Font');
 SWriteLine(FTempStream,'/Subtype /'+Subtype);
 SWriteLine(FTempStream,'/Name /F'+IntToStr(FFontCount));
 SWriteLine(FTempStream,'/BaseFont /'+BaseFont);
 SWriteLine(FTempStream,'/Encoding /'+Encoding);
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;



procedure TrpPDFFile.SetPages;
var
 i:Integer;
begin
 FObjectCount:=FObjectCount+1;
 FParentNum:=FObjectCount;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Type /Pages');
 SWriteLine(FTempStream,'/Kids [');

 // if (FPDFConformance = PDF_A_3) then
 //  PageObjNum:=6
 // else
 //  PageObjNum:=2;

 for i:= 1 to FPage do
 begin
  SWriteLine(FTempStream,IntToStr(FObjectCount+i+1+FImageCount)+' 0 R');
  FPages.Add(IntToStr(PageObjNum));
  PageObjNum:=PageObjNum+2;
 end;
 SWriteLine(FTempStream,']');
 SWriteLine(FTempStream,'/Count '+IntToStr(FPage));
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;


procedure TrpPDFFile.SetArray;
var
 i:Integer;
 adata:TRpTTFontData;
begin
 FObjectCount:=FObjectCount+1;
 FResourceNum:=FObjectCount;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 if (FPDFConformance = PDF_A_3) then
  SWriteLine(FTempStream,'<< /ProcSet [/PDF]')
 else
  SWriteLine(FTempStream,'<< /ProcSet [ /PDF /Text /ImageC]');
 if (FImageCount>0) then
 begin
  SWriteLine(FTempStream,'/XObject << ');
  for i:=1 to FImageCount do
   SWriteLine(FTempStream,'/Im'+IntToStr(i)+' '+IntToStr(FObjectCount+i)+' 0 R');
  SWriteLine(FTempStream,'>>');
 end;
 SWriteLine(FTempStream,'/Font << ');

 for i:=1 to FFontCount do
  SWriteLine(FTempStream,'/F'+IntToStr(i)+' '+FFontList.Strings[i-1]+' 0 R ');
 for i:=0 to Canvas.FFontTTData.Count-1 do
 begin
  adata:=TRpTTFontData(Canvas.FFontTTData.Objects[i]);
  SWriteLine(FTempStream,'/F'+Canvas.FFontTTData.Strings[i]+
   ' '+IntToStr(adata.ObjectIndexParent)+' 0 R ');
 end;
 SWriteLine(FTempStream,'>>');

 if (FPDFConformance = PDF_A_3) then
 begin
  SWriteLine(FTempStream,'/ColorSpace << ');
  SWriteLine(FTempStream,'     /CS1 ' + IntToStr(FColorSpaceObject) + ' 0 R');
  SWriteLine(FTempStream,'  >>');
 end;

 SWriteLine(FTempStream,'>>');


 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;

procedure TRpPDFFile.AddAnnotations;
var
 i:integer;
 aobj:TRpPageInfo;
 anot,coords: string;
 annotation:TPDFAnnotation;
begin
 for i:=0 to FPageInfos.Count-1 do
 begin
  aobj:=TRpPageInfo(FPageInfos.Objects[i]);
  for annotation in aobj.PageAnnotations do
  begin
   FTempStream.Clear;
   FObjectCount := FObjectCount + 1;
   annotation.StreamNumber:=FObjectCount;
   SWriteLine(FTempStream, IntToStr(FObjectCount) + ' 0 obj');
   SWriteLine(FTempStream, '<< /Type /Annot');
  	anot := annotation.Annotation;
   if ( (Length(anot)>4) and (Uppercase(anot.Substring(0,4))='URL:') ) then
   begin
    SWriteLine(FTempStream, '  /Subtype /Link');
 	 anot := anot.Substring(4, anot.Length);
    coords := Canvas.UnitsToTextX(annotation.PosX) + ' ' + Canvas.UnitsToTextY(annotation.PosY+annotation.Height) +
                       ' ' + Canvas.UnitsToTextX(annotation.PosX+annotation.Width)
 					  + ' ' + Canvas.UnitsToTextY(annotation.PosY);
    SWriteLine(FTempStream, '   /Rect ['+coords+']');
    SWriteLine(FTempStream, '   /A << /Type /Action');
    SWriteLine(FTempStream, '        /S /URI');
    SWriteLine(FTempStream, '        /URI ' + EncodePDFText(anot));
    SWriteLine(FTempStream, '   >>');
   end
   else
   begin
    SWriteLine(FTempStream, '   /Subtype /Text');
    coords := Canvas.UnitsToTextX(annotation.PosX) + ' ' + Canvas.UnitsToTextY(annotation.PosY+annotation.Height) +
                       ' ' + Canvas.UnitsToTextX(annotation.PosX+annotation.Width)
 					  + ' ' + Canvas.UnitsToTextY(annotation.PosY);
    SWriteLine(FTempStream, '   /Border [0 0 2]');
    SWriteLine(FTempStream, '   /Rect [' + coords + ']');
    SWriteLine(FTempStream, '   /Contents ' + EncodePDFText(anot));
    SWriteLine(FTempStream, '   /Open false');
    SWriteLine(FTempStream, '   /C [1 1 0]');
   end;
   SWriteLine(FTempStream, '>>');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);
  end;
 end;
end;


procedure TrpPDFFile.SetPageObject(index:integer);
var
 aobj:TRpPageInfo;
 annotationsString: string;
 annotation:TPDFAnnotation;
begin
 aobj:=TRpPageInfo(FPageInfos.Objects[index-1]);
 for annotation in aobj.PageAnnotations do
 begin
  if length(annotationsString)=0 then
  begin
   annotationsString:=annotationsString+'[';
  end
  else
  begin
   annotationsString:=annotationsString+' ';
  end;
  annotationsString:=annotationsString + IntToStr(annotation.StreamNumber) + ' 0 R';
 end;
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Type /Page');
 SWriteLine(FTempStream,'/Parent '+IntToStr(FParentNum)+' 0 R');
// SWriteLine(FTempStream,'/MediaBox [ 0 0 '+Canvas.UnitsToTextX(FPageWidth)+' '+Canvas.UnitsToTextX(FPageHEight)+']');
 SWriteLine(FTempStream,'/MediaBox [ 0 0 '+
  Canvas.UnitsToTextX(aobj.APageWidth)+' '+Canvas.UnitsToTextX(aobj.APageHEight)+']');
 SWriteLine(FTempStream,'/Contents '+FPages.Strings[FCurrentSetPageObject]+' 0 R');
 SWriteLine(FTempStream,'/Resources '+IntToStr(FResourceNum)+' 0 R');
 if Length(annotationsString) > 0 then
 begin
  annotationsString:= annotationsString +']';
  SWriteLine(FTempStream, '/Annots ' + annotationsString);
 end;
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
 FCurrentSetPageObject:=FCurrentSetPageObject+1;
end;


function TRpPDFCanvas.UnitsToYPosFont(Value: double;FontSize: integer):double;
begin
 Result:=((Double(FFile.FPageHeight-Value)/FResolution)*CONS_PDFRES)-FontSize;
end;



function TRpPDFCanvas.UnitsToTextText(Value:double;FontSize:integer):string;
var
{$IFDEF DOTNETD}
 olddecimalseparator:String;
{$ENDIF}
{$IFNDEF DOTNETD}
 olddecimalseparator:char;
{$ENDIF}
begin
{$IFDEF DELPHI2009UP}
 olddecimalseparator:=FormatSettings.DecimalSeparator;

 FormatSettings.DecimalSeparator:='.';
 try
  Result:=FormatCurr('######0.00',(((FFile.FPageHeight-Value)/FResolution)*CONS_PDFRES)-FontSize);
 finally
  FormatSettings.DecimalSeparator:=olddecimalseparator;
 end;
{$ELSE}
 olddecimalseparator:=DecimalSeparator;

 DecimalSeparator:='.';
 try
  Result:=FormatCurr('######0.00',(((FFile.FPageHeight-Value)/FResolution)*CONS_PDFRES)-FontSize);
 finally
  DecimalSeparator:=olddecimalseparator;
 end;
{$ENDIF}
end;


function NumberToText(Value:double):string;
var
{$IFDEF DOTNETD}
 olddecimalseparator:String;
{$ENDIF}
{$IFNDEF DOTNETD}
 olddecimalseparator:char;
{$ENDIF}
begin
{$IFDEF DELPHI2009UP}
 olddecimalseparator:=FormatSettings.decimalseparator;
 FormatSettings.decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',Value);
 finally
  FormatSettings.decimalseparator:=olddecimalseparator;
 end;
{$ELSE}
 olddecimalseparator:=decimalseparator;
 decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',Value);
 finally
  decimalseparator:=olddecimalseparator;
 end;
{$ENDIF}
end;


function TRpPDFCanvas.UnitsToXPos(Value:double):double;
begin
 Result:=(Double(Value)/FResolution)*CONS_PDFRES;
end;

function TRpPDFCanvas.UnitsToTextX(Value:double):string;
var
{$IFDEF DOTNETD}
 olddecimalseparator:String;
{$ENDIF}
{$IFNDEF DOTNETD}
 olddecimalseparator:char;
{$ENDIF}
begin
{$IFDEF DELPHI2009UP}
 olddecimalseparator:=FormatSettings.decimalseparator;
 FormatSettings.decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',(Value/FResolution)*CONS_PDFRES);
 finally
  FormatSettings.decimalseparator:=olddecimalseparator;
 end;
{$ELSE}
 olddecimalseparator:=decimalseparator;
 decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',(Value/FResolution)*CONS_PDFRES);
 finally
  decimalseparator:=olddecimalseparator;
 end;
{$ENDIF}
end;

function TRpPDFCanvas.UnitsToTextY(Value:double):string;
var
{$IFDEF DOTNETD}
 olddecimalseparator:String;
{$ENDIF}
{$IFNDEF DOTNETD}
 olddecimalseparator:char;
{$ENDIF}
begin
{$IFDEF DELPHI2009UP}
 olddecimalseparator:=FormatSettings.decimalseparator;
 FormatSettings.decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',((FFile.FPageHeight-Value)/FResolution)*CONS_PDFRES);
 finally
  FormatSettings.decimalseparator:=olddecimalseparator;
 end;
{$ELSE}
 olddecimalseparator:=decimalseparator;
 decimalseparator:='.';
 try
  Result:=FormatCurr('######0.00',((FFile.FPageHeight-Value)/FResolution)*CONS_PDFRES);
 finally
  decimalseparator:=olddecimalseparator;
 end;
{$ENDIF}
end;


procedure TrpPDFFile.SetCatalog;
var
 files:string;
 efile:TEmbeddedFile;
 i:integer;
 resources:string;
begin
 FObjectCount:=FObjectCount+1;
 FCatalogNum:=FObjectCount;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 SWriteLine(FTempStream,'<< /Type /Catalog');
 SWriteLine(FTempStream,'/Pages '+IntToStr(FParentNum)+' 0 R');
 SWriteLine(FTempStream,'/Outlines '+IntToStr(FOutlinesNum)+' 0 R');
 if (FPDFConformance = PDF_A_3) then
 begin
  SWriteLine(FTempStream,'/Metadata '+IntToStr(FXMPMetadataObject)+' 0 R');
  SWriteLine(FTempStream,'/OutputIntents ['+IntToStr(FOutputIntentObject)+' 0 R]');
  if Length(EmbeddedFiles)>0 then
  begin
   files:='[';
   resources:='[';
   for i:=0 to Length(EmbeddedFiles)-1 do
   begin
    efile:=EmbeddedFiles[i];
    files:=files + EncodePDFText(efile.FileName) + ' ' + IntToStr(efile.ResourceNumber)
      + ' 0 R' ;
    resources:=resources + ' ' + IntToStr(efile.ResourceNumber) + ' 0 R' ;
   end;
   files:=files + ']';
   resources:=resources + ']';
   SWriteLine(FTempStream,'/Names <<');
   SWriteLine(FTempStream,'  /EmbeddedFiles << /Names '+ files + ' >>');
   SWriteLine(FTempStream,'>>');
   // /AF << /Names [ (pdfa_validation1.xml) 18 0 R (cajass.png) 20 0 R] >>
   //    SWriteLine(FTempStream,'/AF << /Names '+ files + ' >> ');
   SWriteLine(FTempStream,'/AF '+resources);
  end;
 end;

 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;


function TrpPDFFile.GetOffsetNumber(offset:string):string;
var
 x,y:LongInt;
begin
 x:=Length(offset);
 result:='';
 for y:= 1 to 10-x do
  result:=result+'0';
 result:=result+offset;
end;

procedure TrpPDFFile.SetXref;
var i:Integer;
var guid: TGuid;
var guidstring: string;
var entryEnd: string;
begin
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,'xref');
 SWriteLine(FTempStream,'0 '+IntToStr(FObjectCount));
 // Every entry is exactly 20 bytes: its end of line is two characters (ISO 32000-1, 7.5.4).
 // With the lone line feed of PDF/A (EndOfLine) the entries were 19 bytes, and a reader
 // that seeks entry n at 20*n bytes reads the wrong offsets; a space goes before it.
 // PDF 1.4 already ends them with CR LF and is written as before.
 if (FPDFConformance = TPDFConformanceType.PDF_1_4) then
  entryEnd:=EndOfLine
 else
  entryEnd:=' '+EndOfLine;
 WriteStringToStream(AnsiString('0000000000 65535 f'+entryEnd),FTempStream);

 for i:=0 to FObjectCount-2 do
  WriteStringToStream(AnsiString(GetOffsetNumber(trim(FObjectOffsets.Strings[i]))+' 00000 n'+
   entryEnd),FTempStream);

 SWriteLine(FTempStream,'trailer');
 SWriteLine(FTempStream,'<< /Size '+IntToStr(FObjectCount));
 SWriteLine(FTempStream,'/Root '+IntToStr(FCatalogNum)+' 0 R');
 SWriteLine(FTempStream,'/Info 1 0 R');
 if (PDFConformance = PDF_A_3) then
 begin
{$IFDEF FPC}
  CreateGUID(guid);
  guidString:=GUIDToString(guid);
  guidString:=StringReplace(guidString,'-','',[rfReplaceAll]);
  guidString:=StringReplace(guidString,'{','',[rfReplaceAll]);
  guidString:=StringReplace(guidString,'}','',[rfReplaceAll]);
{$ELSE}
  System.SysUtils.CreateGUID(guid);
  guidString:=System.SysUtils.GUIDToString(guid);
  guidString:=guidstring.Replace('-','');
  guidString:=guidstring.Replace('{','');
  guidString:=guidstring.Replace('}','');
{$ENDIF}
  // A new document: the permanent and the changing identifier are the same
  // (ISO 32000-1, 14.4)
  SWriteLine(FTempStream,'/ID [<'+guidstring+'> <'+guidstring+'>]');
 end;
 SWriteLine(FTempStream,'>>');
 SWriteLine(FTempStream,'startxref');
 SWriteLine(FTempStream,IntToStr(FMainPDF.Size));
// SWriteLine(FTempStream,trim(FObjectOffsets.Strings[FObjectCount-1]));
 FTempStream.SaveToStream(FmainPDF);
end;

procedure TRpPDFFile.ClearBitmaps;
begin
 while FBitmapStreams.Count>0 do
 begin
  TObject(FBitmapStreams.Items[0]).Free;
  FBitmapStreams.Delete(0);
 end;
end;

procedure TRpPDFFile.WriteBitmap(index:Integer);
begin
 FObjectCount:=FObjectCount+1;
 FTempStream.Clear;
 SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
 TMemoryStream(FBitmapStreams.Items[index-1]).SaveToStream(FTempStream);
 SWriteLine(FTempStream,#13#10+'endstream');
 SWriteLine(FTempStream,'endobj');
 AddToOffset(FTempStream.Size);
 FTempStream.SaveToStream(FMainPDF);
end;


procedure TRpPDFFile.EndDoc;
var
 i:integer;
begin
 CheckPrinting;
 FPrinting:=false;
 // Writes the trailing zone
 EndStream;
 SetOutLine;
 SetFontType;
 AddAnnotations;
 SetPages;
 SetArray;
 for i:= 1 to FImageCount do
  WriteBitmap(i);
 for i:= 1 to FPage do
 begin
  SetPageObject(i);
 end;
 WriteEmbeddedFiles;
 SetCatalog;
 SetXref;
 SWriteLine(FMainPDF,'%%EOF');


 // Save to disk if filename assigned
 FStreamValid:=True;
 FMainPDF.Seek(0,soFromBeginning);
 if Length(Trim(FFilename))>0 then
 begin
  FMainPDF.SaveToFile(FFilename);
  FMainPDF.Seek(0,soFromBeginning);
 end;
 if Assigned(DestStream) then
 begin
  FMainPDF.SaveToStream(DestStream);
  FMainPDF.Seek(0,soFromBeginning);
 end;
 ClearBitmaps;
end;

procedure TRpPDFFile.AbortDoc;
begin
 FMainPDF.Clear;
 FStreamValid:=false;
 FPrinting:=false;
end;


function RGBToFloats(color:integer):string;
var
 r,g,b:byte;
 acolor:LongWord;
{$IFDEF DOTNETD}
 olddecimal:String;
{$ENDIF}
{$IFNDEF DOTNETD}
 olddecimal:char;
{$ENDIF}
begin
{$IFDEF DELPHI2009UP}
 olddecimal:=FormatSettings.decimalseparator;
 try
  FormatSettings.decimalseparator:='.';
  acolor:=LongWord(color);
  r:=byte(acolor);
  Result:=FormatCurr('0.00',r/256);
  g:=byte(acolor shr 8);
  Result:=Result+' '+FormatCurr('0.00',g/256);
  b:=byte(acolor shr 16);
  Result:=Result+' '+FormatCurr('0.00',b/256);
 finally
  FormatSettings.decimalseparator:=olddecimal;
 end;
{$ELSE}
 olddecimal:=decimalseparator;
 try
  decimalseparator:='.';
  acolor:=LongWord(color);
  r:=byte(acolor);
  Result:=FormatCurr('0.00',r/256);
  g:=byte(acolor shr 8);
  Result:=Result+' '+FormatCurr('0.00',g/256);
  b:=byte(acolor shr 16);
  Result:=Result+' '+FormatCurr('0.00',b/256);
 finally
  decimalseparator:=olddecimal;
 end;
{$ENDIF}
end;


procedure TRpPDFCanvas.SetDash;
begin
 case PenStyle of
  // Dash
  1:
   begin
    SWriteLine(FFile.FsTempStream,'[16 8] 0 d');
   end;
  // Dot
  2:
   begin
    SWriteLine(FFile.FsTempStream,'[3] 0 d');
   end;
  // Dash dot
  3:
   begin
    SWriteLine(FFile.FsTempStream,'[8 7 2 7] 0 d');
   end;
  // Dash dot dot
  4:
   begin
    SWriteLine(FFile.FsTempStream,'[8 4 2 4 2 4] 0 d');
   end;
  // Clear
  5:
   begin
   end;
  else
   begin
    SWriteLine(FFile.FsTempStream,'[] 0 d');
   end;
 end;
end;

procedure TRpPDFCanvas.Line(x1,y1,x2,y2:Integer);
var
 LineWidth:integer;

procedure DoWriteLine;
begin
 SWriteLine(FFile.FsTempStream,RGBToFloats(PenColor)+' RG');
 SWriteLine(FFile.FsTempStream,RGBToFloats(PenColor)+' rg');
 SWriteLine(FFile.FsTempStream,UnitsToTextX(x1)+' '+UnitsToTextY(y1)+' m');
 SWriteLine(FFile.FsTempStream,UnitsToTextX(x2)+' '+UnitsToTextY(y2)+' l');
 // S-Solid,  D-Dashed, B-Beveled, I-Inset, U-Underline
 SWriteLine(FFile.FsTempStream,'S');
end;

begin
 if PenStyle=5 then
  exit;
 SetDash;
 LineWidth:=1;
 If (PenWidth>0) then
  LineWidth:=PenWidth;
 // Line cap
 SWriteLine(FFile.FsTempStream,'1 J');
 SWriteLine(FFile.FsTempStream,UnitsToTextX(LineWidth)+' w');
 DoWriteLine;
end;

procedure TRpPDFCanvas.Ellipse(X1, Y1, X2, Y2: Integer);
var
 LineWidth:integer;
 W,H:integer;
 opfill:string;
begin
 if ((PenStyle=5) and (BrushStyle=1)) then
  exit;
 SetDash;
 W:=X2-X1;
 H:=Y2-Y1;
 LineWidth:=1;
 If (PenWidth>0) then
  LineWidth:=PenWidth;
 SWriteLine(FFile.FsTempStream,UnitsToTextX(LineWidth)+' w');
 SWriteLine(FFile.FsTempStream,RGBToFloats(PenColor)+' RG');
 SWriteLine(FFile.FsTempStream,RGBToFloats(BrushColor)+' rg');
 // Draws a ellipse in 4 pass
 SWriteLine(FFile.FsTempStream,UnitsToTextX(X1)+' '+
  UnitsToTextY(y1+(H div 2))+' m');
 SWriteLine(FFile.FsTempStream,
  UnitsToTextX(X1)+' '+UnitsToTextY(y1+(H div 2)-Round(H/2*11/20))+' '+
  UnitsToTextX(X1+(W div 2)-Round(W/2*11/20))+' '+UnitsToTextY(y1)+' '+
  UnitsToTextX(X1+(W div 2))+' '+UnitsToTextY(y1)+
  ' c');
 SWriteLine(FFile.FsTempStream,
  UnitsToTextX(X1+(W div 2)+Round(W/2*11/20))+' '+UnitsToTextY(y1)+' '+
  UnitsToTextX(X1+W)+' '+UnitsToTextY(y1+(H div 2)-Round(H/2*11/20))+' '+
  UnitsToTextX(X1+W)+' '+UnitsToTextY(y1+(H div 2))+
  ' c');
 SWriteLine(FFile.FsTempStream,
  UnitsToTextX(X1+W)+' '+UnitsToTextY(y1+(H div 2)+Round(H/2*11/20))+' '+
  UnitsToTextX(X1+(W div 2)+Round(W/2*11/20))+' '+UnitsToTextY(y1+H)+' '+
  UnitsToTextX(X1+(W div 2))+' '+UnitsToTextY(y1+H)+
  ' c');
 SWriteLine(FFile.FsTempStream,
  UnitsToTextX(X1+(W div 2)-Round(W/2*11/20))+' '+UnitsToTextY(y1+H)+' '+
  UnitsToTextX(X1)+' '+UnitsToTextY(y1+(H div 2)+Round(H/2*11/20))+' '+
  UnitsToTextX(X1)+' '+UnitsToTextY(y1+(H div 2))+
  ' c');

 opfill:='B';
 if PenStyle=5 then
 begin
  opfill:='f';
 end;
 // Bsclear
 if BrushStyle=1 then
  SWriteLine(FFile.FsTempStream,'S')
 else
 // BsSolid
  SWriteLine(FFile.FsTempStream,opfill);
end;

procedure TRpPDFCanvas.Rectangle(x1,y1,x2,y2:Integer);
var
 LineWidth:integer;
 opfill:string;
begin
 if ((PenStyle=5) and (BrushStyle=1)) then
  exit;
 SetDash;
 LineWidth:=1;
 If (PenWidth>0) then
  LineWidth:=PenWidth;
 SWriteLine(FFile.FsTempStream,UnitsToTextX(LineWidth)+' w');
 SWriteLine(FFile.FsTempStream,RGBToFloats(PenColor)+' RG');
 SWriteLine(FFile.FsTempStream,RGBToFloats(BrushColor)+' rg');
 SWriteLine(FFile.FsTempStream,UnitsToTextX(x1)+' '+UnitsToTextY(y1)+
  ' '+UnitsToTextX(x2-x1)+' '+UnitsToTextX(-(y2-y1))+' re');
 opfill:='B';
 if PenStyle=5 then
 begin
  opfill:='f';
 end;
 // Bsclear
 if BrushStyle=1 then
  SWriteLine(FFile.FsTempStream,'S')
 else
 // BsSolid
  SWriteLine(FFile.FsTempStream,opfill);
end;


procedure TRpPDFCanvas.SaveGraph;
begin
 SWriteLine(FFile.FsTempStream,'q');
end;

procedure TRpPDFCanvas.RestoreGraph;
begin
 SWriteLine(FFile.FsTempStream,'Q');
end;

function RpLineAlignment(const ALine:TRpLineInfo;AAlignment:integer;ARightToLeft:boolean):integer;
var
 align:TRpTextAlign;
begin
 Result:=AAlignment;
 align:=ALine.Align;
 if align=rtaNone then
  exit;
 if align=rtaStart then
 begin
  if ARightToLeft then
   align:=rtaRight;
 end
 else
  if (align=rtaEnd) and (not ARightToLeft) then
   align:=rtaRight;
 Result:=Result and not (AlignmentFlags_AlignLeft or AlignmentFlags_AlignRight or
  AlignmentFlags_AlignHCenter or AlignmentFlags_AlignHJustify);
 case align of
  rtaCenter: Result:=Result or AlignmentFlags_AlignHCenter;
  rtaRight: Result:=Result or AlignmentFlags_AlignRight;
 else
  Result:=Result or AlignmentFlags_AlignLeft;
 end;
end;

// The text a line of HTML stands for, for the /ActualText of its glyphs (12-10-2026): its
// position and size count the text laid out, without the tags, so the source copied from
// them was a piece of HTML («<span style=...», «<b>C#</b>») shifted from the line. Viewers
// that read /ActualText (Chrome, Acrobat) gave that piece as the text of the line. The text
// of the line is the one the provider laid out; without it, the source as before.
function LaidOutText(const ASource:WideString;const ALine:TRpLineInfo;AIsHtml:Boolean):WideString;
begin
 Result:=ASource;
 if (AIsHtml and (Length(ALine.Text)>0)) then
{$IFDEF FPC}
  Result:=UTF8Decode(ALine.Text);
{$ELSE}
  Result:=ALine.Text;
{$ENDIF}
end;

procedure TRpPDFCanvas.TextRect(ARect: TRect; Text: Widestring;
                       Alignment: integer; Clipping: boolean;Wordbreak:boolean;
                       Rotation:integer;RightToLeft:Boolean;IsHtml:Boolean);
var
 recsize:TRect;
 i,index,lineAlign,boxTop,boxHeight:integer;
 posx,posY,currpos,alinedif:integer;
 singleline:boolean;
 astring:WideString;
 alinesize:integer;
 lwords:TRpWideStrings;
 lwidths:TStringList;
 arec:TRect;
 aword:WideString;
 oldPenStyle:integer;
 lInfo:TRpLineInfoArray;
 lwordinfos:TRpLineInfoArray;
 winfos:TRpLineInfoArray;
{$IFDEF FPC}
 dojustifyline: Boolean;
{$ENDIF}
 forceSuspended:boolean;
 graphSaved:boolean;
 rotrad:double;
begin
 FFile.CheckPrinting;

 if (RightToLeft) or (IsHtml) then
 begin
  Font.Name:=poEmbedded;
  GetTTFontData;
  if (RightToLeft) or (IsHtml) then
   Text:=InfoProvider.NFCNormalize(Text);
 end;
 // Text outside WinAnsi (Greek, Cyrillic, CJK...) can not be written with a PDF standard
 // font: it would come out as '?'. Promote it to an embedded TrueType font, as RTL does.
 PromoteToUnicodeFontIfNeeded(Text);

 // Rotated text keeps the legacy pipeline on both PDF and GDI (the GDI exact-metrics
 // path excludes rotation), so forced shaping is suspended to keep measurement and
 // drawing aligned. RTL/HTML rotated text is unaffected.
 forceSuspended:=false;
 if (Rotation<>0) and ForceComplexShaping then
 begin
  ForceComplexShaping:=false;
  forceSuspended:=true;
 end;

 graphSaved:=Clipping or (Rotation<>0);
 if graphSaved then
  SaveGraph;
 try
  if Clipping then
  begin
   // Clipping rectangle
   SWriteLine(FFile.FsTempStream,UnitsToTextX(ARect.Left)+' '+UnitsToTextY(ARect.Top)+
   ' '+UnitsToTextX(ARect.Right-ARect.Left)+' '+UnitsToTextX(-(ARect.Bottom-ARect.Top))+' re');
   SWriteLine(FFile.FsTempStream,'h'); // ClosePath
   SWriteLine(FFile.FsTempStream,'W'); // Clip
   SWriteLine(FFile.FsTempStream,'n'); // NewPath
  end;
  if (Rotation<>0) and IsHtml then
  begin
   // The whole text turns around its corner, as in the .NET engine: its glyphs are
   // placed in the page, and turned line by line they were drawn out of it. The
   // height of the page is the top of the turned one
   SWriteLine(FFile.FsTempStream,'1 0 0 1 '+UnitsToTextX(ARect.Left)+' '+UnitsToTextY(ARect.Top)+' cm');
   rotrad:=Rotation/10*(2*PI/360);
   SWriteLine(FFile.FsTempStream,NumberToText(cos(rotrad))+' '+NumberToText(sin(rotrad))+' '+
    NumberToText(-sin(rotrad))+' '+NumberToText(cos(rotrad))+' 0 0 cm');
   ARect.Right:=ARect.Right-ARect.Left;
   ARect.Left:=0;
   ARect.Bottom:=FFile.FPageHeight+ARect.Bottom-ARect.Top;
   ARect.Top:=FFile.FPageHeight;
   Rotation:=0;
  end;
  singleline:=(Alignment AND AlignmentFlags_SingleLine)>0;
  if singleline then
   wordbreak:=false;
  // Calculates text extent and apply alignment
  recsize:=ARect;
  lInfo:=TextExtent(Text,recsize,wordbreak,singleline, rightToLeft, IsHtml);
  // Align bottom or center
  PosY:=ARect.Top;
  if (AlignMent AND AlignmentFlags_AlignBottom)>0 then
  begin
   PosY:=ARect.Bottom-recsize.bottom;
  end;
  if (AlignMent AND AlignmentFlags_AlignVCenter)>0 then
  begin
   PosY:=ARect.Top+(((ARect.Bottom-ARect.Top)-recsize.Bottom) div 2);
  end;

  for i:=0 to Length(linfo)-1 do
  begin
   posX:=ARect.Left;
   lineAlign:=RpLineAlignment(lInfo[i],Alignment,RightToLeft);
   // Aligns horz.
   if  ((lineAlign AND AlignmentFlags_AlignRight)>0) then
   begin
    // recsize.right contains the width of the full text
    PosX:=ARect.Right-lInfo[i].Width;
   end;
   // Aligns horz.
   if (lineAlign AND AlignmentFlags_AlignHCenter)>0 then
   begin
    PosX:=ARect.Left+(((Arect.Right-Arect.Left)-lInfo[i].Width) div 2);
   end;


   astring:=Copy(Text,linfo[i].Position,lInfo[i].Size);
   // An HTML text is not justified: the words were taken from its source, with
   // the tags
{$IFDEF FPC}
   dojustifyline := (((lineAlign AND AlignmentFlags_AlignHJustify)>0) AND (NOT lInfo[i].LastLine) AND (NOT RightToLeft) AND (NOT IsHtml));
{$ELSE}
   var dojustifyline: Boolean := (((lineAlign AND AlignmentFlags_AlignHJustify)>0) AND (NOT lInfo[i].LastLine) AND (NOT RightToLeft) AND (NOT IsHtml));
{$ENDIF}
   if dojustifyline then
   begin
    // Calculate the sizes of the words, then
    // share space between words
    lwords:=TRpWideStrings.Create;
    try
     aword:='';
     index:=1;
     while index<=Length(astring) do
     begin
      if astring[index]<>' ' then
      begin
       aword:=aword+astring[index];
      end
      else
      begin
       if Length(aword)>0 then
        lwords.Add(aword);
       aword:='';
      end;
      inc(index);
     end;
     if Length(aword)>0 then
       lwords.Add(aword);
     // Calculate all words size
     alinesize:=0;
     lwidths:=TStringList.Create;
     try
      // Keep each word's own shaped LineInfo: when TextOut emits per-glyph output it
      // must receive the glyphs of the word being drawn, not those of the whole line.
      SetLength(lwordinfos,lwords.Count);
      for index:=0 to lwords.Count-1 do
      begin
       arec:=ARect;
       winfos:=TextExtent(lwords.Strings[index],arec,false,true, RightToLeft, IsHtml);
       if Length(winfos)>0 then
        lwordinfos[index]:=winfos[0]
       else
        lwordinfos[index]:=lInfo[i];
       if RightToLeft then
        lwidths.Add(IntToStr(-(arec.Right-arec.Left)))
       else
        lwidths.Add(IntToStr(arec.Right-arec.Left));
       alinesize:=alinesize+arec.Right-arec.Left;
      end;
      alinedif:=ARect.Right-ARect.Left-alinesize;
      if alinedif>0 then
      begin
       if lwords.count>1 then
        alinedif:=alinedif div (lwords.count-1);
       if RightToLeft then
       begin
        currpos:=ARect.Right;
        alinedif:=-alinedif;
       end
       else
        currpos:=PosX;
       if ((not Font.Transparent) AND (lwords.Count>0)) then
       begin
        BrushColor:=Font.BackColor;
        BrushStyle:=0;
        oldPenStyle:=PenStyle;
        PenStyle:=5;
        GetLineBox(lInfo[i],boxTop,boxHeight);
        Rectangle(currpos, PosY+boxTop, currpos+lInfo[i].Width,PosY+boxTop+boxHeight);
        PenStyle:=oldPenStyle;
       end;

       for index:=0 to lwords.Count-1 do
       begin
        TextOut(currpos,PosY+lInfo[i].TopPos,LaidOutText(lwords.strings[index],lwordinfos[index],IsHtml),lInfo[i].Width,Rotation,RightToLeft,lwordinfos[index],IsHtml);
        currpos:=currpos+StrToInt(lwidths.Strings[index])+alinedif;
       end;
      end
      else
      begin
       // No space to share (overflowing line): fall back to drawing the line
       // unjustified instead of dropping it, matching the GDI driver.
       dojustifyline:=false;
      end;
     finally
      lwidths.Free;
     end;
    finally
     lwords.free;
    end;
   end;
   if not dojustifyline then
   begin
    if (not Font.Transparent) then
    begin
     BrushColor:=Font.BackColor;
     BrushStyle:=0;
     oldPenStyle:=PenStyle;
     PenStyle:=5;
     GetLineBox(lInfo[i],boxTop,boxHeight);
     Rectangle(PosX, PosY+boxTop, PosX+lInfo[i].Width,PosY+boxTop+boxHeight);
     PenStyle:=oldPenStyle;
    end;

    TextOut(PosX,PosY+lInfo[i].TopPos,LaidOutText(astring,lInfo[i],IsHtml),lInfo[i].Width,Rotation,RightToLeft,lInfo[i],IsHtml);
   end
  end;
 finally
  if graphSaved then
   RestoreGraph;
  if forceSuspended then
   ForceComplexShaping:=true;
 end;
end;

function Type1FontTopdfFontName(Type1Font:TRpType1Font;oblique,bold:boolean;WFontName:WideString;FontStyle:integer):String;
var
 avalue:Integer;
 searchname:String;
begin
 if (Type1Font in [poLinked,poEmbedded]) then
 begin
  searchname:=WFontName+IntToStr(FontStyle);
  Result:=searchname;
 end
 else
 begin
  avalue:=0;
  case Type1Font of
  poHelvetica:
   begin
    avalue:=0;
   end;
  poCourier:
   begin
    avalue:=4;
   end;
  poTimesRoman:
   begin
    avalue:=8;
   end;
  poSymbol:
   begin
    avalue:=12;
   end;
  poZapfDingbats:
   begin
    avalue:=13;
   end;
  end;
  if (Type1Font in [poHelvetica..poTimesRoman]) then
  begin
  if bold then
   avalue:=avalue+1;
  if oblique then
   avalue:=avalue+2;
  end;
  Result:=IntToStr(avalue+1);
 end;
end;




// Selects the font of a glyph, as PDFCompatibleTextShaping does, and gives its
// data and its size in twips. The caller puts back the font of the item
function TRpPDFCanvas.GlyphFontData(const Glyph:TGlyphPos;const family:WideString;
 bold,italic:boolean;out size:double):TRpTTFontData;
var
 style:integer;
begin
 if Glyph.FontFamily<>'' then
  Font.WFontName:=Glyph.FontFamily
 else
  Font.WFontName:=family;
 Font.LFontName:=Font.WFontName;
 style:=GlyphFontStyle(Glyph,Ord(bold)+Ord(italic)*2);
 Font.Bold:=(style and 1)>0;
 Font.Italic:=(style and 2)>0;
 Result:=GetTTFontData;
 size:=Font.Size;
 if Glyph.HasFontSize then
  size:=Glyph.FontSize;
 size:=size/CONS_PDFRES*FResolution;
end;

// The top and the height of a line, for the background of the item. TopPos is the
// baseline of a line with glyphs, and its top is over it as much as the highest of
// its fonts: the background was painted from the baseline, under the text
procedure TRpPDFCanvas.GetLineBox(const lInfo:TRpLineInfo;out ATop,AHeight:integer);
var
 i:integer;
 family,wfontname,lfontname:WideString;
 bold,italic:boolean;
 adata:TRpTTFontData;
 size,baseline,lineheight:double;
begin
 ATop:=lInfo.TopPos;
 AHeight:=lInfo.height;
 adata:=GetTTFontData;
 if (Length(lInfo.Glyphs)=0) or (not Assigned(adata)) then
  exit;
 size:=Font.Size/CONS_PDFRES*FResolution;
 // Without the descent: the leading of the font is over its ascent
 baseline:=(adata.Height-Abs(adata.Descent))/1000*size;
 lineheight:=adata.Height/1000*size;
 family:=Font.GetFontFamily;
 wfontname:=Font.WFontName;
 lfontname:=Font.LFontName;
 bold:=Font.Bold;
 italic:=Font.Italic;
 for i:=0 to High(lInfo.Glyphs) do
 begin
  adata:=GlyphFontData(lInfo.Glyphs[i],family,bold,italic,size);
  if Assigned(adata) then
  begin
   baseline:=Max(baseline,(adata.Height-Abs(adata.Descent))/1000*size);
   lineheight:=Max(lineheight,adata.Height/1000*size);
  end;
 end;
 Font.WFontName:=wfontname;
 Font.LFontName:=lfontname;
 Font.Bold:=bold;
 Font.Italic:=italic;
 GetTTFontData;
 ATop:=lInfo.TopPos-Round(baseline);
 AHeight:=Round(lineheight);
end;

// The colors behind the texts of an HTML line: one rectangle for each stretch with
// the same color, blanks included, as high as the letters of its fonts over the
// baseline. X is the left edge of the line and Y its baseline
function TRpPDFCanvas.TextBackgrounds(X,Y:integer;const Glyphs:TGlyphPosArray):TRpTextBackgrounds;
var
 i,first,left,right,count:integer;
 found:boolean;
 family,wfontname,lfontname:WideString;
 bold,italic:boolean;
 adata:TRpTTFontData;
 size,ascent,descent:double;
begin
 SetLength(Result,0);
 found:=false;
 for i:=0 to High(Glyphs) do
  found:=found or Glyphs[i].HasBackColor;
 if not found then
  exit;
 family:=Font.GetFontFamily;
 wfontname:=Font.WFontName;
 lfontname:=Font.LFontName;
 bold:=Font.Bold;
 italic:=Font.Italic;
 count:=0;
 left:=X;
 i:=0;
 while i<=High(Glyphs) do
 begin
  first:=i;
  right:=left;
  ascent:=0;
  descent:=0;
  while (i<=High(Glyphs)) and (Glyphs[i].HasBackColor=Glyphs[first].HasBackColor) and
   (Glyphs[i].BackColor=Glyphs[first].BackColor) do
  begin
   right:=right+Glyphs[i].XAdvance;
   if Glyphs[i].HasBackColor then
   begin
    adata:=GlyphFontData(Glyphs[i],family,bold,italic,size);
    if not Assigned(adata) then
     ascent:=Max(ascent,size)
    else
    begin
     ascent:=Max(ascent,adata.Ascent/1000*size);
     descent:=Max(descent,Abs(adata.Descent)/1000*size);
    end;
   end;
   Inc(i);
  end;
  if Glyphs[first].HasBackColor then
  begin
   SetLength(Result,count+1);
   Result[count].Left:=left;
   Result[count].Right:=right;
   Result[count].Top:=Y-Round(ascent);
   Result[count].Bottom:=Y+Round(descent);
   Result[count].Color:=Glyphs[first].BackColor;
   Inc(count);
  end;
  left:=right;
 end;
 Font.WFontName:=wfontname;
 Font.LFontName:=lfontname;
 Font.Bold:=bold;
 Font.Italic:=italic;
 GetTTFontData;
end;

// Before the text of the line and outside its marked content: they are only
// decoration
procedure TRpPDFCanvas.DrawTextBackgrounds(X,Y:integer;const Glyphs:TGlyphPosArray);
var
 backs:TRpTextBackgrounds;
 i,oldpenstyle,oldpencolor,oldbrushstyle,oldbrushcolor:integer;
begin
 backs:=TextBackgrounds(X,Y,Glyphs);
 if Length(backs)=0 then
  exit;
 oldpenstyle:=PenStyle;
 oldpencolor:=PenColor;
 oldbrushstyle:=BrushStyle;
 oldbrushcolor:=BrushColor;
 PenStyle:=5;
 BrushStyle:=0;
 for i:=0 to High(backs) do
 begin
  PenColor:=backs[i].Color;
  BrushColor:=backs[i].Color;
  Rectangle(backs[i].Left,backs[i].Top,backs[i].Right,backs[i].Bottom);
 end;
 PenStyle:=oldpenstyle;
 PenColor:=oldpencolor;
 BrushStyle:=oldbrushstyle;
 BrushColor:=oldbrushcolor;
end;

procedure TRpPDFCanvas.TextOut(X, Y: Integer; const Text: Widestring;LineWidth,
 Rotation:integer;RightToLeft:Boolean;lInfo: TRpLineInfo;IsHtml:Boolean);
var
 rotrad,fsize:double;
 rotstring:string;
 PosLine,PosLineX1,PosLineY1,PosLineX2,PosLineY2:integer;
 astring:WideString;
 adata:TRpTTFontData;
 havekerning:boolean;
 leading:integer;
 linespacing:integer;
 stringResult:string;
 ascent:integer;
 shapedOutput:boolean;
 nliney:integer;
 stdmeasured:boolean;
 stdlinespacing,stdleading,stdascent:integer;
{$IFDEF FPC}
 decCursor: Double;
 inUnderline: Boolean;
 inStrikeOutDec: Boolean;
 ulStartX: Double;
 soStartX: Double;
 ulFontSz: Single;
 soFontSz: Single;
 ulColor,soColor,gColor: Integer;
 fontSizeOffset: Integer;
 gCount: Integer;
 gi: Integer;
 isLast: Boolean;
 gUnderline: Boolean;
 gStrikeOutDec: Boolean;
 gFontSz: Single;
 ulEndX: Double;
 soEndX: Double;
{$ENDIF}
begin
 // A standard font measured as PDF 1.4 (embedded here)
 stdmeasured:=MeasuredAsPDF14 and (not (MeasuredFont in [poLinked,poEmbedded]));
 if stdmeasured then
  StdLineSpacingOf(MeasuredFont,stdlinespacing,stdleading,stdascent);
 /// Add Font leading
 adata:=GetTTFontData;
 // Per-glyph (shaped) output: mandatory for RTL/HTML, opt-in for plain text through
 // ForceComplexShaping so the PDF and the glyph-indexed GDI redraw share advances.
 // Rotated text keeps the legacy pipeline (the GDI exact path excludes rotation).
 shapedOutput:=(RightToLeft) or (IsHtml) or
  ((ForceComplexShaping or NeedsComplexShaping(Text)) and (Rotation=0) and
   (Length(lInfo.Glyphs)>0));
 if assigned(adata) then
 begin
  ascent:=adata.Ascent;
  linespacing:=adata.Height;
  leading:=adata.Leading;
  //if (PDFConformance > PDF_1_4) then
  //begin
   ascent:=Round(ascent*FFont.Size*20/1000);
  //end
  //else
  //begin
  // ascent:=FFont.Size*20;
  //end;
 end
 else
 begin
  GetStdLineSpacing(linespacing,leading,ascent);
  //ascent:=FFont.Size*20;
  if (PDFConformance > PDF_1_4) then
  begin
   ascent:=Round(ascent*FFont.Size*20*1.1/1000);
  end
  else
  begin
   ascent:=FFont.Size*20;
  end;
 end;
 if stdmeasured then
 begin
  linespacing:=stdlinespacing;
  leading:=stdleading;
  ascent:=FFont.Size*20;
 end;
 linespacing:=Round(linespacing*FFont.Size*20/1000);
 leading:=Round(leading*FFont.Size*20/1000);



 FFile.CheckPrinting;
 if IsHtml then
  DrawTextBackgrounds(X,Y,lInfo.Glyphs);
 if (Rotation<>0) then
 begin
  SaveGraph;
 end;
 try
  SWriteLine(FFile.FsTempStream,RGBToFloats(Font.Color)+' RG');
  SWriteLine(FFile.FsTempStream,RGBToFloats(Font.Color)+' rg');

  SWriteLine(FFile.FsTempStream,'BT');
  SWriteLine(FFile.FsTempStream,'/F'+
  Type1FontTopdfFontName(Font.Name,Font.Italic,Font.Bold,Font.GetFontFamilyKey,Font.GetPDFStyleKey)+' '+
   IntToStr(Font.Size)+ ' Tf');
  if shapedOutput then
  begin
   SWriteLine(FFile.FsTempStream,'/Span << /ActualText '+
    EncodePdfText(Text) + ' >> BDC');
  end;
  // Rotates
  if Rotation<>0 then
  begin
   rotstring:='1 0 0 1 '+
    UnitsToTextX(X)+' '+
    UnitsToTextText(Y,Font.Size);
   SWriteLine(FFile.FsTempStream,rotstring+' cm');
   rotrad:=Rotation/10*(2*PI/360);
   rotstring:=NumberToText(cos(rotrad))+' '+
    NumberToText(sin(rotrad))+' '+
    NumberToText(-sin(rotrad))+' '+
    NumberToText(cos(rotrad))+' 0 0';
   SWriteLine(FFile.FsTempStream,rotstring+' cm');
  end
  else
  begin
   if not shapedOutput then
    //SWriteLine(FFile.FsTempStream,UnitsToTextX(X)+' '+UnitsToTextText(Y,Font.Size)+' Td');
    SWriteLine(FFile.FsTempStream,UnitsToTextX(X)+' '+UnitsToTextY(Y+ascent)+' Td');
  end;
  astring:=Text;

  havekerning:=false;
  if assigned(adata) then
  begin
   if adata.havekerning then
    havekerning:=true;
  end;
  if shapedOutput then
  begin
   stringResult:=PDFCompatibleTextShaping(adata,Font,RightToLeft, X,Y,Font.Size,lInfo);
   SWriteLine(FFile.FsTempStream,stringResult);
  end
  else
  begin
   if havekerning then
   begin
    SWriteLine(FFile.FsTempStream,PDFCompatibleTextWidthKerning(astring,adata,Font)+' TJ');
   end
   else
    SWriteLine(FFile.FsTempStream,PDFCompatibleText(astring,adata,Font)+' Tj');
  end;
  if shapedOutput then
  begin
   SWriteLine(FFile.FsTempStream,'EMC');
  end;
  SWriteLine(FFile.FsTempStream,' ET');

 finally
  if (Rotation<>0) then
  begin
   RestoreGraph;
  end;
 end;
 // Underline and strikeout
 // Per-glyph decorators for HTML text (grouped segments)
{$IFDEF FPC}
 if (IsHtml) and (Length(lInfo.Glyphs) > 0) then
 begin
  decCursor := 0.0;
  inUnderline := False;
  inStrikeOutDec := False;
  ulStartX := 0;
  soStartX := 0;
  ulFontSz := FFont.Size;
  soFontSz := FFont.Size;
  ulColor := FFont.Color;
  soColor := FFont.Color;
  fontSizeOffset := Round(FFont.Size / CONS_PDFRES * FResolution);
  gCount := Length(lInfo.Glyphs);

  for gi := 0 to gCount do
  begin
   isLast := (gi = gCount);
   gUnderline := False;
   gStrikeOutDec := False;
   gFontSz := FFont.Size;
   gColor := FFont.Color;

   if not isLast then
   begin
    gUnderline := (lInfo.Glyphs[gi].Style and 4) > 0;
    gStrikeOutDec := (lInfo.Glyphs[gi].Style and 8) > 0;
    if lInfo.Glyphs[gi].HasFontSize then
     gFontSz := lInfo.Glyphs[gi].FontSize;
    if lInfo.Glyphs[gi].HasColor then
     gColor := lInfo.Glyphs[gi].Color;
   end;

   // Underline segment tracking
   if gUnderline and (not inUnderline) then
   begin
    inUnderline := True;
    ulStartX := X + decCursor;
    ulFontSz := gFontSz;
    ulColor := gColor;
   end
   else if ((not gUnderline) or isLast or (gColor <> ulColor)) and inUnderline then
   begin
    ulEndX := X + decCursor;
    if gUnderline and isLast then
     ulEndX := X + decCursor + lInfo.Glyphs[gi-1].XAdvance;
    PenStyle:=0;
    PenWidth:=Round((ulFontSz/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
    PenColor:=ulColor;
    PosLine:=Round(CONS_UNDERLINEPOS*(ulFontSz/CONS_PDFRES*FResolution));
    Line(Round(ulStartX),Y-fontSizeOffset+PosLine,Round(ulEndX),Y-fontSizeOffset+PosLine);
    inUnderline := gUnderline;
    if gUnderline then
    begin
     // The same line in the color of the next text
     ulStartX := X + decCursor;
     ulColor := gColor;
    end;
   end;

   // StrikeOut segment tracking
   if gStrikeOutDec and (not inStrikeOutDec) then
   begin
    inStrikeOutDec := True;
    soStartX := X + decCursor;
    soFontSz := gFontSz;
    soColor := gColor;
   end
   else if ((not gStrikeOutDec) or isLast or (gColor <> soColor)) and inStrikeOutDec then
   begin
    soEndX := X + decCursor;
    if gStrikeOutDec and isLast then
     soEndX := X + decCursor + lInfo.Glyphs[gi-1].XAdvance;
    PenStyle:=0;
    PenWidth:=Round((soFontSz/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
    PenColor:=soColor;
    PosLine:=Round(CONS_STRIKEOUTPOS*(soFontSz/CONS_PDFRES*FResolution));
    Line(Round(soStartX),Y-fontSizeOffset+PosLine,Round(soEndX),Y-fontSizeOffset+PosLine);
    inStrikeOutDec := gStrikeOutDec;
    if gStrikeOutDec then
    begin
     // The same line in the color of the next text
     soStartX := X + decCursor;
     soColor := gColor;
    end;
   end;

   if not isLast then
    decCursor := decCursor + lInfo.Glyphs[gi].XAdvance;
  end;
 end
{$ELSE}
 if (IsHtml) and (Length(lInfo.Glyphs) > 0) then
 begin
  var decCursor: Double := 0.0;
  var inUnderline: Boolean := False;
  var inStrikeOutDec: Boolean := False;
  var ulStartX: Double := 0;
  var soStartX: Double := 0;
  var ulFontSz: Single := FFont.Size;
  var soFontSz: Single := FFont.Size;
  var ulColor: Integer := FFont.Color;
  var soColor: Integer := FFont.Color;
  var fontSizeOffset: Integer := Round(FFont.Size / CONS_PDFRES * FResolution);
  var gCount: Integer := Length(lInfo.Glyphs);

  for var gi := 0 to gCount do
  begin
   var isLast: Boolean := (gi = gCount);
   var gUnderline: Boolean := False;
   var gStrikeOutDec: Boolean := False;
   var gFontSz: Single := FFont.Size;
   var gColor: Integer := FFont.Color;

   if not isLast then
   begin
    gUnderline := (lInfo.Glyphs[gi].Style and 4) > 0;
    gStrikeOutDec := (lInfo.Glyphs[gi].Style and 8) > 0;
    if lInfo.Glyphs[gi].HasFontSize then
     gFontSz := lInfo.Glyphs[gi].FontSize;
    if lInfo.Glyphs[gi].HasColor then
     gColor := lInfo.Glyphs[gi].Color;
   end;

   // Underline segment tracking
   if gUnderline and (not inUnderline) then
   begin
    inUnderline := True;
    ulStartX := X + decCursor;
    ulFontSz := gFontSz;
    ulColor := gColor;
   end
   else if ((not gUnderline) or isLast or (gColor <> ulColor)) and inUnderline then
   begin
    var ulEndX: Double := X + decCursor;
    if gUnderline and isLast then
     ulEndX := X + decCursor + lInfo.Glyphs[gi-1].XAdvance;
    PenStyle:=0;
    PenWidth:=Round((ulFontSz/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
    PenColor:=ulColor;
    PosLine:=Round(CONS_UNDERLINEPOS*(ulFontSz/CONS_PDFRES*FResolution));
    Line(Round(ulStartX),Y-fontSizeOffset+PosLine,Round(ulEndX),Y-fontSizeOffset+PosLine);
    inUnderline := gUnderline;
    if gUnderline then
    begin
     // The same line in the color of the next text
     ulStartX := X + decCursor;
     ulColor := gColor;
    end;
   end;

   // StrikeOut segment tracking
   if gStrikeOutDec and (not inStrikeOutDec) then
   begin
    inStrikeOutDec := True;
    soStartX := X + decCursor;
    soFontSz := gFontSz;
    soColor := gColor;
   end
   else if ((not gStrikeOutDec) or isLast or (gColor <> soColor)) and inStrikeOutDec then
   begin
    var soEndX: Double := X + decCursor;
    if gStrikeOutDec and isLast then
     soEndX := X + decCursor + lInfo.Glyphs[gi-1].XAdvance;
    PenStyle:=0;
    PenWidth:=Round((soFontSz/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
    PenColor:=soColor;
    PosLine:=Round(CONS_STRIKEOUTPOS*(soFontSz/CONS_PDFRES*FResolution));
    Line(Round(soStartX),Y-fontSizeOffset+PosLine,Round(soEndX),Y-fontSizeOffset+PosLine);
    inStrikeOutDec := gStrikeOutDec;
    if gStrikeOutDec then
    begin
     // The same line in the color of the next text
     soStartX := X + decCursor;
     soColor := gColor;
    end;
   end;

   if not isLast then
    decCursor := decCursor + lInfo.Glyphs[gi].XAdvance;
  end;
 end
{$ENDIF}
 else
 begin
  // Element-level underline (non-HTML or full-element underline)
  if FFont.Underline then
  begin
   PenStyle:=0;
   PenWidth:=Round((Font.Size/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
   PenColor:=FFont.Color;
   if Rotation=0 then
   begin
    Posline:=Round(CONS_UNDERLINEPOS*(Font.Size/CONS_PDFRES*FResolution));
    nliney:=Y+Posline;
    // Shaped output receives Y as baseline (TopPos includes the ascent) while the
    // underline constants are calibrated for Y = line top: compensate the font size
    // offset, same correction the HTML decorators apply.
    if shapedOutput then
     nliney:=nliney-Round(Font.Size/CONS_PDFRES*FResolution);
    Line(X,nliney,X+LineWidth,nliney);
   end
   else
   begin
    Y:=Y+Round(CONS_UNDERLINEPOS*(Font.Size/CONS_PDFRES*FResolution));
    rotrad:=Rotation/10*(2*PI/360);
    fsize:=CONS_UNDERLINEPOS*Font.Size/CONS_PDFRES*FResolution-Font.Size/CONS_PDFRES*FResolution;
    PosLineX1:=-Round(fsize*cos(rotrad));
    PosLineY1:=-Round(fsize*sin(rotrad));
    PosLineX2:=Round(LineWidth*cos(rotrad));
    PoslineY2:=-Round(LineWidth*sin(rotrad));
    Line(X+PosLineX1,Y+PosLineY1,X+PosLineX2,Y+PosLineY2);
    Y:=Y-Round(CONS_UNDERLINEPOS*(Font.Size/CONS_PDFRES*FResolution));
   end;
  end;
  if FFont.StrikeOut then
  begin
   PenStyle:=0;
   PenWidth:=Round((Font.Size/CONS_PDFRES*FResolution)*CONS_UNDERLINEWIDTH);
   PenColor:=FFont.Color;
   if Rotation=0 then
   begin
    Posline:=Round(CONS_STRIKEOUTPOS*(Font.Size/CONS_PDFRES*FResolution));
    nliney:=Y+Posline;
    // Same baseline compensation as the underline above.
    if shapedOutput then
     nliney:=nliney-Round(Font.Size/CONS_PDFRES*FResolution);
    Line(X,nliney,X+LineWidth,nliney);
   end
   else
   begin
    Y:=Y+Round(CONS_UNDERLINEPOS*(Font.Size/CONS_PDFRES*FResolution));
    rotrad:=Rotation/10*(2*PI/360);
    fsize:=CONS_UNDERLINEPOS*Font.Size/CONS_PDFRES*FResolution-Font.Size/CONS_PDFRES*FResolution;
    PosLineX1:=-Round(fsize*cos(rotrad));
    PosLineY1:=-Round(fsize*sin(rotrad));
    PosLineX2:=Round(LineWidth*cos(rotrad));
    PoslineY2:=-Round(LineWidth*sin(rotrad));
    fsize:=(1-CONS_STRIKEOUTPOS)*Font.Size/CONS_PDFRES*FResolution;
    PosLineX1:=X+PosLineX1;
    PosLineY1:=Y+PosLineY1;
    PosLineX2:=X+PosLineX2;
    PosLineY2:=Y+PosLineY2;
    PoslineX1:=PosLineX1-Round(fsize*sin(rotrad));
    PoslineY1:=PosLineY1-Round(fsize*cos(rotrad));
    PoslineX2:=PosLineX2-Round(fsize*sin(rotrad));
    PoslineY2:=PosLineY2-Round(fsize*cos(rotrad));
    Line(PoslineX1,PosLineY1,PosLineX2,PosLineY2);
   end;
  end;
 end;
end;

procedure TRpPDFCanvas.DrawImage(rec:TRect;abitmap:TStream;dpires:integer;
 tile:boolean;clip:boolean;intimageindex:integer);
var
 astream:TMemoryStream;
 // imagesize,infosize:DWORD;
 imagesize:integer;
 bitmapwidth,bitmapheight:integer;
{$IFDEF USEZLIB}
 FCompressionStream:TCompressionStream;
{$ENDIF}
 fimagestream:TMemoryStream;
 datastream:TMemoryStream;
 // tmpBitmap:TBitmap;
 // y: integer;
  aheight,awidth:integer;
 // pb: PByteArray;
  arect:TRect;
  isjpeg:Boolean;
  indexed:boolean;
  bitsperpixel,numcolors:integer;
  palette:string;
  imageindex:integer;
  format:string;
  newstream:boolean;
  propx,propy:double;
  W,H:integer;
begin
 arect:=rec;
 FFile.CheckPrinting;
 FImageStream:=TMemoryStream.Create;
 try
  format:='';
  indexed:=false;
  GetJPegInfo(abitmap,bitmapwidth,bitmapheight,format);
  isjpeg:=(format='JPEG');
  if isjpeg then
  begin
   // Read image dimensions
   fimagestream.SetSize(abitmap.size);
   fimagestream.LoadFromStream(abitmap);
   fimagestream.Seek(0,soFromBeginning);
   imagesize:=fimagestream.size;
  end
  else
  begin
   abitmap.Seek(0,soFromBeginning);
   if (format='BMP') then
   begin
    GetBitmapInfo(abitmap,bitmapwidth,bitmapheight,imagesize,FImageStream,indexed,bitsperpixel,numcolors,palette);
   end
   else
   begin

   end;
  end;
  if (dpires = -1) then
  begin
    propx:=(rec.Right-rec.Left)/bitmapwidth;
    propy:=(rec.Bottom-rec.Top)/bitmapheight;
    if (propy>propx) then
    begin
     H:=Round((rec.Bottom-rec.Top)*propx/propy);
     rec.Top:=rec.Top+((rec.Bottom-rec.Top)-H) div 2;
     rec.Bottom:=rec.Top+H;
    end
    else
    begin
     W:=Round((rec.Right-rec.Left)*propy/propx);
     rec.Left:=rec.Left+((rec.Right-rec.Left)-W) div 2;
     rec.Right:=rec.Left+W;
    end;
    arect:=rec;
  end
  else
  if dpires>0 then
  begin
   rec.Right:=rec.Left+Round(bitmapwidth/dpires*FResolution);
   rec.Bottom:=rec.Top+Round(bitmapheight/dpires*FResolution);
  end;
  newstream:=true;
  if intimageindex>=0 then
  begin
   imageindex:=FImageIndexes.IndexOf(IntToStr(intimageindex));
   if imageindex>=0 then
   begin
    imageindex:=integer(FImageIndexes.Objects[imageindex]);
    newstream:=false;
   end
   else
   begin
    FFile.FImageCount:=FFile.FImageCount+1;
    imageindex:=FFile.FImageCount;
    FimageIndexes.AddObject(IntToStr(intimageindex),TObject(imageindex));
   end;
  end
  else
  begin
   FFile.FImageCount:=FFile.FImageCount+1;
   imageindex:=FFile.FImageCount;
  end;
  SWriteLine(FFile.FsTempStream,'q');
  if clip then
  begin
   // Clipping rectangle
   SWriteLine(FFile.FsTempStream,UnitsToTextX(ARect.Left)+' '+UnitsToTextY(ARect.Top)+
   ' '+UnitsToTextX(ARect.Right-ARect.Left)+' '+UnitsToTextX(-(ARect.Bottom-ARect.Top))+' re');
   SWriteLine(FFile.FsTempStream,'h'); // ClosePath
   SWriteLine(FFile.FsTempStream,'W'); // Clip
   SWriteLine(FFile.FsTempStream,'n'); // NewPath
  end;
  awidth:=rec.Right-rec.Left;
  aheight:=rec.Bottom-rec.Top;
  if awidth<=0 then
   tile:=false;
  if aheight<=0 then
   tile:=false;
  repeat
   rec.Left:=ARect.Left;
   rec.Right:=ARect.Left+awidth;
   repeat
    SWriteLine(FFile.FsTempStream,'q');
    // Translate
    SWriteLine(FFile.FsTempStream,'1 0 0 1 '
     +UnitsToTextX(rec.Left)+
     ' '+UnitsToTextY(rec.Bottom)+' cm');
    // Scale
    SWriteLine(FFile.FsTempStream,UnitsToTextX(rec.Right-rec.Left)+
     ' 0 0  '+UnitsToTextX(rec.Bottom-rec.Top)+' 0 0 cm');
    SWriteLine(FFile.FsTempStream,'/Im'+IntToStr(imageindex)+' Do');
    SWriteLine(FFile.FsTempStream,'Q');
    if not tile then
     break;
    rec.Left:=rec.Left+awidth;
    rec.Right:=rec.Left+awidth;
    if (Rec.Right>ARect.Right+awidth) then
     break;
   until false;
   if not tile then
    break;
   rec.Top:=rec.Top+aheight;
   rec.Bottom:=rec.Top+aheight;
   if (Rec.Bottom>ARect.Bottom+aheight) then
    break;
  until false;
  SWriteLine(FFile.FsTempStream,'Q');
  // Saves the bitmap to temp bitmaps
  if newstream then
  begin
   // The data first, compressed or not: /Length is the number of bytes
   // between stream and endstream, not the size of the bitmap
   datastream:=TMemoryStream.Create;
   try
    FImageStream.Seek(0,soFrombeginning);
 {$IFDEF USEZLIB}
    if ((FFile.FCompressed) and (not isjpeg)) then
    begin
     FCompressionStream := TCompressionStream.Create(clDefault,datastream);
     try
      CopyStreamContent(FImageStream, FCompressionStream);
     finally
      FCompressionStream.Free;
     end;
    end
    else
 {$ENDIF}
     FImageStream.SaveToStream(datastream);
    astream:=TMemoryStream.Create;
    FFile.FBitmapStreams.Add(astream);
    SWriteLine(astream,'<< /Type /XObject');
    SWriteLine(astream,'/Subtype /Image');
    SWriteLine(astream,'/Width '+IntToStr(bitmapwidth));
    SWriteLine(astream,'/Height '+IntToStr(bitmapheight));
    if indexed then
    begin
     SWriteLine(astream,'/ColorSpace');
     SWriteLine(astream,'[/Indexed');
     SWriteLine(astream,'/DeviceRGB '+IntToStr(numcolors));
     SWriteLine(astream,palette);
     SWriteLine(astream,']');
     SWriteLine(astream,'/BitsPerComponent '+IntToStr(bitsperpixel))
    end
    else
    begin
     SWriteLine(astream,'/ColorSpace /DeviceRGB');
     SWriteLine(astream,'/BitsPerComponent 8');
    end;
    SWriteLine(astream,'/Length '+IntToStr(datastream.Size));
    SWriteLine(astream,'/Name /Im'+IntToStr(imageindex));
    if isjpeg then
    begin
     SWriteLine(astream,'/Filter [/DCTDecode]');
    end
    else
    begin
 {$IFDEF USEZLIB}
     if FFile.FCompressed then
      SWriteLine(astream,'/Filter [/FlateDecode]');
 {$ENDIF}
    end;
    SWriteLine(astream,'>>');
    SWriteLine(astream,'stream');
    datastream.SaveToStream(astream);
   finally
    datastream.Free;
   end;
  end;
 finally
  FImageStream.Free;
 end;
end;



{$IFDEF DOTNETD}
function TRpPDFCanvas.CalcCharWidth(charcode:Widechar;fontdata:TRpTTFontData):double;
var
 intvalue:Byte;
 defaultwidth:integer;
 aarray:TWinAnsiWidthsArray;
 isdefault:boolean;
begin
 defaultwidth:=Default_Font_Width;
 isdefault:=true;
 if charcode in [#0,#13,#10] then
 begin
  Result:=0;
  exit;
 end;
 if (FFont.Name in [poLinked,poEmbedded]) then
 begin
  // Ask for font size
  Result:=InfoProvider.GetCharWidth(Font,fontdata,charcode);
  Result:=Result*FFont.Size/1000;
  exit;
 end
 else
 if (FFont.Name=poHelvetica) then
 begin
  isdefault:=false;
  if FFont.Bold then
  begin
   if FFont.Italic then
    aarray:=Helvetica_BoldItalic_Widths
   else
    aarray:=Helvetica_Bold_Widths;
  end
  else
   if FFont.Italic then
    aarray:=Helvetica_Italic_Widths
   else
    aarray:=Helvetica_Widths;
 end
 else
 if (FFont.Name=poTimesRoman) then
 begin
  isdefault:=false;
  if FFont.Bold then
  begin
   if FFont.Italic then
    aarray:=TimesRoman_BoldItalic_Widths
   else
    aarray:=TimesRoman_Bold_Widths;
  end
  else
   if FFont.Italic then
    aarray:=TimesRoman_Italic_Widths
   else
    aarray:=TimesRoman_Widths;
 end;
 intvalue:=Byte(charcode);
 if (isdefault or (intvalue<32)) then
  Result:=defaultwidth
 else
  Result:=aarray[intvalue];
 Result:=Result*FFont.Size/1000;
end;
{$ENDIF}


{$IFNDEF DOTNETD}
function TRpPDFCanvas.CalcCharWidth(charcode:Widechar;fontdata:TRpTTFontData):double;
var
 intvalue:Byte;
 defaultwidth:integer;
 aarray:PWinAnsiWidthsArray;
 isdefault:boolean;
begin
  aarray:=nil;
  defaultwidth:=Default_Font_Width;
  isdefault:=true;
  if CharInSet(charcode,[#0,#13,#10]) then
  begin
   Result:=0;
   exit;
  end;
  if (FFont.Name in [poLinked,poEmbedded]) then
  begin
   // Ask for font size
   Result:=InfoProvider.GetCharWidth(Font,fontdata,charcode);
   Result:=Result*FFont.Size/1000;
   exit;
  end
  else
  if (FFont.Name=poHelvetica) then
  begin
   aarray:=@Helvetica_Widths;
   isdefault:=false;
   if FFont.Bold then
   begin
    if FFont.Italic then
     aarray:=@Helvetica_BoldItalic_Widths
    else
     aarray:=@Helvetica_Bold_Widths
   end
   else
    if FFont.Italic then
     aarray:=@Helvetica_Italic_Widths;
  end
  else
  if (FFont.Name=poTimesRoman) then
  begin
   aarray:=@TimesRoman_Widths;
   isdefault:=false;
   if FFont.Bold then
   begin
    if FFont.Italic then
     aarray:=@TimesRoman_BoldItalic_Widths
    else
     aarray:=@TimesRoman_Bold_Widths
   end
   else
    if FFont.Italic then
     aarray:=@TimesRoman_Italic_Widths;
  end;
  intvalue:=Byte(charcode);
  if (isdefault or (intvalue<32)) then
   Result:=defaultwidth
  else
   Result:=aarray^[intvalue];
  Result:=Result*FFont.Size/1000;
end;
{$ENDIF}

procedure TRpPDFCanvas.GetStdLineSpacing(var linespacing, leading, ascent: integer);
begin
  StdLineSpacingOf(FFont.Name,linespacing,leading,ascent);
end;

procedure TRpPDFCanvas.StdLineSpacingOf(AFont:TRpType1Font;var linespacing, leading, ascent: integer);
begin
  case AFont of
    poHelvetica:
      begin
        linespacing := 1270;
        leading := 150;
        ascent := 718;
      end;
    poCourier:
      begin
        linespacing := 1265;
        leading := 133;
        ascent := 629;
      end;
    poTimesRoman:
      begin
        linespacing := 1257;
        leading := 150;
        ascent := 683;
      end;
    poSymbol:
      begin
        linespacing := 1450;
        leading := 255;
        ascent := 1010;
      end;
    poZapfDingbats:
      begin
        linespacing := 1200;
        leading := 0;
        ascent := 820;
      end;
    else
      begin
        linespacing := 1270;
        leading := 200;
        ascent := 700;
      end;
  end;
  ascent:=Round(ascent*1);
end;


function TRpPDFCanvas.TextExtent(const Text:WideString;var Rect:TRect;
 wordbreak:boolean;singleline:boolean;rightToLeft: boolean; IsHtml: Boolean = False): TRpLineInfoArray;
begin
 PromoteToUnicodeFontIfNeeded(Text);
 if (rightToLeft) or (IsHtml) then
 begin
  Font.Name:=poEmbedded;
  GetTTFontData;
  Result:=InfoProvider.TextExtent(Text,rect,Self.GetTTFontData,Font,wordbreak,singleline,Font.Size,IsHtml,
   rightToLeft);
 end
 else if ForceComplexShaping or NeedsComplexShaping(Text) then
 begin
  // Forced shaping for plain text (and text of a complex script, always): the
  // shaper needs a TrueType font, promote standard Type1 fonts to linked, then
  // measure with per-glyph advances so TextOut/ExtTextOutW can reproduce
  // identical positions.
  if not (Font.Name in [poLinked,poEmbedded]) then
   Font.Name:=poLinked;
  GetTTFontData;
  Result:=InfoProvider.TextExtent(Text,rect,Self.GetTTFontData,Font,wordbreak,singleline,Font.Size,IsHtml,
   rightToLeft);
 end
 else
 begin
  Result:=TextExtentSimple(Text,Rect,wordbreak,singleline);
 end;
end;


function TRpPDFCanvas.TextExtentSimple(const Text:WideString;var Rect:TRect;
 wordbreak:boolean;singleline:boolean): TRpLineInfoArray;
var
 astring:widestring;
 i:integer;
 asize:double;
 arec:TRect;
 position:integer;
 info:TRpLineInfo;
 maxwidth:double;
 newsize:double;
 recwidth:double;
 linebreakpos:integer;
 nextline:boolean;
 alastsize:double;
 lockspace:boolean;
 createsnewline:boolean;
 havekerning:boolean;
 adata:TRpTTFontData;
 kerningamount:integer;
 linespacing:integer;
 offset:integer;
 incomplete:boolean;
 charsProcessed: integer;
 leading:integer;
 ascent:integer;
 stdmeasured:boolean;
begin
 havekerning:=false;
 // A standard font measured as PDF 1.4 (embedded here)
 stdmeasured:=MeasuredAsPDF14 and (not (MeasuredFont in [poLinked,poEmbedded]));
 if stdmeasured then
  StdLineSpacingOf(MeasuredFont,linespacing,leading,ascent);
 adata:=GetTTFontData;
 if stdmeasured then
 begin
  if assigned(adata) and adata.havekerning then
   havekerning:=true;
 end
 else
 if assigned(adata) then
 begin
  if adata.havekerning then
   havekerning:=true;
  if (PDFConformance > PDF_1_4) and (not MeasuredAsPDF14) then
  begin
   linespacing:=adata.Height;
  end
  else
  begin
    linespacing:=adata.Ascent-adata.Descent+adata.Leading;
  end;
  ascent:=adata.Ascent;
  leading:=adata.Leading;
  //WriteToStdError(adata.FamilyName +  ' NoBidi Ascent-Descent+Leading: '+IntToStr(lineSpacing)+chr(10));
 end
 else
 begin
  GetStdLineSpacing(linespacing,leading,ascent);
  //WriteToStdError('No family'  +  ' NoBidi Ascent-Descent+Leading: '+IntToStr(lineSpacing)+chr(10));
 end;
 if (PDFConformance > PDF_1_4) and (not MeasuredAsPDF14) then
 begin
  linespacing:=Round(linespacing*FFont.Size*20/1000);
 end
 else
 begin
  linespacing:=Round(((linespacing)/100000)*FResolution*FFont.Size*1.25);
 end;
 leading:=Round(leading*FFont.Size*20/1000);
 ascent:=Round(ascent*FFont.Size*20/1000);
// if Assigned(adata) then
//   WriteToStdError(adata.FamilyName +  ' NoBidi Font Size: '+IntToStr(Round(FFont.Size))+ ' LineSpacing: '+IntTostr(linespacing)+chr(10))
// else
//   WriteToStdError('No family' + ' Font Size: '+IntToStr(Round(FFont.Size))+ ' LineSpacing: '+IntTostr(linespacing)+chr(10));



 createsnewline:=false;
 astring:=Text;
 arec:=Rect;
 arec.Left:=0;
 arec.Top:=0;
 arec.Bottom:=0;
 asize:=0;
 position:=1;
 offset:=0;
 linebreakpos:=0;
 maxwidth:=0;
 recwidth:=(rect.Right-rect.Left)/FResolution*CONS_PDFRES;
 nextline:=false;
 i:=1;
 alastsize:=0;
 lockspace:=false;
 charsprocessed := 0;
 SetLength(Result,0);
 while i<=Length(astring) do
 begin
  incomplete:=false;
  newsize:=CalcCharWidth(astring[i],adata);
  if havekerning then
  begin
   if i<Length(astring) then
   begin
    kerningamount:=infoprovider.GetKerning(Font,adata,astring[i],astring[i+1]);
    newsize:=newsize-(kerningamount*FFont.Size/1000);
   end;
  end;
  if (Not CharInSet(astring[i],[' ',#10,#13])) then
   lockspace:=false;
  if wordbreak then
  begin
   if asize+newsize>recwidth then
   begin
    if linebreakpos>0 then
    begin
     i:=linebreakpos;
     nextline:=true;
     asize:=alastsize;
     linebreakpos:=0;
    end
    else
    begin
     nextline := true;
     if length(astring)>1 then
     begin
     incomplete:=true;
     end;
     linebreakpos := 0;
    end;
   end
   else
   begin
    if CharInSet(astring[i],['-',' ']) then
    begin
     linebreakpos:=i;
     if astring[i]=' ' then
     begin
      if not lockspace then
      begin
       alastsize:=asize;
       lockspace:=true;
      end;
      asize:=asize+newsize;
     end
     else
     begin
      asize:=asize+newsize;
      alastsize:=asize;
     end;
    end
    else
     asize:=asize+newsize;
   end;
  end
  else
  begin
   asize:=asize+newsize;
  end;
  if not singleline then
  begin
   if (astring[i]=#10) then
   begin
    if (i>1) then
     if (astring[i-1]=#13) then
      offset:=1
     else
      offset:=0;
    nextline:=true;
    createsnewline:=true;
   end
   else
   if (astring[i]=#13) then
   begin
    if (i<Length(astring)) then
    begin
     if (astring[i+1]=#10) then
     begin
      offset:=1;
      Inc(i);
      nextline:=true;
      createsnewline:=true;
     end;
    end;
   end
  end;
  if asize>maxwidth then
   maxwidth:=asize;
  if nextline then
  begin
   nextline:=false;
   info.Position:=position;
   info.Size:=i-position-offset;
   info.Width:=Round((asize)/CONS_PDFRES*FResolution);
//   info.height:=Round((Font.Size)/CONS_PDFRES*FResolution);
   info.height:=linespacing;
//   info.TopPos:=arec.Bottom-leading;
   info.TopPos:=Length(Result)*linespacing;
   info.lastline:=createsnewline;
   info.Align:=rtaNone;
   arec.Bottom:=arec.Bottom+info.height;
   asize:=0;
   offset:=0;
   if (incomplete) then
    i:=i-1;
   position:=i+1;
           SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := info;
   createsnewline:=false;
   // Skip only one blank char
   if (incomplete) then
     if i<Length(astring) then
      if astring[i+1]=WideChar(' ') then
      begin
      inc(i);
      position:=i+1;
      end;
  end;
  inc(i);
 end;
 arec.Right:=Round((maxwidth+1)/CONS_PDFRES*FResolution);
 if Position<=Length(astring) then
 begin
  info.Position:=position;
  info.Size:=Length(astring)-position+1-offset;
  info.Width:=Round((asize+1)/CONS_PDFRES*FResolution);
  info.height:=linespacing;
  // info.TopPos:=arec.Bottom-leading;
  info.TopPos:=Length(Result)*linespacing;
  arec.Bottom:=arec.Bottom+info.height;
  info.lastline:=true;
  info.Align:=rtaNone;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := info;
 end;
 if (charsprocessed>0) then
//    arec.Bottom:=arec.Bottom+leading;
    arec.Bottom:=arec.Bottom;
 rect:=arec;

end;


const
  BI_RGB = 0;
  BI_RLE8 = 1;
  BI_RLE4 = 2;
  BI_BITFIELDS = 3;

  MAX_BITMAPHEADERSIZE=32000;



type
 TBitmapInfoHeader = packed record
   biSize: DWORD;
   biWidth: Longint;
   biHeight: Longint;
   biPlanes: Word;
   biBitCount: Word;
   biCompression: DWORD;
   biSizeImage: DWORD;
   biXPelsPerMeter: Longint;
   biYPelsPerMeter: Longint;
   biClrUsed: DWORD;
   biClrImportant: DWORD;
 end;
 PBitmapInfoHeader = ^TBitmapInfoHeader;


 TBitmapFileHeader = packed record
  bfType: Word;
  bfSize: DWORD;
  bfReserved1: Word;
  bfReserved2: Word;
  bfOffBits: DWORD;
 end;
 PBitmapFileHeader = ^TBitmapFileHeader;

 TRGBTriple = packed record
  rgbtBlue: Byte;
  rgbtGreen: Byte;
  rgbtRed: Byte;
 end;
 PRGBTriple = ^TRGBTriple;
 TRGBQuad = packed record
  rgbBlue: Byte;
  rgbGreen: Byte;
  rgbRed: Byte;
  rgbReserved: Byte;
 end;
 PRGBQuad = ^TRGBQuad;

 TBitmapCoreHeader = packed record
    bcSize: DWORD;
    bcWidth: Word;
    bcHeight: Word;
    bcPlanes: Word;
    bcBitCount: Word;
  end;
 PBitmapCoreHeader = ^TBitmapCoreHeader;



{$IFDEF DOTNETD}
procedure GetBitmapInfo(stream:TStream;var width,height,imagesize:integer;FMemBits:TMemoryStream;;var mono:boolean);
var
 fileheader:TBitmapFileHeader;
 bitmapinfo:TBitmapInfoHeader;
 coreheader:TBitmapCoreHeader;
 bsize:DWORD;
 readed:longint;
 numcolors:integer;
 bitcount:integer;
 iscoreheader:boolean;
 qcolors:array of TRGBQuad;
 tcolors:array of TRGBTriple;
 values:array of TRGBTriple;
 qvalues:array of TRGBQuad;
 indexvalues:array of Byte;
 acolors:array of Byte;
 avalues:array of Byte;
// orgvalues:array of TRGBQuad;
procedure GetDIBBitsNet;
var
 bitmap:TBitmap;
 bits:TBytes;
 bitmapinfoptr,abits:Intptr;
 abitmapinfo:tagBitmapinfo;
begin
 bitmap:=TBitmap.Create;
 try
  bitmap.HandleType:=bmDIB;
  bitmap.PixelFormat:=pf32bit;
//  bitmapinfoptr:=nil;
  bitmapinfoptr:=Marshal.AllocHGlobal(sizeof(BitmapInfo));
  Marshal.StructureToPtr(BitmapInfo,BitmapinfoPtr,true);
  stream.Seek(0,soFromBeginning);
  bitmap.LoadFromStream(stream);
  SetLength(bits,bitmap.width*bitmap.Height*3);
//  if not GetDIB(bitmap.Handle,bitmap.Palette,bitmapinfoptr,bits) then
//   RaiseLastOsError;
  abitmapinfo.bmiHeader.biSize:=sizeof(abitmapinfo.bmiHeader);
  abitmapinfo.bmiheader.biWidth:=bitmapinfo.biWidth;
  abitmapinfo.bmiheader.biHeight:=bitmapinfo.biHeight;
  abitmapinfo.bmiheader.biPlanes:=bitmapinfo.biPlanes;
  abitmapinfo.bmiheader.biBitCount:=bitmapinfo.biBitCount;
  abitmapinfo.bmiHeader.biCompression:=bitmapinfo.biCompression;
  abitmapinfo.bmiHeader.biSizeImage:=bitmapinfo.biSizeImage;
  abitmapinfo.bmiHeader.biXPelsPerMeter:=bitmapinfo.biXPelsPerMeter;
  abitmapinfo.bmiHeader.biYPelsPerMeter:=bitmapinfo.biYPelsPerMeter;
  abitmapinfo.bmiHeader.biClrUsed:=bitmapinfo.biClrUsed;
  abitmapinfo.bmiHeader.biClrImportant:=bitmapinfo.biClrImportant;


  if GetDIBits(CreateCompatibleDC(0),bitmap.handle,0,bitmap.height,abits,abitmapinfo,DIB_RGB_COLORS)=0 then
   RaiseLastOsError;
  FMemBits.Write(bits,Length(bits));
 finally
  bitmap.Free;
 end;
end;

function bytestofileheader(const abytes:TBytes):TBitmapFileHeader;
begin
 Result.bfType := System.BitConverter.ToUInt16(ABytes, 0);
 Result.bfSize := System.BitConverter.ToUInt32(ABytes, sizeof(Result.bfType));
 Result.bfReserved1 := System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bfType)+sizeof(Result.bfSize));
 Result.bfReserved2 := System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bfType)+sizeof(Result.bfSize)+sizeof(Result.bfReserved1));
 Result.bfOffBits := System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bfType)+sizeof(Result.bfSize)+sizeof(Result.bfReserved1)+
  sizeof(Result.bfReserved2));
end;


function bytestocoreheader(const abytes:TBytes):TBitmapCoreheader;
begin
 Result.bcSize := System.BitConverter.ToUInt32(ABytes, 0);
 Result.bcWidth := System.BitConverter.ToUInt16(ABytes, sizeof(Result.bcSize));
 Result.bcHeight:= System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bcSize)+sizeof(Result.bcWidth));
 Result.bcPlanes:=System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bcSize)+sizeof(Result.bcWidth)+sizeof(Result.bcHeight));
 Result.bcBitCount:=System.BitConverter.ToUInt16(ABytes,
  sizeof(Result.bcSize)+sizeof(Result.bcWidth)+sizeof(Result.bcHeight)+
   sizeof(Result.bcPlanes));
end;

function bytestobitmapinfo(const abytes:TBytes):TBitmapInfoHeader;
var
 currindex:integer;
begin
 currindex:=0;
 Result.biSize:=System.BitConverter.ToUInt32(ABytes, 0);
 currindex:=sizeof(Result.biSize);
 Result.biWidth:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biWidth);
 Result.biHeight:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biHeight);
 Result.biPlanes:=System.BitConverter.ToUInt16(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biPlanes);
 Result.biBitCount:=System.BitConverter.ToUInt16(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biBitCount);
 Result.biCompression:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biCompression);
 Result.biSizeImage:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biSizeImage);
 Result.biXPelsPerMeter:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biXPelsPerMeter);
 Result.biYPelsPerMeter:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biYPelsPerMeter);
 Result.biClrUsed:=System.BitConverter.ToUInt32(ABytes, currindex);
 currindex:=currindex+sizeof(Result.biClrUsed);
 Result.biClrImportant:=System.BitConverter.ToUInt32(ABytes, currindex);
end;


begin
 SetLength(avalues,sizeof(fileheader));
 readed:=stream.Read(avalues,sizeof(fileheader));
 if readed<>sizeof(fileheader) then
  Raise Exception.Create(SRpBadBitmapFileHeader);
 fileheader:=bytestofileheader(avalues);
 // The header must contain 'BM'
 if fileheader.bfType<>19778 then
  Raise Exception.Create(SRpBadBitmapFileHeader);

 // read de size of bitmapinfo
 readed:=stream.Read(bsize,sizeof(bsize));
 if readed<>sizeof(bsize) then
  Raise Exception.Create(SRpBadBitmapFileHeader);
 if ((bsize<2) or (bsize>MAX_BITMAPHEADERSIZE)) then
  Raise Exception.Create(SRpInvalidBitmapHeaderSize);
 iscoreheader:=false;
 if bsize<15 then
  iscoreheader:=true;
 readed:=stream.Seek(sizeof(fileheader),soFromBeginning);
 // Allocates memory
 if iscoreheader then
 begin
  SetLength(avalues,bsize);
  // Reads the pbitmapinfo
  readed:=stream.Read(avalues,bsize);
  if DWORD(readed)<>bsize then
   Raise Exception.Create(SRpBadBitmapStream);
  coreheader:=bytestocoreheader(avalues);
  width:=coreheader.bcWidth;
  height:=coreheader.bcheight;
  imagesize:=width*height*3;
  bitcount:=coreheader.bcBitCount;
  if Assigned(FMemBits) then
   GetDIBBitsNet;
 end
 else
 begin
  SetLength(avalues,bsize);
  // Reads the pbitmapinfo
  readed:=stream.Read(avalues,bsize);
  if DWORD(readed)<>bsize then
   Raise Exception.Create(SRpBadBitmapStream);
  bitmapinfo:=bytestobitmapinfo(avalues);

  width:=bitmapinfo.biWidth;
  height:=bitmapinfo.biheight;
  bitcount:=bitmapinfo.biBitCount;
   // Check support for BI_RGB
   if (Not (bitmapinfo.biCompression in [BI_BITFIELDS,BI_RGB])) then
   begin
    // this are BI_RLE4 or BI_RLE8
    Raise Exception.Create(SRpRLECompBitmapPDF);
   end
   else
   begin
    imagesize:=width*height*3;
    if (bitcount=1) then
     Raise Exception.Create(SRpMonochromeBitmapPDF);
    if Assigned(FMemBits) then
     GetDIBBitsNet;
   end;
 end;
end;
{$ENDIF}

{$IFNDEF DOTNETD}
procedure GetBitmapInfo(stream:TStream;var width,height,imagesize:integer;FMemBits:TMemoryStream;
  var indexed:boolean;var bitsperpixel,usedcolors:integer;var palette:string);
var
 fileheader:TBitmapFileHeader;
 pbitmapinfo:PBitmapInfoHeader;
 pcoreheader:PBitmapCoreHeader;
 bsize:DWORD;
 readed:longint;
 numcolors:integer;
 bitcount:integer;
 coreheader:boolean;
 qcolors:array of TRGBQuad;
 tcolors:array of TRGBTriple;
 values:array of TRGBTriple;
 qvalues:array of TRGBQuad;
// orgvalues:array of TRGBQuad;
 module:integer;
procedure GetDIBBits;
var
 y,scanwidth:integer;
// dc:HDC;
 toread:integer;
 buffer:array of Byte;
 divider:byte;
 origwidth:integer;
 acolor:integer;
 bufdest:array of Byte;
 linewidth:integer;
 bcolor,rcolor,gcolor:Byte;
 num,num2:Word;
 h:integer;

{
 position:integer;
 index:Byte;
 pixvalue:byte;
 HDC:integer;
 aqcolor:TRGBQuad;
 desp:byte;
 atcolor:TRGBTriple;
 abyte,amask:byte;
 abyteindex:integer;
}
begin
 palette:='';
 if numcolors>0 then
 begin
  if coreheader then
  begin
   SetLength(tcolors,numcolors);
   readed:=stream.Read(tcolors[0],sizeof(TRGBTriple)*numcolors);
   if readed<>sizeof(TRGBTriple)*numcolors then
    Raise Exception.Create(SRpInvalidBitmapPalette);
   palette:='';
   for y:=0 to numcolors-1 do
   begin
    acolor:=(tcolors[y].rgbtRed shl 16)+(tcolors[y].rgbtGreen shl 8)+tcolors[y].rgbtBlue;
    if length(palette)=0 then
     palette:='<'+Format('%6.6x',[acolor])
    else
     palette:=palette+' '+Format('%6.6x',[acolor]);
   end;
   palette:=palette+'>';
  end
  else
  begin
   SetLength(qcolors,usedcolors);
   readed:=stream.Read(qcolors[0],sizeof(TRGBQuad)*usedcolors);
   if readed<>sizeof(TRGBQuad)*usedcolors then
    Raise Exception.Create(SRpInvalidBitmapPalette);
   palette:='';
   for y:=0 to usedcolors-1 do
   begin
    acolor:=(qcolors[y].rgbRed shl 16)+(qcolors[y].rgbGreen shl 8)+qcolors[y].rgbBlue;
    if length(palette)=0 then
     palette:='<'+Format('%6.6x',[acolor])
    else
     palette:=palette+' '+Format('%6.6x',[acolor]);
   end;
   palette:=palette+'>';
  end;
 end;
 // Go to position bits
 stream.Seek({sizeof(fileheader)+}fileheader.bfOffBits,soFromBeginning);
 if numcolors=0 then
 begin
  // read the values
  FMemBits.Clear;
  FMemBits.SetSize(Int64(imagesize));
  if bitcount=32 then
  begin
   SetLength(qvalues,imagesize);
   scanwidth:=width*4;
   toread:=0;
   module:=4;
  end
  else
  begin
   if bitcount=24 then
   begin
    SetLength(values,imagesize);
    scanwidth:=width*3;
    // Alignment to 32bit
    // Align to 32bit
    toread:=4-(scanwidth mod 4);
    if toread=4 then
     toread:=0;
    module:=3;
   end
   else
   begin
    SetLength(values,imagesize);
    scanwidth:=width*2;
    // Alignment to 32bit
    // Align to 32bit
    toread:=4-(scanwidth mod 4);
    if toread=4 then
     toread:=0;
    module:=2;
   end;
  end;
  scanwidth:=scanwidth+toread;
(*  if (bitcount>16) then
  begin
   for y:=height-1 downto 0 do
   begin
    if bitcount=32 then
    begin
     readed:=stream.Read(qvalues[y*width],scanwidth);
     if readed<>scanwidth then
      Raise Exception.Create(SRpBadBitmapStream);
    end
    else
    begin
     readed:=stream.Read(values[y*width],scanwidth);
     if readed<>scanwidth then
      Raise Exception.Create(SRpBadBitmapStream);
    end;
   end;
   for y:=0 to height-1 do
   begin
    for x:=0 to width-1 do
    begin
     if bitcount=32 then
     begin
      FMemBits.Write(qvalues[y*width+x].rgbRed,1);
      FMemBits.Write(qvalues[y*width+x].rgbGreen,1);
      FMemBits.Write(qvalues[y*width+x].rgbBlue,1);
     end
     else
     begin
      FMemBits.Write(values[y*width+x].rgbtRed,1);
      FMemBits.Write(values[y*width+x].rgbtGreen,1);
      FMemBits.Write(values[y*width+x].rgbtBlue,1);
     end;
    end;
   end;
  end
  else*)
  begin
   FMemBits.SetSize(Int64(width*height*3));
   linewidth:=width*3;
   SetLength(buffer,scanwidth);
	 SetLength(bufdest,linewidth);
	 for y := height - 1 downto 0 do
   begin
		readed := stream.Read(buffer[0],scanwidth);
    if readed<>scanwidth then
     Raise Exception.Create(SRpBadBitmapStream);
    FMemBits.Seek((width * 3) * y, soFromBeginning);
    if (bitcount>16) then
    begin
     for h:=0 to  width-1 do
     begin
			bufdest[h * 3] := buffer[module * h + 2];
			bufdest[h * 3 + 1] := buffer[module * h + 1];
			bufdest[h * 3 + 2] := buffer[module * h];
     end;
    end
    else
		if (bitsperpixel=15) then
		begin
		 // 5-5-5
		 for  h := 0 to width-1 do
     begin
			num:=Word(buffer[2*h]);
 		  num2:=Word(Word(buffer[2*h+1]) shl 8);
			num:=Word(num or num2);
			rcolor:=byte(num and $1F);
      gcolor := byte((num and $3FF) shr 5);
      bcolor := byte((num and $7FFF) shr 10);
			rcolor:=byte(Round(rcolor/31.0*255));
			gcolor:=byte(Round(gcolor/31.0*255));
			bcolor:=byte(Round(bcolor/31.0*255));
			bufdest[h * 3] := bcolor;
			bufdest[h * 3 + 1] :=  gcolor;
			bufdest[h * 3 + 2] := rcolor;
		 end
    end
    else
 	  begin
		 for  h := 0 to width-1 do
     begin
     	// 5-6-5
			num:=Word(buffer[2*h]);
 		  num2:=Word(Word(buffer[2*h+1]) shl 8);
			num:=Word(num or num2);
			rcolor:=byte(num and $1F);
      gcolor := byte((num and $7FF) shr 5);
      bcolor := byte((num) shr 11);
			rcolor:=byte(Round(rcolor/31.0*255));
			gcolor:=byte(Round(gcolor/63.0*255));
			bcolor:=byte(Round(bcolor/31.0*255));
			bufdest[h * 3] := bcolor;
			bufdest[h * 3 + 1] :=  gcolor;
			bufdest[h * 3 + 2] := rcolor;
     end;
    end;
 		FMemBits.Write(bufdest[0],linewidth);
   end;
  end;
  FMemBits.Seek(0, soFromBeginning);
  exit;
 end;
 case numcolors of
  2:
   divider:=8;
  16:
   divider:=2;
  256:
   divider:=1;
  else
   divider:=1;
 end;
 scanwidth:=width div divider;
 bitsperpixel:=bitcount;
 indexed:=true;
 if (width mod divider)>0 then
  scanwidth:=scanwidth+1;
 // bitmap file format is aligned on double word
 // the alignment must be removed from datafile
 origwidth:=scanwidth;
 while (scanwidth mod 4)>0 do
  scanwidth:=scanwidth+1;
 SetLength(buffer,scanwidth);
 FMemBits.Clear;
 FMemBits.SetSize(Int64(height*origwidth));
{ if numcolors=2 then
 begin
  amask:=$80;
  desp:=1;
 end
 else
 if numcolors=16 then
 begin
  amask:=$F0;
  desp:=4;
 end
 else
 begin
  amask:=$FF;
  desp:=0;
 end;
 hdc:=GetDC(0);
} for y:=height-1 downto 0 do
 begin
  stream.read(buffer[0],scanwidth);
  FMemBits.Seek(y*origwidth,soFromBeginning);
  FMemBits.Write(buffer[0],origwidth);
{  for x:=0 to width-1 do
  begin
   abyteindex:=(x div divider);
   abyte:=buffer[abyteindex] shl ((x mod divider)*desp);
   abyte:=abyte and amask;
   pixvalue:=abyte shr desp;
   if coreheader then
   begin
    atcolor:=tcolors[pixvalue];
    SetPixel(hdc,x,y,atcolor.rgbtBlue shl 16+atcolor.rgbtGreen shl 8+atcolor.rgbtRed);
   end
   else
   begin
    aqcolor:=qcolors[pixvalue];
    SetPixel(hdc,x,y,aqcolor.rgbBlue shl 16+aqcolor.rgbGreen shl 8+aqcolor.rgbRed);
   end;
  end;
}
 end;
 FMemBits.Seek(0,soFromBeginning);
 imagesize:=FMemBits.Size;
end;

begin
 indexed:=false;
 bitsperpixel:=8;
 usedcolors:=0;
 readed:=stream.Read(fileheader,sizeof(fileheader));
 if readed<>sizeof(fileheader) then
  Raise Exception.Create(SRpBadBitmapFileHeader);
 // The header must contain 'BM'
 if fileheader.bfType<>19778 then
  Raise Exception.Create(SRpBadBitmapFileHeader);

 // read de size of bitmapinfo
 readed:=stream.Read(bsize,sizeof(bsize));
 if readed<>sizeof(bsize) then
  Raise Exception.Create(SRpBadBitmapFileHeader);
 if ((bsize<2) or (bsize>MAX_BITMAPHEADERSIZE)) then
  Raise Exception.Create(SRpInvalidBitmapHeaderSize);
 coreheader:=false;
 if bsize<15 then
  coreheader:=true;
 readed:=stream.Seek(sizeof(fileheader),soFromBeginning);
 // Allocates memory
 if coreheader then
 begin
  pcoreheader:=AllocMem(bsize);
  try
   FillChar(pcoreheader^,bsize,0);
   // Reads the pbitmapinfo
   readed:=stream.Read(pcoreheader^,bsize);
   if DWORD(readed)<>bsize then
    Raise Exception.Create(SRpBadBitmapStream);
   width:=pcoreheader^.bcWidth;
   height:=pcoreheader^.bcheight;
   imagesize:=width*height*3;
   bitcount:=pcoreheader.bcBitCount;
   // Read color entries
   case bitcount of
    1:
     numcolors:=2;
    4:
     numcolors:=16;
    8:
     numcolors:=256;
    24:
     numcolors:=0;
    32:
     numcolors:=0;
    else
     Raise Exception.Create(SRpBitMapInfoHeaderBitCount+
      IntToStr(pcoreheader^.bcBitCount));
   end;
   if bitcount<24 then
    usedcolors:=numcolors;
   if Assigned(FMemBits) then
    GetDIBBits;
  finally
   FreeMem(pcoreheader);
  end;
 end
 else
 begin
  pbitmapinfo:=AllocMem(bsize);
  try
   FillChar(pbitmapinfo^,bsize,0);
   // Reads the pbitmapinfo
   readed:=stream.Read(pbitmapinfo^,bsize);
   if DWORD(readed)<>bsize then
    Raise Exception.Create(SRpBadBitmapStream);
   width:=pbitmapinfo^.biWidth;
   height:=pbitmapinfo^.biheight;
   bitcount:=pbitmapinfo^.biBitCount;
   // Check support for BI_RGB
   if (Not (pbitmapinfo^.biCompression in [BI_BITFIELDS,BI_RGB])) then
   begin
    // this are BI_RLE4 or BI_RLE8
    Raise Exception.Create(SRpRLECompBitmapPDF);
   end
   else
   begin
    imagesize:=width*height*3;
    // Read color entries
    case bitcount of
     1:
      numcolors:=2;
     4:
      numcolors:=16;
     8:
      numcolors:=256;
     24,16,15:
      numcolors:=0;
     32:
      numcolors:=0;
     else
      Raise Exception.Create(SRpBitMapInfoHeaderBitCount+
       IntToStr(pbitmapinfo^.biBitCount));
    end;
    if bitcount<15 then
    begin
     usedcolors:=pbitmapinfo^.biClrUsed;
     if usedcolors=0 then
      usedcolors:=numcolors;
    end;
    if Assigned(FMemBits) then
     GetDIBBits;
   end;
  finally
   FreeMem(pbitmapinfo);
  end;
 end;
 if (usedcolors>0) then
  usedcolors:=usedcolors-1;
end;
{$ENDIF}

const
  M_SOF0  = $C0;        { Start Of Frame N }
  M_SOF1  = $C1;        { N indicates which compression process }
  M_SOF2  = $C2;        { Only SOF0-SOF2 are now in common use }
  M_SOF3  = $C3;
  M_SOF5  = $C5;        { NB: codes C4 and CC are NOT SOF markers }
  M_SOF6  = $C6;
  M_SOF7  = $C7;
  M_SOF9  = $C9;
  M_SOF10 = $CA;
  M_SOF11 = $CB;
  M_SOF13 = $CD;
  M_SOF14 = $CE;
  M_SOF15 = $CF;
  M_SOI   = $D8;        { Start Of Image (beginning of datastream) }
  M_EOI   = $D9;        { End Of Image (end of datastream) }
  M_SOS   = $DA;        { Start Of Scan (begins compressed data) }
  M_COM   = $FE;        { COMment }



// Returns false if it's not a jpeg
procedure GetJPegInfo(astream:TStream;var width,height:integer;var format:string);
var
 c1, c2 : Byte;
 i1,i2:integer;
 readed:integer;
 marker:integer;

 function NextMarker:integer;
 var
   c:integer;
 begin
  { Find 0xFF byte; count and skip any non-FFs. }
  readed:=astream.Read(c1,1);
  if readed<1 then
   Raise Exception.Create(SRpSInvalidJPEG);
  c:=c1;
  while (c <> $FF) do
  begin
   readed:=astream.Read(c1,1);
   if readed<1 then
    Raise Exception.Create(SRpSInvalidJPEG);
   c := c1;
  end;
  { Get marker code byte, swallowing any duplicate FF bytes.  Extra FFs
    are legal as pad bytes, so don't count them in discarded_bytes. }
  repeat
   readed:=astream.Read(c1,1);
   if readed<1 then
    Raise Exception.Create(SRpSInvalidJPEG);
   c:=c1;
  until (c <> $FF);
  Result := c;
 end;

 procedure skip_variable;
 { Skip over an unknown or uninteresting variable-length marker }
 var
  alength:Integer;
  w:Word;
 begin
  { Get the marker parameter length count }
  readed:=astream.Read(w,2);
  if readed<2 then
   Raise Exception.Create(SRpSInvalidJPEG);
  alength:=Hi(w)+(Lo(w) shl 8);
  { Length includes itself, so must be at least 2 }
  if (alength < 2) then
   Raise Exception.Create(SRpSInvalidJPEG);
  Dec(alength, 2);
  { Skip over the remaining bytes }
  while (alength > 0) do
  begin
   readed:=astream.Read(c1,1);
   if readed<1 then
    Raise Exception.Create(SRpSInvalidJPEG);
   Dec(alength);
  end;
 end;

 procedure process_COM;
 var
  alength:Integer;
  comment:string;
  w:Word;
 begin
  { Get the marker parameter length count }
  readed:=astream.Read(w,2);
  if readed<2 then
   Raise Exception.Create(SRpSInvalidJPEG);
  alength:=Hi(w)+(Lo(w) shl 8);

   { Length includes itself, so must be at least 2 }
  if (alength < 2) then
   Raise Exception.Create(SRpSInvalidJPEG);
  Dec(alength, 2);
  comment := '';
  while (alength > 0) do
  begin
   readed:=astream.Read(c1,1);
   if readed<1 then
    Raise Exception.Create(SRpSInvalidJPEG);
   comment := comment + char(c1);
   Dec(alength);
  end;
 end;

 procedure process_SOFn;
 var
  alength:Integer;
  w:Word;
 begin
  readed:=astream.Read(w,2);
  if readed<2 then
   Raise Exception.Create(SRpSInvalidJPEG);
  // Skip length
 // alength:=Hi(w)+(Lo(w) shl 8);

  // data_precission skiped
  readed:=astream.Read(c1,1);
  if readed<1 then
   Raise Exception.Create(SRpSInvalidJPEG);
  // Height
  readed:=astream.Read(w,2);
  if readed<2 then
   Raise Exception.Create(SRpSInvalidJPEG);
  alength:=Hi(w)+(Lo(w) shl 8);
  Height:=alength;
  // Width
  readed:=astream.Read(w,2);
  if readed<2 then
   Raise Exception.Create(SRpSInvalidJPEG);
  alength:=Hi(w)+(Lo(w) shl 8);
  Width:=alength;
 end;


begin
 format:='JPEG'; 
 // Checks it's a jpeg image
 readed:=astream.Read(c1,1);
 if readed<1 then
 begin
  astream.seek(0,soFromBeginning);
  format:='';
  exit;
 end;
 i1:=c1;
 if i1<>$FF then
 begin
  format:='';
 end;
 readed:=astream.Read(c2,1);
 if readed<1 then
 begin
  astream.seek(0,soFromBeginning);
  format:='';
  exit;
 end;
 i2:=c2;
 if i2<>M_SOI then
 begin
  format:='';
  if ((c1=Ord('B')) AND (c2=Ord('M'))) then
  begin
   astream.seek(0,soFromBeginning);
   format:='BMP';
   exit;
  end;
  if ((c1=Ord('G')) AND (c2=Ord('I'))) then
  begin
   format:='GIF';
   astream.seek(0,soFromBeginning);
   exit;
  end;
  if ((c1=137) AND (c2=Ord('P'))) then
  begin
   format:='PNG';
   astream.seek(0,soFromBeginning);
   exit;
  end;
 end;
 if (not (format='JPEG')) then
 begin
  astream.seek(0,soFromBeginning);
  exit;
 end;
 width:=0;
 height:=0;
 // Read segments until M_SOS
 repeat
  marker := NextMarker;
  case marker of
   M_SOF0,		{ Baseline }
   M_SOF1,		{ Extended sequential, Huffman }
   M_SOF2,		{ Progressive, Huffman }
   M_SOF3,		{ Lossless, Huffman }
   M_SOF5,		{ Differential sequential, Huffman }
   M_SOF6,		{ Differential progressive, Huffman }
   M_SOF7,		{ Differential lossless, Huffman }
   M_SOF9,		{ Extended sequential, arithmetic }
   M_SOF10,		{ Progressive, arithmetic }
   M_SOF11,		{ Lossless, arithmetic }
   M_SOF13,		{ Differential sequential, arithmetic }
   M_SOF14,		{ Differential progressive, arithmetic }
   M_SOF15:		{ Differential lossless, arithmetic }
    begin
     process_SOFn;
     // Exit, no more info need
     marker:=M_SOS;
    end;
   M_SOS:			{ stop before hitting compressed data }
    begin
    end;
   M_EOI:			{ in case it's a tables-only JPEG stream }
    begin
    end;
   M_COM:
    process_COM;
   else			{ Anything else just gets skipped }
     skip_variable;		{ we assume it has a parameter count... }
  end;
 until ((marker=M_SOS) or (marker=M_EOI));
 astream.seek(0,soFromBeginning);
end;


procedure TRpPDFCanvas.FreeFonts;
var
 i:integer;
{$IFDEF FPC}
 adata: TRpTTFontData;
{$ENDIF}
begin
 for i:=0 to FFontTTData.Count-1 do
 begin
{$IFDEF FPC}
  adata := TRpTTFontData(FFontTTData.Objects[i]);
  if (adata <> nil) and (adata.fontdata <> nil) then
  begin
    try
      adata.fontdata.free;
    except
    end;
    adata.fontdata := nil;
  end;
{$ELSE}
  TRpTTFontData(FFontTTData.Objects[i]).fontdata.free;
{$ENDIF}
  FFontTTData.Objects[i].Free;
 end;
 FFontTTData.Clear;
end;


function TRpPDFCanvas.UpdateFonts:TRpTTFontData;
var
 searchname:string;
 adata:TRpTTFontData;
 index:integer;
begin
 Result:=nil;
 if (PDFConformance = PDF_1_4) then
 begin
   if Not (Font.Name in [poLinked,poEmbedded]) then
    exit;
 end;
 if Not Assigned(InfoProvider) then
  exit;
 searchname:=Font.GetPDFFontFamilyStyleKey;
 index:=FFontTTData.IndexOf(searchname);
 if index<0 then
 begin
   adata:=TRpTTFontData.Create;
   adata.fontdata:=TAdvFontData.Create;
   adata.embedded:=false;
   adata.Objectname:=searchname;
   FFontTTData.AddObject(searchname,adata);
   InfoProvider.FillFontData(Font,adata,'');
  if adata.fontdata.FontData.size>0 then
  begin
    // In PDF_A_3 all fonts must be embedded
    if (PDFConformance = PDF_A_3) then
    begin
      adata.embedded := true;
      Font.Name:=poEmbedded;
    end
    else
      adata.embedded:=Font.Name=poEmbedded;
    adata.IsUnicode:=true;
  end
  else
  begin
    if (PDFConformance = PDF_A_3) then
     raise Exception.Create('Font data empty, font can not be embeded');
    if (Font.Name in [poEmbedded,poLinked]) then
     adata.isunicode:=true;
  end;
  Result:=adata;
 end
 else
  Result:=TRpTTFontData(FFontTTData.Objects[index]);
end;

procedure TRpPDFFile.SetFontType;
var
 i:integer;
 adata:TRpTTFontData;
 aunicodecount,index,acount:integer;
 currentindex,nextindex:integer;
 awidths:string;
 cmaphead,fromTo:AnsiString;
 FCMapStream:TMemoryStream;
 FontStream:TMemoryStream;
 yadeclarados:TDictionary<Integer,Boolean>;
 sustituidos:TList<Integer>;
{$IFDEF FPC}
 // In FPC `glyphText` holds UTF-8 (TextoDeCadaGlifo): the CMap is written in
 // UTF-16 code units, so it is decoded first
 destino:UnicodeString;
 destinoU8:string;
{$ELSE}
 destino:string;
{$ENDIF}
 ginfo:TGlyphInfo;
 g,k,desde,cuantos:integer;
 propios:TList<Integer>;
 cidmapIndex:integer;
 cidbytes:array[0..1] of Byte;
 cffBase:Int64;
 cidKeyed,cffBare:boolean;
 cffTable:TMemoryStream;

 // Whether the loaded character AIndex declares its nominal glyph. Not when the shaped text
 // already gave that glyph another text (ShapedGlyphCode): the text drawn wins (12-10-2026).
 // In Noto Sans Arabic the isolated «ي» is the glyph of «ى» with two dots as marks, and with
 // a «ى» loaded somewhere in the text, the «ي» copied as «ى».
 function DeclaresNominal(AIndex:integer):boolean;
 var
  claimed:string;
 begin
  Result:=adata.loaded[AIndex];
  if (Result and adata.CIDClaim.TryGetValue(Integer(adata.loadedglyphs[AIndex]),claimed)) then
{$IFDEF FPC}
   Result:=(claimed=UTF8Encode(UnicodeString(WideChar(AIndex))));
{$ELSE}
   Result:=(claimed=string(WideChar(AIndex)));
{$ENDIF}
 end;

begin
 if (FPDFConformance=PDF_1_4) then
 begin
   CreateFont('Type1','Helvetica','WinAnsiEncoding');
   CreateFont('Type1','Helvetica-Bold','WinAnsiEncoding');
   CreateFont('Type1','Helvetica-Oblique','WinAnsiEncoding');
   CreateFont('Type1','Helvetica-BoldOblique','WinAnsiEncoding');
   CreateFont('Type1','Courier','WinAnsiEncoding');
   CreateFont('Type1','Courier-Bold','WinAnsiEncoding');
   CreateFont('Type1','Courier-Oblique','WinAnsiEncoding');
   CreateFont('Type1','Courier-BoldOblique','WinAnsiEncoding');
   CreateFont('Type1','Times-Roman','WinAnsiEncoding');
   CreateFont('Type1','Times-Bold','WinAnsiEncoding');
   CreateFont('Type1','Times-Italic','WinAnsiEncoding');
   CreateFont('Type1','Times-BoldItalic','WinAnsiEncoding');
   CreateFont('Type1','Symbol','WinAnsiEncoding');
   CreateFont('Type1','ZapfDingbats','WinAnsiEncoding');
   end;
 // Writes font files
 for i:=0 to Canvas.FFontTTData.Count-1 do
 begin
  adata:=TRpTTFontData(Canvas.FFontTTData.Objects[i]);

  if (adata.embedded) then
  begin
   // Writes font resource data
   FObjectCount:=FObjectCount+1;
   FTempStream.Clear;
   SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
    adata.FontProgramIsSubset:=false;
    // A CID-keyed CFF whose CIDs are its glyph numbers: its subset may renumber the
    // glyphs (TRpTTFontData.CFFKeepsCIDs)
    adata.CFFKeepsCIDs:=false;
    if ((not adata.Type1) and Assigned(adata.FontData) and Assigned(adata.FontData.FontData)) then
    begin
     cffBase:=SfntDirectory(adata.FontData.FontData,adata.FontData.DirectoryOffset,
      adata.FontIndex and $FFFF);
     adata.CFFKeepsCIDs:=SfntIsCFF(adata.FontData.FontData,cffBase) and
      CFFGlyphsAreCIDsKeyed(adata.FontData.FontData,cffBase,cidKeyed) and cidKeyed;
    end;
    FontStream:=Canvas.InfoProvider.GetFontStream(adata);
    //FontStream:=Canvas.InfoProvider.GetFullFontStream(adata);
   // A subset carries a tag of six capital letters and + before its name (ISO
   // 32000-1, 9.6.4) in /FontName and /BaseFont; a whole font program does not
   if adata.FontProgramIsSubset then
    adata.SubsetTag:=SubsetTagOf(adata.postcriptname,i)
   else
    adata.SubsetTag:='';
   // AN OPENTYPE FONT WITH CFF OUTLINES (12-10-2026) went as a TrueType font program
   // (/FontFile2, CIDFontType2), which only holds glyf outlines: viewers warn of the mismatch
   // and a PDF/A validator rejects it. It goes as /FontFile3 /OpenType with a CIDFontType0
   // when its glyph numbers are its CIDs (CFFGlyphsAreCIDs); a CID-keyed font with another
   // charset, or a whole collection, stays as it was.
   // A SUBSET THAT RENUMBERED THE GLYPHS of a CID-keyed font whose CIDs are its glyph
   // numbers (CFFKeepsCIDs, 18-11-2026) keeps the CID of every glyph in its charset. It
   // goes as its CFF alone, /FontFile3 /CIDFontType0C: a CIDFontType0 selects the glyph of
   // a CID through that charset (ISO 32000-1, 9.7.4.2), and FreeType, so Poppler, only
   // applies it to a bare CFF; inside an OpenType font it takes the CID as the glyph number.
   cidKeyed:=false;
   cffBare:=false;
   adata.CFFOpenType:=false;
   if ((not adata.Type1) and Assigned(FontStream) and SfntIsCFF(FontStream,0)) then
   begin
    adata.CFFOpenType:=CFFGlyphsAreCIDsKeyed(FontStream,0,cidKeyed);
    if ((not adata.CFFOpenType) and adata.CFFKeepsCIDs and cidKeyed) then
    begin
     cffTable:=SfntCFFTable(FontStream,0);
     if Assigned(cffTable) then
     begin
      FontStream.Free;
      FontStream:=cffTable;
      cffBare:=true;
      adata.CFFOpenType:=true;
     end;
    end;
   end;
   // A font file stream has no /Type (ISO 32000-1, 9.9)
   if cffBare then
    SWriteLine(FTempStream,'<< /Subtype /CIDFontType0C')
   else if adata.CFFOpenType then
    SWriteLine(FTempStream,'<< /Subtype /OpenType')
   else
    SWriteLine(FTempStream,'<< ');
   try
    WriteStream(FontStream,FTempStream,not adata.CFFOpenType);
   finally
    FontStream.Free;
   end;
   adata.ObjectIndex:=FObjectCount;
   SWriteLine(FTempStream,'endobj');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);
  end
  else
  begin
   adata.ObjectIndex:=0;
   adata.SubsetTag:='';
  end;
  // Writes font descriptor
  FObjectCount:=FObjectCount+1;
  FTempStream.Clear;
  SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
  adata.DescriptorIndex:=FObjectCount;
  SWriteLine(FTempStream,'<< /Type /FontDescriptor');
  if adata.isunicode then
  begin
   SWriteLine(FTempStream,'/FontName /'+adata.SubsetTag+adata.postcriptname);
   SWriteLine(FTempStream,'/FontFamily('+adata.familyname+')');
  end
  else
   SWriteLine(FTempStream,'/FontName /'+adata.SubsetTag+adata.postcriptname);
  SWriteLine(FTempStream,'/Flags '+IntToStr(adata.Flags));
  SWriteLine(FTempStream,'/FontBBox ['+
   IntToStr(adata.FontBBox.Left)+' '+
   IntToStr(adata.FontBBox.Bottom)+' '+
   IntToStr(adata.FontBBox.Right)+' '+
   IntToStr(adata.FontBBox.Top)+']'
   );
  SWriteLine(FTempStream,'/ItalicAngle '+IntToStr(Round(adata.ItalicAngle)));
  SWriteLine(FTempStream,'/Ascent '+IntToStr(adata.Ascent));
  SWriteLine(FTempStream,'/Descent '+IntToStr(adata.Descent));
  SWriteLine(FTempStream,'/Leading '+IntToStr(adata.Leading));
  SWriteLine(FTempStream,'/CapHeight '+IntToStr(adata.CapHeight));
  SWriteLine(FTempStream,'/StemV '+IntToStr(Round(adata.StemV)));
  if (adata.AvgWidth)<>0 then
   SWriteLine(FTempStream,'/AvgWidth '+IntToStr(adata.AvgWidth));
  SWriteLine(FTempStream,'/MaxWidth '+IntToStr(adata.MaxWidth));
  SWriteLine(FTempStream,'/FontStretch /Normal');
  if adata.FontWeight>0 then
   SWriteLine(FTempStream,'/FontWeight '+IntToStr(adata.FontWeight));
  if adata.embedded then
  begin
   if adata.Type1 then
    SWriteLine(FTempStream,'/FontFile '+
     IntToStr(adata.ObjectIndex)+' 0 R')
   else if adata.CFFOpenType then
    SWriteLine(FTempStream,'/FontFile3 '+
     IntToStr(adata.ObjectIndex)+' 0 R')
   else
    SWriteLine(FTempStream,'/FontFile2 '+
     IntToStr(adata.ObjectIndex)+' 0 R');
  end;
  SWriteLine(FTempStream,'>>');
  SWriteLine(FTempStream,'endobj');
  AddToOffset(FTempStream.Size);
  FTempStream.SaveToStream(FMainPDF);

  // To unicode stream
  if (adata.IsUnicode) then
  begin
   // First Build the string
   cmaphead:='/CIDInit /ProcSet findresource begin' +LINE_FEED+
                '12 dict begin ' +LINE_FEED+
                'begincmap' +LINE_FEED+
                '/CIDSystemInfo' +LINE_FEED+
                '<< /Registry (TTX+0)' +LINE_FEED+
                '/Ordering (T42UV)' +LINE_FEED+
                '/Supplement 0' +LINE_FEED+
                '>> def' +LINE_FEED+
                '/CMapName /TTX+0 def' +LINE_FEED+
                '/CMapType 2 def' +LINE_FEED+
                '1 begincodespacerange' +LINE_FEED+
                '<0000><FFFF>' +LINE_FEED+
                'endcodespacerange'+LINE_FEED;
   currentindex:=adata.firstloaded;
   nextindex:=adata.firstloaded;
   while (currentindex<=adata.lastloaded) do
   begin
    aunicodecount := 0;
    index:=currentindex;
    while (index<=adata.lastloaded) do
    begin
     nextindex:=index;
     if DeclaresNominal(index) then
     begin
      Inc(aunicodecount);
      if (aunicodecount>=100) then
       break;
     end;
     inc(index);
    end;
    if (aunicodecount>0) then
    begin
     cmaphead:= AnsiString(String(cmaphead)+IntToStr(aunicodecount)+
      ' beginbfchar'+LINE_FEED);
     for index := currentindex to nextindex do
     begin
      if DeclaresNominal(index) then
      begin
       fromTo:=AnsiString('<'+ IntToHex4(Integer(adata.loadedglyphs[index]))+'> ');
       cmaphead:=AnsiString(String(cmaphead)+String(fromTo)+' <'+IntToHex4(index)+'>'+LINE_FEED);
      end;
     end;
     cmaphead:=cmaphead+'endbfchar' +LINE_FEED;
    end;
    currentindex:=nextindex+1;
   end;
   // LOS GLIFOS QUE EL CONFORMADO NO SACO DEL `cmap` DE LA FUENTE (30-09-2026).
   //
   // El barrido de arriba recorre los CARACTERES cargados y declara el glifo NOMINAL de cada uno.
   // Pero el conformado no siempre dibuja el nominal: una ligadura junta «fi» o «ti» en un glifo, y
   // una alternativa contextual cambia la forma de una letra segun sus vecinas -en arabe eso es la
   // norma, no la excepcion-. Esos glifos no son el nominal de ningun caracter, asi que se quedaban
   // SIN NINGUNA ENTRADA aqui, y un lector de PDF acaba leyendo el NUMERO DEL GLIFO como si fuera
   // un codigo de caracter: «año de gestión» salia «año de gesƟón», y «الفاتورة رقم» perdia cinco
   // de sus once letras. El PDF se ve perfecto y el texto esta mal, que es lo peor que le puede
   // pasar a una factura.
   //
   // El dato ya estaba: `glyphsInfo[glifo].Char` guarda el caracter del que salio cada glifo -lo
   // rellenan los dos proveedores, FreeType y GDI-, y `glyphText` trae la cadena entera cuando el
   // glifo vale por varios caracteres. Aqui solo se declaran los que no estan ya declarados arriba,
   // porque dos entradas para el mismo glifo se contradicen.
   yadeclarados:=TDictionary<Integer,Boolean>.Create;
   sustituidos:=TList<Integer>.Create;
   try
    for index:=adata.firstloaded to adata.lastloaded do
     if ((index>=0) and (index<=65535) and DeclaresNominal(index)) then
      yadeclarados.AddOrSetValue(Integer(adata.loadedglyphs[index]),true);
    for ginfo in adata.glyphsInfo.Values do
    begin
     if ((ginfo.Glyph<=0) or yadeclarados.ContainsKey(ginfo.Glyph)) then
      Continue;
     // SIN UN DESTINO QUE VALGA NO SE DECLARA NADA: poner un cero o un caracter de control seria
     // cambiar un texto mudo por un texto sucio, y eso es peor. Se filtra AQUI y no al escribir,
     // porque el numero de entradas va delante del bloque.
{$IFDEF FPC}
     if adata.glyphText.TryGetValue(ginfo.Glyph,destinoU8) then
      destino:=UTF8Decode(destinoU8)
     else
{$ELSE}
     if (not adata.glyphText.TryGetValue(ginfo.Glyph,destino)) then
{$ENDIF}
      destino:=ginfo.Char;
     if ((Length(destino)=0) or (destino[1]<=' ')) then
      Continue;
     // Y NI UN SUBROGADO SUELTO: un emoji son DOS unidades, y `glyphsInfo.Char` solo guarda una.
     // Declarar media pareja es declarar algo que no es un caracter. La pareja entera si vale, y
     // esa llega por `glyphText` cuando el cluster la trae.
     if ((Length(destino)=1) and (destino[1]>=#$D800) and (destino[1]<=#$DFFF)) then
      Continue;
     yadeclarados.AddOrSetValue(ginfo.Glyph,true);
     sustituidos.Add(ginfo.Glyph);
    end;
    sustituidos.Sort;
    // En bloques de cien, como el barrido de arriba: el numero de entradas va delante y el formato
    // no admite un bloque de tamaño declarado a la ligera.
    desde:=0;
    while (desde<sustituidos.Count) do
    begin
     cuantos:=sustituidos.Count-desde;
     if (cuantos>100) then
      cuantos:=100;
     cmaphead:=AnsiString(String(cmaphead)+IntToStr(cuantos)+' beginbfchar'+LINE_FEED);
     for k:=desde to desde+cuantos-1 do
     begin
      g:=sustituidos[k];
      // La cadena entera si el glifo vale por varias letras; si no, el caracter que guardo el
      // proveedor. Es exactamente lo que la norma pide para una ligadura: `<glifo> <00660069>`.
{$IFDEF FPC}
      if adata.glyphText.TryGetValue(g,destinoU8) then
       destino:=UTF8Decode(destinoU8)
      else
{$ELSE}
      if (not adata.glyphText.TryGetValue(g,destino)) then
{$ENDIF}
       destino:=adata.glyphsInfo[g].Char;
      fromTo:=AnsiString('<'+IntToHex4(g)+'> ');
      cmaphead:=AnsiString(String(cmaphead)+String(fromTo)+' <');
      for index:=1 to Length(destino) do
       cmaphead:=AnsiString(String(cmaphead)+IntToHex4(Integer(destino[index])));
      cmaphead:=AnsiString(String(cmaphead)+'>'+LINE_FEED);
     end;
     cmaphead:=cmaphead+'endbfchar'+LINE_FEED;
     desde:=desde+cuantos;
    end;
   finally
    sustituidos.Free;
    yadeclarados.Free;
   end;
   // THE CODES OF THEIR OWN (ShapedGlyphCode, 12-10-2026): a glyph drawn for a text other than
   // the one of its number, each code with its text. The same filter as above: no empty text
   // (a glyph that stands for nothing), no control character, no lone surrogate.
   propios:=TList<Integer>.Create;
   try
    for k:=0 to adata.CIDExtraText.Count-1 do
    begin
{$IFDEF FPC}
     destino:=UTF8Decode(adata.CIDExtraText[k]);
{$ELSE}
     destino:=adata.CIDExtraText[k];
{$ENDIF}
     if ((Length(destino)=0) or (destino[1]<=' ')) then
      Continue;
     if ((Length(destino)=1) and (destino[1]>=#$D800) and (destino[1]<=#$DFFF)) then
      Continue;
     propios.Add(k);
    end;
    desde:=0;
    while (desde<propios.Count) do
    begin
     cuantos:=propios.Count-desde;
     if (cuantos>100) then
      cuantos:=100;
     cmaphead:=AnsiString(String(cmaphead)+IntToStr(cuantos)+' beginbfchar'+LINE_FEED);
     for k:=desde to desde+cuantos-1 do
     begin
{$IFDEF FPC}
      destino:=UTF8Decode(adata.CIDExtraText[propios[k]]);
{$ELSE}
      destino:=adata.CIDExtraText[propios[k]];
{$ENDIF}
      fromTo:=AnsiString('<'+IntToHex4(adata.GlyphCount+propios[k])+'> ');
      cmaphead:=AnsiString(String(cmaphead)+String(fromTo)+' <');
      for index:=1 to Length(destino) do
       cmaphead:=AnsiString(String(cmaphead)+IntToHex4(Integer(destino[index])));
      cmaphead:=AnsiString(String(cmaphead)+'>'+LINE_FEED);
     end;
     cmaphead:=cmaphead+'endbfchar'+LINE_FEED;
     desde:=desde+cuantos;
    end;
   finally
    propios.Free;
   end;
   cmaphead:= cmaphead+'endcmap' +LINE_FEED+
               'CMapName currentdict /CMap defineresource pop'+LINE_FEED+
               'end end'+LINE_FEED;

   FObjectCount:= FObjectCount + 1;
   adata.ToUnicodeIndex := FObjectCount;

   FTempStream.Clear;
   SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
   FCMapStream:=TMemoryStream.Create;
   try
    WriteStringToStream(cmaphead,FCMapStream);
    FCmapStream.Position:=0;
    SWriteLine(FTempStream,'<< ');
    WriteStream(FCMapStream, FTempStream);
   finally
    FCMapStream.free;
   end;
   SWriteLine(FTempStream,'endobj');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);
  end;
 end;

 // Creates the fonts of the font list
 for i:=0 to Canvas.FFontTTData.Count-1 do
 begin
  adata:=TRpTTFontData(Canvas.FFontTTData.Objects[i]);
  if adata.isunicode then
  begin
   // The codes of their own (ShapedGlyphCode) need a CIDToGIDMap: the glyph of every code, two
   // bytes each, its own number up to GlyphCount
   cidmapIndex:=0;
   if ((adata.CIDExtraGlyph.Count>0) and (not adata.Type1)) then
   begin
    FObjectCount:=FObjectCount+1;
    cidmapIndex:=FObjectCount;
    FTempStream.Clear;
    SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
    FCMapStream:=TMemoryStream.Create;
    try
     for k:=0 to adata.GlyphCount+adata.CIDExtraGlyph.Count-1 do
     begin
      if (k<adata.GlyphCount) then
       g:=k
      else
       g:=adata.CIDExtraGlyph[k-adata.GlyphCount];
      cidbytes[0]:=Byte(g shr 8);
      cidbytes[1]:=Byte(g and $FF);
      FCMapStream.WriteBuffer(cidbytes,2);
     end;
     FCMapStream.Position:=0;
     SWriteLine(FTempStream,'<< ');
     WriteStream(FCMapStream,FTempStream);
    finally
     FCMapStream.Free;
    end;
    SWriteLine(FTempStream,'endobj');
    AddToOffset(FTempStream.Size);
    FTempStream.SaveToStream(FMainPDF);
   end;
   FObjectCount:=FObjectCount+1;
   FTempStream.Clear;
   adata.ObjectIndexParent:=FObjectCount;
   SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
   SWriteLine(FTempStream,'<< /Type /Font');
   SWriteLine(FTempStream,'/Subtype /Type0');
   SWriteLine(FTempStream,'/Name /F'+adata.ObjectName);
   SWriteLine(FTempStream,'/BaseFont /'+adata.SubsetTag+CONS_UNICODEPREDIX+adata.postcriptname);
   SWriteLine(FTempStream,'/Encoding /Identity-H');
   //SWriteLine(FTempStream,'/Encoding /PDFDocEncoding');
   SWriteLine(FTempStream,'/DescendantFonts [ '+IntToStr(FObjectCount+1)+' 0 R ]');
   SWriteLine(FTempStream,'/ToUnicode '+IntToStr(adata.ToUnicodeIndex) + ' 0 R');

   SWriteLine(FTempStream,'>>');
   SWriteLine(FTempStream,'endobj');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);

   FObjectCount:=FObjectCount+1;
   FTempStream.Clear;
   SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
   SWriteLine(FTempStream,'<< /Type /Font');
   if adata.Type1 then
   begin
    SWriteLine(FTempStream,'/Subtype /CIDFontType1');
   end
   else if adata.CFFOpenType then
   begin
    SWriteLine(FTempStream,'/Subtype /CIDFontType0');
   end
   else
   begin
    SWriteLine(FTempStream,'/Subtype /CIDFontType2');
   end;
   SWriteLine(FTempStream,'/BaseFont /'+adata.SubsetTag+CONS_UNICODEPREDIX+adata.postcriptname);

   SWriteLine(FTempStream,'/FontDescriptor '+
    IntToStr(adata.DescriptorIndex)+' 0 R');
   SWriteLine(FTempStream,'/FontFamily('+adata.familyname+')');
   SWriteLine(FTempStream,'/CIDSystemInfo<</Ordering(Identity)/Registry(Adobe)/Supplement 0>>');
   SWriteLine(FTempStream,'/DW 1000');
   if (adata.firstloaded <>65536) then
   begin
    SWriteLine(FTempStream,'/W [');
    awidths:='';
    index:=adata.firstloaded;
    acount:=0;

   repeat
    if adata.loaded[index] then
     begin
      awidths:=awidths+IntToStr(Integer(adata.loadedglyphs[index]))+'['+FormatFloat('0.00',adata.loadedwidths[index], NumberFormatSettings)+'] ';
 //     awidths:=awidths+IntToStr(index)+'['+IntToStr(adata.loadedwidths[index])+'] ';
      acount:=acount+1;
      if (acount mod 8)=7 then
       awidths:=awidths+LINE_FEED;
     end;
     inc(index);
    until ((index>adata.lastloaded) or (index>60000));
    // THE GLYPHS OF THE SHAPING (12-10-2026): the loop above declares the nominal glyph of
    // every loaded character, but shaping also draws glyphs that are not the nominal one of
    // any character (the joined forms of Arabic, ligatures). Without an entry they took
    // /DW 1000, a whole em: a viewer selects them as boxes far wider than the glyph and,
    // copying the text, took the overlaps for word breaks (an Arabic word copied with a
    // space between every letter). Their widths are in glyphsInfo, as the ToUnicode CMap
    // already uses them; only the glyphs not declared above are added.
    yadeclarados:=TDictionary<Integer,Boolean>.Create;
    sustituidos:=TList<Integer>.Create;
    try
     for index:=adata.firstloaded to adata.lastloaded do
      if ((index>=0) and (index<=65535) and adata.loaded[index]) then
       yadeclarados.AddOrSetValue(Integer(adata.loadedglyphs[index]),true);
     for ginfo in adata.glyphsInfo.Values do
      if ((ginfo.Glyph>0) and (not yadeclarados.ContainsKey(ginfo.Glyph))) then
      begin
       yadeclarados.AddOrSetValue(ginfo.Glyph,true);
       sustituidos.Add(ginfo.Glyph);
      end;
     sustituidos.Sort;
     for k:=0 to sustituidos.Count-1 do
     begin
      awidths:=awidths+IntToStr(sustituidos[k])+'['+
       FormatFloat('0.00',adata.glyphsInfo[sustituidos[k]].Width, NumberFormatSettings)+'] ';
      acount:=acount+1;
      if (acount mod 8)=7 then
       awidths:=awidths+LINE_FEED;
     end;
     // The codes of their own (ShapedGlyphCode), with the width of their glyph
     for k:=0 to adata.CIDExtraGlyph.Count-1 do
      if adata.glyphsInfo.TryGetValue(adata.CIDExtraGlyph[k],ginfo) then
      begin
       awidths:=awidths+IntToStr(adata.GlyphCount+k)+'['+
        FormatFloat('0.00',ginfo.Width, NumberFormatSettings)+'] ';
       acount:=acount+1;
       if (acount mod 8)=7 then
        awidths:=awidths+LINE_FEED;
      end;
    finally
     sustituidos.Free;
     yadeclarados.Free;
    end;
    SWriteLine(FTempStream,awidths);
    SWriteLine(FTempStream,']');
   end;
(*
   // To unicode cmap
   SWriteLine(FTempStream,'/ToUnicode [');

   awidths:='';
   index:=adata.firstloaded;
   acount:=0;
   repeat
    if adata.loaded[index] then
    begin
     awidths:=awidths+'<'+IntToHex(Integer(adata.loadedglyphs[index]))+'> <'+IntToHex(index)+'> ';
//     awidths:=awidths+IntToStr(index)+'['+IntToStr(adata.loadedwidths[index])+'] ';
     acount:=acount+1;
     if (acount mod 8)=7 then
      awidths:=awidths+LINE_FEED;
    end;
    inc(index);
   until index>adata.lastloaded;
   SWriteLine(FTempStream,awidths);
   SWriteLine(FTempStream,']');*)

   // Only a CIDFontType2 has a CIDToGIDMap; a CIDFontType0 takes the CID as the glyph
   if adata.CFFOpenType then
   else if (cidmapIndex>0) then
    SWriteLine(FTempStream,'/CIDToGIDMap '+IntToStr(cidmapIndex)+' 0 R')
   else
    SWriteLine(FTempStream,'/CIDToGIDMap /Identity');


   SWriteLine(FTempStream,'>>');
   SWriteLine(FTempStream,'endobj');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);
  end
  else
  begin
   FObjectCount:=FObjectCount+1;
   FTempStream.Clear;
   adata.ObjectIndexParent:=FObjectCount;
   SWriteLine(FTempStream,IntToStr(FObjectCount)+' 0 obj');
   SWriteLine(FTempStream,'<< /Type /Font');
   if adata.Type1 then
   begin
    SWriteLine(FTempStream,'/Subtype /Type1');
   end
   else
   begin
    SWriteLine(FTempStream,'/Subtype /TrueType');
   end;
   SWriteLine(FTempStream,'/Name /F'+adata.ObjectName);
   SWriteLine(FTempStream,'/BaseFont /'+adata.SubsetTag+adata.postcriptname);
   SWriteLine(FTempStream,'/FirstChar '+IntToStr(adata.firstloaded));
   SWriteLine(FTempStream,'/LastChar '+IntToStr(adata.lastloaded));
   awidths:='[';
   if adata.lastloaded>0 then
   begin
    index:=adata.firstloaded;
    repeat
     awidths:=awidths+FormatFloat('0.0', adata.loadedwidths[index], NumberFormatSettings)+' ';
     inc(index);
     if (index mod 8)=7 then
      awidths:=awidths+LINE_FEED;
    until index>adata.lastloaded;
    awidths:=awidths+']';
    SWriteLine(FTempStream,'/Widths '+awidths);
   end;
   SWriteLine(FTempStream,'/FontDescriptor '+
    IntToStr(adata.DescriptorIndex)+' 0 R');
   if (PDFConformance = PDF_A_3) then
   begin
    SWriteLine(FTempStream,'/Encoding /Identity-H');
    // SWriteLine(FTempStream,'/Encoding /'+adata.Encoding);
   end
   else
   begin
    SWriteLine(FTempStream,'/Encoding /'+adata.Encoding);
   end;
   SWriteLine(FTempStream,'>>');
   SWriteLine(FTempStream,'endobj');
   AddToOffset(FTempStream.Size);
   FTempStream.SaveToStream(FMainPDF);
  end;
 end;
end;

procedure TRpPDFCanvas.SetInfoProvider(aprov:TRpInfoProvider);
begin
 if Not assigned(aprov) then
  FInfoProvider:=FDefInfoProvider
 else
 begin
  FInfoProvider:=aprov;
 end;
end;

function TRpPDFCanvas.GetTTFontData:TRpTTFontData;
begin
 Result:=nil;
 if (PDFConformance = PDF_1_4) then
 begin
   if Not (Font.Name in [poLinked,poEmbedded]) then
    exit;
 end;
 if Not Assigned(InfoProvider) then
 begin
  if (PDFConformance = PDF_A_3) then
    raise Exception.Create('No info provider for fonts, fonts must be embedded in A_3 Conformance');  
  exit;
 end;
 Result:=UpdateFonts;
end;

// True when the text has a character WinAnsiEncoding (Windows-1252) can not
// represent, so a PDF standard font (Helvetica, Courier, Times) would print '?'.
function NeedsUnicodeFont(const Text:WideString):Boolean;
var
 i:integer;
 c:Word;
begin
 Result:=false;
 for i:=1 to Length(Text) do
 begin
  c:=Word(Text[i]);
  if c<$100 then
   continue;
  case c of
   // The 27 characters Windows-1252 places at $80-$9F
   $20AC,$201A,$0192,$201E,$2026,$2020,$2021,$02C6,$2030,$0160,
   $2039,$0152,$017D,$2018,$2019,$201C,$201D,$2022,$2013,$2014,
   $02DC,$2122,$0161,$203A,$0153,$017E,$0178:
    continue;
  else
   begin
    Result:=true;
    break;
   end;
  end;
 end;
end;

// True when the text has a character of a script that must be shaped (the
// form and the place of a letter depend on its neighbours: Arabic and Hebrew
// without the right to left mode, the Indic scripts, Thai, Lao, Tibetan,
// Myanmar, Khmer, Hangul jamo...) or that the font of an object seldom has
// (CJK, characters outside the basic plane). Such a text is laid out and
// written glyph by glyph, as with ForceComplexShaping: the shaping engine of
// the provider joins and places its letters, and takes another font for the
// characters the font of the object lacks. Written character by character an
// Indic word comes out with its vowels in the wrong place and its conjuncts
// broken, Thai with loose marks, and a script the font lacks not at all.
function NeedsComplexShaping(const Text:WideString):Boolean;
var
 i:integer;
 c:Word;
begin
 Result:=false;
 for i:=1 to Length(Text) do
 begin
  c:=Word(Text[i]);
  if c<$0590 then
   continue;
  case c of
   $0590..$08FF,   // Hebrew, Arabic, Syriac, Thaana, NKo, Samaritan...
   $0900..$109F,   // Indic scripts, Sinhala, Thai, Lao, Tibetan, Myanmar
   $1100..$11FF,   // Hangul jamo
   $1780..$18AF,   // Khmer, Mongolian
   $1900..$1CFF,   // Limbu, Tai Le, Buginese, Balinese, Sundanese...
   $2E80..$A4CF,   // CJK, kana, bopomofo, Yi
   $A800..$ABFF,   // Syloti Nagri, Saurashtra, Javanese, Meetei Mayek...
   $AC00..$D7AF,   // Hangul syllables
   $D800..$DFFF,   // outside the basic plane: emoji, CJK extensions...
   $F900..$FAFF,   // CJK compatibility ideographs
   $FE30..$FE4F,   // CJK compatibility forms
   $FF00..$FFEF:   // halfwidth and fullwidth forms
    begin
     Result:=true;
     break;
    end;
  end;
 end;
end;

// A PDF standard font only has WinAnsi glyphs; when the text carries characters
// outside that set (Greek, Cyrillic, CJK...) the current font is promoted to an
// embedded TrueType font, as right-to-left text is, so it is written with glyph
// ids instead of turning into '?'. Linked and Embedded fonts, and canvases
// without a font provider, are left as they are.
procedure TRpPDFCanvas.PromoteToUnicodeFontIfNeeded(const Text:WideString);
begin
 if Font.Name in [poLinked,poEmbedded] then
  exit;
 if Not Assigned(InfoProvider) then
  exit;
 if NeedsUnicodeFont(Text) then
 begin
  Font.Name:=poEmbedded;
  GetTTFontData;
 end;
end;


{$IF Defined(FPC) or not Defined(MSWINDOWS)}
// The byte of a character in WinAnsiEncoding (Windows-1252), the encoding of
// the PDF standard fonts. The FPC strings are UTF-8 on Linux and macOS, so
// adding the WideChar to the string would write its UTF-8 bytes, which a PDF
// reader shows as two Windows-1252 characters
function WinAnsiChar(achar:WideChar):AnsiChar;
begin
 case Word(achar) of
  $00..$7F,$A0..$FF: Result:=AnsiChar(Word(achar));
  $20AC: Result:=#$80;
  $201A: Result:=#$82;
  $0192: Result:=#$83;
  $201E: Result:=#$84;
  $2026: Result:=#$85;
  $2020: Result:=#$86;
  $2021: Result:=#$87;
  $02C6: Result:=#$88;
  $2030: Result:=#$89;
  $0160: Result:=#$8A;
  $2039: Result:=#$8B;
  $0152: Result:=#$8C;
  $017D: Result:=#$8E;
  $2018: Result:=#$91;
  $2019: Result:=#$92;
  $201C: Result:=#$93;
  $201D: Result:=#$94;
  $2022: Result:=#$95;
  $2013: Result:=#$96;
  $2014: Result:=#$97;
  $02DC: Result:=#$98;
  $2122: Result:=#$99;
  $0161: Result:=#$9A;
  $203A: Result:=#$9B;
  $0153: Result:=#$9C;
  $017E: Result:=#$9E;
  $0178: Result:=#$9F;
 else
  Result:='?';
 end;
end;
{$IFEND}

{$IFNDEF FPC}
{$IFNDEF MSWINDOWS}
// Delphi on Linux: its AnsiString is UTF-8, so the line writer (SWriteLine)
// turned a character above $7F of a standard font into two bytes, which a
// reader shows as two Windows-1252 characters (a middle dot came out after
// an A with a circumflex). The byte of WinAnsiEncoding goes as an octal
// escape of the PDF string: plain ASCII.
function WinAnsiEscape(achar:WideChar):string;
var
 b:Byte;
begin
 b:=Byte(WinAnsiChar(achar));
 if b<$80 then
  Result:=Char(b)
 else
  Result:='\'+IntToStr(b shr 6)+IntToStr((b shr 3) and 7)+IntToStr(b and 7);
end;
{$ENDIF}
{$ENDIF}

{$IFDEF FPC}
// Appends the Windows-1252 byte of a character. The text is marked with the
// code page of the system first: its constants ('(') come from this unit,
// UTF-8 (the file has a BOM), and on Windows (Windows-1252) the next
// concatenation would convert it from UTF-8, where a lone byte $80-$FF
// becomes '?'
procedure AddWinAnsiChar(var AText:string;achar:WideChar);
begin
 SetCodePage(RawByteString(AText),DefaultSystemCodePage,False);
 SetLength(AText,Length(AText)+1);
 AText[Length(AText)]:=WinAnsiChar(achar);
end;
{$ENDIF}

function WideCharToHex(achar:Widechar):string;
var
 aint:Integer;
begin
 aint:=Integer(achar);
 Result:=Format('%4.4x',[aint]);
end;

// EL TEXTO DEL QUE SALE CADA GLIFO, cuando vale por MAS DE UN caracter (30-09-2026).
//
// El conformado no dibuja siempre el glifo «nominal» de un caracter: una ligadura junta «fi», «fl»
// o «ti» en UNO, y una alternativa contextual cambia la forma de una letra segun sus vecinas. Para
// el caso de un caracter no hace falta nada de esto: `glyphsInfo[glifo].Char` ya guarda el suyo y
// el CMap de ToUnicode ya lo puede declarar. El que no tiene donde caber es la LIGADURA, que son
// dos o mas caracteres en un glifo.
//
// Sin esto, el glifo de la ligadura no tiene ningun caracter que declarar y el PDF se queda sin
// entrada para el: el lector acaba leyendo el NUMERO DEL GLIFO como si fuera un codigo de
// caracter, y «oficina eficaz, inflar» sale «oĮcina eĮcaz, inŇar». Se ve perfecto y el texto
// esta mal, que es lo peor que puede pasarle a una factura en PDF.
//
// El cluster de HarfBuzz (y el de DirectWrite) dice de que parte del texto viene cada glifo, asi que
// se le puede devolver. Hay dos formas:
//
//   UN glifo en el cluster      -> ese glifo vale por todo el tramo y se declara entero.
//   VARIOS en el mismo cluster  -> un caracter se ha partido en varios glifos (devanagari,
//                                  tailandes). El PRIMERO se lleva el tramo y los demas NO DECLARAN
//                                  NADA: poner en todos el primer caracter del cluster repite
//                                  letras -sale «कककतत ककक»- y una atribucion equivocada es peor
//                                  que ninguna. Esos vienen marcados en `callar`.
procedure TextoDeCadaGlifo(const lInfo:TRpLineInfo;out textos:TArray<string>;
  out callar:TArray<Boolean>);
var
{$IFDEF FPC}
 // TList<T>.BinarySearch da el indice como SizeInt (Int64 en 64 bits)
 i,k,c,fin,largo,n:integer;
 pos:SizeInt;
{$ELSE}
 i,k,c,fin,largo,pos,n:integer;
{$ENDIF}
{$IFDEF FPC}
 // The clusters count UTF-16 code units and CharCode is one: in FPC the text
 // of the line is UTF-8, so it is converted (and the texts of the glyphs go
 // back as UTF-8, the strings of `glyphText`)
 texto:UnicodeString;
{$ELSE}
 texto:string;
{$ENDIF}
 limites:TList<Integer>;
 cuantos:TDictionary<Integer,Integer>;
 primero:TDictionary<Integer,Integer>;
 ultimo:TDictionary<Integer,Integer>;
 elegido:TDictionary<Integer,Integer>;
 f,l:integer;
 rtl:boolean;
 limpio:boolean;
begin
 SetLength(textos,Length(lInfo.Glyphs));
 SetLength(callar,Length(lInfo.Glyphs));
 texto:=lInfo.Text;
 if (Length(texto)=0) then
  exit;
 limites:=TList<Integer>.Create;
 cuantos:=TDictionary<Integer,Integer>.Create;
 primero:=TDictionary<Integer,Integer>.Create;
 ultimo:=TDictionary<Integer,Integer>.Create;
 elegido:=TDictionary<Integer,Integer>.Create;
 try
  // LOS LIMITES SE SACAN DE LOS VALORES, NO DEL ORDEN DE LOS GLIFOS: asi da igual que la escritura
  // vaya de derecha a izquierda, donde los clusters van decreciendo. El final de un cluster es el
  // principio del siguiente.
  for i:=0 to High(lInfo.Glyphs) do
  begin
   c:=Integer(lInfo.Glyphs[i].LineCluster);
   if ((c<0) or (c>=Length(texto))) then
    continue;
   if cuantos.TryGetValue(c,n) then
    cuantos[c]:=n+1
   else
   begin
    cuantos.Add(c,1);
    limites.Add(c);
    primero.Add(c,i);
   end;
   ultimo.AddOrSetValue(c,i);
  end;
  limites.Sort;
  // The glyph of each cluster that carries its text: the first in the order of the shaper,
  // the last on the page in a right to left run (the neighbouring clusters decrease)
  for c in primero.Keys do
  begin
   f:=primero[c];
   l:=ultimo[c];
   rtl:=false;
   if ((l<High(lInfo.Glyphs)) and (Integer(lInfo.Glyphs[l+1].LineCluster)>=0) and
       (Integer(lInfo.Glyphs[l+1].LineCluster)<c)) then
    rtl:=true
   else if ((f>0) and (Integer(lInfo.Glyphs[f-1].LineCluster)>c)) then
    rtl:=true;
   if rtl then
    elegido.Add(c,l)
   else
    elegido.Add(c,f);
  end;
  for i:=0 to High(lInfo.Glyphs) do
  begin
   c:=Integer(lInfo.Glyphs[i].LineCluster);
   if ((c<0) or (c>=Length(texto))) then
    continue;
   if (not limites.BinarySearch(c,pos)) then
    continue;
   if (pos+1<limites.Count) then
    fin:=limites[pos+1]
   else
    fin:=Length(texto);
   largo:=fin-c;
   // TRES CAUTELAS, porque una atribucion equivocada saldria en el texto del PDF y eso es PEOR que
   // no atribuir nada: perder una letra se nota, cambiarla por otra no. Lo que no pase las tres se
   // queda como estaba, que es el comportamiento de siempre.
   //
   // 1. De uno a cuatro caracteres: «ffi» es la ligadura mas larga que se ve, y un emoji son dos
   //    unidades. Con un solo caracter y un solo glifo ya acierta `glyphsInfo`, asi que ahi no se
   //    declara nada nuevo (abajo).
   // 2. Sin espacios en medio, que una sustitucion nunca los cruza.
   // 3. Y LA QUE DE VERDAD IMPORTA: que el primer caracter del tramo sea el que el conformador
   //    dice. `CharCode` es su propia palabra -el `texto[cluster]` de SU texto-, asi que si al
   //    indexar el texto de la linea no sale lo mismo, el cluster no apunta donde creemos y no hay
   //    nada que atribuir. Pasa con el texto que llega en varios tramos (HTML), donde el cluster se
   //    corrige con el inicio del tramo.
   if ((largo<1) or (largo>4)) then
    continue;
   // OJO: en Pascal una cadena empieza en 1 y el cluster viene en base 0.
   if (texto[c+1]<>lInfo.Glyphs[i].CharCode) then
    continue;
   limpio:=true;
   for k:=c to fin-1 do
    if (texto[k+1]<=' ') then
     limpio:=false;
   if (not limpio) then
    continue;
   // UN CARACTER PARTIDO EN VARIOS GLIFOS: el caracter es del primero y los demas NO DECLARAN NADA.
   // Ponerlo en todos lo repite en el texto extraido -salia «कककतत ककक»- y una atribucion
   // equivocada es PEOR que ninguna, porque perder una letra se nota y cambiarla por otra no.
   //
   // SE PREGUNTA POR EL TRAMO, NO POR EL NUMERO DE GLIFOS, y no es un detalle: cuando el cluster
   // cubre VARIOS caracteres -una letra arabe con su vocal- sus glifos pueden ser cosas distintas y
   // `glyphsInfo` acierta con cada una. Callar ahi en bloque costaba la «ي» y la «ع» de un informe
   // que ya salia bien: MEDIDO, no supuesto. Se probo tambien elegir al que avanza el lapiz, y
   // salio peor en devanagari, asi que se quedo esto.
   //
   // THE FIRST IN THE ORDER OF THE SHAPER, NOT ON THE PAGE (12-10-2026): the glyphs of a right
   // to left run come in visual order, reversed, so there the first of the cluster is its last
   // glyph. A letter whose dots are marks (Noto Sans Arabic) gave its text to the dots and left
   // its skeleton without one, and a viewer names a glyph without text by its glyph name: the
   // skeleton of «ت» copied as «ٮ», a letter more.
   if ((largo=1) and (cuantos[c]>1) and (elegido[c]<>i)) then
   begin
    callar[i]:=true;
    continue;
   end;
   // SEVERAL CHARACTERS IN SEVERAL GLYPHS (a letter and its vowel, 12-10-2026): each glyph
   // declared the whole cluster and the text came out twice («دًدًا»). As many glyphs as
   // characters: each its own, in the order of the shaper. Otherwise the whole cluster in the
   // first glyph and the others silent, without losing a letter.
   if ((largo>1) and (cuantos[c]>1)) then
   begin
    if (cuantos[c]=largo) then
    begin
     if (elegido[c]=ultimo[c]) then
      k:=ultimo[c]-i
     else
      k:=i-primero[c];
     if ((k>=0) and (k<largo)) then
     begin
{$IFDEF FPC}
      textos[i]:=UTF8Encode(UnicodeString(texto[c+1+k]));
{$ELSE}
      textos[i]:=texto[c+1+k];
{$ENDIF}
      continue;
     end;
    end;
    if (elegido[c]<>i) then
    begin
     callar[i]:=true;
     continue;
    end;
   end;
   // Con un caracter y un solo glifo no hace falta declarar nada nuevo: `glyphsInfo` ya guarda ese
   // caracter y el CMap lo declara por su cuenta.
   if ((largo>1) or (cuantos[c]>1)) then
{$IFDEF FPC}
    textos[i]:=UTF8Encode(Copy(texto,c+1,largo));
{$ELSE}
    textos[i]:=Copy(texto,c+1,largo);
{$ENDIF}
  end;
 finally
  elegido.Free;
  ultimo.Free;
  primero.Free;
  cuantos.Free;
  limites.Free;
 end;
end;

// The number of glyphs of a font, from its maxp table in the data loaded to embed it; 0 when
// it cannot be read. Of a collection (.ttc, which GDI loads whole) the largest of its fonts,
// so it is never short: a code of its own (TRpTTFontData.CIDExtra) must not be a glyph number.
function FontGlyphCount(adata:TRpTTFontData):integer;
var
 m:TMemoryStream;
 p:PByte;
 fonts,f,n:integer;

 function U16(pos:Int64):integer;
 begin
  Result:=0;
  if ((pos>=0) and (pos+2<=m.Size)) then
   Result:=(p[pos] shl 8) or p[pos+1];
 end;

 function U32(pos:Int64):Int64;
 begin
  Result:=-1;
  if ((pos>=0) and (pos+4<=m.Size)) then
   Result:=(Int64(p[pos]) shl 24) or (p[pos+1] shl 16) or (p[pos+2] shl 8) or p[pos+3];
 end;

 // numGlyphs of the font whose table directory starts at ABase
 function CountAt(ABase:Int64):integer;
 var
  i,tables:integer;
  rec:Int64;
 begin
  Result:=0;
  tables:=U16(ABase+4);
  for i:=0 to tables-1 do
  begin
   rec:=ABase+12+i*16;
   if (U32(rec)=$6D617870) then // 'maxp'
   begin
    Result:=U16(U32(rec+8)+4);
    exit;
   end;
  end;
 end;

begin
 Result:=0;
 if ((adata.FontData=nil) or (adata.FontData.FontData=nil)) then
  exit;
 m:=adata.FontData.FontData;
 if (m.Size<12) then
  exit;
 p:=m.Memory;
 if ((adata.FontData.DirectoryOffset=0) and (U32(0)=$74746366)) then // 'ttcf'
 begin
  fonts:=U32(8);
  for f:=0 to fonts-1 do
  begin
   n:=CountAt(U32(12+f*4));
   if (n>Result) then
    Result:=n;
  end;
 end
 else
  Result:=CountAt(adata.FontData.DirectoryOffset);
end;

// The start of the table directory of a font in its data: the one of AFontIndex in a
// collection loaded whole (GDI loads a .ttc whole, with DirectoryOffset 0)
function SfntDirectory(m:TMemoryStream;ADirectoryOffset,AFontIndex:integer):Int64;
var
 p:PByte;
begin
 Result:=ADirectoryOffset;
 if ((ADirectoryOffset<>0) or (m.Size<16)) then
  exit;
 p:=m.Memory;
 if ((p[0]=Ord('t')) and (p[1]=Ord('t')) and (p[2]=Ord('c')) and (p[3]=Ord('f'))) then
 begin
  if (AFontIndex<0) then
   AFontIndex:=0;
  if (12+AFontIndex*4+4<=m.Size) then
   Result:=(Int64(p[12+AFontIndex*4]) shl 24) or (p[13+AFontIndex*4] shl 16) or
    (p[14+AFontIndex*4] shl 8) or p[15+AFontIndex*4];
 end;
end;

// Whether the font at ABase has CFF outlines (sfnt version 'OTTO')
function SfntIsCFF(m:TMemoryStream;ABase:Int64):boolean;
var
 p:PByte;
begin
 Result:=false;
 if ((ABase<0) or (ABase+4>m.Size)) then
  exit;
 p:=m.Memory;
 Result:=(p[ABase]=Ord('O')) and (p[ABase+1]=Ord('T')) and (p[ABase+2]=Ord('T')) and
  (p[ABase+3]=Ord('O'));
end;

// The 'CFF ' table of the font at ABase, alone; nil when it has none or cannot be read
function SfntCFFTable(m:TMemoryStream;ABase:Int64):TMemoryStream;
var
 p:PByte;
 tables,i:integer;
 rec,offset,len:Int64;
begin
 Result:=nil;
 p:=m.Memory;
 if ((ABase<0) or (ABase+12>m.Size)) then
  exit;
 tables:=(p[ABase+4] shl 8) or p[ABase+5];
 for i:=0 to tables-1 do
 begin
  rec:=ABase+12+Int64(i)*16;
  if (rec+16>m.Size) then
   exit;
  if ((p[rec]=Ord('C')) and (p[rec+1]=Ord('F')) and (p[rec+2]=Ord('F')) and (p[rec+3]=Ord(' '))) then
  begin
   offset:=(Int64(p[rec+8]) shl 24) or (p[rec+9] shl 16) or (p[rec+10] shl 8) or p[rec+11];
   len:=(Int64(p[rec+12]) shl 24) or (p[rec+13] shl 16) or (p[rec+14] shl 8) or p[rec+15];
   if ((len<=0) or (offset+len>m.Size)) then
    exit;
   Result:=TMemoryStream.Create;
   Result.SetSize(len);
   Move(p[offset],Result.Memory^,len);
   Result.Position:=0;
   exit;
  end;
 end;
end;

// Whether the glyph numbers of the CFF font at ABase are its CIDs, as a CIDFontType0 reads
// them (12-10-2026): a CFF that is not CID-keyed takes the CID as the glyph number, a
// CID-keyed one maps the CID through its charset. The content stream writes glyph numbers,
// so a CID-keyed font can only be declared as CFF when its charset is the identity (Adobe
// Identity: Noto Sans CJK, Source Han); false when it is not or cannot be read.
function CFFGlyphsAreCIDs(m:TMemoryStream;ABase:Int64):boolean;
var
 cidKeyed:boolean;
begin
 Result:=CFFGlyphsAreCIDsKeyed(m,ABase,cidKeyed);
end;

// The same, and whether the font is CID-keyed (ROS in its Top DICT)
function CFFGlyphsAreCIDsKeyed(m:TMemoryStream;ABase:Int64;out ACIDKeyed:boolean):boolean;
var
 p:PByte;
 size,cff,cffEnd,pos,dictStart,dictEnd,charset,charStrings:Int64;
 tables,i,count,offSize,b0,op,nGlyphs,format,gid,first,left:integer;
 cidKeyed:boolean;
 operand:Int64;

 function U8(APos:Int64):integer;
 begin
  if ((APos<0) or (APos>=size)) then
   raise Exception.Create('CFF');
  Result:=p[APos];
 end;

 function U16(APos:Int64):integer;
 begin
  Result:=(U8(APos) shl 8) or U8(APos+1);
 end;

 function U32(APos:Int64):Int64;
 begin
  Result:=(Int64(U16(APos)) shl 16) or U16(APos+2);
 end;

 function OffsetAt(APos:Int64;ASize:integer):Int64;
 var
  k:integer;
 begin
  Result:=0;
  for k:=0 to ASize-1 do
   Result:=(Result shl 8) or U8(APos+k);
 end;

 // An INDEX at APos: its count, the start of its data (minus 1, offsets are 1-based) and the
 // offsets of its first element and of the end
 procedure ReadIndex(APos:Int64;out ACount:integer;out AFirst,AEnd,ANext:Int64);
 var
  osz:integer;
  dataBase:Int64;
 begin
  ACount:=U16(APos);
  if (ACount=0) then
  begin
   AFirst:=APos+2;
   AEnd:=APos+2;
   ANext:=APos+2;
   exit;
  end;
  osz:=U8(APos+2);
  dataBase:=APos+3+Int64(ACount+1)*osz-1;
  AFirst:=dataBase+OffsetAt(APos+3,osz);
  AEnd:=dataBase+OffsetAt(APos+3+osz,osz);
  ANext:=dataBase+OffsetAt(APos+3+Int64(ACount)*osz,osz);
 end;

var
 dummy,nextPos:Int64;
begin
 Result:=false;
 ACIDKeyed:=false;
 size:=m.Size;
 p:=m.Memory;
 try
  // The 'CFF ' table
  cff:=-1;
  tables:=U16(ABase+4);
  for i:=0 to tables-1 do
   if (U32(ABase+12+i*16)=$43464620) then
   begin
    cff:=U32(ABase+12+i*16+8);
    cffEnd:=cff+U32(ABase+12+i*16+12);
    break;
   end;
  if (cff<0) then
   exit;
  if (cffEnd<size) then
   size:=cffEnd;
  // Header, Name INDEX, Top DICT INDEX (its first DICT)
  pos:=cff+U8(cff+2);
  ReadIndex(pos,count,dummy,dummy,nextPos);
  ReadIndex(nextPos,count,dictStart,dictEnd,dummy);
  if (count<1) then
   exit;
  cidKeyed:=false;
  charset:=0;
  charStrings:=-1;
  operand:=0;
  pos:=dictStart;
  while (pos<dictEnd) do
  begin
   b0:=U8(pos);
   if (b0<=21) then
   begin
    op:=b0;
    Inc(pos);
    if (b0=12) then
    begin
     op:=1200+U8(pos);
     Inc(pos);
    end;
    case op of
     1230: cidKeyed:=true;       // ROS
     15: charset:=operand;
     17: charStrings:=operand;
    end;
   end
   else if (b0=28) then
   begin
    operand:=SmallInt(U16(pos+1));
    Inc(pos,3);
   end
   else if (b0=29) then
   begin
    operand:=LongInt(U32(pos+1));
    Inc(pos,5);
   end
   else if (b0=30) then
   begin
    // A real number: nibbles up to the end nibble $F
    Inc(pos);
    while ((U8(pos) and $0F)<>$0F) and ((U8(pos) shr 4)<>$0F) do
     Inc(pos);
    Inc(pos);
   end
   else if ((b0>=32) and (b0<=246)) then
   begin
    operand:=b0-139;
    Inc(pos);
   end
   else if ((b0>=247) and (b0<=250)) then
   begin
    operand:=(b0-247)*256+U8(pos+1)+108;
    Inc(pos,2);
   end
   else if ((b0>=251) and (b0<=254)) then
   begin
    operand:=-(b0-251)*256-U8(pos+1)-108;
    Inc(pos,2);
   end
   else
    Inc(pos);
  end;
  ACIDKeyed:=cidKeyed;
  if (not cidKeyed) then
  begin
   Result:=true;
   exit;
  end;
  // A CID-keyed font: its charset must give each glyph its own number as CID
  if ((charStrings<0) or (charset<=2)) then
   exit;
  nGlyphs:=U16(cff+charStrings);
  pos:=cff+charset;
  format:=U8(pos);
  Inc(pos);
  gid:=1;
  while (gid<nGlyphs) do
  begin
   case format of
    0:
     begin
      if (U16(pos)<>gid) then
       exit;
      Inc(pos,2);
      Inc(gid);
     end;
    1,2:
     begin
      first:=U16(pos);
      if (format=1) then
      begin
       left:=U8(pos+2);
       Inc(pos,3);
      end
      else
      begin
       left:=U16(pos+2);
       Inc(pos,4);
      end;
      if (first<>gid) then
       exit;
      Inc(gid,left+1);
     end;
   else
    exit;
   end;
  end;
  Result:=true;
 except
  Result:=false;
 end;
end;

// The code a shaped glyph is written with in the content stream, for the text it stands for
// (TRpTTFontData.CIDClaim): its glyph number for the first text of the glyph, a code of its
// own for any other. The text of a glyph number goes to `glyphText`, which the ToUnicode CMap
// declares. A font that cannot carry a CIDToGIDMap (CFF) or whose glyphs cannot be counted
// keeps the glyph number, as before.
function ShapedGlyphCode(adata:TRpTTFontData;AGlyph:integer;const AText:string):integer;
var
 claimed,key:string;
begin
 Result:=AGlyph;
 if (not adata.CIDClaim.TryGetValue(AGlyph,claimed)) then
 begin
  adata.CIDClaim.Add(AGlyph,AText);
  adata.glyphText.AddOrSetValue(AGlyph,AText);
  exit;
 end;
 if (claimed=AText) then
  exit;
 if (adata.GlyphCount<0) then
 begin
  adata.GlyphCount:=FontGlyphCount(adata);
  // GDI does not tell CFF outlines from TrueType ones: the data of the font does
  if ((adata.FontData<>nil) and (adata.FontData.FontData<>nil) and
      SfntIsCFF(adata.FontData.FontData,SfntDirectory(adata.FontData.FontData,
        adata.FontData.DirectoryOffset,adata.FontIndex))) then
   adata.CFF:=true;
 end;
 // A CIDFontType0 (CFF outlines) cannot carry a CIDToGIDMap
 if (adata.Type1 or adata.CFF) then
  exit;
 if (adata.GlyphCount<=AGlyph) then
  exit;
 key:=IntToStr(AGlyph)+'|'+AText;
 if adata.CIDExtra.TryGetValue(key,Result) then
  exit;
 Result:=adata.GlyphCount+adata.CIDExtraGlyph.Count;
 if (Result>65535) then
 begin
  Result:=AGlyph;
  exit;
 end;
 adata.CIDExtra.Add(key,Result);
 adata.CIDExtraGlyph.Add(AGlyph);
 adata.CIDExtraText.Add(AText);
end;

function TRpPDFCanvas.PDFCompatibleTextShaping(
  adata: TRpTTFontData;
  pdffont: TRpPDFFont;
  RightToLeft: boolean;
  posX, posY: Double;
  FontSize: integer;
  lInfo: TRpLineInfo): String;
var
  i: Integer;
  g: TGlyphPos;
  gidHex: string;
  cursor: Double;
  absX, absY: Double;
  EOL: string;
  newFontFamily:string;
  actualFontFamily:string;
  originalFontFamily:string;
  actualBold: Boolean;
  originalBold: Boolean;
  actualItalic: Boolean;
  originalItalic: Boolean;
  actualFontSize: Single;
  originalFontSize: Single;
  newStyle: Integer;
  newBold: Boolean;
  newItalic: Boolean;
  newFontSize: Single;
  textos: TArray<string>;
  callar: TArray<Boolean>;
  code: Integer;
  glyphTextHere: string;
{$IFDEF FPC}
  actualColor: Integer;
  originalColor: Integer;
  newColor: Integer;
  newHasColor: Boolean;
{$ENDIF}
begin
  EOL := FFile.EndOfLine;
  Result := '';
  cursor := 0.0;
  // De que texto sale cada glifo, para el CMap de ToUnicode.
  TextoDeCadaGlifo(lInfo, textos, callar);
  actualFontFamily:=Font.GetFontFamily;
  originalFontFamily:=Font.GetFontFamily;
  actualBold := Font.Bold;
  originalBold := Font.Bold;
  actualItalic := Font.Italic;
  originalItalic := Font.Italic;
  actualFontSize := FontSize;
  originalFontSize := FontSize;
{$IFDEF FPC}
  actualColor := Font.Color;
  originalColor := Font.Color;
{$ELSE}
  var actualColor: Integer := Font.Color;
  var originalColor: Integer := Font.Color;
{$ENDIF}


  for i := 0 to High(lInfo.Glyphs) do
  begin
    g := lInfo.Glyphs[i];
    // glyph id hex (tu helper)
    gidHex := IntToHex4(g.GlyphIndex);
    if (g.FontFamily<>'') then
      newFontFamily:=g.FontFamily
    else
      newFontFamily:=originalFontFamily;

    // g.Style solo trae el estilo del segmento HTML; los glifos se conformaron
    // con el de la fuente base sumado (rpinfoprovft), igual que dibujan GDI y LCL
    newStyle := GlyphFontStyle(g, Ord(originalBold) + Ord(originalItalic) * 2);
    newBold := (newStyle and 1) > 0;
    newItalic := (newStyle and 2) > 0;
    if g.HasFontSize then
      newFontSize := g.FontSize
    else
      newFontSize := originalFontSize;

    if (actualFontFamily<>newFontFamily) or (actualBold<>newBold) or
       (actualItalic<>newItalic) or (actualFontSize<>newFontSize) then
    begin
     Font.WFontName:=newFontFamily;
     Font.LFontName:=newFontFamily;
     Font.Bold:=newBold;
     Font.Italic:=newItalic;
     Font.Size:=Round(newFontSize);
     UpdateFonts;
     adata:=GetTTFontData;
     Result:=Result+'/F'+
      Type1FontTopdfFontName(Font.Name,Font.Italic,Font.Bold,Font.GetFontFamilyKey,Font.GetPDFStyleKey)+' '+
       IntToStr(Font.Size)+ ' Tf'+EOL;
     actualFontFamily:=newFontFamily;
     actualBold:=newBold;
     actualItalic:=newItalic;
     actualFontSize:=newFontSize;
    end;

    // Color change via rg operator (valid inside BT/ET)
{$IFDEF FPC}
    newHasColor := g.HasColor;
    if newHasColor then
      newColor := g.Color
    else
      newColor := originalColor;
{$ELSE}
    var newColor: Integer;
    var newHasColor: Boolean := g.HasColor;
    if newHasColor then
      newColor := g.Color
    else
      newColor := originalColor;
{$ENDIF}
    if newColor <> actualColor then
    begin
      Result := Result + RGBToFloats(newColor) + ' rg' + EOL;
      actualColor := newColor;
    end;
    // llamadas auxiliares que tenías para compatibilidad. NO SON SOLO UNA MEDIDA: es aqui donde el
    // glifo queda registrado -con su caracter- para el subconjunto y para el CMap de ToUnicode.
    InfoProvider.GetCharWidth(pdffont, adata, g.CharCode);
    InfoProvider.GetGlyphWidth(pdffont, adata, g.GlyphIndex, g.CharCode);
    // THE TEXT THIS GLYPH STANDS FOR, for the ToUnicode CMap: the whole cluster for a ligature,
    // nothing for the glyphs after the first of a split character (TextoDeCadaGlifo), else its
    // character. ONE TEXT PER CODE, NOT PER GLYPH (12-10-2026): the same glyph can stand for
    // different texts (the skeleton of a letter whose dots are marks, shared by several
    // letters), and the CMap gives one text per code: the first text of a glyph keeps its
    // number and any other gets a code of its own (ShapedGlyphCode).
    code := g.GlyphIndex;
    if (Assigned(adata) and (i<=High(textos))) then
    begin
     if (Length(textos[i])>0) then
      glyphTextHere:=textos[i]
     else if callar[i] then
      glyphTextHere:=''
     else
{$IFDEF FPC}
      glyphTextHere:=UTF8Encode(UnicodeString(g.CharCode));
{$ELSE}
      glyphTextHere:=g.CharCode;
{$ENDIF}
     code:=ShapedGlyphCode(adata, g.GlyphIndex, glyphTextHere);
    end;
    gidHex := IntToHex4(code);

    // calcular posiciones PDF como hacías
    absY := posY - g.YOffset;
    absX := posX + cursor + g.XOffset;



    // Emitir la instrucción Tm y Tj SIN q/Q
    // Matriz: 1 0 0 1 tx ty Tm   seguido de <gid> Tj
{$IFDEF FPC}
    Result := Result + Format('1 0 0 1 %s %s Tm <%s> Tj' + EOL,
      [UnitsToTextX(absX), UnitsToTextY(absY), gidHex], DefaultFormatSettings);
{$ELSE}
    Result := Result + Format('1 0 0 1 %s %s Tm <%s> Tj' + EOL,
      [UnitsToTextX(absX), UnitsToTextY(absY), gidHex], TFormatSettings.Invariant);
{$ENDIF}

    // avanzar cursor
    cursor := cursor + g.XAdvance;
  end;
  if (actualFontFamily<>originalFontFamily) or (actualBold<>originalBold) or
     (actualItalic<>originalItalic) or (actualFontSize<>originalFontSize) then
  begin
   Font.WFontName:=originalFontFamily;
   Font.LFontName:=originalFontFamily;
   Font.Bold:=originalBold;
   Font.Italic:=originalItalic;
   Font.Size:=Round(originalFontSize);
   UpdateFonts;
   GetTTFontData;
  end;
  // Restore original color if changed
  if actualColor <> originalColor then
    Result := Result + RGBToFloats(originalColor) + ' rg' + EOL;
end;

function TRpPDFCanvas.PDFCompatibleTextWidthKerning(astring:WideString;adata:TRpTTFontData;pdffont:TRpPDFFont):String;
var
 i:integer;
 kerningvalue:integer;
begin
 if Length(astring)<1 then
 begin
  Result:='[]';
  exit;
 end;
 if adata.isunicode then
 begin
  //Result:=EncodeUnicode(astring,adata,pdffont);

  Result:='[<';
  for i:=1 to Length(astring) do
  begin
//   Result:=Result+WideCharToHex(astring[i]);
   Result:=Result+WideCharToHex(adata.loadedglyphs[Integer(astring[i])]);
   if (i<Length(astring)) then
   begin
    kerningvalue:=infoprovider.GetKerning(pdffont,adata,WideChar(astring[i]),WideChar(astring[i+1]));
    if kerningvalue<>0 then
    begin
     Result:=Result+'>'+' '+IntToStr(kerningvalue);
     Result:=Result+' <';
    end;
   end;
  end;
  Result:=Result+'>]';
 end
 else
 begin
  Result:='[(';
  for i:=1 to Length(astring) do
  begin
   if CharInSet(astring[i],['(',')','\']) then
    Result:=Result+'\';
{$IFDEF FPC}
   AddWinAnsiChar(Result,astring[i]);
{$ELSE}
{$IFDEF MSWINDOWS}
   // Euro exception
   if (Ord(astring[i])=8364) then
    Result:=Result+AnsiChar(128)
   else
    Result:=Result+astring[i];
{$ELSE}
   Result:=Result+WinAnsiEscape(astring[i]);
{$ENDIF}
{$ENDIF}
   if (i<Length(astring)) then
   begin
    kerningvalue:=infoprovider.GetKerning(pdffont,adata,WideChar(astring[i]),WideChar(astring[i+1]));
    if kerningvalue<>0 then
    begin
     Result:=Result+')'+' '+IntToStr(kerningvalue);
     Result:=Result+' (';
    end;
   end;
  end;
  Result:=Result+')]';
 end;
end;

function PDFCompatibleText(astring:Widestring;adata:TRpTTFontData;pdffont:TRpPDFFont):String;
var
 i:integer;
 isunicode:boolean;
 nchar:Widechar;
begin
 isunicode:=false;
 if Assigned(adata) then
 begin
  isunicode:=adata.isunicode;
 end;
 if isunicode then
 begin
  Result:='<';
  for i:=1 to Length(astring) do
  begin
//   Result:=Result+WideCharToHex(astring[i]);

   Result:=Result+WideCharToHex(adata.loadedglyphs[Integer(astring[i])]);
  end;
  Result:=Result+'>';
 end
 else
 begin
  Result:='(';
  for i:=1 to Length(astring) do
  begin
   nchar:=astring[i];
   if CharInSet(nchar,['(',')','\']) then
    Result:=Result+'\';
{$IFDEF FPC}
   AddWinAnsiChar(Result,nchar);
{$ELSE}
{$IFDEF MSWINDOWS}
   // Euro character exception
   if (Ord(nchar)=8364) then
    Result:=Result+AnsiChar(128)
   else
    Result:=Result+nchar;
{$ELSE}
   Result:=Result+WinAnsiEscape(nchar);
{$ENDIF}
{$ENDIF}
  end;
  Result:=Result+')';
 end;
end;

{$IFDEF FPC}
function EncodePDFText(const text: WideString): string;
{$ELSE}
function EncodePDFText(const text: string): string;
{$ENDIF}
var
  UTF16BEBytes: TBytes;
  i: Integer;
  HexString: string;
  IsASCII: Boolean;
begin
  // Verificar si todos los caracteres son ASCII
  IsASCII := True;
  for i := 1 to Length(text) do
  begin
    if Ord(text[i]) > 127 then
    begin
      IsASCII := False;
      Break;
    end;
  end;
  // Si todos los caracteres son ASCII, usar formato de cadena normal con paréntesis
  if IsASCII then
  begin
    Result := '(';
    for i := 1 to Length(text) do
    begin
      // Escape special chars
{$IFDEF FPC}
      case text[i] of
        '(', ')', '\':
          Result := Result + '\' + Char(text[i]);
      else
        Result := Result + Char(text[i]);
      end;
{$ELSE}
      case text[i] of
        '(', ')', '\':
          Result := Result + '\' + text[i];
      else
        Result := Result + text[i];
      end;
{$ENDIF}
    end;
    Result := Result + ')';
  end
  else
  begin
    // Convert to UTF-16BE
    UTF16BEBytes := TEncoding.BigEndianUnicode.GetBytes(text);
    // Crear el resultado en formato hexadecimal PDF: Comienza con el BOM UTF-16BE 0xFEFF
    Result := '<FEFF';
    // Convertir cada byte a su representación hexadecimal
    for i := 0 to Length(UTF16BEBytes) - 1 do
    begin
      // Formatear cada byte como hexadecimal de dos dígitos
      HexString := IntToHex(UTF16BEBytes[i]);
      Result := Result + HexString;
    end;
    // Cerrar la cadena en formato hexadecimal PDF
    Result := Result + '>';
  end;
end;

procedure TRpPDFFile.FreePageInfos;
var
 i:integer;
begin
{$IFDEF FPC}
 if FPageInfos = nil then
   Exit;
 for i:=0 to FPageInfos.Count-1 do
 begin
  if FPageInfos.Objects[i] <> nil then
  begin
    FPageInfos.Objects[i].free;
    FPageInfos.Objects[i] := nil;
  end;
 end;
{$ELSE}
 for i:=0 to FPageInfos.Count-1 do
 begin
  FPageInfos.Objects[i].free;
 end;
{$ENDIF}
 FPageInfos.Clear;
end;


end.

