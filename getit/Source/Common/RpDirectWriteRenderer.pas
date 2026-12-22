unit RpDirectWriteRenderer;

interface


{$I rpconf.inc}

{$IFDEF FPC}
{$PACKRECORDS C}
{$ENDIF}

{$IFDEF MSWINDOWS}

uses
{$IFDEF FPC}
  Classes, SysUtils, Types, Generics.Collections,
  Windows, rpdirectwrite,
{$ELSE}
  System.Classes, System.SysUtils, System.Types, System.Generics.Collections,
  Winapi.D2D1,
  Winapi.Windows,
{$ENDIF}
  rptypes;

// --- Tipos de Puntero ---
type
  TDwriteGlyphRun = DWRITE_GLYPH_RUN;
  TDwriteGlyphRunDescription = DWRITE_GLYPH_RUN_DESCRIPTION;
  TDwriteUnderline = DWRITE_UNDERLINE;
  TDwriteStrikethrough = DWRITE_STRIKETHROUGH;
  TDwriteMatrix = DWRITE_MATRIX;
  PDWRITE_GLYPH_OFFSET = ^DWRITE_GLYPH_OFFSET;

  TGlyphIndexArray = array[0..9999999] of Word;
  TSingleAdvanceArray = array[0..999999] of Single;
  TClusterMapArray = array[0..999999] of Word;
  TGlyphOffsetArray = array[0..999999] of DWRITE_GLYPH_OFFSET;

  PGlyphIndexArray = ^TGlyphIndexArray;
  PSingleAdvanceArray = ^TSingleAdvanceArray;
  PGlyphOffsetArray = ^TGlyphOffsetArray;
  PClusterMapArray = ^TClusterMapArray;

  ISimpleStyleEffect = interface
    ['{6E616D65-0000-0000-0000-000000000001}']
    function GetStyle: Integer;
    function GetColor: Integer;
    function GetHasColor: Boolean;
  end;

  TStyleEffect = class(TInterfacedObject, ISimpleStyleEffect)
  private
    FStyle: Integer;
    FColor: Integer;
    FHasColor: Boolean;
  public
    constructor Create(AStyle: Integer; AColor: Integer = 0; AHasColor: Boolean = False);
    function GetStyle: Integer;
    function GetColor: Integer;
    function GetHasColor: Boolean;
  end;

  // The left edge of a run of glyphs in its line and how many it has
  TGlyphRunPos = record
    Left: Single;
    Count: Integer;
  end;

  // --- Estructura para línea de glifos ---
  TGlyphLine = class
  public
    BaselineY: Single;
    // From left to right
    Glyphs: TList<TGlyphPos>;
    Runs: TList<TGlyphRunPos>;
    IsRTL: Boolean;
    constructor Create(aBaselineY: Single; aIsRTL: Boolean);
    destructor Destroy; override;
    procedure AddRun(ALeft: Single; ARun: TList<TGlyphPos>);
  end;

  TFontFaceCache = class(TDictionary<Pointer, WideString>);
  TFontFaceKeys = class(TDictionary<Pointer, Cardinal>);

  // --- TTextExtentRenderer ---
  TTextExtentRenderer = class(TInterfacedObject, IDWriteTextRenderer)
  private
    FGlyphPositions: TList<TGlyphPos>;
    FTextLayout: IDWriteTextLayout;
    FOriginalText:PWideChar;
    FLines: TList<TGlyphLine>;
    FFontFamilyCache: TFontFaceCache;
    FFaceKeys: TFontFaceKeys;
    FParagraphIsRTL: Boolean;
    FParagraphDirectionDetected: Boolean;
    function GetLineByBaseline(baselineY: Single): TGlyphLine;
  public
    FontFace: IDWriteFontFace;
    constructor Create(const TextLayout: IDWriteTextLayout;OriginalText:PWideChar);
    destructor Destroy; override;

    property GlyphPositions: TList<TGlyphPos> read FGlyphPositions;
    property Lines: TList<TGlyphLine> read FLines;

    // IDWritePixelSnapping
    function IsPixelSnappingDisabled(clientDrawingContext: Pointer; var isDisabled: BOOL): HResult; stdcall;
    function GetCurrentTransform(clientDrawingContext: Pointer; var transform: TDwriteMatrix): HResult; stdcall;
    function GetPixelsPerDip(clientDrawingContext: Pointer; var pixelsPerDip: Single): HResult; stdcall;
    function GetFontFamily(FontFace: IDWriteFontFace): WideString;


    // IDWriteTextRenderer
    function DrawGlyphRun(
      clientDrawingContext: Pointer;
      baselineOriginX: Single;
      baselineOriginY: Single;
      measuringMode: TDWriteMeasuringMode;
      var glyphRun: TDwriteGlyphRun;
      var glyphRunDescription: TDwriteGlyphRunDescription;
      const clientDrawingEffect: IUnknown): HResult; stdcall;

    function DrawUnderline(clientDrawingContext: Pointer; baselineOriginX: Single;
      baselineOriginY: Single; var underline: TDwriteUnderline;
      const clientDrawingEffect: IUnknown): HResult; stdcall;

    function DrawStrikethrough(clientDrawingContext: Pointer;
      baselineOriginX: Single; baselineOriginY: Single;
      var strikethrough: TDwriteStrikethrough;
      const clientDrawingEffect: IUnknown): HResult; stdcall;
{$IFDEF FPC}
{$IF defined(DELPHI12UP) or defined(FPC)}
        function DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
      originY: Single; const inlineObject: IDWriteInlineObject; isSideways: BOOL;
      isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult; stdcall;
{$ELSE}
     function DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
        originY: Single; var inlineObject: IDWriteInlineObject; isSideways: BOOL;
        isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult;stdcall;
{$ENDIF}
{$ELSE}
{$IFDEF DELPHI12UP}
        function DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
      originY: Single; const inlineObject: IDWriteInlineObject; isSideways: BOOL;
      isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult; stdcall;
{$ELSE}
     function DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
       originY: Single; var inlineObject: IDWriteInlineObject; isSideways: BOOL;
       isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult;stdcall;
{$ENDIF}
{$ENDIF}

  end;

// Identifies the font file of a face: two faces of a family (Arial and Arial Italic)
// have different keys, and the instances of a variable font the same one, whose
// glyphs are the same. 0 when the font has no head table
function FontFaceKey(const AFace: IDWriteFontFace): Cardinal;

implementation

const
  DIP_TO_TWIPS_FACTOR = 15.0;

function FontFaceKey(const AFace: IDWriteFontFace): Cardinal;
const
  HEAD_TABLE_TAG = Cardinal($64616568); // 'head'
var
  tableData, tableContext: Pointer;
  tableSize: Cardinal;
  exists: BOOL;
  p: PByte;
  i: Integer;
  hash: UInt64;
begin
  Result := 0;
  if AFace = nil then
    Exit;
  tableData := nil;
  tableContext := nil;
  tableSize := 0;
  exists := False;
  if not Succeeded(AFace.TryGetFontTable(HEAD_TABLE_TAG, tableData, tableSize, tableContext, exists)) or
    (not exists) then
    Exit;
  try
    // FNV-1a of the table, which has the checksum of the whole font
    hash := 2166136261;
    p := PByte(tableData);
    for i := 1 to Integer(tableSize) do
    begin
      hash := ((hash xor p^) * 16777619) and $FFFFFFFF;
      Inc(p);
    end;
    hash := ((hash xor (AFace.GetIndex and $FF)) * 16777619) and $FFFFFFFF;
    Result := Cardinal(hash);
  finally
    AFace.ReleaseFontTable(tableContext);
  end;
end;

{ TGlyphLine }

constructor TGlyphLine.Create(aBaselineY: Single; aIsRTL: Boolean);
begin
  inherited Create;
  BaselineY := aBaselineY;
  IsRTL := aIsRTL;
  Glyphs := TList<TGlyphPos>.Create;
  Runs := TList<TGlyphRunPos>.Create;
end;

destructor TGlyphLine.Destroy;
begin
  Glyphs.Free;
  Runs.Free;
  inherited;
end;

// BY THEIR POSITION, NOT IN THE ORDER THEY COME. DirectWrite gives the runs of a line in
// reading order: of an Arabic phrase inside an English text split in several runs (some
// words in bold, or in a fallback font), the first word is the one on the right. Added one
// after another, the words of the phrase came out in the opposite order
procedure TGlyphLine.AddRun(ALeft: Single; ARun: TList<TGlyphPos>);
const
  // Of the sum of the widths of the glyphs of a run, in DIPs
  TOLERANCE = 0.05;
var
  i, index: Integer;
  run: TGlyphRunPos;
begin
  index := 0;
  i := 0;
  // A run without width goes after the one in its place in a left to right line
  while (i < Runs.Count) and ((Runs[i].Left < ALeft - TOLERANCE) or
    ((not IsRTL) and (Runs[i].Left <= ALeft + TOLERANCE))) do
  begin
    index := index + Runs[i].Count;
    Inc(i);
  end;
  run.Left := ALeft;
  run.Count := ARun.Count;
  Runs.Insert(i, run);
  Glyphs.InsertRange(index, ARun.ToArray);
end;

{ TTextExtentRenderer }

constructor TTextExtentRenderer.Create(const TextLayout: IDWriteTextLayout;OriginalText:PWideChar);
begin
  inherited Create;
  FTextLayout := TextLayout;
  FOriginalText:=OriginalText;
  FGlyphPositions := TList<TGlyphPos>.Create;
  FLines := TList<TGlyphLine>.Create;
  FFontFamilyCache:=TFontFaceCache.Create;
  FFaceKeys:=TFontFaceKeys.Create;
end;

destructor TTextExtentRenderer.Destroy;
var
  L: TGlyphLine;
begin
  FGlyphPositions.Free;
  for L in FLines do
    L.Free;
  FLines.Free;
  FFontFamilyCache.Free;
  FFaceKeys.Free;
  inherited;
end;

function TTextExtentRenderer.GetLineByBaseline(baselineY: Single): TGlyphLine;
var
  L: TGlyphLine;
begin
  for L in FLines do
    if Abs(L.BaselineY - baselineY) < 0.01 then
      Exit(L);
  Result := TGlyphLine.Create(baselineY, FParagraphIsRTL);
  FLines.Add(Result);
end;



function MakeOpenTypeTag(a, b, c, d: AnsiChar): Cardinal;
begin
  Result := (Cardinal(Byte(a)) shl 24) or
            (Cardinal(Byte(b)) shl 16) or
            (Cardinal(Byte(c)) shl 8)  or
            Cardinal(Byte(d));
end;

function GetFontFamilyFromFontFace(FontFace: IDWriteFontFace): WideString;
type
  // Definiciones de tipos para punteros (si no est�n globales)
  PTNameTableHeader = ^TNameTableHeader;
  PTNameRecord = ^TNameRecord;

  TNameTableHeader = packed record
    formatSelector: Word;
    count: Word;
    stringOffset: Word;
  end;

  TNameRecord = packed record
    platformID: Word;
    encodingID: Word;
    languageID: Word;
    nameID: Word;
    length: Word;
    offset: Word;
  end;
const
  // Usamos el tag invertido que ha funcionado en la prueba (el valor decimal es 1699901549)
  NAME_TABLE_TAG = Cardinal($656D616E); // 'eman' (tag invertido para TryGetFontTable)

  // Tag correcto (6E616D65) si el binding lo pidiera en orden nativo
  // NAME_TABLE_TAG_BIG_ENDIAN = Cardinal($6E616D65); // 'name'

  // --- Funciones Auxiliares ---

  function SwapWord(Value: Word): Word;
  begin
    Result := ((Value and $FF) shl 8) or (Value shr 8);
  end;

  // NECESARIA: Funci�n para invertir los bytes de la cadena UTF-16
  procedure SwapUTF16Bytes(P: Pointer; LengthInBytes: Integer);
  var
    WPtr: PWord;
    i: Integer;
  begin
    WPtr := PWord(P);
    for i := 0 to (LengthInBytes div 2) - 1 do
    begin
      WPtr^ := SwapWord(WPtr^);
      Inc(WPtr);
    end;
  end;

var
  tableData: Pointer;
  tableSize: Cardinal;
  tableContext: Pointer;
  exists: BOOL;
  header: PTNameTableHeader;
  recordsBasePtr: PByte;
  currentRecordPtr: PTNameRecord;
  i: Integer;
  strPtr: PByte;
  candidate: WideString;
  recordCount: Word;
  stringOffset: Word;
  lengthInBytes: Integer;
  lengthInChars: Integer;
  tempPtr: PByte; // Para la copia temporal y la inversi�n de endianness
begin
  Result := '';
  if FontFace = nil then Exit;

  // Utilizamos el tag invertido que has confirmado que funciona
  if Succeeded(FontFace.TryGetFontTable(NAME_TABLE_TAG, tableData, tableSize, tableContext, exists)) and exists then
  begin
    try
      if tableSize < SizeOf(TNameTableHeader) then Exit;

      // 1. Asignar encabezado y corregir el orden de bytes (Big Endian)
      header := PTNameTableHeader(tableData);
      recordCount := SwapWord(header.count);
      stringOffset := SwapWord(header.stringOffset);

      // 2. Calcular la posici�n inicial de los registros
      recordsBasePtr := PByte(NativeUInt(tableData) + SizeOf(TNameTableHeader));

      // 3. Iterar sobre los registros
      for i := 0 to recordCount - 1 do
      begin
        // a. Calcular el puntero del registro actual
        currentRecordPtr := PTNameRecord(NativeUInt(recordsBasePtr) + Uint(i) * SizeOf(TNameRecord));

        // b. Validaci�n de l�mites (simplificada)
        if NativeUInt(currentRecordPtr) + SizeOf(TNameRecord) > NativeUInt(tableData) + tableSize then
          Break;

        // c. Comprobar NameID = 1 (Familia) y los IDs de Plataforma/Codificaci�n
        if SwapWord(currentRecordPtr.nameID) = 1 then // NameID=1 -> Font Family
        begin
          // Preferir Unicode (Platform 0) o Windows Unicode (Platform 3, Encoding 1 o 10)
          if not ((SwapWord(currentRecordPtr.platformID) = 0) or
             ((SwapWord(currentRecordPtr.platformID) = 3) and
              ((SwapWord(currentRecordPtr.encodingID) = 1) or
               (SwapWord(currentRecordPtr.encodingID) = 10)))) then
            Continue;

          // d. Calcular la posici�n de la cadena
          strPtr := PByte(NativeUInt(tableData) + stringOffset + SwapWord(currentRecordPtr.offset));

          // e. Obtener longitud en bytes y validar l�mites
          lengthInBytes := SwapWord(currentRecordPtr.length);
          lengthInChars := lengthInBytes div 2;

          if NativeUInt(strPtr) + UInt(lengthInBytes) > NativeUInt(tableData) + UInt(tableSize) then
            Continue;

          // f. Copiar y corregir Endianness

          // 1. Crear una copia temporal de los datos del nombre
          tempPtr := AllocMem(lengthInBytes);
          try
            Move(strPtr^, tempPtr^, lengthInBytes);

            // 2. INVERTIR los bytes (Big Endian -> Little Endian)
            SwapUTF16Bytes(tempPtr, lengthInBytes);

            // 3. Establecer la cadena a partir de la copia invertida
            SetString(candidate, PWideChar(tempPtr), lengthInChars);

            Result := candidate;
            Exit;
          finally
            FreeMem(tempPtr);
          end;
        end;
      end;

    finally
      FontFace.ReleaseFontTable(tableContext);
    end;
  end;
end;

function TTextExtentRenderer.GetFontFamily(FontFace: IDWriteFontFace): WideString;
var
  FacePtr: Pointer;
begin
  Result := '';
  if FontFace = nil then Exit;

  // 1. OBTENER LA CLAVE: El puntero de la interfaz (direcci�n del objeto COM)
  FacePtr := Pointer(FontFace);

  // 2. Comprobar la cach� de esta instancia
  if FFontFamilyCache.TryGetValue(FacePtr, Result) then
    Exit; // �Encontrado en cach�!

  // 3. Si no est�, decodificar la tabla 'name' (la operaci�n costosa)
  // [Importante] Asumimos que GetFontFamilyFromFontFaceNoCache es la funci�n
  // que hace el parsing binario de la tabla 'name' que ya corregimos.
  Result := GetFontFamilyFromFontFace(FontFace);


  // 4. Guardar en la cach�
  FFontFamilyCache.Add(FacePtr, Result);
end;

function TTextExtentRenderer.DrawGlyphRun(
  clientDrawingContext: Pointer;
  baselineOriginX, baselineOriginY: Single;
  measuringMode: TDWriteMeasuringMode;
  var glyphRun: TDwriteGlyphRun;
  var glyphRunDescription: TDwriteGlyphRunDescription;
  const clientDrawingEffect: IUnknown): HResult;
var
  i: Integer;
  GlyphPos: TGlyphPos;
  TextPosition: Cardinal;
  IdxArray: PGlyphIndexArray;
  AdvArray: PSingleAdvanceArray;
  OffArray: PGlyphOffsetArray;
  ClusterMapArray: PClusterMapArray;
  Line: TGlyphLine;
  GlyphList: TList<TGlyphPos>;
  runIsRTL: Boolean;
  // trimming
  clusterIndexCount: integer;
  clusterDic: TDictionary<integer,integer>;
  currentCluster:integer;
  faceKey: Cardinal;
  left: Single;
{$IFDEF FPC}
  firstGlyph: Word;
  Offset: DWRITE_GLYPH_OFFSET;
  Effect: ISimpleStyleEffect;
{$ENDIF}
begin
  Result := S_OK;
  TextPosition := glyphRunDescription.textPosition;
  runIsRTL := (glyphRun.bidiLevel mod 2) = 1;

  IdxArray := PGlyphIndexArray(glyphRun.glyphIndices);
  AdvArray := PSingleAdvanceArray(glyphRun.glyphAdvances);
  clusterIndexCount:=glyphRunDescription.stringLength;
  if Assigned(glyphRun.glyphOffsets) then
    OffArray := PGlyphOffsetArray(glyphRun.glyphOffsets)
  else
    OffArray := nil;
  ClusterMapArray := PClusterMapArray(glyphRunDescription.clusterMap);

  // Detect paragraph direction from the first run
  if not FParagraphDirectionDetected then
  begin
    FParagraphIsRTL := runIsRTL;
    FParagraphDirectionDetected := True;
  end;

  Line := GetLineByBaseline(baselineOriginY);
  if not FFaceKeys.TryGetValue(Pointer(glyphRun.fontFace), faceKey) then
  begin
    faceKey := FontFaceKey(glyphRun.fontFace);
    FFaceKeys.Add(Pointer(glyphRun.fontFace), faceKey);
  end;
  currentCluster:=0;
  GlyphList := TList<TGlyphPos>.Create;
  clusterDic:= TDictionary<integer,integer>.Create;
  try
    for i:= 0 to clusterIndexCount-1 do
    begin
{$IFDEF FPC}
     firstGlyph:=clusterMapArray[i];
{$ELSE}
     var firstGlyph:=clusterMapArray[i];
{$ENDIF}
     if (not clusterDic.ContainsKey(firstGlyph)) then
       clusterDic.Add(firstGlyph,i);
    end;
    for i := 0 to Integer(glyphRun.glyphCount) - 1 do
    begin
      // Default, not FillChar: TGlyphPos holds a string (FontFamily), and zeroing it
      // dropped the reference to the family of the previous glyph without releasing
      // it. Every glyph of a run in another face (bold, <font face>) leaked its
      // family name on every measure of an HTML text (18-10-2026)
      GlyphPos := Default(TGlyphPos);
      GlyphPos.GlyphIndex := IdxArray[i];
      GlyphPos.XAdvance := Round(AdvArray[i] * DIP_TO_TWIPS_FACTOR);
      GlyphPos.YAdvance := 0;
      if Assigned(OffArray) then
      begin
{$IFDEF FPC}
        Offset := OffArray[i];
{$ELSE}
        var Offset := OffArray[i];
{$ENDIF}
        // advanceOffset goes in the reading direction: to the left in RTL runs
        if runIsRTL then
          GlyphPos.XOffset := Round(-Offset.advanceOffset * DIP_TO_TWIPS_FACTOR)
        else
          GlyphPos.XOffset := Round(Offset.advanceOffset * DIP_TO_TWIPS_FACTOR);
        GlyphPos.YOffset := Round(Offset.ascenderOffset * DIP_TO_TWIPS_FACTOR);
      end
      else
      begin
        GlyphPos.XOffset := 0;
        GlyphPos.YOffset := 0;
      end;
      if (clusterDic.ContainsKey(i)) then
      begin
       CurrentCluster:=clusterDic[i];
      end;
      GlyphPos.Cluster := CurrentCluster;
      GlyphPos.LineCluster := TextPosition + GlyphPos.Cluster;

      GlyphPos.CharCode:=FOriginalText[GlyphPos.LineCluster];
      if (glyphrun.FontFace <> FontFace) then
        Glyphpos.FontFamily:=GetFontFamily(glyphrun.fontFace);
      GlyphPos.FaceKey := faceKey;

      if Assigned(clientDrawingEffect) then
      begin
{$IFNDEF FPC}
        var Effect: ISimpleStyleEffect;
{$ENDIF}
        if Supports(clientDrawingEffect, ISimpleStyleEffect, Effect) then
        begin
          GlyphPos.Style := Effect.GetStyle;
          GlyphPos.Color := Effect.GetColor;
          GlyphPos.HasColor := Effect.GetHasColor;
        end;
      end;

      GlyphList.Add(GlyphPos);

      FGlyphPositions.Add(GlyphPos);
    end;

    // The origin of a right to left run is its right edge
    left := baselineOriginX;
    if runIsRTL then
    begin
      GlyphList.Reverse;
      for i := 0 to Integer(glyphRun.glyphCount) - 1 do
        left := left - AdvArray[i];
    end;
    Line.AddRun(left, GlyphList);
  finally
    GlyphList.Free;
    clusterDic.Free;
  end;
end;

function TTextExtentRenderer.DrawUnderline(clientDrawingContext: Pointer;
  baselineOriginX, baselineOriginY: Single; var underline: TDwriteUnderline;
  const clientDrawingEffect: IUnknown): HResult;
begin
  Result := S_OK;
end;

function TTextExtentRenderer.DrawStrikethrough(clientDrawingContext: Pointer;
  baselineOriginX, baselineOriginY: Single; var strikethrough: TDwriteStrikethrough;
  const clientDrawingEffect: IUnknown): HResult;
begin
  Result := S_OK;
end;


{$IFDEF FPC}
{$IF defined(DELPHI12UP) or defined(FPC)}
function TTextExtentRenderer.DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
      originY: Single; const inlineObject: IDWriteInlineObject; isSideways: BOOL;
      isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult; stdcall;
begin
  Result := S_OK;
end;
{$ELSE}
function TTextExtentRenderer.DrawInlineObject(clientDrawingContext: Pointer;
  originX, originY: Single; var inlineObject: IDWriteInlineObject; isSideways, isRightToLeft: BOOL;
  const clientDrawingEffect: IUnknown): HResult;
begin
  Result := S_OK;
end;
{$ENDIF}
{$ELSE}
{$IFDEF DELPHI12UP}
function TTextExtentRenderer.DrawInlineObject(clientDrawingContext: Pointer; originX: Single;
      originY: Single; const inlineObject: IDWriteInlineObject; isSideways: BOOL;
      isRightToLeft: BOOL; const clientDrawingEffect: IUnknown): HResult; stdcall;
begin
  Result := S_OK;
end;
{$ELSE}
function TTextExtentRenderer.DrawInlineObject(clientDrawingContext: Pointer;
  originX, originY: Single; var inlineObject: IDWriteInlineObject; isSideways, isRightToLeft: BOOL;
  const clientDrawingEffect: IUnknown): HResult;
begin
  Result := S_OK;
end;
{$ENDIF}
{$ENDIF}



function TTextExtentRenderer.IsPixelSnappingDisabled(clientDrawingContext: Pointer; var isDisabled: BOOL): HResult;
begin
  isDisabled := False;
  Result := S_OK;
end;

function TTextExtentRenderer.GetCurrentTransform(clientDrawingContext: Pointer; var transform: TDwriteMatrix): HResult;
begin
  FillChar(transform, SizeOf(TDwriteMatrix), 0);
  transform.m11 := 1.0;
  transform.m22 := 1.0;
  Result := S_OK;
end;

function TTextExtentRenderer.GetPixelsPerDip(clientDrawingContext: Pointer; var pixelsPerDip: Single): HResult;
begin
  pixelsPerDip := 1.0;
  Result := S_OK;
end;

{ TStyleEffect }

constructor TStyleEffect.Create(AStyle: Integer; AColor: Integer; AHasColor: Boolean);
begin
  inherited Create;
  FStyle := AStyle;
  FColor := AColor;
  FHasColor := AHasColor;
end;

function TStyleEffect.GetStyle: Integer;
begin
  Result := FStyle;
end;

function TStyleEffect.GetColor: Integer;
begin
  Result := FColor;
end;

function TStyleEffect.GetHasColor: Boolean;
begin
  Result := FHasColor;
end;

{$ELSE}

implementation

{$ENDIF}

end.

