{*******************************************************}
{                                                       }
{       Report Manager                                  }
{                                                       }
{       rppreviewcontrol                                }
{       VCL Preview control                             }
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

unit rppreviewcontrol;

interface

uses Classes,SysUtils,Graphics,Controls,Forms,rpbasereport,
{$IFDEF FPC}
rplcldriver,  rppreviewmetalcl,rpgraphutilslcl,
{$ELSE}
rpgdidriver,
rppreviewmeta,rpgraphutilsvcl,
{$ENDIF}
 rpmetafile,dialogs;

type
 TRpPreviewControl=class(TRpPreviewMeta)
  private
   FReport:TRpBasereport;
   FDelayed:Boolean;
   ndriver:TRpPrintDriver;
   procedure SetReport(Avalue:TRpBaseReport);
  protected
   procedure Notification(AComponent:TComponent;Operation:TOperation);override;
  public
   procedure RefreshMetafile;override;
   constructor Create(AOwner:TComponent);override;
   destructor Destroy;override;
   // Assigning the report opens its data. DelayReport only says which one it
   // is: the window of the preview calls StartReport when it is on the screen,
   // so the user sees what is opened and can stop it
   procedure DelayReport(Avalue:TRpBaseReport);
   procedure StartReport;
   property Delayed:Boolean read FDelayed;
   property Report:TRpBaseReport read FReport write SetReport;
  end;

implementation

constructor TRpPreviewControl.Create(AOwner:TComponent);
begin
 inherited Create(AOwner);

end;

destructor TRpPreviewControl.Destroy;
begin
 Metafile:=nil;
 if Assigned(FReport) then
  Report.EndPrint;
 ndriver:=nil;
 inherited Destroy;
end;

procedure TRpPreviewControl.SetReport(Avalue:TRpBaseReport);
var
  errormessage:string;
begin
 if ndriver<>TRpPrintDriver(prdriver_internal) then
  ndriver:=prdriver_internal;
 errormessage:='';
 try
  if Assigned(FReport) then
   Report.EndPrint;
 except
  on E:Exception do
  begin
   errormessage:=E.Message;
  end;
 end;
 if Length(errormessage)>0 then
  RpShowMessage(errormessage);
 FReport:=Avalue;
 FDelayed:=false;
 if Assigned(FReport) then
 begin
  // The progress of the opening too
  if Assigned(OnWorkProgress) then
   FReport.metafile.OnWorkProgress:=OnWorkProgress;
  FReport.BeginPrint(ndriver);
  Metafile:=FReport.metafile;
  if Assigned(Metafile) then
  begin
   Metafile.Copies:=FReport.Copies;
   Metafile.CollateCopies:=FReport.CollateCopies;
  end;
 end;
end;

procedure TRpPreviewControl.DelayReport(Avalue:TRpBaseReport);
begin
 Report:=nil;
 Metafile:=nil;
 FReport:=Avalue;
 FDelayed:=Assigned(FReport);
end;

procedure TRpPreviewControl.StartReport;
begin
 if FDelayed then
  Report:=FReport;
end;

procedure TRpPreviewControl.RefreshMetafile;
begin
 Report:=FReport;
 inherited RefreshMetafile;
end;

procedure TRpPreviewControl.Notification(AComponent:TComponent;Operation:TOperation);
begin
 inherited Notification(AComponent,Operation);
 if assigned(Report) then
 begin
  if Operation=OpRemove then
  begin
   if (AComponent=Report) then
   begin
    Report:=nil;
   end;
  end;
 end;
end;

end.
