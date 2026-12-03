{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rpdataset                                       }
{                                                       }
{                                                       }
{       A client dataset with two record buffer         }
{       can obtain large amounts of recors without      }
{       consuming memory                                }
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

unit rpdataset;

interface

{$I rpconf.inc}

uses Sysutils,Classes,
{$IFDEF FPC}
 memds, bufdataset, Variants, dbconst, fpexprpars,
{$ENDIF}
{$IFDEF USERPFDMEM}
 FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
 FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async,
 FireDAC.DApt, FireDAC.Comp.DataSet, FireDAC.Comp.Client,
{$ENDIF}
{$IFNDEF FPC}
{$IFNDEF USERPFDMEM}
 DBClient,
{$ENDIF}
{$ENDIF}
 db;

// A client dataset with two record buffer obtaining records from
resourcestring
 SRpDatasetActive='Operation not allowed in a open dataset';
 SRpInvOpRpdata='Invalid operation for TRpDataset';

type

{$IFDEF USERPFDMEM}
  TRpMemDataSet = TFDMemTable;
{$ELSE}
 {$IFDEF FPC}
  // TBufDataset has no master/detail: MasterSource and MasterFields work as
  // those of TClientDataSet. The detail shows only the records whose first
  // fields of IndexFieldNames have the values of the master fields.
  TRpMemDataSet = class(TBufDataset)
  private
    FMasterLink: TMasterDataLink;
    FLinked: Boolean;
    FDetailFields: TList;
    FMasterValues: array of Variant;
    FTextFilter: TFPExpressionParser;
    function IsFiltering: Boolean;
    procedure CreateTextFilter(const AFilter: string);
    function IsTextFilterRecord: Boolean;
    function GetMasterSource: TDataSource;
    procedure SetMasterSource(Value: TDataSource);
    function GetMasterFields: string;
    procedure SetMasterFields(const Value: string);
    procedure MasterChanged(Sender: TObject);
    procedure MasterDisabled(Sender: TObject);
    procedure UnlinkMaster;
    function IsDetailRecord: Boolean;
  protected
    procedure LoadBlobIntoBuffer(FieldDef: TFieldDef; ABlobBuf: PBufBlobField); override;
    procedure DoFilterRecord(out Acceptable: Boolean); override;
    procedure DoAfterOpen; override;
    procedure InternalClose; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // Shows only the records of the filter ('' all of them), that may have
    // Unicode text fields, which Filter does not support
    procedure SetRecordFilter(const AFilter: string);
    property MasterSource: TDataSource read GetMasterSource write SetMasterSource;
    property MasterFields: string read GetMasterFields write SetMasterFields;
  end;
 {$ELSE}
  TRpMemDataSet = TClientDataSet;
 {$ENDIF}
{$ENDIF}

 TRpDataset=class(TRpMemDataSet)
  private
   FCopyDataset:TRpMemDataSet;
   FDataset:TDataset;
   procedure SetDataset(Value:TDataset);
  protected
   procedure DoAfterOpen;override;
   procedure Notification(AComponent: TComponent;
    Operation: TOperation);override;
  public
   procedure DoOpen;
   procedure DoClose;
   procedure DoNext;
   procedure DoPrior;
   constructor Create(AOwner:TComponent);override;
  published
   property Dataset:TDataset read FDataset write SetDataset;
 end;

implementation

{$IFDEF FPC}
procedure TRpMemDataSet.LoadBlobIntoBuffer(FieldDef: TFieldDef; ABlobBuf: PBufBlobField);
begin
  // Blobs in TRpMemDataSet reside in memory buffers; no external loading needed
end;

constructor TRpMemDataSet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDetailFields := TList.Create;
  FMasterLink := TMasterDataLink.Create(Self);
  FMasterLink.OnMasterChange := MasterChanged;
  FMasterLink.OnMasterDisable := MasterDisabled;
end;

destructor TRpMemDataSet.Destroy;
begin
  if Assigned(FMasterLink) then
  begin
    FMasterLink.OnMasterChange := nil;
    FMasterLink.OnMasterDisable := nil;
  end;
  FreeAndNil(FMasterLink);
  inherited Destroy;
  FreeAndNil(FDetailFields);
  FreeAndNil(FTextFilter);
end;

function TRpMemDataSet.GetMasterSource: TDataSource;
begin
  Result := FMasterLink.DataSource;
end;

procedure TRpMemDataSet.SetMasterSource(Value: TDataSource);
begin
  if IsLinkedTo(Value) then
    DatabaseError(SErrCircularDataSourceReferenceNotAllowed, Self);
  FMasterLink.DataSource := Value;
end;

function TRpMemDataSet.GetMasterFields: string;
begin
  Result := FMasterLink.FieldNames;
end;

procedure TRpMemDataSet.SetMasterFields(const Value: string);
begin
  FMasterLink.FieldNames := Value;
end;

procedure TRpMemDataSet.UnlinkMaster;
begin
  FLinked := False;
  if Assigned(FDetailFields) then
    FDetailFields.Clear;
  SetLength(FMasterValues, 0);
end;

procedure TRpMemDataSet.MasterChanged(Sender: TObject);
var
  LValues: array of Variant;
  LChanged: Boolean;
  LPos, i: Integer;
begin
  if not Active then
    exit;
  CheckBrowseMode;
  SetLength(LValues, FMasterLink.Fields.Count);
  for i := 0 to FMasterLink.Fields.Count - 1 do
    LValues[i] := TField(FMasterLink.Fields[i]).AsVariant;
  // The same master values: the detail stays where it is, as TClientDataSet
  LChanged := (not FLinked) or (Length(LValues) <> Length(FMasterValues));
  for i := 0 to High(LValues) do
  begin
    if LChanged then
      break;
    LChanged := (VarIsNull(LValues[i]) <> VarIsNull(FMasterValues[i])) or
      ((not VarIsNull(LValues[i])) and (LValues[i] <> FMasterValues[i]));
  end;
  if not LChanged then
    exit;
  FLinked := False;
  // The fields of the index, as many as master fields
  FDetailFields.Clear;
  LPos := 1;
  while (FDetailFields.Count < Length(LValues)) and (LPos <= Length(IndexFieldNames)) do
    FDetailFields.Add(FieldByName(ExtractFieldName(IndexFieldNames, LPos)));
  if FDetailFields.Count < Length(LValues) then
    DatabaseErrorFmt('The index (%s) has fewer fields than the master fields (%s)',
      [IndexFieldNames, MasterFields], Self);
  SetLength(FMasterValues, Length(LValues));
  for i := 0 to High(LValues) do
    FMasterValues[i] := LValues[i];
  FLinked := True;
  if not Filtered then
    Filtered := True;
  First;
end;

procedure TRpMemDataSet.MasterDisabled(Sender: TObject);
begin
  if not FLinked then
    exit;
  UnlinkMaster;
  Filtered := IsFiltering;
  if Active then
    First;
end;

function TRpMemDataSet.IsFiltering: Boolean;
begin
  Result := FLinked or (Length(Filter) > 0) or Assigned(FTextFilter) or
    Assigned(OnFilterRecord);
end;

procedure TRpMemDataSet.SetRecordFilter(const AFilter: string);
var
  LUnicode: Boolean;
  i: Integer;
begin
  Filtered := False;
  Filter := '';
  FreeAndNil(FTextFilter);
  if Length(AFilter) > 0 then
  begin
    try
      Filter := AFilter;
    except
      LUnicode := False;
      for i := 0 to Fields.Count - 1 do
        if Fields[i].DataType in [ftWideString, ftFixedWideChar, ftWideMemo] then
          LUnicode := True;
      if not LUnicode then
        raise;
      CreateTextFilter(AFilter);
    end;
  end;
  Filtered := IsFiltering;
  if Active then
    First;
end;

procedure TRpMemDataSet.CreateTextFilter(const AFilter: string);
var
  LFilter: TFPExpressionParser;
  i: Integer;
begin
  LFilter := TFPExpressionParser.Create(nil);
  try
    for i := 0 to Fields.Count - 1 do
      if IsValidIdent(Fields[i].FieldName) then
        case Fields[i].DataType of
          ftString, ftFixedChar, ftWideString, ftFixedWideChar, ftMemo, ftWideMemo, ftGuid:
            LFilter.Identifiers.AddStringVariable(Fields[i].FieldName, '');
          ftSmallint, ftInteger, ftWord, ftLargeint, ftAutoInc:
            LFilter.Identifiers.AddIntegerVariable(Fields[i].FieldName, 0);
          ftFloat, ftCurrency, ftBCD, ftFMTBcd:
            LFilter.Identifiers.AddFloatVariable(Fields[i].FieldName, 0);
          ftBoolean:
            LFilter.Identifiers.AddBooleanVariable(Fields[i].FieldName, False);
          ftDate, ftTime, ftDateTime, ftTimeStamp:
            LFilter.Identifiers.AddDateTimeVariable(Fields[i].FieldName, 0);
        end;
    LFilter.Expression := AFilter;
    if LFilter.ResultType <> rtBoolean then
      DatabaseError(AFilter, Self);
  except
    LFilter.Free;
    raise;
  end;
  FTextFilter := LFilter;
end;

function TRpMemDataSet.IsTextFilterRecord: Boolean;
var
  LDef: TFPExprIdentifierDef;
  LField: TField;
  i: Integer;
begin
  for i := 0 to FTextFilter.Identifiers.Count - 1 do
  begin
    LDef := FTextFilter.Identifiers[i];
    LField := FieldByName(LDef.Name);
    case LDef.ResultType of
      rtString: LDef.AsString := LField.AsString;
      rtInteger: LDef.AsInteger := LField.AsLargeInt;
      rtFloat: LDef.AsFloat := LField.AsFloat;
      rtBoolean: LDef.AsBoolean := LField.AsBoolean;
      rtDateTime: LDef.AsDateTime := LField.AsDateTime;
    end;
  end;
  Result := FTextFilter.AsBoolean;
end;

function TRpMemDataSet.IsDetailRecord: Boolean;
var
  LValue: Variant;
  i: Integer;
begin
  Result := True;
  for i := 0 to FDetailFields.Count - 1 do
  begin
    LValue := TField(FDetailFields[i]).AsVariant;
    if VarIsNull(LValue) or VarIsNull(FMasterValues[i]) then
      Result := VarIsNull(LValue) and VarIsNull(FMasterValues[i])
    else
      Result := LValue = FMasterValues[i];
    if not Result then
      break;
  end;
end;

procedure TRpMemDataSet.DoFilterRecord(out Acceptable: Boolean);
begin
  inherited DoFilterRecord(Acceptable);
  if Acceptable and FLinked then
    Acceptable := IsDetailRecord;
  if Acceptable and Assigned(FTextFilter) then
    Acceptable := IsTextFilterRecord;
end;

procedure TRpMemDataSet.DoAfterOpen;
begin
  inherited DoAfterOpen;
  if FMasterLink.Active and (FMasterLink.Fields.Count > 0) then
    MasterChanged(FMasterLink);
end;

procedure TRpMemDataSet.InternalClose;
begin
  // The fields are freed: they are looked for again in the next open
  UnlinkMaster;
  inherited InternalClose;
end;
{$ENDIF}

// Assign field source to destinaton (Assign not works well in Delphi 7)
// The bug appears when you edit a already assigned record and assign
// the blobfield, it clears the preceder field
// Sample4.rep, uses biolife.gdb and reproduce the bug in Delphi7
procedure AssignField(Source,Destination:TField);
{$IFDEF BLOBSTREAMBUG}
var
 bwstream:TStream;
 brstream:TStream;
 memstream:TMemoryStream;
 nvalue:string;
{$ENDIF}
begin
 {$IFNDEF BLOBSTREAMBUG}
   if Source.Datatype=ftLargeInt then
    TLargeIntField(Destination).AsLargeInt:=TLargeIntField(Source).AsLargeInt
   else
    Destination.Assign(Source);
 {$ENDIF}
 {$IFDEF BLOBSTREAMBUG}
   if (Destination is TMemoField) then
   begin
    nvalue := Source.AsString;
    Destination.AsString := nvalue;
   end
   else
   if (Destination is TBlobField) then
   begin
    Destination.Clear;
    bwstream:=Destination.DataSet.CreateBlobStream(Destination,bmWrite);
    try
     brstream:=Source.DataSet.CreateBlobStream(Source,bmRead);
     try
      memstream:=TMemoryStream.Create;
      try
       memstream.SetSize(brStream.Size);
       brStream.Read(memstream.memory^,memstream.Size);
       memstream.Seek(0,soFromBeginning);
       bwStream.Write(memstream.memory^,memstream.size);
      finally
       memstream.free;
      end;
     finally
      brstream.Free;
     end;
    finally
     bwstream.free;
    end;
   end
   else
   begin
    if Source.Datatype=ftLargeInt then
     TLargeIntField(Destination).AsLargeInt:=TLargeIntField(Source).AsLargeInt
    else
     Destination.Assign(Source);
   end;
 {$ENDIF}
end;


constructor TRpDataSet.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);
 FCopyDataset:=TRpMemDataSet.Create(Self);
end;

procedure TRpDataSet.DoOpen;
var
 i:integer;
 adef:TFieldDef;
 asize:integer;
 docreate:boolean;
 adatatype:TFieldType;
begin
 if Assigned(FDataset) then
 begin
  DisableControls;
  try
    // Compare field types and names
    docreate:=false;
    if ((not active) or (FieldDefs.Count<>FDataset.FieldCount)) then
     docreate:=true
    else
    begin
     for i:=0 to FDataset.FieldCount-1 do
     begin
      adef:=FieldDefs.Items[i];
      if adef.Name<>FDataset.Fields[i].FieldName then
      begin
       docreate:=true;
       break;
      end;
      adatatype:=FDataset.Fields[i].DataType;
      if aDataType=ftAutoInc then
       aDataType:=ftInteger;
      if aDataType<>adef.DataType then
      begin
       docreate:=true;
       break;
      end;
      aSize:=FDataset.Fields[i].Size;
   {$IFNDEF USEVARIANTS}
      // A bug in Dephi 5 about WideString and TClientDataset
      if FDataset.Fields[i].DataType=ftWideString then
       aSize:=aSize*2;
   {$ENDIF}
      if asize<>adef.Size then
      begin
       docreate:=true;
       break;
      end;
     end;
    end;
    if docreate then
    begin
     Close;
    //  FDataset.FieldDefs.Update;
   //  FieldDefs.Assign(FDataset.FieldDefs);
     FieldDefs.Clear;
     for i:=0 to FDataset.FieldCount-1 do
     begin
      adef:=FieldDefs.AddFieldDef;
      adef.Name:=FDataset.Fields[i].FieldName;
      adef.DataType:=FDataset.Fields[i].DataType;
      // A bug in Delphi 6- ADO Autoinc fields
      if adef.DataType=ftAutoInc then
       adef.DataType:=ftInteger;
      adef.Size:=FDataset.Fields[i].Size;
   {$IFNDEF USEVARIANTS}
      // A bug in Dephi 5 about WideString and TClientDataset
      if FDataset.Fields[i].DataType=ftWideString then
       adef.Size:=adef.Size*2;
   {$ENDIF}
   {$IFDEF USEBCD}
      if (FDataset.Fields[i] is TBCDField) then
       adef.Precision:=TBCDField(FDataset.Fields[i]).Precision;
   {$ENDIF}
     end;
     CreateDataset;
     FCopyDataset.Close;
     FCopyDataset.FieldDefs.Assign(FieldDefs);
     FCopyDataset.CreateDataSet;
{$IFNDEF FPC}
 {$IFNDEF USERPFDMEM}
     FCopyDataset.LogChanges:=false;
 {$ENDIF}
{$ENDIF}
    end
    else
    begin
     First;
     while Not Eof do
      Delete;
     FCopyDataset.First;
     while Not FCopyDataset.Eof do
      FCopyDataset.Delete;
     DoAfterOpen;
    end;
    if Not FDataset.Eof then
    begin
     Append;
     try
      for i:=0 to FDataset.FieldCount-1 do
      begin
       AssignField(FDataset.Fields[i],Fields[i]);
      end;
      Post;
     except
      Cancel;
      Raise;
     end;
    end;
   finally
    enablecontrols;
   end;
 end;
end;

procedure TRpDataSet.DoClose;
begin
 FCopyDataset.Close;
 Close;
end;

procedure TRpDataSet.DoNext;
var
 i:integer;
 doappend:boolean;
begin
 if Assigned(FDataset) then
 begin
  if (Not ((recordcount>1) and (RecNo=1))) then
   FDataset.Next;
    // Copy the record to the copy
  if Not FDataset.Eof then
  begin
   disablecontrols;
   try
    doappend:=true;
    if recordcount>1 then
    begin
     if RecNo=1 then
     begin
      Next;
      // Exit because a prior sentence has been done before
      exit;
     end;
     doappend:=false;

     FCopyDataset.Edit;
     for i:=0 to FDataset.FieldCount-1 do
     begin
      AssignField(Fields[i],FCopyDataset.Fields[i]);
     end;
     FCopyDataset.Post;
     First;
     Edit;
     for i:=0 to FDataset.FieldCount-1 do
     begin
      AssignField(FCopyDataset.Fields[i],Fields[i]);
     end;
     Post;
     Last;
    end;
    if doappend then
     Append
    else
     Edit;
    try
     for i:=0 to FDataset.FieldCount-1 do
     begin
      AssignField(FDataset.Fields[i],Fields[i]);
     end;
     Post;
    except
     Cancel;
     Raise;
    end;
   finally
    enablecontrols;
   end;
  end
  else
  begin
   Next;
  end;
 end;
end;

procedure TRpDataSet.DoPrior;
begin
 if RecordCount<2 then
  Raise Exception.Create(SRpInvOpRpdata);
 if Recno<>2 then
  Raise Exception.Create(SRpInvOpRpdata);
 Prior;
end;


procedure TRpDataset.SetDataset(Value:TDataset);
begin
// if Active then
//  Raise Exception.Create(SRpDatasetActive);
 FDataset:=Value;
 if Not Assigned(FDataset) then
  Active:=False;
end;

procedure TRpDataset.Notification(AComponent: TComponent; Operation: TOperation);
begin
 if Assigned(FDataset) then
  if Operation=opremove then
   if AComponent=FDataset then
    FDataset:=nil;
 inherited Notification(AComponent,Operation);
end;


procedure TRpDataSet.DoAfterOpen;
begin
 inherited DoAfterOpen;
{$IFNDEF FPC}
 {$IFNDEF USERPFDMEM}
 LogChanges:=false;
 {$ENDIF}
{$ENDIF}
end;


end.

