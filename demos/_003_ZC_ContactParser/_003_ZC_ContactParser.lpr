program _003_ZC_ContactParser;

{
  ZChinese demo 003 - contact parser.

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
  ZCDemo.HostForm, ZC_ContactParserForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCContactParserForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 003 联系人信息拆分';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCContactParserForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.