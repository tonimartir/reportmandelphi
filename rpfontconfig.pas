unit rpfontconfig;

interface

uses
{$IFDEF FPC}
  SysUtils,
  Classes,
{$IFDEF DARWIN}
  rpdarwinlibs,
{$ENDIF}
  dynlibs;
{$ELSE}
  System.SysUtils,
  System.Classes;
{$ENDIF}

// --- 1. Tipos de Datos Opcacos de Fontconfig ---

type
  PFcConfig = Pointer;
  PFcPattern = Pointer;
  PFcObjectSet = Pointer;
  PChar = PAnsiChar;
  PFcCharSet = Pointer;
  FcBool = Integer;
  TPFcPatternArray = array[0..9999] of PFcPattern;
  PFcPatternArray = ^TPFcPatternArray;

  TFcFontSet = record
    nfont: Integer;        // número de fuentes devueltas
    sfont: Integer;        // tamaño del array asignado
    fonts:  PFcPatternArray;    // puntero a array de PFcPattern
  end;
  PFcFontSet = ^TFcFontSet;

// --- 2. Variables de Control y Constantes ---

const
  FcTrue: FcBool = 1;
  FcFalse: FcBool = 0;
{$IFDEF DARWIN}
  FONTCONFIG_LIB_NAME = 'libfontconfig.1.dylib';
{$ELSE}
  FONTCONFIG_LIB_NAME = 'libfontconfig.so.1';
{$ENDIF}

  FC_FAMILY = 'family';
  FC_VARIABLE = 'variable';
  FC_FILE = 'file';
  FC_TEXT = 'text';
  FC_WEIGHT = 'weight';
  FC_SLANT = 'slant';
  FC_INDEX = 'index'; // La propiedad que almacena el índice de fuente (Integer)

  FC_WEIGHT_NORMAL = 80;
  FC_WEIGHT_BOLD = 200;

  FC_SLANT_ROMAN = 0;
  FC_SLANT_ITALIC = 100;
  FC_SCALABLE = 'scalable';
  FC_EMBEDDEDBITMAP = 'embeddedbitmap';
  FC_COLOR = 'color';
  FC_FONTFORMAT = 'fontformat';

const
  FC_MATCH_PATTERN = 0; // Tipo de objeto: Patrón (Familia)
  FC_MATCH_FONT = 1;   // Tipo de objeto: Fuente (Estilo, etc.)
  FC_FALLBACK = 'fallback';

  // Propiedad para el script (aunque se usa FC_LANG o se deriva, es bueno tener el concepto)
  FC_CHARSET = 'charset';
var
{$IFDEF FPC}
  FontConfigLibHandle: TLibHandle;
{$ELSE}
  FontConfigLibHandle: THandle;
{$ENDIF}
  FontConfigAvailable: Boolean;
// --- 3. Firmas de Funciones (T_Prefix) ---
type
  T_FcInit = function: Boolean; cdecl;
  T_FcConfigGetCurrent = function: PFcConfig; cdecl;
  T_FcFini = procedure; cdecl;
  FcResult = (
    FcResultMatch = 0,
    FcResultNoMatch = 1,
    FcResultTypeMismatch = 2,
    FcResultNoId = 3
  );
  // NUEVA FUNCIÓN: Crea un nuevo patrón (sin argumentos variables)
  T_FcPatternCreate = function: PFcPattern; cdecl;
  T_FcPatternDestroy = procedure(p: PFcPattern); cdecl;
  T_FcFontMatch = function(config: PFcConfig; p: PFcPattern; out result: PFcPattern): PFcPattern; cdecl;
  T_FcPatternGetString = function(p: PFcPattern; const pcObject: PChar; n: Integer; out s: PChar): Boolean; cdecl;
  T_FcFontSort = function(
    config: PFcConfig;
    p: PFcPattern;
    trim: FcBool;
    csp: Pointer; // normalmente nil
    out result: Integer // an int of C: FcResult takes one byte here
  ): PFcFontSet; cdecl;
  // Funciones de Adición (parámetros fijos)
  T_FcPatternAddString = function(p: PFcPattern; const pcObject: PChar; s: PChar): Boolean; cdecl;
  T_FcPatternAddInteger = function(p: PFcPattern; const pcObject: PChar; i: Integer): Boolean; cdecl;
  T_FcDefaultSubstitute = procedure(p: PFcPattern); cdecl;
  T_FcConfigSubstitute = function(config: PFcConfig; p: PFcPattern; objectType: Integer): Boolean; cdecl; // objectType es FcMatchPattern = 0
  T_FcPatternGetInteger = function(p: PFcPattern; const pcObject: PChar; n: Integer; out i: Integer): Boolean; cdecl;

  T_FcCharSetCreate = function: PFcCharSet; cdecl;
  T_FcCharSetDestroy = procedure(cs: PFcCharSet); cdecl;
  T_FcCharSetAddChar = function(cs: PFcCharSet; uc: Cardinal): Boolean; cdecl;
  T_FcPatternAddCharSet = function(p: PFcPattern; const pszObject: PChar; cs: PFcCharSet): Boolean; cdecl;
  T_FcFontSetDestroy = procedure(s: PFcFontSet); cdecl;
  T_FcPatternAddBool = function (pattern: PFcPattern;const pcobject: PChar; value: FcBool): Integer;

var
  FcInit: T_FcInit;
  FcConfigGetCurrent: T_FcConfigGetCurrent;
  FcFini: T_FcFini;

  // FcPatternBuild ELIMINADO
  FcPatternCreate: T_FcPatternCreate;
  FcPatternDestroy: T_FcPatternDestroy;
  FcFontMatch: T_FcFontMatch;
  FcPatternGetString: T_FcPatternGetString;

  FcPatternAddString: T_FcPatternAddString;
  FcPatternAddInteger: T_FcPatternAddInteger;
  FcConfigSubstitute: T_FcConfigSubstitute;
  FcDefaultSubstitute: T_FcDefaultSubstitute;
  FcPatternGetInteger: T_FcPatternGetInteger;

  FcCharSetCreate: T_FcCharSetCreate;
  FcCharSetDestroy: T_FcCharSetDestroy;
  FcCharSetAddChar: T_FcCharSetAddChar;
  FcPatternAddCharSet: T_FcPatternAddCharSet;
  FcPatternAddBool: T_FcPatternAddBool;
  FcFontSort: T_FcFontSort;
  FcFontSetDestroy: T_FcFontSetDestroy;

procedure InitFontConfig;

// The file and the face of the font that answers better to a pattern (after its substitutions)
// among the ones a PDF can embed: TrueType and OpenType. False when there is none.
function FcBestEmbeddableFont(Config: PFcConfig; Pattern: PFcPattern; out FileName: string; out FontIndex: Integer): Boolean;

// A Type 1 font (.pfb, .t1), as it is or CID-keyed: it cannot be embedded with glyph numbers
function FcIsType1(Font: PFcPattern): Boolean;

function FcCreatePattern(const FamilyName: string; IsBold, IsItalic: Boolean; const UnicodeContent: WideString): PFcPattern;

implementation

function GetProc(const FuncName: string): Pointer;
begin
{$IFDEF FPC}
  Result := dynlibs.GetProcAddress(FontConfigLibHandle, FuncName);
{$ELSE}
  Result := GetProcAddress(FontConfigLibHandle, PWideChar(FuncName));
{$ENDIF}
end;

procedure InitFontConfig;
var
  ProcPtr: Pointer;
begin
  FontConfigAvailable := False;
{$IFDEF FPC}
  FontConfigLibHandle := dynlibs.NilHandle;
{$IFDEF DARWIN}
  // The configuration of the application bundle, when it has one
  RpDarwinPrepareFontconfig;
  FontConfigLibHandle := RpLoadDarwinLibrary(FONTCONFIG_LIB_NAME);
{$ELSE}
  FontConfigLibHandle := SafeLoadLibrary(FONTCONFIG_LIB_NAME);
{$ENDIF}
  if FontConfigLibHandle = dynlibs.NilHandle then
    Exit;
{$ELSE}
  FontConfigLibHandle := 0;
  FontConfigLibHandle := SafeLoadLibrary(FONTCONFIG_LIB_NAME);
  if FontConfigLibHandle = 0 then
    Exit;
{$ENDIF}

  // Enlace de funciones de bajo nivel
  ProcPtr := GetProc('FcInit'); @FcInit := ProcPtr;
  ProcPtr := GetProc('FcFini'); @FcFini := ProcPtr;
  ProcPtr := GetProc('FcConfigGetCurrent'); @FcConfigGetCurrent := ProcPtr;

  // Enlace de las nuevas funciones de creación y adición
  ProcPtr := GetProc('FcPatternCreate'); @FcPatternCreate := ProcPtr; // NUEVA FUNCIÓN
  ProcPtr := GetProc('FcPatternDestroy'); @FcPatternDestroy := ProcPtr;
  ProcPtr := GetProc('FcFontMatch'); @FcFontMatch := ProcPtr;
  ProcPtr := GetProc('FcPatternGetString'); @FcPatternGetString := ProcPtr;

  ProcPtr := GetProc('FcPatternAddString'); @FcPatternAddString := ProcPtr;
  ProcPtr := GetProc('FcPatternAddInteger'); @FcPatternAddInteger := ProcPtr;
  ProcPtr := GetProc('FcDefaultSubstitute'); @FcDefaultSubstitute := ProcPtr;
  ProcPtr := GetProc('FcConfigSubstitute'); @FcConfigSubstitute := ProcPtr;
  ProcPtr := GetProc('FcPatternGetInteger'); @FcPatternGetInteger := ProcPtr;
  ProcPtr := GetProc('FcCharSetCreate'); @FcCharSetCreate := ProcPtr;
  ProcPtr := GetProc('FcCharSetDestroy'); @FcCharSetDestroy := ProcPtr;
  ProcPtr := GetProc('FcCharSetAddChar'); @FcCharSetAddChar := ProcPtr;
  ProcPtr := GetProc('FcPatternAddCharSet'); @FcPatternAddCharSet := ProcPtr;
  ProcPtr := GetProc('FcPatternAddBool'); @FcPatternAddBool := ProcPtr;
  ProcPtr := GetProc('FcFontSort'); @FcFontSort := ProcPtr;
  ProcPtr := GetProc('FcFontSetDestroy'); @FcFontSetDestroy := ProcPtr;

  // 3. Verificar y Inicializar (usando ahora FcPatternCreate)
  if Assigned(FcInit) and Assigned(FcFontMatch) and Assigned(FcFini) and Assigned(FcPatternCreate) then
  begin
    if FcInit() then
      FontConfigAvailable := True
    else
    begin
{$IFDEF FPC}
      FreeLibrary(FontConfigLibHandle);
      FontConfigLibHandle := dynlibs.NilHandle;
{$ELSE}
      System.SysUtils.FreeLibrary(FontConfigLibHandle);
      FontConfigLibHandle := 0;
{$ENDIF}
    end;
  end
  else
  begin
{$IFDEF FPC}
    FreeLibrary(FontConfigLibHandle);
    FontConfigLibHandle := dynlibs.NilHandle;
{$ELSE}
    System.SysUtils.FreeLibrary(FontConfigLibHandle);
    FontConfigLibHandle := 0;
{$ENDIF}
  end;
end;

function FcCreatePattern(const FamilyName: string; IsBold, IsItalic: Boolean; const UnicodeContent: WideString): PFcPattern;
var
  Pattern: PFcPattern;
  WeightValue: Integer;
  SlantValue: Integer;
  // Variables locales para mantener la cadena UTF-8 en memoria
  // durante la llamada a FcPatternAddString:
  UTF8Family: UTF8String;
  CharSet: PFcCharSet;
  i:integer;
  cp: Cardinal;
begin
  Result := nil;
  if not FontConfigAvailable or not Assigned(FcPatternCreate) or not Assigned(FcPatternAddString) or not Assigned(FcPatternAddInteger) then
    Exit;
  // 1. Convertir los strings Unicode a UTF-8 (const char* esperado)
  // Utilizamos UTF8Encode para convertir WideString/String a UTF8String
  UTF8Family := UTF8Encode(FamilyName);

  // 2. Determinar los valores de estilo
  if IsBold then
    WeightValue := FC_WEIGHT_BOLD
  else
    WeightValue := FC_WEIGHT_NORMAL;
  if IsItalic then
    SlantValue := FC_SLANT_ITALIC
  else
    SlantValue := FC_SLANT_ROMAN;
  // 3. Crear el patrón
  Pattern := FcPatternCreate();
  if not Assigned(Pattern) then
    Exit;
  try
    // 4. Añadir la familia de fuente (usando PAnsiChar(UTF8String))
    // 5. Añadir Peso e Inclinación
    FcPatternAddInteger(Pattern, PChar(FC_WEIGHT), WeightValue);
    FcPatternAddInteger(Pattern, PChar(FC_SLANT), SlantValue);

    if (FcPatternAddBool(Pattern,PChar(FC_SCALABLE),FcTrue)=0) then
     raise Exception.Create('Error setting FC_SCALABLE');

    FcPatternAddBool(Pattern,PChar(FC_EMBEDDEDBITMAP),FcFalse);
    // EXCLUSIÓN DE VARIABLE FONTS
    FcPatternAddString(Pattern, Pchar('fontvariations'), '');    // No admitir ejes
    FcPatternAddBool(Pattern, PChar(FC_VARIABLE), FcFalse);
    // Colour fonts neither (04-10-2026): their glyphs are bitmaps (CBDT, the usual colour
    // emoji) or layers the PDF does not print, and fontconfig's own emoji rules ask for colour,
    // so a monochrome emoji font installed next to a colour one would lose to it.
    FcPatternAddBool(Pattern, PChar(FC_COLOR), FcFalse);
    if Length(UTF8Family)>0 then
      FcPatternAddString(Pattern, PChar(FC_FAMILY), PAnsiChar(UTF8Family));
    if Length(UnicodeContent)>0 then
    begin
    // 1. CREAR el conjunto de caracteres
    CharSet := FcCharSetCreate();
    // 2. RELLENAR el conjunto de caracteres con los códigos Unicode de la cadena
    // (Asumimos que la iteración por WideString funciona directamente para obtener FcChar32)
    // FcChar32 IS A CODE POINT, NOT A UTF-16 UNIT (04-10-2026). Outside the basic plane
    // (emoji, CJK extension B, math alphanumerics) a character is a surrogate pair, and adding
    // each half on its own asked fontconfig for two characters no font has: it answered the
    // requested family again, the fallback was dropped and the emoji printed as .notdef.
    i := 1;
    while i <= Length(unicodeContent) do
    begin
      cp := Cardinal(unicodeContent[i]);
      if (cp >= $D800) and (cp <= $DBFF) and (i < Length(unicodeContent))
        and (Cardinal(unicodeContent[i+1]) >= $DC00) and (Cardinal(unicodeContent[i+1]) <= $DFFF) then
      begin
        cp := $10000 + ((cp - $D800) shl 10) + (Cardinal(unicodeContent[i+1]) - $DC00);
        Inc(i);
      end;
      FcCharSetAddChar(CharSet, cp);
      Inc(i);
    end;
    // 3. PASAR el conjunto de caracteres al patrón con la propiedad FC_CHARSET
    // Esto informa a Fontconfig qué glifos faltan (el requisito de script).
    // Nota: El parámetro PChar(FC_CHARSET) debe ser la constante definida como 'charset'
    FcPatternAddCharSet(Pattern, PChar(FC_CHARSET), CharSet);
    // 4. LIBERAR el objeto CharSet (el patrón hace una copia interna)
    FcCharSetDestroy(CharSet);
    end;

    Result := Pattern;
  except
    FcPatternDestroy(Pattern);
    Result := nil;
  end;
end;

function FcFontFormat(Font: PFcPattern): string;
var
  Value: PChar;
begin
  Result := '';
  Value := nil;
  FcPatternGetString(Font, PChar(FC_FONTFORMAT), 0, Value);
  if Assigned(Value) then
    Result := string(AnsiString(Value));
end;

function FcIsType1(Font: PFcPattern): Boolean;
var
  Format: string;
begin
  Format := FcFontFormat(Font);
  Result := (Format = 'Type 1') or (Format = 'CID Type 1');
end;

function FcBestEmbeddableFont(Config: PFcConfig; Pattern: PFcPattern; out FileName: string; out FontIndex: Integer): Boolean;
var
  Fonts: PFcFontSet;
  SortResult: Integer;
  Format: string;
  Value: PChar;
  I: Integer;
begin
  Result := False;
  FileName := '';
  FontIndex := 0;
  if not Assigned(FcFontSort) or not Assigned(FcFontSetDestroy) then
    Exit;
  Fonts := FcFontSort(Config, Pattern, FcFalse, nil, SortResult);
  if not Assigned(Fonts) then
    Exit;
  try
    for I := 0 to Fonts^.nfont - 1 do
    begin
      Format := FcFontFormat(Fonts^.fonts^[I]);
      if (Format <> 'TrueType') and (Format <> 'CFF') then
        Continue;
      Value := nil;
      FcPatternGetString(Fonts^.fonts^[I], PChar(FC_FILE), 0, Value);
      if not Assigned(Value) then
        Continue;
      FileName := UTF8ToString(RawByteString(AnsiString(Value)));
      FcPatternGetInteger(Fonts^.fonts^[I], PChar(FC_INDEX), 0, FontIndex);
      Result := True;
      Exit;
    end;
  finally
    FcFontSetDestroy(Fonts);
  end;
end;

initialization
  FontConfigAvailable := False;

finalization
{$IFDEF FPC}
  if FontConfigAvailable and (FontConfigLibHandle <> dynlibs.NilHandle) and Assigned(FcFini) then
  begin
    FreeLibrary(FontConfigLibHandle);
  end;
{$ELSE}
  if FontConfigAvailable and (FontConfigLibHandle <> 0) and Assigned(FcFini) then
  begin
    System.SysUtils.FreeLibrary(FontConfigLibHandle);
  end;
{$ENDIF}
end.
