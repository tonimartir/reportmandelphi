{*******************************************************}
{                                                      }
{       Report Manager                                  }
{                                                       }
{       TRpInfoProvider  Base class                     }
{       Provides information about fonts and bitmaps    }
{                                                       }
{       Copyright (c) 1994-2019 Toni Martir             }
{       toni@reportman.es                                   }
{                                                       }
{                                                       }
{*******************************************************}

unit rpinfoprovid;


interface

{$I rpconf.inc}

uses Classes,SysUtils,
{$IFDEF USEVARIANTS}
 Types,
{$ENDIF}
{$IFNDEF USEVARIANTS}
 Windows,
{$ENDIF}
 rptypes,
{$IFDEF FPC}
 Generics.Collections;
{$ELSE}
 System.Generics.Collections;
{$ENDIF}

type
 TWinAnsiWidthsArray=array [32..255] of integer;
 PWinAnsiWidthsArray= ^TWinAnsiWidthsArray;

 TRpPDFFont=class(TObject)
  public
   Name:TRpType1Font;
   WFontName:WideString;
   LFontName:WideString;
   // In points, with its decimals
   Size:double;
   Color:integer;
   Italic:Boolean;
   Underline:boolean;
   Bold:boolean;
   StrikeOut:boolean;
   Transparent:boolean;
   BackColor:Integer;
   constructor Create;
   function GetFontFamilyKey: string;
   function GetPDFFontFamilyStyleKey: string;
   function GetFullStyleKey: integer;
   function GetPDFStyleKey: integer;
   function GetFontFamily:string;
  end;


 TAdvFontData=class(TObject)
  public Fontdata:TMemoryStream;
	public DirectoryOffset: integer;
  constructor Create;
  destructor Destroy;override;
 end;
  TGlyphInfo=record
   Glyph: Integer;
{$IFDEF FPC}
   Char:WideChar;
{$ELSE}
   Char:char;
{$ENDIF}
   Width: double;
 end;



 TRpTTFontData=class(TObject)
  embedded:Boolean;
  // Set by GetFontStream: the font program holds only the glyphs used. Its PDF
  // name then carries a subset tag (ISO 32000-1, 9.6.4), SubsetTag ('ABCDEF+'),
  // which the PDF writer fills
  FontProgramIsSubset:Boolean;
  SubsetTag:String;
  postcriptname:String;
  Encoding:String;
  Ascent,Descent,Leading,CapHeight,Flags,FontWeight, Height:integer;
  ExternalLeading,InternalLeading:integer;
  MaxWidth:integer;
  AvgWidth:integer;
  StemV:double;
  FontFamily:String;
  FontStretch:String;
  ItalicAngle:double;
  FontBBox:TRect;
  FamilyName:String;
  FullName:String;
  FaceName:String;
  StyleName:String;
  type1:boolean;
  CFF: boolean;
  truetype:boolean;
  havekerning:Boolean;
  ObjectName:String;
  ObjectIndex:integer;
  ObjectIndexParent:integer;
  DescriptorIndex:Integer;
  ToUnicodeIndex:Integer;
//CIDToGIDMapIndex: Integer;
  loadedkernings:array [0..65535] of TStringList;
  loadedglyphs:array [0..65535] of WideChar;
  loadedg:array [0..65535] of boolean;
  loadedk:array [0..65535] of boolean;
  loadedwidths:array [0..65535] of double;
  loaded:array [0..65535] of boolean;
{$IFDEF FPC}
  glyphs:TDictionary<WideChar, integer>;
  glyphsInfo:TDictionary<integer, TGlyphInfo>;
  widths:TDictionary<WideChar, double>;
{$ELSE}
  glyphs:TDictionary<char, integer>;
  glyphsInfo:TDictionary<integer, TGlyphInfo>;
  widths:TDictionary<char, double>;
{$ENDIF}
  // EL TEXTO DEL QUE SALE UN GLIFO, cuando vale por MAS DE UN caracter (30-09-2026): una ligadura
  // -«fi», «fl», «ti»- es UN glifo con dos o mas caracteres detras, y `glyphsInfo[glyph].Char` solo
  // puede guardar uno. Lo llena el emisor de glifos conformados a partir del cluster, y lo consume
  // el CMap de ToUnicode. Vacio para todo lo demas: con un solo caracter basta el de `glyphsInfo`.
  glyphText:TDictionary<integer, string>;
  // CODES OF THEIR OWN for a glyph drawn for different texts (12-10-2026). The content stream
  // writes each glyph by a code (CID) that is its glyph number, and the ToUnicode CMap gives one
  // text per code. A font that splits the dots of its letters into marks (Noto Sans Arabic,
  // Noto Naskh Arabic) draws the same skeleton for several letters, and the same dots for
  // several more: with one text per glyph, the text copied from the PDF had wrong letters. The
  // first text of a glyph keeps its glyph number as its code (CIDClaim); another text gets a
  // code of its own from GlyphCount up (CIDExtra), drawn through a CIDToGIDMap.
  GlyphCount:integer;                       // glyphs of the font (maxp); -1 not read, 0 unknown
  CIDClaim:TDictionary<integer, string>;    // glyph -> the text of its own number
  CIDExtra:TDictionary<string, integer>;    // glyph + text -> its code
  CIDExtraGlyph:TList<integer>;             // code - GlyphCount -> glyph
  CIDExtraText:TList<string>;               // code - GlyphCount -> text
  // Embedded as an OpenType font with CFF outlines (12-10-2026): /FontFile3 /OpenType and a
  // CIDFontType0, not /FontFile2 and a CIDFontType2, which only holds TrueType outlines.
  // A subset with renumbered glyphs (CFFKeepsCIDs) goes as its CFF alone, /CIDFontType0C
  CFFOpenType:boolean;
  // Set by the PDF writer before GetFontStream (18-11-2026): the font has CFF outlines,
  // CID-keyed, whose charset gives every glyph its own number as CID (Noto Sans CJK, Source
  // Han). Its subset may then renumber the glyphs: the subset keeps each glyph's CID in its
  // charset, and a CIDFontType0 selects glyphs by CID, so the content stream still draws
  // the right ones without the full-size glyph tables
  CFFKeepsCIDs:boolean;
  fdata:TObject;
  firstloaded,lastloaded:integer;
  kerningsadded:TStringList;
  IsUnicode:boolean;
  FontData: TAdvFontData;
  filename: string;
  UnitsPerEM: double;
  FontIndex: Integer;
  LoadedFace:boolean;
  CustomImplementation:TObject;
  constructor Create;
  destructor Destroy;override;
 end;

 TRpBiDiDirection = (
    RP_BIDI_LTR = 0,
    RP_UBIDI_RTL = 1,
    RP_UBIDI_MIXED = 2
  );
  TRpTextMeasurement=record
    public LineInfo:array of TRpLineInfo;
    public TotalHeight: double;
    public TotalWidth: double;
  end;

 TRpInfoProvider=class(TObject)
  procedure FillFontData(pdffont:TRpPDFFont;data:TRpTTFontData;conent:string);virtual;abstract;
  // RightToLeft: the object is right to left (its BidiMode is on). It only matters for a text
  // with no letter of its own direction (digits, symbols, emoji alone): it reads right to left
  // in a right-to-left object and left to right in any other.
  function TextExtent(const Text:WideString;
     var Rect:TRect;adata: TRpTTFontData;pdfFOnt:TRpPDFFont;
     wordwrap:boolean;singleline:boolean;FontSize:double;IsHtml:boolean;
     RightToLeft:boolean): TRpLineInfoArray;virtual;abstract;
  function NFCNormalize(astring:WideString):WideString;virtual;abstract;
  function GetCharWidth(pdffont:TRpPDFFont;data:TRpTTFontData;charcode:widechar):double;virtual;abstract;
  function GetGlyphWidth(pdffont:TRpPDFFont;data:TRpTTFontData;glyph:Integer;charC: widechar):double;virtual;abstract;
  function GetKerning(pdffont:TRpPDFFont;data:TRpTTFontData;leftchar,rightchar:widechar):integer;virtual;abstract;
  function GetFontStream(data: TRpTTFontData): TMemoryStream;virtual;abstract;
  function GetFullFontStream(data: TRpTTFontData): TMemoryStream;virtual;abstract;
 end;

  TLineGlyphs=class
  public
   Glyphs:TList<TGlyphPos>;
   MinClusterText: integer;
   MaxClusterText: integer;
   MinClusterLine: integer;
   MaxClusterLine: integer;
   Offset:integer;
   ClusterMap: TDictionary<Integer, TList<Integer>>;
   constructor Create(TextOffset: integer);
   destructor Destroy;override;
   procedure AddGlyph(g: TGlyphPos;rOffset: integer);
 end;

type
 TLineSubText=record
  public
   Position:integer;
   Length: integer;
 end;


function BreakChunksRTL(
  const positions: TGlyphPosArray;
  lineWidthLimit: Double;
  lineMaxLimit:Double;
  const possibleBreaksCharIdx: TDictionary<Integer,Integer>;Text: UnicodeString
): TList<TGlyphPosArray>;

function BreakChunksLTR(
  const positions: TGlyphPosArray;
  lineWidthLimit: Double;
  lineMaxLimit:Double;
  const possibleBreaksCharIdx: TDictionary<Integer,Integer>;Text:UnicodeString
): TList<TGlyphPosArray>;

function DividesIntoLines(const text: UnicodeString): TList<TLineSubText>;

// The ICU paragraph level for ubidi_setPara of an object's line (see TRpInfoProvider.TextExtent).
function BidiParagraphLevel(RightToLeft: Boolean): Byte;

implementation

// THE PARAGRAPH LEVEL OF A LINE WITH NO LETTER OF ITS OWN DIRECTION (04-10-2026). $FF is
// UBIDI_DEFAULT_RTL: digits, symbols or emoji alone read right to left. That is right in an
// Arabic object ("100 200" as an Arabic reader expects) and wrong in any other: an HTML label
// or a forced-shaping one with a row of emoji came out backwards. $FE, UBIDI_DEFAULT_LTR, is the
// Unicode default. A line with a strong letter decides by itself either way.
function BidiParagraphLevel(RightToLeft: Boolean): Byte;
begin
  if RightToLeft then
    Result := $FF
  else
    Result := $FE;
end;


function DividesIntoLines(const text: UnicodeString): TList<TLineSubText>;
var
  i, lineStart, lineEnd: Integer;
  // UTF-16, as the positions it gives: the text it is given (a WideString) went to a string,
  // UTF-8 in FPC, and the positions came out in bytes (12-10-2026)
  c: WideChar;
  lb: TLineSubText;
begin
  Result := TList<TLineSubText>.Create;
  if text = '' then
    Exit;

  lineStart := 1;
  i := 1;
  while i <= Length(text) do
  begin
    c := text[i];
    if CharInSet(c, [#10, #13]) then
    begin
      // l�nea encontrada
      lineEnd := i - 1;
      lb.Position := lineStart;
      lb.Length := lineEnd - lineStart + 1;
      Result.Add(lb);

      // saltos de l�nea: manejar CR+LF como uno solo
      if (c = #13) and (i < Length(text)) and (text[i + 1] = #10) then
        Inc(i);

      lineStart := i + 1;
    end;
    Inc(i);
  end;
  // agregar �ltima l�nea si no termina en salto
  if lineStart <= Length(text) then
  begin
    lb.Position := lineStart;
    lb.Length := Length(text) - lineStart + 1;
    Result.Add(lb);
  end;
end;




constructor TLineGlyphs.Create(TextOffset:integer);
begin
  Offset:=TextOffset;
  Glyphs:=TList<TGlyphPos>.Create;
  MinClusterText:=MaxInt;
  MaxClusterText:=-1;
  MinClusterLine:=MaxInt;
  MaxClusterLine:=-1;
  ClusterMap:=TDictionary<Integer, TList<Integer>>.Create;
end;

destructor TLineGlyphs.Destroy;
var
  lst: TList<Integer>;
begin
  Glyphs.free;
  // The lists of the map are its own (AddGlyph creates them)
  for lst in ClusterMap.Values do
    lst.Free;
  ClusterMap.Free;
  inherited;
end;

procedure TLineGlyphs.AddGlyph(g: TGlyphPos;rOffset: integer);
var
  lst: TList<Integer>;
begin
 Glyphs.Add(g);
 if (Integer(g.Cluster)+Offset+rOffset<MinClusterText) then
  MinClusterText:=Integer(g.Cluster)+Offset+rOffset;
 if (Integer(g.Cluster)+Offset+rOffset>MaxClusterText) then
  MaxClusterText:=Integer(g.Cluster)+Offset+rOffset;
 if (Integer(g.Cluster)+rOffset<MinClusterLine) then
  MinClusterLine:=Integer(g.Cluster)+rOffset;
 if (Integer(g.Cluster)+rOffset>MaxClusterLine) then
  MaxClusterLine:=Integer(g.Cluster)+rOffset;

 // Asignar ChunkCluster usando el diccionario
 if not ClusterMap.TryGetValue(g.LineCluster, lst) then
 begin
  lst := TList<Integer>.Create;
  ClusterMap.Add(g.LineCluster, lst);
 end;
 lst.Add(Glyphs.Count-1);
end;


constructor TRpTTFontData.Create;
begin
 inherited Create;

 kerningsadded:=TStringList.Create;
 kerningsadded.sorted:=true;
 firstloaded:=65536;
 lastloaded:=-1;
{$IFDEF FPC}
 glyphs:=TDictionary<WideChar, integer>.Create;
 widths:=TDictionary<WideChar, double>.Create;
{$ELSE}
 glyphs:=TDictionary<char, integer>.Create;
 widths:=TDictionary<char, double>.Create;
{$ENDIF}
 glyphsInfo:=TDictionary<integer, TGlyphInfo>.Create;
 glyphText:=TDictionary<integer, string>.Create;
 GlyphCount:=-1;
 CIDClaim:=TDictionary<integer, string>.Create;
 CIDExtra:=TDictionary<string, integer>.Create;
 CIDExtraGlyph:=TList<integer>.Create;
 CIDExtraText:=TList<string>.Create;
end;

destructor TRpTTFontData.Destroy;
var
 i:integer;
begin
 // Created by the constructor and never freed: the HTML layout of the FreeType
 // provider creates a font data per family on every measure (18-10-2026)
 glyphs.Free;
 widths.Free;
 glyphsInfo.Free;
 glyphText.Free;
 CIDClaim.Free;
 CIDExtra.Free;
 CIDExtraGlyph.Free;
 CIDExtraText.Free;
 for i:=0 to kerningsadded.count-1 do
 begin
  loadedkernings[StrToInt(kerningsadded.Strings[i])].Free;
 end;
 kerningsadded.free;

 if Assigned(fontData) then
 begin
  // fontData.Free;
 end;
 
 inherited;
end;

constructor TrpPdfFont.Create;
begin
 inherited Create;

 Name:=poCourier;
 Size:=10;
end;

function TrpPDFFont.GetFontFamily: string;
begin
{$IFDEF LINUX}
 REsult:=LFontName;
{$ELSE}
 REsult:=WFontName;
{$ENDIF}
end;

function TrpPDFFont.GetFontFamilyKey: string;
begin
{$IFDEF LINUX}
 REsult:=StringReplace(LFontName,' ','',[rfReplaceAll]);;
{$ELSE}
 REsult:=StringReplace(WFontName,' ','',[rfReplaceAll]);;
{$ENDIF}
end;

function TrpPDFFont.GetPDFFontFamilyStyleKey: string;
begin
 Result:=GetFontFamilyKey+IntToStr(GetPDFStyleKey);
end;

function TrpPDFFont.GetFullStyleKey: integer;
var acum:integer;
begin
 acum:=0;
 if (Bold) then
 begin
  acum:=acum+1;;
 end;
 if (Italic) then
 begin
  acum:=acum+2;
 end;
 if (Underline) then
 begin
  acum:=acum+4;
 end;
 if (StrikeOut) then
 begin
  acum:=acum+8;
 end;
 Result:=acum;
end;

function TrpPDFFont.GetPDFStyleKey: integer;
var acum:integer;
begin
 acum:=0;
 if (Bold) then
 begin
  acum:=acum+1;
 end;
 if (Italic) then
 begin
  acum:=acum+2;
 end;
 Result:=acum;
end;



constructor TAdvFontData.Create;
begin
 Fontdata:=TMemoryStream.Create;
end;

destructor TAdvFontData.Destroy;
begin
{$IFDEF FPC}
 if Fontdata <> nil then
 begin
   try
     Fontdata.Free;
   except
   end;
   Fontdata := nil;
 end;
 inherited Destroy;
{$ELSE}
 Fontdata.free;
{$ENDIF}
end;


// ---------------------------
// BreakChunksLTR
//  - positions: glyphs in visual order (L->R for this run)
//  - lineWidthLimit: max width per line
//  - possibleBreaksCharIdx: keys = character indices in the subText (0-based)
// Returns array of chunks in left->right order (first chunk is leftmost).
// ---------------------------
function BreakChunksLTR(
  const positions: TGlyphPosArray;
  lineWidthLimit: Double;
  lineMaxLimit:Double;
  const possibleBreaksCharIdx: TDictionary<Integer,Integer>;Text:UnicodeString
): TList<TGlyphPosArray>;
var
  chunks: TList<TGlyphPosArray>;
  startIdx, j, chunkEnd, k: Integer;
  acc: Double;
  lastBreakGlyphIdx: Integer;
  chunk: TGlyphPosArray;
  // helper: check if glyph j matches any char-index break
  function GlyphHasBreak(j: Integer): Boolean;
  var
    charIdx: Integer;
  begin
    Result := False;
    if possibleBreaksCharIdx = nil then Exit;
    // positions[j].Cluster assumed 0-based char index in subText
    charIdx := positions[j].LineCluster;
    // if your Cluster is 1-based uncomment: // charIdx := positions[j].Cluster - 1;
    Result := possibleBreaksCharIdx.ContainsKey(charIdx);
    if (not Result AND (Length(Text)>charIdx)) then
    begin
     Result:=(Text[charIdx+1]=' ') or (Text[charIdx+1]=chr(10));
    end;
  end;
begin
  chunks := TList<TGlyphPosArray>.Create;

    if Length(positions) = 0 then
    begin
      Result := chunks;
      Exit;
    end;

    startIdx := 0;
    while startIdx <= High(positions) do
    begin
      acc := 0.0;
      lastBreakGlyphIdx := -1;
      j := startIdx;
      while j <= High(positions) do
      begin
        acc := acc + positions[j].XAdvance;
        // A break after glyph j only when it fits, or is a blank (trimmed at the end of the
        // line). The FreeType provider numbers its clusters from 1, so GlyphHasBreak is true
        // for the last letter before a space: registered before the overflow test, a word
        // whose last letter did not fit stayed on the line and went past its edge (12-10-2026)
        if GlyphHasBreak(j) and ((acc <= lineWidthLimit) or (positions[j].CharCode = ' ')) then
          lastBreakGlyphIdx := j;
        if acc > lineWidthLimit then
          Break;
        Inc(j);
      end;

      if j > High(positions) then
        // everything from startIdx..High fits
        chunkEnd := High(positions)
      else
      begin
        if lastBreakGlyphIdx <> -1 then
          chunkEnd := lastBreakGlyphIdx
        else
        begin
          if j = startIdx then
            chunkEnd := j // single glyph too big -> take it
          else
            chunkEnd := j - 1;
        end;
      end;

      SetLength(chunk, chunkEnd - startIdx + 1);
      k := 0;
      for j := startIdx to chunkEnd do
      begin
        chunk[k] := positions[j];
        Inc(k);
      end;
      chunks.Add(chunk);
      lineWidthLimit:=lineMaxLimit;

      startIdx := chunkEnd + 1;
    end;

    Result := chunks;

end;

// ---------------------------
// BreakChunksRTL
//  - positions: glyphs in visual order (L->R for this run) BUT we split from the right
//  - lineWidthLimit: max width per line
//  - possibleBreaksCharIdx: keys = character indices in the subText (0-based)
// Returns array of chunks in right->left order: chunks[0] is the rightmost chunk (fits current line).
// ---------------------------
function BreakChunksRTL(
  const positions: TGlyphPosArray;
  lineWidthLimit: Double;
  lineMaxLimit:Double;
  const possibleBreaksCharIdx: TDictionary<Integer,Integer>;Text:UnicodeString
): TList<TGlyphPosArray>;
var
  chunks: TList<TGlyphPosArray>;
  endIdx, j, chunkStart, k: Integer;
  acc: Double;
  lastBreakGlyphIdx: Integer;
  chunk: TGlyphPosArray;
  // helper: check if glyph j matches any char-index break
  function GlyphHasBreak(j: Integer): Boolean;
  var
    charIdx: Integer;
  begin
    Result := False;
    if possibleBreaksCharIdx = nil then Exit;
    charIdx := positions[j].LineCluster;
    // if your Cluster is 1-based uncomment: // charIdx := positions[j].Cluster - 1;
    Result := possibleBreaksCharIdx.ContainsKey(charIdx);
    if (not Result) then
    begin
     Result:=(Text[charIdx+1]=' ') or (Text[charIdx+1]=chr(10));
    end;
  end;
begin
  chunks := TList<TGlyphPosArray>.Create;
    if Length(positions) = 0 then
    begin
      Result := chunks;
      Exit;
    end;

    endIdx := High(positions);
    while endIdx >= 0 do
    begin
      acc := 0.0;
      lastBreakGlyphIdx := -1;
      j := endIdx;
      while j >= 0 do
      begin
        acc := acc + positions[j].XAdvance;
        // A break after glyph j only when it fits, or is a blank (trimmed at the end of the
        // line). The FreeType provider numbers its clusters from 1, so GlyphHasBreak is true
        // for the last letter before a space: registered before the overflow test, a word
        // whose last letter did not fit stayed on the line and went past its edge (12-10-2026)
        if GlyphHasBreak(j) and ((acc <= lineWidthLimit) or (positions[j].CharCode = ' ')) then
          lastBreakGlyphIdx := j;
        if acc > lineWidthLimit then
          Break;
        Dec(j);
      end;

      if j < 0 then
        chunkStart := 0
      else
      begin
        if lastBreakGlyphIdx <> -1 then
          chunkStart := lastBreakGlyphIdx
        else
        begin
          if j = endIdx then
            chunkStart := j
          else
            chunkStart := j + 1;
        end;
      end;

      SetLength(chunk, endIdx - chunkStart + 1);
      k := 0;
      for j := chunkStart to endIdx do
      begin
        chunk[k] := positions[j];
        Inc(k);
      end;
      chunks.Add(chunk);
      lineWidthLimit:=lineMaxLimit;

      endIdx := chunkStart - 1;
    end;

    Result := chunks;

end;




end.
