program _005_ZC_KeywordFinder;

{
  ZChinese demo 005 - keyword finder.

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
  ZCDemo.HostForm, ZC_KeywordFinderForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCKeywordFinderForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 005 文档关键词定位';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCKeywordFinderForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.