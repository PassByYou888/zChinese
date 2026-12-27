program _007_ZC_LexiconInspect;

{
  ZChinese demo 007 - lexicon inspect.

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
  ZCDemo.HostForm, ZC_LexiconInspectForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCLexiconInspectForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 007 词库体检与查询';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCLexiconInspectForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.