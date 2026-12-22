program _001_ZC_SegmentDesk;

{
  ZChinese demo 001 - segmentation desk.

  Type or paste text, press "开始分词" and inspect both the slash-separated
  segmentation and the per-token details (kind, frequency, name heuristic).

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
  ZC_SegmentDeskForm;

var
  AppForm: TZCSegmentDeskForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 001 分词工作台';
  Application.CreateForm(TZCSegmentDeskForm, AppForm);
  Application.Run;
end.