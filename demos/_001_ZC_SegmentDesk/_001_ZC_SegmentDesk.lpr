program _001_ZC_SegmentDesk;

{
  ZChinese demo 001 - segmentation desk.

  The window layout lives in the shared Lazarus form designer file
  ..\Common\ZCDemo.HostForm.lfm; this unit only binds captions and behaviour.

  Command line:
    --shot=<file.png>   render the populated window to a PNG and exit
    --dict=<folder>     override the dictionary folder
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils,
  ZCDemo.HostForm, ZC_SegmentDeskForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCSegmentDeskForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 001 分词工作台';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCSegmentDeskForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.