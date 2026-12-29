{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rpdatainfo                                      }
{                                                       }
{                                                       }
{       A collection of information for opening datasets}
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

unit rpdatainfo;

interface

{$I rpconf.inc}

// The queries of a report that somebody listens to (its progress) run in a
// helper thread, so that the window lives and they can be cut: FireDAC, Zeos
// (when its version has AbortOperation) and the Agent. The Delphi versions
// without FireDAC compile the direct calls only
{$IFDEF FIREDAC}
 {$DEFINE RPDATACALLS}
{$ENDIF}
{$IFDEF FPC}
 {$DEFINE RPDATACALLS}
{$ENDIF}

{$IFDEF FPC}
// The exact case of the file in the repository: a case-sensitive file system
// (Linux, also when cross compiling for Windows) does not find another one
{$R dbxdrivers.RES}
{$ELSE}
{$R dbxdrivers.res}
{$ENDIF}


uses Classes,SysUtils,
 {$IFDEF DELPHI2007UP}
{$IFDEF USESQLEXPRESS}
 {$IFDEF REPMANRELEASE}
  DBXCLient,DBXDynaLink,
 {$ENDIF}
{$ENDIF}
 {$ENDIF}
{$IFDEF MSWINDOWS}
  {$IFNDEF DELPHI2007UP}
  registry,
 {$ENDIF}
 windows,shlobj,ActiveX,
{$ENDIF}
{$IFDEF DELPHI2009UP}
//  WinApi.KnownFolders,
{$ENDIF}
{$IFDEF LINUX}
 {$IFNDEF FPC}
 // Libc,
 {$ENDIF}
{$ENDIF}
{$IFDEF USESQLEXPRESS}
 {$DEFINE USENEWLINK}
  SqlExpr,SqlConst,
 //DBExpMYSQL,DbExpMyS,dbExpDB2,dbExpORA,dbExpINT
 {$IFDEF DELPHI2009UP}
  DBXInterbase,
  DBXMySQL,
  {$IFDEF DELPHIENTERPRISEDBSTATIC}
   DBXOracle,DBXInformix,DBXFirebird,DBXSyBaseASA,
   DBXSyBaseASE,DBXMSSQL,DBXCommon,DBXDb2,DBXOdbc,
      {$ENDIF}
 {$ENDIF}
 {$IFNDEF DELPHI2009UP}
  DBXpress,
 {$ENDIF}
{$ENDIF}
 rpmdconsts,rpmdshfolder,
 DB,rpparams,Inifiles,rptypes,
{$IFDEF USEIBX}
 {$IFNDEF DELPHIXE2UP}
 IBQuery,IBDatabase,
 {$ENDIF}
 {$IFDEF DELPHIXE2UP}
 IBX.IBQuery,IBX.IBDatabase,
 {$ENDIF}
{$ENDIF}
{$IFDEF USEZEOS}
 {$DEFINE USENEWLINK}
 ZDbcIntfs,ZAbstractRODataset, ZDataset, ZConnection,
 {$IFDEF RPDATACALLS}
 ZClasses,
 {$ENDIF}
{$ENDIF}
{$IFDEF FIREDAC}
  FireDAC.Phys, FireDAC.Stan.Intf, FireDAC.Comp.Client,FireDAC.Stan.Def,FireDAC.DApt,FireDAC.Stan.Option,
  FireDAC.Stan.Async, FireDac.ConsoleUI.Wait,FireDAC.Moni.FlatFile,FireDAC.Stan.Param,
 {$IFDEF ANDROID}
 {$ELSE}
  FireDAC.Phys.ADS,  FireDAC.Phys.ODBCBase,FireDAC.Phys.ODBCWrapper,
  FireDAC.Phys.FB,FireDAC.Phys.IBBase,
  FireDAC.Phys.PG,FireDAC.Phys.SQLiteVDataset,
  FireDAC.Phys.Intf,
  FireDAC.Phys.MySQL,
 {$ENDIF}
  FireDAC.Phys.SQLite,
  FireDAC.Phys.IB,
 {$IFDEF MSWINDOWS}
  FireDAC.Phys.MSAcc,
 {$ENDIF}
{$ENDIF}

{$IFDEF DELPHIENTERPRISEDBSTATIC}
 {$IFDEF MSWINDOWS}
  FireDAC.Phys.DS,
 {$ENDIF}
  FireDAC.Phys.ODBC,
  FireDAC.Phys.MSSQL,
  FireDAC.Phys.ASA,FireDAC.Phys.DB2,  FireDAC.Phys.Infx,
  FireDAC.Phys.TData,
 {$IFDEF MSWINDOWS}
  FireDAC.Phys.TDBX,
  FireDAC.Phys.TDBXBase,
 {$ENDIF}
  FireDAC.Phys.Oracle,
  FireDAC.Phys.ODBCDef,
{$ENDIF}
{$IFDEF USEBDE}
  dbtables,
{$ENDIF}
{$IFDEF USEADO}
 {$IFNDEF DOTNETD}
 {$IFDEF DELPHIXE2UP}
  Data.Win.ADODB,
 {$ELSE}
  adodb,//oleauto,
 {$ENDIF}
 {$ENDIF}
 {$IFDEF DOTNETD}
  ADONetDb,
 {$ENDIF}
{$ENDIF}
{$IFDEF USEIBO}
  IB_Components,IBODataset,
{$ENDIF}
{$IFDEF USEVARIANTS}
  Variants,Types,
{$ENDIF}
 {$IFNDEF FPC}
 {$IFNDEF USERPFDMEM}
  DBClient,
 {$ENDIF}
 {$ENDIF}
{$IFDEF FPC}
{$IFDEF USERPDATASET}
 rpdataset,
  Memds, sqldb, sqlite3conn, sqlite3dyn,
{$ELSE}
  rpdataset, sqldb, sqlite3conn, sqlite3dyn,
{$ENDIF}
{$ELSE}
{$IFDEF USERPDATASET}
 rpdataset,
{$ENDIF}
{$ENDIF}
  rpdatahttp, rpauthmanager,
  rpdatatext
{$IFDEF MSWINDOWS}
{$IFNDEF FPC}
 // Promotes Direct Channel from "plugin" to default Windows. Without
 // this line each .dpr (activex, repwebexe, repmandxp...) would have
 // to add `uses rpdcintegration` to install the hook. rpdcintegration
 // is itself fully {$IFDEF MSWINDOWS}-wrapped so Linux/FPC builds get
 // a no-op unit and keep the HTTP-only path.
 , rpdcintegration
{$ENDIF}
{$ENDIF}
 ;

{$IFDEF MSWINWDOWS}
{$ELSE}
const
 DBXDRIVERFILENAME='dbxdrivers';
 DBXCONFIGFILENAME='dbxconnections';
{$ENDIF}
type
{$IFDEF USERPFDMEM}
  TRpMemDataSet = TFDMemTable;
{$ELSE}
 {$IFDEF FPC}
  TRpMemDataSet = rpdataset.TRpMemDataSet;
 {$ELSE}
  TRpMemDataSet = TClientDataSet;
 {$ENDIF}
{$ENDIF}
 TRpDbDriver=(rpdatadbexpress=0,rpdatamybase=1,rpdataibx=2,
  rpdatabde=3,rpdataado=4,rpdataibo=5,rpdatazeos=6,rpdatadriver=7,rpdotnet2driver=8,rpfiredac=9,
  rpdbHttp=10);


 TRpConnAdmin=class(TObject)
  private
   // What the connections file had when it was read (rpdbxdotnet
   // TRpIniSnapshot): SaveConfig writes only what changed since then
   FSnapshot:TObject;
   // The file config was read from (the one SaveConfig writes)
   FConfigFile:string;
  public
   DBXConnectionsOverride:String;
   DBXDriversOverride:String;
   driverfilename:string;
   configfilename:string;
   // The connections file in memory (read by the encoding rule of
   // RpCreateConnectionsIni). Written with SaveConfig, never UpdateFile
   config:TMemInifile;
   drivers:TMemInifile;
   constructor Create;
   destructor Destroy;override;
   procedure LoadConfig;
   // Writes what changed in config since it was read (keys and sections
   // new, changed and deleted) in the file AS IT IS NOW on disk, line by
   // line: comments, blank lines, order and what other programs (the
   // Desktop, the chat, the C# designer) wrote meanwhile stay
   // (RpIniSaveChanges)
   procedure SaveConfig;
   procedure GetDriverNames(alist:TStrings);
   procedure GetConnectionParams(conname:string;params:TStrings);
   procedure GetDriverLibNames(const drivername:string;var LibraryName,VendorLib:string);
   procedure GetConnectionNames(alist:TStrings;drivername:String);
   procedure AddConnection(newname:string;drivername:string);
   procedure DeleteConnection(conname:string);
   // Connections of this computer shared with .NET (DriverName=ADO.NET,
   // written by Reportman AI, Reportman.Server and the C# designer, see
   // rpdbxdotnet). GetConnectionParams gives their Delphi parameters (the
   // Delphi.* keys, or the ones proposed from .NET while they are not
   // defined); AddConnection never replaces them and DeleteConnection only
   // forgets their Delphi parameters.
   function IsDotNetConnection(const conname:string):Boolean;
   // Its Delphi parameters are defined (Delphi.DriverName)
   function DotNetHasDelphiParams(const conname:string):Boolean;
   // The Delphi parameters proposed from the .NET ones; True when the
   // translation is clear
   function GetDotNetProposedParams(const conname:string;params:TStrings):Boolean;
   // The provider and where the data is ('SQLiteCore: C:\datos\ventas.db')
   function GetDotNetDescription(const conname:string):string;
   // Writes its Delphi parameters (DriverName, Database...) in its Delphi.*
   // keys and, when it is another one, the password in the Secret.Password
   // of the connection (DPAPI, the one of every program), touching nothing
   // else of the file
   procedure SetDotNetDelphiParams(const conname:string;params:TStrings);
   // The same, values over the Delphi parameters it has (or the proposed)
   procedure UpdateDotNetDelphiParams(const conname:string;values:TStrings);
   // Removes its Delphi.* keys: the next use asks for them again
   procedure ForgetDotNetDelphiParams(const conname:string);
   // The driver a connection opens with in Delphi (for .NET ones, the Delphi
   // one)
   function EffectiveDriverName(const conname:string):string;
   // The name of a connection in the lists (the ones of .NET marked)
   function ConnectionDisplayName(const conname:string):string;
 end;

 // The designer asks for the Delphi parameters of a connection shared with
 // .NET used for the first time (TRpDatabaseInfoItem.Connect); True when it
 // saved them. Without it (or False) the connection raises SRpDotNetNotDefined
 TRpDotNetConnectionSetupFunc=function(AConnAdmin:TRpConnAdmin;
  const AAlias:string):Boolean;

var
 // Process-wide override for the dbxconnections registry file, settable from the
 // command line (-dbxconnectionfile). The instance-level DBXConnectionsOverride
 // takes precedence when assigned.
 DBXConnectionsFileOverride:string='';
 // The dialog of the designer for the Delphi parameters of a connection
 // shared with .NET (TRpDotNetConnectionSetupFunc)
 RpDotNetConnectionSetup:TRpDotNetConnectionSetupFunc=nil;
 // Folder of the report open in the designer: a relative SQLite database (the
 // samples) and, in Lazarus, a MyBase file that is not found are looked for
 // there, also by the copies of the report the AI works on (they are loaded
 // from its XML, without a folder: RpLoadReportDocument). The open dialog and
 // the Explorer set the current folder to the folder of the report, but the
 // welcome window does not, and macOS and the Linux launchers start the
 // application in / or $HOME.
 RpReportFolder:string='';
{$IFDEF FPC}
 // Folder of the samples of the application (the designer sets it): a
 // sample saved in another folder without its MyBase file (sample4.rep and
 // biolife.cds) still finds it there
 RpSamplesFolder:string='';
{$ENDIF}

type


 IRpDatabaseDriver=interface
  ['{B3BA37D5-5401-4B9E-8804-698C214F8B0C}']
  procedure Connect;
  procedure AssignParams(params:TStrings);
  procedure GetParams(params:TStrings);
  function GetStreamFromSQL(sqlsentence:String;params:TStringList;paramlist:TRpParamList):TStream;
  procedure GetTableNames(Alist:TStrings;params:TRpParamList);
  procedure GetFieldNames(atable:String;fieldlist,fieldtypes,fieldsizes:TStrings;params:TRpParamList);
  function OpenDatasetFromSQL(sqlsentence:String;params:TStringList;onlyexec:Boolean;paramlist:TRpParamList):TDataset;
 end;

 IRpDataDriver=interface
  ['{5094336F-C953-4108-94E3-1EC0E3D3D94C}']
  function Open:TDataset;
  procedure Close;
  procedure SetDatabase(IDatabase:IRpDatabaseDriver);
  procedure AssignParams(params:TStrings);
  procedure GetParams(params:TStrings);
 end;

 TRpDatabaseInfoItem=class(TCollectionItem, IPropertiesItem)
  private
   FName: string;
   FAlias:string;
   FMyBasePath:String;
{$IFDEF USESQLEXPRESS}
   FSQLConnection:TSQLConnection;
   FSQLInternalConnection:TSQLConnection;
{$ENDIF}
   FConfigFile:string;
   FLoadParams:boolean;
   FReportTable,FReportGroupsTable,FReportSearchField,FReportField:String;
   FLoadDriverParams:boolean;
   FLoginPrompt:boolean;
   FADOConnectionString:widestring;
{$IFDEF USEIBX}
   FIBInternalDatabase:TIBDatabase;
   FIBDatabase:TIBDatabase;
   FIBTransaction:TIBTransaction;
   FIBInternalTransaction:TIBTransaction;
{$ENDIF}
{$IFDEF FIREDAC}
   FFDInternalConnection:TFDConnection;
   FFDConnection:TFDConnection;
   FFDTransaction:TFDTransaction;
   FFDInternalTransaction:TFDTransaction;
   FFDUseConnectionTransaction:Boolean;
{$ENDIF}
{$IFDEF FPC}
   FSQLDBInternalConnection: TSQLConnection;
   FSQLDBConnection: TSQLConnection;
   FSQLDBTransaction: TSQLTransaction;
   FSQLDBInternalTransaction: TSQLTransaction;
{$ENDIF}
{$IFDEF USEZEOS}
   FZInternalDatabase:TZConnection;
   FZConnection:TZConnection;
{$ENDIF}
{$IFDEF USEADO}
   FADOConnection:TADOConnection;
   FProvidedADOConnection:TADOConnection;
{$ENDIF}
{$IFDEF USEBDE}
   FBDEDatabase:TDatabase;
   FBDEAlias:string;
   CreatedBDE:Boolean;
{$ENDIF}
{$IFDEF USEIBO}
   FIBODatabase: TIB_Database;
{$ENDIF}
   FHttpDatabase: TRpDatabaseHttp;
   FDriver:TRpDbDriver;
   function GetHttpHubDatabaseId: Int64;
   procedure SetAlias(Value:string);
   procedure SetConfigFile(Value:string);
  procedure AssertCanModify(const AReason:string);
   procedure SetLoadParams(Value:boolean);
   procedure SetLoadDriverParams(Value:boolean);
   procedure SetLoginPrompt(Value:boolean);
{$IFDEF USEADO}
   procedure SetADOConnection(Value:TADOConnection);
   function GetADOConnection:TADOConnection;
{$ENDIF}
   procedure ReadAdoConnectionString(Reader:TReader);
   procedure WriteAdoConnectionString(Writer:TWriter);
   function ResolveSQLiteDatabase(const ADatabase:string):string;
  protected
    procedure DefineProperties(Filer:TFiler);override;
  public
   DotNetDriver:integer;
   ProviderFactory:string;
   ConAdmin:TRpConnAdmin;
   procedure UpdateConAdmin;
    procedure LoadConnectionParams(AParams: TStrings);
   procedure Assign(Source:TPersistent);override;
   destructor Destroy;override;
   procedure Connect(params:TRpParamList);
   procedure DisConnect;
   // Cuts, from another thread, the query that runs in the connection of the
   // report: it ends there with an error, or with fewer rows and no error.
   // Nothing happens with a connection of the application, with a driver that
   // can not do it or when no query runs
   procedure AbortCalls;
   constructor Create(Collection:TCollection);override;
   { IInterface }
{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
   function QueryInterface(constref IID: TGUID; out Obj): HResult; stdcall;
   function _AddRef: Integer; stdcall;
   function _Release: Integer; stdcall;
  {$ELSE}
   function QueryInterface(constref IID: TGUID; out Obj): HResult; cdecl;
   function _AddRef: Integer; cdecl;
   function _Release: Integer; cdecl;
  {$ENDIF}
{$ELSE}
   function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
   function _AddRef: Integer; stdcall;
   function _Release: Integer; stdcall;
{$ENDIF}
   { IPropertiesItem }
   procedure SetItemProperty(const propName: string; const value: Variant);
   function GetItemProperty(const propName: string): Variant;
{$IFDEF USESQLEXPRESS}
   property SQLConnection:TSQLConnection read FSQLConnection write FSQLConnection;
{$ENDIF}
{$IFDEF USEIBX}
   property IBDatabase:TIBDatabase read FIBDatabase
    write FIBDatabase;
   property IBTransaction:TIBTransaction read FIBTransaction
    write FIBTransaction;
{$ENDIF}
{$IFDEF FIREDAC}
   property FDConnection:TFDConnection read FFDConnection
    write FFDConnection;
   property FDTransaction:TFDTransaction read FFDTransaction
    write FFDTransaction;
   // With an FDConnection of the application and no FDTransaction, the datasets
   // of the report use the default transaction of that connection instead of an
   // own one, so they see what the application has not committed yet: what the
   // BDE driver did, as it used the opened TDatabase of the application
   property FDUseConnectionTransaction:Boolean read FFDUseConnectionTransaction
    write FFDUseConnectionTransaction;
{$ENDIF}
{$IFDEF FPC}
   property SQLDBConnection: TSQLConnection read FSQLDBConnection write FSQLDBConnection;
   property SQLDBTransaction: TSQLTransaction read FSQLDBTransaction write FSQLDBTransaction;
{$ENDIF}

{$IFDEF USEZEOS}
   property ZConnection:TZConnection read FZConnection
    write FZConnection;
{$ENDIF}
   function GetStreamFromSQL(sqlsentence:String;params:TStringList;paramlist:TRpParamList):TStream;
   procedure GetTableNames(Alist:TStrings;params:TRpParamList);
   procedure GetFieldNames(atable:String;fieldlist,fieldtypes,fieldsizes:TStrings;params:TRpParamList);
   function OpenDatasetFromSQL(sqlsentence:String;params:TStringList;onlyexec:Boolean;paramlist:TRpParamList):TDataset;
   procedure CreateLibrary(reporttable,reportfield,reportsearchfield,groupstable:String;paramlist:TRpParamList);
   function GetReportStream(ReportName:WideString;paramlist:TRpParamList):TStream;
   procedure SaveReportStream(ReportName:WideString;astream:TStream;paramlist:TRpParamList);
{$IFDEF USEADO}
   property ADOConnection:TADOConnection read GetADOConnection write SetADOConnection;
{$ENDIF}
   property MyBasePath:String read FMyBasePath;
   property ADOConnectionString:widestring read FADOConnectionString write FADOConnectionString;
   property Name: string read FName write FName;
   procedure DoCommit;
   // Returns the live HubDatabaseId when Driver = rpdbHttp and the
   // underlying TRpDatabaseHttp has been created, otherwise 0. Used
   // by Designer UI to drive the transport-mode chip without
   // exposing the FHttpDatabase field directly.
   property HttpHubDatabaseId: Int64 read GetHttpHubDatabaseId;
  published
   property Alias:string read FAlias write SetAlias;
   property ConfigFile:string read FConfigFile write SetConfigFile;
   property LoadParams:boolean read FLoadParams write SetLoadParams;
   property LoadDriverParams:boolean read FLoadDriverParams write SetLoadDriverParams;
   property LoginPrompt:boolean read FLoginPrompt write SetLoginPrompt;
   property Driver:TRpDbDriver read FDriver write FDriver default rpdatadbexpress;
   property ReportTable:String read FReportTable write FReportTable;
   property ReportSearchField:String read FReportSearchField write FReportSearchField;
   property ReportField:String read FReportField write FReportField;
   property ReportGroupsTable:String read FReportGroupsTable write FReportGroupsTable;
  end;

  TRpDatabaseInfoList=class(TCollection)
  private
   FReport:TComponent;
{$IFDEF USEBDE}
   FBDESession:TSession;
{$ENDIF}
   function GetItem(Index:Integer):TRpDatabaseInfoItem;
   procedure SetItem(index:integer;Value:TRpDatabaseInfoItem);
  procedure AssertCanModify(const AReason:string);
  public
{$IFDEF USEBDE}
   property BDESession:TSession read FBDESession write FBDESession;
{$ENDIF}
   function Add(alias:string):TRpDatabaseInfoItem;
   function IndexOf(Value:string):integer;
   function ItemByName(AName:string):TRpDatabaseInfoItem;
   // The report of the connections (nil in a list of its own)
   property Report:TComponent read FReport;
   function GetReportStream(ConnectionName:String;ReportName:WideString;paramlist:TRpParamList):TStream;
   procedure SaveReportStream(ConnectionName:String;ReportName:WideString;astream:TStream;paramlist:TRpParamList);
   procedure SaveToFile(ainifile:String);
   procedure LoadFromFile(ainifile:String);
   procedure FillTreeDir(ConnectionName:String;alist:TStrings);
   property Items[index:integer]:TRpDatabaseInfoItem read GetItem write SetItem;default;
   constructor Create(rep:TComponent);
   destructor Destroy;override;
  end;

 TRpDatasetType=(rpdquery,rpdtable);

 TRpDataLink=class;

 TRpDataInfoItem=class(TCollectionItem, IPropertiesItem)
  private
   FDatabaseAlias:string;
   FSQL:widestring;
   FDataSource:string;
   FAlias:string;
   FDataset:TDataset;
   FDataLink:TRpDatalink;
{$IFDEF USERPDATASET}
   FCachedDataset:TRpDataset;
{$ENDIF}
   FSQLInternalQuery:TDataset;
   FMyBaseFilename:string;
   FMyBaseFields:String;
   FMyBaseIndexFields:string;
   FMyBaseMasterFields:string;
   FBDEIndexFields:string;
   FBDEIndexName:string;
   FBDETable:string;
   FBDEType:TRpDatasetType;
   FBDEMasterFields:string;
   FBDEFilter:string;
   FBDEFirstRange,FBDELastRange:string;
   connecting:boolean;
   FCached:Boolean;
   FMasterSource:TDataSource;
   FDataUnions:TStrings;
   FGroupUnion:Boolean;
   FDBInfoList:TRpDatabaseInfoList;
   FParamsList:TRpParamList;
   FOpenOnStart:Boolean;
{$IFDEF USEADO}
   FexternalDataSet: Pointer;
{$ENDIF}
   FOnConnect:TDatasetNotifyEvent;
   FOnDisConnect:TDatasetNotifyEvent;
   FParallelUnion:Boolean;
   FName: string;
  FSQLExplanation: WideString;
  FSQLExplanationError: WideString;
  FHubSchemaId: Int64;
  FSchemaName: string;
   // Its queries can run in the helper thread of the list
   FCanWait:Boolean;
   // Rows left to read in the helper thread because the last ones were slow
   FSlowRows:integer;
   // DetailLinks and the version of the links it was looked at with
   FDetailLinks:integer;
   FDetailLinksVersion:integer;
   function CanWaitInThread(baseinfo:TRpDatabaseInfoItem):Boolean;
   function DetailLinks:integer;
   function RowMayWait:Boolean;
   procedure CallOpen;
   procedure CallNext;
   procedure CallPrior;
   procedure ReadRows(ACount:integer);
   procedure SetDataUnions(Value:TStrings);
  procedure AssertCanModify(const AReason:string);
   procedure SetDatabaseAlias(Value:string);
   procedure SetAlias(Value:string);
   procedure SetDataSource(Value:string);
   procedure SetSQL(Value:widestring);
  procedure SetHubSchemaId(const Value: Int64);
  procedure SetSchemaName(const Value: string);
  // Text and binary formats: saved only when they have a value
  procedure ReadHubSchemaId(Reader:TReader);
  procedure WriteHubSchemaId(Writer:TWriter);
  procedure ReadSchemaName(Reader:TReader);
  procedure WriteSchemaName(Writer:TWriter);
{$IFDEF USEADO}
   procedure ADOQueryBeforeOpen(dataset: TDataSet);
{$ENDIF}
{$IFDEF USEBDE}
   procedure SetRangeForTable(lastrange:boolean);
{$ENDIF}
{$IFDEF FIREDAC}
   procedure SetRangeForFDTable;
{$ENDIF}
  protected
    procedure DefineProperties(Filer:TFiler);override;
  public
   SQLOverride:widestring;
   procedure GetFieldNames(fieldlist,fieldtypes,fieldsizes:TStrings);
   property OnConnect:TDatasetNotifyEvent read FOnConnect write FOnConnect;
   property OnDisConnect:TDatasetNotifyEvent read FOnDisConnect write FOnDisConnect;
   procedure Assign(Source:TPersistent);override;
   procedure Connect(databaseinfo:TRpDatabaseInfoList;params:TRpParamList);
   procedure Disconnect;
   // When Disconnect fails with a query that was cut: it is left half closed,
   // and the next Connect makes another one
   procedure DropQuery;
   // Dataset.Next and Dataset.Prior, in the helper thread when they may have
   // to wait for the database (a new block of rows, the detail queries)
   procedure NextRecord;
   procedure PriorRecord;
   // The records of the dataset when they are all in memory (the Agent,
   // MyBase, a TClientDataSet of the application); -1 when it is not known:
   // it is never read ahead to know it
   function MemoryRecordCount:integer;
   // A detail made of a union of datasets that were all read to the end:
   // opening it again would leave it without records, the ones it has are
   // filtered by its master
   function IsDetailOfReadUnion(databaseinfo:TRpDatabaseInfoList):Boolean;
   destructor Destroy;override;
   constructor Create(Collection:TCollection);override;
   { IInterface }
{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
   function QueryInterface(constref IID: TGUID; out Obj): HResult; stdcall;
   function _AddRef: Integer; stdcall;
   function _Release: Integer; stdcall;
  {$ELSE}
   function QueryInterface(constref IID: TGUID; out Obj): HResult; cdecl;
   function _AddRef: Integer; cdecl;
   function _Release: Integer; cdecl;
  {$ENDIF}
{$ELSE}
   function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
   function _AddRef: Integer; stdcall;
   function _Release: Integer; stdcall;
{$ENDIF}
   { IPropertiesItem }
   procedure SetItemProperty(const propName: string; const value: Variant);
   function GetItemProperty(const propName: string): Variant;
   property Dataset:TDataset read FDataset write FDataset;
{$IFDEF USERPDATASET}
   property CachedDataset:TRpDataset read FCachedDataset;
{$ENDIF}
   property Cached:Boolean read FCached write FCached;
{$IFDEF USEADO}
   property externalDataset: Pointer read FexternalDataSet write FexternalDataSet;
{$ENDIF}
   property Name: string read FName write FName;
  property SQLExplanation: WideString read FSQLExplanation write FSQLExplanation;
  property SQLExplanationError: WideString read FSQLExplanationError write FSQLExplanationError;
  property HubSchemaId: Int64 read FHubSchemaId write SetHubSchemaId;
  // The local subschema (dbxschemas/<ALIAS>.json) the dataset was made
  // with; '' = all the tables, or a Hub schema (HubSchemaId)
  property SchemaName: string read FSchemaName write SetSchemaName;
  published
   property Alias:string read FAlias write SetAlias;
   property DatabaseAlias:string read FDatabaseAlias write SetDatabaseAlias;
   property SQL:widestring read FSQL write SetSQL;
   property DataSource:string read FDatasource write SetDataSource;
   property MyBaseFilename:string read FMyBaseFilename write FMyBaseFilename;
   property MyBaseFields:string read FMyBaseFields write FMyBaseFields;
   property MyBaseIndexFields:string read FMyBaseIndexFields write FMyBaseIndexFields;
   property MyBaseMasterFields:string read FMyBaseMasterFields write FMyBaseMasterFields;
   property BDEIndexFields:string read FBDEIndexFields write FBDEIndexFields;
   property BDEIndexName:string read FBDEIndexName write FBDEIndexName;
   property BDETable:string read FBDETable write FBDETable;
   property BDEType:TRpDatasetType read FBDEType write FBDEType
    default rpdquery;
   property BDEFilter:string read FBDEFilter write FBDEFilter;
   property BDEMasterFields:string read FBDEMasterFields write FBDEMasterFields;
   property BDEFirstRange:string read FBDEFirstRange write FBDEFirstRange;
   property BDELastRange:string read FBDELastRange write FBDELastRange;
   property DataUnions:TStrings read FDataUnions write SetDataUnions;
   property GroupUnion:Boolean read FGroupUnion write FGroupUnion default false;
   property OpenOnStart:Boolean read FOpenOnStart write FOpenOnStart default true;
   property ParallelUnion:Boolean read FParallelUnion write FParallelUnion default false;
  end;

 // While a query runs in the helper thread, the thread of the report calls this
 // event again and again: it shows the progress, and docancel cuts the query
 TRpDataWaitEvent=procedure(Sender:TObject;var docancel:boolean) of object;
 // The rows of a dataset copied to memory so far (the answer of the Agent)
 TRpDataReadEvent=procedure(Sender:TObject;const datasetalias:string;
  count:integer) of object;

 TRpDataInfoList=class(TCollection)
  private
   FReport:TComponent;
   FOnDataWait:TRpDataWaitEvent;
   FOnDataRead:TRpDataReadEvent;
{$IFDEF RPDATACALLS}
   FCallThread:TThread;
   FCallRunning:Boolean;
   FCallStopped:Boolean;
   FCallAbort:TRpDataCall;
{$ENDIF}
   FLinksVersion:integer;
   function GetItem(Index:Integer):TRpDataInfoItem;
   procedure SetItem(index:integer;Value:TRpDataInfoItem);
  procedure AssertCanModify(const AReason:string);
   procedure IntEnableLink(alist:TStringList;i:integer);
   procedure IntDisableLink(alist:TStringList;i:integer);
  public
   procedure DisableLinks;
   procedure EnableLinks;
   function Add(alias:string):TRpDataInfoItem;
   procedure Swap(index1, index2: integer);
   function IndexOf(Value:string):integer;
   function ItemByName(AName:string):TRpDataInfoItem;
   property Items[index:integer]:TRpDataInfoItem read GetItem write SetItem;default;
   property Report:TComponent read FReport;
   constructor Create(rep:TComponent);
   destructor Destroy;override;
   // Runs ACall in the helper thread and waits for it calling OnDataWait.
   // Without OnDataWait it is just called here. When it is stopped, AAbort is
   // called until ACall ends, and ERpOperationAborted is raised whatever
   // ACall did: a query that is cut may end without an error and with fewer
   // rows
   procedure RunDataCall(ACall,AAbort:TRpDataCall);
   // Ends the call that runs, if any: the report is being closed from the
   // progress event
   procedure StopDataCall;
   // Frees the helper thread (at the end of the report)
   procedure EndDataCalls;
   property OnDataWait:TRpDataWaitEvent read FOnDataWait write FOnDataWait;
   property OnDataRead:TRpDataReadEvent read FOnDataRead write FOnDataRead;
  end;

  TRpDataLink=class(TDataLink)
   protected

    procedure RecordChanged(Field:TField);override;
   public
    databaseinfo:TRpDatabaseInfoList;
    datainfo:TRpDataInfoList;
    datainfoitem:TRpDataInfoItem;
    dbinfoitem:TRpDatabaseInfoItem;
    procedure DoRecordChange;
    constructor Create;
  end;
procedure GetRpDatabaseDrivers(alist:TStrings);
{$IFDEF USERPDATASET}
procedure CombineAddDataset(client:TRpMemDataSet;data:TDataset;group:boolean);
function CombineParallel(data1:TRpMemDataSet;data2:TDataset;prefix:string;commonfields:TStrings;originalfields:TStrings):TRpMemDataSet;
{$IFDEF USEIBX}
{$IFNDEF FPC}
procedure ConvertParamsFromDBXToIBX(base:TIBDatabase);
{$ENDIF}
{$ENDIF}
{$ENDIF}
procedure FillFieldsInfo(adata:TDataset;fieldnames,fieldtypes,fieldsizes:TStrings);
function ExtractFieldNameEx(astring:String):string;
function EncodeADOPassword(astring:String):String;
// The connection string edited over the one of EncodeADOPassword: a masked
// password (only '*') is the one of the original string
function RestoreADOPassword(const AEdited,AOriginal:String):String;
// A Reportman AI Agent connection (rpdbHttp) is only a name in the report:
// its Hub database and API key are read from the connections file. The
// design assistant of the Hub adds connections by name, so the ones that the
// file does not define, or defines without Hub database, are written there
// with the Hub database and API key of the design context (no API key: the
// session of the user). Returns the number of connections written.
function RpEnsureAgentConnections(ADatabases:TRpDatabaseInfoList;
  AHubDatabaseId:Int64;const AApiKey:string):Integer;
// Whether a Reportman AI Agent connection can not be opened on this computer,
// without opening it (the check of TRpDatabaseInfoItem.Connect, with its
// message): no Hub database in the connections file. Having neither API key
// nor Reportman AI session is not one: the example databases need neither,
// and the Hub refuses the others when they are opened (SRpAgentNoCredentials).
// The connections file is read again. The designer offers to configure the
// connection before opening the data.
function RpAgentConnectionProblem(ADatabase:TRpDatabaseInfoItem;
  out AMessage:string):Boolean;
procedure GetDotNetDrivers(alist:TStrings);
procedure GetDotNet2Drivers(alist:TStrings);
procedure ExtractUnionFields(var datasetname:string;alist:TStrings);
{$IFDEF FIREDAC}
procedure ConvertParamsFromDBXToFDac(base:TFDConnection);
{$ENDIF}

implementation



uses
{$IFNDEF FPC}
 SqlTimSt,
{$ENDIF}
{$IFDEF RPDATACALLS}
 SyncObjs,
{$ENDIF}
{$IFDEF USEBDE}
 rpeval,
{$ELSE}
{$IFDEF FIREDAC}
 rpeval,
{$ENDIF}
{$ENDIF}
{$IFDEF LINUX}
 {$IFNDEF FPC}
 Posix.Unistd,
 {$ENDIF}
{$ENDIF}
{$IFDEF FPC}
 rpsqldbconnfpc,
 {$IFDEF DARWIN}
 rpdarwinlibs,
 {$ENDIF}
{$ENDIF}
 rpdbxdotnet,
 rpreport,rpbasereport;


const
  SDRIVERREG_SETTING = 'Driver Registry File';           { Do not localize }
  SCONNECTIONREG_SETTING = 'Connection Registry File';   { Do not localize }
  VENDORLIB_KEY = 'VendorLib';                  { Do not localize }
  DLLLIB_KEY = 'LibraryName';                   { Do not localize }
{$IFDEF MSWINDOWS}
  SDriverConfigFile = 'dbxdrivers.ini';            { Do not localize }
  SConnectionConfigFile = 'dbxconnections.ini';    { Do not localize }
  SDBEXPRESSREG_SETTING = '\Software\Borland\DBExpress'; { Do not localize }
{$ELSE}
  SDBEXPRESSREG_USERPATH = '/.borland/';          { Do not localize }
  SDBEXPRESSREG_GLOBALPATH = '/usr/local/etc/';   { Do not localize }
  SDriverConfigFile = 'dbxdrivers';                  { Do not localize }
  SConnectionConfigFile = 'dbxconnections';          { Do not localize }
  SConfExtension = '.conf';                       { Do not localize }
{$ENDIF}

{$IFDEF FPC}
resourcestring
 SRpMidasBinaryFile='The data file "%s" is in the binary format of Windows (MIDAS), '+
  'which this platform cannot read: put next to it the same data saved as XML ("%s"), '+
  'or save it as XML in Windows (TClientDataSet.SaveToFile with dfXML)';

// A MyBase file in the binary format of TClientDataSet (MIDAS): the XML
// DataPacket starts with "<" (after an optional UTF-8 BOM and blanks)
function IsBinaryMidasFile(const AFileName: string): Boolean;
var
 LStream:TFileStream;
 LBuf:array[0..63] of Byte;
 LCount,I:Integer;
begin
 Result:=False;
 if not FileExists(AFileName) then
  exit;
 LStream:=TFileStream.Create(AFileName,fmOpenRead or fmShareDenyWrite);
 try
  LCount:=LStream.Read(LBuf,SizeOf(LBuf));
 finally
  LStream.Free;
 end;
 I:=0;
 if (LCount>=3) and (LBuf[0]=$EF) and (LBuf[1]=$BB) and (LBuf[2]=$BF) then
  I:=3;
 while (I<LCount) and (LBuf[I] in [9,10,13,32]) do
  Inc(I);
 Result:=(I<LCount) and (LBuf[I]<>Ord('<'));
end;

{$IFDEF DARWIN}
// The client library of a Zeos protocol in the folders of the usual macOS
// installers: an application started from the Finder has no
// DYLD_LIBRARY_PATH. '': the library of Zeos.
function DarwinZeosLibrary(const AProtocol: string): string;
var
 LProtocol,LKind:string;
 LLibs:TStringArray;
begin
 Result:='';
 LProtocol:=LowerCase(AProtocol);
 if Pos('postgres',LProtocol)=1 then
  LKind:='pq'
 else if Pos('mysql',LProtocol)=1 then
  LKind:='mysql'
 else if Pos('mariadb',LProtocol)=1 then
  LKind:='mariadb'
 else if (Pos('firebird',LProtocol)=1) or (Pos('interbase',LProtocol)=1) then
  LKind:='fbclient'
 else if Pos('odbc',LProtocol)=1 then
  LKind:='odbc'
 else
  exit;
 LLibs:=RpDarwinClientLibraries(LKind);
 if Length(LLibs)>0 then
  Result:=LLibs[0];
end;
{$ENDIF}
{$ENDIF}



{$IFDEF MSWINDOWS}
type
  lpfn_SHGetKnownFolderPath = function(const rfid: TIID; dwFlags: DWORD;
hToken: THandle; var ppszPath: LPWSTR): HRESULT; stdcall;

var
  SHGetKnownFolderPath: lpfn_SHGetKnownFolderPath = nil;
{$ENDIF}


const FOLDERID_Public: TGUID = '{DFDF76A2-C82A-4D63-906A-5644AC457385}';

procedure TRpDataInfoList.AssertCanModify(const AReason:string);
begin
 if FReport is TRpBaseReport then
  TRpBaseReport(FReport).AssertCanModify(AReason);
end;

procedure TRpDataInfoItem.AssertCanModify(const AReason:string);
begin
 if Collection is TRpDataInfoList then
  TRpDataInfoList(Collection).AssertCanModify(AReason);
end;

procedure TRpDatabaseInfoList.AssertCanModify(const AReason:string);
begin
 if FReport is TRpBaseReport then
  TRpBaseReport(FReport).AssertCanModify(AReason);
end;

procedure TRpDatabaseInfoItem.AssertCanModify(const AReason:string);
begin
 if Collection is TRpDatabaseInfoList then
  TRpDatabaseInfoList(Collection).AssertCanModify(AReason);
end;

function LoadDbxDriversResourceIni(const ATargetFileName: string): TMemIniFile;
var
  ResStream: TResourceStream;
  ResName: string;
  HFind: HRSRC;
  IniStrings: TStringList;
  MemStream: TMemoryStream;
begin
  Result := nil;
  ResName := 'DBXDRIVERSFILE';
  HFind := FindResource(HInstance, PChar(ResName), RT_RCDATA);
  if HFind = 0 then
    Exit;

  ResStream := TResourceStream.Create(HInstance, ResName, RT_RCDATA);
  try
    if ResStream.Size <= 0 then
      Exit;
    MemStream := TMemoryStream.Create;
    try
      MemStream.CopyFrom(ResStream, ResStream.Size);
      // Try to persist the embedded defaults to disk as a convenience cache.
      // This runs at initialization (TRpConnAdmin.Create -> LoadConfig); on a
      // read-only install dir (e.g. Program Files\...\Bin) SaveToFile raises
      // EFCreateError "Access denied". The on-disk copy is only a cache: the
      // ini can be built entirely in memory, so a failure here must NOT break
      // initialization. Swallow the write error and fall back to an in-memory
      // ini. Explicit designer saves go through other code paths (config, with
      // TRpConnAdmin.SaveConfig / TRpDatabaseInfoList.SaveToFile) and must keep
      // raising on failure.
      if Length(ATargetFileName) > 0 then
      begin
        try
          ForceDirectories(ExtractFileDir(ATargetFileName));
          MemStream.SaveToFile(ATargetFileName);
          Result := TMemIniFile.Create(ATargetFileName);
        except
          on E: Exception do
            FreeAndNil(Result); // read-only target: fall back to in-memory below
        end;
      end;
      if Result = nil then
      begin
        IniStrings := TStringList.Create;
        try
          Result := TMemIniFile.Create('');
          MemStream.Seek(0, soBeginning);
          IniStrings.LoadFromStream(MemStream);
          Result.SetStrings(IniStrings);
        finally
          IniStrings.Free;
        end;
      end;
    finally
      MemStream.Free;
    end;
  finally
    ResStream.Free;
  end;
end;

procedure MergeMissingIniValues(ATargetIni, ADefaultsIni: TMemIniFile);
var
  Sections: TStringList;
  Entries: TStringList;
  I: Integer;
  J: Integer;
  SectionName: string;
  EntryName: string;
  EntryValue: string;
begin
  if (ATargetIni = nil) or (ADefaultsIni = nil) then
    Exit;
  Sections := TStringList.Create;
  Entries := TStringList.Create;
  try
    ADefaultsIni.ReadSections(Sections);
    for I := 0 to Sections.Count - 1 do
    begin
      SectionName := Sections[I];
      Entries.Clear;
      ADefaultsIni.ReadSection(SectionName, Entries);
      for J := 0 to Entries.Count - 1 do
      begin
        EntryName := Trim(Entries[J]);
        if Length(EntryName) = 0 then
          Continue;
        if not ATargetIni.ValueExists(SectionName, EntryName) then
        begin
          EntryValue := ADefaultsIni.ReadString(SectionName, EntryName, '');
          ATargetIni.WriteString(SectionName, EntryName, EntryValue);
        end;
      end;
    end;
  finally
    Entries.Free;
    Sections.Free;
  end;
end;


{$IFDEF MSWINDOWS}
function GetPublicPathSlash: string;
var
  pszPath: LPWSTR;
  szPath: array[0..MAX_PATH] of Char;
begin
  Result := '';
  if Assigned(SHGetKnownFolderPath) then
  begin
    if SHGetKnownFolderPath(FOLDERID_Public, 0, 0, pszPath) = S_OK then
    try
      Result := IncludeTrailingPathDelimiter(pszPath);
    finally
      CoTaskMemFree(pszPath);
    end;
  end else begin
    if SHGetSpecialFolderPath(0, szPath, CSIDL_COMMON_APPDATA, FALSE) then
    begin
      Result := IncludeTrailingPathDelimiter(szPath);
    end;
  end;
end;
{$ENDIF}

{$IFDEF USEZEOS}
procedure  AssignParamValuesZ(ZQuery:TZReadOnlyQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Params.Items[i].Clear;
   ZQuery.Params.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Params.Items[i].Value:=afield.Value;
  end;
 end;
end;

function  EqualParamValuesZ(ZQuery:TZReadOnlyQuery;Dataset:TDataset):Boolean;
var
 i:integer;
 afield:TField;
 qvalue:Variant;
begin
 Result:=true;
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   qvalue:=ZQuery.Params.Items[i].Value;
   if VarType(qvalue)=varEmpty then
   begin
    Result:=false;
    break;
   end;
   if Not (qvalue=afield.AsVariant) then
   begin
    Result:=false;
    break;
   end;
  end;
 end;
end;
{$ENDIF}



{$IFDEF USEIBX}
procedure  AssignParamValuesIBX(ZQuery:TIBQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Params.Items[i].Clear;
   ZQuery.Params.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Params.Items[i].Value:=afield.Value;
  end;
 end;
end;
{$ENDIF}

{$IFDEF USEADO}
procedure  AssignParamValuesADO(ZQuery:TADOQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin
 for i:=0 to ZQuery.Parameters.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Parameters.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Parameters.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Parameters.Items[i].Value:=afield.Value
   else
    ZQuery.Parameters.Items[i].Value := Null;
  end;
 end;
end;
{$ENDIF}

{$IFDEF FIREDAC}
procedure  AssignParamValuesFiredac(ZQuery:TFDCustomQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Params.Items[i].Clear;
   ZQuery.Params.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Params.Items[i].Value:=afield.Value;
  end;
 end;
end;
{$ENDIF}

// FPC (sqldb TSQLQuery) always needs these helpers; Delphi compiles the
// original USESQLEXPRESS-only block below.
{$IFDEF FPC}
{$IF defined(USESQLEXPRESS) or defined(FPC)}
procedure  AssignParamValuesS(ZQuery:TSQLQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin

 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Params.Items[i].Clear;
   ZQuery.Params.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Params.Items[i].Value:=afield.Value;
  end
 end;
end;

function  EqualParamValuesS(ZQuery:TSQLQuery;Dataset:TDataset):Boolean;
var
 i:integer;
 afield:TField;
 qvalue:Variant;
begin
 Result:=true;
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   qvalue:=ZQuery.Params.Items[i].Value;
   if VarType(qvalue)=varEmpty then
   begin
    Result:=false;
    break;
   end;
   if Not (qvalue=afield.AsVariant) then
   begin
    Result:=false;
    break;
   end;
  end;
 end;
end;
{$ENDIF}
{$ELSE}
{$IFDEF USESQLEXPRESS}
procedure  AssignParamValuesS(ZQuery:TSQLQuery;Dataset:TDataset);
var
 i:integer;
 afield:TField;
begin

 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   ZQuery.Params.Items[i].Clear;
   ZQuery.Params.Items[i].DataType:=afield.DataType;
   if Not afield.IsNull then
    ZQuery.Params.Items[i].Value:=afield.Value;
  end
 end;
end;

function  EqualParamValuesS(ZQuery:TSQLQuery;Dataset:TDataset):Boolean;
var
 i:integer;
 afield:TField;
 qvalue:Variant;
begin
 Result:=true;
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   qvalue:=ZQuery.Params.Items[i].Value;
   if VarType(qvalue)=varEmpty then
   begin
    Result:=false;
    break;
   end;
   if Not (qvalue=afield.AsVariant) then
   begin
    Result:=false;
    break;
   end;
  end;
 end;
end;
{$ENDIF}
{$ENDIF}

{$IFDEF USEIBX}
function  EqualParamValuesIBX(ZQuery:TIBQuery;Dataset:TDataset):Boolean;
var
 i:integer;
 afield:TField;
 qvalue:Variant;
begin
 Result:=true;
 for i:=0 to ZQuery.Params.Count-1 do
 begin
  afield:=Dataset.FindField(ZQuery.Params.Items[i].Name);
  if Assigned(afield) then
  begin
   qvalue:=ZQuery.Params.Items[i].Value;
   if VarType(qvalue)=varEmpty then
   begin
    Result:=false;
    break;
   end;
   if Not (qvalue=afield.AsVariant) then
   begin
    Result:=false;
    break;
   end;
  end;
 end;
end;
{$ENDIF}

{$IFDEF USEBDE}
procedure AddParamsFromDBXToBDE(paramssource,params:TStrings);
var
 index:integer;
begin
 index:=paramssource.IndexOfName('Password');
 if index>=0 then
  params.Add(paramssource.Strings[index]);
end;
{$ENDIF}




{$IFDEF USEIBX}
procedure ConvertParamsFromDBXToIBX(base:TIBDatabase);
var
 index:integer;
 params:TStrings;
 drivername:string;
begin
 params:=base.Params;
 index:=params.IndexOfName('DriverName');
 if index>=0 then
 begin
  drivername:= UpperCase(params.Values['DriverName']);
  if ((drivername<>'INTERBASE') AND  (drivername<>'FIREBIRD')) then
   Raise Exception.Create(SRpDriverAliasIsNotInterbase);
  params.Delete(index);
 end;
 index:=params.IndexOfName('Database');
 if index<0 then
  Raise Exception.Create(SRpNoDatabase);
 base.DatabaseName:=params.Values['Database'];
 params.Delete(index);
 index:=params.IndexOfName('BlobSize');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('CommitRetain');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('Trim Char');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('ErrorResourceFile');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('LocaleCode');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('Interbase TransIsolation');
 if index>=0 then
  params.Delete(index);
 // D2007 DBX4 params
 index:=params.IndexOfName('DriverUnit');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DriverPackageLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DriverAssemblyLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('MetaDataPackageLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('MetaDataAssemblyLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('IsolationLevel');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('SEP');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DisplayDriverName');
 if index>=0 then
  params.Delete(index);

 // End D2007 DBX4 params

 // Delphi XE2 params
 index:=params.IndexOfName('LibraryNameOsx');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('VendorLibWin64');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('VendorLibOsx');
 if index>=0 then
  params.Delete(index);
 // End DelphiXE2 params

 index:=params.IndexOfName('WaitOnLocks');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('SQLDialect');
 if index>=0 then
 begin
  base.SQLDialect:=StrToInt(params.Values['SQLDialect']);
  params.Delete(index);
 end;
 index:=params.IndexOfName('RoleName');
 if index>=0 then
 begin
  params.Add('sql_role_name='+params.Values['RoleName']);
  params.Delete(index);
 end;
 index:=params.IndexOfName('ServerCharSet');
 if index>=0 then
 begin
  params.Add('lc_ctype='+params.Values['ServerCharSet']);
  params.Delete(index);
 end;
end;
{$ENDIF}


{$IFDEF FIREDAC}
procedure ConvertParamsFromDBXToFDac(base:TFDConnection);
var
 index:integer;
 params:TStringList;
 valor: string;
begin
 params:=TStringList.Create;
 params.Assign(base.Params);
 index:=params.IndexOfName('DriverName');
 if index<0 then
  Raise Exception.Create(SRpNoDriverName);
 base.DriverName := params.Values['DriverName'];
 if (base.DriverName = 'Firebird') then
 begin
  base.DriverName:='FB';
  params.Delete(index);
  params.Values['DriverID']:='FB';
  index:=params.IndexOfName('Database');
  if index<0 then
   Raise Exception.Create(SRpNoDatabase);
 //params.Delete(index);
 end
 else
 begin
  if (UpperCase(base.DriverName) = 'ODBC') then
  begin
   params.Values['DriverID']:='ODBC';
   index:=params.IndexOfName('ConnectionString');
   if index<0 then
    Raise Exception.Create(SRpNoDatabase + ' No connectionstring supplied set DSN in connection string');
   valor:=params.Values['ConnectionString'];
   params.Delete(index);
   params.Values['DataSource'] := valor;
  end;
 end;
 index:=params.IndexOfName('BlobSize');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('CommitRetain');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('Trim Char');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('ErrorResourceFile');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('LocaleCode');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('Interbase TransIsolation');
 if index>=0 then
  params.Delete(index);
 // D2007 DBX4 params
 index:=params.IndexOfName('DriverUnit');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DriverPackageLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DriverAssemblyLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('MetaDataPackageLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('MetaDataAssemblyLoader');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('IsolationLevel');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('SEP');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('DisplayDriverName');
 if index>=0 then
  params.Delete(index);

 // End D2007 DBX4 params

 // Delphi XE2 params
 index:=params.IndexOfName('LibraryNameOsx');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('VendorLibWin64');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('VendorLibOsx');
 if index>=0 then
  params.Delete(index);
 // End DelphiXE2 params

 index:=params.IndexOfName('WaitOnLocks');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('SQLDialect');
 if index>=0 then
 begin
  //params.Delete(index);
 end;
 index:=params.IndexOfName('RoleName');
 if index>=0 then
 begin
  params.Add('RoleName='+params.Values['RoleName']);
  params.Delete(index);
 end;
 index:=params.IndexOfName('ServerCharSet');
 if index>=0 then
 begin
  params.Add('CharacterSet='+params.Values['ServerCharSet']);
  params.Delete(index);
 end;
 base.Params.Assign(params);
end;
{$ENDIF}

{$IFDEF USEIBO}
procedure ConvertParamsFromDBXToIBO(base:TIB_Database);
var
 index:integer;
 params:TStrings;
begin
 params:=base.Params;
 index:=params.IndexOfName('DriverName');
 if index>=0 then
 begin
  if UpperCase(params.Values['DriverName'])<>'INTERBASE' then
   Raise Exception.Create(SRpDriverAliasIsNotInterbase);
  params.Delete(index);
 end;
 index:=params.IndexOfName('Database');
 if index<0 then
  Raise Exception.Create(SRpNoDatabase);
 base.DatabaseName:=params.Values['Database'];
 params.Delete(index);
 index:=params.IndexOfName('BlobSize');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('CommitRetain');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('ErrorResourceFile');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('LocaleCode');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('Interbase TransIsolation');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('WaitOnLocks');
 if index>=0 then
  params.Delete(index);
 index:=params.IndexOfName('SQLDialect');
 if index>=0 then
 begin
  base.SQLDialect:=StrToInt(params.Values['SQLDialect']);
  params.Delete(index);
 end;
 index:=params.IndexOfName('RoleName');
 if index>=0 then
 begin
  base.SQLRole:=params.Values['RoleName'];
  params.Delete(index);
 end;
 index:=params.IndexOfName('user_name');
 if index>=0 then
 begin
  params.Add('USER NAME='+params.Values['user_name']);
  params.Delete(index);
 end;
 index:=params.IndexOfName('ServerCharSet');
 if index>=0 then
 begin
  base.Charset:=params.Values['ServerCharSet'];
  params.Delete(index);
 end;
end;
{$ENDIF}

procedure TRpDataInfoItem.SetDataUnions(Value:TStrings);
begin
 AssertCanModify(ClassName+'.DataUnions');
 FDataUnions.Assign(Value);
 Changed(False);
end;


procedure TRpDataInfoItem.SetDatabaseAlias(Value:string);
begin
 AssertCanModify(ClassName+'.DatabaseAlias');
 FDatabaseAlias:=AnsiUpperCase(Value);
 Changed(False);
end;

procedure TRpDataInfoItem.SetAlias(Value:string);
begin
 AssertCanModify(ClassName+'.Alias');
 Value:=AnsiUpperCase(Value);
 FAlias:=AnsiUpperCase(Value);
 Changed(False);
end;

procedure TRpDataInfoItem.SetDataSource(Value:string);
begin
 AssertCanModify(ClassName+'.DataSource');
 Value:=TRim(AnsiUpperCase(Value));
 FDataSource:=AnsiUpperCase(Value);
 Changed(False);
end;

procedure TRpDataInfoItem.SetSQL(Value:widestring);
begin
 AssertCanModify(ClassName+'.SQL');
 if FSQL<>Value then
 begin
  FSQLExplanation:='';
  FSQLExplanationError:='';
 end;
 FSQL:=Value;
 Changed(False);
end;

procedure TRpDataInfoItem.SetHubSchemaId(const Value: Int64);
begin
 AssertCanModify(ClassName+'.HubSchemaId');
 if FHubSchemaId=Value then
  Exit;
 FHubSchemaId:=Value;
 Changed(False);
end;

procedure TRpDataInfoItem.SetSchemaName(const Value: string);
begin
 AssertCanModify(ClassName+'.SchemaName');
 if FSchemaName=Value then
  Exit;
 FSchemaName:=Value;
 Changed(False);
end;

procedure TRpDataInfoItem.ReadHubSchemaId(Reader:TReader);
begin
 FHubSchemaId:=Reader.ReadInt64;
end;

procedure TRpDataInfoItem.WriteHubSchemaId(Writer:TWriter);
begin
 Writer.WriteInteger(FHubSchemaId);
end;

procedure TRpDataInfoItem.ReadSchemaName(Reader:TReader);
begin
 FSchemaName:=ReadWideString(Reader);
end;

procedure TRpDataInfoItem.WriteSchemaName(Writer:TWriter);
begin
 WriteWideString(Writer,FSchemaName);
end;

{ TRpDataInfoItem - IInterface }

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDataInfoItem.QueryInterface(constref IID: TGUID; out Obj): HResult; stdcall;
  {$ELSE}
function TRpDataInfoItem.QueryInterface(constref IID: TGUID; out Obj): HResult; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDataInfoItem.QueryInterface(const IID: TGUID; out Obj): HResult;
{$ENDIF}
begin
 if GetInterface(IID, Obj) then
  Result := 0
 else
  Result := E_NOINTERFACE;
end;

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDataInfoItem._AddRef: Integer; stdcall;
  {$ELSE}
function TRpDataInfoItem._AddRef: Integer; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDataInfoItem._AddRef: Integer;
{$ENDIF}
begin
 Result := -1;
end;

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDataInfoItem._Release: Integer; stdcall;
  {$ELSE}
function TRpDataInfoItem._Release: Integer; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDataInfoItem._Release: Integer;
{$ENDIF}
begin
 Result := -1;
end;

{ TRpDataInfoItem - IPropertiesItem }

procedure TRpDataInfoItem.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify(ClassName+'.'+propName);
 if SameText(propName, 'Name') then
 begin
  FName := value;
  exit;
 end;
 if SameText(propName, 'Alias') then
 begin
  SetAlias(value);
  exit;
 end;
 if SameText(propName, 'DatabaseAlias') then
 begin
  SetDatabaseAlias(value);
  exit;
 end;
 if SameText(propName, 'SQL') then
 begin
  SetSQL(value);
  exit;
 end;
 if SameText(propName, 'HubSchemaId') then
 begin
  SetHubSchemaId(value);
  exit;
 end;
 if SameText(propName, 'SchemaName') then
 begin
  SetSchemaName(value);
  exit;
 end;
 if SameText(propName, 'DataSource') then
 begin
  SetDataSource(value);
  exit;
 end;
 if SameText(propName, 'GroupUnion') then
 begin
  FGroupUnion := value;
  exit;
 end;
 if SameText(propName, 'OpenOnStart') then
 begin
  FOpenOnStart := value;
  exit;
 end;
 if SameText(propName, 'ParallelUnion') then
 begin
  FParallelUnion := value;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

function TRpDataInfoItem.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'Name') then
 begin
  Result := FName;
  exit;
 end;
 if SameText(propName, 'Alias') then
 begin
  Result := FAlias;
  exit;
 end;
 if SameText(propName, 'DatabaseAlias') then
 begin
  Result := FDatabaseAlias;
  exit;
 end;
 if SameText(propName, 'SQL') then
 begin
  Result := FSQL;
  exit;
 end;
 if SameText(propName, 'SQLExplanation') then
 begin
  Result := FSQLExplanation;
  exit;
 end;
 if SameText(propName, 'SQLExplanationError') then
 begin
  Result := FSQLExplanationError;
  exit;
 end;
 if SameText(propName, 'HubSchemaId') then
 begin
  Result := FHubSchemaId;
  exit;
 end;
 if SameText(propName, 'SchemaName') then
 begin
  Result := FSchemaName;
  exit;
 end;
 if SameText(propName, 'DataSource') then
 begin
  Result := FDataSource;
  exit;
 end;
 if SameText(propName, 'GroupUnion') then
 begin
  Result := FGroupUnion;
  exit;
 end;
 if SameText(propName, 'OpenOnStart') then
 begin
  Result := FOpenOnStart;
  exit;
 end;
 if SameText(propName, 'ParallelUnion') then
 begin
  Result := FParallelUnion;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

procedure TRpDataInfoItem.Assign(Source:TPersistent);
begin
 if Source is TRpDataInfoItem then
 begin
  FName:=TRpDataInfoItem(Source).FName;
  FAlias:=TRpDataInfoItem(Source).FAlias;
  FDatabaseAlias:=TRpDataInfoItem(Source).FDatabaseAlias;
  FDataSource:=TRpDataInfoItem(Source).FDataSource;
  FSQL:=TRpDataInfoItem(Source).FSQL;
  FSQLExplanation:=TRpDataInfoItem(Source).FSQLExplanation;
  FSQLExplanationError:=TRpDataInfoItem(Source).FSQLExplanationError;
  FHubSchemaId:=TRpDataInfoItem(Source).FHubSchemaId;
  FSchemaName:=TRpDataInfoItem(Source).FSchemaName;
  FMyBaseFilename:=TRpDataInfoItem(Source).FMyBaseFilename;
  FMyBaseFields:=TRpDataInfoItem(Source).FMyBaseFields;
  FMyBaseIndexFields:=TRpDataInfoItem(Source).FMyBaseIndexFields;
  FBDEIndexFields:=TRpDataInfoItem(Source).FBDEIndexFields;
  FBDEMasterFields:=TRpDataInfoItem(Source).FBDEMasterFields;
  FMyBaseMasterFields:=TRpDataInfoItem(Source).FMyBaseMasterFields;
  FBDEIndexName:=TRpDataInfoItem(Source).FBDEIndexName;
  FBDEFilter:=TRpDataInfoItem(Source).FBDEFilter;
  FBDETable:=TRpDataInfoItem(Source).FBDETable;
  FBDEType:=TRpDataInfoItem(Source).FBDEType;
  FDataUnions.Assign(TRpDataInfoItem(Source).FDataUnions);
  FGroupUnion:=TRpDataInfoItem(Source).FGroupUnion;
  FBDEFirstRange:=TRpDataInfoItem(Source).FBDEFirstRange;
  FBDELastRange:=TRpDataInfoItem(Source).FBDELastRange;
  FOpenOnStart:=TRpDataInfoItem(Source).FOpenOnStart;
  FParallelUnion:=TRpDataInfoItem(Source).FParallelUnion;
 end
 else
  inherited Assign(Source);
end;

constructor TRpDataInfoList.Create(rep:TComponent);
begin
 inherited Create(TRpDataInfoItem);
 FReport:=rep;
end;

destructor TRpDataInfoList.Destroy;
begin
 EndDataCalls;
 inherited Destroy;
end;

{$IFDEF RPDATACALLS}
// Zeos has AbortOperation since the version 8
{$IFDEF USEZEOS}
{$IF DECLARED(ZEOS_MAJOR_VERSION) and (ZEOS_MAJOR_VERSION >= 8)}
 {$DEFINE RPZEOSABORT}
{$IFEND}
{$ENDIF}

const
 // A call that ends before this (most of them) is waited without calling the
 // progress event
 DATACALL_QUIET=20;
 // The progress event is called every so many milliseconds while it runs (the
 // report limits what it shows)
 DATACALL_STEP=50;
 // A row that takes longer than this makes the next ones be read in the
 // helper thread
 SLOW_ROW=50;
 SLOW_ROWS=200;

type
 // Runs one call at a time; it lives as long as the report runs, so the
 // details opened again for each row of their master do not create threads
 TRpDataCallThread=class(TThread)
  private
   FCall:TRpDataCall;
   FStartCall,FCallDone:TEvent;
   FError:TObject;
  protected
   procedure Execute;override;
  public
   constructor Create;
   destructor Destroy;override;
   procedure StartCall(ACall:TRpDataCall);
   function WaitCall(millis:LongWord):Boolean;
   // What the call raised, for the thread that waits
   function TakeError:TObject;
  end;

constructor TRpDataCallThread.Create;
begin
 FStartCall:=TEvent.Create(nil,false,false,'');
 FCallDone:=TEvent.Create(nil,false,false,'');
 inherited Create(false);
end;

destructor TRpDataCallThread.Destroy;
begin
 Terminate;
 FStartCall.SetEvent;
 inherited Destroy;
 FStartCall.Free;
 FCallDone.Free;
 FError.Free;
end;

procedure TRpDataCallThread.Execute;
begin
 while not Terminated do
 begin
  FStartCall.WaitFor($FFFFFFFF);
  if Terminated then
   break;
  try
   FCall;
  except
   FError:=TObject(AcquireExceptionObject);
  end;
  FCallDone.SetEvent;
 end;
end;

procedure TRpDataCallThread.StartCall(ACall:TRpDataCall);
begin
 FCall:=ACall;
 FStartCall.SetEvent;
end;

function TRpDataCallThread.WaitCall(millis:LongWord):Boolean;
begin
 Result:=FCallDone.WaitFor(millis)=wrSignaled;
end;

function TRpDataCallThread.TakeError:TObject;
begin
 Result:=FError;
 FError:=nil;
end;

// A program for Unix made with Free Pascal has threads only when it uses
// cthreads
function ThreadsAvailable:Boolean;
{$IFDEF FPC}
{$IFDEF UNIX}
var
 manager:TThreadManager;
{$ENDIF}
{$ENDIF}
begin
 Result:=true;
{$IFDEF FPC}
{$IFDEF UNIX}
 Result:=GetThreadManager(manager) and Assigned(manager.DoneManager);
{$ENDIF}
{$ENDIF}
end;

function DataCallTicks:Int64;
begin
{$IFDEF FPC}
 Result:=GetTickCount64;
{$ELSE}
 Result:=TThread.GetTickCount;
{$ENDIF}
end;

procedure TRpDataInfoList.RunDataCall(ACall,AAbort:TRpDataCall);
var
 callthread:TRpDataCallThread;
 docancel:boolean;
 callerror,eventerror:TObject;
begin
 // A call inside the progress event of another one can not use its connection
 if FCallRunning then
  Raise ERpOperationAborted.Create;
 if (not Assigned(FOnDataWait)) or (not ThreadsAvailable) then
 begin
  ACall;
  exit;
 end;
 if not Assigned(FCallThread) then
  FCallThread:=TRpDataCallThread.Create;
 callthread:=TRpDataCallThread(FCallThread);
 docancel:=false;
 eventerror:=nil;
 FCallStopped:=false;
 FCallAbort:=AAbort;
 FCallRunning:=true;
 callthread.StartCall(ACall);
 if not callthread.WaitCall(DATACALL_QUIET) then
 begin
  repeat
   if not docancel then
   begin
    try
     FOnDataWait(Self,docancel);
    except
     // The call must end before anything else is done with its connection
     eventerror:=TObject(AcquireExceptionObject);
     docancel:=true;
    end;
   end;
   // Closed from the event: StopDataCall waited for the end of the call
   if FCallStopped then
    break;
   // Once is not enough: it does nothing between two steps of the query
   if docancel then
    AAbort;
  until callthread.WaitCall(DATACALL_STEP);
 end;
 FCallRunning:=false;
 callerror:=callthread.TakeError;
 if Assigned(eventerror) then
 begin
  callerror.Free;
  Raise eventerror;
 end;
 if docancel or FCallStopped then
 begin
  callerror.Free;
  Raise ERpOperationAborted.Create;
 end;
 if Assigned(callerror) then
  Raise callerror;
end;

procedure TRpDataInfoList.StopDataCall;
begin
 if (not FCallRunning) or FCallStopped then
  exit;
 repeat
  FCallAbort;
 until TRpDataCallThread(FCallThread).WaitCall(DATACALL_STEP);
 FCallStopped:=true;
end;

procedure TRpDataInfoList.EndDataCalls;
begin
 StopDataCall;
 // From the progress event of a call the thread is still needed
 if not FCallRunning then
  FreeAndNil(FCallThread);
end;
{$ELSE}
procedure TRpDataInfoList.RunDataCall(ACall,AAbort:TRpDataCall);
begin
 ACall;
end;

procedure TRpDataInfoList.StopDataCall;
begin
end;

procedure TRpDataInfoList.EndDataCalls;
begin
end;
{$ENDIF}

procedure TRpDatabaseInfoItem.AbortCalls;
begin
{$IFDEF RPDATACALLS}
 try
  case FDriver of
   rpfiredac:
    begin
{$IFDEF FIREDAC}
     if Assigned(FFDInternalConnection) and (FFDConnection=FFDInternalConnection) then
      FFDInternalConnection.AbortJob(false);
{$ENDIF}
    end;
   rpdatazeos:
    begin
{$IFDEF RPZEOSABORT}
     if Assigned(FZInternalDatabase) and (FZConnection=FZInternalDatabase) and
      FZInternalDatabase.Connected then
      FZInternalDatabase.AbortOperation;
{$ENDIF}
    end;
   rpdbHttp:
    begin
     if Assigned(FHttpDatabase) then
     begin
{$IFDEF MSWINDOWS}
      if Assigned(RpDatasetDirectAbort) then
       RpDatasetDirectAbort(FHttpDatabase);
{$ENDIF}
      FHttpDatabase.AbortRequest;
     end;
    end;
  end;
 except
  // The query ended meanwhile, or the client library can not cut it: it is
  // waited for
 end;
{$ENDIF}
end;

// The connection must be the one of the report: the one of the application may
// be used by the application in this thread (a timer) while the query runs
function TRpDataInfoItem.CanWaitInThread(baseinfo:TRpDatabaseInfoItem):Boolean;
{$IFDEF RPZEOSABORT}
var
 protocol:string;
{$ENDIF}
begin
 Result:=false;
{$IFDEF RPDATACALLS}
 case baseinfo.Driver of
  rpfiredac:
   begin
{$IFDEF FIREDAC}
    Result:=Assigned(baseinfo.FFDInternalConnection) and
     (baseinfo.FFDConnection=baseinfo.FFDInternalConnection);
{$ENDIF}
   end;
  rpdatazeos:
   begin
{$IFDEF RPZEOSABORT}
    if Assigned(baseinfo.FZInternalDatabase) and
     (baseinfo.FZConnection=baseinfo.FZInternalDatabase) then
    begin
     // The objects of ADO and OLE DB belong to the thread that made them
     protocol:=LowerCase(Copy(baseinfo.FZConnection.Protocol,1,3));
     Result:=(protocol<>'ado') and (protocol<>'ole');
    end;
{$ENDIF}
   end;
 end;
{$ENDIF}
end;

// The detail queries that follow this dataset are opened again inside its Next:
// 0 there is none, 1 they can run in the helper thread, 2 some can not
function TRpDataInfoItem.DetailLinks:integer;
var
 i:integer;
 list:TRpDataInfoList;
 item:TRpDataInfoItem;
begin
 list:=TRpDataInfoList(Collection);
 if FDetailLinksVersion<>list.FLinksVersion then
 begin
  FDetailLinks:=0;
  for i:=0 to list.Count-1 do
  begin
   item:=list.Items[i];
   if (item=Self) or (not Assigned(item.FMasterSource)) then
    continue;
   if item.FMasterSource.DataSet<>FDataset then
    continue;
   if item.FCanWait then
   begin
    if item.DetailLinks=2 then
     FDetailLinks:=2;
   end
   else
    // In memory: a filter of its rows
    if not (item.FDataset is TRpMemDataSet) then
     FDetailLinks:=2;
   if FDetailLinks=2 then
    break;
   FDetailLinks:=1;
  end;
  FDetailLinksVersion:=list.FLinksVersion;
 end;
 Result:=FDetailLinks;
end;

function TRpDataInfoItem.RowMayWait:Boolean;
{$IFDEF FIREDAC}
var
 query:TFDQuery;
{$ENDIF}
begin
 case DetailLinks of
  1:
   Result:=true;
  2:
   Result:=false;
  else
  begin
   Result:=FSlowRows>0;
{$IFDEF FIREDAC}
   if (not Result) and (FDataset is TFDQuery) then
   begin
    query:=TFDQuery(FDataset);
    // The last row of the block that FireDAC has: Next brings another block
    if (not query.SourceEOF) and Assigned(query.SourceView) then
     Result:=query.RecNo>=query.SourceView.Rows.Count;
   end;
{$ENDIF}
  end;
 end;
end;

procedure TRpDataInfoItem.CallOpen;
begin
 FSQLInternalQuery.Active:=true;
end;

procedure TRpDataInfoItem.CallNext;
{$IFDEF RPDATACALLS}
var
 started:Int64;
{$ENDIF}
begin
{$IFDEF RPDATACALLS}
 started:=DataCallTicks;
 FDataset.Next;
 if DataCallTicks-started>SLOW_ROW then
  FSlowRows:=SLOW_ROWS
 else
  if FSlowRows>0 then
   dec(FSlowRows);
{$ELSE}
 FDataset.Next;
{$ENDIF}
end;

procedure TRpDataInfoItem.CallPrior;
begin
 FDataset.Prior;
end;

procedure TRpDataInfoItem.NextRecord;
var
 list:TRpDataInfoList;
begin
 list:=TRpDataInfoList(Collection);
 if FCanWait and Assigned(list.FOnDataWait) and (FDataset=FSQLInternalQuery) then
 begin
  if RowMayWait then
   list.RunDataCall(CallNext,TRpDatabaseInfoItem(FDBInfoList.ItemByName(FDatabaseAlias)).AbortCalls)
  else
   CallNext;
 end
 else
  FDataset.Next;
end;

procedure TRpDataInfoItem.PriorRecord;
var
 list:TRpDataInfoList;
begin
 list:=TRpDataInfoList(Collection);
 // The previous row is in memory, but the details follow it
 if FCanWait and Assigned(list.FOnDataWait) and (FDataset=FSQLInternalQuery) and
  (DetailLinks=1) then
  list.RunDataCall(CallPrior,TRpDatabaseInfoItem(FDBInfoList.ItemByName(FDatabaseAlias)).AbortCalls)
 else
  FDataset.Prior;
end;

procedure TRpDataInfoItem.ReadRows(ACount:integer);
var
 list:TRpDataInfoList;
begin
 list:=TRpDataInfoList(Collection);
 if Assigned(list.FOnDataRead) then
  list.FOnDataRead(list,FAlias,ACount);
end;

function TRpDataInfoItem.MemoryRecordCount:integer;
var
 data:TDataset;
begin
 Result:=-1;
 data:=FDataset;
 if not Assigned(data) then
  exit;
 if not (data is TRpMemDataSet) then
  exit;
 if (not data.Active) or data.Filtered then
  exit;
 if Assigned(TRpMemDataSet(data).MasterSource) then
  exit;
{$IFNDEF FPC}
{$IFNDEF USERPFDMEM}
 // It brings its records in packets
 if TRpMemDataSet(data).PacketRecords>=0 then
  exit;
{$ENDIF}
{$ENDIF}
 Result:=data.RecordCount;
end;


function TRpDataInfoList.GetItem(Index:Integer):TRpDataInfoItem;
begin
 Result:=TRpDataInfoItem(inherited GetItem(index));
end;

procedure TRpDataInfoList.SetItem(index:integer;Value:TRpDataInfoItem);
begin
 AssertCanModify('DataInfo.SetItem');
 inherited SetItem(Index,Value);
end;

function TRpDataInfoList.Add(alias:string):TRpDataInfoItem;
begin
 AssertCanModify('DataInfo.Add');
 // Then function is defined by the class TCollectionItem
 alias:=AnsiUpperCase(alias);
 if Indexof(alias)>=0 then
  Raise Exception.Create(SRpAliasExists+' '+alias);
 Result:=TRpDataInfoItem(inherited Add);
 Result.Alias:=alias;
end;

procedure TRpDataInfoList.Swap(index1, index2: integer);
var
 newItem: TRpDataInfoItem;
begin
 AssertCanModify('DataInfo.Swap');
 newItem := TRpDataInfoItem(inherited Add);
 newItem.Assign(GetItem(index1));
 SetItem(index1, GetItem(index2));
 SetItem(index2, newItem);
 Delete(Count-1);
end;


function TRpDataInfoList.IndexOf(Value:string):integer;
var
 i:integer;
begin
 Value:=AnsiUpperCase(Value);
 Result:=-1;
 i:=0;
 While i<count do
 begin
  if items[i].FAlias=Value then
  begin
   Result:=i;
   break;
  end;
  inc(i);
 end;
end;

// Database info

function TRpDatabaseInfoItem.GetHttpHubDatabaseId: Int64;
begin
  if (FDriver = rpdbHttp) and Assigned(FHttpDatabase) then
    Result := FHttpDatabase.HubDatabaseId
  else
    Result := 0;
end;

procedure TRpDatabaseInfoItem.SetAlias(Value:string);
begin
 AssertCanModify(ClassName+'.Alias');
 Value:=AnsiUpperCase(Value);
 FAlias:=AnsiUpperCase(Value);
 Changed(False);
end;

destructor TRpDatabaseInfoList.Destroy;
begin
 inherited Destroy;
end;


destructor TRpDatabaseInfoItem.Destroy;
begin
{$IFDEF USESQLEXPRESS}
 FSQLInternalConnection.free;
{$ENDIF}
{$IFDEF USEIBX}
 if Assigned(FIBInternalDatabase) then
 begin
  FIBInternalDatabase.Free;
 end;
 if Assigned(FIBInternalTransaction) then
 begin
  FIBInternalTransaction.Free;
 end;
{$ENDIF}
{$IFDEF FIREDAC}
 if Assigned(FFDInternalConnection) then
 begin
  FFDInternalConnection.Free;
 end;
 if Assigned(FFDInternalTransaction) then
 begin
  FFDInternalTransaction.Free;
 end;
{$ENDIF}
{$IFDEF FPC}
 if Assigned(FSQLDBInternalConnection) then
 begin
  FSQLDBInternalConnection.Free;
  FSQLDBInternalConnection := nil;
 end;
 if Assigned(FSQLDBInternalTransaction) then
 begin
  FSQLDBInternalTransaction.Free;
  FSQLDBInternalTransaction := nil;
 end;
{$ENDIF}
{$IFDEF USEZEOS}
 if Assigned(FZInternalDatabase) then
 begin
  FZInternalDatabase.Free;
 end;
{$ENDIF}
{$IFDEF USEIBO}
 if Assigned(FIBODatabase) then
 begin
  FIBODatabase.Free;
 end;
{$ENDIF}
{$IFDEF USEBDE}
 if CreatedBDE then
  FBDEDatabase.free;
{$ENDIF}
{$IFDEF USEADO}
 FADOConnection.free;
{$ENDIF}
 if Assigned(ConAdmin) then
 begin
  ConAdmin.free;
  ConAdmin:=nil;
 end;
 if Assigned(FHttpDatabase) then
 begin
  FHttpDatabase.Free;
  FHttpDatabase:=nil;
 end;
 inherited Destroy;
end;


procedure TRpDatabaseInfoItem.SetLoadParams(Value:boolean);
begin
 AssertCanModify(ClassName+'.LoadParams');
 FLoadParams:=Value;
 Changed(False);
end;

procedure TRpDatabaseInfoItem.SetLoadDriverParams(Value:boolean);
begin
 AssertCanModify(ClassName+'.LoadDriverParams');
 FLoadDriverParams:=Value;
 Changed(False);
end;

procedure TRpDatabaseInfoItem.SetLoginPrompt(Value:boolean);
begin
 AssertCanModify(ClassName+'.LoginPrompt');
 FLoginPrompt:=Value;
 Changed(False);
end;


procedure TRpDatabaseInfoItem.SetConfigFile(Value:string);
begin
 AssertCanModify(ClassName+'.ConfigFile');
 FConfigFile:=Value;
 Changed(False);
end;

{ TRpDatabaseInfoItem - IInterface }

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDatabaseInfoItem.QueryInterface(constref IID: TGUID; out Obj): HResult; stdcall;
  {$ELSE}
function TRpDatabaseInfoItem.QueryInterface(constref IID: TGUID; out Obj): HResult; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDatabaseInfoItem.QueryInterface(const IID: TGUID; out Obj): HResult;
{$ENDIF}
begin
 if GetInterface(IID, Obj) then
  Result := 0
 else
  Result := E_NOINTERFACE;
end;

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDatabaseInfoItem._AddRef: Integer; stdcall;
  {$ELSE}
function TRpDatabaseInfoItem._AddRef: Integer; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDatabaseInfoItem._AddRef: Integer;
{$ENDIF}
begin
 Result := -1;
end;

{$IFDEF FPC}
  {$IFDEF MSWINDOWS}
function TRpDatabaseInfoItem._Release: Integer; stdcall;
  {$ELSE}
function TRpDatabaseInfoItem._Release: Integer; cdecl;
  {$ENDIF}
{$ELSE}
function TRpDatabaseInfoItem._Release: Integer;
{$ENDIF}
begin
 Result := -1;
end;

{ TRpDatabaseInfoItem - IPropertiesItem }

procedure TRpDatabaseInfoItem.SetItemProperty(const propName: string; const value: Variant);
begin
 AssertCanModify(ClassName+'.'+propName);
 if SameText(propName, 'Name') then
 begin
  FName := value;
  exit;
 end;
 if SameText(propName, 'Alias') then
 begin
  SetAlias(value);
  exit;
 end;
 if SameText(propName, 'Driver') then
 begin
  FDriver := TRpDbDriver(Integer(value));
  exit;
 end;
 if SameText(propName, 'ConfigFile') then
 begin
  SetConfigFile(value);
  exit;
 end;
 if SameText(propName, 'LoginPrompt') then
 begin
  SetLoginPrompt(value);
  exit;
 end;
 if SameText(propName, 'LoadParams') then
 begin
  SetLoadParams(value);
  exit;
 end;
 if SameText(propName, 'LoadDriverParams') then
 begin
  SetLoadDriverParams(value);
  exit;
 end;
 if SameText(propName, 'ADOConnectionString') then
 begin
  FADOConnectionString := value;
  exit;
 end;
 if SameText(propName, 'ProviderFactory') then
 begin
  ProviderFactory := value;
  exit;
 end;
 if SameText(propName, 'DotNetDriver') then
 begin
  DotNetDriver := value;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

function TRpDatabaseInfoItem.GetItemProperty(const propName: string): Variant;
begin
 if SameText(propName, 'Name') then
 begin
  Result := FName;
  exit;
 end;
 if SameText(propName, 'Alias') then
 begin
  Result := FAlias;
  exit;
 end;
 if SameText(propName, 'Driver') then
 begin
  Result := Integer(FDriver);
  exit;
 end;
 if SameText(propName, 'ConfigFile') then
 begin
  Result := FConfigFile;
  exit;
 end;
 if SameText(propName, 'LoginPrompt') then
 begin
  Result := FLoginPrompt;
  exit;
 end;
 if SameText(propName, 'LoadParams') then
 begin
  Result := FLoadParams;
  exit;
 end;
 if SameText(propName, 'LoadDriverParams') then
 begin
  Result := FLoadDriverParams;
  exit;
 end;
 if SameText(propName, 'ADOConnectionString') then
 begin
  Result := FADOConnectionString;
  exit;
 end;
 if SameText(propName, 'ProviderFactory') then
 begin
  Result := ProviderFactory;
  exit;
 end;
 if SameText(propName, 'DotNetDriver') then
 begin
  Result := DotNetDriver;
  exit;
 end;
 raise Exception.CreateFmt('Unknown property %s in %s', [propName, ClassName]);
end;

procedure TRpDatabaseInfoItem.Assign(Source:TPersistent);
begin
 if Source is TRpDatabaseInfoItem then
 begin
  FName:=TRpDatabaseInfoItem(Source).FName;
  FAlias:=TRpDatabaseInfoItem(Source).FAlias;
  FLoadParams:=TRpDatabaseInfoItem(Source).FLoadParams;
  FLoginPrompt:=TRpDatabaseInfoItem(Source).FLoginPrompt;
  FLoadDriverParams:=TRpDatabaseInfoItem(Source).FLoadDriverParams;
  FConfigFile:=TRpDatabaseInfoItem(Source).FConfigFile;
  FDriver:=TRpDatabaseInfoItem(Source).FDriver;
  FADOConnectionString:=TRpDatabaseInfoItem(Source).FADOConnectionString;
  FReportTable:=TRpDatabaseInfoItem(Source).FReportTable;
  FReportField:=TRpDatabaseInfoItem(Source).FReportField;
  FReportSearchField:=TRpDatabaseInfoItem(Source).FReportSearchField;
  FReportGroupsTable:=TRpDatabaseInfoItem(Source).FReportGroupsTable;
  DotNetDriver:=TRpDatabaseInfoItem(Source).DotNetDriver;
  ProviderFactory:=TRpDatabaseInfoItem(Source).ProviderFactory;
 end
 else
  inherited Assign(Source);
end;

constructor TRpDatabaseInfoList.Create(rep:TComponent);
begin
 inherited Create(TRpDatabaseInfoItem);
 FReport:=rep;
end;

function TRpDatabaseInfoList.GetItem(Index:Integer):TRpDatabaseInfoItem;
begin
 Result:=TRpDatabaseInfoItem(inherited GetItem(index));
end;

procedure TRpDatabaseInfoList.SetItem(index:integer;Value:TRpDatabaseInfoItem);
begin
 AssertCanModify('DatabaseInfo.SetItem');
 inherited SetItem(Index,Value);
end;

function TRpDatabaseInfoList.Add(alias:string):TRpDatabaseInfoItem;
begin
 AssertCanModify('DatabaseInfo.Add');
 // Then function is defined by teh class TCollectionItem
 alias:=AnsiUpperCase(alias);
 if Indexof(alias)>=0 then
  Raise Exception.Create(SRpAliasExists);
 Result:=TRpDatabaseInfoItem(inherited Add);
 Result.Alias:=alias;
end;

function TRpDatabaseInfoList.IndexOf(Value:string):integer;
var
 i:integer;
begin
 Value:=AnsiUppercase(Value);
 Result:=-1;
 i:=0;
 While i<count do
 begin
  if items[i].FAlias=Value then
  begin
   Result:=i;
   break;
  end;
  inc(i);
 end;
end;

constructor TRpDatabaseinfoitem.Create(Collection:TCollection);
begin
 inherited Create(Collection);

 FLoadParams:=true;
 FLoadDriverParams:=true;
 FDriver:=rpdatadbexpress;
 FReportTable:='REPMAN_REPORTS';
 FReportGroupsTable:='REPMAN_GROUPS';
 FReportSearchField:='REPORT_NAME';
 FReportField:='REPORT';
end;

procedure TRpDatabaseinfoitem.UpdateConAdmin;
var
 aparam:TRpParam;
 report:TRpReport;
begin
 if Assigned(ConAdmin) then
 begin
  ConAdmin.Free;
  ConAdmin:=nil;
 end;
 ConAdmin:=TRpConnAdmin.Create;
 if TRpDataInfoList(Collection).FReport is TRpReport then
 begin
  report:=TRpDataInfoList(Collection).FReport As TRpReport;
  aparam:=report.Params.FindParam('DBXCONNECTIONS');
  if Assigned(aparam) then
  begin
   ConAdmin.DBXConnectionsOverride:=aparam.AsString;
   ConAdmin.LoadConfig;
  end;
  aparam:=report.Params.FindParam('DBXDRIVERS');
  if Assigned(aparam) then
  begin
   ConAdmin.DBXDriversOverride:=aparam.AsString;
   ConAdmin.LoadConfig;
  end;
 end;
end;

procedure TRpDatabaseinfoitem.LoadConnectionParams(AParams: TStrings);
begin
 if AParams = nil then
  Exit;
 if not Assigned(ConAdmin) then
  UpdateConAdmin;
 AParams.Clear;
 ConAdmin.GetConnectionParams(Alias, AParams);
end;

function RpEnsureAgentConnections(ADatabases:TRpDatabaseInfoList;
  AHubDatabaseId:Int64;const AApiKey:string):Integer;
var
 i:integer;
 item:TRpDatabaseInfoItem;
 params:TStringList;
begin
 Result:=0;
 if (ADatabases=nil) or (AHubDatabaseId<=0) then
  exit;
 params:=TStringList.Create;
 try
  for i:=0 to ADatabases.Count-1 do
  begin
   item:=ADatabases.Items[i];
   if (item.Driver<>rpdbHttp) or (not item.LoadParams) then
    continue;
   // The connections file of the report (DBXCONNECTIONS parameter), read
   // again: each connection has its own copy and another one may have
   // written the file meanwhile
   if not Assigned(item.ConAdmin) then
    item.UpdateConAdmin
   else
    item.ConAdmin.LoadConfig;
   item.ConAdmin.GetConnectionParams(item.Alias,params);
   // A connection of the file with its Hub database is left as it is
   if StrToInt64Def(params.Values['HubDatabaseId'],0)>0 then
    continue;
   if not item.ConAdmin.config.SectionExists(item.Alias) then
    item.ConAdmin.AddConnection(item.Alias,'Reportman AI Agent');
   item.ConAdmin.config.WriteString(item.Alias,'HubDatabaseId',IntToStr(AHubDatabaseId));
   if (Trim(AApiKey)<>'') and (Trim(params.Values['ApiKey'])='') then
    item.ConAdmin.config.WriteString(item.Alias,'ApiKey',Trim(AApiKey));
   item.ConAdmin.SaveConfig;
   // A connection opened before without them reads them again
   item.DisConnect;
   Inc(Result);
  end;
 finally
  params.Free;
 end;
end;

function RpAgentConnectionProblem(ADatabase:TRpDatabaseInfoItem;
  out AMessage:string):Boolean;
var
 params:TStringList;
begin
 Result:=False;
 AMessage:='';
 if (ADatabase=nil) or (ADatabase.Driver<>rpdbHttp) then
  exit;
 params:=TStringList.Create;
 try
  if ADatabase.LoadParams then
  begin
   // Changed meanwhile by the connections dialog or the connection wizard
   ADatabase.UpdateConAdmin;
   ADatabase.LoadConnectionParams(params);
  end;
  if StrToInt64Def(params.Values['HubDatabaseId'],0)<=0 then
   AMessage:=Format(SRpAgentNotConfigured,[ADatabase.Alias]);
  Result:=AMessage<>'';
  // The next Connect reads the connections file again
  if Result then
   ADatabase.DisConnect;
 finally
  params.Free;
 end;
end;


{$IFDEF USEADO}
procedure TRpDatabaseinfoitem.SetADOConnection(Value:TADOConnection);
begin
 FProvidedADOConnection:=Value;
end;

function TRpDatabaseinfoitem.GetADOConnection:TADOConnection;
begin
 if Assigned(FProvidedADOConnection) then
  Result:=FProvidedADOConnection
 else
 begin
  if Not Assigned(FADOConnection) then
  begin
    FADOConnection:=TADOConnection.Create(nil);
    FADOConnection.KeepConnection:=true;
    // Keep connection=false fails when using ADO and parameters
    //FADOConnection.KeepConnection:=false;
    FADOConnection.Mode:=cmRead;
  end;
  Result:=FADOConnection;
 end;
end;

{$ENDIF}

procedure MergeList(source,destination:TStrings);
var
 i:integer;
 index:integer;
 aname:string;
begin
 for i:=0 to source.Count-1 do
 begin
  aname:=source.Names[i];
  index:=destination.IndexOfName(aname);
  if index>=0 then
  begin
   destination.Strings[index]:=source.Strings[i];
  end
  else
   destination.Add(source.Strings[i]);
 end;
end;

function RpIsRelativeFileName(const AName:string):Boolean;
begin
 Result:=(AName<>'') and (AName[1]<>'/') and (AName[1]<>'\') and
  not ((Length(AName)>1) and (AName[2]=':'));
end;

// The file of the SQLite database of the connection when its name is
// relative (the samples: DBPARAM_DATABASE=samples.db): in the folder of the
// report first, then from the current folder and, in the FPC build, in the
// folders the designer knows and in the development tree. A relative
// database of a report loaded from a file that is in none of them raises an
// error that names the connection and the folders: SQLite would create an
// empty one, and the report would only say that a table does not exist.
// An absolute name, and a relative one without a report folder (the report
// library, which creates its database), are left to SQLite as before, as
// are the special names (memory, URI, FireDAC macros).
function TRpDatabaseInfoItem.ResolveSQLiteDatabase(const ADatabase:string):string;
var
 candidates:TStringList;
 report:TComponent;
 dbName,searched,folder:string;
 i:integer;

 procedure AddCandidate(const AName:string);
 var
  j:integer;
 begin
  // Two names of the same file (a relative one and a folder) are one
  for j:=0 to candidates.Count-1 do
   if ExpandFileName(candidates[j])=ExpandFileName(AName) then
    exit;
  candidates.Add(AName);
 end;

begin
 Result:=ADatabase;
 if (ADatabase='') or (ADatabase=':memory:') or (Pos('$(',ADatabase)>0) or
  SameText(Copy(ADatabase,1,5),'file:') then
  exit;
{$IFDEF MSWINDOWS}
 dbName:=StringReplace(ADatabase,'/','\',[rfReplaceAll]);
{$ELSE}
 dbName:=StringReplace(ADatabase,'\','/',[rfReplaceAll]);
{$ENDIF}
 if not RpIsRelativeFileName(dbName) then
 begin
  Result:=dbName;
  exit;
 end;
 report:=nil;
 if Assigned(Collection) then
  report:=TRpDatabaseInfoList(Collection).FReport;
 folder:='';
 if report is TRpBaseReport then
  folder:=TRpBaseReport(report).ReportFolder;
 candidates:=TStringList.Create;
 try
  if folder<>'' then
   AddCandidate(IncludeTrailingPathDelimiter(folder)+dbName);
  if RpReportFolder<>'' then
   AddCandidate(IncludeTrailingPathDelimiter(RpReportFolder)+dbName);
  AddCandidate(dbName);
{$IFDEF FPC}
  if RpSamplesFolder<>'' then
   AddCandidate(IncludeTrailingPathDelimiter(RpSamplesFolder)+ExtractFileName(dbName));
  // The development tree
  AddCandidate(ExtractFileName(dbName));
  AddCandidate('repman'+PathDelim+'repsamples'+PathDelim+ExtractFileName(dbName));
  AddCandidate('..'+PathDelim+'..'+PathDelim+'..'+PathDelim+'repman'+PathDelim+
   'repsamples'+PathDelim+ExtractFileName(dbName));
{$ENDIF}
  searched:='';
  for i:=0 to candidates.Count-1 do
  begin
   if FileExists(candidates[i]) then
   begin
    Result:=candidates[i];
    exit;
   end;
   if searched<>'' then
    searched:=searched+', ';
   searched:=searched+ExpandFileName(candidates[i]);
  end;
 finally
  candidates.Free;
 end;
 // Without the folder of a report, SQLite creates it as before
 if folder='' then
 begin
  Result:=dbName;
  exit;
 end;
 Raise Exception.Create(Format(TranslateStr(2019,
  'The SQLite database %s of the connection %s was not found. Searched: %s'),
  [ADatabase,Alias,searched]));
end;

// A connection shared with .NET without its Delphi parameters: the designer
// asks for them (RpDotNetConnectionSetup) or it is not opened with the
// proposed ones without asking
procedure RpCheckDotNetConnection(AItem:TRpDatabaseInfoItem);
begin
 if not Assigned(AItem.ConAdmin) then
  AItem.UpdateConAdmin;
 if not AItem.ConAdmin.IsDotNetConnection(AItem.Alias) then
  exit;
 if AItem.ConAdmin.DotNetHasDelphiParams(AItem.Alias) then
  exit;
 if Assigned(RpDotNetConnectionSetup) and
  RpDotNetConnectionSetup(AItem.ConAdmin,AItem.Alias) and
  AItem.ConAdmin.DotNetHasDelphiParams(AItem.Alias) then
  exit;
 Raise Exception.Create(Format(SRpDotNetNotDefined,[AItem.Alias,
  AItem.ConAdmin.GetDotNetDescription(AItem.Alias)]));
end;

procedure TRpDatabaseinfoitem.Connect(params:TRpParamList);
var
 conname:string;
 paramname:String;
 index:integer;
 alist,alist2:TStringList;
 paramlist:TStringList;
 i:integer;
{$IFDEF USEADO}
 report:TRpBasereport;
{$ENDIF}
{$IFDEF USESQLEXPRESS}
 funcname,drivername,vendorlib,libraryname:string;
{$ENDIF}
{$IFDEF USEZEOS}
  transiso:String;
{$ENDIF}
{$IFDEF USEBDE}
 AlreadyOpen:boolean;
 OpenedName:string;
 FOpenedDatabase:TDatabase;
 ASession:TSession;
 adparams:TStrings;
{$ENDIF}
{$IFDEF FPC}
 driverId, dbName, dbNameAlt, prot, iniPath: string;
 candidatesIni: array[0..3] of string;
 iniLocal: TMemIniFile;
{$ENDIF}
begin
 paramlist:=TStringList.Create;
 try
   if Assigned(params) then
   begin
    for i:=0 to params.COunt-1 do
    begin
     paramname:=params.Items[i].Name;
     if Copy(paramname,1,8)='DBPARAM_' then
     begin
      paramlist.Add(Copy(paramname,9,Length(paramname))+
       '='+params.Items[i].AsString);
     end;
     if Copy(paramname,1,8+Length(alias)+1)=Alias+'_DBPARAM_' then
     begin
      paramlist.Add(Copy(paramname,10+Length(alias),Length(paramname)-1)+
       '='+params.Items[i].AsString);
     end;
    end;
   end;
   // A connection of this computer shared with .NET opens with its own
   // Delphi parameters, asked for the first time (a test gives them all)
   if FLoadParams and (FDriver in [rpdatadbexpress,rpdataibx,rpdatazeos,
    rpdataibo,rpfiredac]) and (paramlist.IndexOfName('DriverName')<0) then
    RpCheckDotNetConnection(Self);
   case Fdriver of
    rpdatadbexpress:
     begin
  {$IFDEF USESQLEXPRESS}
       if Not Assigned(FSQLConnection) then
       begin
        if Not Assigned(FSQLInternalConnection) then
         FSQLInternalConnection:=TSQLConnection.Create(nil);
        FSQLConnection:=FSQLInternalConnection;
       end;
       if FSQLCOnnection.Connected then
        exit;
       FSQLConnection.LoginPrompt:=FLoginPrompt;
       conname:=alias;
       FSQLConnection.ConnectionName:=alias;
       // Load Connection parameters
       if (FLoadParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        alist:=TStringList.Create;
        try
         ConAdmin.GetConnectionParams(conname,alist);
         FSQLConnection.Params.Assign(alist);
        finally
         alist.free;
        end;
       end;
       index:=paramlist.IndexOfName('CONNECTIONNAME');
       if (index>=0) then
       begin
        FSQLConnection.ConnectionName:=paramlist.Values['CONNECTIONNAME'];
        paramlist.Delete(index);
       end;
       index:=paramlist.IndexOfName('ConnectionName');
       if (index>=0) then
       begin
        FSQLConnection.ConnectionName:=paramlist.Values['ConnectionName'];
        paramlist.Delete(index);
       end;
       index:=paramlist.IndexOfName('DRIVERNAME');
       if (index>=0) then
       begin
        FSQLConnection.DriverName:=paramlist.Values['DRIVERNAME'];
        paramlist.Delete(index);
       end;
       index:=paramlist.IndexOfName('DriverName');
       if (index>=0) then
       begin
        FSQLConnection.DriverName:=paramlist.Values['DriverName'];
        paramlist.Delete(index);
       end;
       // Load vendor lib, library name...
       if (FLoadDriverParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        drivername:=FSQLCOnnection.DriverName;
        if Length(drivername)<1 then
         drivername:=FSQLConnection.params.Values['DriverName'];
        if Length(drivername)<1 then
         drivername:=FSQLConnection.params.Values['Drivername'];
        if Length(drivername)<1 then
         Raise Exception.Create(SRpNoDriverName+' - '+conname);


        funcname:=ConAdmin.drivers.ReadString(drivername,'GetDriverFunc','');
        ConAdmin.GetDriverLibNames(drivername,LibraryName,VendorLib);
        // Assigns all
          //FSQLConnection.Params.Delete(index);
        FSQLConnection.DriverName:=drivername;
        FSQLConnection.VendorLib:=vendorlib;
        FSQLConnection.LibraryName:=libraryname;
        FSQLConnection.GetDriverFunc:=funcname;
       end;
       index:=paramlist.IndexOfName('VENDORLIB');
       if (index>=0) then
       begin
        FSQLConnection.VendorLib:=paramlist.Values['VENDORLIB'];
        paramlist.Delete(index);
       end;
       index:=paramlist.IndexOfName('GETDRIVERFUNC');
       if (index>=0) then
       begin
        FSQLConnection.GetDriverFunc:=paramlist.Values['GETDRIVERFUNC'];
        paramlist.Delete(index);
       end;
       index:=paramlist.IndexOfName('LIBRARYNAME');
       if (index>=0) then
       begin
        FSQLConnection.LibraryName:=paramlist.Values['LIBRARYNAME'];
        paramlist.Delete(index);
       end;
       alist2:=TStringList.Create;
       try
        alist2.Assign(FSQLConnection.Params);
        MergeList(paramlist,alist2);
        FSQLConnection.Params.Assign(alist2);
       finally
        alist2.free;
       end;
       FSQLConnection.Connected:=true;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
  {$ENDIF}
     end;
    rpdataibx:
     begin
  {$IFDEF USEIBX}
       if Not Assigned(FIBDatabase) then
       begin
        FIBInternalDatabase:=TIBDatabase.Create(nil);

        FIBInternalDatabase.DefaultTransaction:=TIBTransaction.Create(nil);
        FIBInternalDatabase.DefaultTransaction.DefaultDatabase:=FIBInternalDatabase;
        FIBInternalDatabase.DefaultTransaction.Params.Add('concurrency');
        FIBInternalDatabase.DefaultTransaction.Params.Add('nowait');
        FIBDatabase:=FIBInternalDatabase;
        FIBTransaction:=FIBInternalDatabase.DefaultTransaction;
        FIBInternalTransaction:=FIBTransaction;
       end;
       if Not Assigned(FIBTransaction) then
       begin
        FIBInternalTransaction:=TIBTransaction.Create(nil);
        FIBInternalTransaction.DefaultDatabase:=FIBDatabase;
        FIBInternalTransaction.Params.Add('concurrency');
        FIBInternalTransaction.Params.Add('nowait');
        FIBTransaction:=FIBInternalTransaction;
       end;
       if FIBDatabase.Connected then
       begin
        if FIBTransaction=FIBInternalTransaction then
        begin
         if not FIBInternalTransaction.InTransaction then
          FIBInternalTransaction.StartTransaction;
        end;
        exit;
       end;
       FIBDatabase.LoginPrompt:=FLoginPrompt;
       conname:=alias;
       // Load Connection parameters
       if (FLoadParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        ConAdmin.GetConnectionParams(conname,FIBDatabase.params);
       end;
       MergeList(paramlist,FIBDatabase.Params);
       ConvertParamsFromDBXToIBX(FIBDatabase);
       index:=paramlist.IndexOfName('DATABASENAME');
       if (index>=0) then
       begin
        FIBDatabase.DatabaseName:=paramlist.Values['DATABASENAME'];
        paramlist.Delete(index);
       end;

       FIBDatabase.Connected:=true;
       if FIBTransaction=FIBInternalTransaction then
       begin
        if not FIBInternalTransaction.InTransaction then
         FIBInternalTransaction.StartTransaction;
       end;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBX);
  {$ENDIF}
     end;
    rpdatazeos:
     begin
  {$IFDEF USEZEOS}
       if Not Assigned(FZConnection) then
       begin
        FZInternalDatabase:=TZConnection.Create(nil);
        FZConnection:=FZInternalDatabase;
       end;
       if FZConnection.Connected then
        exit;
       FZConnection.LoginPrompt:=FLoginPrompt;
       conname:=alias;
       // Load Connection parameters
       alist:=TStringList.Create;
       try
        if (FLoadParams) then
        begin
         if Not Assigned(ConAdmin) then
          UpdateConAdmin;
         ConAdmin.GetConnectionParams(conname,alist);
        end;
        MergeList(paramlist,alist);

        {$IFDEF FPC}
        if (alist.Count = 0) and (conname <> '') then
        begin
          candidatesIni[0] := 'dbxconnections.ini';
          candidatesIni[1] := 'repman' + PathDelim + 'repsamples' + PathDelim + 'dbxconnections.ini';
          candidatesIni[2] := '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'repsamples' + PathDelim + 'dbxconnections.ini';
          candidatesIni[3] := ExtractFilePath(ParamStr(0)) + 'dbxconnections.ini';
          for iniPath in candidatesIni do
          begin
            if (iniPath <> '') and FileExists(iniPath) then
            begin
              iniLocal := TMemIniFile.Create(iniPath);
              if iniLocal.SectionExists(conname) then
              begin
                iniLocal.ReadSectionValues(conname, alist);
                iniLocal.Free;
                break;
              end;
              iniLocal.Free;
            end;
          end;
        end;

        dbName := alist.Values['Database'];
        if dbName = '' then
          dbName := alist.Values['DatabaseName'];

        if (dbName <> '') and (not FileExists(dbName)) then
        begin
          {$IFDEF UNIX}
          dbNameAlt := StringReplace(dbName, '\', '/', [rfReplaceAll]);
          {$ELSE}
          dbNameAlt := StringReplace(dbName, '/', '\', [rfReplaceAll]);
          {$ENDIF}
          if FileExists(dbNameAlt) then
            dbName := dbNameAlt
          else if FileExists(ExtractFileName(dbName)) then
            dbName := ExtractFileName(dbName)
          else if FileExists('repman' + PathDelim + 'repsamples' + PathDelim + ExtractFileName(dbName)) then
            dbName := 'repman' + PathDelim + 'repsamples' + PathDelim + ExtractFileName(dbName)
          else if FileExists('..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'repsamples' + PathDelim + ExtractFileName(dbName)) then
            dbName := '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'repsamples' + PathDelim + ExtractFileName(dbName);
          alist.Values['Database'] := dbName;
        end;

        prot := alist.Values['Database Protocol'];
        if prot = '' then
          prot := alist.Values['Protocol'];
        if prot = '' then
          prot := alist.Values['DriverName'];
        if (prot = '') and ((UpperCase(alist.Values['DriverID']) = 'SQLITE') or (UpperCase(alist.Values['DriverName']) = 'SQLITE')) then
          prot := 'sqlite';
        if (LowerCase(prot) = 'sqlite-3') then
          prot := 'sqlite';
        if prot <> '' then
          alist.Values['Database Protocol'] := prot;
        {$IFDEF DARWIN}
        if alist.Values['LibraryLocation'] = '' then
          alist.Values['LibraryLocation'] := DarwinZeosLibrary(prot);
        {$ENDIF}
        // The client library of the connection (the LibraryLocation of Zeos)
        FZConnection.LibraryLocation := alist.Values['LibraryLocation'];
        {$ENDIF}

        FZConnection.User:=alist.Values['User_Name'];
        FZConnection.Password:=alist.Values['Password'];
        if length(alist.Values['Port'])>0 then
         FZConnection.Port:=StrToInt(alist.Values['Port']);
        FZConnection.HostName:=alist.Values['HostName'];
        FZConnection.Database:=alist.Values['Database'];
        FZConnection.Protocol:=alist.Values['Database Protocol'];
        FZConnection.Properties.Add(alist.Values['Property1']);
        FZConnection.Properties.Add(alist.Values['Property2']);
        FZConnection.Properties.Add(alist.Values['Property3']);
        FZConnection.Properties.Add(alist.Values['Property4']);
        FZConnection.Properties.Add(alist.Values['Property5']);
        FZConnection.Properties.Add(alist.Values['Property6']);
        FZConnection.Properties.Add(alist.Values['Property7']);
        FZConnection.Properties.Add(alist.Values['Property8']);
        FZConnection.Properties.Add(alist.Values['Property9']);
        transiso:=alist.Values['Zeos TransIsolation'];
        if (transiso='ReadCommited') then
         FZConnection.TransactIsolationLevel:=ZDbcIntfs.tiReadCommitted
        else
        if (transiso='ReadUnCommited') then
         FZConnection.TransactIsolationLevel:=ZDbcIntfs.tiReadUnCommitted
        else
        if (transiso='RepeatableRead') then
         FZConnection.TransactIsolationLevel:=ZDbcIntfs.tiRepeatableRead
        else
        if (transiso='Serializable') then
         FZConnection.TransactIsolationLevel:=ZDbcIntfs.tiSerializable
        else
         FZConnection.TransactIsolationLevel:=ZDbcIntfs.tiNone;
       finally
        alist.free;
       end;
       FZConnection.Connected:=true;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverZEOS);
  {$ENDIF}
     end;
    rpdatamybase:
     begin
      // Connect will read the mybasepath variable
      // or will left blank if not found
      FMyBasePath:='';
      conname:=alias;
      // Load Connection parameters
      alist:=TStringList.Create;
      try
       if (FLoadParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        ConAdmin.GetConnectionParams(conname,alist);
       end;
       MergeList(paramlist,alist);
       index:=alist.IndexOfName('DATABASE');
       if index>=0 then
        FMyBasePath:=alist.Values['DATABASE'];
      finally
       alist.free;
      end;
     end;
    rpdatabde:
     begin
  {$IFDEF USEBDE}
      FOpenedDatabase:=nil;
      FBDEAlias:=Alias;
      CreatedBDE:=false;
      if Not Assigned(FBDEDatabase) then
      begin
       FBDEDatabase:=TDatabase.Create(nil);
       createdBDE:=true;
       FBDEDatabase.KeepConnection:=False;
       if Assigned(TRpDatabaseInfoList(Collection).FBDESession) then
        FBDEDatabase.SessionName:=TRpDatabaseInfoList(Collection).FBDESession.SessionName;
      end;
      if FBDEDatabase.Connected then
       exit;
      ASession:=Session;
      if Assigned(TRpDatabaseInfoList(Collection).FBDESession) then
       ASession:=TRpDatabaseInfoList(Collection).FBDESession;
      // Find an opened database in this session that
      // openend the alias
      OpenedName:=FBDEAlias;
      AlreadyOpen:=False;
      for i:=0 to ASession.DatabaseCount-1 do
      begin
       if ((UpperCase(ASession.Databases[i].DatabaseName)=UpperCase(FBDEAlias)) or
        (UpperCase(ASession.Databases[i].AliasName)=UpperCase(FBDEAlias))) then
       begin
        if ASession.Databases[i].Connected then
        begin
         AlreadyOpen:=True;
         OpenedName:=ASession.Databases[i].DatabaseName;
         FOpenedDatabase:=ASession.Databases[i];
         break;
        end
        else
         ASession.Databases[i].DatabaseName:='';
       end;
       if ASession.Databases[i].AliasName=FBDEAlias then
        if ASession.Databases[i].Connected then
        begin
         AlreadyOpen:=True;
         FOpenedDatabase:=ASession.Databases[i];
         OpenedName:=ASession.Databases[i].DatabaseName;
         break;
        end;
      end;
      if Not AlreadyOpen then
      begin
       FBDEDatabase.DatabaseName:=OpenedName;
       if FLoadParams then
       begin
        try
         FBDEDatabase.AliasName:=FBDEAlias;
         ASession.GetAliasParams(FBDEAlias,FBDEDatabase.Params);
         // Add aditional parameters
         adparams:=TStringList.Create;
         try
          if Not Assigned(ConAdmin) then
           UpdateConAdmin;
          ConAdmin.GetConnectionParams(FBDEAlias,adparams);
          AddParamsFromDBXToBDE(adparams,FBDEDatabase.Params);
         finally
          adparams.free;
         end;
         FBDEDatabase.LoginPrompt:=LoginPrompt;
         MergeList(paramlist,FBDEDatabase.Params);
         FBDEDatabase.Connected:=true;
        except
         on E:Exception do
         begin
  {$IFDEF DOTNETD}
          Raise Exception.Create(E.Message+':BDE-ALIAS:'+FBDEAlias);
  {$ENDIF}
  {$IFNDEF DOTNETD}
          E.Message:=E.Message+':BDE-ALIAS:'+FBDEAlias;
          Raise;
  {$ENDIF}
         end;
        end;
       end;
      end
      else
      begin
       if createdBDE then
       begin
        FBDEDatabase.free;
        FBDEDatabase:=nil;
        CreatedBDE:=false;
       end;
       FBDEDatabase:=FOpenedDatabase;
      end;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverBDE);
  {$ENDIF}
     end;
    rpdataado:
     begin
  {$IFDEF USEADO}
      if ADOConnection.Connected then
       exit;
      if Not Assigned(FProvidedADOCOnnection) then
      begin
       ADOConnection.Mode:=cmRead;
          ADOConnection.ConnectionString:=ADOConnectionString;
       if (TRpDatabaseInfoList(Collection).FReport is TRpBaseReport) then
       begin
        report:=TRpDatabaseInfoList(Collection).FReport As TRpbASEReport;
        if report.Params.IndexOf(Alias+'_ADOCONNECTIONSTRING')>=0 then
         ADOConnection.ConnectionString:=report.Params.ParamByName(Alias+'_ADOCONNECTIONSTRING').AsString
        else
         if report.Params.IndexOf('ADOCONNECTIONSTRING')>=0 then
          ADOConnection.ConnectionString:=report.Params.ParamByName('ADOCONNECTIONSTRING').AsString;
        end;
        ADOConnection.LoginPrompt:=LoginPrompt;
        ADOConnection.Connected:=true;
      end
      else
       FProvidedADOConnection.Connected:=True;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverADO);
  {$ENDIF}
     end;
    rpdataibo:
     begin
  {$IFDEF USEIBO}
       if Not Assigned(FIBODatabase) then
       begin
        FIBODatabase:=TIB_Database.Create(nil);
       end;
       if FIBODatabase.Connected then
        exit;
       FIBODatabase.LoginPrompt:=FLoginPrompt;
       conname:=alias;
       // Load Connection parameters
       if (FLoadParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        ConAdmin.GetConnectionParams(conname,FIBODatabase.params);
       end;
       ConvertParamsFromDBXToIBO(FIBODatabase);
       FIBODatabase.Connected:=true;
  {$ELSE}
      Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBO);
  {$ENDIF}
     end;
    rpfiredac:
     begin
  {$IFDEF FIREDAC}
       if Not Assigned(FFDConnection) then
       begin
        FFDInternalConnection:=TFDConnection.Create(nil);
        FFDInternalConnection.Transaction := TFDTransaction.Create(nil);
        FFDConnection:=FFDInternalConnection;
        FFDConnection.ResourceOptions.MacroCreate:=false;
        FFDConnection.ResourceOptions.MacroExpand:=false;
        FFDConnection.ResourceOptions.EscapeExpand:=false;
        FFDConnection.ResourceOptions.PreprocessCmdText:=false;
        FFDConnection.Transaction.Connection := FFDInternalConnection;
        FFDTransaction:=TFDTransaction(FFDInternalConnection.Transaction);
        FFDInternalTransaction:=FFDTransaction;
       end;
       if Not Assigned(FFDTransaction) and Not FFDUseConnectionTransaction then
       begin
        FFDInternalTransaction:=TFDTransaction.Create(nil);
        FFDInternalTransaction.Connection:=FFDConnection;
        FFDTransaction:=FFDInternalTransaction;
       end;
       if FFDConnection.Connected then
       begin
        if Assigned(FFDInternalTransaction) and (FFDTransaction=FFDInternalTransaction) then
        begin
         if not FFDInternalTransaction.Active then
          FFDInternalTransaction.StartTransaction;
        end;
        exit;
       end;
       FFDConnection.LoginPrompt:=FLoginPrompt;
       conname:=alias;
       // Load Connection parameters
       if (FLoadParams) then
       begin
        if Not Assigned(ConAdmin) then
         UpdateConAdmin;
        ConAdmin.GetConnectionParams(conname,FFDConnection.Params);
       end;
       MergeList(paramlist,FFDConnection.Params);
       // A relative SQLite database is looked for next to the report
       if SameText(FFDConnection.Params.Values['DriverID'],'SQLite') or
        SameText(FFDConnection.Params.Values['DriverName'],'SQLite') then
        FFDConnection.Params.Values['Database']:=
         ResolveSQLiteDatabase(FFDConnection.Params.Values['Database']);
       ConvertParamsFromDBXToFDac(FFDConnection);
       try
        FFDConnection.Connected:=true;
       except
        // Only a console has an output: in the designer WriteLn would raise
        // an I/O error that hides the error of the connection
        if IsConsole then
        begin
         WriteLn('Params:');
         for i := 0 to FFDConnection.Params.Count-1 do
         begin
          Writeln(FFDConnection.Params[i]);
         end;
        end;
        raise;
       end       ;
       if Assigned(FFDInternalTransaction) and (FFDTransaction=FFDInternalTransaction) then
       begin
        if not FFDInternalTransaction.Active then
         FFDInternalTransaction.StartTransaction;
       end;
  {$ELSE}
    {$IFDEF FPC}
       if FSQLDBConnection = nil then
       begin
         conname := alias;
         alist := TStringList.Create;
         try
           if (FLoadParams) then
           begin
             if Not Assigned(ConAdmin) then
               UpdateConAdmin;
             ConAdmin.GetConnectionParams(conname, alist);
           end;
           MergeList(paramlist, alist);

           if (alist.Count = 0) or (alist.Values['Database'] = '') then
           begin
             candidatesIni[0] := 'dbxconnections.ini';
             candidatesIni[1] := 'repman' + PathDelim + 'repsamples' + PathDelim + 'dbxconnections.ini';
             candidatesIni[2] := 'repman' + PathDelim + 'bin32' + PathDelim + 'dbxconnections_test.ini';
             candidatesIni[3] := '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'bin32' + PathDelim + 'dbxconnections_test.ini';
             for i := 0 to High(candidatesIni) do
             begin
               if FileExists(candidatesIni[i]) then
               begin
                 iniLocal := TMemIniFile.Create(candidatesIni[i]);
                 try
                   if iniLocal.SectionExists(conname) then
                   begin
                     iniLocal.ReadSectionValues(conname, alist);
                     MergeList(paramlist, alist);
                     Break;
                   end;
                 finally
                   iniLocal.Free;
                 end;
               end;
             end;
           end;

           // DriverID is the FireDAC driver (DriverName=FireDac, DriverID=SQLite
           // as the connections dialog writes); DriverName=SQLite also works
           driverId := UpperCase(alist.Values['DriverID']);
           if driverId = '' then
             driverId := UpperCase(alist.Values['DriverName']);
           if driverId = '' then
             driverId := 'SQLITE';

           dbName := alist.Values['Database'];
           if dbName = '' then
             dbName := alist.Values['DatabaseName'];

           // The file of a SQLite database: next to the report (the
           // samples), from the current folder, in the samples folder...
           if driverId = 'SQLITE' then
             dbName := ResolveSQLiteDatabase(dbName);

           // The FPC build maps FireDAC connections to SQLdb, with the
           // drivers that SQLdb has (rpsqldbconnfpc)
           if RpSQLDBDriverId(driverId) = '' then
             Raise Exception.Create(SRpDriverNotSupported + ' - FireDac (FPC): ' + driverId);

           {$IFDEF UNIX}
           if not FileExists('/usr/lib/x86_64-linux-gnu/libsqlite3.so') and not FileExists('/usr/lib/libsqlite3.so') then
           begin
             if FileExists('/lib/x86_64-linux-gnu/libsqlite3.so.0') or FileExists('/usr/lib/x86_64-linux-gnu/libsqlite3.so.0') then
               sqlite3dyn.SQLiteDefaultLibrary := 'libsqlite3.so.0';
           end;
           {$ENDIF}

           FSQLDBInternalConnection := RpOpenSQLDBConnection(driverId, alist, dbName);

           FSQLDBInternalTransaction := TSQLTransaction.Create(nil);
           FSQLDBInternalTransaction.DataBase := FSQLDBInternalConnection;
           FSQLDBInternalConnection.Transaction := FSQLDBInternalTransaction;

           FSQLDBConnection := FSQLDBInternalConnection;
           FSQLDBTransaction := FSQLDBInternalTransaction;
         finally
           alist.Free;
         end;
       end;
       if not FSQLDBConnection.Connected then
         FSQLDBConnection.Connected := True;
       if Assigned(FSQLDBTransaction) and (not FSQLDBTransaction.Active) then
         FSQLDBTransaction.StartTransaction;
    {$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - FireDac');
    {$ENDIF}
  {$ENDIF}
     end;
    rpdbHttp:
     begin
       if Not Assigned(FHttpDatabase) then
         FHttpDatabase := TRpDatabaseHttp.Create;
       
       if FHttpDatabase.Connected then
         Exit;

       if FLoadParams then
       begin
         if Not Assigned(ConAdmin) then
           UpdateConAdmin;
         
         alist2 := TStringList.Create;
         try
           ConAdmin.GetConnectionParams(Alias, alist2);
//           FHttpDatabase.Url := alist2.Values['Url'];
           FHttpDatabase.ApiKey := alist2.Values['ApiKey'];
           FHttpDatabase.HubDatabaseId := StrToInt64Def(alist2.Values['HubDatabaseId'], 0);
//           FHttpDatabase.InstallId := alist2.Values['InstallId'];
           
           
           // Use AuthManager token if available and no ApiKey
           if (FHttpDatabase.ApiKey = '') and (TRpAuthManager.Instance.Token <> '') then
              FHttpDatabase.Token := TRpAuthManager.Instance.Token;

         finally
           alist2.Free;
         end;
       end;
       // Without it the Hub can not route the request (it answered with an
       // internal error): say what is missing. Without API key nor session
       // the request goes: the example databases need neither, and the Hub
       // refuses the others (403, SRpAgentNoCredentials in TRpDatabaseHttp)
       if FHttpDatabase.HubDatabaseId <= 0 then
         raise ERpAgentConnectionError.CreateFor(
           Format(SRpAgentNotConfigured, [Alias]), Alias);
       FHttpDatabase.ConnectionName := Alias;
       FHttpDatabase.Connected := True;
     end;
       end;
 finally
  paramlist.free;
 end;
end;



{$IFDEF USEBDE}
procedure TRpDatainfoitem.SetRangeForTable(lastrange:boolean);
var
 report:TRpReport;
 eval:TRpEvaluator;
 atable:TTable;
 alist:TStringList;
 i:integer;
begin
 report:=TRpDataInfoList(Collection).FReport As TRpReport;
 eval:=report.Evaluator;
 atable:=TTable(FSQLInternalQuery);
 alist:=TStringList.Create;
 try
  if lastrange then
  begin
   atable.SetRangeEnd;
   alist.Text:=FBDELastRange;
  end
  else
  begin
   atable.SetRangeStart;
   alist.Text:=FBDEFirstRange;
  end;
  for i:=0 to alist.count-1 do
  begin
   if Length(alist.Strings[i])>0 then
   begin
    atable.IndexFields[i].AsVariant:=eval.EvaluateText(alist.Strings[i]);
   end;
  end;
  atable.ApplyRange;
 finally
  alist.free;
 end;
end;
{$ENDIF}

{$IFDEF FIREDAC}
type
 // Closing a table with a range, FireDAC clears the range but not its counts of
 // fields: the next range open at the end gave no rows (end <= null). The table
 // can not be created again instead, the aliases of the evaluator and the
 // details of this table keep a reference to it
 TRpFDTableRange=class(TFDTable)
  public
   procedure ClearRangeFieldCounts;
 end;

procedure TRpFDTableRange.ClearRangeFieldCounts;
begin
 FRangeFromFieldCount:=0;
 FRangeToFieldCount:=0;
end;

// The first and last values of the range of a table (BDEFirstRange and
// BDELastRange, one expression for each index field), as SetRangeForTable does
// with the BDE: a range without first or last values is open at that end.
// Last values for only the first fields of the index leave out the rows with
// those values, as in the BDE (the fields without a value are null, and any
// value goes after them): from 1 to 3 does not give the rows of 3
procedure TRpDatainfoitem.SetRangeForFDTable;
var
 report:TRpReport;
 eval:TRpEvaluator;
 atable:TFDTable;
 alist:TStringList;
 lastvalues:integer;

 // Gives the count of index fields with a value
 function AssignValues(const values:string):integer;
 var
  i:integer;
 begin
  Result:=0;
  alist.Text:=values;
  for i:=0 to alist.count-1 do
  begin
   if Length(alist.Strings[i])>0 then
   begin
    atable.IndexFields[i].AsVariant:=eval.EvaluateText(alist.Strings[i]);
    inc(Result);
   end;
  end;
 end;

 // The fields of the index of the report: IndexFieldCount also counts those
 // of the primary key, that FireDAC adds at the end
 function IndexFieldsCount:integer;
 var
  index:integer;
  fieldnames:string;
 begin
  fieldnames:=FBDEIndexFields;
  if Length(FBDEIndexName)>0 then
  begin
   fieldnames:='';
   index:=atable.IndexDefs.IndexOf(FBDEIndexName);
   if index>=0 then
    fieldnames:=atable.IndexDefs[index].Fields;
  end;
  if Length(fieldnames)=0 then
  begin
   Result:=atable.IndexFieldCount;
   exit;
  end;
  alist.Text:=StringReplace(fieldnames,';',#10,[rfReplaceAll]);
  Result:=alist.Count;
 end;

begin
 report:=TRpDataInfoList(Collection).FReport As TRpReport;
 eval:=report.Evaluator;
 atable:=TFDTable(FSQLInternalQuery);
 if (Length(Trim(FBDEFirstRange))=0) and (Length(Trim(FBDELastRange))=0) then
  exit;
 TRpFDTableRange(atable).ClearRangeFieldCounts;
 alist:=TStringList.Create;
 try
  // An end without values (no index field assigned) is open
  atable.SetRangeStart;
  AssignValues(FBDEFirstRange);
  atable.SetRangeEnd;
  lastvalues:=AssignValues(FBDELastRange);
  if (lastvalues>0) and (lastvalues<IndexFieldsCount) then
   atable.KeyExclusive:=true;
  atable.ApplyRange;
 finally
  alist.free;
 end;
end;
{$ENDIF}


procedure TRpDatabaseinfoitem.DisConnect;
begin
{$IFDEF USESQLEXPRESS}
 if Assigned(FSQLConnection) then
 begin
  if FSQLCOnnection=FSQLInternalConnection then
  begin
   FSQLConnection.Connected:=False;
  end;
 end;
{$ENDIF}
{$IFDEF USEIBX}
 if assigned(FIBInternalTransaction) then
   if FIBInternalTransaction.InTransaction then
    FIBInternalTransaction.Commit;
 if Assigned(FIBInternalDatabase) then
 begin
  FIBInternalDatabase.Connected:=False;
 end;
{$ENDIF}
{$IFDEF FIREDAC}
 if assigned(FFDInternalTransaction) then
   if FFDInternalTransaction.Active then
    FFDInternalTransaction.Commit;
 if Assigned(FFDInternalConnection) then
 begin
  FFDInternalConnection.Connected:=False;
 end;
{$ENDIF}
{$IFDEF FPC}
 if Assigned(FSQLDBInternalTransaction) then
   if FSQLDBInternalTransaction.Active then
     FSQLDBInternalTransaction.Commit;
 if Assigned(FSQLDBInternalConnection) then
 begin
   FSQLDBInternalConnection.Connected := False;
 end;
{$ENDIF}
{$IFDEF USEZEOS}
 if Assigned(FZInternalDatabase) then
 begin
  FZInternalDatabase.Connected:=False;
 end;
{$ENDIF}
{$IFDEF USEBDE}
 if (Assigned(FBDEDatabase) and createdBDE) then
  FBDEDatabase.Connected:=false;
{$ENDIF}
{$IFDEF USEADO}
 if Assigned(FADOConnection) then
  FADOConnection.Connected:=false;
{$ENDIF}
{$IFDEF USEIBO}
 if Assigned(FIBODatabase) then
 begin
  FIBODatabase.Connected:=False;
 end;
{$ENDIF}
 // Reportman Agent (rpdbHttp) driver: drop the live connection so the next
 // Connect re-reads ApiKey / HubDatabaseId from the (possibly changed)
 // configuration instead of exiting early because FConnected is still True.
 if Assigned(FHttpDatabase) then
  FHttpDatabase.Connected:=False;
end;

procedure ExtractUnionFields(var datasetname:string;alist:TStrings);
var
 index:integer;
 fullname:string;
begin
 alist.Clear;
 fullname:=datasetname;
 index:=Pos('-',fullname);
 if index=0 then
  exit;
 datasetname:=Copy(fullname,1,index-1);
 fullname:=Copy(fullname,index+1,Length(fullname));
 index:=Pos(';',fullname);
 while (index>0) do
 begin
  alist.Add(UpperCase(Copy(fullname,1,index-1)));
  fullname:=Copy(fullname,index+1,Length(fullname));
  index:=Pos(';',fullname);
 end;
 alist.Add(UpperCase(fullname));
end;

{$IFDEF USEADO}
procedure TRpDataInfoItem.ADOQueryBeforeOpen(dataset: TDataSet);
var
 adoq: TAdoQuery;
 i, j: integer;
 paramName: widestring;
 params: TStringList;
 paramName2: widestring;
begin
 // Duplicated parameters must be assigned
 adoq:=TADOQuery(dataset);
 params:=TStringLIst.Create;
 params.Sorted:=true;
 try
  for i := 0 to adoq.Parameters.Count-1 do
  begin
   paramName := UpperCase(adoq.Parameters[i].Name);
   if (params.IndexOf(paramName)<0) then
   begin
    params.Add(paramName);
    for j := i +1 to adoq.Parameters.Count -1 do
    begin
     paramName2 := UpperCase(adoq.Parameters[j].Name);
     if (paramName2 = paramName) then
     begin
      adoq.Parameters[j].DataType := adoq.Parameters[i].DataType;
      adoq.Parameters[j].Value := adoq.Parameters[i].Value;
     end;
    end;
   end;
  end;
 finally
  params.Free;
 end;
end;
{$ENDIF}

procedure TRpDataInfoItem.Connect(databaseinfo:TRpDatabaseInfoList;params:TRpParamList);
var
 index:integer;
 i:integer;
 afilename:string;
 datainfosource:TRpDatainfoItem;
 baseinfo:TRpDatabaseInfoItem;
 doexit:boolean;
 param:TRpParam;
 atype:TFieldType;
 avalue:Variant;
 afilter:String;
 sqlsentence:widestring;
{$IFDEF USEADO}
  j:integer;
  adoParam:TParameter;
{$ENDIF}
 datasetname:string;
 originalfields,commonfields:TStrings;
 ndataset:TRpMemDataSet;
 LHttpDataset: TRpDatasetHttp;
begin
 if connecting then
  Raise Exception.Create(SRpCircularDatalink+' - '+alias);
 connecting:=true;
 try
  FDBInfoList:=databaseinfo;
  FParamsList:=params;
  doexit:=false;
  datainfosource:=nil;
  if assigned(FDataset) then
  begin
   if FDataset.Active then
   begin
    // For opened datasets they must go to first record
    // Before printing, must not go first here because
    // child subreports and master-source master-fields
    if FDataset<>FSQLInternalQuery then
     FDataset.First;
{$IFDEF USERPDATASET}
    if cached then
    begin
     if Not FCachedDataset.Active then
     begin
      FCachedDataset.Dataset:=FDataset;
      FCachedDataset.DoOpen;
     end;
    end;
{$ENDIF}
    doexit:=true;
   end;
   if ((FDataset<>FSQLInternalQuery) and (not doexit)) then
   begin
    try
     FDataset.Active:=true;
    except
     on E:Exception do
     begin
      Raise Exception.Create(E.Message);
     end;
    end;
{$IFDEF USERPDATASET}
    if cached then
    begin
//     FCachedDataset.DoClose;
     FCachedDataset.Dataset:=FDataset;
     FCachedDataset.DoOpen;
    end;
{$ENDIF}
    doexit:=true;
   end;
  end;
  if (not doexit) then
  begin
   // Substitute text in parameters
   if (Length(SQLOverride)>0) then
    sqlsentence:=SQLOverride
   else
    sqlsentence:=FSQL;
   for i:=0 to params.Count-1 do
   begin
    param:=params.items[i];
    if param.ParamType in [rpParamSubst,rpParamSubstE,rpParamSubstList,rpParamMultiple] then
    begin
     index:=param.Datasets.IndexOf(Alias);
     if index>=0 then
     begin
      if ((param.ParamType=rpParamSubstE) or (param.ParamType=rpParamSubstList)) then
       sqlsentence:=StringReplace(sqlsentence,param.Search,param.LastValue,[rfReplaceAll, rfIgnoreCase])
      else
       sqlsentence:=StringReplace(sqlsentence,param.Search,param.Value,[rfReplaceAll, rfIgnoreCase]);
     end;
    end;
   end;

   if Assigned(FDataLink) then
   begin
    FDataLink.Free;
    FDataLink:=nil;
   end;
   if Assigned(FMasterSource) then
   begin
    FMasterSource.Free;
    FMasterSource:=nil;
   end;
   // Opens the connection
   index:=databaseinfo.IndexOf(Databasealias);
   if index<0 then
    Raise Exception.Create(SRPDabaseAliasNotFound+' : '+FDatabaseAlias);
   baseinfo:=databaseinfo.items[index];
   baseinfo.Connect(params);

   // Connect first the parent datasource
   if Length(DataSource)>0 then
   begin
    index:=TRpDatainfolist(Collection).IndexOf(datasource);
    if index<0 then
     Raise Exception.Create(SRPMasterNotFound+alias+' - '+datasource);
    datainfosource:=TRpDatainfolist(Collection).Items[index];
    datainfosource.connect(databaseinfo,params);
   end;


   if not assigned(FSQLInternalQuery) then
   begin
    case baseinfo.FDriver of
     rpdatadbexpress:
      begin
{$IFDEF USESQLEXPRESS}
       FSQLInternalQuery:=TSQLQuery.Create(nil);
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
{$ENDIF}
      end;
     rpdataibx:
      begin
{$IFDEF USEIBX}
       FSQLInternalQuery:=TIBQuery.Create(nil);
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBX);
{$ENDIF}
      end;
     rpdatazeos:
      begin
{$IFDEF USEZEOS}
       FSQLInternalQuery:=TZReadOnlyQuery.Create(nil);
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverZeos);
{$ENDIF}
      end;
     rpdatamybase:
      begin
{$IFDEF USERPDATASET}
       FSQLInternalQuery:=TRpMemDataSet.Create(nil);
{$ENDIF}
{$IFNDEF USERPDATASET}
       Raise Exception.Create(SRpClientDatasetNotSupported);
{$ENDIF}
      end;
     rpdatabde:
      begin
{$IFDEF USEBDE}
       if FBDEType=rpdquery then
       begin
        FSQLInternalQuery:=TQuery.Create(nil);
        if Assigned(databaseinfo.FBDESession) then
         TQuery(FSQLInternalQuery).SessionName:=databaseinfo.FBDESession.SessionName;
       end
       else
       begin
        FSQLInternalQuery:=TTable.Create(nil);
        if Assigned(databaseinfo.FBDESession) then
         TTable(FSQLInternalQuery).SessionName:=databaseinfo.FBDESession.SessionName;
       end;
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverBDE);
{$ENDIF}
      end;
     rpdataado:
      begin
{$IFDEF USEADO}
       FSQLInternalQuery:=TADOQuery.Create(nil);
{$IFDEF USEVARIANTS}
       TADOQuery(FSQLInternalQuery).CommandTimeout:=0;
{$ENDIF}
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverADO);
{$ENDIF}
      end;
     rpdataibo:
      begin
{$IFDEF USEIBO}
       FSQLInternalQuery:=TIBOQuery.Create(nil);
{$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBO);
{$ENDIF}
      end;
     rpfiredac:
      begin
{$IFDEF FIREDAC}
       if FBDEType=rpdtable then
       begin
        FSQLInternalQuery:=TFDTable.Create(nil);
       end
       else
       begin
        FSQLInternalQuery:=TFDQuery.Create(nil);
       end;

       // Try default behaviour
       // TFDCustomQuery(FSQLInternalQuery).FetchOptions.Mode:=fmOnDemand;
       // TFDCustomQuery(FSQLInternalQuery).FetchOptions.RowsetSize:=1000;


     //  TFDCustomQuery(FSQLInternalQuery).FetchOptions.CursorKind:=ckForwardOnly;

       //TFDCustomQuery(FSQLInternalQuery).FetchOptions.Mode:=fmAll;
       // fetchItems:=TFDCustomQuery(FSQLInternalQuery).FetchOptions.Items;
       // include(fetchItems,fiBlobs);
       // include(fetchItems,fiDetails);
       // include(fetchItems,fiMeta);

       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.PreprocessCmdText:=false;
       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.ParamCreate:=true;
       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.ParamExpand:=true;
       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.MacroCreate:=false;
       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.MacroExpand:=false;
       TFDCustomQuery(FSQLInternalQuery).ResourceOptions.EscapeExpand:=false;

{$ELSE}
  {$IFDEF FPC}
       FSQLInternalQuery := TSQLQuery.Create(nil);
  {$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - FireDac');
  {$ENDIF}
{$ENDIF}
      end;
    end;
   end
   else
   begin
    case baseinfo.FDriver of
     rpdatadbexpress:
      begin
{$IFDEF USESQLEXPRESS}
       if Not (FSQLInternalQuery is TSQLQuery) then
       begin
        FSQLInternalQuery.Free;
        FSQLInternalQuery:=nil;
        FSQLInternalQuery:=TSQLQuery.Create(nil);
       end;
{$ENDIF}
      end;
     rpdataibx:
      begin
{$IFDEF USEIBX}
       if Not (FSQLInternalQuery is TIBQuery) then
       begin
        FSQLInternalQuery.Free;
        FSQLInternalQuery:=nil;
        FSQLInternalQuery:=TIBQuery.Create(nil);
       end;
{$ENDIF}
      end;
     rpdatazeos:
      begin
{$IFDEF USEZEOS}
       if Not (FSQLInternalQuery is TZReadOnlyQuery) then
       begin
        FSQLInternalQuery.Free;
        FSQLInternalQuery:=nil;
        FSQLInternalQuery:=TZReadOnlyQuery.Create(nil);
       end;
{$ENDIF}
      end;
     rpdatabde:
      begin
{$IFDEF USEBDE}
       if FBDEType=rpdquery then
       begin
        if Not (FSQLInternalQuery is TQuery) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TQuery.Create(nil);
         if Assigned(databaseinfo.FBDESession) then
          TQuery(FSQLInternalQuery).SessionName:=databaseinfo.FBDESession.SessionName;
        end;
       end
       else
       begin
        if Not (FSQLInternalQuery is TTable) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TTable.Create(nil);
         if Assigned(databaseinfo.FBDESession) then
          TTable(FSQLInternalQuery).SessionName:=databaseinfo.FBDESession.SessionName;
        end;
       end;
{$ENDIF}
      end;
     rpdataado:
      begin
{$IFDEF USEADO}
       if Not (FSQLInternalQuery is TADOQuery) then
       begin
        FSQLInternalQuery.Free;
        FSQLInternalQuery:=nil;
        FSQLInternalQuery:=TADOQuery.Create(nil);
{$IFDEF USEVARIANTS}
        TADOQuery(FSQLInternalQuery).CommandTimeout:=0;
{$ENDIF}
       end;
{$ENDIF}
      end;
     rpdataibo:
      begin
{$IFDEF USEIBO}
       if Not (FSQLInternalQuery is TIBOQuery) then
       begin
        FSQLInternalQuery.Free;
        FSQLInternalQuery:=nil;
        FSQLInternalQuery:=TIBOQuery.Create(nil);
       end;
{$ENDIF}
      end;
     rpfiredac:
      begin
{$IFDEF FIREDAC}
       if FBDEType=rpdquery then
       begin
        if Not (FSQLInternalQuery is TFDQuery) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TFDQuery.Create(nil);
        end;
       end
       else
       begin
       if Not (FSQLInternalQuery is TFDTable) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TFDTable.Create(nil);
        end;
       end
{$ENDIF}
{$IFDEF FPC}
        if Not (FSQLInternalQuery is TSQLQuery) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TSQLQuery.Create(nil);
        end;
{$ENDIF}
      end;
     rpdbHttp:
      begin
        if Not (FSQLInternalQuery is TRpMemDataSet) then
        begin
         FSQLInternalQuery.Free;
         FSQLInternalQuery:=nil;
         FSQLInternalQuery:=TRpMemDataSet.Create(nil);
        end;
      end;
    end;
   end;

   FDataset:=FSQLInternalQuery;

   // Assigns the connection
   case baseinfo.Driver of
    rpdatadbexpress:
     begin
{$IFDEF USESQLEXPRESS}
      TSQLQuery(FSQLInternalQuery).SQLConnection:=
       baseinfo.SQLConnection;
      TSQLQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
//      TSQLQuery(FSQLInternalQuery).DataSource:=nil;
{$ENDIF}
     end;
    rpdataibx:
     begin
{$IFDEF USEIBX}
      TIBQuery(FSQLInternalQuery).Database:=
       baseinfo.FIBDatabase;
      TIBQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
      if Assigned(TIBQuery(FSQLInternalQuery).Database) then
      begin
       TIBQuery(FSQLInternalQuery).Transaction:=baseinfo.FIBTransaction;
      end;
      TIBQuery(FSQLInternalQuery).UniDirectional:=true;
      TIBQuery(FSQLInternalQuery).DataSource:=nil;
{$ENDIF}
     end;
    rpdatazeos:
     begin
{$IFDEF USEZEOS}
      TZReadOnlyQuery(FSQLInternalQuery).Connection:=
       baseinfo.FZConnection;
      TZReadOnlyQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
//      TZReadOnlyQuery(FSQLInternalQuery).DataSource:=nil;
{$ENDIF}
     end;
    rpdatamybase:
     begin
{$IFNDEF USERPDATASET}
      Raise Exception.Create(SRpClientDatasetNotSupported);
{$ENDIF}
{$IFDEF USERPDATASET}
      try
{$IFDEF FPC}
       // The filter is of the fields of the previous open, and it is set
       // again when the records are loaded
       TRpMemDataSet(FSQLInternalQuery).SetRecordFilter('');
{$ENDIF}
       TRpMemDataSet(FSQLInternalQuery).IndexName:='';
       TRpMemDataSet(FSQLInternalQuery).IndexFieldNames:='';
       if Length(FMyBaseFileName)>0 then
       begin
        // Adds the path
        afilename:=baseinfo.FMyBasePath+FMyBaseFilename;
        if Length(FMyBaseFields)>0 then
        begin
         TRpMemDataSet(FSQLInternalQuery).IndexDefs.Clear;
         TRpMemDataSet(FSQLInternalQuery).FieldDefs.Clear;
         FillClientDatasetFromFile(TRpMemDataSet(FSQLInternalQuery),baseinfo.FMyBasePath+FMyBaseFields,afilename,FMyBaseIndexFields);
        end
        else
        begin
{$IFDEF USERPFDMEM}
         // MyBase/MIDAS XML DataPacket via FireDAC (no libmidas on Linux)
         FDMemLoadFromMidasFile(TRpMemDataSet(FSQLInternalQuery),afilename);
         TRpMemDataSet(FSQLInternalQuery).IndexFieldNames:=FMyBaseIndexFields;
         FSQLInternalQuery.First;
{$ENDIF}
{$IFNDEF FPC}
{$IFNDEF USERPFDMEM}
         TRpMemDataSet(FSQLInternalQuery).IndexFieldNames:=FMyBaseIndexFields;
         TRpMemDataSet(FSQLInternalQuery).LoadFromFile(afilename);
{$ENDIF}
{$ENDIF}
{$IFDEF FPC}
          if not FileExists(afilename) then
          begin
            if FileExists(ChangeFileExt(afilename, '.xml')) then
              afilename := ChangeFileExt(afilename, '.xml')
            // A relative name: the folder of the report
            else if (RpReportFolder <> '') and (ExtractFileDrive(afilename) = '') and
              (Copy(afilename, 1, 1) <> PathDelim) and
              FileExists(IncludeTrailingPathDelimiter(RpReportFolder) + afilename) then
              afilename := IncludeTrailingPathDelimiter(RpReportFolder) + afilename
            else if (RpReportFolder <> '') and (ExtractFileDrive(afilename) = '') and
              (Copy(afilename, 1, 1) <> PathDelim) and
              FileExists(IncludeTrailingPathDelimiter(RpReportFolder) + ChangeFileExt(afilename, '.xml')) then
              afilename := IncludeTrailingPathDelimiter(RpReportFolder) + ChangeFileExt(afilename, '.xml')
            // A sample saved in another folder: the samples of the application
            else if (RpSamplesFolder <> '') and
              FileExists(IncludeTrailingPathDelimiter(RpSamplesFolder) + ChangeFileExt(ExtractFileName(afilename), '.xml')) then
              afilename := IncludeTrailingPathDelimiter(RpSamplesFolder) + ChangeFileExt(ExtractFileName(afilename), '.xml')
            else if (RpSamplesFolder <> '') and
              FileExists(IncludeTrailingPathDelimiter(RpSamplesFolder) + ExtractFileName(afilename)) then
              afilename := IncludeTrailingPathDelimiter(RpSamplesFolder) + ExtractFileName(afilename)
            else if FileExists(baseinfo.FMyBasePath + 'repsamples/' + FMyBaseFilename) then
              afilename := baseinfo.FMyBasePath + 'repsamples/' + FMyBaseFilename
            else if FileExists(baseinfo.FMyBasePath + 'repsamples/' + ChangeFileExt(FMyBaseFilename, '.xml')) then
              afilename := baseinfo.FMyBasePath + 'repsamples/' + ChangeFileExt(FMyBaseFilename, '.xml')
            else if FileExists('..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'repsamples' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml')) then
              afilename := '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'repman' + PathDelim + 'repsamples' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml')
            else if FileExists('repman' + PathDelim + 'repsamples' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml')) then
              afilename := 'repman' + PathDelim + 'repsamples' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml')
            else if FileExists('repman' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml')) then
              afilename := 'repman' + PathDelim + ChangeFileExt(FMyBaseFilename, '.xml');
          end;
          if FileExists(ChangeFileExt(afilename, '.xml')) and (LowerCase(ExtractFileExt(afilename)) = '.cds') then
            afilename := ChangeFileExt(afilename, '.xml');
          // The binary format of Windows, without its XML: say which file
          // and what to do
          if IsBinaryMidasFile(afilename) then
            raise Exception.CreateFmt(SRpMidasBinaryFile,
              [ExpandFileName(afilename), ChangeFileExt(ExtractFileName(afilename), '.xml')]);
          FDMemLoadFromMidasFile(TRpMemDataSet(FSQLInternalQuery), afilename);
          TRpMemDataSet(FSQLInternalQuery).IndexFieldNames := FMyBaseIndexFields;
          // The index keeps the current record, that may not be its first one
          FSQLInternalQuery.First;
{$ENDIF}
        end;
       end
       else
       begin
        TRpMemDataSet(FSQLInternalQuery).IndexDefs.Clear;
        TRpMemDataSet(FSQLInternalQuery).FieldDefs.Clear;
        TRpMemDataSet(FSQLInternalQuery).IndexDefs.Add('IPRIM',FMyBaseIndexFields,[]);
        TRpMemDataSet(FSQLInternalQuery).IndexFieldNames:=FMyBaseIndexFields;
       end;
       commonfields:=TStringList.Create;
       originalfields:=TStringList.Create;
       try
        for i:=0 to FDataUnions.Count-1 do
        begin
         datasetname:=FDataUnions[i];
         ExtractUnionFields(datasetname,commonfields);
         index:=TRpDatainfolist(Collection).IndexOf(datasetname);
         if index<0 then
          Raise Exception.Create(SRpDataUnionNotFound+' - '+Alias+' - '+FDataUnions.Strings[i]);
         TRpDatainfolist(Collection).Items[index].Connect(databaseinfo,params);
         if ((i=0) or (not FParallelUnion)) then
         begin
          CombineAddDataset(TRpMemDataSet(FSQLInternalQuery),TRpDatainfolist(Collection).Items[index].Dataset,FGroupUnion);
          originalfields.Assign(commonfields);
         end
         else
         begin
          ndataset:=CombineParallel(TRpMemDataSet(FSQLInternalQuery),
           TRpDatainfolist(Collection).Items[index].Dataset,'Q'+FormatFloat('00',i+1)+'_',commonfields,originalfields);
          try
           FSQLInternalQuery.Close;
           TRpMemDataSet(FSQLInternalQuery).FieldDefs.Clear;
           CombineAddDataset(TRpMemDataSet(FSQLInternalQuery),ndataset,FGroupUnion);
          finally
           ndataset.free;
          end;
         end;
        end;
       finally
        originalfields.free;
        commonfields.free;
       end;
       // Apply filter if exists
       index:=params.IndexOf(Alias+'_FILTER');
       if index>=0 then
       begin
        afilter:=Trim(params.Items[index].AsString);
        if Length(afilter)>0 then
        begin
         try
{$IFNDEF FPC}
          if (TRpMemDataSet(FSQLInternalQuery).Filter<>afilter) then
          begin
           TRpMemDataSet(FSQLInternalQuery).Filtered:=false;
           TRpMemDataSet(FSQLInternalQuery).Filter:=afilter;
           TRpMemDataSet(FSQLInternalQuery).Filtered:=true;
          end;
{$ENDIF}
{$IFDEF FPC}
          TRpMemDataSet(FSQLInternalQuery).SetRecordFilter(afilter);
{$ENDIF}
         except
          on E:Exception do
          begin
           E.Message:=SRpErrorFilter+'-'+afilter+'-'+E.Message;
           raise;
          end;
         end;
        end
        else
        begin
         {$IFNDEF FPC}
         if TRpMemDataSet(FSQLInternalQuery).Filtered then
         begin
          TRpMemDataSet(FSQLInternalQuery).Filtered:=false;
          TRpMemDataSet(FSQLInternalQuery).Filter:=afilter;
         end;
         {$ENDIF}
        end;
       end;
      except
       FDataset:=nil;
       FSQLInternalQuery.free;
       FSQLInternalQuery:=nil;
       raise;
      end;
{$ENDIF}
     end;
    rpdatabde:
     begin
{$IFDEF USEBDE}
      if FBDEType=rpdquery then
      begin
       TQuery(FSQLInternalQuery).DatabaseName:=baseinfo.FBDEDatabase.DatabaseName;
      end
      else
      begin
       TTable(FSQLInternalQuery).DatabaseName:=baseinfo.FBDEDatabase.DatabaseName;
      end;
      TBDEDataset(FSQLInternalQuery).Filter:=FBDEFilter;
      if length(Trim(FBDEFilter))>0 then
       TBDEDataset(FSQLInternalQuery).Filtered:=True;
      if FBDEType=rpdquery then
      begin
       TQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
       TQuery(FSQLInternalQUery).UniDirectional:=True;
       TQuery(FSQLInternalQuery).DataSource:=nil;
      end
      else
      begin
       TTable(FSQLInternalQuery).MasterSource:=nil;
       TTable(FSQLInternalQuery).Tablename:=FBDETable;
       TTable(FSQLInternalQUery).IndexFieldNames:='';
       TTable(FSQLInternalQUery).IndexName:='';
       if Length(FBDEIndexFields)>0 then
        TTable(FSQLInternalQUery).IndexFieldNames:=FBDEIndexFields;
       if Length(FBDEIndexName)>0 then
        TTable(FSQLInternalQUery).IndexName:=FBDEIndexName;
      end;
{$ENDIF}
     end;
    rpdataado:
     begin
{$IFDEF USEADO}
      if Assigned(FexternalDataSet) then
      begin
         TADOQuery(FSQLInternalQuery).Recordset := _Recordset(FexternalDataSet);
         _Recordset(FexternalDataSet).MoveFirst;
      end
      else
      begin
         TADOQuery(FSQLInternalQuery).Connection:=baseinfo.ADOConnection;
         TADOQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
         TADOQuery(FSQLInternalQuery).CursorType:=ctUnspecified;
   //      TADOQuery(FSQLInternalQuery).CursorType:=ctOpenForwardOnly;
         TADOQuery(FSQLInternalQuery).DataSource:=nil;
   //      Activating this switches break linked querys
   //      TADOQuery(FSQLInternalQuery).CursorLocation:=clUseServer;
      end;
{$ENDIF}
     end;
    rpdataibo:
     begin
{$IFDEF USEIBO}
      TIBOQuery(FSQLInternalQuery).IB_Connection:=baseinfo.FIBODatabase;
      TIBOQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
      TIBOQuery(FSQLInternalQuery).UniDirectional:=true;
      TIBOQuery(FSQLInternalQuery).DataSource:=nil;
{$ENDIF}
     end;
     rpfiredac:
      begin
{$IFDEF FIREDAC}
       TFDCustomQuery(FSQLInternalQuery).Connection:=baseinfo.FFDConnection;
      TFDCustomQuery(FSQLInternalQuery).Filter:=FBDEFilter;
      if length(Trim(FBDEFilter))>0 then
       TFDCustomQuery(FSQLInternalQuery).Filtered:=True;
      if FBDEType=rpdtable then
      begin
       TFDTable(FSQLInternalQuery).MasterSource:=nil;
       TFDTable(FSQLInternalQuery).Tablename:=FBDETable;
       TFDTable(FSQLInternalQUery).IndexFieldNames:='';
       TFDTable(FSQLInternalQUery).IndexName:='';
       if Length(FBDEIndexFields)>0 then
        TFDTable(FSQLInternalQUery).IndexFieldNames:=FBDEIndexFields;
       if Length(FBDEIndexName)>0 then
        TFDTable(FSQLInternalQUery).IndexName:=FBDEIndexName;
      end
      else
      begin
       TFDQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
      end;
      if Assigned(TFDCustomQuery(FSQLInternalQuery).Connection) then
      begin
       TFDCustomQuery(FSQLInternalQuery).Transaction:=baseinfo.FFDTransaction;
      end;
      //TFDQuery(FSQLInternalQuery).UniDirectional:=true;
      TFDCustomQuery(FSQLInternalQuery).DataSource:=nil;
{$ELSE}
  {$IFDEF FPC}
       TSQLQuery(FSQLInternalQuery).DataBase:=baseinfo.FSQLDBConnection;
       TSQLQuery(FSQLInternalQuery).Transaction:=baseinfo.FSQLDBTransaction;
       TSQLQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
       TSQLQuery(FSQLInternalQuery).DataSource:=nil;
  {$ELSE}
       Raise Exception.Create(SRpDriverNotSupported+' - FireDac');
  {$ENDIF}
{$ENDIF}
      end;
     rpdbHttp:
      begin
        // Use the new HTTP driver to fill the ClientDataSet
        if not Assigned(baseinfo.FHttpDatabase) then
           baseinfo.FHttpDatabase := TRpDatabaseHttp.Create;

        LHttpDataset := TRpDatasetHttp.CreateForQuery(baseinfo.FHttpDatabase,
          TRpMemDataSet(FSQLInternalQuery), params);
        try
          LHttpDataset.Sql := SQLsentence;
          if Assigned(TRpDataInfoList(Collection).OnDataWait) then
          begin
            LHttpDataset.RunCall := TRpDataInfoList(Collection).RunDataCall;
            LHttpDataset.OnRows := ReadRows;
          end;
          try
            LHttpDataset.Open;
          finally
            // Open creates the dataset the first time: keep it even if the
            // query fails, so that this item frees it (it leaked before)
            FSQLInternalQuery := LHttpDataset.Dataset;
          end;
          FDataset := FSQLInternalQuery;
        finally
          LHttpDataset.Free;
        end;
      end;
    end;
   // Assigns parameters
   for i:=0 to params.count-1 do
   begin
    param:=params.items[i];
    atype:=rpparams.ParamTypeToDataType(param.ParamType);
//    if param.ParamType=rpParamExpreB then
//    begin
     avalue:=param.LastValue;
//    end
//    else
//    begin
//      avalue:=param.ListValue
//    end;
    if ((atype=ftUnknown) or (param.ParamType=rpParamExpreB)) then
{$IFNDEF FPC}
     atype:=VarTypeToDataType(Vartype(avalue));
{$ENDIF}
{$IFDEF FPC}
     Raise Exception.Create('Freepascal does not implement VarTypeToDataType');
{$ENDIF}
    if (param.ParamType in [rpParamSubst,rpParamSubstE,rpParamSubstList,rpParamMultiple]) then
     continue;
    index:=param.Datasets.IndexOf(Alias);
    if index>=0 then
    begin
     case baseinfo.Driver of
      rpdatadbexpress:
       begin
{$IFDEF USESQLEXPRESS}
        TSQLQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
        TSQLQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
{$ENDIF}
       end;
      rpdataibx:
       begin
{$IFDEF USEIBX}
        TIBQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
        TIBQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
{$ENDIF}
       end;
      rpdatazeos:
       begin
{$IFDEF USEZEOS}
        TZReadOnlyQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
        TZReadOnlyQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
{$ENDIF}
       end;
      rpdatabde:
       begin
{$IFDEF USEBDE}
        if FBDEType=rpdquery then
        begin
         TQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
         TQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
        end
        else
         Raise Exception.Create(SrpParamBDENotSupported);
{$ENDIF}
       end;
      rpdataado:
       begin
{$IFDEF USEADO}
        // Bugfix provided by Argon Konay
        for j := 0 to TADOQuery(FSQLInternalQuery).Parameters.Count - 1 do
        begin
         adoParam := TADOQuery(FSQLInternalQuery).Parameters.Items[j];
         if (UpperCase(adoParam.Name) = UpperCase(param.Name)) then
         begin
          adoParam.DataType := atype;
          adoParam.Value := avalue;
         end;
        end;
//        TADOQuery(FSQLInternalQuery).Parameters.ParamByName(param.Name).DataType:=
//         ParamTypeToDataType(param.ParamType);
//        TADOQuery(FSQLInternalQuery).Parameters.ParamByName(param.Name).Value:=param.ListValue;
{$ENDIF}
       end;
      rpdataibo:
       begin
{$IFDEF USEIBO}
//        TIBOQuery(FSQLInternalQuery).ParamByName(param.Name).AsVariant:=avalue;
        TIBOQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
{$ENDIF}
       end;
      rpfiredac:
       begin
   {$IFDEF FIREDAC}
          TFDCustomQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
          TFDCustomQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
   {$ENDIF}
   {$IFDEF FPC}
          TSQLQuery(FSQLInternalQuery).ParamByName(param.Name).DataType:=atype;
          TSQLQuery(FSQLInternalQuery).ParamByName(param.Name).Value:=avalue;
   {$ENDIF}
       end;
      rpdbHttp:
       begin
         // Parameters are already handled via TRpDatasetHttp.Open if passed in Sql
         // But let's ensure they are available in the underlying dataset if needed
         if TRpMemDataSet(FSQLInternalQuery).FindField(param.Name) = nil then
         begin
            // TODO: Optional: Add parameters to a list for the HTTP driver if not using macro/text replacement
         end;
       end;
      end;
    end;
   end;

   // Use the datasource
   if Assigned(datainfosource) then
   begin
    FMasterSource:=TDataSource.Create(nil);
    case baseinfo.Driver of
     rpdatadbexpress:
      begin
{$IFDEF USESQLEXPRESS}
       FDataLink:=TRpDataLink.Create;
       FDataLink.databaseinfo:=databaseinfo;
       FDataLink.datainfo:=TRpDataInfoList(collection);
       FDataLink.datainfoitem:=self;
       FDataLink.DataSource:=FMasterSource;
       FDataLink.dbinfoitem:=databaseinfo.ItemByName(FDatabaseAlias);
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
        try
          AssignParamValuesS(TSQlQuery(FSQLInternalQuery),datainfosource.Dataset);
        except
         on E:Exception do
         begin
          raise Exception.Create(E.Message + ' DataSet: ' + Alias);
         end
        end;
//       TSQLQuery(FSQLInternalQuery).DataSource:=FMasterSource;
//       if datainfosource.cached then
//        FMasterSource.DataSet:=datainfosource.CachedDataset
//       else
//        FMasterSource.DataSet:=datainfosource.Dataset;
{$ENDIF}
      end;
     rpdataibx:
      begin
{$IFDEF USEIBX}
       FDataLink:=TRpDataLink.Create;
       FDataLink.databaseinfo:=databaseinfo;
       FDataLink.datainfo:=TRpDataInfoList(collection);
       FDataLink.datainfoitem:=self;
       FDataLink.DataSource:=FMasterSource;
       FDataLink.dbinfoitem:=databaseinfo.ItemByName(FDatabaseAlias);
       TIBQuery(FSQLInternalQuery).DataSource:=FMasterSource;
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
        AssignParamValuesIBX(TIBQuery(FSQLInternalQuery),datainfosource.Dataset);
{$ENDIF}
      end;
     rpdatazeos:
      begin
{$IFDEF USEZEOS}
       FDataLink:=TRpDataLink.Create;
       FDataLink.databaseinfo:=databaseinfo;
       FDataLink.datainfo:=TRpDataInfoList(collection);
       FDataLink.datainfoitem:=self;
       FDataLink.DataSource:=FMasterSource;
       FDataLink.dbinfoitem:=databaseinfo.ItemByName(FDatabaseAlias);
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
       AssignParamValuesZ(TZReadOnlyQuery(FSQLInternalQuery),datainfosource.Dataset);
{$ENDIF}
      end;
     rpdatamybase:
      begin
       TRpMemDataSet(FSQLInternalQuery).MasterFields:=MyBaseMasterFields;
       TRpMemDataSet(FSQLInternalQuery).MasterSource:=FMasterSource;
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
      end;
     rpdatabde:
      begin
{$IFDEF USEBDE}
       if FBDEType=rpdquery then
       begin
        TQuery(FSQLInternalQuery).DataSource:=FMasterSource;
{$IFDEF USERPDATASET}
        if datainfosource.cached then
         FMasterSource.DataSet:=datainfosource.CachedDataset
        else
{$ENDIF}
         FMasterSource.DataSet:=datainfosource.Dataset;
       end
       else
       begin
        TTable(FSQLInternalQuery).MasterFields:=BDEMasterFields;
        TTable(FSQLInternalQuery).MasterSource:=FMasterSource;
{$IFDEF USERPDATASET}
        if datainfosource.cached then
         FMasterSource.DataSet:=datainfosource.CachedDataset
        else
{$ENDIF}
         FMasterSource.DataSet:=datainfosource.Dataset;
       end;
{$ENDIF}
      end;
     rpdataado:
      begin
{$IFDEF USEADO}
       TADOQuery(FSQLInternalQuery).DataSource:=FMasterSource;
       TADOQuery(FSQLInternalQuery).BeforeOpen := ADOQueryBeforeOpen;
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
{$ENDIF}
      end;
     rpdataibo:
      begin
{$IFDEF USEIBO}
       TIBOQuery(FSQLInternalQuery).DataSource:=FMasterSource;
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
        FMasterSource.DataSet:=datainfosource.Dataset;
{$ENDIF}
      end;
     rpfiredac:
      begin
{$IFDEF FIREDAC}
       FDataLink:=TRpDataLink.Create;
       FDataLink.databaseinfo:=databaseinfo;
       FDataLink.datainfo:=TRpDataInfoList(collection);
       FDataLink.datainfoitem:=self;
       FDataLink.DataSource:=FMasterSource;
       FDataLink.dbinfoitem:=databaseinfo.ItemByName(FDatabaseAlias);
       // A table follows its master as in the BDE driver: the master fields
       // against the index fields of the table
       if FSQLInternalQuery is TFDTable then
        TFDTable(FSQLInternalQuery).MasterFields:=BDEMasterFields;
       TFDCustomQuery(FSQLInternalQuery).DataSource:=FMasterSource;
{$IFDEF USERPDATASET}
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
{$ENDIF}
        FMasterSource.DataSet:=datainfosource.Dataset;
       AssignParamValuesFiredac(TFDCustomQuery(FSQLInternalQuery),datainfosource.Dataset);
{$ENDIF}
{$IFDEF FPC}
       FDataLink:=TRpDataLink.Create;
       FDataLink.databaseinfo:=databaseinfo;
       FDataLink.datainfo:=TRpDataInfoList(collection);
       FDataLink.datainfoitem:=self;
       FDataLink.DataSource:=FMasterSource;
       FDataLink.dbinfoitem:=databaseinfo.ItemByName(FDatabaseAlias);
       TSQLQuery(FSQLInternalQuery).DataSource:=FMasterSource;
       if datainfosource.cached then
        FMasterSource.DataSet:=datainfosource.CachedDataset
       else
        FMasterSource.DataSet:=datainfosource.Dataset;
       AssignParamValuesS(TSQLQuery(FSQLInternalQuery),datainfosource.Dataset);
{$ENDIF}
      end;
     rpdbHttp:
      begin
{$IFNDEF FPC}
{$IFNDEF USERPFDMEM}
        TRpMemDataSet(FSQLInternalQuery).RemoteServer := nil;
{$ENDIF}
{$ENDIF}
      end;
    end;
   end;
   if Not Assigned(FSQLInternalQuery) then
    Raise Exception.Create(SRpDriverNotSupported);

   if Cached then
   begin
    FSQLInternalQuery.AfterOpen:=OnConnect;
    FSQLInternalQuery.AfterClose:=OnDisConnect;
   end
   else
   begin
    FSQLInternalQuery.AfterOpen:=nil;
    FSQLInternalQuery.AfterClose:=nil;
   end;
   if Assigned(FDataLink) then
    FDataLink.DoRecordChange;
   inc(TRpDataInfoList(Collection).FLinksVersion);
   FSlowRows:=0;
   FCanWait:=CanWaitInThread(baseinfo);
   if FCanWait and Assigned(TRpDataInfoList(Collection).FOnDataWait) then
    TRpDataInfoList(Collection).RunDataCall(CallOpen,baseinfo.AbortCalls)
   else
    CallOpen;
{$IFDEF USEBDE}
   if (FSQLInternalQuery is TTable) then
   begin
    // Set the range start and range end
    if Length(Trim(FBDEFirstRange))>0 then
    begin
     SetRangeForTable(false);
    end;
    if Length(Trim(FBDELastRange))>0 then
    begin
     SetRangeForTable(true);
    end;
   end;
{$ENDIF}
{$IFDEF FIREDAC}
   if FSQLInternalQuery is TFDTable then
    SetRangeForFDTable;
{$ENDIF}
{$IFDEF USERPDATASET}
   if cached then
   begin
    FCachedDataset.AfterOpen:=OnConnect;
    FCachedDataset.AfterClose:=OnDisConnect;
//    FCachedDataset.DoClose;
    FCachedDataset.Dataset:=FDataset;
    FCachedDataset.DoOpen;
   end;
{$ENDIF}
  end;
  connecting:=false;
 except
  on E:Exception do
  begin
   connecting:=false;
(*{$IFDEF USEADO}
   // OleAuto can not be included into a package
   if (E.ClassName='EOleSysError') then
   begin
    Raise Exception.Create(Alias+':'+E.Message+' Error code:'+IntToStr(EOleSysError(E).ErrorCode));
   end
   else
{$ENDIF}*)
//    Raise Exception.Create(Alias+':'+E.Message);
    if not (E is ERpOperationAborted) then
     E.Message:=Alias+':'+E.Message;
    Raise;
//    Raise Exception.Create(Alias+':'+E.Message+':'+E.ClassName);
  end;
 end;
end;

 

procedure TRpDataInfoItem.DisConnect;
begin
 inc(TRpDataInfoList(Collection).FLinksVersion);
 if Assigned(FDataLink) then
 begin
  FDataLink.Free;
  FDataLink:=nil;
 end;
 if Assigned(FMasterSource) then
 begin
  FMasterSource.Free;
  FMasterSource:=nil;
 end;
 if Assigned(FDataset) then
 begin
{$IFDEF USERPDATASET}
  if Assigned(FCachedDataset) then
  begin
   FCachedDataset.AfterOpen:=nil;
   FCachedDataset.AfterClose:=nil;
   FCachedDataset.DoClose;
  end;
{$ENDIF}
  if Assigned(FSQLInternalQuery) then
  begin
   FSQLInternalQuery.AfterOpen:=nil;
   FSQLInternalQuery.AfterClose:=nil;
  end;
  if FDataset=FSQLInternalQuery then
   FDataset.Active:=false;
 end;
end;

procedure TRpDataInfoItem.DropQuery;
begin
 try
  DisConnect;
 except
 end;
 if FDataset=FSQLInternalQuery then
  FDataset:=nil;
 try
  FreeAndNil(FSQLInternalQuery);
 except
 end;
end;

function TRpDataInfoItem.IsDetailOfReadUnion(databaseinfo:TRpDatabaseInfoList):Boolean;
var
 i,index:integer;
 dbinfo:TRpDatabaseInfoItem;
 source:TRpDataInfoItem;
 datasetname:string;
 commonfields:TStringList;
begin
 Result:=false;
 if (FDataUnions.Count<1) or (Length(FDataSource)<1) or
  (Length(FMyBaseMasterFields)<1) or (Length(FMyBaseFilename)>0) then
  exit;
 dbinfo:=databaseinfo.ItemByName(FDatabaseAlias);
 if not Assigned(dbinfo) then
  exit;
 if dbinfo.Driver<>rpdatamybase then
  exit;
 if not Assigned(FDataset) then
  exit;
 if (FDataset<>FSQLInternalQuery) or (not FDataset.Active) then
  exit;
 commonfields:=TStringList.Create;
 try
  for i:=0 to FDataUnions.Count-1 do
  begin
   datasetname:=FDataUnions[i];
   ExtractUnionFields(datasetname,commonfields);
   index:=TRpDataInfoList(Collection).IndexOf(datasetname);
   if index<0 then
    exit;
   source:=TRpDataInfoList(Collection).Items[index];
   if not Assigned(source.Dataset) then
    exit;
   if (not source.Dataset.Active) or (not source.Dataset.Eof) then
    exit;
  end;
 finally
  commonfields.free;
 end;
 Result:=true;
end;

constructor TRpDatainfoitem.Create(Collection:TCollection);
begin
 inherited Create(Collection);

 FDataUnions:=TStringList.Create;
 FOpenOnStart:=true;
 FBDEType:=rpdquery;
{$IFDEF USERPDATASET}
 FCachedDataset:=TRpDataset.Create(nil);
{$ENDIF}
end;

destructor TRpDataInfoItem.Destroy;
begin
 try
  FDataUnions.free;
{$IFDEF USERPDATASET}
  FCachedDataset.free;
  FCachedDataset:=nil;
{$ENDIF}
  if assigned(FSQLInternalQuery) then
  begin
   if Assigned(FSQLInternalQuery.datasource) then
    FSQLInternalQuery.datasource.free;
   FSQLInternalQuery.free;
  end;
 finally
  inherited Destroy;
 end;
end;

constructor TRpConnAdmin.Create;
begin
 inherited Create;
 LoadConfig;
end;

procedure TRpConnAdmin.DeleteConnection(conname:string);
begin
 // A connection shared with .NET belongs to the .NET programs too: Delphi
 // only forgets its own parameters
 if IsDotNetConnection(conname) then
 begin
  ForgetDotNetDelphiParams(conname);
  exit;
 end;
 config.EraseSection(conname);
end;

procedure TRpConnAdmin.AddConnection(newname:string;drivername:string);
var
 alist:TStringList;
 i:integer;
begin
 // Erasing it would remove the connection of the .NET programs
 if IsDotNetConnection(newname) then
  Raise Exception.Create(Format(SRpDotNetCannotReplace,[newname]));
 config.EraseSection(newname);
 alist:=TStringList.Create;
 try
  drivers.ReadSectionValues(drivername,alist);
  config.WriteString(newname,'DriverName',drivername);
  for i:=0 to alist.count-1 do
  begin
   if Uppercase(alist.Names[i])<>'GETDRIVERFUNC' then
    if Uppercase(alist.Names[i])<>'VENDORLIB' then
     if Uppercase(alist.Names[i])<>'LIBRARYNAME' then
     begin
      config.WriteString(newname,alist.Names[i],alist.Values[alist.Names[i]]);
     end;
  end;
 finally
  alist.free;
 end;
end;

procedure TRpConnAdmin.GetConnectionNames(alist:TStrings;drivername:String);
var
 alist2:TStringList;
 i:integer;
begin
 alist.clear;
 alist2:=TStringList.Create;
 try
  config.ReadSections(alist2);
  for i:=0 to alist2.Count-1 do
  begin
   if Length(drivername)>0 then
   begin
    if UpperCase(config.ReadString(alist2.Strings[i],'DriverName',''))=
     UpperCase(drivername) then
     alist.Add(alist2.Strings[i])
    // A connection shared with .NET is also one of its Delphi driver
    else if IsDotNetConnection(alist2.Strings[i]) and
     SameText(EffectiveDriverName(alist2.Strings[i]),drivername) then
     alist.Add(alist2.Strings[i]);
   end
   else
    alist.Add(alist2.Strings[i]);
  end;
 finally
  alist2.free;
 end;
end;

// The lines of a section shared with .NET (read by the encoding rule of
// RpCreateConnectionsIni, the same in .NET)
procedure ReadDotNetSection(AConfig:TMemIniFile;const conname:string;
 ASection:TStrings);
begin
 AConfig.ReadSectionValues(conname,ASection);
end;

function TRpConnAdmin.IsDotNetConnection(const conname:string):Boolean;
begin
 Result:=Assigned(config) and (Length(Trim(conname))>0) and
  RpIsDotNetDriverName(config.ReadString(conname,'DriverName',''));
end;

function TRpConnAdmin.DotNetHasDelphiParams(const conname:string):Boolean;
var
 section:TStringList;
begin
 Result:=False;
 if not IsDotNetConnection(conname) then
  exit;
 section:=TStringList.Create;
 try
  ReadDotNetSection(config,conname,section);
  Result:=RpDotNetHasDelphiParams(section);
 finally
  section.Free;
 end;
end;

function TRpConnAdmin.GetDotNetProposedParams(const conname:string;
 params:TStrings):Boolean;
var
 section:TStringList;
begin
 Result:=False;
 params.Clear;
 if not IsDotNetConnection(conname) then
  exit;
 section:=TStringList.Create;
 try
  ReadDotNetSection(config,conname,section);
  Result:=RpDotNetProposeDelphiParams(section,params);
 finally
  section.Free;
 end;
end;

function TRpConnAdmin.GetDotNetDescription(const conname:string):string;
var
 section:TStringList;
begin
 Result:='';
 if not IsDotNetConnection(conname) then
  exit;
 section:=TStringList.Create;
 try
  ReadDotNetSection(config,conname,section);
  Result:=RpDotNetDescription(section);
 finally
  section.Free;
 end;
end;

function TRpConnAdmin.EffectiveDriverName(const conname:string):string;
var
 section:TStringList;
begin
 if not IsDotNetConnection(conname) then
 begin
  Result:=config.ReadString(conname,'DriverName','');
  exit;
 end;
 section:=TStringList.Create;
 try
  ReadDotNetSection(config,conname,section);
  Result:=RpDotNetEffectiveDriverName(section);
 finally
  section.Free;
 end;
end;

function TRpConnAdmin.ConnectionDisplayName(const conname:string):string;
begin
 if IsDotNetConnection(conname) then
  Result:=RpDotNetDisplayName(conname)
 else
  Result:=conname;
end;

procedure TRpConnAdmin.SetDotNetDelphiParams(const conname:string;
 params:TStrings);
var
 lines,keys,section:TStringList;
 i:integer;
 password,secret,secretkey:string;
begin
 if not IsDotNetConnection(conname) then
  Raise Exception.Create(Format(SRpDotNetNotFound,[conname,configfilename]));
 lines:=TStringList.Create;
 keys:=TStringList.Create;
 section:=TStringList.Create;
 try
  RpDotNetDelphiLines(params,lines);
  // Its Delphi.* keys, in memory; SaveConfig writes only those lines
  config.ReadSection(conname,keys);
  for i:=0 to keys.Count-1 do
   if SameText(Copy(Trim(keys[i]),1,Length(RP_DOTNET_DELPHI_PREFIX)),
    RP_DOTNET_DELPHI_PREFIX) then
    config.DeleteKey(conname,keys[i]);
  for i:=0 to lines.Count-1 do
   config.WriteString(conname,lines.Names[i],lines.ValueFromIndex[i]);
  // The password is the one of the connection, for every program
  // (Secret.Password, as the C# designer writes it): written only when it
  // is another one (or this Windows user can not read the one there is),
  // ciphered; without DPAPI it is not kept
  password:='';
  for i:=0 to params.Count-1 do
   if RpIsPasswordParamName(Trim(params.Names[i])) and
    (Length(params.ValueFromIndex[i])>0) then
   begin
    password:=params.ValueFromIndex[i];
    break;
   end;
  if Length(password)>0 then
  begin
   ReadDotNetSection(config,conname,section);
   if password<>RpDotNetPassword(section) then
   begin
    secret:=RpDpapiProtect(password);
    if Length(secret)>0 then
    begin
     secretkey:=RpDotNetPasswordKey(section);
     config.WriteString(conname,secretkey,secret);
    end;
   end;
  end;
  // In the file only what changed, in its lines; nothing else is rewritten
  SaveConfig;
 finally
  section.Free;
  keys.Free;
  lines.Free;
 end;
end;

procedure TRpConnAdmin.UpdateDotNetDelphiParams(const conname:string;
 values:TStrings);
var
 params:TStringList;
 i,index:integer;
 name:string;
begin
 params:=TStringList.Create;
 try
  GetConnectionParams(conname,params);
  for i:=0 to values.Count-1 do
  begin
   name:=Trim(values.Names[i]);
   if Length(name)=0 then
    continue;
   index:=params.IndexOfName(name);
   if index>=0 then
    params.Strings[index]:=name+'='+values.ValueFromIndex[i]
   else
    params.Add(name+'='+values.ValueFromIndex[i]);
  end;
  SetDotNetDelphiParams(conname,params);
 finally
  params.Free;
 end;
end;

procedure TRpConnAdmin.ForgetDotNetDelphiParams(const conname:string);
var
 params:TStringList;
begin
 params:=TStringList.Create;
 try
  SetDotNetDelphiParams(conname,params);
 finally
  params.Free;
 end;
end;



procedure TRpConnAdmin.GetDriverNames(alist:TStrings);
var
 alist2:TStringList;
 i:integer;
begin
 alist.clear;
 alist2:=TStringList.Create;
 try
  drivers.ReadSection('Installed Drivers',alist2);
  for i:=0 to alist2.count-1 do
   alist.add(alist2.Strings[i]);
 finally
  alist2.free;
 end;
end;

destructor TRpConnAdmin.Destroy;
begin
 // Without writing it (FPC would write the whole file): SaveConfig does
 RpFreeConnectionsIni(config);
 if Assigned(drivers) then
 begin
  drivers.free;
  drivers:=nil;
 end;
 FSnapshot.Free;
 FSnapshot:=nil;
 inherited Destroy;
end;

procedure TRpConnAdmin.SaveConfig;
var
 target:string;
begin
 if not Assigned(config) then
  exit;
 // The file it was read from
 target:=FConfigFile;
 if Length(target)=0 then
  target:=configfilename;
 if Length(target)=0 then
  exit;
 if not Assigned(FSnapshot) then
  FSnapshot:=TRpIniSnapshot.Create;
 RpIniSaveChanges(target,TRpIniSnapshot(FSnapshot),config);
 // What is in memory is what the file has now (for this program)
 TRpIniSnapshot(FSnapshot).Assign(config);
end;


function GetRegistryFile(Setting, Default: string; DesignMode: Boolean): string;
{$IFDEF MSWINDOWS}
  {$IFNDEF DELPHI2007UP}
var
  Reg: TRegistry;
{$ENDIF}
{$ENDIF}
//{$IFDEF LINUX}
//  GlobalFile: string;
//{$ENDIF}
begin
  // Deprecated get the driver path from registry file
  Result:='';
(*
  {$IFDEF MSWINDOWS}
  Result := '';
  {$IFNDEF DELPHI2007UP}
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_LOCAL_MACHINE;
    if Reg.OpenKeyReadOnly(SDBEXPRESSREG_SETTING) then
      Result := Reg.ReadString(Setting)
    else
    begin
     Reg.RootKey := HKEY_CURRENT_USER;
     if Reg.OpenKeyReadOnly(SDBEXPRESSREG_SETTING) then
      Result := Reg.ReadString(Setting)
    end;
  finally
    Reg.Free;
  end;
  {$ENDIF}
  if Result = '' then
    Result := ExtractFileDir(ParamStr(0)) + '\' + Default;
  {$ENDIF}
//  {$IFDEF LINUX}
//  Result := getenv('HOME') + SDBEXPRESSREG_USERPATH + Default;    { do not localize }
//  if not FileExists(Result) then
//  begin
//    GlobalFile := SDBEXPRESSREG_GLOBALPATH + Default + SConfExtension;
//    if FileExists(GlobalFile) then
//    begin
//      if DesignMode then
//      begin
//        if not CopyConfFile(GlobalFile, Result) then
//          DatabaseErrorFmt(SConfFileMoveError, [GlobalFile, Result])
//      end else
//        Result := GlobalFile;
//    end else
//      DatabaseErrorFmt(SMissingConfFile, [GlobalFile]);
//  end;
//  {$ENDIF}     *)
end;

{$IFDEF MSWINDOWS}
function ObtainDriverRegistryFile(DesignMode: Boolean = False): string;
begin
  Result := GetRegistryFile(SDRIVERREG_SETTING, sDriverConfigFile, DesignMode);
end;

function ObtainConnectionRegistryFile(DesignMode: Boolean = False): string;
begin
  Result := GetRegistryFile(SCONNECTIONREG_SETTING, sConnectionConfigFile, DesignMode);
end;
{$ENDIF}



procedure TRpConnAdmin.LoadConfig;
var
 dbxconpath,dbxdrivpath:String;
{$IFDEF MSWINDOWS}
 nconfigfilename:string;
{$ENDIF}
 fromresource:boolean;
 defaultdrivers:TMemIniFile;
{$IFNDEF MSWINDOWS}
 configdir:string;
{$ENDIF}

begin
 // Without writing it (FPC would write the whole file): SaveConfig does
 RpFreeConnectionsIni(config);
 if Assigned(drivers) then
 begin
  drivers.free;
  drivers:=nil;
 end;
 // Looks for ./borland in Linux registry in Windows
 {$IFDEF MSWINDOWS}
 // Looks the registry and if there is not registry
 // Use current dir
 driverfilename:=ObtainDriverRegistryFile;
 configfilename:=ObtainConnectionRegistryFile;
{$ELSE}
 configdir:=GetEnvironmentVariable('HOME')+'/.borland';
 if Length(configdir)>12 then
 begin
  if Not DirectoryExists(configdir) then
  begin
   // Another thread (or process) may create it at the same time
   if (not CreateDir(configdir)) and (not DirectoryExists(configdir)) then
    Raise Exception.Create(SRpDirCantBeCreated+'-'+configdir);
  end;
 end
 else
  configdir:='/usr/local/etc';
 driverfilename:=configdir+'/'+DBXDRIVERFILENAME;
 configfilename:=configdir+'/'+DBXCONFIGFILENAME;
 if  (configdir='/usr/local/etc') then
 begin
  driverfilename:=driverfilename+'.conf';
  configfilename:=configfilename+'.conf';
 end;
{$ENDIF}

 dbxconpath:=DBXConnectionsOverride;
 if Length(dbxconpath)=0 then
  dbxconpath:=DBXConnectionsFileOverride;
 dbxdrivpath:=DBXDriversOverride;
 // Override configuration if necessary
 if Length(dbxconpath)>0 then
  configfilename:=dbxconpath;
 if Length(dbxdrivpath)>0 then
  driverfilename:=dbxdrivpath;
{$IFDEF MSWINDOWS}
 if (not FileExists(driverfilename)) then
 begin
  driverfilename:=GetPublicPathSlash+'dbxdrivers.ini';
  configfilename:=GetPublicPathSlash+'dbxconnections.ini';
 end;
{$ENDIF}
 if (not FileExists(driverfilename)) then
 begin
  driverfilename:=Obtainininamelocaluserconfig('','','dbxdrivers');
{$IFNDEF MSWINDOWS}
  // The connections of ~/.borland (Kylix, the web server, the Linux
  // packages) are used although there is no dbxdrivers next to them, as the
  // drivers also come from the resource: first ~/.borland/dbxconnections,
  // then ~/.dbxconnections
  if not FileExists(configfilename) then
{$ENDIF}
  configfilename:=Obtainininamelocaluserconfig('','','dbxconnections');
 end;
 if FileExists(driverfilename) then
 begin
  drivers:=TMemInifile.Create(driverfilename);
    defaultdrivers:=LoadDbxDriversResourceIni('');
    try
     if Assigned(defaultdrivers) then
     begin
      MergeMissingIniValues(drivers,defaultdrivers);
      // Do not update de file when reading
      //drivers.UpdateFile;
     end;
    finally
     defaultdrivers.Free;
    end;
 end
 else
 begin
  {$IFDEF MSWINDOWS}
    driverfilename:=GetPublicPathSlash+'dbxdrivers.ini';
    configfilename:=GetPublicPathSlash+'dbxconnections.ini';
  {$ENDIF}
      if (Length(driverfilename)>0) and (not FileExists(driverfilename)) then
        drivers:=LoadDbxDriversResourceIni(driverfilename)
      else
        drivers:=LoadDbxDriversResourceIni('');
      fromresource:=Assigned(drivers);
      if fromresource and (Length(driverfilename)=0) then
        driverfilename:='';
    if not fromresource then
    begin
  {$IFNDEF MSWINDOWS}
     // Check if exists in the current dir
     if FileExists(DBXDRIVERFILENAME) then
     begin
      drivers:=TMemIniFile.Create(DBXDRIVERFILENAME);
      if configdir<>'/usr/local/etc' then
      begin
       CopyFileTo(DBXDRIVERFILENAME,driverfilename);
      end;
     end
     else
     begin
      // Check int /usr/local/etc
      if FileExists('/usr/local/etc/'+DBXDRIVERFILENAME+'.conf') then
      begin
       if configdir<>'/usr/local/etc' then
       begin
        CopyFileTo('/usr/local/etc/'+DBXDRIVERFILENAME+'.conf',driverfilename);
       end;
       drivers:=TMemIniFile.Create(driverfilename);
      end
      else
       Raise Exception.Create(SRpConfigFileNotExists+' - '+DBXDRIVERFILENAME);
     end;
  {$ELSE}
     Raise Exception.Create(SRpConfigFileNotExists+' - '+driverfilename);
  {$ENDIF}
    end;
 end;
 // An explicit connections file (DBXConnectionsOverride or the file override,
 // e.g. -dbxconnectionfile) wins over the defaults chosen above when the
 // drivers file was missing
 if Length(dbxconpath)>0 then
  configfilename:=dbxconpath;
 if FileExists(configfilename) then
 begin
  config:=RpCreateConnectionsIni(configfilename);
{$IFDEF USEVARIANTS}
 {$IFNDEF FPC}
   config.CaseSensitive:=false;
 {$ENDIF}
{$ENDIF}
 end
 else
 begin
{$IFDEF MSWINDOWS}
   // Get public folder
   nconfigfilename:=GetPublicPathSlash;
   if (Length(nconfigfilename)=0) then
     Raise Exception.Create(SRpConfigFileNotExists+' - '+configfilename);
   configfilename:=nconfigfilename+'dbxconnections.ini';
  config:=RpCreateConnectionsIni(configfilename);
{$IFDEF USEVARIANTS}
 {$IFNDEF FPC}
   config.CaseSensitive:=false;
 {$ENDIF}
{$ENDIF}
{$ELSE}
  // Check if exists in the current dir
  if FileExists(DBXCONFIGFILENAME) then
  begin
   config:=RpCreateConnectionsIni(DBXCONFIGFILENAME);
 {$IFNDEF FPC}
   config.CaseSensitive:=false;
 {$ENDIF}
   CopyFileTo(DBXCONFIGFILENAME,configfilename);
  end
  else
  begin
   // Check int /usr/local/etc
   if FileExists('/usr/local/etc/'+DBXCONFIGFILENAME+'.conf') then
   begin
    CopyFileTo('/usr/local/etc/'+DBXCONFIGFILENAME+'.conf',configfilename);
    config:=RpCreateConnectionsIni(configfilename);
 {$IFNDEF FPC}
    config.CaseSensitive:=false;
 {$ENDIF}
   end
   else
   begin
    // No registry found anywhere: start with an empty one at the writable
    // location (configfilename) instead of failing, so connections can be
    // added through the admin tools. The effective path is reported by the
    // diagnostics pages and the command line tools.
    config:=RpCreateConnectionsIni(configfilename);
 {$IFNDEF FPC}
    config.CaseSensitive:=false;
 {$ENDIF}
    try
     config.UpdateFile;
    except
     // Location not writable: keep the empty registry in memory anyway
    end;
   end;
  end
{$ENDIF}
 end;
 // What the file has now: SaveConfig writes only the changes made since
 FConfigFile:=config.FileName;
 if not Assigned(FSnapshot) then
  FSnapshot:=TRpIniSnapshot.Create;
 TRpIniSnapshot(FSnapshot).Assign(config);
end;

procedure TRpConnAdmin.GetConnectionParams(conname:string;params:TStrings);
var
 section:TStringList;
begin
 if not IsDotNetConnection(conname) then
 begin
  config.ReadSectionValues(conname,params);
  exit;
 end;
 // A connection shared with .NET: its Delphi parameters, or the proposed
 // ones while they are not defined (Connect does not open it with these
 // without asking, RpCheckDotNetConnection)
 section:=TStringList.Create;
 try
  ReadDotNetSection(config,conname,section);
  if RpDotNetHasDelphiParams(section) then
   RpDotNetDelphiParams(section,params)
  else
   RpDotNetProposeDelphiParams(section,params);
 finally
  section.Free;
 end;
end;

procedure TRpConnAdmin.GetDriverLibNames(const drivername:string;var LibraryName,VendorLib:string);
begin
 LibraryName:=drivers.ReadString(DriverName,DLLLIB_KEY,'');
 VendorLib:=drivers.ReadString(DriverName,VENDORLIB_KEY,'');
end;

function TRpDatabaseInfoItem.GetStreamFromSQL(sqlsentence:String;params:TStringList;paramlist:TRpParamList):TStream;
var
 data:TDataset;
 memstream:TMemoryStream;
 astream:TStream;
begin
 data:=OpenDatasetFromSQL(sqlsentence,params,false,paramlist);
 try
  if data.Eof then
   Raise Exception.Create(SRpExternalSectionNotFound);
  if data.FieldCount<1 then
   Raise Exception.Create(SRpExternalSectionNotFound);
  memstream:=TMemoryStream.Create;
  try
   astream:=data.CreateBlobStream(data.fields[0],bmRead);
   memstream.SetSize(astream.size);
{$IFDEF DOTNETD}
   memstream.CopyFrom(astream,memstream.size);
{$ENDIF}
{$IFNDEF DOTNETD}
   astream.Read(memstream.memory^,memstream.size);
{$ENDIF}
   memstream.Seek(0,soFromBeginning);
  except
   memstream.free;
   Raise;
  end;
  Result:=memstream;
 finally
  data.free;
 end;
end;

procedure TRpDataInfoItem.GetFieldNames(fieldlist,fieldtypes,fieldsizes:TStrings);
var
 report:TRpReport;
 alist:TStringList;
 tmpfile:string;
 i:integer;
 baseinfo:TRpDatabaseInfoItem;
 astring:string;
{$IFDEF MSWINDOWS}
 startinfo:TStartupinfo;
 linecount:string;
 FExename,FCommandLine:string;
 procesinfo:TProcessInformation;
{$ELSE}
{$ENDIF}
begin
 report:=TRpDataInfoList(Collection).FReport As TRpReport;
 // Opens the connection
 i:=report.databaseinfo.IndexOf(Databasealias);
 if i<0 then
  Raise Exception.Create(SRPDabaseAliasNotFound+' : '+FDatabaseAlias);
 baseinfo:=report.databaseinfo.items[i];
 case baseinfo.Driver of
  rpdatadriver:
   begin
    tmpfile:=RpTempFileName;
    alist:=TStringList.Create;
    try
     astring:=RpTempFileName;
     report.StreamFormat:=rpStreamXML;
     report.SaveToFile(astring);
     {$IFDEF MSWINDOWS}
     linecount:='';
     with startinfo do
     begin
      cb:=sizeof(startinfo);
      lpReserved:=nil;
      lpDesktop:=nil;
      lpTitle:=PChar('Report manager');
      dwX:=0;
      dwY:=0;
      dwXSize:=400;
      dwYSize:=400;
      dwXCountChars:=80;
      dwYCountChars:=25;
      dwFillAttribute:=FOREGROUND_RED or BACKGROUND_RED or BACKGROUND_GREEN or BACKGROUND_BLUe;
      dwFlags:=STARTF_USECOUNTCHARS or STARTF_USESHOWWINDOW;
      cbReserved2:=0;
      lpreserved2:=nil;
     end;

     FExename:=ExtractFilePath(ParamStr(0))+'net/printreport.exe';
     FCommandLine:=' -deletereport -showfields '+Alias+' "'+tmpfile+'" "'+
      astring+'"';
     if Not CreateProcess(Pchar(FExename),Pchar(Fcommandline),nil,nil,True,NORMAL_PRIORITY_CLASS or CREATE_NEW_PROCESS_GROUP,nil,nil,
     startinfo,procesinfo) then
      RaiseLastOSError;
     WaitForSingleObject(procesinfo.hProcess,60000);
{$ELSE}
    raise Exception.Create('Not implemented');
(*     aparams:=TStringList.Create;
     try
        aparams.Add('mono');
        aparams.Add(ExtractFilePath(ParamStr(0))+'printreport.exe');
        aparams.Add('-deletereport');
        aparams.Add('-showfields');
        aparams.Add(Alias);
        aparams.Add(tmpfile);
        aparams.Add(astring);
        ExecuteSystemApp(aparams,true);
     finally
        aparams.free;
     end;*)
{$ENDIF}
     alist.LoadFromFile(tmpfile);
     i:=0;
     while i<alist.Count do
     begin
      fieldlist.Add(alist.Strings[i]);
      fieldtypes.Add(alist.Strings[i+1]);
      if alist.Strings[i+2]<>'-1' then
       fieldsizes.Add(alist.Strings[i+2])
      else
       fieldsizes.Add('');
      i:=i+3;
     end;
    finally
     alist.free;
     SysUtils.DeleteFile(tmpfile);
    end;
   end;
  rpdotnet2driver:
   begin
    tmpfile:=RpTempFileName;
    alist:=TStringList.Create;
    try
     astring:=RpTempFileName;
     report.StreamFormat:=rpStreamXML;
     report.SaveToFile(astring);
{$IFNDEF MSWINDOWS}
     raise Exception.Create('Not Implemented');
     (*
     aparams:=TStringList.Create;
     try
        aparams.Add('mono');
        aparams.Add(ExtractFilePath(ParamStr(0))+'net2/printreport.exe');
        aparams.Add('-deletereport');
        aparams.Add('-showfields');
        aparams.Add(Alias);
        aparams.Add(tmpfile);
        aparams.Add(astring);
        ExecuteSystemApp(aparams,true);
     finally
        aparams.free;
     end;*)
{$ENDIF}
{$IFDEF MSWINDOWS}
     linecount:='';
     with startinfo do
     begin
      cb:=sizeof(startinfo);
      lpReserved:=nil;
      lpDesktop:=nil;
      lpTitle:=PChar('Report manager');
      dwX:=0;
      dwY:=0;
      dwXSize:=400;
      dwYSize:=400;
      dwXCountChars:=80;
      dwYCountChars:=25;
      dwFillAttribute:=FOREGROUND_RED or BACKGROUND_RED or BACKGROUND_GREEN or BACKGROUND_BLUe;
      dwFlags:=STARTF_USECOUNTCHARS or STARTF_USESHOWWINDOW;
      cbReserved2:=0;
      lpreserved2:=nil;
     end;

     FExename:=ExtractFilePath(ParamStr(0))+'net2\printreport.exe';
     FCommandLine:=' -deletereport -showfields '+Alias+' "'+tmpfile+'" "'+
      astring+'"';
     if Not CreateProcess(Pchar(FExename),Pchar(Fcommandline),nil,nil,True,NORMAL_PRIORITY_CLASS or CREATE_NEW_PROCESS_GROUP,nil,nil,
     startinfo,procesinfo) then
      RaiseLastOSError;
     WaitForSingleObject(procesinfo.hProcess,60000);
{$ENDIF}
     alist.LoadFromFile(tmpfile);
     i:=0;
     while i<alist.Count do
     begin
      fieldlist.Add(alist.Strings[i]);
      fieldtypes.Add(alist.Strings[i+1]);
      if alist.Strings[i+2]<>'-1' then
       fieldsizes.Add(alist.Strings[i+2])
      else
       fieldsizes.Add('');
      i:=i+3;
     end;
    finally
     alist.free;
     SysUtils.DeleteFile(tmpfile);
    end;
   end;
  else
  begin
    report.PrepareParamsBeforeOpen;
    Connect(report.databaseinfo,report.params);
    FillFieldsInfo(Dataset,fieldlist,fieldtypes,fieldsizes);
  end;
 end;
end;

procedure TRpDatabaseInfoItem.GetFieldNames(atable:String;fieldlist,fieldtypes,fieldsizes:TStrings;params:TRpParamList);
{$IFDEF USEZEOS}
var
 res:IZResultSet;
{$ENDIF}
{$IFDEF USEBDE}
var
  bdetable:TTable;
{$ENDIF}
begin
 Connect(params);
 case Driver of
  rpdatadbexpress:
   begin
{$IFDEF USESQLEXPRESS}
    SQLConnection.GetFieldNames(atable,fieldlist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
{$ENDIF}
   end;
  rpdataibx:
   begin
{$IFDEF USEIBX}
    FIBDatabase.GetFieldNames(atable,fieldlist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBX);
{$ENDIF}
   end;
  rpdatazeos:
   begin
{$IFDEF USEZEOS}
    res:=FZConnection.DbcConnection.GetMetadata.GetColumns('','',atable,'');
    fieldlist.Clear;
    if res.First then
     fieldlist.Add(res.GetStringByName('COLUMN_NAME'));
    while res.Next do
     fieldlist.Add(res.GetStringByName('COLUMN_NAME'));
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverZeos);
{$ENDIF}
   end;
  rpdatamybase:
   begin
    fieldlist.Clear;
   end;
  rpdatabde:
   begin
{$IFDEF USEBDE}
    bdetable:=TTable.Create(nil);
    try
     bdetable.DatabaseName:=FBDEDatabase.Databasename;
     bdetable.TableName:=atable;
     if Assigned(TRpDatabaseInfoList(Collection).FBDESession) then
      bdetable.SessionName:=TRpDatabaseInfoList(Collection).FBDESession.SessionName;
     bdetable.GetFieldNames(fieldlist);
    finally
     bdetable.free;
    end;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverBDE);
{$ENDIF}
   end;
  rpdataado:
   begin
{$IFDEF USEADO}
    ADOConnection.GetFieldNames(atable,fieldlist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverADO);
{$ENDIF}
   end;
  rpdataibo:
   begin
{$IFDEF USEIBO}
    fieldlist.clear;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBO);
{$ENDIF}
   end;
  rpdatadriver:
   begin
    Raise Exception.Create(SRpDriverNotSupported+' -  Dot net ');
   end;
  rpdotnet2driver:
   begin
    Raise Exception.Create(SRpDriverNotSupported+' -  Dot net 2');
   end;
 end;
end;


procedure TRpDatabaseInfoItem.GetTableNames(Alist:TStrings;params:TRpParamList);
{$IFDEF USEZEOS}
var
 res:IZResultSet;
{$ENDIF}
begin
 Connect(params);

 case Driver of
  rpdatadbexpress:
   begin
{$IFDEF USESQLEXPRESS}
    SQLConnection.GetTableNames(alist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
{$ENDIF}
   end;
  rpdataibx:
   begin
{$IFDEF USEIBX}
    FIBDatabase.GetTableNames(alist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBX);
{$ENDIF}
   end;
  rpdatazeos:
   begin
{$IFDEF USEZEOS}
    res:=FZConnection.DbcConnection.GetMetadata.GetTables('','','',nil);
    alist.Clear;
    if res.First then
     alist.Add(res.GetStringByName('TABLE_NAME'));
    while res.Next do
     alist.Add(res.GetStringByName('TABLE_NAME'));
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverZeos);
{$ENDIF}
   end;
  rpdatamybase:
   begin
    alist.Clear;
   end;
  rpdatabde:
   begin
{$IFDEF USEBDE}
    if Assigned(TRpDatabaseInfoList(Collection).FBDESession) then
     TRpDatabaseInfoList(Collection).FBDESession.GetTableNames(FBDEDatabase.Databasename,'',False,False,alist)
    else
     Session.GetTableNames(FBDEDatabase.Databasename,'',False,False,alist);
//    GetTableNames(alist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverBDE);
{$ENDIF}
   end;
  rpdataado:
   begin
{$IFDEF USEADO}
    ADOConnection.GetTableNames(alist);
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverADO);
{$ENDIF}
   end;
  rpdataibo:
   begin
{$IFDEF USEIBO}
    alist.clear;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBO);
{$ENDIF}
   end;
 end;
end;

function TRpDatabaseInfoItem.OpenDatasetFromSQL(sqlsentence:String;params:TStringList;onlyexec:Boolean;paramlist:TRpParamList):TDataset;
var
 FSQLInternalQuery:TDataset;
 i:integer;
 astream:TStream;
 param:TRpParamObject;
 paramname:String;
 avariant:Variant;
{$IFDEF USEADO}
  j:integer;
  adoParam:TParameter;
{$ENDIF}
begin
 Result:=nil;
 FSQLInternalQuery:=nil;
 // Connects and opens the dataset
 Connect(paramlist);
 case Driver of
  rpdatadbexpress:
   begin
{$IFDEF USESQLEXPRESS}
    FSQLInternalQuery:=TSQLQuery.Create(nil);
    TSQLQuery(FSQLInternalQuery).SQLConnection:=SQLConnection;
    TSQLQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
{$ENDIF}
   end;
  rpfiredac:
   begin
{$IFDEF FIREDAC}
    FSQLInternalQuery:=TFDQuery.Create(nil);
    TFDQuery(FSQLInternalQuery).Connection:=FDConnection;

    // Test disabling all
    //TFDCustomQuery(FSQLInternalQuery).FetchOptions.Mode:=fmOnDemand;
    // TFDCustomQuery(FSQLInternalQuery).FetchOptions.RowsetSize:=1000;


    //    TFDCustomQuery(FSQLInternalQuery).FetchOptions.Mode:=fmAll;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.PreprocessCmdText:=false;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.ParamCreate:=true;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.ParamExpand:=true;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.MacroCreate:=false;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.MacroExpand:=false;
    TFDCustomQuery(FSQLInternalQuery).ResourceOptions.EscapeExpand:=false;
    // ForwardOnly throw errors with Datadirect ODBC Driver
    // TFDCustomQuery(FSQLInternalQuery).FetchOptions.CursorKind:=ckForwardOnly;
    TFDQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;

{$ELSE}
  {$IFDEF FPC}
    FSQLInternalQuery := TSQLQuery.Create(nil);
    TSQLQuery(FSQLInternalQuery).DataBase := FSQLDBConnection;
    TSQLQuery(FSQLInternalQuery).Transaction := FSQLDBTransaction;
    TSQLQuery(FSQLInternalQuery).SQL.Text := SQLsentence;
  {$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverDBX);
  {$ENDIF}
{$ENDIF}
   end;
  rpdataibx:
   begin
{$IFDEF USEIBX}
    FSQLInternalQuery:=TIBQuery.Create(nil);
    TIBQuery(FSQLInternalQuery).Database:=FIBDatabase;
    TIBQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
    if Assigned(TIBQuery(FSQLInternalQuery).Database) then
    begin
     TIBQuery(FSQLInternalQuery).Transaction:=FIBTransaction;
    end;
    TIBQuery(FSQLInternalQuery).UniDirectional:=true;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBX);
{$ENDIF}
   end;
  rpdatazeos:
   begin
{$IFDEF USEZEOS}
    FSQLInternalQuery:=TZReadOnlyQuery.Create(nil);
    TZReadOnlyQuery(FSQLInternalQuery).Connection:=FZConnection;
    TZReadOnlyQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
//    TZReadOnlyQuery(FSQLInternalQuery).UniDirectional:=true;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverZeos);
{$ENDIF}
   end;
  rpdatamybase:
   begin
    Raise Exception.Create(SRpDriverNotSupported);
   end;
  rpdatabde:
   begin
{$IFDEF USEBDE}
    FSQLInternalQuery:=TQuery.Create(nil);
    if Assigned(TRpDatabaseInfoList(Collection).FBDESession) then
     TQuery(FSQLInternalQuery).SessionName:=TRpDatabaseInfoList(Collection).FBDESession.SessionName;
    TQuery(FSQLInternalQuery).DatabaseName:=FBDEDatabase.DatabaseName;
    TQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
//    TQuery(FSQLInternalQUery).UniDirectional:=True;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverBDE);
{$ENDIF}
   end;
  rpdataado:
   begin
{$IFDEF USEADO}
    FSQLInternalQuery:=TADOQuery.Create(nil);
    TADOQuery(FSQLInternalQuery).Connection:=ADOConnection;
    TADOQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
//    TADOQuery(FSQLInternalQuery).CursorType:=ctOpenForwardOnly;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverADO);
{$ENDIF}
   end;
  rpdataibo:
   begin
{$IFDEF USEIBO}
    FSQLInternalQuery:=TIBOQuery.Create(nil);
    TIBOQuery(FSQLInternalQuery).IB_Connection:=FIBODatabase;
    TIBOQuery(FSQLInternalQuery).SQL.Text:=SQLsentence;
    TIBOQuery(FSQLInternalQuery).UniDirectional:=true;
{$ELSE}
    Raise Exception.Create(SRpDriverNotSupported+' - '+SrpDriverIBO);
{$ENDIF}
   end;
 end;
 // The drivers without a query here (Reportman AI Agent, .Net) ended in an
 // access violation (a report library on them)
 if not Assigned(FSQLInternalQuery) then
  Raise Exception.Create(SRpDriverNotSupported);
 // Assigns parameters
 if assigned(params) then
 begin
  for i:=0 to params.count-1 do
  begin
   param:=TRpParamObject(params.Objects[i]);
   if not assigned(param) then
    continue;
   paramname:=Trim(params.Strings[i]);
   if Length(paramname)<1 then
    continue;
   astream:=nil;
   avariant:=Null;
   if Assigned(param.stream) then
    astream:=param.stream
   else
    avariant:=param.Value;
   case Driver of
    rpdatadbexpress:
     begin
{$IFDEF USESQLEXPRESS}
      if assigned(astream) then
      begin
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).LoadFromStream(astream,ftBlob);
      end
      else
      begin
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
          VariantTypeToDataType(avariant);
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
    rpfiredac:
     begin
{$IFDEF FIREDAC}
      if assigned(astream) then
      begin
       TFDQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TFDQuery(FSQLInternalQuery).ParamByName(paramName).LoadFromStream(astream,ftBlob);
      end
      else
      begin
       TFDQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
          VariantTypeToDataType(avariant);
       TFDQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
{$IFDEF FPC}
      if assigned(astream) then
      begin
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).LoadFromStream(astream,ftBlob);
      end
      else
      begin
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
          VariantTypeToDataType(avariant);
       TSQLQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
    rpdataibx:
     begin
{$IFDEF USEIBX}
      if assigned(astream) then
      begin
       TIBQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TIBQuery(FSQLInternalQuery).ParamByName(paramName).LoadFromStream(astream,ftBlob);
      end
      else
      begin
       TIBQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
        VariantTypeToDataType(avariant);
       TIBQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
    rpdatazeos:
     begin
{$IFDEF USEZEOS}
      if assigned(astream) then
      begin
       TZReadOnlyQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TZReadOnlyQuery(FSQLInternalQuery).ParamByName(paramName).LoadBinaryFromStream(astream);
      end
      else
      begin
       TZReadOnlyQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
        VariantTypeToDataType(avariant);
       TZReadOnlyQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
    rpdatabde:
     begin
{$IFDEF USEBDE}
      if assigned(astream) then
      begin
       TQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=ftBlob;
       TQuery(FSQLInternalQuery).ParamByName(paramName).LoadFromStream(astream,ftBlob);
      end
      else
      begin
       TQuery(FSQLInternalQuery).ParamByName(paramName).DataType:=
        VariantTypeToDataType(avariant);
       TQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
    rpdataado:
     begin
{$IFDEF USEADO}
      if assigned(astream) then
      begin
       for j := 0 to TADOQuery(FSQLInternalQuery).Parameters.Count - 1 do
       begin
        adoParam := TADOQuery(FSQLInternalQuery).Parameters.Items[j];
        if (UpperCase(adoParam.Name) = UpperCase(paramName)) then
        begin
         adoParam.DataType:=ftBlob;
         adoParam.LoadFromStream(astream,ftBlob);
        end;
       end;
      end
      else
      begin
       for j := 0 to TADOQuery(FSQLInternalQuery).Parameters.Count - 1 do
       begin
        adoParam := TADOQuery(FSQLInternalQuery).Parameters.Items[j];
        if (adoParam.Name = paramName) then
        begin
         adoParam.DataType := VariantTypeToDataType(avariant);
         adoParam.Value := avariant;
        end;
       end;
      end;
{$ENDIF}
     end;
    rpdataibo:
     begin
{$IFDEF USEIBO}
      if assigned(astream) then
      begin
       TIBOQuery(FSQLInternalQuery).ParamByName(paramName).Assign(astream);
      end
      else
      begin
//       TIBOQuery(FSQLInternalQuery).ParamByName(paramName).AsVariant:=avariant;
       TIBOQuery(FSQLInternalQuery).ParamByName(paramName).Value:=avariant;
      end;
{$ENDIF}
     end;
   end;
  end;
 end;
 if onlyexec then
 begin
  // Executes
  case Driver of
   rpdatadbexpress:
    begin
 {$IFDEF USESQLEXPRESS}
     TSQLQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
   rpdataibx:
    begin
 {$IFDEF USEIBX}
     TIBQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
   rpdatazeos:
    begin
 {$IFDEF USEZEOS}
     TZReadOnlyQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
   rpdatamybase:
    begin
     Raise Exception.Create(SRpDriverNotSupported);
    end;
   rpdatabde:
    begin
 {$IFDEF USEBDE}
     TQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
   rpdataado:
    begin
 {$IFDEF USEADO}
     TADOQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
   rpdataibo:
    begin
 {$IFDEF USEIBO}
     TIBOQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
  rpfiredac:
    begin
 {$IFDEF FIREDAC}
     TFDQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
 {$IFDEF FPC}
     TSQLQuery(FSQLInternalQuery).ExecSQL;
 {$ENDIF}
    end;
  end;
 end
 else
  FSQLInternalQuery.Active:=True;

 if onlyexec then
  FSQLInternalQuery.Free
 else
  Result:=FSQLInternalQuery;
end;

procedure GetRpDatabaseDrivers(alist:TStrings);
begin
 alist.clear;
 alist.Add('Borland DBExpress');
 alist.Add('B.MyBase and text files');
 alist.Add('Interbase Express');
 alist.Add('Borland Database Engine');
 alist.Add('Microsoft DAO');
 alist.Add('Interbase Objects');
 alist.Add('Zeos Database Objects');
 alist.Add('Dot Net Connection');
 alist.Add('Dot Net 2 Connection');
 alist.Add('FireDac');
 alist.Add('Reportman AI Agent');
end;


procedure TRpDataInfoList.IntDisableLink(alist:TStringList;i:integer);
var
 index:integer;
 j:integer;
begin
 for j:=0 to Count-1 do
 begin
  index:=alist.IndexOf(IntToStr(i));
  if index>=0 then
  begin
   if i<>j then
   begin
    if assigned(items[j].FMasterSource) then
    begin
     if items[j].FDataSource=items[i].Alias then
     begin
      IntDisableLink(alist,j);
     end;
    end;
   end;
  end;
 end;
 if Assigned(Items[i].FMasterSource) then
 begin
  index:=alist.IndexOf(IntToStr(i));
  if index>=0 then
  begin
   Items[i].FMasterSource.Enabled:=false;
   alist.Delete(index);
  end;
 end;
end;



procedure TRpDataInfoList.DisableLinks;
var
 alist:TStringList;
 i:integer;
begin
 alist:=TStringList.Create;
 try
  for i:=0 to Count-1 do
  begin
   alist.Add(IntToStr(i));
  end;
  for i:=0 to Count-1 do
  begin
   IntDisableLink(alist,i);
  end;
 finally
  alist.free;
 end;
end;

procedure TRpDataInfoList.IntEnableLink(alist:TStringList;i:integer);
var
 index:integer;
 sindex:integer;
begin
 index:=alist.IndexOf(IntToStr(i));
 if index<0 then
  exit;
 // Enables first the master source
 if Assigned(Items[i].FMasterSource) then
 begin
  sindex:=IndexOf(Items[i].FDataSource);
  if sindex>=0 then
  begin
   IntEnableLink(alist,sindex);
  end;
  Items[i].FMasterSource.Enabled:=True;
 end;
 alist.Delete(index);
end;

procedure TRpDataInfoList.EnableLinks;
var
 alist:TStringList;
 i:integer;
begin
 alist:=TStringList.Create;
 try
  for i:=0 to Count-1 do
  begin
   alist.Add(IntToStr(i));
  end;
  for i:=0 to Count-1 do
  begin
   IntEnableLink(alist,i);
  end;
 finally
  alist.free;
 end;
end;

procedure ParseFields(fields:String;list:TStrings);
var
 fieldrest:string;
 index:integer;
begin
 fieldrest:=fields;
 list.clear;
 repeat
  index:=Pos(';',fieldrest);
  if index>0 then
  begin
   list.add(Copy(fieldrest,1,index-1));
   fieldrest:=Copy(fieldrest,index+1,Length(fieldrest));
  end;
 until index<1;
 list.add(fieldrest);
end;



function CombineParallel(data1:TRpMemDataSet;data2:TDataset;prefix:string;commonfields:TStrings;originalfields:TStrings):TRpMemDataSet;
var
 aresult:TRpMemDataSet;
 lfields1:TStringList;
 lfields2:TStringList;
 i,index:integer;
 fname:string;
 fdef:TFieldDef;
 attributes:TFieldAttributes;
 indexfieldnames:string;
{$IFDEF FPC}
 keynames:string;
 keyvalues:Variant;
{$ENDIF}
begin
 aresult:=TRpMemDataSet.Create(nil);
 lfields1:=TStringList.Create;
 lfields2:=TStringList.Create;
 try
  aresult.FieldDefs.Assign(data1.FieldDefs);
  // A row only the second dataset has leaves the fields of the first one empty:
  // a NOT NULL column of the first dataset must not refuse it
  for i:=0 to aresult.FieldDefs.Count-1 do
  begin
   attributes:=aresult.FieldDefs[i].Attributes;
   Exclude(attributes,faRequired);
   Exclude(attributes,faReadOnly);
   aresult.FieldDefs[i].Attributes:=attributes;
  end;
  aresult.FieldDefs.Add(prefix,ftInteger);
  indexfieldnames:=prefix;
  for i:=0 to originalfields.Count-1 do
  begin
   indexfieldnames:=indexfieldnames+';'+originalfields[i];
  end;
  aresult.IndexDefs.Add('IPRIMINDEX',indexfieldnames,[]);
  if indexfieldnames<>prefix then
   aresult.IndexFieldNames:=indexfieldnames;
  for i:=0 to data2.FieldDefs.Count-1 do
  begin
   fname:=UpperCase(data2.FieldDefs.Items[i].Name);
   index:=commonfields.IndexOf(fname);
   if (index<0) then
   begin
    lfields1.Add(data2.FieldDefs.Items[i].Name);
    lfields2.Add(prefix+data2.FieldDefs.Items[i].Name);
    fdef:=aresult.FieldDefs.AddFieldDef;
    fdef.DataType:=data2.FieldDefs[i].DataType;
    fdef.Precision:=data2.FieldDefs[i].Precision;
    fdef.Size:=data2.FieldDefs[i].Size;
//    fdef.Assign(data2.FieldDefs[i]);
    fdef.Name:=prefix+data2.FieldDefs.Items[i].Name;
    fdef.DisplayName:=fdef.Name;
   end
   else
   begin
    lfields1.Add(data2.FieldDefs.Items[i].Name);
    lfields2.Add(data2.FieldDefs.Items[i].Name);
   end;
  end;
  aresult.CreateDataSet;
  data1.First;
  while not data1.Eof do
  begin
   aresult.Append;
   try
    for i:=0 to data1.Fields.Count-1 do
    begin
     aresult.Fields[i].AsVariant:=data1.Fields[i].AsVariant;
    end;
    aresult.FieldByName(prefix).Value:=0;
    aresult.Post;
   except
    aresult.Cancel;
    raise;
   end;
   data1.Next;
  end;
  aresult.First;
  while not data2.eof do
  begin
   if aresult.Indexfieldnames<>'' then
   begin
{$IFDEF FPC}
    // TBufDataset has no SetKey/GotoKey: locate the first still unmatched row
    // (prefix=0) with the same key values, as GotoKey does in Delphi
    keynames:=prefix;
    keyvalues:=VarArrayCreate([0,commonfields.Count],varVariant);
    keyvalues[0]:=0;
    for i:=0 to commonfields.Count-1 do
    begin
     keynames:=keynames+';'+originalfields[i];
     keyvalues[i+1]:=data2.FieldByName(commonfields.Strings[i]).AsVariant;
    end;
    if aresult.Locate(keynames,keyvalues,[]) then
     aresult.Edit
    else
     aresult.Append;
{$ELSE}
    aresult.SetKey;
    for i:=0 to commonfields.Count-1 do
    begin
     aresult.FieldByName(originalfields[i]).AsVariant:=data2.FieldByName(commonfields.Strings[i]).AsVariant;
    end;
    aresult.FieldByName(prefix).Value:=0;
    if (aresult.GotoKey) then
     aresult.Edit
    else
     aresult.Append;
{$ENDIF}
   end
   else
   begin
    if aresult.Eof then
     aresult.Append
    else
     aresult.Edit;
   end;
   try
    for i:=0 to data2.fields.Count-1 do
    begin
     aresult.FieldByName(lfields2.Strings[i]).AsVariant:=data2.FieldByName(lfields1.Strings[i]).AsVariant;
    end;
    aresult.FieldByName(prefix).Value:=1;
    aresult.Post;
   except
    aresult.cancel;
    raise;
   end;
   data2.Next;
   if aresult.indexfieldnames='' then
    aresult.Next;
  end;
 finally
  lfields1.free;
  lfields2.free;
 end;
 aresult.first;
 Result:=aresult;
end;


{$IFDEF USERPDATASET}
{$IFNDEF FPC}
// The sum of two values of a grouped union: numbers and times are added, texts
// joined, a date moves by a number of days or by a time. Without a sum with a
// meaning the first value stays: two dates (their sum as numbers is a date of
// the year 2152) and images, that can not be added. The same rule is in the C#
// engine (AddUnionValues)
function AddUnionValues(const avalue1,avalue2:Variant):Variant;

 function IsDate(const avalue:Variant):boolean;
 begin
  Result:=(VarType(avalue)=varDate) or VarIsSQLTimeStamp(avalue);
 end;

var
 date1,date2:TDateTime;
begin
 if VarIsArray(avalue1) or VarIsArray(avalue2) then
  Result:=avalue1
 else
 if IsDate(avalue1) and IsDate(avalue2) then
 begin
  date1:=VarToDateTime(avalue1);
  date2:=VarToDateTime(avalue2);
  // The day 0 is a time without a date
  if (Trunc(date1)<>0) and (Trunc(date2)<>0) then
   Result:=avalue1
  else
   Result:=VarFromDateTime(date1+date2);
 end
 else
  Result:=avalue1+avalue2;
end;
{$ENDIF}

procedure CombineAddDataset(client:TRpMemDataSet;data:TDataset;group:boolean);
var
 i,index:integer;
 groupfields:TStringList;
 groupfieldindex:TStringList;
 grouped:boolean;
 fielddef:TFieldDef;
 attributes:TFieldAttributes;
begin
 groupfields:=TStringList.Create;
 groupfieldindex:=TStringList.Create;
 try
  if (client.FieldDefs.Count = 0) then
  begin
  // Combine the two datasets
  client.Close;
  client.FieldDefs.Assign(data.FieldDefs);
  // The other datasets of the union may leave a field empty (a NOT NULL column
  // of the first one)
  for i := 0 to client.FieldDefs.Count-1 do
  begin
    fielddef:=client.FieldDefs[i];
    if ((faReadOnly in fielddef.Attributes) or (faRequired in fielddef.Attributes)) then
    begin
     attributes:=fielddef.Attributes;
     Exclude(attributes,faReadOnly);
     Exclude(attributes,faRequired);
     fielddef.Attributes := attributes;
    end
  end;
   client.CreateDataSet;
  end;
  if (data.fields.Count>client.Fields.Count) then
  begin
   Raise Exception.Create(SRpCannotCombine);
  end;
  if group then
  begin
   ParseFields(client.IndexFieldNames,groupfields);
   for i:=0 to groupfields.count-1 do
   begin
    groupfieldindex.Add(IntToStr(client.FieldByName(groupfields.strings[i]).index));
   end;
  end;
  while not data.eof do
  begin
   grouped:=false;
   if Group then
   begin
{$IFDEF FPC}
    Raise Exception.Create('Group union not implemented in TRpMemDataSet');
{$ENDIF}
{$IFNDEF FPC}
    client.SetKey;
    for i:=0 to groupfieldindex.count-1 do
    begin
     index:=StrToInt(groupfieldindex.Strings[i]);
     client.Fields[index].AsVariant:=data.Fields[index].AsVariant;
    end;
    if client.GotoKey then
    begin
     grouped:=true;
     client.edit;
     try
      for i:=0 to data.fieldcount-1 do
      begin
       index:=groupfieldindex.IndexOf(IntToStr(i));
       if index<0 then
       begin
        if Not data.Fields[i].IsNull then
        begin
         if client.Fields[i].IsNull then
          client.Fields[i].AsVariant:=data.Fields[i].AsVariant
         else
          client.Fields[i].AsVariant:=AddUnionValues(client.Fields[i].AsVariant,data.Fields[i].AsVariant);
        end;
       end;
      end;
      client.post;
     except
      client.cancel;
      raise;
     end;
    end;
{$ENDIF}
   end;
   if not grouped then
   begin
    client.Append;
    try

     for i:=0 to data.fieldcount-1 do
     begin
      client.Fields[i].AsVariant:=data.Fields[i].AsVariant;
     end;
     client.post;
    except
     client.cancel;
     raise;
    end;
   end;
   data.Next;
  end;
  client.First;
  if data is TRpMemDataSet then
   TRpMemDataSet(data).First;
 finally
  groupfields.free;
  groupfieldindex.free;
 end;
end;
{$ENDIF}



procedure TRpDatabaseInfoItem.ReadAdoConnectionString(Reader:TReader);
begin
 FAdoConnectionString:=ReadWideString(Reader);
end;

procedure TRpDatabaseInfoItem.WriteAdoConnectionString(Writer:TWriter);
begin
 WriteWideString(Writer, FAdoConnectionString);
end;

procedure TRpDatabaseInfoList.SaveToFile(ainifile:String);
var
 i:integer;
 inif:TMemInifile;
 concount:integer;
 aitem:TRpDatabaseInfoItem;
 conname:String;
begin
 inif:=TMemInifile.Create(ainifile);
 try
  concount:=Count;
  inif.WriteInteger('REPMAN_CONNECTIONS','COUNT',concount);
  for i:=0 to concount-1 do
  begin
   aitem:=Items[i];
   conname:='REPMAN_CONNECTION'+IntToStr(i);
   inif.WriteString(conname,'NAME',aitem.FAlias);
   inif.WriteString(conname,'ADOSTRING',aitem.ADOConnectionString);
   inif.WriteBool(conname,'LOADPARAMS',aitem.LoadParams);
   inif.WriteBool(conname,'LOADDRIVERPARAMS',aitem.LoadDriverParams);
   inif.WriteBool(conname,'LOGINPROMPT',aitem.LoginPrompt);
   inif.WriteInteger(conname,'DRIVER',Integer(aitem.Driver));
   inif.WriteString(conname,'REPORTTABLE',aitem.ReportTable);
   inif.WriteString(conname,'REPORTFIELD',aitem.ReportField);
   inif.WriteString(conname,'REPORTSEARCHFIELD',aitem.ReportSearchField);
   inif.WriteString(conname,'REPORTGROUPSTABLE',aitem.ReportGroupsTable);
  end;
  inif.UpdateFile;
 finally
  inif.free;
 end;
end;

procedure TRpDatabaseInfoList.LoadFromFile(ainifile:String);
var
 i:integer;
 inif:TMemInifile;
 concount:integer;
 aitem:TRpDatabaseInfoItem;
 aname:String;
 conname:String;
begin
 inif:=TMemInifile.Create(ainifile);
 try
  Clear;
  concount:=inif.ReadInteger('REPMAN_CONNECTIONS','COUNT',0);
  for i:=0 to concount-1 do
  begin
   conname:='REPMAN_CONNECTION'+IntToStr(i);
   aname:=inif.ReadString(conname,'NAME','CONNECTION'+IntToStr(i));
   aitem:=Add(aname);
   aitem.ADOConnectionString:=inif.ReadString(conname,'ADOSTRING',aitem.ADOConnectionString);
   aitem.LoadParams:=inif.ReadBool(conname,'LOADPARAMS',aitem.LoadParams);
   aitem.LoadDriverParams:=inif.ReadBool(conname,'LOADDRIVERPARAMS',aitem.LoadDriverParams);
   aitem.LoginPrompt:=inif.ReadBool(conname,'LOGINPROMPT',aitem.LoginPrompt);
   aitem.Driver:=TRpDbDriver(inif.ReadInteger(conname,'DRIVER',Integer(aitem.Driver)));
   aitem.ReportTable:=inif.ReadString(conname,'REPORTTABLE',aitem.ReportTable);
   aitem.ReportField:=inif.ReadString(conname,'REPORTFIELD',aitem.ReportField);
   aitem.ReportSearchField:=inif.ReadString(conname,'REPORTSEARCHFIELD',aitem.ReportSearchField);
   aitem.ReportGroupsTable:=inif.ReadString(conname,'REPORTGROUPSTABLE',aitem.ReportGroupsTable);
  end;
 finally
  inif.free;
 end;
end;

procedure TRpDatabaseInfoItem.CreateLibrary(reporttable,reportfield,reportsearchfield,groupstable:String;paramlist:TRpParamList);
var
 astring:String;
begin
 // Creates the library
 astring:='CREATE TABLE '+reporttable+' ('+reportsearchfield+' VARCHAR(50) NOT NULL,'+
  reportfield+' BLOB,REPORT_GROUP INTEGER,USER_FLAG INTEGER,PRIMARY KEY ('+reportsearchfield+'))';
 OpenDatasetFromSQL(astring,nil,true,paramlist);
 // The groups table of the library (it was always REPMAN_GROUPS)
 if Length(Trim(groupstable))<1 then
  groupstable:='REPMAN_GROUPS';
 astring:='CREATE TABLE '+groupstable+' (GROUP_CODE INTEGER NOT NULL,'+
  'GROUP_NAME VARCHAR(50),PARENT_GROUP INTEGER NOT NULL,'+
  'PRIMARY KEY (GROUP_CODE))';
 OpenDatasetFromSQL(astring,nil,true,paramlist);
end;



function TRpDatabaseInfoList.GetReportStream(ConnectionName:String;ReportName:WideString;paramlist:TRpParamList):TStream;
var
 index:integer;
begin
 index:=IndexOf(ConnectionName);
 if index<0 then
  Raise Exception.Create(SRPDabaseAliasNotFound+':'+ConnectionName);
 Result:=Items[index].GetReportStream(Reportname,paramlist);
end;

procedure TRpDatabaseInfoList.SaveReportStream(ConnectionName:String;ReportName:WideString;astream:TStream;paramlist:TRpParamList);
var
 index:integer;
begin
 index:=IndexOf(ConnectionName);
 if index<0 then
  Raise Exception.Create(SRPDabaseAliasNotFound+':'+ConnectionName);
 Items[index].SaveReportStream(Reportname,astream,paramlist);
end;


function TRpDatabaseInfoItem.GetReportStream(ReportName:WideString;paramlist:TRpParamList):TStream;
var
 astring:String;
 params:TStringList;
 aparam:TRpParamObject;
 adata:TDataset;
 astream:TStream;
begin
 astring:='SELECT '+ReportField+' FROM '+
  ReportTable+' WHERE '+ReportSearchField+
  '=:REPNAME';
 params:=TStringList.Create;
 try
  aparam:=TRpParamObject.Create;
  try
   // WideStrings not supported by most dbdrivers
   aparam.Value:=String(reportname);
   params.AddObject('REPNAME',aparam);
   adata:=OpenDatasetFromSQL(astring,params,false,paramlist);
   try
    if adata.eof and adata.Bof then
     Raise Exception.Create(SRptReportnotfound+':'+Alias+':'+ReportName);
    astream:=adata.CreateBlobStream(adata.Fields[0],bmRead);
    try
     Result:=TMemoryStream.Create;
     Result.CopyFrom(astream,astream.Size);
     Result.Seek(0,soFromBeginning);
    finally
     astream.free;
    end;
   finally
    adata.free;
   end;
  finally
   aparam.free;
  end;
 finally
  params.free;
 end;
end;

procedure TRpDatabaseInfoItem.SaveReportStream(ReportName:WideString;astream:TStream;paramlist:TRpParamList);
var
 astring:String;
 params:TStringList;
 aparam,aparam2:TRpParamObject;
 adata:TDataset;
begin
 params:=TStringList.Create;
 try
  aparam:=TRpParamObject.Create;
  aparam2:=TRpParamObject.Create;
  try
   // WideStrings not supported
   aparam.Value:=String(reportname);
   aparam2.Stream:=astream;
   params.AddObject('REPNAME',aparam);
   // if the report does not exists raise an error
   astring:='SELECT '+ReportSearchField+' FROM '+
    ReportTable+' WHERE '+ReportSearchField+
    '=:REPNAME';
   adata:=OpenDatasetFromSQL(astring,params,false,paramlist);
   try
    if adata.eof and adata.Bof then
     Raise Exception.Create(SRptReportnotfound+':'+Alias+':'+ReportName);
   finally
    adata.free;
   end;
   astring:='UPDATE '+ReportTable+' SET '+ReportField+'=:REPORT'
    +' WHERE '+ReportSearchField+
    '=:REPNAME';
   params.AddObject('REPORT',aparam2);
   OpenDatasetFromSQL(astring,params,true,paramlist);
   DoCommit;
  finally
   aparam.free;
   aparam2.free;
  end;
 finally
  params.free;
 end;
end;

{$IFDEF FPC}
procedure TRpDatabaseInfoList.FillTreeDir(ConnectionName:String;alist:TStrings);
begin
 Raise Exception.Create('FIllTreeDir Not implemented on Freepascal version');
end;
{$ENDIF}
{$IFNDEF FPC}
procedure TRpDatabaseInfoList.FillTreeDir(ConnectionName:String;alist:TStrings);
var
 index:integer;
 adatareports:TDataset;
 adatagroups:TDataset;
 dbinfo:TRpDatabaseInfoItem;
 DReportgroups,DReportgroups2:TRpMemDataSet;
 Dreports:TRpMemDataSet;
 groupcode:Integer;
 grouppath:string;
 sqltext:string;
 havegroup:Boolean;
 i:integer;


 function CalcGroupPath(acode:Integer):String;
 var
  parent:integer;
  agroupname:String;
 begin
  if DReportgroups2.FindKey([acode]) then
  begin
   parent:=0;
   if Not DReportgroups2.FieldByName('PARENT_GROUP').IsNull then
    parent:=DReportgroups2.FieldByName('PARENT_GROUP').AsInteger;
   if parent<0 then
    parent:=0;
   agroupname:=DReportgroups2.FieldByName('GROUP_NAME').AsString;
   if parent>0 then
    Result:=CalcGroupPath(parent)+C_DIRSEPARATOR+agroupname
   else
    Result:=agroupname;
  end
  else
   Result:='';
 end;

begin
 index:=IndexOf(ConnectionName);
 if index<0 then
  Raise Exception.Create(SRPAliasNotExists+' - '+Connectionname);
 adatagroups:=nil;
 alist.Clear;
 dbinfo:=Items[Index];
 dbinfo.Connect(nil);
 sqltext:='SELECT '+dbinfo.ReportSearchField;
 if Length(dbinfo.Reportgroupstable)>0 then
 begin
  if dbinfo.Reportgroupstable='GINFORME' then
   sqltext:=sqltext+',GRUPO AS REPORT_GROUP'
  else
   sqltext:=sqltext+',REPORT_GROUP';
 end;
 sqltext:=sqltext+' FROM '+dbinfo.reporttable;
 adatareports:=dbinfo.OpenDatasetFromSQL(sqltext,nil,false,nil);
 try
  if Length(dbinfo.Reportgroupstable)>0 then
  begin
   if dbinfo.ReportGroupsTable='GINFORME' then
   begin
    adatagroups:=
     dbinfo.OpenDatasetFromSQL('SELECT CODIGO AS GROUP_CODE,NOMBRE AS GROUP_NAME,'+
       ' GRUPO AS PARENT_GROUP FROM '+dbinfo.Reportgroupstable,nil,false,nil);
   end
   else
    adatagroups:=
     dbinfo.OpenDatasetFromSQL('SELECT GROUP_CODE,GROUP_NAME,'+
       ' PARENT_GROUP FROM '+dbinfo.Reportgroupstable,nil,false,nil);
  end;
  try
   // Fill client dataset helpers
   DReportGroups:=TRpMemDataSet.Create(nil);
   DReportGroups2:=TRpMemDataSet.Create(nil);
   DReports:=TRpMemDataSet.Create(nil);
   try
    DReportGroups.FieldDefs.Add('GROUP_CODE',ftInteger,0,true);
    DReportGroups.FieldDefs.Add('GROUP_NAME',ftString,100,false);
    DReportGroups.FieldDefs.Add('PARENT_GROUP',ftInteger,0,false);
    DReportGroups.FieldDefs.Add('GROUP_PATH',ftMemo,250,false);
    DReportGroups2.FieldDefs.Assign(DReportGroups.FieldDefs);
    DReports.FieldDefs.Add('REPORT_NAME',ftString,100,true);
    DReports.FieldDefs.Add('REPORT_GROUP',ftInteger,0,false);
    DReports.IndexDefs.Add('IGROUP','REPORT_GROUP',[]);
    DReports.IndexFieldNames:='REPORT_GROUP';
    DReportGroups.IndexDefs.Add('IGROUP','GROUP_CODE',[]);
    DReportGroups.IndexFieldNames:='GROUP_CODE';
    DReportGroups2.IndexDefs.Add('IGROUP','GROUP_CODE',[]);
    DReportGroups2.IndexFieldNames:='GROUP_CODE';
    DReportGroups.CreateDataset;
    DReportGroups2.CreateDataset;
    DReports.CreateDataset;
    // Fill the datasets
    if Length(dbinfo.Reportgroupstable)>0 then
    begin
     While Not adatagroups.Eof do
     begin
      DReportGroups.Append;
      try
       DReportGroups.FieldByName('GROUP_CODE').Value:=adatagroups.FieldByName('GROUP_CODE').Value;
       DReportGroups.FieldByName('GROUP_NAME').AsVariant:=adatagroups.FieldByName('GROUP_NAME').AsVariant;
       DReportGroups.FieldByname('PARENT_GROUP').AsVariant:=adatagroups.FieldByName('PARENT_GROUP').AsVariant;
       DReportGroups2.Append;
       try
        for i:=0 to DReportGroups2.Fields.Count-1 do
        begin
         DReportGroups2.Fields[i].AsVariant:=DReportGroups.Fields[i].AsVariant;
        end;
        DReportGroups2.Post;
       except
        DReportGroups2.Cancel;
        Raise;
       end;
       DReportGroups.Post;
      except
       DReportGroups.Cancel;
       Raise;
      end;
      adatagroups.Next;
     end;
    end;
    havegroup:=adatareports.FindField('REPORT_GROUP')<>nil;
    While Not adatareports.Eof do
    begin
     DReports.Append;
     try
      DReports.FieldByname('REPORT_NAME').Value:=adatareports.FieldByName('REPORT_NAME').Value;
      if havegroup then
       DReports.FieldByName('REPORT_GROUP').AsVariant:=adatareports.FieldByName('REPORT_GROUP').AsVariant;
      DReports.Post;
     except
      DReports.Cancel;
      Raise;
     end;
     adatareports.Next;
    end;
    // Fill the string for each group
    DReportgroups.First;
    while Not DReportGroups.Eof do
    begin
     groupcode:=DReportGroups.FieldByName('GROUP_CODE').AsInteger;
     // If the group have no reports, delete it
     if Not Dreports.FindKey([groupcode]) then
     begin
      DReportGroups.Delete;
     end
     else
     begin
      grouppath:=CalcGroupPath(groupcode);
      while ((DReports.FieldByName('REPORT_GROUP').AsInteger=groupcode) and
       (Not DReports.Eof)) do
      begin
       alist.Add(grouppath+C_DIRSEPARATOR+Dreports.FieldByName('REPORT_NAME').AsString);
       DReports.Next;
      end;

      DReportGroups.Next;
     end;
    end;
   finally
    DReportGroups.free;
    DReportGroups2.free;
    DReports.free;
   end;
//   FillTree(adatagroups,adatareports);
  finally
   if Length(dbinfo.Reportgroupstable)>0 then
    adatagroups.free;
  end;
 finally
  adatareports.free;
 end;
end;
{$ENDIF}


procedure FieldToDataString(afield:TField;var typestring,sizestring:String);
begin
 sizestring:='';
 if afield.size>0 then
  sizestring:=IntToStr(afield.Size);
 case afield.datatype of
  ftString:
   begin
    typestring:=SRpString;
   end;
  ftSmallint:
   begin
    typestring:=SRpSmallInt;
   end;
  ftInteger:
   begin
    typestring:=SRpInteger;
   end;
  ftLargeInt:
   begin
    typestring:=SRpSLargeInteger;
   end;
  ftWord:
   begin
    typestring:=SRpWord;
   end;
  ftBoolean:
   begin
    typestring:=SRpBoolean;
   end;
  ftFloat:
   begin
    typestring:=SRpFloat;
   end;
  ftCurrency:
   begin
    typestring:=SRpCurrency;
   end;
  ftBCD:
   begin
    typestring:=SRpBCD;
   end;
  ftDate:
   begin
    typestring:=SRpDate;
   end;
  ftTime:
   begin
    typestring:=SRpTime;
   end;
  ftDateTime:
   begin
    typestring:=SRpDateTime;
   end;
  ftBytes:
   begin
    typestring:=SRpBytes;
   end;
  ftVarBytes:
   begin
    typestring:=SRpVarBytes;
   end;
  ftAutoInc:
   begin
    typestring:=SRpAutoInc;
   end;
  ftBlob:
   begin
    typestring:=SRpBlob;
   end;
  ftMemo:
   begin
    typestring:=SRpMemo;
   end;
  ftGraphic:
   begin
    typestring:=SRpGraphic;
   end;
  ftFmtMemo:
   begin
    typestring:=SRpFmtmemo;
   end;
  ftParadoxOle:
   begin
    typestring:=SRpParadoxOLE;
   end;
  ftDBaseOLE:
   begin
    typestring:=SRpDBaseOLE;
   end;
  ftTypedBinary:
   begin
    typestring:=SRpTypedBinary;
   end;
  ftCursor:
   begin
    typestring:=SRpCursor;
   end;
  ftFixedChar:
   begin
    typestring:=SRpFixedChar;
   end;
  ftWideString:
   begin
    typestring:=SRpWideString;
   end;
  ftADT:
   begin
    typestring:=SRpADT;
   end;
  ftArray:
   begin
    typestring:=SRpArray;
   end;
  ftReference:
   begin
    typestring:=SRpReference;
   end;
  ftDataset:
   begin
    typestring:=SRpDataset;
   end;
{$IFNDEF BUILDER4}
  ftOraBlob:
   begin
    typestring:=SRpOraBlob;
   end;
  ftOraClob:
   begin
    typestring:=SRpOraClob;
   end;
  ftVariant:
   begin
    typestring:=SRpVariant;
   end;
  ftInterface:
   begin
    typestring:=SRpInterface;
   end;
  ftIDispatch:
   begin
    typestring:=SRpIDispatch;
   end;
  ftGUID:
   begin
    typestring:=SRpGUID;
   end;
{$ENDIF}
{$IFDEF USEVARIANTS}
  ftTimeStamp:
   begin
    typestring:=SRpTimeStamp;
   end;
  ftFmtBCD:
   begin
    typestring:=SRpFmtBCD;
   end;
{$ENDIF}
  else
   begin
    typestring:=SRpUnknown;
    sizestring:='';
   end;
 end;
end;

function ExtractFieldNameEx(astring:String):string;
var
 index:integer;
 newstring:string;
 fieldname:string;
begin
 fieldname:='';
 if Length(astring)<1 then
  exit;
 if astring[1]='[' then
  index:=Pos(']',astring)+1
 else
  index:=Pos(' ',astring);
 if index>0 then
 begin
  fieldname:=Copy(astring,1,index-1);
  newstring:=Copy(astring,index+1,Length(astring));
 end
 else
  fieldname:=astring;
 Result:=fieldname;
end;

procedure FillFieldsInfo(adata:TDataset;fieldnames,fieldtypes,fieldsizes:TStrings);
var
 i:integer;
 afield:TField;
 typestring,sizestring:String;
begin
 adata.GetFieldNames(fieldnames);
 for i:=0 to fieldnames.Count-1 do
 begin
  afield:=adata.FieldByName(fieldnames[i]);
  FieldToDataString(afield,typestring,sizestring);
  fieldtypes.Add(typestring);
  fieldsizes.Add(sizestring);
 end;
end;

function TRpDataInfoList.ItemByName(AName:string):TRpDataInfoItem;
var
 index:Integer;
begin
 index:=IndexOf(AName);
 if index<0 then
  Raise Exception.Create(SRPDabaseAliasNotFound);
 Result:=Items[index];
end;

function TRpDatabaseInfoList.ItemByName(AName:string):TRpDatabaseInfoItem;
var
 index:Integer;
begin
 index:=IndexOf(AName);
 if index<0 then
  Raise Exception.Create(SRPDabaseAliasNotFound);
 Result:=Items[index];
end;

procedure TRpDataLink.DoRecordChange;
begin
 RecordChanged(nil);
end;


procedure TRpDataLink.RecordChanged(Field:TField);
var
 oldopen:Boolean;
 reopen:boolean;
 dtype:TRpDbDriver;
begin
 inherited RecordChanged(Field);

 reopen:=false;
 dtype:=dbinfoitem.driver;
 // See if the parameters are equal
{$IFDEF USEZEOS}
 if dtype=rpdatazeos then
  if Not EqualParamValuesZ(TZReadOnlyQuery(datainfoitem.dataset),DataSource.Dataset) then
   reopen:=true;
{$ENDIF}
{$IFDEF USESQLEXPRESS}
 if dtype=rpdatadbexpress then
 begin
  if datainfoitem.dataset is TSQLQuery then
  begin
   if Not EqualParamValuesS(TSQLQuery(datainfoitem.dataset),DataSource.Dataset) then
    reopen:=true;
  end;
 end;
{$ENDIF}
{$IFDEF USEIBX}
 if dtype=rpdataibx then
 begin
  if datainfoitem.dataset is TIBQuery then
  begin
   if Not EqualParamValuesIBX(TIBQuery(datainfoitem.dataset),DataSource.Dataset) then
    reopen:=true;
  end;
 end;
{$ENDIF}
{$IFDEF FPC}
 // A FireDAC connection of the report is a SQLdb one: its own master link does
 // not open the query again, as the engine gives the values of the parameters
 if dtype=rpfiredac then
 begin
  if datainfoitem.dataset is TSQLQuery then
  begin
   if Not EqualParamValuesS(TSQLQuery(datainfoitem.dataset),DataSource.Dataset) then
    reopen:=true;
  end;
 end;
{$ENDIF}
 if reopen then
 begin
  oldopen:=datainfoitem.dataset.Active;
  datainfoitem.dataset.Active:=false;
{$IFDEF USEZEOS}
  if dtype=rpdatazeos then
   AssignParamValuesZ(TZReadOnlyQuery(datainfoitem.dataset),DataSource.Dataset);
{$ENDIF}
{$IFDEF USEIBX}
  if dtype=rpdataibx then
   AssignParamValuesIBX(TIBQuery(datainfoitem.dataset),DataSource.Dataset);
{$ENDIF}
{$IFDEF FIREDAC}
  if dtype=rpfiredac then
   AssignParamValuesFiredac(TFDCustomQuery(datainfoitem.dataset),DataSource.Dataset);
{$ENDIF}
{$IFDEF FPC}
  if dtype=rpfiredac then
   AssignParamValuesS(TSQLQuery(datainfoitem.dataset),DataSource.Dataset);
{$ENDIF}
{$IFDEF USESQLEXPRESS}
 if dtype=rpdatadbexpress then
   AssignParamValuesS(TSQLQuery(datainfoitem.dataset),DataSource.Dataset);
{$ENDIF}
  datainfoitem.dataset.Active:=oldopen;
 end;
end;

constructor TRpDataLink.Create;
begin
 inherited Create;


end;

procedure TRpDatabaseInfoItem.DoCommit;
begin
{$IFDEF USESQLEXPRESS}
// if Assigned(FSQLConnection) then
// begin
//  if FSQLCOnnection.InTransaction then
//   FSQLConnection.Commit;
// end;
{$ENDIF}
{$IFDEF USEIBX}
 if Assigned(FIBTransaction) then
 begin
  FIBTransaction.Commit;
 end;
{$ENDIF}
{$IFDEF USEZEOS}
 // In AutoCommit mode (the default) the changes are committed and Commit
 // raises "Invalid operation in AutoCommit mode" after saving
 if Assigned(FZInternalDatabase) and FZInternalDatabase.InTransaction then
 begin
  FZInternalDatabase.Commit;
 end;
{$ENDIF}
{$IFNDEF FIREDAC}
{$IFDEF FPC}
 // The FireDac connections of FPC are SQLdb ones in the transaction that
 // Connect starts: the library saves were rolled back when disconnecting
 if Assigned(FSQLDBTransaction) and FSQLDBTransaction.Active then
  FSQLDBTransaction.CommitRetaining;
{$ENDIF}
{$ENDIF}
end;

function EncodeADOPassword(astring:String):String;
var
 index:integer;
 ustring:string;
begin
 Result:=astring;
 ustring:=UpperCase(astring);
 index:=Pos('PASSWORD=',ustring);
 if index=0 then
 begin
  index:=Pos('PASSWORD =',ustring);
  if index>0 then
   index:=index+10;
 end
 else
  index:=index+9;
 if index>0 then
 begin
  while index<=Length(astring) DO
  begin
   if astring[index]=';' then
    break;
   astring[index]:='*';
   inc(index);
  end;
  Result:=astring;
 end;
end;

// Start and length of the password in an ADO connection string (0 when none)
procedure FindADOPassword(const astring:String;out astart,alength:integer);
var
 ustring:string;
begin
 ustring:=UpperCase(astring);
 astart:=Pos('PASSWORD=',ustring);
 if astart=0 then
 begin
  astart:=Pos('PASSWORD =',ustring);
  if astart>0 then
   astart:=astart+10;
 end
 else
  astart:=astart+9;
 alength:=0;
 if astart>0 then
  while (astart+alength<=Length(astring)) and (astring[astart+alength]<>';') do
   inc(alength);
end;

function RestoreADOPassword(const AEdited,AOriginal:String):String;
var
 editstart,editlength,origstart,origlength,i:integer;
 masked:boolean;
begin
 Result:=AEdited;
 FindADOPassword(AEdited,editstart,editlength);
 if (editstart=0) or (editlength=0) then
  exit;
 masked:=true;
 for i:=editstart to editstart+editlength-1 do
  if AEdited[i]<>'*' then
  begin
   masked:=false;
   break;
  end;
 if not masked then
  exit;
 FindADOPassword(AOriginal,origstart,origlength);
 if origstart=0 then
  exit;
 Result:=Copy(AEdited,1,editstart-1)+Copy(AOriginal,origstart,origlength)+
  Copy(AEdited,editstart+editlength,Length(AEdited));
end;

procedure GetDotNetDrivers(alist:TStrings);
begin
 alist.Clear;
 alist.Add('OleDb');
 alist.Add('Odbc');
 alist.Add('Firebird');
 alist.Add('SQL Server');
 alist.Add('PostgreSQL');
 alist.Add('MySQL');
 alist.Add('SQLite');
 alist.Add('Oracle');
 alist.Add('Ibm Db2');
 alist.Add('Sybase');
 alist.Add('SQL Server CE');
end;

procedure GetDotNet2Drivers(alist:TStrings);
var
 tmpfile:string;
{$IFDEF MSWINDOWS}
 startinfo:TStartupinfo;
 linecount:string;
 FExename,FCommandLine:string;
 procesinfo:TProcessInformation;
{$ELSE}
{$ENDIF}
begin
 tmpfile:=RpTempFileName;
 try
 {$IFDEF MSWINDOWS}
     linecount:='';
     with startinfo do
     begin
      cb:=sizeof(startinfo);
      lpReserved:=nil;
      lpDesktop:=nil;
      lpTitle:=PChar('Report manager');
      dwX:=0;
      dwY:=0;
      dwXSize:=400;
      dwYSize:=400;
      dwXCountChars:=80;
      dwYCountChars:=25;
      dwFillAttribute:=FOREGROUND_RED or BACKGROUND_RED or BACKGROUND_GREEN or BACKGROUND_BLUe;
      dwFlags:=STARTF_USECOUNTCHARS or STARTF_USESHOWWINDOW;
      cbReserved2:=0;
      lpreserved2:=nil;
     end;

     FExename:=ExtractFilePath(ParamStr(0))+'net2\printreport.exe';
     if (Not FileExists(FExename)) then
      exit;
     FCommandLine:=' -getproviders  "'+tmpfile+'"';
     if Not CreateProcess(Pchar(FExename),Pchar(Fcommandline),nil,nil,True,NORMAL_PRIORITY_CLASS or CREATE_NEW_PROCESS_GROUP,nil,nil,
      startinfo,procesinfo) then
      RaiseLastOSError;
     WaitForSingleObject(procesinfo.hProcess,60000);
{$ELSE}
     raise Exception.Create('Not Implemented');
(*
  aparams:=TStringList.Create;
  try
     aparams.Add('mono');
     aparams.Add(ExtractFilePath(ParamStr(0))+'net2/printreport.exe');
     aparams.Add('-getproviders');
     aparams.Add(tmpfile);
     ExecuteSystemApp(aparams,true);
  finally
     aparams.free;
  end;*)
{$ENDIF}

     alist.LoadFromFile(tmpfile);
    finally
     SysUtils.DeleteFile(tmpfile);
    end;
end;

procedure TRpDatabaseInfoItem.DefineProperties(Filer:TFiler);
begin
 inherited;

 Filer.DefineProperty('ADOConnectionString',ReadAdoConnectionString,WriteAdoConnectionString,ADOConnectionString<>'');
 //Filer.DefineProperty('Name',
 //  ReadNewName, WriteNewName,
 // FName <> ''
 // );
end;

procedure TRpDataInfoItem.DefineProperties(Filer:TFiler);
begin
 inherited;

 // Public, not published: only with a value, so a dataset without them is
 // saved as before
 Filer.DefineProperty('HubSchemaId',ReadHubSchemaId,WriteHubSchemaId,FHubSchemaId<>0);
 Filer.DefineProperty('SchemaName',ReadSchemaName,WriteSchemaName,FSchemaName<>'');
 //Filer.DefineProperty('Name',
 //  ReadNewName, WriteNewName,
 // FName <> ''
 // );
end;

procedure ForceLoadDrivers;
begin
{$IFDEF FIREDAC}
  // Drivers Gen�ricos y de Conectividad
 {$IFDEF DELPHIENTERPRISEDBSTATIC}
  TFDPhysODBCDriverLink.Create(nil);
 {$ENDIF}

  // SQL Server (v�a ODBC en Linux)
 {$IFDEF DELPHIENTERPRISEDBSTATIC}
  TFDPhysMSSQLDriverLink.Create(nil);
 {$ENDIF}

  // MySQL / MariaDB
 {$IFNDEF ANDROID}
  TFDPhysMySQLDriverLink.Create(nil);
 {$ENDIF}

  // PostgreSQL
 {$IFNDEF ANDROID}
  TFDPhysPGDriverLink.Create(nil);
 {$ENDIF}

  // SQLite
  TFDPhysSQLiteDriverLink.Create(nil);

  // Interbase / Firebird
  TFDPhysIBDriverLink.Create(nil);
 {$IFNDEF ANDROID}
  TFDPhysFBDriverLink.Create(nil);
 {$ENDIF}

  {$IFDEF MSWINDOWS}
  // Microsoft Access (Solo Windows)
    TFDPhysMSAccessDriverLink.Create(nil);
  // Advantage Database Server
   TFDPhysADSDriverLink.Create(nil);
  {$ENDIF}

  // Otros Drivers que mencionaste (aseg�rate de tener las unidades en el uses)
 {$IFDEF DELPHIENTERPRISEDBSTATIC}
  TFDPhysASADriverLink.Create(nil);   // Sybase ASA
  TFDPhysDB2DriverLink.Create(nil);   // IBM DB2
  TFDPhysInfxDriverLink.Create(nil);  // Informix
  TFDPhysTDataDriverLink.Create(nil);
 {$ENDIF} // Teradata


  TFDMoniFlatFileClientLink.Create(nil);
{$ENDIF}
end;

initialization
{$IFDEF MSWINDOWS}
  @SHGetKnownFolderPath := GetProcAddress(GetModuleHandle('shell32.dll'),
'SHGetKnownFolderPath');
{$ENDIF}


ForceLoadDrivers;

end.
