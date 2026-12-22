program _002_ZC_NameSpotter;

{
  ZChinese 002 姓名识别台 - ZChinese Lazarus/FPC demo.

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
  ZC_NameSpotterForm;

var
  AppForm: TZCNameSpotterForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 002 姓名识别台';
  Application.CreateForm(TZCNameSpotterForm, AppForm);
  Application.Run;
end.
