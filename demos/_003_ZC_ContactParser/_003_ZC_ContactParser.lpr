program _003_ZC_ContactParser;

{
  ZChinese 003 联系人信息拆分 - ZChinese Lazarus/FPC demo.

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
  ZC_ContactParserForm;

var
  AppForm: TZCContactParserForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 003 联系人信息拆分';
  Application.CreateForm(TZCContactParserForm, AppForm);
  Application.Run;
end.
