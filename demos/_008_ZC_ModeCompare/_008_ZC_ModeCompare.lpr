program _008_ZC_ModeCompare;

{
  ZChinese 008 分词模式对比 - ZChinese Lazarus/FPC demo.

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
  ZC_ModeCompareForm;

var
  AppForm: TZCModeCompareForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 008 分词模式对比';
  Application.CreateForm(TZCModeCompareForm, AppForm);
  Application.Run;
end.
