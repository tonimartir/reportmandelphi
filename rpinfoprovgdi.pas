{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       TRpInfoProvider GDI                             }
{       Provides information about fonts                }
{                                                       }
{       Copyright (c) 1994-2019 Toni Martir             }
{       toni@reportman.es                               }
{                                                       }
{                                                       }
{*******************************************************}

unit rpinfoprovgdi;

{$I rpconf.inc}

{$IFDEF MSWINDOWS}

interface

uses Classes,SysUtils,Windows,rpinfoprovid,SyncObjs,rptypes,rpmunits,
{$IFDEF FPC}
 Math, ActiveX, ComObj, rpdirectwrite, Generics.Collections,
 rpdirectwriterenderer,
 rpmdconsts, rptruetype, rphtmlparser;
{$ELSE}
 System.Math,
{$IFDEF DOTNETD}
 System.Runtime.InteropServices,
{$ENDIF}
{$IFDEF WINDOWS_USEHARFBUZZ}
 rpICU,rpHarfBuzz,rpfreetype2,
{$ELSE}
 ActiveX,
 WinAPi.D2D1,ComObj,rpdirectwriterenderer,
{$ENDIF}
    rpmdconsts, rptruetype, System.Generics.Collections, rphtmlparser;
{$ENDIF}

{$IFDEF FPC}
const
  GGI_MARK_NONEXISTING_GLYPHS = 1;
  GGO_GLYPH_INDEX = $0080;

function GetGlyphIndicesW(hdc: HDC; lpstr: LPCWSTR; c: Integer; pgi: LPWORD; fl: DWORD): DWORD; stdcall; external 'gdi32.dll' name 'GetGlyphIndicesW';
{$ENDIF}

const
 MAXKERNINGS=10000;

type

 //TGetCharPlac=function (DC: HDC; p2: PWideChar; p3, p4:integer;
 //  var p5: TGCPResults; p6: DWORD): DWORD;stdcall;
 // external 'gdi32.dll' name 'GetCharacterPlacementW'
 TRpGDIInfoProvider=class(TRpInfoProvider)
  adc:HDC;
  fonthandle:THandle;
  //bitmap: VCL.Graphics.TBitmap;
  currentname:String;
  currentstyle:integer;
  //GetCharPlac:TGetCharPlac;
  //gdilib:THandle;
{$IFNDEF WINDOWS_USEHARFBUZZ}
  // The face GDI gives for each family, by style: bold (1) and italic (2)
  FFaceKeys:array[0..3] of TDictionary<string,Cardinal>;
{$ENDIF}
  procedure SelectFont(pdffont:TRpPDFFOnt);
  procedure FillFontData(pdffont:TRpPDFFont;data:TRpTTFontData;content:string);override;
  function NFCNormalize(astring:WideString):WideString;override;
  function GetCharWidth(pdffont:TRpPDFFont;data:TRpTTFontData;charcode:widechar):double;override;
  function GetGlyphWidth(pdffont:TRpPDFFont;data:TRpTTFontData;glyph:Integer;charC: widechar):double;override;
  function GetKerning(pdffont:TRpPDFFont;data:TRpTTFontData;leftchar,rightchar:widechar):integer;override;
  function  GetFontStream(data: TRpTTFontData): TMemoryStream;override;
  function GetFullFontStream(data: TRpTTFontData): TMemoryStream;override;
  function TextExtent(const Text:WideString;
     var Rect:TRect;adata: TRpTTFontData;pdfFOnt:TRpPDFFont;
     wordwrap:boolean;singleline:boolean;FontSize:double;IsHtml:boolean;
     RightToLeft:boolean): TRpLineInfoArray;override;
{$IFNDEF WINDOWS_USEHARFBUZZ}
{$IFDEF RPXPGDIFALLBACK}
  // Windows XP / no-DirectWrite fallback: simple GDI (ExtTextOut/glyph-index) text
  // measurement used when DirectWrite is not available on the host. It performs no
  // complex shaping or bidirectional reordering - left-to-right placement only - but
  // it keeps the OCX usable (and never AVs) on systems without dwrite.dll.
  // Compiled ONLY into the 32-bit OCX (RPXPGDIFALLBACK); the designer/runtime do not
  // declare or include this method and keep their original behaviour.
  function TextExtentGDI(const Text:WideString;
     var Rect:TRect;adata: TRpTTFontData;pdfFOnt:TRpPDFFont;
     wordwrap:boolean;singleline:boolean;FontSize:double;IsHtml:boolean): TRpLineInfoArray;
{$ENDIF}
  function GdiFaceKey(const AFactory:IDWriteFactory;const AFamily:string;AStyle:integer):Cardinal;
  procedure SetGlyphFace(const AFactory:IDWriteFactory;var Glyph:TGlyphPos;
    const ARequested:string;AStyle:integer;IsHtml:boolean);
{$ENDIF}
  function  GetFontStreamNative(data: TRpTTFontData): TMemoryStream;
{$IFDEF WINDOWS_USEHARFBUZZ}
  function CalcGlyphPositions(astring:WideString;adata:TRpTTFontData;pdffont:TRpPDFFont;direction: TRpBiDiDirection;
    script: string;FontSize:double):TGlyphPosArray;
{$ENDIF}
  constructor Create;
  destructor Destroy;override;
 end;




{$IFDEF WINDOWS_USEHARFBUZZ}
 var
 ftlibrary:FT_Library;
 initialized:boolean = false;
{$ENDIF}

implementation

//var
// adc:ThAndle;
// critsec:TCriticalSection;
const
 TTF_PRECISION=1000;



// typedef enum _NORM_FORM {
//  NormalizationOther = 0,
//  NormalizationC     = 1,  // Canonical Composition (NFC)
//  NormalizationD     = 2,  // Canonical Decomposition (NFD)
//  NormalizationKC    = 5,  // Compatibility Composition (NFKC)
//  NormalizationKD    = 6   // Compatibility Decomposition (NFKD)
//} NORM_FORM;

type
  TNormalizeStringFunc = function(
    NormForm: DWORD;
    lpSrcString: LPCWSTR;
    cwSrcLength: Integer;
    lpDstString: LPWSTR;
    cwDstLength: Integer
  ): Integer; stdcall;

var
  HKernel32: HMODULE = 0;
  _NormalizeString: TNormalizeStringFunc = nil;
  NormalizeStringChecked: Boolean = False;

procedure LoadNormalizeString;
begin
  if not NormalizeStringChecked then
  begin
    HKernel32 := LoadLibrary('kernel32.dll');
    if HKernel32 <> 0 then
      @_NormalizeString := GetProcAddress(HKernel32, 'NormalizeString');
    NormalizeStringChecked := True;
  end;
end;


function NormalizeToNFC(const S: UnicodeString): UnicodeString;
const
  NormalizationC = 1; // NFC
var
  requiredChars: Integer;
  writtenChars: Integer;
  buffer: PWideChar;
begin
  if S = '' then
    Exit('');

  LoadNormalizeString;

  // Si la función no existe en esta versión de Windows, devolvemos la original
  if not Assigned(_NormalizeString) then
  begin
    Result := S;
    Exit;
  end;

  // 1) pedir tamaño (devuelve número de caracteres necesarios, incluye terminador)
  //    Usamos Length(S) para no depender de terminadores NUL en la entrada.
  requiredChars := _NormalizeString(NormalizationC, PWideChar(S), Length(S), nil, 0);
  if requiredChars = 0 then
    RaiseLastOSError;

  // Reservar buffer (requiredChars es cantidad de WCHARs, incluye espacio para terminador)
  GetMem(buffer, requiredChars * SizeOf(WideChar));
  try
    // 2) normalizar: escribirá writtenChars (sin incluir el terminador)
    writtenChars := _NormalizeString(NormalizationC, PWideChar(S), Length(S), buffer, requiredChars);
    if writtenChars = 0 then
      RaiseLastOSError;

    // 3) construir el UnicodeString a partir del buffer (writtenChars no incluye el NUL)
    SetString(Result, buffer, writtenChars);
  finally
    FreeMem(buffer);
  end;
end;





constructor TRpGDIInfoProvider.Create;
begin
 inherited Create;
 currentname:='';
 currentstyle:=0;
 fonthandle:=0;
//  gdilib:=LoadLibrary('gdi32.dll');
//  if gdilib=0 then
//   RaiseLastOsError;
//  GetCharPlac:=GetProcAddress(gdilib,'GetCharacterPlacementW');
//  if not Assigned(GetCharPlac) then
//   RaiseLastOsError;
// bitmap:=VCL.Graphics.TBitmap.Create;
// bitmap.PixelFormat:=pf32bit;
// bitmap.Width:=10;
// bitmap.Height:=10;
 adc:=GetDc(0);
// adc:=bitmap.Canvas.Handle;

{$IFDEF WINDOWS_USEHARFBUZZ}
  if (not initialized) then
  begin
   CheckFreeTypeLoaded;
   CheckFreeType(FT_Init_FreeType(ftlibrary));
   InitICU;
   InitHarfBuzz;
   initialized:=true;
  end;
{$ELSE}
 // Inicializar COM
 CoInitialize(nil);
{$ENDIF}
end;
{$IFNDEF WINDOWS_USEHARFBUZZ}

procedure AdjustLineSpaces(line: TGlyphLine);
var keepNBSP:boolean;
 LastIndex:integer;
 ch:WideChar;
 isWS: boolean;
begin
 keepNBSP:=true;
 if (not line.IsRTL) then
 begin
    // La dirección principal es normal
    LastIndex := line.Glyphs.Count - 1;
    while LastIndex >= 0 do
    begin
      ch := line.Glyphs[LastIndex].CharCode;
      // comprobar whitespace básico (espacio, tab, CR, LF). Añade más códigos si quieres.
      isWS := (ch = WideChar(' ')) or (ch = WideChar(#9)) or (ch = WideChar(#10)) or (ch = WideChar(#13));

      // tratar NBSP (U+00A0)
      if ch = WideChar(#160) then
      begin
        if keepNBSP then
          isWS := False  // conservar NBSP
        else
          isWS := True;  // tratar NBSP como whitespace si keepNBSP = False
      end;

      if not isWS then
        Break;

      // eliminar último glifo lógico (trailing whitespace)
      line.Glyphs.Delete(LastIndex);
      Dec(LastIndex);
    end;
 end
 else
 begin
    // La dirección principal es RTL
    while line.Glyphs.Count>0 do
    begin
      ch := line.Glyphs[0].CharCode;
      // comprobar whitespace básico (espacio, tab, CR, LF). Añade más códigos si quieres.
      isWS := (ch = WideChar(' ')) or (ch = WideChar(#9)) or (ch = WideChar(#10)) or (ch = WideChar(#13));

      // tratar NBSP (U+00A0)
      if ch = WideChar(#160) then
      begin
        if keepNBSP then
          isWS := False  // conservar NBSP
        else
          isWS := True;  // tratar NBSP como whitespace si keepNBSP = False
      end;

      if not isWS then
        Break;

      // eliminar último glifo lógico (trailing whitespace)
      line.Glyphs.Delete(0);
    end;
 end;
end;


var
  SingletonDWriteFactory: IDWriteFactory;
{$IFDEF RPXPGDIFALLBACK}
  DWriteChecked: Boolean = False;
  DWriteUsable: Boolean = False;

// Returns the shared IDWriteFactory, or nil when DirectWrite is not available on
// this host (e.g. Windows XP, which has no dwrite.dll). The RTL binds
// DWriteCreateFactory dynamically (LoadLibrary), so this call does NOT add a
// static import of dwrite.dll and never prevents the OCX from loading. When the
// factory cannot be created the result is nil and the caller must fall back to
// the GDI text path. The previous implementation called _AddRef on a nil
// interface in that case, which produced an access violation on XP.
// Hardened version compiled ONLY into the 32-bit OCX (RPXPGDIFALLBACK).
function DWriteFactory(factoryType: TDWriteFactoryType=DWRITE_FACTORY_TYPE_SHARED): IDWriteFactory;
var
  LDWriteFactory: IDWriteFactory;
  hr: HRESULT;
begin
  Result := nil;
  // Once we know DirectWrite is missing, never retry (avoids repeated LoadLibrary).
  if DWriteChecked and (not DWriteUsable) then
    Exit;
  if SingletonDWriteFactory = nil then
  begin
    LDWriteFactory := nil;
    try
      hr := DWriteCreateFactory(factoryType, IID_IDWriteFactory, IUnknown(LDWriteFactory));
    except
      hr := E_FAIL;
    end;
    DWriteChecked := True;
    DWriteUsable := Succeeded(hr) and Assigned(LDWriteFactory);
    if not DWriteUsable then
      Exit; // DirectWrite unavailable -> caller uses the GDI fallback
    if InterlockedCompareExchangePointer(Pointer(SingletonDWriteFactory), Pointer(LDWriteFactory), nil) = nil then
      LDWriteFactory._AddRef;
  end;
  Result := SingletonDWriteFactory;
end;
{$ELSE}
function DWriteFactory(factoryType: TDWriteFactoryType=DWRITE_FACTORY_TYPE_SHARED): IDWriteFactory;
var
  LDWriteFactory: IDWriteFactory;
begin
  if SingletonDWriteFactory = nil then
  begin
    DWriteCreateFactory(factoryType, IID_IDWriteFactory, IUnknown(LDWriteFactory));
    if InterlockedCompareExchangePointer(Pointer(SingletonDWriteFactory), Pointer(LDWriteFactory), nil) = nil then
      LDWriteFactory._AddRef;
  end;
  Result := SingletonDWriteFactory;
end;
{$ENDIF}

// The font DirectWrite has for a GDI font name (12-10-2026). A GDI family can be a face of a
// typographic family: «Gotham Light», «Segoe UI Light» and «Arial Narrow» are, for DirectWrite,
// the families Gotham, Segoe UI and Arial with their weight or stretch. FindFamilyName does not
// find them; the font GDI takes for that name, through IDWriteGdiInterop, gives the family,
// weight, style and stretch to lay the text out with, and the font face. False when DirectWrite
// has no font for it.
function DWriteFontForGdiName(const AFactory: IDWriteFactory; var AFamily: WideString;
  ABold, AItalic: Boolean; var AWeight: DWRITE_FONT_WEIGHT; var AStyle: DWRITE_FONT_STYLE;
  var AStretch: DWRITE_FONT_STRETCH; out AFace: IDWriteFontFace): Boolean;
var
  interop: IDWriteGdiInterop;
{$IFDEF FPC}
  unk: IUnknown;
{$ENDIF}
  lf: LOGFONTW;
  font: IDWriteFont;
  family: IDWriteFontFamily;
  names: IDWriteLocalizedStrings;
  index, len: Cardinal;
  exists: BOOL;
  name: WideString;
begin
  Result := False;
  AFace := nil;
{$IFDEF FPC}
  if not Succeeded(AFactory.GetGdiInterop(unk)) then
    Exit;
  if not Supports(unk, IDWriteGdiInterop, interop) then
    Exit;
{$ELSE}
  if not Succeeded(AFactory.GetGdiInterop(interop)) then
    Exit;
{$ENDIF}
  FillChar(lf, SizeOf(lf), 0);
  lf.lfHeight := -100;
  if ABold then
    lf.lfWeight := FW_BOLD
  else
    lf.lfWeight := FW_NORMAL;
  if AItalic then
    lf.lfItalic := 1;
  lf.lfCharSet := DEFAULT_CHARSET;
  lf.lfOutPrecision := OUT_TT_ONLY_PRECIS;
  Move(PWideChar(AFamily)^, lf.lfFaceName[0], Min(Length(AFamily), LF_FACESIZE - 1) * SizeOf(WideChar));
  if not Succeeded(interop.CreateFontFromLOGFONT(lf, font)) or (font = nil) then
    Exit;
  if not Succeeded(font.CreateFontFace(AFace)) then
    Exit;
  AWeight := font.GetWeight;
  AStyle := font.GetStyle;
  AStretch := font.GetStretch;
  if Succeeded(font.GetFontFamily(family)) and Succeeded(family.GetFamilyNames(names)) then
  begin
    index := 0;
    exists := False;
    names.FindLocaleName(PWideChar(WideString('en-us')), index, exists);
    if not exists then
      index := 0;
    len := 0;
    if Succeeded(names.GetStringLength(index, len)) and (len > 0) then
    begin
      SetLength(name, len);
      if Succeeded(names.GetString(index, PWideChar(name), len + 1)) then
        AFamily := name;
    end;
  end;
  Result := True;
end;

// The key of the face (FontFaceKey) that GDI selects for a family and a style, bold (1)
// and italic (2), and 0 when DirectWrite has no font for them
function TRpGDIInfoProvider.GdiFaceKey(const AFactory: IDWriteFactory; const AFamily: string;
  AStyle: integer): Cardinal;
var
  family: WideString;
  weight: DWRITE_FONT_WEIGHT;
  style: DWRITE_FONT_STYLE;
  stretch: DWRITE_FONT_STRETCH;
  face: IDWriteFontFace;
begin
  AStyle := AStyle and 3;
  if not Assigned(FFaceKeys[AStyle]) then
    FFaceKeys[AStyle] := TDictionary<string,Cardinal>.Create;
  if FFaceKeys[AStyle].TryGetValue(AFamily, Result) then
    Exit;
  Result := 0;
  family := WideString(AFamily);
  if DWriteFontForGdiName(AFactory, family, (AStyle and 1) > 0, (AStyle and 2) > 0,
    weight, style, stretch, face) then
    Result := FontFaceKey(face);
  FFaceKeys[AStyle].Add(AFamily, Result);
end;

// THE FAMILY AND THE STYLE THAT GIVE THE FACE OF A GLYPH. DirectWrite takes the letters
// a font does not have from another one, and the PDF and GDI ask for it again by its
// name with the style of the text, which can be another font: Arial Italic has no Arabic,
// Arial does, and its glyphs were drawn with Arial Italic, as other letters. An HTML text
// asked for the font of the text itself, whatever the fallback was
procedure TRpGDIInfoProvider.SetGlyphFace(const AFactory: IDWriteFactory; var Glyph: TGlyphPos;
  const ARequested: string; AStyle: integer; IsHtml: boolean);
var
  i: integer;
begin
  AStyle := AStyle and 3;
  // The font of the text, as it was asked for
  if (not IsHtml) and (Glyph.FontFamily = '') then
    Exit;
  if (Glyph.FaceKey = 0) or (GdiFaceKey(AFactory, ARequested, AStyle) = Glyph.FaceKey) then
  begin
    if IsHtml then
      Glyph.FontFamily := ARequested;
    Exit;
  end;
  if Glyph.FontFamily = '' then
    Glyph.FontFamily := ARequested;
  for i := 0 to 3 do
    if GdiFaceKey(AFactory, Glyph.FontFamily, RP_FACE_STYLES[AStyle, i]) = Glyph.FaceKey then
    begin
      if i > 0 then
      begin
        Glyph.FaceStyle := RP_FACE_STYLES[AStyle, i];
        Glyph.HasFaceStyle := True;
      end;
      Exit;
    end;
end;

function TRpGDIInfoProvider.TextExtent(
  const Text: WideString;
  var Rect: TRect;
  adata: TRpTTFontData;
  pdfFont: TRpPDFFont;
  wordwrap: Boolean;
  singleline: Boolean;
  FontSize: Double;
  IsHtml: Boolean;
  RightToLeft: Boolean
): TRpLineInfoArray;
const
  DIP_TO_TWIPS_FACTOR = 15.0;
  POINTS_TO_DIPS_FACTOR = 4.0 / 3.0;
var
  Factory: IDWriteFactory;
  TextFormat: IDWriteTextFormat;
  TextLayout: IDWriteTextLayout;
  Renderer: TTextExtentRenderer;
  MaxLineWidth: Single;
  FontSizeInDips: Single;
  RectTopTwips: Single;
  i,j: Integer;
  LineInfo: TRpLineInfo;
  Line: TGlyphLine;
  Glyph: TGlyphPos;
  TotalWidth: Single;
  FamilyNameWide: WideString;
  FontWeight: DWRITE_FONT_WEIGHT;
  FontStyle: DWRITE_FONT_STYLE;
  FontStretch: DWRITE_FONT_STRETCH;
  FontCollection: IDWriteFontCollection;
  FontFamily: IDWriteFontFamily;
  Font: IDWriteFont;
  FontFace: IDWriteFontFace;
  Index: Cardinal;
  Exists: BOOL;
  FontMetrics: DWRITE_FONT_METRICS;
  scale: Single;
  tr: TDWriteTextRange;
  ascentSpacing:integer;
  PWideChartext: PWideChar;
  PlainText: WideString;
  LayoutText: WideString;
  lineEnd, nextStart: Integer;
  minLineCluster:integer;
  maxLineCluster:integer;
  lineCluster:integer;
  rectHeight:integer;
  lastTopPos:Integer;
  baseStyle:Integer;
  // Per-character font info map for HTML
  charFontFamilies: array of string;
  charFontSizes: array of Single;
  charHasFontSize: array of Boolean;
  charStyles: array of Integer;
  charBackColors: array of Integer;
  charHasBackColor: array of Boolean;
  charAligns: array of TRpTextAlign;
{$IFDEF FPC}
  inTag: Boolean;
  firstStrongRTL: Boolean;
  strongFound: Boolean;
  ci: Integer;
  cp: Integer;
  Segments: TList<THtmlSegment>;
  Seg: THtmlSegment;
  MapPos: Integer;
  SegLen: Integer;
  StyleVal: Integer;
  CurrentPos: Integer;
  Range: DWRITE_TEXT_RANGE;
  StyleVal2: Integer;
{$ENDIF}
begin
  tr.startPosition := 0;
  tr.length := Length(Text);
  Result := nil;
  Factory := DWriteFactory;
{$IFDEF RPXPGDIFALLBACK}
  // DirectWrite missing (e.g. Windows XP): fall back to the plain GDI measurement
  // path so the report still lays out and renders (without advanced shaping/bidi).
  if not Assigned(Factory) then
    Exit(TextExtentGDI(Text, Rect, adata, pdfFont, wordwrap, singleline, FontSize, IsHtml));
{$ELSE}
  if not Assigned(Factory) then Exit;
{$ENDIF}

  FamilyNameWide := WideString(adata.FamilyName);

  if pdfFont.Bold then
    FontWeight := DWRITE_FONT_WEIGHT_BOLD
  else
    FontWeight := DWRITE_FONT_WEIGHT_NORMAL;

  if pdfFont.Italic then
    FontStyle := DWRITE_FONT_STYLE_ITALIC
  else
    FontStyle := DWRITE_FONT_STYLE_NORMAL;

  baseStyle := 0;
  if pdfFont.Bold then
    baseStyle := baseStyle or 1;
  if pdfFont.Italic then
    baseStyle := baseStyle or 2;

  MaxLineWidth := Rect.Right - Rect.Left;
  FontSizeInDips := FontSize * POINTS_TO_DIPS_FACTOR;
  Rect.Left:=0;
  Rect.Width:=Round(MaxLineWidth);
  rectheight:=Rect.Bottom-Rect.Top;
  Rect.Top:=0;
  Rect.Height:=rectheight;




  // --- Obtener FontFace ---
  FontFace := nil;
  FontStretch := DWRITE_FONT_STRETCH_NORMAL;
  Factory.GetSystemFontCollection(FontCollection, False);
  FontCollection.FindFamilyName(PWideChar(FamilyNameWide), Index, Exists);
  if Exists then
  begin
    FontCollection.GetFontFamily(Index, FontFamily);
    FontFamily.GetFirstMatchingFont(FontWeight, DWRITE_FONT_STRETCH_NORMAL, FontStyle, Font);
    Font.CreateFontFace(FontFace);
  end
  else
    // A GDI name of a face of a typographic family; without a font face the metrics below
    // raised an access violation
    DWriteFontForGdiName(Factory, FamilyNameWide, pdfFont.Bold, pdfFont.Italic,
      FontWeight, FontStyle, FontStretch, FontFace);
  if FontFace = nil then
    raise Exception.Create('DirectWrite has no font for ' + String(FamilyNameWide));
  lastTopPos:=0;

  // --- Crear TextFormat ---
  Factory.CreateTextFormat(
    PWideChar(FamilyNameWide),
    nil,
    FontWeight,
    FontStyle,
    FontStretch,
    FontSizeInDips,
{$IFDEF FPC}
    PWideChar(WideString('en-us')),
{$ELSE}
    '',
{$ENDIF}
    TextFormat
  );

  // Detect paragraph direction from first strong character (skip HTML tags)
{$IFDEF FPC}
  inTag := False;
  firstStrongRTL := False;
  strongFound := False;
  for ci := 1 to Length(Text) do
  begin
    if Text[ci] = '<' then begin inTag := True; Continue; end;
    if Text[ci] = '>' then begin inTag := False; Continue; end;
    if inTag then Continue;
    cp := Ord(Text[ci]);
{$ELSE}
  var inTag: Boolean := False;
  var firstStrongRTL: Boolean := False;
  var strongFound: Boolean := False;
  for var ci := 1 to Length(Text) do
  begin
    if Text[ci] = '<' then begin inTag := True; Continue; end;
    if Text[ci] = '>' then begin inTag := False; Continue; end;
    if inTag then Continue;
    var cp: Integer := Ord(Text[ci]);
{$ENDIF}
    if cp <= $40 then Continue; // skip whitespace, control, digits, punctuation
    // Arabic
    if ((cp >= $600) and (cp <= $6FF)) or ((cp >= $750) and (cp <= $77F)) or
       ((cp >= $8A0) and (cp <= $8FF)) or ((cp >= $FB50) and (cp <= $FDFF)) or
       ((cp >= $FE70) and (cp <= $FEFF)) then
    begin firstStrongRTL := True; strongFound := True; Break; end;
    // Hebrew
    if ((cp >= $590) and (cp <= $5FF)) or ((cp >= $FB1D) and (cp <= $FB4F)) then
    begin firstStrongRTL := True; strongFound := True; Break; end;
    // Latin, Greek, Cyrillic = LTR
    if (cp >= $41) and (cp <= $24F) then
    begin strongFound := True; Break; end;
    // CJK = LTR
    if (cp >= $4E00) and (cp <= $9FFF) then
    begin strongFound := True; Break; end;
  end;
  // The bidi algorithm resolves the neutral characters (punctuation, brackets,
  // spaces) by the direction of the paragraph: its first strong letter, else
  // the direction of the object. Left to right, a period between Arabic and
  // Latin text went with the Latin text.
  if firstStrongRTL or ((not strongFound) and RightToLeft) then
    TextFormat.SetReadingDirection(DWRITE_READING_DIRECTION_RIGHT_TO_LEFT);

  // Initialize per-character font info arrays
  SetLength(charFontFamilies, 0);
  SetLength(charFontSizes, 0);
  SetLength(charHasFontSize, 0);
  SetLength(charStyles, 0);
  SetLength(charBackColors, 0);
  SetLength(charHasBackColor, 0);

  if IsHtml then
  begin
{$IFDEF FPC}
    Segments := ParseHtml(Text);
    try
      PlainText := '';
      for Seg in Segments do
        PlainText := PlainText + WideString(Seg.Text);
{$ELSE}
    var Segments := ParseHtml(Text);
    try
      PlainText := '';
      for var Seg in Segments do
        PlainText := PlainText + Seg.Text;
{$ENDIF}

      // Build per-character font info map
      SetLength(charFontFamilies, Length(PlainText));
      SetLength(charFontSizes, Length(PlainText));
      SetLength(charHasFontSize, Length(PlainText));
      SetLength(charStyles, Length(PlainText));
      SetLength(charBackColors, Length(PlainText));
      SetLength(charHasBackColor, Length(PlainText));
      SetLength(charAligns, Length(PlainText));
{$IFDEF FPC}
      MapPos := 0;
      for Seg in Segments do
      begin
        SegLen := Length(WideString(Seg.Text));
        StyleVal := 0;
        if hsBold in Seg.Styles then StyleVal := StyleVal or 1;
        if hsItalic in Seg.Styles then StyleVal := StyleVal or 2;
        if hsUnderline in Seg.Styles then StyleVal := StyleVal or 4;
        if hsStrikeOut in Seg.Styles then StyleVal := StyleVal or 8;
        for ci := MapPos to MapPos + SegLen - 1 do
        begin
          if Seg.FontFamily <> '' then
            charFontFamilies[ci] := Seg.FontFamily
          else if Assigned(adata) then
            charFontFamilies[ci] := adata.FamilyName
          else
            charFontFamilies[ci] := pdfFont.WFontName;
{$ELSE}
      var MapPos: Integer := 0;
      for var Seg in Segments do
      begin
        var SegLen := Length(Seg.Text);
        var StyleVal: Integer := 0;
        if hsBold in Seg.Styles then StyleVal := StyleVal or 1;
        if hsItalic in Seg.Styles then StyleVal := StyleVal or 2;
        if hsUnderline in Seg.Styles then StyleVal := StyleVal or 4;
        if hsStrikeOut in Seg.Styles then StyleVal := StyleVal or 8;
        for var ci := MapPos to MapPos + SegLen - 1 do
        begin
          if Seg.FontFamily <> '' then
            charFontFamilies[ci] := Seg.FontFamily
          else
            charFontFamilies[ci] := adata.FamilyName;
{$ENDIF}
          if Seg.HasFontSize then
            charFontSizes[ci] := Seg.FontSize
          else
            charFontSizes[ci] := FontSize;
          charHasFontSize[ci] := Seg.HasFontSize;
          charStyles[ci] := StyleVal;
          charBackColors[ci] := Seg.BackColor;
          charHasBackColor[ci] := Seg.HasBackColor;
          charAligns[ci] := Seg.Align;
        end;
        MapPos := MapPos + SegLen;
      end;

      PWideCharText := PWideChar(PlainText);
      Factory.CreateTextLayout(
        PWideCharText,
        Length(PlainText),
        TextFormat,
        MaxLineWidth / DIP_TO_TWIPS_FACTOR,
        0,
        TextLayout
      );

{$IFDEF FPC}
      CurrentPos := 0;
      for Seg in Segments do
      begin
        SegLen := Length(WideString(Seg.Text));
{$ELSE}
      var CurrentPos: Integer := 0;
      for var Seg in Segments do
      begin
        var SegLen := Length(Seg.Text);
        var Range: DWRITE_TEXT_RANGE;
{$ENDIF}
        Range.startPosition := CurrentPos;
        Range.length := SegLen;

        if hsBold in Seg.Styles then
          TextLayout.SetFontWeight(DWRITE_FONT_WEIGHT_BOLD, Range)
        else
          TextLayout.SetFontWeight(FontWeight, Range);

        if hsItalic in Seg.Styles then
          TextLayout.SetFontStyle(DWRITE_FONT_STYLE_ITALIC, Range)
        else
          TextLayout.SetFontStyle(FontStyle, Range);

        TextLayout.SetUnderline(hsUnderline in Seg.Styles, Range);
        TextLayout.SetStrikethrough(hsStrikeOut in Seg.Styles, Range);

        // Apply font family change to DirectWrite layout
        if Seg.FontFamily <> '' then
          TextLayout.SetFontFamilyName(PWideChar(WideString(Seg.FontFamily)), Range);

        // Apply font size change to DirectWrite layout
        if Seg.HasFontSize then
          TextLayout.SetFontSize(Seg.FontSize * POINTS_TO_DIPS_FACTOR, Range);

{$IFDEF FPC}
        StyleVal2 := 0;
{$ELSE}
        var StyleVal2: Integer := 0;
{$ENDIF}
        if hsBold in Seg.Styles then StyleVal2 := StyleVal2 or 1;
        if hsItalic in Seg.Styles then StyleVal2 := StyleVal2 or 2;
        if hsUnderline in Seg.Styles then StyleVal2 := StyleVal2 or 4;
        if hsStrikeOut in Seg.Styles then StyleVal2 := StyleVal2 or 8;

        if (StyleVal2 <> 0) or Seg.HasColor then
           TextLayout.SetDrawingEffect(TStyleEffect.Create(StyleVal2, Seg.Color, Seg.HasColor) as IUnknown, Range);

        CurrentPos := CurrentPos + SegLen;
      end;
    finally
      Segments.Free;
    end;
  end
  else
  begin
    PWideCharText:=PWideChar(Text);
    // --- Crear TextLayout ---
    Factory.CreateTextLayout(
      PWideChartext,
      Length(Text),
      TextFormat,
      MaxLineWidth / DIP_TO_TWIPS_FACTOR,
      0,
      TextLayout
    );
  end;

  // The text DirectWrite lays out, which its clusters count
  if IsHtml then
    LayoutText := PlainText
  else
    LayoutText := Text;

  // --- Obtener métricas de la fuente ---
  FontFace.GetMetrics(FontMetrics);
  scale := FontSizeInDips / FontMetrics.DesignUnitsPerEm;

  // --- Crear Renderer y disparar layout ---
  Renderer := TTextExtentRenderer.Create(TextLayout,PWideChartext);
  try
    Renderer.FontFace := FontFace;
    TextLayout.Draw(nil, Renderer, 0, 0);

    SetLength(Result, Renderer.Lines.Count);
    RectTopTwips := 0;
    ascentSpacing:=Round(FontMetrics.ascent*scale*15);
    RectTopTwips:=RectTopTwips+ascentSpacing;

    TotalWidth := 0;

    // --- Iterar líneas ---
    for i := 0 to Renderer.Lines.Count - 1 do
    begin
      AdjustLineSpaces(Renderer.Lines[i]);
      minLineCluster:=MaxInt;
      maxLineCluster:=-1;
      Line := Renderer.Lines[i];
      LineInfo.Glyphs := TGlyphPosArray(Line.Glyphs.ToArray);
      LineInfo.Width := 0;
      for j:=0 to Length(LineInfo.Glyphs)-1 do
      begin
        LineCluster:=LineInfo.Glyphs[j].LineCluster;
        Glyph:=Line.Glyphs[j];
        LineInfo.Width := LineInfo.Width + Line.Glyphs[j].XAdvance;
        // Propagate per-character font info to glyphs (HTML mode)
        if (Length(charFontFamilies) > 0) and (LineCluster >= 0) and (LineCluster < Length(charFontFamilies)) then
        begin
          SetGlyphFace(Factory, LineInfo.Glyphs[j], charFontFamilies[LineCluster],
            baseStyle or charStyles[LineCluster], True);
          LineInfo.Glyphs[j].FontSize := charFontSizes[LineCluster];
          LineInfo.Glyphs[j].HasFontSize := charHasFontSize[LineCluster];
          LineInfo.Glyphs[j].Style := charStyles[LineCluster];
          LineInfo.Glyphs[j].BackColor := charBackColors[LineCluster];
          LineInfo.Glyphs[j].HasBackColor := charHasBackColor[LineCluster];
        end
        else
          SetGlyphFace(Factory, LineInfo.Glyphs[j], string(adata.FamilyName), baseStyle, False);
        if (maxLineCluster<LineCluster) then
          maxLineCluster:=LineCluster;
        if (minLineCluster>LineCluster) then
          minLineCluster:=LineCluster;
      end;
      if ((Line.Glyphs.Count > 0)  and (minLineCluster>=0)) then
      begin
        LineInfo.Position := minLineCluster+1;
        LineINfo.Size:=maxLineCluster-minLineCluster+1;
        // THE TEXT OF THE LINE AND ITS CLUSTERS, as the other providers (12-10-2026): the
        // clusters of DirectWrite count the characters of the whole text laid out (without
        // the HTML tags), while the PDF reads them as positions in Text of the line
        // (TextoDeCadaGlifo, ToUnicode). The text was copied from the HTML source and the
        // clusters were absolute: they only matched on the first line, before any tag.
        LineInfo.Text := Copy(LayoutText, LineInfo.Position, LineInfo.Size);
        for j:=0 to Length(LineInfo.Glyphs)-1 do
          if (LineInfo.Glyphs[j].LineCluster>=Cardinal(minLineCluster)) then
            LineInfo.Glyphs[j].LineCluster := LineInfo.Glyphs[j].LineCluster - Cardinal(minLineCluster);
      end
      else
      begin
        LineInfo.Position := 0;
        LineInfo.Size := 0;
        LineInfo.Text := '';
      end;

      // LineInfo.TopPos := Round(RectTopTwips);
      LineInfo.TopPos := Round(Line.BaselineY*DIP_TO_TWIPS_FACTOR);
      lastTopPos:=LineInfo.TopPos;


      // --- Interlineado correcto en TWIPS ---
      LineInfo.LineHeight := Round((FontMetrics.Ascent + FontMetrics.Descent + FontMetrics.LineGap) * scale * DIP_TO_TWIPS_FACTOR);
      LineInfo.Height := Round(LineInfo.LineHeight);
      LineInfo.lastline := (i = Renderer.Lines.Count - 1);
      LineInfo.Align := rtaNone;
      if (LineInfo.Position > 0) and (LineInfo.Position <= Length(charAligns)) then
        LineInfo.Align := charAligns[LineInfo.Position - 1];

      RectTopTwips := RectTopTwips + LineInfo.LineHeight;

      if LineInfo.Width > TotalWidth then
        TotalWidth := LineInfo.Width;

      Result[i] := LineInfo;
    end;

    // The text of a line ends where its last cluster does, not where it starts: a ligature
    // (lam-alef) at the end of a line is two characters. Up to the next line, without the
    // white space and line breaks in between.
    for i := 0 to High(Result) do
      if (Result[i].Size > 0) then
      begin
        nextStart := Length(LayoutText);
        for j := i + 1 to High(Result) do
          if (Result[j].Size > 0) then
          begin
            nextStart := Result[j].Position - 1;
            break;
          end;
        lineEnd := nextStart;
        while ((lineEnd > Result[i].Position - 1 + Result[i].Size) and
          ((LayoutText[lineEnd] = ' ') or (LayoutText[lineEnd] = #9) or
           (LayoutText[lineEnd] = #10) or (LayoutText[lineEnd] = #13))) do
          Dec(lineEnd);
        if (lineEnd > Result[i].Position - 1 + Result[i].Size) then
        begin
          Result[i].Size := lineEnd - (Result[i].Position - 1);
          Result[i].Text := Copy(LayoutText, Result[i].Position, Result[i].Size);
        end;
      end;

    // Ajustar rectángulo final
    Rect.Right := Rect.Left + Round(TotalWidth);
    Rect.Height := (LastTopPos-Rect.Top) + Round((FontMetrics.Descent + FontMetrics.LineGap) * scale * DIP_TO_TWIPS_FACTOR);
  finally
    Renderer.Free;
  end;
end;

{$IFDEF RPXPGDIFALLBACK}
// ---------------------------------------------------------------------------
//  TextExtentGDI - Windows XP / no-DirectWrite fallback
// ---------------------------------------------------------------------------
//  Plain GDI text measurement used when DirectWrite is not available. It produces
//  the same TRpLineInfoArray / glyph-index contract the rest of the engine (and the
//  ETO_GLYPH_INDEX painting in rpgdidriver) expects, but with simple left-to-right
//  placement: no complex shaping, ligatures, kerning or bidirectional reordering.
//  All coordinates are in TWIPS, matching the DirectWrite path.
function TRpGDIInfoProvider.TextExtentGDI(
  const Text: WideString;
  var Rect: TRect;
  adata: TRpTTFontData;
  pdfFont: TRpPDFFont;
  wordwrap: Boolean;
  singleline: Boolean;
  FontSize: Double;
  IsHtml: Boolean
): TRpLineInfoArray;
var
  WorkText: WideString;
  Segments: THtmlSegmentList;
  Seg: THtmlSegment;
  dpi: Integer;
  tm: TTextMetricW;
  factor: Double;              // device px (at the 1000pt measuring font) -> TWIPS
  ascentTwips: Integer;
  lineHeightTwips: Integer;
  descentLeadingTwips: Integer;
  MaxLineWidth: Integer;       // TWIPS
  n, i: Integer;
  advances: array of Integer;  // 1-based: TWIPS advance per character
  glyphs: array of Word;       // 1-based: glyph index per character
  sz: TSize;
  gi: Word;
  ch: WideChar;
  lineStart, lineWidth, lastBreak: Integer;
  lines: TList<TRpLineInfo>;
  LineInfo: TRpLineInfo;
  TotalWidth: Integer;

  procedure EmitLine(s, e: Integer);   // inclusive, 1-based; e<s => empty line
  var
    k, w, cnt, idx, te: Integer;
    gp: TGlyphPos;
    glist: TGlyphPosArray;
  begin
    te := e;
    while (te >= s) and ((WorkText[te] = ' ') or (WorkText[te] = #9) or
                         (WorkText[te] = #13) or (WorkText[te] = #10)) do
      Dec(te);
    cnt := te - s + 1;
    if cnt < 0 then cnt := 0;
    LineInfo := Default(TRpLineInfo);
    SetLength(glist, cnt);
    w := 0;
    idx := 0;
    for k := s to te do
    begin
      gp := Default(TGlyphPos);
      gp.GlyphIndex := glyphs[k];
      gp.XAdvance := advances[k];
      gp.CharCode := WorkText[k];
      gp.Cluster := idx;            // 0-based within the line
      gp.LineCluster := k - 1;      // 0-based absolute index into WorkText
      gp.FontSize := FontSize;
      glist[idx] := gp;
      w := w + advances[k];
      Inc(idx);
    end;
    LineInfo.Glyphs := glist;
    LineInfo.Width := w;
    LineInfo.Position := s;
    LineInfo.Size := cnt;
    LineInfo.Text := Copy(WorkText, s, cnt);
    LineInfo.TopPos := ascentTwips + lines.Count * lineHeightTwips;
    LineInfo.LineHeight := lineHeightTwips;
    LineInfo.Height := lineHeightTwips;
    LineInfo.lastline := False;     // fixed after the loop
    lines.Add(LineInfo);
  end;

begin
  Result := nil;

  // Resolve plain text (HTML styling is ignored in the fallback).
  if IsHtml then
  begin
    WorkText := '';
    Segments := ParseHtml(Text);
    try
      for Seg in Segments do
        WorkText := WorkText + Seg.Text;
    finally
      Segments.Free;
    end;
  end
  else
    WorkText := Text;

  SelectFont(pdfFont);
  dpi := GetDeviceCaps(adc, LOGPIXELSX);
  if dpi <= 0 then dpi := 96;
  FillChar(tm, SizeOf(tm), 0);
  GetTextMetricsW(adc, tm);

  // The font selected by SelectFont is a TTF_PRECISION (1000pt) measuring font.
  // Convert its device-pixel metrics to TWIPS at the requested FontSize:
  //   twips = px * FontSize * 1440 / (dpi * TTF_PRECISION)
  factor := FontSize * 1440.0 / (dpi * TTF_PRECISION);
  ascentTwips := Round(tm.tmAscent * factor);
  lineHeightTwips := Round((tm.tmHeight + tm.tmExternalLeading) * factor);
  if lineHeightTwips <= 0 then
    lineHeightTwips := Round(FontSize * 20);
  descentLeadingTwips := Round((tm.tmDescent + tm.tmExternalLeading) * factor);

  MaxLineWidth := Rect.Right - Rect.Left;
  Rect.Left := 0;
  Rect.Top := 0;

  n := Length(WorkText);
  SetLength(advances, n + 1);
  SetLength(glyphs, n + 1);
  for i := 1 to n do
  begin
    ch := WorkText[i];
    gi := 0;
    if GetGlyphIndicesW(adc, @ch, 1, @gi, GGI_MARK_NONEXISTING_GLYPHS) <> GDI_ERROR then
    begin
      if gi = $FFFF then
        gi := 0;                    // missing glyph -> .notdef
    end;
    glyphs[i] := gi;
    if (ch = #13) or (ch = #10) then
      advances[i] := 0
    else if GetTextExtentPoint32W(adc, @ch, 1, sz) then
      advances[i] := Round(sz.cx * factor)
    else
      advances[i] := 0;
  end;

  lines := TList<TRpLineInfo>.Create;
  try
    i := 1;
    lineStart := 1;
    lineWidth := 0;
    lastBreak := 0;
    while i <= n do
    begin
      ch := WorkText[i];
      if (ch = #10) and (not singleline) then
      begin
        EmitLine(lineStart, i - 1);
        Inc(i);
        lineStart := i; lineWidth := 0; lastBreak := 0;
        Continue;
      end;
      if (ch = #13) or ((ch = #10) and singleline) then
      begin
        Inc(i);
        Continue;
      end;
      if wordwrap and (not singleline) and (i > lineStart) and
         (lineWidth + advances[i] > MaxLineWidth) and (MaxLineWidth > 0) then
      begin
        if lastBreak >= lineStart then
        begin
          EmitLine(lineStart, lastBreak);
          i := lastBreak + 1;
        end
        else
        begin
          EmitLine(lineStart, i - 1);
        end;
        lineStart := i; lineWidth := 0; lastBreak := 0;
        Continue;
      end;
      lineWidth := lineWidth + advances[i];
      if ch = ' ' then
        lastBreak := i;
      Inc(i);
    end;
    if lineStart <= n then
      EmitLine(lineStart, n);
    if lines.Count = 0 then
      EmitLine(1, 0);              // empty text -> one empty line with valid metrics

    SetLength(Result, lines.Count);
    TotalWidth := 0;
    for i := 0 to lines.Count - 1 do
    begin
      LineInfo := lines[i];
      LineInfo.lastline := (i = lines.Count - 1);
      Result[i] := LineInfo;
      if LineInfo.Width > TotalWidth then
        TotalWidth := LineInfo.Width;
    end;
  finally
    lines.Free;
  end;

  Rect.Right := Rect.Left + TotalWidth;
  Rect.Height := Result[High(Result)].TopPos + descentLeadingTwips;
end;
{$ENDIF} // RPXPGDIFALLBACK
{$ENDIF}

{$IFDEF WINDOWS_USEHARFBUZZ}
function TRpGDIInfoProvider.TextExtent(
  const Text: WideString;
  var Rect: TRect;
  adata: TRpTTFontData;
  pdfFont: TRpPDFFont;
  wordwrap: Boolean;
  singleline: Boolean;
  FontSize: Double;
  IsHtml: Boolean;
  RightToLeft: Boolean
): TRpLineInfoArray;
var
  lineSubTexts: TList<TLineSubText>;
  lineSubText: TLineSubText;
  line: UnicodeString;
  Bidi: TICUBidi;
  logicalRuns: TList<TBidiRun>;
  logicalRun, vRun: TBidiRun;
  direction: TRpBidiDirection;
  positions: TGlyphPosArray;
  lineWidthLimit, posY, maxWidth: Double;
  chunks:TList<TGlyphPosArray>;
  chunk: TGlyphPosArray;
  calculatedLines: TList<TLineGlyphs>;
  calculatedLine:TLineGlyphs;
  j, k: Integer;
  visualRuns: TList<TBidiRun>;
  LineInfo: TRpLineInfo;
  possibleBreaksCharIdx: TDictionary<Integer,Integer>;
  remaining:double;
  g:TGlyphPos;
  runWidth:integer;
  currentChunk: TLineGlyphs;
  visualGlyphs:TList<TGlyphPos>;
  runOffset:integer;
  leading: integer;
  linespacing:integer;
  linespacingEM: double;
  textHeight:integer;
  ascentSpacing:integer;
  Segments: THtmlSegmentList;
  PlainText: WideString;
  Seg: THtmlSegment;
  RunAbsStart, RunLen, SegStartAbs, SegLen, SegEndAbs: Integer;
  IntStart, IntEnd: Integer;
  ChunkText: WideString;
  activeSize: Double;
begin
  InitICU;
  InitHarfBuzz;

 linespacingEM:=(adata.Height)/1000;
 linespacing:=Round(linespacingEM*FontSize*20);

 ascentSpacing:=Round((adata.Ascent)*FontSize*20/1000);
 PosY:=0;
 PosY:=PosY+ascentSpacing;

 // Parse HTML or wrap in a single no-style segment
 if IsHtml then
   Segments := ParseHtml(Text)
 else
 begin
   Segments := THtmlSegmentList.Create(True);
   Segments.Add(THtmlSegment.Create(Text, []));
 end;

 try
   PlainText := '';
   for Seg in Segments do
     PlainText := PlainText + Seg.Text;

   lineSubTexts := DividesIntoLines(PlainText);
   SetLength(Result, 0);
   maxWidth := 0;
   lineWidthLimit := Rect.Right - Rect.Left;
   // Relative rectangle on return (Left/Top 0, Right/Bottom = size), the contract of the
   // DirectWrite TextExtent above and of TextExtentSimple; TextRect reads Bottom as the
   // height when it centres or bottom-aligns. Same fix as rpinfoprovft.pas.
   Rect.Left := 0;
   Rect.Top := 0;

   try
    for lineSubText in lineSubTexts do
    begin
      line := Copy(PlainText, lineSubText.Position, lineSubText.Length);
      // What is created for the paragraph is freed at its end, as in
      // TRpFTInfoProvider.TextExtentHtml (18-10-2026)
      possibleBreaksCharIdx := FillPossibleLineBreaksString(line);

      calculatedLines := TList<TLineGlyphs>.Create;
      logicalRuns := nil;
      visualRuns := nil;
      currentChunk := nil;
      try
      Bidi := TICUBidi.Create;
      try
        // $FF (UBIDI_DEFAULT_RTL) only in a right-to-left object: elsewhere a line with no
        // letter of its own direction (a row of emoji) would come out backwards. Same rule as
        // TRpFTInfoProvider.TextExtentHtml.
        if not Bidi.SetPara(line, BidiParagraphLevel(RightToLeft)) then
          raise Exception.Create('Bidi error');
        logicalRuns := Bidi.GetLogicalRuns(line);
      finally
        Bidi.Free;
      end;

      remaining:=lineWidthLimit;

      var textOffset:=lineSubtext.Position-1;
      currentChunk:=TLineGlyphs.Create(textOffset);
      for logicalRun in logicalRuns do
      begin
        if logicalRun.Direction = UBIDI_RTL then
          direction := RP_UBIDI_RTL
        else
          direction := RP_BIDI_LTR;
        runOffset:=logicalRun.LogicalStart;

        // Intersect this bidi run with HTML segments
        RunAbsStart := lineSubText.Position + logicalRun.LogicalStart;
        RunLen := logicalRun.Length;
        SegStartAbs := 1;

        for Seg in Segments do
        begin
          SegLen := Length(Seg.Text);
          SegEndAbs := SegStartAbs + SegLen;
          IntStart := Max(RunAbsStart, SegStartAbs);
          IntEnd := Min(RunAbsStart + RunLen, SegEndAbs);

          if IntStart < IntEnd then
          begin
            if Seg.HasFontSize then
              activeSize := Seg.FontSize
            else
              activeSize := FontSize;
            ChunkText := Copy(PlainText, IntStart, IntEnd - IntStart);
            positions := CalcGlyphPositions(
              ChunkText,
              adata,
              pdfFont,
              direction,
              logicalRun.ScriptString,
              activeSize
            );

            runWidth:=0;
            for k:=0 to Length(positions)-1 do
            begin
              runWidth:=runWidth+positions[k].XAdvance;
              positions[k].LineCluster:=positions[k].Cluster + (IntStart - lineSubText.Position);
              // Store HTML style bits in glyph
              positions[k].Style := 0;
              if hsBold in Seg.Styles then positions[k].Style := positions[k].Style or 1;
              if hsItalic in Seg.Styles then positions[k].Style := positions[k].Style or 2;
              if hsUnderline in Seg.Styles then positions[k].Style := positions[k].Style or 4;
              if hsStrikeOut in Seg.Styles then positions[k].Style := positions[k].Style or 8;
              if Seg.FontFamily <> '' then
                positions[k].FontFamily := Seg.FontFamily
              else
                positions[k].FontFamily := pdfFont.WFontName;
              positions[k].FontSize := activeSize;
              positions[k].HasFontSize := Seg.HasFontSize;
            end;

            if ((runWidth<=remaining) or (not WordWrap)) then
            begin
              for g in positions do
                currentChunk.AddGlyph(g, runOffset);
              remaining:=remaining-runwidth;
            end
            else
            begin
              if direction = RP_UBIDI_RTL then
                chunks := BreakChunksRTL(positions, remaining, lineWidthLimit ,possibleBreaksCharIdx,line)
              else
                chunks := BreakChunksLTR(positions, remaining, lineWidthLimit ,possibleBreaksCharIdx,line);
              try
              for j:=0 to chunks.Count-1 do
              begin
                chunk:=chunks[j];
                if (j=0) then
                begin
                  for g in chunk do
                    currentChunk.AddGlyph(g,runOffset);
                  calculatedLines.Add(currentChunk);
                  currentChunk:=TLineGlyphs.Create(textOffset);
                  remaining:=lineWidthLimit;
                end
                else if (j=chunks.Count-1) then
                begin
                  remaining:=lineWidthLimit;
                  for g in chunk do
                  begin
                    currentChunk.AddGlyph(g,runOffset);
                    remaining:=remaining-g.XAdvance;
                  end;
                end
                else
                begin
                  for g in chunk do
                    currentChunk.AddGlyph(g,runOffset);
                  remaining:=lineWidthLimit;
                  calculatedLines.Add(currentChunk);
                  currentChunk:=TLineGlyphs.Create(textOffset);
                end;
              end;
              finally
                chunks.Free;
              end;
            end;
          end;
          SegStartAbs := SegEndAbs;
        end;
      end;
      // An empty paragraph is a line too ("a<br><br>b" is three lines), as
      // DirectWrite and TRpFTInfoProvider.TextExtentHtml (18-10-2026)
      if (currentChunk.Glyphs.Count>0) or (calculatedLines.Count=0) then
      begin
        calculatedLines.Add(currentChunk);
      end;

      // Visual ordering
      Bidi := TICUBidi.Create;
      try
        if not Bidi.SetPara(line, BidiParagraphLevel(RightToLeft)) then
          raise Exception.Create('VisualRuns error');
        visualRuns := Bidi.GetVisualRuns(line);
      finally
        Bidi.Free;
      end;

      for calculatedLine in calculatedLines do
      begin
        var minCluster:=calculatedline.MinClusterText;
        var maxCluster:=calculatedline.MaxClusterText;

        visualGlyphs:=TList<TGlyphPos>.Create;
        try
        for vRun in visualRuns do
        begin
         if vRun.Direction = UBIDI_RTL then
         begin
          direction := RP_UBIDI_RTL;
          for k:=vRun.LogicalStart+vRun.Length downto vRun.LogicalStart+1  do
          begin
           if (calculatedLine.ClusterMap.ContainsKey(k)) then
           begin
            var lst := calculatedLine.ClusterMap[k];
            for j:=0 to lst.Count-1 do
              visualGlyphs.Add(calculatedline.Glyphs[lst[j]]);
           end;
          end;
         end
         else
         begin
          direction := RP_BIDI_LTR;
          for k:=vRun.LogicalStart+1 to vRun.LogicalStart+vRun.Length do
          begin
            if (calculatedLine.ClusterMap.ContainsKey(k)) then
            begin
              var lst := calculatedLine.ClusterMap[k];
              for j:=0 to lst.Count-1 do
                visualGlyphs.Add(calculatedline.Glyphs[lst[j]]);
            end;
          end;
         end;
        end;
        LineInfo.Glyphs:=TGlyphPosArray(visualGlyphs.ToArray());

        if Length(LineInfo.Glyphs) > 0 then
        begin
          LineInfo.Position := minCluster;
          LineInfo.Size := maxCluster - minCluster + 1;
          LineInfo.Text :=Copy(PlainText, minCluster, maxCluster - minCluster + 1);
        end
        else
        begin
          // An empty line: no cluster, the start of its paragraph
          LineInfo.Position := lineSubText.Position;
          LineInfo.Size := 0;
          LineInfo.Text := '';
        end;
        LineInfo.TopPos := Round(posY);

        LineInfo.Width := 0;
        for k := 0 to High(LineInfo.Glyphs) do
          LineInfo.Width := LineInfo.Width + LineInfo.Glyphs[k].XAdvance;

        LineInfo.Height := Round(linespacing);
        LineInfo.LineHeight := linespacing;
        LineInfo.lastline := False;

        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := LineInfo;

        if LineInfo.Width > maxWidth then maxWidth := LineInfo.Width;
        posY := posY + linespacing;
        finally
          visualGlyphs.Free;
        end;
      end;

      finally
        // The last chunk is the list's when it became a line
        if (currentChunk <> nil) and (calculatedLines.IndexOf(currentChunk) < 0) then
          currentChunk.Free;
        for calculatedLine in calculatedLines do
          calculatedLine.Free;
        calculatedLines.Free;
        logicalRuns.Free;
        visualRuns.Free;
        possibleBreaksCharIdx.Free;
      end;
    end;

    if Length(Result) > 0 then
      Result[High(Result)].lastline := True;
    AlignHtmlLines(Result, Segments);

   finally
    lineSubTexts.Free;
   end;
 finally
   Segments.Free;
 end;

  Rect.Right := Rect.Left + Round(maxWidth);
  Rect.Bottom := Rect.Top + Round(posY-ascentSpacing);
end;

function TRpGDIInfoProvider.CalcGlyphPositions(
  astring: WideString;
  adata: TRpTTFontData;
  pdffont: TRpPDFFont;
  direction: TRpBiDiDirection;
  script: string;
  FontSize: double): TGlyphPosArray;

var
  Font: THBFont;
  Buf: THBBuffer;
  GlyphInfo: TArray<THBGlyphInfo>;
  GlyphPos: TArray<THBGlyphPosition>;
  i: Integer;
  mem: Pointer;
  shapeData: TShapingData;
  scale:double;
  fontScaleValue: Int32;
begin
  InitHarfBuzz;
  SetLength(Result, 0);
  if astring = '' then Exit;

  if not adata.LoadedFace then
  begin
    shapeData := TShapingData.Create;
    adata.FontData.Fontdata.Position := 0;
    mem := adata.FontData.Fontdata.Memory;
    CheckFreeType(FT_New_Memory_Face(ftlibrary, mem, adata.FontData.Fontdata.Size, 0, shapedata.FreeTypeFace));

    adata.CustomImplementation := shapedata;
    adata.LoadedFace := True;
    shapedata.Font := THBFont.CreateReferenced(shapeData.FreeTypeFace);
    Font := shapedata.Font;

    // Configuramos FreeType con el tamaño en points y DPI 1440
    CheckFreeType(FT_Set_Char_Size(shapedata.FreeTypeFace, 0, 64 * 100, 720, 720));
  end
  else
    shapeData := adata.CustomImplementation as TShapingData;


  Font := shapedata.Font;

  try

    // --- Comentadas las líneas de escala personalizada
    fontScaleValue := Round(FontSize * 20.0);
    Font.PTEM := FontSize;
    Font.SetScale(fontScaleValue, fontScaleValue);
    Font.FTFontSetFuncs;

    // scale:=FontSize*20/adata.UnitsPerEM;
    // scale := 14/72;
    scale:=1;
    Buf := THBBuffer.Create;
    try
      if direction = TRpBiDiDirection.RP_UBIDI_RTL then
        Buf.Direction := hbdRTL
      else
        Buf.Direction := hbdLTR;

      Buf.Script := THBScript.FromString(script);
      if script = 'Arab' then
        Buf.Language := hb_language_from_string('ar', -1);

      Buf.AddUTF16(astring,0,Length(astring));
      Buf.Shape(Font);

      GlyphInfo := Buf.GetGlyphInfos;
      GlyphPos := Buf.GetGlyphPositions;
      SetLength(Result, Length(GlyphInfo));

      for i := 0 to High(GlyphInfo) do
      begin
        Result[i].GlyphIndex := GlyphInfo[i].Codepoint;
        // ahora devuelve la posición en la escala por defecto de HarfBuzz
        Result[i].XAdvance := Round(GlyphPos[i].XAdvance*scale);
        Result[i].XOffset  := Round(GlyphPos[i].XOffset*scale);
        Result[i].YOffset  := Round(GlyphPos[i].YOffset*scale);
        Result[i].CharCode := astring[GlyphInfo[i].Cluster + 1];
        Result[i].Cluster  := GlyphInfo[i].Cluster+1;
      end;
    finally
      Buf.Destroy;
    end;
  finally
    // Font.Destroy; // si lo necesitas
  end;
end;

{$ENDIF}

function TRpGDIInfoProvider.NFCNormalize(astring:WideString):WideString;
begin
 Result:=NormalizeToNFC(astring);
end;

destructor TRpGDIInfoProvider.destroy;
{$IFNDEF WINDOWS_USEHARFBUZZ}
var
 i:integer;
{$ENDIF}
begin
{$IFNDEF WINDOWS_USEHARFBUZZ}
 for i:=0 to 3 do
  FFaceKeys[i].Free;
{$ENDIF}
 if fonthandle<>0 then
  DeleteObject(fonthandle);
// if gdilib<>0 then
//  FreeLibrary(gdilib);
// bitmap.Free;
 inherited destroy;
end;

procedure TRpGDIInfoProvider.SelectFont(pdffont:TRpPDFFOnt);
var
 LogFont:TLogFont;
 i:integer;
{$IFDEF DOTNETD}
 afontname:string;
{$ENDIF}
 lastError:Integer;
begin
 if ((currentname=pdffont.WFontName) and (currentstyle=pdffont.GetFullStyleKey)) then
  exit;
 currentname:=pdffont.WFontName;
 currentstyle:=pdffont.GetFullStyleKey;
 if fonthandle<>0 then
 begin
  DeleteObject(fonthandle);
  fonthandle:=0;
 end;
 LogFont.lfHeight:=Round(-TTF_PRECISION*GetDeviceCaps(adc,LOGPIXELSX)/72);

 LogFont.lfWidth:=0;
 LogFont.lfEscapement:=0;
 LogFont.lfOrientation:=0;

 if (pdffont.Bold) then
  LogFont.lfWeight:=FW_BOLD
 else
  LogFont.lfWeight:=FW_NORMAL;
 if (pdffont.Italic) then
  LogFont.lfItalic:=1
 else
  LogFont.lfItalic:=0;
 if (pdffont.Underline) then
  LogFont.lfUnderline:=1
 else
  Logfont.lfUnderline:=0;
 if (pdffont.StrikeOut) then
  LogFont.lfStrikeOut:=1
 else
  LogFont.lfStrikeOut:=0;
 LogFont.lfCharSet:=DEFAULT_CHARSET;
 lOGfONT.lfOutPrecision:=OUT_tt_onLy_PRECIS;
 LogFont.lfClipPrecision:=CLIP_DEFAULT_PRECIS;
 LogFont.lfEscapement:=0;
 LogFont.lfOrientation:=0;
 // Low Quality high measurement precision
 // LogFont.lfQuality:=Draft_QUALITY;
 // Improving quality
 LogFont.lfQuality:=PROOF_QUALITY;
 LogFont.lfPitchAndFamily:=FF_DONTCARE or DEFAULT_PITCH;
 for i := 0 to LF_FACESIZE-1 do
 begin
  logfont.lfFaceName[i]:=WideChar(0);
 end;
 StrPCopy(LogFont.lffACEnAME,Copy(pdffont.WFontName,1,LF_FACESIZE));

 Fonthandle:= CreateFontIndirect(LogFont);
  if (FontHandle=0) then
  begin
{$IFDEF FPC}
   lasterror:=Windows.GetLastError();
{$ELSE}
   lasterror:=System.GetLastError();
{$ENDIF}
   raise Exception.Create('Error calling CreateFontIndirect for font: ' + pdffont.WFontName +
    ' System Error Code: ' + IntToStr(lasterror));
  end;

 SelectObject(adc,fonthandle);
end;



function  TRpGDIInfoProvider.GetFullFontStream(data: TRpTTFontData): TMemoryStream;
begin
 Result:=data.FontData.Fontdata;
 Result.Position:=0;
end;


{$IFDEF WINDOWS_USEHARFBUZZ_SUBSETFONT}
function FontHasCFF2OrFVAR(face: THBFace): Boolean;
var
  count, i: Cardinal;
  tableCount: Cardinal;
  tableCountTotal: Cardinal;
  tags: array of Cardinal;

  function TAG(a, b, c, d: Char): Cardinal;
  begin
    Result := (Ord(a) shl 24) or (Ord(b) shl 16) or (Ord(c) shl 8) or Ord(d);
  end;
var
  cff2tag, fvartag: Cardinal;
begin
  Result := False;
  cff2tag := TAG('C','F','F','2');
  fvartag := TAG('f','v','a','r');
  setLength(tags,1000);
  tableCount:=1000;
  tableCountTotal:=hb_face_get_table_tags(face, 0, tableCount, @tags[0]);
  if tableCount = 0 then Exit(False);



  // Paso 4: buscar CFF2 o fvar
  for i := 0 to tableCount - 1 do
    if (tags[i] = cff2tag) or (tags[i] = fvartag) then
      Exit(True);
end;

function TRpGDIInfoProvider.GetFontStream(data: TRpTTFontData): TMemoryStream;
var
  face, newFace: THBFace;
  blob: Phb_blob_t;
  subsetInput: Phb_subset_input_t;
  glyphsSet: Phb_set_t;
  glyphInfo: TGlyphInfo;
  outData: PByte;
  outSize: Cardinal;
  isVariable: boolean;
  HasCCF2: boolean;
begin

  Result := nil;

  // --- Crear blob desde la fuente ---
  blob := hb_blob_create(@data.FontData.FontData.Memory^, data.FontData.FontData.Size,
                         hbmmReadonly, nil, nil);
  if blob = nil then
    raise Exception.Create('No se pudo crear el blob de la fuente');

  try
    // --- Crear face ---
    subsetInput := hb_subset_input_create_or_fail;
    if subsetInput = nil then
      raise Exception.Create('No se pudo crear el input de subsetting');
    face := hb_face_create(blob, data.FontIndex);
    // --- Crear input de subsetting ---
     try
     isVariable := FontHasCFF2OrFVAR(face);
     if  (isVariable or HasCCF2) then
     begin
      Result:=GetFontStreamNative(data);
     end
     else
     begin
       hb_subset_input_set_flags(subsetInput, HB_SUBSET_FLAGS_DEFAULT);

       // --- Obtener set de glifos y añadirlos ---
       glyphsSet := hb_subset_input_glyph_set(subsetInput);
       for glyphInfo in data.glyphsInfo.Values do
         hb_set_add(glyphsSet, glyphInfo.Glyph);

       // --- Crear fuente subset ---
       newFace := hb_subset_or_fail(face, subsetInput);
       try
         // --- Obtener puntero a los datos de la fuente subset ---
         outData := hb_face_reference_blob(newFace); // referencia interna a blob
         outSize := hb_blob_get_length(hb_face_reference_blob(newFace));

         // --- Copiar a MemoryStream ---
         Result := TMemoryStream.Create;
         Result.SetSize(outSize);
         Move(outData^, Result.Memory^, outSize);
         Result.Position := 0;
         data.FontProgramIsSubset:=true;

       finally
         hb_face_destroy(newFace);
       end;
      end;
    finally
      hb_subset_input_destroy(subsetInput);
      hb_face_destroy(face);
    end;

  finally
    hb_blob_destroy(blob);
  end;
end;
{$ENDIF}
{$IFNDEF WINDOWS_USEHARFBUZZ_SUBSETFONT}
function  TRpGDIInfoProvider.GetFontStream(data: TRpTTFontData): TMemoryStream;
begin
 Result:=GetFontStreamNative(data);
end;
{$ENDIF}

function  TRpGDIInfoProvider.GetFontStreamNative(data: TRpTTFontData): TMemoryStream;
var
 subset:TTrueTypeFontSubSet;
 bytes:TBytes;
 GlyphsUsed: TDictionary<Integer, TArray<Integer>>;
 ints: TArray<Integer>;
 intChar: Integer;
 glyph: Integer;
 glyphInfo: TGlyphInfo;
begin
     SetLength(bytes, data.FontData.FontData.Size);
     data.fontdata.FontData.ReadBuffer(bytes[0],data.fontdata.FontData.Size);
     // Neither of them was freed: the subset holds the whole font file, and it stayed in
     // memory for each font of each PDF (28-12-2026)
     subset:=nil;
     GlyphsUsed:=TDictionary<Integer, TArray<Integer>>.Create;
     try
      for glyphInfo in data.glyphsInfo.Values do
      begin
       intChar:=Integer(glyphInfo.Char);
       glyph:=glyphInfo.Glyph;
       if (not GlyphsUsed.ContainsKey(glyph)) then
       begin
        SetLength(ints, 3);
        ints[0]:=glyph;
        ints[1]:=Round(glyphInfo.Width);
        ints[2]:=intChar;
        GlyphsUsed.Add(glyph,ints)
       end;
      end;
      // Creamos el subset de la fuente
      subset := TTrueTypeFontSubSet.Create(data.PostcriptName, bytes,
                 GlyphsUsed, data.FontData.DirectoryOffset);
      bytes := subset.Execute();
      data.FontProgramIsSubset:=subset.Subsetted;
     finally
      subset.Free;
      GlyphsUsed.Free;
     end;
     Result:=TMemoryStream.Create;
     Result.SetSize(Length(bytes));
     Result.Seek(0,soFromBeginning);
     Result.WriteBuffer(bytes[0],Length(bytes));
     Result.Seek(0,soFromBeginning);
end;


{$IFNDEF DOTNETD}
procedure TRpGDIInfoProvider.FillFontData(pdffont:TRpPDFFont;data:TRpTTFontData;content:string);
var
{$IFDEF FPC}
 potm:POUTLINETEXTMETRICW;
{$ELSE}
 potm:POUTLINETEXTMETRIC;
{$ENDIF}
 asize:integer;
 embeddable:boolean;
 logx:integer;
 multipli:double;
 apchar:string;
 alog:LOGFONT;
 acomp:byte;
{$IFDEF USEKERNING}
 akernings:array [0..MAXKERNINGS] of KERNINGPAIR;
 numkernings:integer;
 langinfo:DWord;
 i:integer;
 index:integer;
 klist:TStringList;
{$ENDIF}
 fontCollectionBuffer: TBytes;
 newsize:integer;
 header:string;
 dwtable: Cardinal;
begin
   // See if data can be embedded
   embeddable:=false;
   SelectFont(pdffont);
   logx:=GetDeviceCaps(adc,LOGPIXELSX);
   data.postcriptname:=StringReplace(pdfFont.WFontName,' ','',[rfReplaceAll]);
   data.Encoding:='WinAnsiEncoding';
   asize:=GetOutlineTextMetricsW(adc,0,nil);
   if asize>0 then
   begin
    potm:=AllocMem(asize);
    try
     newsize:=GetOutlineTextMetricsW(adc,asize,potm);

     if (newsize<>0) then
     begin
      if (potm^.otmfsType AND $8000)=0 then
       embeddable:=true;
      multipli:=1/logx*72000/TTF_PRECISION;
      data.Ascent:=Round(potm^.otmTextMetrics.tmAscent*multipli);
      data.Descent:=-Round(potm^.otmTextMetrics.tmDescent*multipli);
      data.FontWeight:=potm^.otmTextMetrics.tmWeight;
      data.FontBBox:=potm^.otmrcFontBox;
      data.FontBBox.Left:=Round(data.FontBBox.Left*multipli);
      data.FontBBox.Right:=Round(data.FontBBox.Right*multipli);
      data.FontBBox.Bottom:=Round(data.FontBBox.Bottom*multipli);
      data.FontBBox.Top:=Round(data.FontBBox.Top*multipli);
      // CapHeight is not really correct, where to get?
      data.CapHeight:=Round(potm^.otmAscent*multipli);
      data.StemV:=0;
      data.MaxWidth:=Round(potm^.otmTextMetrics.tmMaxCharWidth*multipli);
      data.AvgWidth:=Round(potm^.otmTextMetrics.tmAveCharWidth*multipli);
      data.UnitsPerEM:=potm^.otmTextMetrics.tmHeight;

      //data.Leading:=Round((potm^.otmTextMetrics.tmExternalLeading+potm^.otmTextMetrics.tmInternalLeading)*multipli);
      data.Leading:=Round((potm^.otmTextMetrics.tmExternalLeading+potm^.otmTextMetrics.tmInternalLeading)*multipli);
      data.InternalLeading:=Round((potm^.otmTextMetrics.tmInternalLeading)*multipli);
      data.ExternalLeading:=Round((potm^.otmTextMetrics.tmExternalLeading)*multipli);
      data.Height:=data.Ascent-data.Descent+data.ExternalLeading;
      //data.Leading:=Round((potm^.otmTextMetrics.tmInternalLeading)*multipli);
      // Windows does not allow Type1 fonts
      data.Type1:=false;

     if (Is64BitPlatform) then
     begin
      apchar:=PWideChar(Long64(potm)+Long64(potm^.otmpFamilyName));
      UniqueString(apchar);
      data.FamilyName:=apchar;
      UniqueString(data.FamilyName);
      apchar:=PWideChar(Long64(potm)+Long64(potm^.otmpFullName));
      UniqueString(apchar);
      data.FullName:=apchar;
      apchar:=PWideChar(Long64(potm)+Long64(potm^.otmpStyleName));
      UniqueString(apchar);
      data.StyleName:=apchar;
      apchar:=PWideChar(Long64(potm)+Long64(potm^.otmpFaceName));
      uniqueString(apchar);
      data.FaceName:=apchar;
     end
     else
     begin
      apchar:=PWideChar(Integer(potm)+Integer(potm^.otmpFamilyName));
      // (its characters were read as wide ones, and a string of FPC has not them)
      data.FamilyName:=apchar;
      apchar:=PWideChar(Integer(potm)+Integer(potm^.otmpFullName));
      data.FullName:=apchar;
      apchar:=PWideChar(Integer(potm)+Integer(potm^.otmpStyleName));
      data.StyleName:=apchar;
      apchar:=PWideChar(Integer(potm)+Integer(potm^.otmpFaceName));
      data.FaceName:=apchar;
     end;


      data.ItalicAngle:=Round(potm^.otmItalicAngle/10);
      if ((potm^.otmTextMetrics.tmPitchAndFamily AND TMPF_TRUETYPE)=0) then
       data.truetype:=false
      else
       data.truetype:=true;
      data.postcriptname:=StringReplace(data.familyname,' ','',[rfReplaceAll]);
      // Italic emulation
      if pdffont.Bold then
        data.postcriptname:=data.postcriptname+',Bold';
      if pdffont.Italic then
//       if data.ItalicAngle=0 then
//       begin
      if pdffont.Bold then
        data.postcriptname:=data.postcriptname+'Italic'
      else
        data.postcriptname:=data.postcriptname+',Italic';
//       end;
      //
      data.Flags:=32;
      // Fixed pitch? Doc says inverse meaning
      if ((potm^.otmTextMetrics.tmPitchAndFamily AND TMPF_FIXED_PITCH)=0) then
       data.Flags:=data.Flags+1;
      if GetObject(FontHandle,sizeof(alog),@alog)>0 then
      begin
       acomp:=(alog.lfPitchAndFamily AND $C0);
       if ((acomp or FF_SCRIPT)=alog.lfPitchAndFamily) then
        data.Flags:=data.Flags+8;
       if ((acomp or FF_ROMAN)=alog.lfPitchAndFamily) then
        data.Flags:=data.Flags+2;
      end;
      if Round(potm^.otmItalicAngle/10)<>0 then
//      if potm^.otmTextMetrics.tmItalic<>0 then
       data.Flags:=data.Flags+64;
      data.FontStretch:='/Normal';
     end;
    finally
     FreeMem(potm);
    end;
{$IFNDEF USEKERNING}
    data.havekerning:=false;
{$ENDIF}
{$IFDEF USEKERNING}
    // Get kerning pairs feature
    langinfo:=GetFontLanguageInfo(adc);
    data.havekerning:=(langinfo AND GCP_USEKERNING)>0;
    numkernings:=0;
    if data.havekerning then
    begin
     numkernings:=GetKerningPairs(adc,MAXKERNINGS,akernings[0]);
     if numkernings<0 then
     begin
      numkernings:=0;
     end;
    end;
    if numkernings>0 then
    begin
     for i:=0 to numkernings-1 do
     begin
      data.loadedk[akernings[i].wFirst]:=true;
      index:=data.kerningsadded.IndexOf(FormatFloat('000000',akernings[i].wFirst));
      if index>=0 then
       klist:=data.loadedkernings[akernings[i].wFirst]
      else
      begin
       klist:=TStringList.Create;
       klist.sorted:=true;
       data.loadedkernings[akernings[i].wFirst]:=klist;
       data.kerningsadded.Add(FormatFloat('000000',akernings[i].wFirst));
      end;
      klist.AddObject(FormatFloat('000000',akernings[i].wSecond),
       TObject(Round(-akernings[i].iKernAmount/logx*72000/TTF_PRECISION)));
     end;
    end;
{$ENDIF}
   end;

   if embeddable then
   begin
    data.FontData.Fontdata.SetSize(4);
    dwtable:=$66637474;
    // Detect font collection
{$R-} // disable range checking
// do non-range-checked operations here
   SetLength(fontCollectionbuffer,4);
   GetFontData(adc,dwtable,0,fontcollectionbuffer,4);
   header := TEncoding.ASCII.GetString(fontCollectionBuffer);
   if (header <> 'ttcf') then
   begin
     dwTable := 0;
   end;
{$R+} // turn range checking back on
    asize:=GetFontData(adc,dwtable,0,nil,0);
    if asize>0 then
    begin
     // Gets the raw data of the font
     data.FontData.FontData.SetSize(asize);
     data.FontData.DirectoryOffset:=0;
     if GDI_ERROR=GetFontData(adc,dwtable,0,data.FontData.FontData.Memory,asize) then
      RaiseLastOSError;
     data.FontData.Fontdata.Seek(0,soFromBeginning);



    end;
   end;
end;
{$ENDIF}

function TRpGDIInfoProvider.GetGlyphWidth(pdffont:TRpPDFFont;data:TRpTTFontData;glyph:Integer;charC: widechar):double;
var
 ginfo: TGlyphInfo;
   gm: _GLYPHMETRICS;
     mat: MAT2;
       res: DWORD;
   width:integer;
begin
 if data.glyphsInfo.ContainsKey(glyph) then
 begin
  Result:=data.glyphsInfo[glyph].Width;
 end
 else
 begin
     // MAT2 identidad (no escalado): eM11 = 1, eM12 = 0, eM21 = 0, eM22 = 1
    // FIXED fields: .value = integer part, .fract = fractional; ponemos 1 y 0 para identidad
    mat.eM11.value := 1; mat.eM11.fract := 0;
    mat.eM12.value := 0; mat.eM12.fract := 0;
    mat.eM21.value := 0; mat.eM21.fract := 0;
    mat.eM22.value := 1; mat.eM22.fract := 0;
   // The font of the glyph, and its advance in thousandths of an em as GetCharWidth: GDI
   // gives it in pixels of the font selected at TTF_PRECISION points (12-10-2026). The pixels
   // went to the /W widths of the PDF, 4/3 too wide at 96 dpi: the boxes of the shaped glyphs
   // overlapped and a viewer copied their text with spaces in the middle of the words.
   SelectFont(pdffont);
   res:=GetGlyphOutlineW(adc,glyph,GGO_METRICS or GGO_GLYPH_INDEX,gm,0,nil,mat);
   if res = GDI_ERROR then
      width:=0
    else
      width := gm.gmCellIncX; // este es el advance horizontal
    // Get glyph index
    if (not data.glyphsInfo.ContainsKey(glyph)) then
    begin
     ginfo.Glyph := glyph;
     ginfo.Width := width/GetDeviceCaps(adc,LOGPIXELSX)*72000.0/TTF_PRECISION;
     ginfo.Char := charC;
     data.glyphsInfo.Add(glyph,ginfo);
    end;
    Result:=width/GetDeviceCaps(adc,LOGPIXELSX)*72000.0/TTF_PRECISION;
 end;
end;

(*
function TRpGDIInfoProvider.GetCharWidth(pdffont:TRpPDFFont;data:TRpTTFontData;charcode:widechar):double;
var
 logx:double;
 aabc:array [1..1] of ABC;
 aint:Word;
 glyphindexes:array[0..5] of UInt;
 glyphindexes2:array[0..1] of DWORD;
{$IFNDEF DELPHI2009UP}
{$IFDEF VER180}
// gcp:windows.tagGCP_RESULTSW;
{$ENDIF}
{$IFNDEF VER180}
// gcp:windows.tagGCP_RESULTSA;
{$ENDIF}
{$ENDIF}
{$IFDEF DELPHI2009UP}
 gcp:windows.tagGCP_RESULTSW;
{$ENDIF}
 astring:WideString;
  ginfo: TGlyphInfo;
 glyphIndex: UInt;
begin
 glyphindex:=0;
 aint:=Ord(charcode);
 if aint>255 then
   data.isunicode:=true;
 if data.loaded[aint] then
 begin
  Result:=data.loadedwidths[aint];
   exit;
 end;
 glyphindexes[0]:=0;
 glyphindexes[1]:=0;
 glyphindexes[2]:=0;
 glyphindexes[3]:=0;
 glyphindexes[4]:=0;
 glyphindexes[5]:=0;
 SelectFont(pdffont);
 logx:=GetDeviceCaps(adc,LOGPIXELSX);
 if not GetCharABCWidthsW(adc,aint,aint,aabc[1]) then
   RaiseLastOSError;
  gcp.lStructSize:=sizeof(gcp);
  gcp.lpOutString:=nil;
  gcp.lpOrder:=nil;
  gcp.lpDx:=nil;
  gcp.lpCaretPos:=nil;
  gcp.lpClass:=nil;
  gcp.lpGlyphs:=@glyphindexes;
  gcp.nGlyphs:=1;
  gcp.nMaxFit:=1;
  astring:='';
  astring:=astring+charcode+Widechar(0);
//  if GetCharPlac(adc,PWideChar(astring),1,0,gcp,GCP_DIACRITIC)=0 then
//   RaiseLastOSError;
  if GetCharacterPlacementW(adc,PWideChar(astring),1,0,gcp,GCP_DIACRITIC)=0 then
  begin
   glyphindexes2[0] := 0;
   glyphindexes2[1] := 0;
   if (GetGlyphIndicesW(adc,PWideChar(astring),Length(astring), @glyphindexes2, GGI_MARK_NONEXISTING_GLYPHS) = 0) then
   begin
    // ussupported glyph
    glyphindexes2[0]:=0;
   end
   else
   begin
     if (glyphindexes2[0] = $ffff) then
     begin
       RaiseLastOSError;
     end
     else
     begin
      glyphindexes[0] := glyphindexes2[0];
     end;
   end;
  end;
  glyphIndex:=glyphindexes[0];
  data.loadedglyphs[aint]:=WideChar(glyphIndex);
  data.glyphs.AddOrSetValue(charcode, glyphIndex);
  data.loadedg[aint]:=true;

//    if not GetCharABCWidthsI(adc,glyphindexes[0],1,nil,aabc[1]) then
//     RaiseLastOSError;

 Result:=
   (aabc[1].abcA+aabc[1].abcB+aabc[1].abcC)/logx*72000.0/TTF_PRECISION;
 data.loadedwidths[aint]:=Result;
 data.widths.AddOrSetValue(charcode, Result);

 data.loaded[aint]:=true;
 if data.firstloaded>aint then
  data.firstloaded:=aint;
 if data.lastloaded<aint then
  data.lastloaded:=aint;
 if (glyphIndex<>0) and  (not data.glyphsInfo.ContainsKey(glyphIndex)) then
 begin
  ginfo.Glyph := glyphIndex;
  ginfo.Width := Result;
  ginfo.Char := charcode;
  data.glyphsInfo.Add(glyphIndex,ginfo);
 end;
end;
*)

function TRpGDIInfoProvider.GetCharWidth(pdffont:TRpPDFFont;data:TRpTTFontData;charcode:widechar):double;
var
 logx:double;
 aabc:array [1..1] of ABC;
 aint:Word;
 glyphindexes:array[0..5] of UInt;
 glyphindexes2:array[0..1] of Word;
{$IFNDEF DELPHI2009UP}
{$IFDEF VER180}
// gcp:windows.tagGCP_RESULTSW;
{$ENDIF}
{$IFNDEF VER180}
// gcp:windows.tagGCP_RESULTSA;
{$ENDIF}
{$ENDIF}
{$IFDEF FPC}
{$IF defined(DELPHI2009UP) or defined(FPC)}
 gcp:windows.tagGCP_RESULTSW;
{$ENDIF}
{$ELSE}
{$IFDEF DELPHI2009UP}
 gcp:windows.tagGCP_RESULTSW;
{$ENDIF}
{$ENDIF}
 astring:WideString;
 ginfo: TGlyphInfo;
 glyphIndex: UInt;
begin
 // glyphindex:=0;
 aint:=Ord(charcode);
 if aint>255 then
   data.isunicode:=true;
 if data.loaded[aint] then
 begin
  Result:=data.loadedwidths[aint];
   exit;
 end;
 glyphindexes[0]:=0;
 glyphindexes[1]:=0;
 glyphindexes[2]:=0;
 glyphindexes[3]:=0;
 glyphindexes[4]:=0;
 glyphindexes[5]:=0;
 SelectFont(pdffont);
 logx:=GetDeviceCaps(adc,LOGPIXELSX);
 if not GetCharABCWidthsW(adc,aint,aint,aabc[1]) then
   RaiseLastOSError;
  gcp.lStructSize:=sizeof(gcp);
  gcp.lpOutString:=nil;
  gcp.lpOrder:=nil;
  gcp.lpDx:=nil;
  gcp.lpCaretPos:=nil;
  gcp.lpClass:=nil;
  gcp.lpGlyphs:=@glyphindexes;
  gcp.nGlyphs:=1;
  gcp.nMaxFit:=1;
  astring:='';
  astring:=astring+charcode+Widechar(0);
//  if GetCharPlac(adc,PWideChar(astring),1,0,gcp,GCP_DIACRITIC)=0 then
//   RaiseLastOSError;
{$IFDEF FPC}
  if GetCharacterPlacementW(adc,PWideChar(astring),1,0,@gcp,GCP_DIACRITIC or GCP_GLYPHSHAPE)=0 then
{$ELSE}
  if GetCharacterPlacementW(adc,PWideChar(astring),1,0,gcp,GCP_DIACRITIC or GCP_GLYPHSHAPE)=0 then
{$ENDIF}
  begin
   glyphindexes2[0] := 0;
   glyphindexes2[1] := 0;
   if (GetGlyphIndicesW(adc,PWideChar(astring),Length(astring), @glyphindexes2, GGI_MARK_NONEXISTING_GLYPHS) = 0) then
   begin
    // ussupported glyph
    glyphindexes2[0]:=0;
    Result:=0;
    exit;
   end
   else
   begin
     if ((glyphindexes2[0] and $8000)) = 0 then
     begin
      glyphIndex := glyphindexes2[0];
     end
     else
     begin
      // Unsupported char to glyph-use unscribe instead for complex text shaping
      glyphIndex:=0;
     end;
   end;
  end
  else
  begin
    glyphIndex:=glyphindexes[0];
  end;
  data.loadedglyphs[aint]:=WideChar(glyphIndex);
  data.loadedg[aint]:=true;
{$IFDEF FPC}
  data.glyphs.AddOrSetValue(charcode, glyphindexes[0]);
{$ELSE}
  data.glyphs.Add(charcode, glyphindexes[0]);
{$ENDIF}

  data.loaded[aint]:=true;

//    if not GetCharABCWidthsI(adc,glyphindexes[0],1,nil,aabc[1]) then
//     RaiseLastOSError;

 Result:=
   (aabc[1].abcA+Int64(aabc[1].abcB)+aabc[1].abcC)/logx*72000.0/TTF_PRECISION;
 data.loadedwidths[aint]:=Result;
{$IFDEF FPC}
 data.widths.AddOrSetValue(charcode, Result);
{$ELSE}
 data.widths.Add(charcode, Result);
{$ENDIF}

 data.loaded[aint]:=true;
 if data.firstloaded>aint then
  data.firstloaded:=aint;
 if data.lastloaded<aint then
  data.lastloaded:=aint;
 if (True) then

 if (glyphIndex<>0) and  (not data.glyphsInfo.ContainsKey(glyphIndex)) then
 begin
  ginfo.Glyph := glyphIndex;
  ginfo.Width := Result;
  ginfo.Char := charcode;
  data.glyphsInfo.Add(glyphIndex,ginfo);
 end;
end;


function TRpGDIInfoProvider.GetKerning(pdffont:TRpPDFFont;data:TRpTTFontData;leftchar,rightchar:widechar):integer;
{$IFDEF USEKERNING}
var
 index:integer;
 alist:TStringList;
 aint:Integer;
{$ENDIF}
begin
{$IFNDEF USEKERNING}
 Result:=0;
 exit;
{$ENDIF}
{$IFDEF USEKERNING}
 // Looks for the cached kerning
 Result:=0;
 aint:=Integer(leftchar);
 if data.loadedk[aint] then
 begin
  alist:=data.loadedkernings[aint];
  index:=alist.IndexOf(FormatFloat('000000',Integer(rightchar)));
  if index>=0 then
   Result:=Integer(alist.Objects[index])
 end;
{$ENDIF}
end;

initialization

finalization
  if HKernel32 <> 0 then
  begin
    FreeLibrary(HKernel32);
    HKernel32 := 0;
  end;
{$ELSE}
interface

implementation

{$ENDIF}
end.
