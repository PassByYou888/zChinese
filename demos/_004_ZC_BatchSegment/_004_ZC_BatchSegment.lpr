program _004_ZC_BatchSegment;

{
  ZChinese demo 004 - batch segment.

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
  ZCDemo.HostForm, ZC_BatchSegmentForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCBatchSegmentForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 004 批量文本分词';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCBatchSegmentForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.