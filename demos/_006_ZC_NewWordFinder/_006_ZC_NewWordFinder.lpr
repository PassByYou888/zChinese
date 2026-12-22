program _006_ZC_NewWordFinder;

{
  ZChinese 006 新词候选发现 - ZChinese Lazarus/FPC demo.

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
  ZC_NewWordFinderForm;

var
  AppForm: TZCNewWordFinderForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 006 新词候选发现';
  Application.CreateForm(TZCNewWordFinderForm, AppForm);
  Application.Run;
end.
