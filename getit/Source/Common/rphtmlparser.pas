unit rphtmlparser;

interface

uses
  Classes, SysUtils, rptypes,
{$IFDEF FPC}
  Generics.Collections;
{$ELSE}
  System.Generics.Collections;
{$ENDIF}

type
  { Supported HTML styles }
  THtmlStyle = (hsBold, hsItalic, hsUnderline, hsStrikeOut);
  THtmlStyles = set of THtmlStyle;

  { A segment of text with a specific set of styles }
  THtmlSegment = class
  private
    FText: string;
    FStyles: THtmlStyles;
    FFontFamily: string;
    FFontSize: Single;
    FHasFontSize: Boolean;
    FColor: Integer;
    FHasColor: Boolean;
    FBackColor: Integer;
    FHasBackColor: Boolean;
    FAlign: TRpTextAlign;
  public
    constructor Create(const AText: string; AStyles: THtmlStyles;
      const AFontFamily: string = ''; AFontSize: Single = 0; AHasFontSize: Boolean = False;
      AColor: Integer = 0; AHasColor: Boolean = False;
      ABackColor: Integer = 0; AHasBackColor: Boolean = False;
      AAlign: TRpTextAlign = rtaNone);
    { A copy with another text }
    function CloneWithText(const AText: string): THtmlSegment;
    property Text: string read FText write FText;
    property Styles: THtmlStyles read FStyles write FStyles;
    property FontFamily: string read FFontFamily write FFontFamily;
    property FontSize: Single read FFontSize write FFontSize;
    property HasFontSize: Boolean read FHasFontSize write FHasFontSize;
    property Color: Integer read FColor write FColor;
    property HasColor: Boolean read FHasColor write FHasColor;
    { The color behind the text, as Color }
    property BackColor: Integer read FBackColor write FBackColor;
    property HasBackColor: Boolean read FHasBackColor write FHasBackColor;
    { The alignment of its paragraph }
    property Align: TRpTextAlign read FAlign write FAlign;
  end;

  { A list of HTML segments }
  THtmlSegmentList = class(TObjectList<THtmlSegment>)
  end;

{ Parses an HTML string into a list of segments with applied styles.
  Supports <b>, <strong>, <i>, <em>, <u>, <s>, <strike>, <del>, <br>,
  <font face="..." size="..." color="...">, <mark> and the font-family, font-size,
  color and background-color of the style of any tag, and the alignment of the
  paragraphs (text-align, align, <center>). Lists, headings, links and tables are lines of
  text: an item with its marker, a row with its cells between bars.
  Decodes basic HTML entities.
  The same rules, and the same cases to test them (tests/html_parser_test), as
  HtmlTextParser in the .NET engine and htmltext.ts in the JavaScript one. }
function ParseHtml(const AText: string; const DefaultFontFamily: string = ''): THtmlSegmentList;

{ A color of a segment as #RRGGBB }
function HtmlColorText(AColor: Integer): string;

{ A text as HTML, for it to be printed as it is }
function EncodeHtmlValue(const AText: WideString): WideString;

{ An expression written in an HTML text without the entities that an HTML editor
  puts in it (&gt; for >). One written by hand, without them, is left as it is.
  The strings can be between double quotes too, which the evaluator does not know }
function DecodeHtmlExpression(const AExpression: WideString): WideString;

{ An alignment as text-align writes it }
function HtmlAlignText(AAlign: TRpTextAlign): string;

{ Gives each line of an HTML text the alignment of its paragraph. The lines are
  measured without it: only their position changes }
procedure AlignHtmlLines(var ALines: TRpLineInfoArray; ASegments: THtmlSegmentList);

implementation

uses
  StrUtils;

{ THtmlSegment }

constructor THtmlSegment.Create(const AText: string; AStyles: THtmlStyles;
  const AFontFamily: string; AFontSize: Single; AHasFontSize: Boolean;
  AColor: Integer; AHasColor: Boolean; ABackColor: Integer; AHasBackColor: Boolean;
  AAlign: TRpTextAlign);
begin
  FText := AText;
  FStyles := AStyles;
  FFontFamily := AFontFamily;
  FFontSize := AFontSize;
  FHasFontSize := AHasFontSize;
  FColor := AColor;
  FHasColor := AHasColor;
  FBackColor := ABackColor;
  FHasBackColor := AHasBackColor;
  FAlign := AAlign;
end;

function THtmlSegment.CloneWithText(const AText: string): THtmlSegment;
begin
  Result := THtmlSegment.Create(AText, FStyles, FFontFamily, FFontSize, FHasFontSize,
    FColor, FHasColor, FBackColor, FHasBackColor, FAlign);
end;

function HtmlColorText(AColor: Integer): string;
begin
  Result := '#' + IntToHex(AColor and $FF, 2) + IntToHex((AColor shr 8) and $FF, 2) +
    IntToHex((AColor shr 16) and $FF, 2);
end;

function HtmlAlignText(AAlign: TRpTextAlign): string;
const
  Names: array[TRpTextAlign] of string = ('', 'left', 'center', 'right', 'start', 'end');
begin
  Result := Names[AAlign];
end;

procedure AlignHtmlLines(var ALines: TRpLineInfoArray; ASegments: THtmlSegmentList);
var
  i, j, SegEnd: Integer;
  Ends: array of Integer;
  Aligned: Boolean;
begin
  // The positions count the characters of the text in UTF-16, from 1
  SetLength(Ends, ASegments.Count);
  SegEnd := 0;
  Aligned := False;
  for j := 0 to ASegments.Count - 1 do
  begin
    SegEnd := SegEnd + Length(WideString(ASegments[j].Text));
    Ends[j] := SegEnd;
    Aligned := Aligned or (ASegments[j].Align <> rtaNone);
  end;
  for i := 0 to High(ALines) do
  begin
    ALines[i].Align := rtaNone;
    j := 0;
    while Aligned and (j < ASegments.Count) and (ALines[i].Position > Ends[j]) do
      Inc(j);
    if Aligned and (j < ASegments.Count) then
      ALines[i].Align := ASegments[j].Align;
  end;
end;

const
  // A non breaking space while the HTML is read: a blank that is not collapsed
  // nor trimmed. It leaves the unit as a space
  HTML_NBSP = #1;
  HTML_BULLET = {$IFDEF FPC}#$E2#$80#$A2{$ELSE}#$2022{$ENDIF};
  HTML_CELL_SEPARATOR = ' | ';

  // Lists of tags, each one between commas (see InTags)
  TAGS_VOID = ',area,base,basefont,bgsound,br,col,embed,hr,img,input,keygen,link,meta,param,source,track,wbr,';
  TAGS_RAWTEXT = ',script,style,xmp,iframe,noembed,noframes,noscript,title,textarea,';
  // A format that is open again after the block where it was not closed
  TAGS_FORMATTING = ',a,b,big,code,em,font,i,nobr,s,small,strike,strong,tt,u,';
  TAGS_CLOSE_P = ',address,article,aside,blockquote,center,details,dialog,dir,div,dl,fieldset,figcaption,figure,' +
    'footer,form,h1,h2,h3,h4,h5,h6,header,hgroup,hr,listing,main,menu,nav,ol,p,plaintext,pre,section,summary,ul,xmp,';
  TAGS_HEADING = ',h1,h2,h3,h4,h5,h6,';
  TAGS_SCOPE = ',applet,caption,html,table,td,th,marquee,object,template,';
  TAGS_SECTION = ',tbody,thead,tfoot,';
  TAGS_INLINE = ',b,strong,i,em,u,s,del,strike,span,font,br,';
  TAGS_BLOCK = ',address,article,aside,blockquote,center,dd,details,dl,dt,fieldset,figcaption,figure,footer,form,' +
    'header,legend,li,main,nav,pre,section,summary,';
  // Their content is not text of the document
  TAGS_DISCARDED = ',audio,button,canvas,hr,iframe,img,input,math,noscript,object,script,select,style,svg,' +
    'template,textarea,title,video,';
  // Not a font: the text keeps the one it had
  GENERIC_FONTS = ',serif,sans-serif,monospace,cursive,fantasy,system-ui,inherit,initial,unset,';

  // Sizes in points of h1 to h6
  HEADING_SIZES: array[1..6] of string = ('18', '16', '14', '12', '11', '10');

type
  THtmlColorName = record
    Name: string;
    RGB: Integer;
  end;

const
  // The named colors of CSS
  HTML_COLORS: array[0..140] of THtmlColorName = (
    (Name: 'aliceblue'; RGB: $F0F8FF), (Name: 'antiquewhite'; RGB: $FAEBD7), (Name: 'aqua'; RGB: $00FFFF),
    (Name: 'aquamarine'; RGB: $7FFFD4), (Name: 'azure'; RGB: $F0FFFF), (Name: 'beige'; RGB: $F5F5DC),
    (Name: 'bisque'; RGB: $FFE4C4), (Name: 'black'; RGB: $000000), (Name: 'blanchedalmond'; RGB: $FFEBCD),
    (Name: 'blue'; RGB: $0000FF), (Name: 'blueviolet'; RGB: $8A2BE2), (Name: 'brown'; RGB: $A52A2A),
    (Name: 'burlywood'; RGB: $DEB887), (Name: 'cadetblue'; RGB: $5F9EA0), (Name: 'chartreuse'; RGB: $7FFF00),
    (Name: 'chocolate'; RGB: $D2691E), (Name: 'coral'; RGB: $FF7F50), (Name: 'cornflowerblue'; RGB: $6495ED),
    (Name: 'cornsilk'; RGB: $FFF8DC), (Name: 'crimson'; RGB: $DC143C), (Name: 'cyan'; RGB: $00FFFF),
    (Name: 'darkblue'; RGB: $00008B), (Name: 'darkcyan'; RGB: $008B8B), (Name: 'darkgoldenrod'; RGB: $B8860B),
    (Name: 'darkgray'; RGB: $A9A9A9), (Name: 'darkgreen'; RGB: $006400), (Name: 'darkkhaki'; RGB: $BDB76B),
    (Name: 'darkmagenta'; RGB: $8B008B), (Name: 'darkolivegreen'; RGB: $556B2F), (Name: 'darkorange'; RGB: $FF8C00),
    (Name: 'darkorchid'; RGB: $9932CC), (Name: 'darkred'; RGB: $8B0000), (Name: 'darksalmon'; RGB: $E9967A),
    (Name: 'darkseagreen'; RGB: $8FBC8F), (Name: 'darkslateblue'; RGB: $483D8B), (Name: 'darkslategray'; RGB: $2F4F4F),
    (Name: 'darkturquoise'; RGB: $00CED1), (Name: 'darkviolet'; RGB: $9400D3), (Name: 'deeppink'; RGB: $FF1493),
    (Name: 'deepskyblue'; RGB: $00BFFF), (Name: 'dimgray'; RGB: $696969), (Name: 'dodgerblue'; RGB: $1E90FF),
    (Name: 'firebrick'; RGB: $B22222), (Name: 'floralwhite'; RGB: $FFFAF0), (Name: 'forestgreen'; RGB: $228B22),
    (Name: 'fuchsia'; RGB: $FF00FF), (Name: 'gainsboro'; RGB: $DCDCDC), (Name: 'ghostwhite'; RGB: $F8F8FF),
    (Name: 'gold'; RGB: $FFD700), (Name: 'goldenrod'; RGB: $DAA520), (Name: 'gray'; RGB: $808080),
    (Name: 'green'; RGB: $008000), (Name: 'greenyellow'; RGB: $ADFF2F), (Name: 'honeydew'; RGB: $F0FFF0),
    (Name: 'hotpink'; RGB: $FF69B4), (Name: 'indianred'; RGB: $CD5C5C), (Name: 'indigo'; RGB: $4B0082),
    (Name: 'ivory'; RGB: $FFFFF0), (Name: 'khaki'; RGB: $F0E68C), (Name: 'lavender'; RGB: $E6E6FA),
    (Name: 'lavenderblush'; RGB: $FFF0F5), (Name: 'lawngreen'; RGB: $7CFC00), (Name: 'lemonchiffon'; RGB: $FFFACD),
    (Name: 'lightblue'; RGB: $ADD8E6), (Name: 'lightcoral'; RGB: $F08080), (Name: 'lightcyan'; RGB: $E0FFFF),
    (Name: 'lightgoldenrodyellow'; RGB: $FAFAD2), (Name: 'lightgray'; RGB: $D3D3D3), (Name: 'lightgreen'; RGB: $90EE90),
    (Name: 'lightpink'; RGB: $FFB6C1), (Name: 'lightsalmon'; RGB: $FFA07A), (Name: 'lightseagreen'; RGB: $20B2AA),
    (Name: 'lightskyblue'; RGB: $87CEFA), (Name: 'lightslategray'; RGB: $778899), (Name: 'lightsteelblue'; RGB: $B0C4DE),
    (Name: 'lightyellow'; RGB: $FFFFE0), (Name: 'lime'; RGB: $00FF00), (Name: 'limegreen'; RGB: $32CD32),
    (Name: 'linen'; RGB: $FAF0E6), (Name: 'magenta'; RGB: $FF00FF), (Name: 'maroon'; RGB: $800000),
    (Name: 'mediumaquamarine'; RGB: $66CDAA), (Name: 'mediumblue'; RGB: $0000CD), (Name: 'mediumorchid'; RGB: $BA55D3),
    (Name: 'mediumpurple'; RGB: $9370DB), (Name: 'mediumseagreen'; RGB: $3CB371), (Name: 'mediumslateblue'; RGB: $7B68EE),
    (Name: 'mediumspringgreen'; RGB: $00FA9A), (Name: 'mediumturquoise'; RGB: $48D1CC), (Name: 'mediumvioletred'; RGB: $C71585),
    (Name: 'midnightblue'; RGB: $191970), (Name: 'mintcream'; RGB: $F5FFFA), (Name: 'mistyrose'; RGB: $FFE4E1),
    (Name: 'moccasin'; RGB: $FFE4B5), (Name: 'navajowhite'; RGB: $FFDEAD), (Name: 'navy'; RGB: $000080),
    (Name: 'oldlace'; RGB: $FDF5E6), (Name: 'olive'; RGB: $808000), (Name: 'olivedrab'; RGB: $6B8E23),
    (Name: 'orange'; RGB: $FFA500), (Name: 'orangered'; RGB: $FF4500), (Name: 'orchid'; RGB: $DA70D6),
    (Name: 'palegoldenrod'; RGB: $EEE8AA), (Name: 'palegreen'; RGB: $98FB98), (Name: 'paleturquoise'; RGB: $AFEEEE),
    (Name: 'palevioletred'; RGB: $DB7093), (Name: 'papayawhip'; RGB: $FFEFD5), (Name: 'peachpuff'; RGB: $FFDAB9),
    (Name: 'peru'; RGB: $CD853F), (Name: 'pink'; RGB: $FFC0CB), (Name: 'plum'; RGB: $DDA0DD),
    (Name: 'powderblue'; RGB: $B0E0E6), (Name: 'purple'; RGB: $800080), (Name: 'rebeccapurple'; RGB: $663399),
    (Name: 'red'; RGB: $FF0000), (Name: 'rosybrown'; RGB: $BC8F8F), (Name: 'royalblue'; RGB: $4169E1),
    (Name: 'saddlebrown'; RGB: $8B4513), (Name: 'salmon'; RGB: $FA8072), (Name: 'sandybrown'; RGB: $F4A460),
    (Name: 'seagreen'; RGB: $2E8B57), (Name: 'seashell'; RGB: $FFF5EE), (Name: 'sienna'; RGB: $A0522D),
    (Name: 'silver'; RGB: $C0C0C0), (Name: 'skyblue'; RGB: $87CEEB), (Name: 'slateblue'; RGB: $6A5ACD),
    (Name: 'slategray'; RGB: $708090), (Name: 'snow'; RGB: $FFFAFA), (Name: 'springgreen'; RGB: $00FF7F),
    (Name: 'steelblue'; RGB: $4682B4), (Name: 'tan'; RGB: $D2B48C), (Name: 'teal'; RGB: $008080),
    (Name: 'thistle'; RGB: $D8BFD8), (Name: 'tomato'; RGB: $FF6347), (Name: 'turquoise'; RGB: $40E0D0),
    (Name: 'violet'; RGB: $EE82EE), (Name: 'wheat'; RGB: $F5DEB3), (Name: 'white'; RGB: $FFFFFF),
    (Name: 'whitesmoke'; RGB: $F5F5F5), (Name: 'yellow'; RGB: $FFFF00), (Name: 'yellowgreen'; RGB: $9ACD32));

  // The named entities of HTML 4, and apos
  HTML_ENTITIES = ',quot=34,amp=38,apos=39,lt=60,gt=62,nbsp=160,iexcl=161,cent=162,pound=163,curren=164,yen=165,' +
    'brvbar=166,sect=167,uml=168,copy=169,ordf=170,laquo=171,not=172,shy=173,reg=174,macr=175,' +
    'deg=176,plusmn=177,sup2=178,sup3=179,acute=180,micro=181,para=182,middot=183,cedil=184,sup1=185,' +
    'ordm=186,raquo=187,frac14=188,frac12=189,frac34=190,iquest=191,Agrave=192,Aacute=193,Acirc=194,' +
    'Atilde=195,Auml=196,Aring=197,AElig=198,Ccedil=199,Egrave=200,Eacute=201,Ecirc=202,Euml=203,' +
    'Igrave=204,Iacute=205,Icirc=206,Iuml=207,ETH=208,Ntilde=209,Ograve=210,Oacute=211,Ocirc=212,' +
    'Otilde=213,Ouml=214,times=215,Oslash=216,Ugrave=217,Uacute=218,Ucirc=219,Uuml=220,Yacute=221,' +
    'THORN=222,szlig=223,agrave=224,aacute=225,acirc=226,atilde=227,auml=228,aring=229,aelig=230,' +
    'ccedil=231,egrave=232,eacute=233,ecirc=234,euml=235,igrave=236,iacute=237,icirc=238,iuml=239,' +
    'eth=240,ntilde=241,ograve=242,oacute=243,ocirc=244,otilde=245,ouml=246,divide=247,oslash=248,' +
    'ugrave=249,uacute=250,ucirc=251,uuml=252,yacute=253,thorn=254,yuml=255,OElig=338,oelig=339,' +
    'Scaron=352,scaron=353,Yuml=376,fnof=402,circ=710,tilde=732,Alpha=913,Beta=914,Gamma=915,' +
    'Delta=916,Epsilon=917,Zeta=918,Eta=919,Theta=920,Iota=921,Kappa=922,Lambda=923,Mu=924,Nu=925,' +
    'Xi=926,Omicron=927,Pi=928,Rho=929,Sigma=931,Tau=932,Upsilon=933,Phi=934,Chi=935,Psi=936,' +
    'Omega=937,alpha=945,beta=946,gamma=947,delta=948,epsilon=949,zeta=950,eta=951,theta=952,' +
    'iota=953,kappa=954,lambda=955,mu=956,nu=957,xi=958,omicron=959,pi=960,rho=961,sigmaf=962,' +
    'sigma=963,tau=964,upsilon=965,phi=966,chi=967,psi=968,omega=969,thetasym=977,upsih=978,piv=982,' +
    'ensp=8194,emsp=8195,thinsp=8201,zwnj=8204,zwj=8205,lrm=8206,rlm=8207,ndash=8211,mdash=8212,' +
    'lsquo=8216,rsquo=8217,sbquo=8218,ldquo=8220,rdquo=8221,bdquo=8222,dagger=8224,Dagger=8225,' +
    'bull=8226,hellip=8230,permil=8240,prime=8242,Prime=8243,lsaquo=8249,rsaquo=8250,oline=8254,' +
    'frasl=8260,euro=8364,image=8465,weierp=8472,real=8476,trade=8482,alefsym=8501,larr=8592,' +
    'uarr=8593,rarr=8594,darr=8595,harr=8596,crarr=8629,lArr=8656,uArr=8657,rArr=8658,dArr=8659,' +
    'hArr=8660,forall=8704,part=8706,exist=8707,empty=8709,nabla=8711,isin=8712,notin=8713,ni=8715,' +
    'prod=8719,sum=8721,minus=8722,lowast=8727,radic=8730,prop=8733,infin=8734,ang=8736,and=8743,' +
    'or=8744,cap=8745,cup=8746,int=8747,there4=8756,sim=8764,cong=8773,asymp=8776,ne=8800,equiv=8801,' +
    'le=8804,ge=8805,sub=8834,sup=8835,nsub=8836,sube=8838,supe=8839,oplus=8853,otimes=8855,' +
    'perp=8869,sdot=8901,lceil=8968,rceil=8969,lfloor=8970,rfloor=8971,lang=9001,rang=9002,loz=9674,' +
    'spades=9824,clubs=9827,hearts=9829,diams=9830,';

function InTags(const Name, Tags: string): Boolean;
begin
  Result := Pos(',' + Name + ',', Tags) > 0;
end;

function IsBlankChar(C: Char): Boolean;
begin
  Result := (C = ' ') or (C = #9) or (C = #10) or (C = #13);
end;

{ Helper: Decode basic HTML entities }
function DecodeHtml(const S: string): string;
begin
  Result := S;
  if Pos('&', S) = 0 then
    Exit;
  Result := StringReplace(Result, '&nbsp;', HTML_NBSP, [rfReplaceAll]);
  Result := StringReplace(Result, '&lt;', '<', [rfReplaceAll]);
  Result := StringReplace(Result, '&gt;', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '&quot;', '"', [rfReplaceAll]);
  Result := StringReplace(Result, '&#39;', '''', [rfReplaceAll]);
  // The last one: the text of "&amp;quot;" is "&quot;", not a quote
  Result := StringReplace(Result, '&amp;', '&', [rfReplaceAll]);
end;

function EncodeHtmlValue(const AText: WideString): WideString;
var
  i: Integer;
begin
  // The same characters in every engine, and no others
  Result := '';
  for i := 1 to Length(AText) do
    case AText[i] of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': Result := Result + '&quot;';
      '''': Result := Result + '&#39;';
    else
      Result := Result + AText[i];
    end;
end;

{ The character of an entity, 0 when it is not known. A non breaking space is the
  blank that the editor does not want to lose }
function EntityCode(const AName: string): Integer;
var
  p: Integer;
begin
  if Copy(AName, 1, 1) = '#' then
  begin
    if LowerCase(Copy(AName, 2, 1)) = 'x' then
      Result := StrToIntDef('$' + Copy(AName, 3, 8), 0)
    else
      Result := StrToIntDef(Copy(AName, 2, 8), 0);
  end
  else
  begin
    Result := 0;
    p := Pos(',' + AName + '=', HTML_ENTITIES);
    if (AName <> '') and (p > 0) then
    begin
      p := p + Length(AName) + 2;
      while HTML_ENTITIES[p] <> ',' do
      begin
        Result := Result * 10 + Ord(HTML_ENTITIES[p]) - Ord('0');
        Inc(p);
      end;
    end;
  end;
  if (Result < 0) or (Result > $10FFFF) or ((Result >= $D800) and (Result <= $DFFF)) then
    Result := 0;
  if Result = $A0 then
    Result := 32;
end;

function DecodeHtmlExpression(const AExpression: WideString): WideString;
var
  i, p, Code: Integer;
  S: WideString;
  Quote: WideChar;
  IsQuote: Boolean;
begin
  S := '';
  i := 1;
  while i <= Length(AExpression) do
  begin
    Code := 0;
    p := i + 1;
    if AExpression[i] = '&' then
    begin
      while (p <= Length(AExpression)) and (p < i + 12) and (AExpression[p] <> ';') do
        Inc(p);
      if (p <= Length(AExpression)) and (AExpression[p] = ';') then
        Code := EntityCode(string(Copy(AExpression, i + 1, p - i - 1)));
    end;
    if Code = 0 then
    begin
      S := S + AExpression[i];
      Inc(i);
    end
    else
    begin
      if Code > $FFFF then
        S := S + WideChar($D7C0 + (Code shr 10)) + WideChar($DC00 + (Code and $3FF))
      else
        S := S + WideChar(Code);
      i := p + 1;
    end;
  end;

  Result := '';
  Quote := #0;
  for i := 1 to Length(S) do
  begin
    if Quote = #0 then
      IsQuote := (S[i] = '''') or (S[i] = '"')
    else
      IsQuote := S[i] = Quote;
    if IsQuote then
    begin
      if Quote = #0 then
        Quote := S[i]
      else
        Quote := #0;
      Result := Result + '''';
    end
    else
    begin
      // An apostrophe inside double quotes
      if S[i] = '''' then
        Result := Result + '''';
      Result := Result + S[i];
    end;
  end;
end;

{ The part of S from Index to the next Delimiter, and Index after it }
function NextPart(const S: string; Delimiter: Char; var Index: Integer): string;
var
  p: Integer;
begin
  p := Index;
  while (p <= Length(S)) and (S[p] <> Delimiter) do
    Inc(p);
  Result := Copy(S, Index, p - Index);
  Index := p + 1;
end;

{ S without the characters of Chars at both ends }
function TrimChars(const S, Chars: string): string;
var
  i, j: Integer;
begin
  i := 1;
  j := Length(S);
  while (i <= j) and (Pos(S[i], Chars) > 0) do
    Inc(i);
  while (j >= i) and (Pos(S[j], Chars) > 0) do
    Dec(j);
  Result := Copy(S, i, j - i + 1);
end;

{ BGR integer (matches TColor/Win32) }
function RGBToBGR(R, G, B: Double): Integer;

  function Channel(Value: Double): Integer;
  begin
    if Value <= 0 then
      Result := 0
    else
    if Value >= 255 then
      Result := 255
    else
      Result := Round(Value);
  end;

begin
  Result := Channel(R) or (Channel(G) shl 8) or (Channel(B) shl 16);
end;

{ The arguments of rgb(), rgba(), hsl() and hsla() }
function ParseColorFunction(IsHsl: Boolean; const Arguments: string; out AColor: Integer): Boolean;
var
  Values: array[0..3] of Double;
  Count, Index, Code: Integer;
  Part, Args: string;
  Percent: Boolean;
  Value, Amplitude: Double;

  function HslChannel(Offset: Double): Double;
  var
    k, m: Double;
  begin
    k := Offset + Values[0] / 30;
    k := k - 12 * Int(k / 12);
    if k < 0 then
      k := k + 12;
    m := k - 3;
    if 9 - k < m then
      m := 9 - k;
    if m > 1 then
      m := 1;
    if m < -1 then
      m := -1;
    Result := 255 * (Values[2] - Amplitude * m);
  end;

begin
  Result := False;
  AColor := 0;
  Count := 0;
  Args := StringReplace(StringReplace(Arguments, ',', ' ', [rfReplaceAll]), '/', ' ', [rfReplaceAll]);
  Index := 1;
  while Index <= Length(Args) do
  begin
    Part := NextPart(Args, ' ', Index);
    if Part = '' then
      Continue;
    Percent := Part[Length(Part)] = '%';
    if Percent then
      Part := TrimChars(Part, '%')
    else
      Part := StringReplace(Part, 'deg', '', [rfReplaceAll]);
    Val(Part, Value, Code);
    if (Part = '') or (Code <> 0) or (Count > 3) then
      Exit;
    // Only the red, green and blue of rgb go from 0 to 255: not the opacity,
    // nor hsl
    if Percent then
      if IsHsl or (Count = 3) then
        Value := Value / 100
      else
        Value := Value * 255 / 100;
    Values[Count] := Value;
    Inc(Count);
  end;
  // The fourth value is the opacity: a transparent color is no color
  if (Count < 3) or ((Count = 4) and (Values[3] <= 0)) then
    Exit;
  if IsHsl then
  begin
    Amplitude := Values[2];
    if 1 - Values[2] < Amplitude then
      Amplitude := 1 - Values[2];
    Amplitude := Amplitude * Values[1];
    AColor := RGBToBGR(HslChannel(0), HslChannel(8), HslChannel(4));
  end
  else
    AColor := RGBToBGR(Values[0], Values[1], Values[2]);
  Result := True;
end;

{ A color of CSS or of the font element: #RGB, #RRGGBB, a name or a function }
function ParseColor(const AValue: string; out AColor: Integer): Boolean;
var
  S: string;
  i, RGB, p: Integer;
begin
  Result := False;
  AColor := 0;
  S := LowerCase(Trim(AValue));
  if S = '' then
    Exit;
  if S[1] = '#' then
  begin
    Delete(S, 1, 1);
    if (Length(S) = 3) or (Length(S) = 4) then
      S := S[1] + S[1] + S[2] + S[2] + S[3] + S[3];
    if (Length(S) <> 6) and (Length(S) <> 8) then
      Exit;
    RGB := StrToIntDef('$' + Copy(S, 1, 6), -1);
  end
  else
  begin
    p := Pos('(', S);
    if p > 0 then
    begin
      if S[Length(S)] = ')' then
        if (Copy(S, 1, p - 1) = 'rgb') or (Copy(S, 1, p - 1) = 'rgba') then
          Result := ParseColorFunction(False, Copy(S, p + 1, Length(S) - p - 1), AColor)
        else
        if (Copy(S, 1, p - 1) = 'hsl') or (Copy(S, 1, p - 1) = 'hsla') then
          Result := ParseColorFunction(True, Copy(S, p + 1, Length(S) - p - 1), AColor);
      Exit;
    end;
    S := StringReplace(S, 'grey', 'gray', [rfReplaceAll]);
    RGB := -1;
    for i := Low(HTML_COLORS) to High(HTML_COLORS) do
      if HTML_COLORS[i].Name = S then
      begin
        RGB := HTML_COLORS[i].RGB;
        Break;
      end;
  end;
  if RGB < 0 then
    Exit;
  AColor := RGBToBGR(RGB shr 16, (RGB shr 8) and $FF, RGB and $FF);
  Result := True;
end;

{ The color of background or background-color. A transparent one, an image or a
  value that is not known say nothing: the text keeps the one of its container }
function ParseBackground(const AValue: string; out AColor: Integer): Boolean;

  function ParseOpaque(const S: string): Boolean;
  begin
    // #RGBA and #RRGGBBAA with no opacity
    Result := not ((Copy(S, 1, 1) = '#') and
      (((Length(S) = 5) and (S[5] = '0')) or ((Length(S) = 9) and (Copy(S, 8, 2) = '00')))) and
      ParseColor(S, AColor);
  end;

var
  P, First: Integer;
begin
  Result := ParseOpaque(AValue);
  // The parts of the value of background: colors, images, positions...
  P := 1;
  while (not Result) and (P <= Length(AValue)) do
  begin
    while (P <= Length(AValue)) and IsBlankChar(AValue[P]) do
      Inc(P);
    First := P;
    while (P <= Length(AValue)) and not IsBlankChar(AValue[P]) and (AValue[P] <> '(') do
      Inc(P);
    if (P <= Length(AValue)) and (AValue[P] = '(') then
    begin
      while (P <= Length(AValue)) and (AValue[P] <> ')') do
        Inc(P);
      Inc(P);
    end;
    Result := (P > First) and ParseOpaque(Copy(AValue, First, P - First));
  end;
end;

{ A value of text-align. The HTML texts are not justified: justify is left }
function ParseTextAlign(const AValue: string): TRpTextAlign;
var
  S: string;
begin
  S := LowerCase(Trim(AValue));
  if S = 'justify' then
    S := 'left';
  Result := High(TRpTextAlign);
  while (Result > rtaNone) and (S <> HtmlAlignText(Result)) do
    Dec(Result);
end;

{ A font-size in points. A pixel is a point, as it has always been in the
  reports. A size relative to the one of the item (em, %) is not known here:
  the text keeps its size }
function ParseFontSize(const AValue: string): Single;
const
  // For the usual medium size of 16 pixels
  Keywords: array[0..6] of string = ('xx-small', 'x-small', 'small', 'medium', 'large', 'x-large', 'xx-large');
  Sizes: array[0..6] of Single = (6.75, 7.5, 9.75, 12, 13.5, 18, 24);
var
  S, LUnit: string;
  i, Code: Integer;
  Value: Double;
begin
  Result := 0;
  S := LowerCase(TrimChars(Trim(AValue), ''''));
  for i := Low(Keywords) to High(Keywords) do
    if S = Keywords[i] then
    begin
      Result := Sizes[i];
      Exit;
    end;
  LUnit := Copy(S, Length(S) - 1, 2);
  if (LUnit = 'pt') or (LUnit = 'px') then
    S := Trim(Copy(S, 1, Length(S) - 2));
  if (S = '') or not (((S[1] >= '0') and (S[1] <= '9')) or (S[1] = '.')) then
    Exit;
  Val(S, Value, Code);
  if Code = 0 then
    Result := Value;
end;

{ The first family of a list that is a font }
function ParseFontFamily(const AValue: string): string;
var
  Index: Integer;
begin
  Index := 1;
  while Index <= Length(AValue) do
  begin
    Result := TrimChars(NextPart(AValue, ',', Index), ' "''');
    if (Result <> '') and not InTags(LowerCase(Result), GENERIC_FONTS) then
      Exit;
  end;
  Result := '';
end;

{ The size attribute of <font size="N">, 1 to 7 or points, in points }
function ParseLegacyFontSize(const AValue: string): Single;
const
  Sizes: array[1..7] of Integer = (8, 10, 12, 14, 18, 24, 36);
var
  p, Size: Integer;
begin
  p := 1;
  while (p <= Length(AValue)) and (AValue[p] >= '0') and (AValue[p] <= '9') do
    Inc(p);
  Size := StrToIntDef(Copy(AValue, 1, p - 1), 0);
  // The 'pt' suffix means a literal point size, not a legacy HTML size
  if (Size in [1..7]) and (LowerCase(Copy(AValue, p, 2)) <> 'pt') then
    Size := Sizes[Size];
  Result := Size;
end;

type
  THtmlFormat = record
    Styles: THtmlStyles;
    FontFamily: string;
    FontSize: Single;
    HasFontSize: Boolean;
    Color: Integer;
    HasColor: Boolean;
    BackColor: Integer;
    HasBackColor: Boolean;
    Align: TRpTextAlign;
  end;

  THtmlNode = class;
  THtmlNodes = TList<THtmlNode>;

  { An element of the HTML, or a text when it has no name. The document owns
    the nodes, which move from one parent to another }
  THtmlNode = class
  public
    Name: string;
    Text: string;
    Style, Face, Size, Color, Start, Align: string;
    Parent: THtmlNode;
    Children: THtmlNodes;
    // A line made from a list, a table, a heading... and if it comes from one
    // of the first two
    IsNewLine: Boolean;
    IsListOrTableLine: Boolean;
    constructor Create(const AName: string);
    destructor Destroy; override;
    procedure Add(ANode: THtmlNode);
    procedure MoveChildrenTo(ATarget: THtmlNode);
    function IsText: Boolean;
    function IsList: Boolean;
    function IsLine: Boolean;
    function ContainsBreak: Boolean;
    function IsBlank: Boolean;
    function HasText: Boolean;
    procedure GetTexts(AList: THtmlNodes);
    procedure InheritStyle(const AStyle: string);
    procedure NormalizeAlign;
  end;

  { Reads the HTML as browsers do and writes it as lines of text. A segment
    only knows about text and its format, not about columns or margins, so an
    item of a list is a line with its marker and a row of a table is a line
    with its cells one after another (HtmlBlockRewriter in the .NET engine,
    htmlblocks.ts in the JavaScript one) }
  THtmlDocument = class
  private
    FNodes: TObjectList<THtmlNode>;
    FStack: THtmlNodes;
    // The formats not closed yet, nil for each cell of a table around them
    FFormats: THtmlNodes;
    FBody: THtmlNode;
    function NewNode(const AName: string; const AStyle: string = ''): THtmlNode;
    function NewText(const AText: string): THtmlNode;
    function CloneNode(ANode: THtmlNode): THtmlNode;
    function Current: THtmlNode;
    function InScope(const AName: string): Boolean;
    procedure Push(ANode: THtmlNode);
    procedure PopTo(const AName: string);
    procedure CloseParagraph;
    procedure CloseItem(const ANames: string);
    procedure ClearCellFormats;
    procedure ReopenFormats;
    procedure CloseFormat(const AName: string);
    procedure AddText(const AText: string);
    procedure StartTag(ANode: THtmlNode);
    procedure EndTag(const AName: string);
    procedure ReadAttributes(ANode: THtmlNode; const S: string; var P: Integer);
    function MovedChildren(ASource: THtmlNode; const AName, AStyle: string): THtmlNode;
    procedure WrapChildren(ANode: THtmlNode; const AName: string);
    procedure RewriteChildren(AParent: THtmlNode; ALevel: Integer);
    procedure RewriteElement(ANode: THtmlNode; ALevel: Integer);
    procedure GetListLines(AList: THtmlNode; ALevel: Integer; ALines: THtmlNodes);
    procedure GetRows(AParent, ATable: THtmlNode; ARows: THtmlNodes);
    procedure GetTableLines(ATable: THtmlNode; ALevel: Integer; ALines: THtmlNodes);
    function GetCellText(ACell: THtmlNode): THtmlNode;
    procedure SplitIntoLines(ABlock: THtmlNode; ALines: THtmlNodes);
    procedure ReplaceNode(ANode: THtmlNode; ANodes: THtmlNodes);
    procedure ReplaceWithLines(ANode: THtmlNode; ALines: THtmlNodes);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Read(const S: string);
    procedure RewriteBlocks;
    property Body: THtmlNode read FBody;
  end;

{ THtmlNode }

constructor THtmlNode.Create(const AName: string);
begin
  inherited Create;
  Name := AName;
  Children := THtmlNodes.Create;
end;

destructor THtmlNode.Destroy;
begin
  Children.Free;
  inherited Destroy;
end;

procedure THtmlNode.Add(ANode: THtmlNode);
begin
  ANode.Parent := Self;
  Children.Add(ANode);
end;

procedure THtmlNode.MoveChildrenTo(ATarget: THtmlNode);
var
  i: Integer;
begin
  for i := 0 to Children.Count - 1 do
    ATarget.Add(Children[i]);
  Children.Clear;
end;

function THtmlNode.IsText: Boolean;
begin
  Result := Name = '';
end;

function THtmlNode.IsList: Boolean;
begin
  Result := (Name = 'ul') or (Name = 'ol');
end;

function THtmlNode.IsLine: Boolean;
begin
  Result := (Name = 'p') or (Name = 'div');
end;

function THtmlNode.ContainsBreak: Boolean;
var
  i: Integer;
begin
  Result := Name = 'br';
  i := 0;
  while (not Result) and (i < Children.Count) do
  begin
    Result := Children[i].ContainsBreak;
    Inc(i);
  end;
end;

function THtmlNode.IsBlank: Boolean;
var
  i: Integer;
begin
  Result := Name <> 'br';
  i := 1;
  while Result and (i <= Length(Text)) do
  begin
    Result := IsBlankChar(Text[i]);
    Inc(i);
  end;
  i := 0;
  while Result and (i < Children.Count) do
  begin
    Result := Children[i].IsBlank;
    Inc(i);
  end;
end;

function THtmlNode.HasText: Boolean;
var
  i: Integer;
begin
  // Trim takes HTML_NBSP too
  Result := Trim(Text) <> '';
  i := 0;
  while (not Result) and (i < Children.Count) do
  begin
    Result := Children[i].HasText;
    Inc(i);
  end;
end;

procedure THtmlNode.GetTexts(AList: THtmlNodes);
var
  i: Integer;
begin
  if IsText then
    AList.Add(Self);
  for i := 0 to Children.Count - 1 do
    Children[i].GetTexts(AList);
end;

procedure THtmlNode.InheritStyle(const AStyle: string);
begin
  // The style of the container goes first: the last declaration that says
  // something is the one in force (see ApplyFormat)
  if AStyle <> '' then
    Style := AStyle + ';' + Style;
end;

// Only the blocks have an alignment, and it goes in the style for their lines to
// inherit it. Not the parts of a table: a row is one line, without columns
procedure THtmlNode.NormalizeAlign;
var
  Index, p, i: Integer;
  Declaration, Value, Rest: string;
  LAlign, LValue: TRpTextAlign;
begin
  LAlign := rtaNone;
  if Pos('text-align', LowerCase(Style)) > 0 then
  begin
    Rest := '';
    Index := 1;
    while Index <= Length(Style) do
    begin
      Declaration := NextPart(Style, ';', Index);
      p := Pos(':', Declaration);
      if LowerCase(Trim(Copy(Declaration, 1, p - 1))) <> 'text-align' then
        Rest := Rest + Declaration + ';'
      else
      begin
        // The last declaration with a known value is the one in force
        Value := Copy(Declaration, p + 1, Length(Declaration));
        p := Pos('!', Value);
        if p > 0 then
          Value := Copy(Value, 1, p - 1);
        LValue := ParseTextAlign(Value);
        if LValue <> rtaNone then
          LAlign := LValue;
      end;
    end;
    Style := Rest;
  end;
  if LAlign = rtaNone then
    LAlign := ParseTextAlign(Align);
  if (LAlign = rtaNone) and (Name = 'center') then
    LAlign := rtaCenter;
  if (LAlign <> rtaNone) and (IsLine or IsList or InTags(Name, TAGS_HEADING + TAGS_BLOCK)) then
    Style := Style + ';text-align:' + HtmlAlignText(LAlign);
  for i := 0 to Children.Count - 1 do
    Children[i].NormalizeAlign;
end;

{ THtmlDocument }

constructor THtmlDocument.Create;
begin
  inherited Create;
  FNodes := TObjectList<THtmlNode>.Create(True);
  FStack := THtmlNodes.Create;
  FFormats := THtmlNodes.Create;
  FBody := NewNode('body');
  FStack.Add(FBody);
end;

destructor THtmlDocument.Destroy;
begin
  FFormats.Free;
  FStack.Free;
  FNodes.Free;
  inherited Destroy;
end;

function THtmlDocument.NewNode(const AName: string; const AStyle: string): THtmlNode;
begin
  Result := THtmlNode.Create(AName);
  FNodes.Add(Result);
  Result.Style := AStyle;
end;

function THtmlDocument.NewText(const AText: string): THtmlNode;
begin
  Result := NewNode('');
  Result.Text := AText;
end;

function THtmlDocument.CloneNode(ANode: THtmlNode): THtmlNode;
begin
  Result := NewNode(ANode.Name, ANode.Style);
  Result.Face := ANode.Face;
  Result.Size := ANode.Size;
  Result.Color := ANode.Color;
  Result.Start := ANode.Start;
end;

function THtmlDocument.Current: THtmlNode;
begin
  Result := FStack[FStack.Count - 1];
end;

function THtmlDocument.InScope(const AName: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := FStack.Count - 1 downto 1 do
  begin
    Result := FStack[i].Name = AName;
    if Result or InTags(FStack[i].Name, TAGS_SCOPE) then
      Exit;
  end;
end;

procedure THtmlDocument.Push(ANode: THtmlNode);
begin
  Current.Add(ANode);
  if not InTags(ANode.Name, TAGS_VOID) then
    FStack.Add(ANode);
end;

procedure THtmlDocument.PopTo(const AName: string);
var
  LName: string;
begin
  repeat
    LName := Current.Name;
    if (LName = 'td') or (LName = 'th') or (LName = 'caption') then
      ClearCellFormats;
    FStack.Delete(FStack.Count - 1);
  until (LName = AName) or (FStack.Count = 1);
end;

procedure THtmlDocument.CloseParagraph;
begin
  if InScope('p') then
    PopTo('p');
end;

// The item of a list that ends when another one starts
procedure THtmlDocument.CloseItem(const ANames: string);
var
  i: Integer;
begin
  for i := FStack.Count - 1 downto 1 do
  begin
    if InTags(FStack[i].Name, ANames) then
    begin
      PopTo(FStack[i].Name);
      Break;
    end;
    if FStack[i].IsList or InTags(FStack[i].Name, TAGS_SCOPE) then
      Break;
  end;
  CloseParagraph;
end;

procedure THtmlDocument.ClearCellFormats;
var
  Last: THtmlNode;
begin
  while FFormats.Count > 0 do
  begin
    Last := FFormats[FFormats.Count - 1];
    FFormats.Delete(FFormats.Count - 1);
    if Last = nil then
      Break;
  end;
end;

// Opens again the formats that a block closed: <p><b>a</p><p>b</p>
procedure THtmlDocument.ReopenFormats;
var
  i, First: Integer;
begin
  First := FFormats.Count;
  while (First > 0) and (FFormats[First - 1] <> nil) and (FStack.IndexOf(FFormats[First - 1]) < 0) do
    Dec(First);
  for i := First to FFormats.Count - 1 do
  begin
    FFormats[i] := CloneNode(FFormats[i]);
    Push(FFormats[i]);
  end;
end;

// Closes a format, also when it is not the last one that was open:
// <b><i>a</b>b</i>, or <b>a<p>b</b>c</p>
procedure THtmlDocument.CloseFormat(const AName: string);
var
  Index, Position, BlockPosition, i: Integer;
  Format, Block, Copied: THtmlNode;
begin
  Index := FFormats.Count - 1;
  while (Index >= 0) and (FFormats[Index] <> nil) and (FFormats[Index].Name <> AName) do
    Dec(Index);
  if (Index < 0) or (FFormats[Index] = nil) then
    Exit;
  Format := FFormats[Index];
  FFormats.Delete(Index);
  Position := FStack.IndexOf(Format);
  if Position < 0 then
    Exit;
  BlockPosition := -1;
  for i := FStack.Count - 1 downto Position + 1 do
    if not InTags(FStack[i].Name, TAGS_FORMATTING + 'span,del,ins,') then
      BlockPosition := i;
  if BlockPosition < 0 then
  begin
    // The formats inside it are still open: the next text opens them again
    while FStack.Count > Position do
      FStack.Delete(FStack.Count - 1);
    Exit;
  end;
  // The block leaves the format, which stays around what the block has now
  Block := FStack[BlockPosition];
  Block.Parent.Children.Remove(Block);
  FStack[Position - 1].Add(Block);
  Copied := CloneNode(Format);
  Block.MoveChildrenTo(Copied);
  Block.Add(Copied);
  for i := BlockPosition - 1 downto Position do
    FStack.Delete(i);
end;

procedure THtmlDocument.AddText(const AText: string);
begin
  if AText = '' then
    Exit;
  if not (InTags(Current.Name, TAGS_SECTION) or (Current.Name = 'table') or (Current.Name = 'tr')) then
    ReopenFormats;
  Current.Add(NewText(DecodeHtml(AText)));
end;

procedure THtmlDocument.StartTag(ANode: THtmlNode);
var
  LName: string;
begin
  LName := ANode.Name;
  if (LName = 'html') or (LName = 'head') or (LName = 'body') then
    Exit;
  if InTags(LName, TAGS_CLOSE_P) then
    CloseParagraph;
  if InTags(LName, TAGS_HEADING) and InTags(Current.Name, TAGS_HEADING) then
    FStack.Delete(FStack.Count - 1);
  if LName = 'li' then
    CloseItem(',li,')
  else
  if (LName = 'dd') or (LName = 'dt') then
    CloseItem(',dd,dt,')
  else
  // The parts of a table end the ones before, and imply the ones between
  if (LName = 'tr') or (LName = 'td') or (LName = 'th') or (LName = 'caption') or InTags(LName, TAGS_SECTION) then
  begin
    if not InScope('table') and not InScope('td') and not InScope('th') and not InScope('caption') then
      Exit;
    while (Current.Name <> 'table') and (FStack.Count > 1) and
      not (InTags(Current.Name, TAGS_SECTION) and ((LName = 'tr') or (LName = 'td') or (LName = 'th'))) and
      not ((Current.Name = 'tr') and ((LName = 'td') or (LName = 'th'))) do
      PopTo(Current.Name);
    if ((LName = 'tr') or (LName = 'td') or (LName = 'th')) and (Current.Name = 'table') then
      Push(NewNode('tbody'));
    if ((LName = 'td') or (LName = 'th')) and (Current.Name <> 'tr') then
      Push(NewNode('tr'));
  end
  else
  if InTags(LName, TAGS_INLINE + TAGS_FORMATTING) then
    ReopenFormats;
  Push(ANode);
  if InTags(LName, TAGS_FORMATTING) then
    FFormats.Add(ANode)
  else
  if (LName = 'td') or (LName = 'th') or (LName = 'caption') then
    FFormats.Add(nil);
end;

procedure THtmlDocument.EndTag(const AName: string);
var
  i: Integer;
begin
  if AName = 'br' then
    Current.Add(NewNode('br'))
  else
  if (AName = 'p') and not InScope('p') then
  begin
    // It opens an empty paragraph, but not before the content
    if FBody.Children.Count > 0 then
      Current.Add(NewNode('p'));
  end
  else
  if InTags(AName, TAGS_FORMATTING) then
    CloseFormat(AName)
  else
  if InTags(AName, TAGS_HEADING) then
  begin
    // Any heading closes the one that is open
    for i := FStack.Count - 1 downto 1 do
    begin
      if InTags(FStack[i].Name, TAGS_HEADING) then
      begin
        PopTo(FStack[i].Name);
        Break;
      end;
      if InTags(FStack[i].Name, TAGS_SCOPE) then
        Break;
    end;
  end
  else
  if (AName = 'tr') or InTags(AName, TAGS_SECTION) then
  begin
    for i := FStack.Count - 1 downto 1 do
    begin
      if FStack[i].Name = AName then
      begin
        PopTo(AName);
        Break;
      end;
      if FStack[i].Name = 'table' then
        Break;
    end;
  end
  else
  if AName = 'table' then
  begin
    for i := FStack.Count - 1 downto 1 do
      if FStack[i].Name = AName then
      begin
        PopTo(AName);
        Break;
      end;
  end
  else
  if (AName <> 'body') and (AName <> 'html') and InScope(AName) then
    PopTo(AName);
end;

procedure THtmlDocument.ReadAttributes(ANode: THtmlNode; const S: string; var P: Integer);
var
  First: Integer;
  AttrName, Value: string;
  Quote: Char;
begin
  while P <= Length(S) do
  begin
    while (P <= Length(S)) and (IsBlankChar(S[P]) or (S[P] = '/')) do
      Inc(P);
    if P > Length(S) then
      Exit;
    if S[P] = '>' then
    begin
      Inc(P);
      Exit;
    end;
    First := P;
    Inc(P);
    while (P <= Length(S)) and not IsBlankChar(S[P]) and (S[P] <> '=') and (S[P] <> '>') and (S[P] <> '/') do
      Inc(P);
    AttrName := LowerCase(Copy(S, First, P - First));
    while (P <= Length(S)) and IsBlankChar(S[P]) do
      Inc(P);
    Value := '';
    if (P <= Length(S)) and (S[P] = '=') then
    begin
      Inc(P);
      while (P <= Length(S)) and IsBlankChar(S[P]) do
        Inc(P);
      if (P <= Length(S)) and ((S[P] = '"') or (S[P] = '''')) then
      begin
        Quote := S[P];
        Inc(P);
        Value := NextPart(S, Quote, P);
      end
      else
      begin
        First := P;
        while (P <= Length(S)) and not IsBlankChar(S[P]) and (S[P] <> '>') do
          Inc(P);
        Value := Copy(S, First, P - First);
      end;
      Value := Trim(StringReplace(DecodeHtml(Value), HTML_NBSP, ' ', [rfReplaceAll]));
    end;
    if AttrName = 'style' then
      ANode.Style := Value
    else
    if AttrName = 'face' then
      ANode.Face := Value
    else
    if AttrName = 'size' then
      ANode.Size := Value
    else
    if AttrName = 'color' then
      ANode.Color := Value
    else
    if AttrName = 'start' then
      ANode.Start := Value
    else
    if AttrName = 'align' then
      ANode.Align := Value;
  end;
end;

procedure THtmlDocument.Read(const S: string);
var
  P, First, NameStart: Integer;
  IsClosing: Boolean;
  TagName, Lower: string;
  Node: THtmlNode;

  function IsLetter(Index: Integer): Boolean;
  begin
    Result := (Index <= Length(S)) and
      (((S[Index] >= 'a') and (S[Index] <= 'z')) or ((S[Index] >= 'A') and (S[Index] <= 'Z')));
  end;

  // After the next Ending, or the end of the text
  procedure SkipTo(const Ending: string);
  begin
    P := PosEx(Ending, S, P);
    if P = 0 then
      P := Length(S) + 1
    else
      P := P + Length(Ending);
  end;

begin
  Lower := '';
  P := 1;
  First := 1;
  while P <= Length(S) do
  begin
    if S[P] <> '<' then
    begin
      Inc(P);
      Continue;
    end;
    IsClosing := Copy(S, P + 1, 1) = '/';
    NameStart := P + 1 + Ord(IsClosing);
    if not IsLetter(NameStart) then
    begin
      if IsClosing or (Copy(S, P + 1, 1) = '!') or (Copy(S, P + 1, 1) = '?') then
      begin
        AddText(Copy(S, First, P - First));
        if Copy(S, P, 4) = '<!--' then
        begin
          P := P + 4;
          SkipTo('-->');
        end
        else
          SkipTo('>');
        First := P;
      end
      else
        // Not a tag: "a < b"
        Inc(P);
      Continue;
    end;

    AddText(Copy(S, First, P - First));
    P := NameStart;
    while (P <= Length(S)) and not IsBlankChar(S[P]) and (S[P] <> '>') and (S[P] <> '/') do
      Inc(P);
    TagName := LowerCase(Copy(S, NameStart, P - NameStart));
    if IsClosing then
    begin
      SkipTo('>');
      EndTag(TagName);
    end
    else
    begin
      Node := NewNode(TagName);
      ReadAttributes(Node, S, P);
      if InTags(TagName, TAGS_RAWTEXT) then
      begin
        // Its content is not HTML, nor text of the document
        if Lower = '' then
          Lower := LowerCase(S);
        P := PosEx('</' + TagName, Lower, P);
        if P = 0 then
          P := Length(S) + 1
        else
          SkipTo('>');
      end
      else
        StartTag(Node);
    end;
    First := P;
  end;
  AddText(Copy(S, First, P - First));
end;

function THtmlDocument.MovedChildren(ASource: THtmlNode; const AName, AStyle: string): THtmlNode;
begin
  Result := NewNode(AName, AStyle);
  ASource.MoveChildrenTo(Result);
end;

procedure THtmlDocument.WrapChildren(ANode: THtmlNode; const AName: string);
begin
  ANode.Add(MovedChildren(ANode, AName, ''));
end;

procedure THtmlDocument.ReplaceNode(ANode: THtmlNode; ANodes: THtmlNodes);
var
  i, Index: Integer;
  LParent: THtmlNode;
begin
  LParent := ANode.Parent;
  Index := LParent.Children.IndexOf(ANode);
  LParent.Children.Delete(Index);
  for i := 0 to ANodes.Count - 1 do
  begin
    ANodes[i].Parent := LParent;
    LParent.Children.Insert(Index + i, ANodes[i]);
  end;
end;

// Whether there is text before the node in its line
function FollowsText(ANode: THtmlNode): Boolean;
var
  Index: Integer;
  LParent, Previous: THtmlNode;
begin
  LParent := ANode.Parent;
  Index := LParent.Children.IndexOf(ANode) - 1;
  while (Index >= 0) and LParent.Children[Index].IsBlank do
    Dec(Index);
  if Index < 0 then
  begin
    Result := InTags(LParent.Name, TAGS_INLINE) and FollowsText(LParent);
    Exit;
  end;
  Result := False;
  Previous := LParent.Children[Index];
  while not Previous.IsText do
  begin
    if Previous.IsLine or (Previous.Name = 'br') then
      Exit;
    LParent := Previous;
    Index := LParent.Children.Count - 1;
    while (Index >= 0) and LParent.Children[Index].IsBlank do
      Dec(Index);
    if Index < 0 then
      Break;
    Previous := LParent.Children[Index];
  end;
  Result := True;
end;

procedure THtmlDocument.ReplaceWithLines(ANode: THtmlNode; ALines: THtmlNodes);
var
  i: Integer;
begin
  for i := 0 to ALines.Count - 1 do
    ALines[i].IsNewLine := True;
  if (ALines.Count > 0) and FollowsText(ANode) then
    ALines.Insert(0, NewNode('br'));
  ReplaceNode(ANode, ALines);
end;

procedure THtmlDocument.RewriteChildren(AParent: THtmlNode; ALevel: Integer);
var
  LChildren: THtmlNodes;
  i: Integer;
begin
  LChildren := THtmlNodes.Create;
  try
    LChildren.AddRange(AParent.Children);
    for i := 0 to LChildren.Count - 1 do
      if not LChildren[i].IsText then
        RewriteElement(LChildren[i], ALevel);
  finally
    LChildren.Free;
  end;
end;

// Each group of blanks as one space
procedure CollapseBlanks(ANode: THtmlNode);
var
  i: Integer;
  S: string;
begin
  S := '';
  for i := 1 to Length(ANode.Text) do
    if not IsBlankChar(ANode.Text[i]) then
      S := S + ANode.Text[i]
    else
    if (i = 1) or not IsBlankChar(ANode.Text[i - 1]) then
      S := S + ' ';
  ANode.Text := S;
  for i := 0 to ANode.Children.Count - 1 do
    CollapseBlanks(ANode.Children[i]);
end;

procedure THtmlDocument.RewriteElement(ANode: THtmlNode; ALevel: Integer);
var
  Lines: THtmlNodes;
  LName: string;
  IsBlock: Boolean;
  i: Integer;
begin
  LName := ANode.Name;
  Lines := THtmlNodes.Create;
  try
    if InTags(LName, TAGS_DISCARDED) then
    begin
      ReplaceNode(ANode, Lines);
      Exit;
    end;
    if ANode.IsList or (LName = 'table') then
    begin
      CollapseBlanks(ANode);
      if ANode.IsList then
        GetListLines(ANode, ALevel, Lines)
      else
        GetTableLines(ANode, ALevel, Lines);
      ReplaceWithLines(ANode, Lines);
      Exit;
    end;

    RewriteChildren(ANode, ALevel);
    if InTags(LName, TAGS_HEADING) then
    begin
      Lines.Add(MovedChildren(ANode, 'p', ANode.Style));
      Lines[0].InheritStyle('font-size:' + HEADING_SIZES[Ord(LName[2]) - Ord('0')] + 'pt');
      WrapChildren(Lines[0], 'b');
      ReplaceWithLines(ANode, Lines);
    end
    else
    if ANode.IsLine or InTags(LName, TAGS_BLOCK) then
    begin
      // A div with only supported content is left as it is
      IsBlock := not ANode.IsLine;
      for i := 0 to ANode.Children.Count - 1 do
        IsBlock := IsBlock or ANode.Children[i].IsNewLine;
      if IsBlock then
      begin
        SplitIntoLines(ANode, Lines);
        ReplaceWithLines(ANode, Lines);
      end;
    end
    else
    if not InTags(LName, TAGS_INLINE) then
    begin
      if LName = 'mark' then
        ANode.InheritStyle('background-color:yellow');
      if LName = 'ins' then
        LName := 'u'
      else
        LName := 'span';
      Lines.Add(MovedChildren(ANode, LName, ANode.Style));
      ReplaceNode(ANode, Lines);
    end;
  finally
    Lines.Free;
  end;
end;

procedure THtmlDocument.GetListLines(AList: THtmlNode; ALevel: Integer; ALines: THtmlNodes);
var
  Items, ItemLines: THtmlNodes;
  Item, Line: THtmlNode;
  Number, i, j, MarkerLength: Integer;
  Margin, Marker: string;
begin
  Number := StrToIntDef(AList.Start, 1);
  Margin := StringOfChar(HTML_NBSP, 2 + 4 * ALevel);
  Items := THtmlNodes.Create;
  ItemLines := THtmlNodes.Create;
  try
    Items.AddRange(AList.Children);
    for i := 0 to Items.Count - 1 do
    begin
      Item := Items[i];
      if Item.IsText then
        Continue;
      Item.InheritStyle(AList.Style);
      if Item.IsList then
      begin
        GetListLines(Item, ALevel + 1, ALines);
        Continue;
      end;

      RewriteChildren(Item, ALevel + 1);
      if AList.Name = 'ol' then
      begin
        Marker := IntToStr(Number) + '. ';
        MarkerLength := Length(Marker);
        Inc(Number);
      end
      else
      begin
        Marker := HTML_BULLET + ' ';
        MarkerLength := 2;
      end;
      ItemLines.Clear;
      SplitIntoLines(Item, ItemLines);
      if ItemLines.Count = 0 then
        ItemLines.Add(NewNode('div', Item.Style));
      for j := 0 to ItemLines.Count - 1 do
      begin
        Line := ItemLines[j];
        // Nested lists and tables have their own margin
        if not Line.IsListOrTableLine then
        begin
          Line.Children.Insert(0, NewText(Margin + Marker));
          Line.Children[0].Parent := Line;
        end;
        Marker := StringOfChar(HTML_NBSP, MarkerLength);
      end;
      ALines.AddRange(ItemLines);
    end;
    for i := 0 to ALines.Count - 1 do
      ALines[i].IsListOrTableLine := True;
  finally
    ItemLines.Free;
    Items.Free;
  end;
end;

// The rows of a table and not the ones of the tables inside it
procedure THtmlDocument.GetRows(AParent, ATable: THtmlNode; ARows: THtmlNodes);
var
  i: Integer;
  Child: THtmlNode;
begin
  for i := 0 to AParent.Children.Count - 1 do
  begin
    Child := AParent.Children[i];
    if (Child.Name = 'tr') or (Child.Name = 'caption') then
      ARows.Add(Child)
    else
    if not Child.IsText and (Child.Name <> 'table') then
      GetRows(Child, ATable, ARows);
  end;
end;

procedure THtmlDocument.GetTableLines(ATable: THtmlNode; ALevel: Integer; ALines: THtmlNodes);
var
  Rows, Cells, CellLines: THtmlNodes;
  Row, Cell, RowLine: THtmlNode;
  i, j, k, Count: Integer;
  IsData, InLines: Boolean;
begin
  Rows := THtmlNodes.Create;
  Cells := THtmlNodes.Create;
  CellLines := THtmlNodes.Create;
  try
    GetRows(ATable, ATable, Rows);
    // A table without two texts in the same row arranges the page: it is not
    // data to read in one line
    IsData := False;
    for i := 0 to Rows.Count - 1 do
      if Rows[i].Name = 'tr' then
      begin
        Count := 0;
        for j := 0 to Rows[i].Children.Count - 1 do
          if not Rows[i].Children[j].IsText and Rows[i].Children[j].HasText then
            Inc(Count);
        IsData := IsData or (Count > 1);
      end;

    for i := 0 to Rows.Count - 1 do
    begin
      Row := Rows[i];
      if Row.Parent <> ATable then
        Row.InheritStyle(Row.Parent.Style);
      Row.InheritStyle(ATable.Style);
      Cells.Clear;
      if Row.Name = 'caption' then
        Cells.Add(Row)
      else
        for j := 0 to Row.Children.Count - 1 do
          if not Row.Children[j].IsText then
            Cells.Add(Row.Children[j]);
      InLines := (not IsData) or (Row.Name = 'caption');
      for j := 0 to Cells.Count - 1 do
      begin
        RewriteChildren(Cells[j], ALevel);
        for k := 0 to Cells[j].Children.Count - 1 do
          InLines := InLines or Cells[j].Children[k].IsListOrTableLine;
      end;

      Count := Cells.Count;
      while (Count > 0) and not Cells[Count - 1].HasText do
        Dec(Count);
      if Count = 0 then
        Continue;

      if InLines then
      begin
        for j := 0 to Count - 1 do
        begin
          Cell := Cells[j];
          if not Cell.HasText then
            Continue;
          if Cell <> Row then
            Cell.InheritStyle(Row.Style);
          CellLines.Clear;
          SplitIntoLines(Cell, CellLines);
          if Cell.Name = 'th' then
            for k := 0 to CellLines.Count - 1 do
              WrapChildren(CellLines[k], 'b');
          ALines.AddRange(CellLines);
        end;
        Continue;
      end;

      RowLine := NewNode('div', Row.Style);
      for j := 0 to Count - 1 do
      begin
        if j > 0 then
          RowLine.Add(NewText(HTML_CELL_SEPARATOR));
        RowLine.Add(GetCellText(Cells[j]));
      end;
      ALines.Add(RowLine);
    end;
    for i := 0 to ALines.Count - 1 do
      ALines[i].IsListOrTableLine := True;
  finally
    CellLines.Free;
    Cells.Free;
    Rows.Free;
  end;
end;

// The content of a cell in one line
function THtmlDocument.GetCellText(ACell: THtmlNode): THtmlNode;
var
  Lines: THtmlNodes;
  i: Integer;

  procedure BreaksToBlanks(ANode: THtmlNode);
  var
    j: Integer;
  begin
    if ANode.Name = 'br' then
    begin
      ANode.Name := '';
      ANode.Text := ' ';
    end;
    for j := 0 to ANode.Children.Count - 1 do
      BreaksToBlanks(ANode.Children[j]);
  end;

begin
  Result := NewNode('span', ACell.Style);
  BreaksToBlanks(ACell);
  Lines := THtmlNodes.Create;
  try
    SplitIntoLines(ACell, Lines);
    for i := 0 to Lines.Count - 1 do
    begin
      if i > 0 then
        Result.Add(NewText(' '));
      Result.Add(MovedChildren(Lines[i], 'span', Lines[i].Style));
    end;
  finally
    Lines.Free;
  end;
  if ACell.Name = 'th' then
    WrapChildren(Result, 'b');
end;

// The content of a block as lines: its paragraphs, and one more for each text
// outside them
procedure THtmlDocument.SplitIntoLines(ABlock: THtmlNode; ALines: THtmlNodes);
var
  i, First, Last: Integer;
  Node, TextLine, Line: THtmlNode;
  Texts: THtmlNodes;
begin
  TextLine := nil;
  for i := 0 to ABlock.Children.Count - 1 do
  begin
    Node := ABlock.Children[i];
    if Node.IsLine then
    begin
      Node.InheritStyle(ABlock.Style);
      Node.Parent := nil;
      ALines.Add(Node);
      TextLine := nil;
    end
    else
    if (TextLine <> nil) or not Node.IsBlank then
    begin
      if TextLine = nil then
      begin
        TextLine := NewNode('div', ABlock.Style);
        ALines.Add(TextLine);
      end;
      TextLine.Add(Node);
    end;
  end;
  ABlock.Children.Clear;

  Texts := THtmlNodes.Create;
  try
    for i := 0 to ALines.Count - 1 do
    begin
      Line := ALines[i];
      if Line.IsListOrTableLine then
        Continue;
      if (Line.Children.Count > 1) and (Line.Children[Line.Children.Count - 1].Name = 'br') then
        Line.Children.Delete(Line.Children.Count - 1);
      Texts.Clear;
      Line.GetTexts(Texts);
      if Texts.Count = 0 then
        Continue;
      First := 1;
      while (First <= Length(Texts[0].Text)) and IsBlankChar(Texts[0].Text[First]) do
        Inc(First);
      Texts[0].Text := Copy(Texts[0].Text, First, Length(Texts[0].Text));
      Node := Texts[Texts.Count - 1];
      Last := Length(Node.Text);
      while (Last > 0) and IsBlankChar(Node.Text[Last]) do
        Dec(Last);
      Node.Text := Copy(Node.Text, 1, Last);
    end;
  finally
    Texts.Free;
  end;
end;

procedure THtmlDocument.RewriteBlocks;
begin
  FBody.NormalizeAlign;
  RewriteChildren(FBody, 0);
end;

{ The format of an element applied to the one around it. The last declaration
  of a style that says something is the one in force }
procedure ApplyFormat(var AFormat: THtmlFormat; ANode: THtmlNode);
var
  Index, p, LColor: Integer;
  Declaration, Prop, Value, Family: string;
  Size: Single;

  procedure SetFamily(const AFamily: string);
  begin
    if AFamily <> '' then
      AFormat.FontFamily := AFamily;
  end;

  procedure SetSize(ASize: Single);
  begin
    if ASize <= 0 then
      Exit;
    AFormat.FontSize := ASize;
    AFormat.HasFontSize := True;
  end;

  procedure SetColor(const AValue: string);
  begin
    if not ParseColor(AValue, LColor) then
      Exit;
    AFormat.Color := LColor;
    AFormat.HasColor := True;
  end;

  procedure SetBackground(const AValue: string);
  begin
    if not ParseBackground(AValue, LColor) then
      Exit;
    AFormat.BackColor := LColor;
    AFormat.HasBackColor := True;
  end;

begin
  if (ANode.Name = 'b') or (ANode.Name = 'strong') then
    Include(AFormat.Styles, hsBold)
  else
  if (ANode.Name = 'i') or (ANode.Name = 'em') then
    Include(AFormat.Styles, hsItalic)
  else
  if ANode.Name = 'u' then
    Include(AFormat.Styles, hsUnderline)
  else
  if (ANode.Name = 's') or (ANode.Name = 'del') or (ANode.Name = 'strike') then
    Include(AFormat.Styles, hsStrikeOut)
  else
  if ANode.Name = 'font' then
  begin
    SetFamily(ParseFontFamily(ANode.Face));
    SetSize(ParseLegacyFontSize(ANode.Size));
  end;
  SetColor(ANode.Color);

  Index := 1;
  while Index <= Length(ANode.Style) do
  begin
    Declaration := NextPart(ANode.Style, ';', Index);
    p := Pos(':', Declaration);
    if p = 0 then
      Continue;
    Prop := LowerCase(Trim(Copy(Declaration, 1, p - 1)));
    Value := Copy(Declaration, p + 1, Length(Declaration));
    p := Pos('!', Value);
    if p > 0 then
      Value := Copy(Value, 1, p - 1);
    Value := Trim(Value);
    if Prop = 'font-family' then
    begin
      Family := ParseFontFamily(Value);
      SetFamily(Family);
    end
    else
    if Prop = 'font-size' then
    begin
      Size := ParseFontSize(Value);
      SetSize(Size);
    end
    else
    if Prop = 'color' then
      SetColor(Value)
    else
    if (Prop = 'background-color') or (Prop = 'background') then
      SetBackground(Value)
    else
    // Only the lines have it (see NormalizeAlign)
    if (Prop = 'text-align') and ANode.IsLine then
      AFormat.Align := ParseTextAlign(Value);
  end;
end;

function ParseHtml(const AText: string; const DefaultFontFamily: string): THtmlSegmentList;
var
  Document: THtmlDocument;
  Format: THtmlFormat;
  Segments: THtmlSegmentList;

  procedure AddSegment(const Text: string; const AFormat: THtmlFormat);
  var
    LastSeg: THtmlSegment;
  begin
    if Text = '' then Exit;

    // Merge with the previous segment if the format is the same, but a new line
    // (from <br> or the end of a paragraph) is always a segment
    if (Text <> #13#10) and (Segments.Count > 0) then
    begin
      LastSeg := Segments.Last;
      if (LastSeg.Styles = AFormat.Styles) and (LastSeg.Text <> #13#10)
         and (LastSeg.FontFamily = AFormat.FontFamily)
         and (LastSeg.FontSize = AFormat.FontSize)
         and (LastSeg.HasFontSize = AFormat.HasFontSize)
         and (LastSeg.Color = AFormat.Color)
         and (LastSeg.HasColor = AFormat.HasColor)
         and (LastSeg.BackColor = AFormat.BackColor)
         and (LastSeg.HasBackColor = AFormat.HasBackColor)
         and (LastSeg.Align = AFormat.Align) then
      begin
        LastSeg.Text := LastSeg.Text + Text;
        Exit;
      end;
    end;
    Segments.Add(THtmlSegment.Create(Text, AFormat.Styles, AFormat.FontFamily, AFormat.FontSize,
      AFormat.HasFontSize, AFormat.Color, AFormat.HasColor, AFormat.BackColor, AFormat.HasBackColor,
      AFormat.Align));
  end;

  procedure AddNode(ANode: THtmlNode; const AFormat: THtmlFormat);
  var
    i: Integer;
    Inner: THtmlFormat;
  begin
    if ANode.IsText then
    begin
      AddSegment(StringReplace(ANode.Text, HTML_NBSP, ' ', [rfReplaceAll]), AFormat);
      Exit;
    end;
    if ANode.Name = 'br' then
    begin
      AddSegment(#13#10, AFormat);
      Exit;
    end;
    Inner := AFormat;
    ApplyFormat(Inner, ANode);
    for i := 0 to ANode.Children.Count - 1 do
      AddNode(ANode.Children[i], Inner);
    if ANode.IsLine then
      AddSegment(#13#10, AFormat);
  end;

begin
  Segments := THtmlSegmentList.Create(True); // Owns objects
  Result := Segments;
  Format.Styles := [];
  Format.FontFamily := DefaultFontFamily;
  Format.FontSize := 0;
  Format.HasFontSize := False;
  Format.Color := 0;
  Format.HasColor := False;
  Format.BackColor := 0;
  Format.HasBackColor := False;
  Format.Align := rtaNone;

  Document := THtmlDocument.Create;
  try
    Document.Read(AText);
    Document.RewriteBlocks;
    AddNode(Document.Body, Format);
  finally
    Document.Free;
  end;
end;

end.
