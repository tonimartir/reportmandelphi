unit rpICU;


interface

uses SysUtils,
{$IFDEF FPC}
{$IFDEF MSWINDOWS}
 Windows,
{$ELSE}
 dynlibs,
{$ENDIF}
 // After Windows, whose TCriticalSection in FPC is another one
 SyncObjs, Generics.Collections;
{$ELSE}
{$IFDEF MSWINDOWS}
 Windows,
{$ENDIF}
SyncObjs, Generics.Collections;
{$ENDIF}


const
  U_ZERO_ERROR                  = 0;
  U_ILLEGAL_ARGUMENT_ERROR      = 1;
  U_MISSING_RESOURCE_ERROR      = 2;
  U_INVALID_FORMAT_ERROR        = 3;
  U_FILE_ACCESS_ERROR           = 4;
  U_INTERNAL_PROGRAM_ERROR      = 5;
  U_MESSAGE_PARSE_ERROR         = 6;
  U_MEMORY_ALLOCATION_ERROR     = 7;
  U_INDEX_OUTOFBOUNDS_ERROR     = 8;
  U_PARSE_ERROR                 = 9;
  U_INVALID_CHAR_FOUND          = 10;
  U_TRUNCATED_CHAR_FOUND        = 11;
  U_ILLEGAL_CHAR_FOUND          = 12;
  U_INVALID_TABLE_FORMAT        = 13;
  U_INVALID_TABLE_FILE          = 14;
  U_BUFFER_OVERFLOW_ERROR       = 15;
  U_UNSUPPORTED_ERROR           = 16;
  U_RESOURCE_TYPE_MISMATCH      = 17;
  U_ILLEGAL_ESCAPE_SEQUENCE     = 18;
  U_UNSUPPORTED_ESCAPE_SEQUENCE = 19;
  U_NO_SPACE_AVAILABLE          = 20;
  U_CE_NOT_FOUND_ERROR          = 21;
  U_PRIMARY_TOO_LONG_ERROR      = 22;
  U_STATE_TOO_OLD_ERROR         = 23;
  U_TOO_MANY_ALIASES_ERROR      = 24;
  U_ENUM_OUT_OF_SYNC_ERROR      = 25;
  U_INVARIANT_CONVERSION_ERROR  = 26;
  U_INVALID_STATE_ERROR         = 27;
  U_COLLATOR_VERSION_MISMATCH   = 28;
  U_USELESS_COLLATOR_ERROR      = 29;
  U_NO_WRITE_PERMISSION         = 30;
  U_STANDARD_ERROR_LIMIT        = 31;
  U_BAD_VARIABLE_DEFINITION     = 32;
  U_PARSE_ERROR_LIMIT           = 33;
  U_UNEXPECTED_TOKEN_ERROR      = 34;
  U_AMBIGUOUS_ALIAS_WARNING     = 35;
  U_FMT_PARSE_ERROR             = 36;
  U_MULTIPLE_ORDINALS_ERROR     = 37;
  U_INVALID_PATH               = 38;
  U_IO_ERROR                   = 39;
  U_STACK_OVERFLOW_ERROR       = 40;
  U_INTERNAL_PROGRAM_ERROR2    = 41;
  U_NOT_FOUND_ERROR            = 42;
  U_ILLEGAL_REGEX_PATTERN      = 43;
  U_RECURSION_LIMIT_EXCEEDED   = 44;
  U_INVALID_TABLE_FORMAT2      = 45;
  U_INVALID_STATE_ERROR2       = 46;
  U_UNSUPPORTED_CONVERSION     = 47;
  U_ILLEGAL_ARGUMENT_ERROR2    = 48;
  U_MISSING_RESOURCE_ERROR2    = 49;
  U_INVALID_FORMAT_ERROR2      = 50;


const
  UBIDI_DO_MIRRORING = $0001;
  UBIDI_MAX_EXPLICIT_LEVEL = 61;
  UBIDI_DEFAULT_LTR        = $FE;  // level para pedir LTR autom�tico
  UBIDI_DEFAULT_RTL        = $FF;  // level para pedir RTL autom�tico
  UBIDI_L       = 0;   // Letter L
  UBIDI_R       = 1;   // Letter R
  UBIDI_AL      = 2;   // Arabic Letter

  UBIDI_EN      = 3;   // European Number
  UBIDI_ES      = 4;   // European Separator
  UBIDI_ET      = 5;   // European Terminator
  UBIDI_AN      = 6;   // Arabic Number
  UBIDI_CS      = 7;   // Common Separator

  UBIDI_B       = 8;   // Paragraph Separator
  UBIDI_S       = 9;   // Segment Separator
  UBIDI_WS      = 10;  // Whitespace
  UBIDI_ON      = 11;  // Other Neutrals

  UBIDI_LRE     = 12;
  UBIDI_LRO     = 13;
  UBIDI_RLE     = 14;
  UBIDI_RLO     = 15;
  UBIDI_PDF     = 16;
  UBIDI_NSM     = 17;  // Non-spacing mark
  UBIDI_BN      = 18;  // Boundary Neutral

  UBIDI_NEUTRAL = UBIDI_ON; //


 const
   USCRIPT_INVALID_CODE = -1;
  USCRIPT_COMMON       = 0;
  USCRIPT_INHERITED    = 1;
  USCRIPT_ARABIC       = 13;
  USCRIPT_LATIN        = 25;

const
  UBRK_CHARACTER = 0;
  UBRK_WORD      = 1;
  UBRK_LINE      = 2;
  UBRK_SENTENCE  = 3;

  UBRK_WORD_NONE = 0; // no es l�mite de palabra

  UBRK_WORD_NUMBER = 100; // l�mite dentro de un n�mero

  UBRK_WORD_LETTER = 200; // l�mite entre letras

  UBRK_WORD_KANA = 300; // l�mite para kana (japon�s)

  UBRK_WORD_IDEO = 400; // l�mite para ideogramas (chino, kanji)
  // UBreakIterator devuelve este valor cuando no hay m�s l�mites
  UBRK_DONE = -1;
 type
   // Representa un iterador de l�mites de texto
  UBreakIterator = Pointer;
  UScriptCode=Integer;
  UChar = Int32; // 32 bi
  PUNormalizer2 = Pointer;
  UErrorCode = Integer;
  UBiDi = Pointer;
    UBiDiLevel = Byte;
  UBiDiDirection = (
    UBIDI_LTR = 0,
    UBIDI_RTL = 1,
    UBIDI_MIXED = 2
  );

  // Helper records for extended BiDi handling and glyph arrangement
  TBidiRun = record
    LogicalStart: Integer;
    Length: Integer;
    Level: UBiDiLevel;
    VisualIndex: Integer;
    Direction: UBiDiDirection;
    Script: UScriptCode;
    ScriptString: AnsiString;
    Text: UnicodeString; // copia del texto de este run
  end;
  EICU = Class(Exception)
  End;


  // Punteros a funciones de ICU
  TUnorm2_getNFCInstance = function(out status: UErrorCode): PUNormalizer2; cdecl;

  TUnorm2_normalize = function(norm2: PUNormalizer2; const src: PWord; length: Integer;
                                dest: PWord; capacity: Integer; var status: UErrorCode): Integer; cdecl;
  T_ubidi_open = function: UBiDi; cdecl;
  T_ubidi_close = procedure(pBiDi: UBiDi); cdecl;
  T_ubidi_setPara = procedure(pBiDi: UBiDi;
                              text: PWideChar;
                              length: Integer;
                              paraLevel: UBiDiLevel;
                              embeddingLevels: Pointer;
                              var status: UErrorCode); cdecl;
  T_ubidi_getVisualRun = function(pBiDi: UBiDi; runIndex: Int32;
                                  out logicalStart: Int32; out length: Int32
                                 ): UBiDiDirection; cdecl;
  T_ubidi_getVisualMap = procedure(pBiDi: UBiDi; indexMap: PInteger; var status: Integer); cdecl;
  T_ubidi_getLength    = function(pBiDi: UBiDi): Integer; cdecl;
  T_ubidi_countRuns = function(pBiDi: UBiDi; var pErrorCode: Int32): Int32; cdecl;

  T_ubidi_getLogicalRun = procedure(pBiDi: UBiDi; start: Integer;
                                    var limit: Integer; var level: UBiDiLevel); cdecl;
  T_ubidi_getLevelAt = function(pBiDi: UBiDi; charIndex: Int32): UBiDiLevel; cdecl;
  T_uscript_getScript = function(ch: UChar; var status: UErrorCode): UScriptCode; cdecl;
    T_uscript_getShortName = function(scriptCode: UScriptCode): PAnsiChar; cdecl;

    T_ubrk_open = function(type_: Integer; locale: PAnsiChar; text: PWideChar; textLen: Integer; var status: UErrorCode): UBreakIterator; cdecl;

  // Cerrar un BreakIterator
  T_ubrk_close = procedure(bi: UBreakIterator); cdecl;

  // Reiniciar iterador al inicio
  T_ubrk_first = function(bi: UBreakIterator): Integer; cdecl;

  // Avanzar al siguiente l�mite
  T_ubrk_next = function(bi: UBreakIterator): Integer; cdecl;

  // Cambiar el texto del iterador
  T_ubrk_setText = procedure(bi: UBreakIterator; text: PWideChar; textLen: Integer; var status: UErrorCode); cdecl;
  T_ubrk_getRuleStatus = function (bi: UBreakIterator): Integer; Cdecl;


TICUBidi = class
  private
    FBidi: UBiDi;
  public
    constructor Create(ParaCapacity: Integer = 0);
    destructor Destroy; override;
    function SetPara(const Text: UnicodeString; ParaLevel: UBiDiLevel = 0): Boolean;
    // Extended BiDi helpers
    function GetVisualRun(AVisualIndex: Integer; out ALogicalStart, ALength: Integer; out ALevel: UBiDiLevel): Boolean;
    function GetLogicalRuns(const AText: UnicodeString): TList<TBidiRun>;
    function GetVisualMap(var Map: TArray<Integer>): Boolean;
    function GetVisualRuns(const AText: UnicodeString): TList<TBidiRun>;
    property Handle: UBidi read FBidi;
  end;



var
  unorm2_getNFCInstance: TUnorm2_getNFCInstance;
  unorm2_normalize: TUnorm2_normalize;
  ubidi_open: T_ubidi_open = nil;
  ubidi_close: T_ubidi_close = nil;
  ubidi_setPara: T_ubidi_setPara = nil;
    ubidi_getVisualRun: T_ubidi_getVisualRun = nil;
  ubidi_getVisualMap: T_ubidi_getVisualMap = nil;
  ubidi_getLength:    T_ubidi_getLength    = nil;
{$IFDEF FPC}
{$IFNDEF MSWINDOWS}
  ICUlib: TLibHandle = dynlibs.NilHandle;
{$ELSE}
  ICUlib: THandle = 0;
{$ENDIF}
{$ELSE}
  ICUlib: THandle = 0;
{$ENDIF}
  ICUSuffix: string;
    ubidi_countRuns: T_ubidi_countRuns = nil;
  ubidi_getLogicalRun: T_ubidi_getLogicalRun = nil;
  ubidi_getLevelAt: T_ubidi_getLevelAt = nil;
  uscript_getScript: T_uscript_getScript = nil;
    uscript_getShortName: T_uscript_getShortName = nil;
      ubrk_open: T_ubrk_open = nil;
  ubrk_close: T_ubrk_close = nil;
  ubrk_first: T_ubrk_first = nil;
  ubrk_next: T_ubrk_next = nil;
  ubrk_setText: T_ubrk_setText = nil;
  ubrk_getRuleStatus: T_ubrk_getRuleStatus = nil;

procedure InitICU;
function NormalizeNFC(const S: WideString): WideString;
function FillPossibleWordBreaksString(const RunText: UnicodeString): TDictionary<Integer,Integer>;
function FillPossibleLineBreaksString(const RunText: UnicodeString):TDictionary<Integer,Integer>;

implementation

var
  loadlock: TCriticalSection;


constructor TICUBidi.Create(ParaCapacity: Integer);
begin
  inherited Create;
  FBidi := ubidi_open;
  if FBidi = nil then
    raise EICU.Create('Failed to initialize ICU BiDi');
end;
destructor TICUBidi.Destroy;
begin
  if FBidi <> nil then
    ubidi_close(FBidi);
  inherited;
end;
function TICUBidi.SetPara(const Text: UnicodeString; ParaLevel: UBiDiLevel): Boolean;
var
  status: Integer;
begin
  status := 0;
  ubidi_setPara(FBidi, PWideChar(Text), Length(Text), ParaLevel, nil, status);
  Result := (status = 0);
end;

function TICUBidi.GetVisualMap(var Map: TArray<Integer>): Boolean;
var
  L, status: Integer;
begin
  Result := False;
  status := 0;
  L := ubidi_getLength(FBidi);
  if L <= 0 then Exit;
  SetLength(Map, L);
  ubidi_getVisualMap(FBidi, PInteger(Map), status);
  Result := (status = 0);
end;

function TICUBidi.GetVisualRun(AVisualIndex: Integer; out ALogicalStart, ALength: Integer; out ALevel: UBiDiLevel): Boolean;
var
  map: TArray<Integer>;
  i, foundLogical: Integer;
begin
  Result := False;
  if not GetVisualMap(map) then Exit;
  foundLogical := -1;
  for i := 0 to High(map) do
  begin
    if map[i] = AVisualIndex then
    begin
      foundLogical := i;
      Break;
    end;
  end;
  if foundLogical < 0 then Exit;
  // get logical run that starts at foundLogical
  ubidi_getLogicalRun(FBidi, foundLogical, ALogicalStart, ALevel);
  // ubidi_getLogicalRun returns limit in ALogicalStart param; adjust to return start/length
  ALength := ALogicalStart - foundLogical;
  ALogicalStart := foundLogical;
  Result := True;
end;

(*function TICUBidi.GetVisualRuns: TList<TBidiRun>;
var
  runCount, i: Integer;
  vStart, vLength, vLimit: Integer;
  dir: UBiDiDirection;
  run: TBidiRun;
  err: Integer;
begin
  Result := TList<TBidiRun>.Create;

  if FBidi = nil then
    Exit;

  err := 0;
  runCount := ubidi_countRuns(FBidi, err);
  if (err <> 0) or (runCount <= 0) then
    Exit;

  for i := 0 to runCount - 1 do
  begin
    // devuelve start l�gico y length (no limit), y la direcci�n del run (UBIDI_LTR/UBIDI_RTL/...)
    dir := ubidi_getVisualRun(FBidi, i, vStart, vLength);

    // Seguridad b�sica
    if (vStart < 0) or (vLength <= 0) then
      Continue;

    vLimit := vStart + vLength; // l�mite exclusivo

    // rellenar el record b�sico
    run.LogicalStart := vStart;      // �ndice l�gico del inicio
    run.Length := vLength;           // longitud en unidades l�gicas (UTF-16 code units)
    run.VisualIndex := i;            // �ndice visual (posici�n del run)



    Result.Add(run);
  end;
end;
*)
function U_FAILURE(code: UErrorCode): Boolean;
begin
  // En ICU, cualquier c�digo >= 0 es �xito
  Result := code < 0;
end;


function FillPossibleWordBreaksString(const RunText: UnicodeString): TDictionary<Integer,Integer>;
begin
  Result := TDictionary<Integer,Integer>.Create;
 (* if RunText = '' then Exit;

  status := U_ZERO_ERROR;
  // Usamos BREAK ITERATOR de palabras en lugar de l�nea
  bi := ubrk_open(UBRK_WORD, 'ar', PChar(RunText), Length(RunText), status);
  if U_FAILURE(status) then Exit;

  try
    prevPos := ubrk_first(bi);
    pos := ubrk_next(bi);
    while pos <> UBRK_DONE do
    begin
      // Solo consideramos los l�mites �reales� de palabra
      if ubrk_getRuleStatus(bi) <> UBRK_WORD_NONE then
        Result.Add(prevPos, pos);
      prevPos := pos;
      pos := ubrk_next(bi);
    end;
  finally
    ubrk_close(bi);
  end;    *)
end;

function FillPossibleLineBreaksString(const RunText: UnicodeString): TDictionary<Integer,Integer>;
begin
  Result := TDictionary<Integer,Integer>.Create;
  (*
  if RunText = '' then Exit;

  // 1) Copiar a buffer WideChar estable (UTF-16 code units)
  txtLen := Length(RunText);
  SetLength(buf, txtLen);
  for i := 1 to txtLen do
    buf[i-1] := RunText[i];
  SetLength(locale,2);
  locale[0]:='a';
  locale[1]:='r';


  // (diagn�stico opcional)
  // Writeln('txtLen=', txtLen);
  // for i := 0 to Min(txtLen-1, 10) do Writeln('cp[', i, ']=', IntToHex(Word(buf[i]), 4));

  status := U_ZERO_ERROR;
  // pasar locale en UTF-8 (aunque 'ar' es ASCII, mejor hacerlo expl�cito)
  flag:=UBRK_LINE;
  // 2) Crear iterator SIN texto (recomendado)
  bi := ubrk_open(flag, PAnsiChar(locale), nil, 0, status);
  if U_FAILURE(status) then
  begin
    // diagnostics
    // Writeln('ubrk_open fallo, status=', status);
    Exit;
  end;

  try
    // 3) Setear el texto estable que hemos creado
    ubrk_setText(bi, PWideChar(@buf[0]), txtLen, status);
    if U_FAILURE(status) then
    begin
      // Writeln('ubrk_setText fallo, status=', status);
      Exit;
    end;

    // 4) Iterar l�mites
    prevPos := ubrk_first(bi);
    pos := ubrk_next(bi);
    while pos <> UBRK_DONE do
    begin
      if pos > prevPos then
        Result.Add(prevPos, pos);
      prevPos := pos;
      pos := ubrk_next(bi);
    end;
  finally
    ubrk_close(bi);
  end;                *)
end;

(*
function FillPossibleLineBreaksString(const RunText: UnicodeString):TDictionary<Integer,Integer>;
var
  bi: UBreakIterator;
  status: UErrorCode;
  pos, prevPos: Integer;
  ptext:PWideChar;
  plength:integer;
  buf: array of UChar;
  i:integer;
begin
  Result := TDictionary<Integer,Integer>.Create;
  if RunText = '' then
    Exit;
  SetLength(buf, Length(RunText));
  for i := 1 to Length(RunText) do
    buf[i-1] := UChar(RunText[i]);  // copiar code units

  status := U_ZERO_ERROR;
  // Creamos un BreakIterator de tipo l�nea
  ptext:=PWideChar(RunText);
  plength:=Length(ptext);
  bi := ubrk_open(UBRK_LINE, PAnsiChar(AnsiString('ar')), @buf[0], Length(buf), status);
  if U_FAILURE(status) then
    Exit;

  try
    prevPos := ubrk_first(bi);
    pos := ubrk_next(bi);
    while pos <> UBRK_DONE do
    begin
      Result.Add(prevPos, pos); // de prevPos hasta pos es un segmento
      prevPos := pos;
      pos := ubrk_next(bi);
    end;
  finally
    ubrk_close(bi);
  end;
end;

*)
function TICUBidi.GetLogicalRuns(const AText: UnicodeString): TList<TBidiRun>;
var
  textLen: Integer;
  cur, lStart, lLimit, lLength: Integer;
  run: TBidiRun;
  pText: PWideChar;
  firstScript: Integer;
  script: Integer;
  j: Integer;
  charCode: UChar;
  level: UBiDiLevel;
    uerr: UErrorCode;

begin
  Result := TList<TBidiRun>.Create;

  if FBidi = nil then
    Exit;

  // longitud en unidades UTF-16
  textLen := 0;
  if AText <> '' then
    textLen := Length(AText);

  // puntero al texto UTF-16 (si lo necesitas para detectar script)
  pText := nil;
  if AText <> '' then
    pText := PWideChar(AText);

  // recorremos runs l�gicos avanzando por el texto
  cur := 0;
  while cur < textLen do
  begin
    // Llamada al binding que rellena lLimit (�ndice exclusivo) y level
    lLimit := 0;
    level := 0;
    ubidi_getLogicalRun(FBidi, cur, lLimit, level);

    // seguridad: lLimit debe ser mayor que cur y no superar textLen
    if (lLimit <= cur) then
      Break;
    if (lLimit > textLen) then
      lLimit := textLen;

    lStart := cur;
    lLength := lLimit - lStart;

    // rellenar el record
    run.LogicalStart := lStart;
    run.Length := lLength;
    run.Level := level;

    // inferir direction por el bit de nivel (odd => RTL)
    if (level and 1) <> 0 then
      run.Direction := UBIDI_RTL
    else
      run.Direction := UBIDI_LTR;

    // detectar script dentro del run (primer script significativo o USCRIPT_COMMON)
    firstScript := -1;
    if Assigned(pText) then
    begin
      for j := lStart to (lStart + lLength - 1) do
      begin
        uerr := U_ZERO_ERROR;
        // toma la unidad UTF-16 en la posici�n j
        charCode := UChar(Ord(pText[j]));
        // uscript_getScript puede requerir UChar32; si tienes una versi�n que acepta UChar, �sala
        script := uscript_getScript(charCode,uerr);
        if uerr <> U_ZERO_ERROR then
        begin
          // si hay error, reiniciarlo y seguir
          uerr := U_ZERO_ERROR;
          Continue;
        end;
        if firstScript = -1 then
          firstScript := script
        else if ((script <> firstScript) and (script <> USCRIPT_COMMON) and (script <> USCRIPT_INHERITED)) then
        begin
          if (firstScript = USCRIPT_COMMON) then
            firstScript := script
          else
            firstScript := USCRIPT_COMMON;
          Break;
        end;
      end;
    end;
    run.Script := firstScript;
    run.ScriptString := uscript_getShortName(firstScript);

    if Assigned(pText) then
      run.Text := Copy(AText, lStart + 1, lLength)
    else
      run.Text := '';

    Result.Add(run);

    // avanzar al siguiente run l�gico
    cur := lStart + lLength;
  end;
end;

function TICUBidi.GetVisualRuns(const AText: UnicodeString): TList<TBidiRun>;
var
  runCount, i: Integer;
  vStart, vLength, vLimit: Integer;
  dir: UBiDiDirection;
  run: TBidiRun;
  err: Integer;
  j: Integer;
  pText: PWideChar;
  firstScript: Integer;
  script: Integer;
  uerr: UErrorCode;
  level: UBiDiLevel;
  charCode:UChar;
begin
  Result := TList<TBidiRun>.Create;

  if FBidi = nil then
    Exit;

  // necesitamos el puntero al texto UTF-16
  pText := nil;
  if AText <> '' then
    pText := PWideChar(AText);

  err := 0;
  runCount := ubidi_countRuns(FBidi, err);
  if (err <> 0) or (runCount <= 0) then
    Exit;

  for i := 0 to runCount - 1 do
  begin
    // devuelve start l�gico y length (no limit), y la direcci�n del run (UBIDI_LTR/UBIDI_RTL/UBIDI_MIXED)
    dir := ubidi_getVisualRun(FBidi, i, vStart, vLength);

    // Seguridad b�sica
    if (vStart < 0) or (vLength <= 0) then
      Continue;

    vLimit := vStart + vLength; // l�mite exclusivo

    // rellenar el record b�sico
    run.LogicalStart := vStart;      // �ndice l�gico del inicio
    run.Length := vLength;           // longitud en unidades l�gicas (UTF-16 code units)
    run.VisualIndex := i;            // �ndice visual (posici�n del run)

    // nivel del primer car�cter (�til para afinar direction si es MIXED)
    level := ubidi_getLevelAt(FBidi, vStart);
    run.Level := level;

    // determinar direcci�n: usar lo devuelto por ubidi_getVisualRun,
    // pero si es UBIDI_MIXED afinamos por el nivel del primer car�cter
    if dir = UBIDI_MIXED then
    begin
      if (level and 1) <> 0 then
        run.Direction := UBIDI_RTL
      else
        run.Direction := UBIDI_LTR;
    end
    else
      run.Direction := dir;

    // detectar script del run: buscar el primer script significativo en el rango
    firstScript := -1;
    if Assigned(pText) then
    begin
      uerr := U_ZERO_ERROR;
      for j := vStart to vLimit - 1 do
      begin
        // uscript_getScript espera UChar (UTF-16 unit)
        charCode:=UChar(Ord(pText[j]));
        script := uscript_getScript(charCode, uerr);
        if uerr <> U_ZERO_ERROR then
        begin
          // si hay error, reiniciarlo y seguir
          uerr := U_ZERO_ERROR;
          Continue;
        end;

        if firstScript = -1 then
          firstScript := script
        else if ((script <> firstScript) and (script<>USCRIPT_COMMON) and (script<>USCRIPT_INHERITED)) then
        begin
          // mezcla de scripts dentro del run -> marcar como "common/mixed"
          if (firstScript = USCRIPT_COMMON) then
            firstScript:=script
          else
           firstScript := USCRIPT_COMMON;
          Break;
        end;
      end;
    end;
    run.Script := firstScript;
    run.ScriptString := uscript_getShortName(firstScript); // PAnsiChar or nil
    if Assigned(pText) then
      run.Text := Copy(AText, vStart + 1, vLength) // Delphi indices empiezan en 1
    else
      run.Text := '';
    Result.Add(run);
  end;
end;


procedure LoadICU;
const
  ICU_MIN_VERSION = 60;
  ICU_MAX_VERSION = 90;
var
  version: Integer;
  libName: string;
  ProcName: string;

  function GetProcAddr(ProcName: string): Pointer;
  begin
{$IFDEF MSWINDOWS}
{$IFDEF FPC}
    Result := GetProcAddress(ICUlib, PAnsiChar(AnsiString(ProcName)));
{$ELSE}
    Result := GetProcAddress(ICUlib, PWideChar(ProcName));
{$ENDIF}
    if not Assigned(Result) then RaiseLastOSError;
{$ENDIF}
{$IF DEFINED(LINUX) OR DEFINED(DARWIN)}
{$IFDEF FPC}
    Result := Dynlibs.GetProcAddress(ICUlib, ProcName);
    if Result = nil then
      raise Exception.CreateFmt('Error loading %s', [ProcName]);
{$ELSE}
    Result := SysUtils.GetProcAddress(ICUlib, PWideChar(ProcName));
    if Result = nil then RaiseLastOSError;
{$ENDIF}
{$IFEND}
  end;

begin
{$IFDEF FPC}
{$IFNDEF MSWINDOWS}
 if (ICUlib <> dynlibs.NilHandle) then
   exit;
  ICUlib := dynlibs.NilHandle;
  ICUSuffix := '';

{$IFDEF DARWIN}
  // macOS has ICU as libicucore, with the functions without version suffix
  ICUlib := SysUtils.SafeLoadLibrary('/usr/lib/libicucore.dylib');
  if ICUlib = dynlibs.NilHandle then
    raise Exception.Create('No ICU library found (/usr/lib/libicucore.dylib)');
{$ELSE}
  // Intentar cargar la version de ICU desde 60 hasta 90
  for version := ICU_MIN_VERSION to ICU_MAX_VERSION do
  begin
    libName := Format('libicuuc.so.%d', [version]);
    ICUlib := SysUtils.SafeLoadLibrary(libName);
    if ICUlib <> dynlibs.NilHandle then
    begin
      ICUSuffix := '_' + IntToStr(version);
      Break;
    end;
  end;

  if ICUlib = dynlibs.NilHandle then
    raise Exception.Create('No ICU library found from version 60 to 80');
{$ENDIF}
{$ELSE}
 if (ICUlib <>0) then
   exit;
  ICUlib := 0;
  ICUSuffix := '';

  // Intentar cargar la version de ICU desde 60 hasta 90
  for version := ICU_MIN_VERSION to ICU_MAX_VERSION do
  begin
    libName := Format('icuuc%d.dll', [version]);
    ICUlib := LoadLibrary(PChar(libName));
    if ICUlib <> 0 then
    begin
      ICUSuffix := '_' + IntToStr(version);
      Break;
    end;
  end;

  if ICUlib = 0 then
  begin
    ICUlib := LoadLibrary(PChar('icu.dll'));
    if ICUlib <> 0 then
      ICUSuffix := '';
  end;

  if ICUlib = 0 then
    raise Exception.Create('No ICU library found from version 60 to 80');
{$ENDIF}
{$ELSE}
 if (ICUlib <>0) then
   exit;
  ICUlib := 0;
  ICUSuffix := '';

  // Intentar cargar la versi�n de ICU desde 60 hasta 90
  for version := ICU_MIN_VERSION to ICU_MAX_VERSION do
  begin
{$IFDEF MSWINDOWS}
    libName := Format('icuuc%d.dll', [version]);
{$ELSE}
    libName := Format('libicuuc.so.%d', [version]);
{$ENDIF}

    {$IFDEF MSWINDOWS}
    ICUlib :=LoadLibrary(PWideChar(libName));
    {$ELSE}
    ICUlib :=SysUtils.SafeLoadLibrary(libName)
    {$ENDIF};
    if ICUlib <> 0 then
    begin
      ICUSuffix := '_' + IntToStr(version);
      Break;
    end;
  end;

  if ICUlib = 0 then
    raise Exception.Create('No ICU library found from version 60 to 80');
{$ENDIF}


    // ==== Cargar ICU Bidi ====
  ProcName := 'ubidi_open' + String(AnsiString(ICUSuffix));
  ubidi_open := GetProcAddr(ProcName);
  if not Assigned(ubidi_open) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_close' + String(AnsiString(ICUSuffix));
  ubidi_close := GetProcAddr(ProcName);
  if not Assigned(ubidi_close) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);


  // Cargar funciones din�micamente con sufijo detectado
  ProcName := 'unorm2_getNFCInstance' + ICUSuffix;
  unorm2_getNFCInstance := TUnorm2_getNFCInstance(GetProcAddr(ProcName));

  ProcName := 'unorm2_normalize' + PAnsiChar(AnsiString(ICUSuffix));
  unorm2_normalize := TUnorm2_normalize(GetProcAddr(ProcName));

  ProcName := 'ubidi_setPara' + String(AnsiString(ICUSuffix));
  ubidi_setPara := GetProcAddr(ProcName);
  if not Assigned(ubidi_setPara) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_getVisualRun' + String(AnsiString(ICUSuffix));
  ubidi_getVisualRun := GetProcAddr(ProcName);
  if not Assigned(ubidi_getVisualRun) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_getVisualMap' + String(AnsiString(ICUSuffix));
  ubidi_getVisualMap := GetProcAddr(ProcName);
  if not Assigned(ubidi_getVisualMap) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_getLength' + String(AnsiString(ICUSuffix));
  ubidi_getLength := GetProcAddr(ProcName);
  if not Assigned(ubidi_getLength) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_countRuns' + String(AnsiString(ICUSuffix));
  ubidi_countRuns := GetProcAddr(ProcName);
  if not Assigned(ubidi_countRuns) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubidi_getLogicalRun' + String(AnsiString(ICUSuffix));
  ubidi_getLogicalRun := GetProcAddr(ProcName);
  if not Assigned(ubidi_getLogicalRun) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubidi_getLevelAt' + String(AnsiString(ICUSuffix));
  ubidi_getLevelAt := GetProcAddr(ProcName);
  if not Assigned(ubidi_getLevelAt) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'uscript_getScript' + String(AnsiString(ICUSuffix));
  uscript_getScript := GetProcAddr(ProcName);
  if not Assigned(uscript_getScript) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'uscript_getShortName' + String(AnsiString(ICUSuffix));
  uscript_getShortName := GetProcAddr(ProcName);
  if not Assigned(uscript_getShortName) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

  ProcName := 'ubrk_open' + String(AnsiString(ICUSuffix));
  ubrk_open := GetProcAddr(ProcName);
  if not Assigned(ubrk_open) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubrk_close' + String(AnsiString(ICUSuffix));
  ubrk_close := GetProcAddr(ProcName);
  if not Assigned(ubrk_close) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubrk_first' + String(AnsiString(ICUSuffix));
  ubrk_first := GetProcAddr(ProcName);
  if not Assigned(ubrk_first) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubrk_next' + String(AnsiString(ICUSuffix));
  ubrk_next := GetProcAddr(ProcName);
  if not Assigned(ubrk_next) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubrk_setText' + String(AnsiString(ICUSuffix));
  ubrk_setText := GetProcAddr(ProcName);
  if not Assigned(ubrk_setText) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);
  ProcName := 'ubrk_getRuleStatus' + String(AnsiString(ICUSuffix));
  ubrk_getRuleStatus := GetProcAddr(ProcName);
  if not Assigned(ubrk_getRuleStatus) then
    raise Exception.CreateFmt('Falta funci�n: %s', [ProcName]);

end;

function NormalizeNFC(const S: WideString): WideString;
var
  status: UErrorCode;
  normalizer: PUNormalizer2;
  srcLen, outLen, capacity: Integer;
  destArr: TArray<UChar>;
begin
  Result := '';

  // Longitud de la cadena de entrada WideString (basada en WideChar, que es UTF-16, igual que UChar)
  srcLen := Length(S);

  // Obtener el normalizador
  status := U_ZERO_ERROR;
  normalizer := unorm2_getNFCInstance(status);
  if (status <> U_ZERO_ERROR) or (normalizer = nil) then
    raise Exception.CreateFmt('unorm2_getNFCInstance fall� con el estado: %d', [status]);

  // Si la cadena de entrada est� vac�a, no hay nada que normalizar
  if srcLen = 0 then
    Exit;

  // Capacidad inicial del b�fer de destino (heur�stica: doble de la fuente)
  capacity := srcLen * 2;
  SetLength(destArr, capacity);

  // Primera llamada a la normalizaci�n
  status := U_ZERO_ERROR;
  outLen := unorm2_normalize(normalizer, PWord(@S[1]), srcLen, PWord(@destArr[0]), Length(destArr), status);

  // Manejar el desbordamiento de b�fer si ocurre
  if status = U_BUFFER_OVERFLOW_ERROR then
  begin
    // unorm2_normalize devuelve la longitud requerida en caso de desbordamiento
    if outLen <= 0 then
      raise Exception.Create('unorm2_normalize devolvi� U_BUFFER_OVERFLOW_ERROR pero outLen es inv�lido.');

    capacity := outLen;
    SetLength(destArr, capacity);

    status := U_ZERO_ERROR;
    outLen := unorm2_normalize(normalizer, PWord(@S[1]), srcLen, PWord(@destArr[0]), capacity, status);
  end;

  // Validar el resultado final de la normalizaci�n
  if status <> U_ZERO_ERROR then
    raise Exception.CreateFmt('unorm2_normalize fall� con el estado: %d', [status]);

  // Si la normalizaci�n tuvo �xito, establecer el resultado
  if outLen > 0 then
  begin
    SetLength(Result, outLen);
    Move(PWord(@destArr[0])^, PWideChar(Result)^, outLen * SizeOf(WideChar));
  end
  else
    Result := '';
end;

// One thread loads the library and the others wait for it: see CheckFreeTypeLoaded
procedure InitICU;
begin
  loadlock.Enter;
  try
    LoadICU;
  finally
    loadlock.Leave;
  end;
end;

initialization
  loadlock := TCriticalSection.Create;

finalization
  loadlock.Free;

end.
