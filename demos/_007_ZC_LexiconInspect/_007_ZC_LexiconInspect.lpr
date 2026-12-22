program _007_ZC_LexiconInspect;

{
  ZChinese 007 词库体检与查询 - ZChinese Lazarus/FPC demo.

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
  ZC_LexiconInspectForm;

var
  AppForm: TZCLexiconInspectForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 007 词库体检与查询';
  Application.CreateForm(TZCLexiconInspectForm, AppForm);
  Application.Run;
end.
