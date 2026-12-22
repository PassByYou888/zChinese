program _005_ZC_KeywordFinder;

{
  ZChinese 005 文档关键词定位 - ZChinese Lazarus/FPC demo.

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
  ZC_KeywordFinderForm;

var
  AppForm: TZCKeywordFinderForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 005 文档关键词定位';
  Application.CreateForm(TZCKeywordFinderForm, AppForm);
  Application.Run;
end.
