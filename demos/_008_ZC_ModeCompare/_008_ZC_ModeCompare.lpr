program _008_ZC_ModeCompare;

{
  ZChinese demo 008 - mode compare.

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
  ZCDemo.HostForm, ZC_ModeCompareForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCModeCompareForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 008 分词模式对比';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCModeCompareForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.