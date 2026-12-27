program _006_ZC_NewWordFinder;

{
  ZChinese demo 006 - new word finder.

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
  ZCDemo.HostForm, ZC_NewWordFinderForm;
{$R *.res}

var
  AppHost: TZCDemoHostForm;
  AppLogic: TZCNewWordFinderForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 006 新词候选发现';
  Application.CreateForm(TZCDemoHostForm, AppHost);
  AppLogic := TZCNewWordFinderForm.Create(AppHost);
  Application.Run;
  AppLogic.Free;
end.