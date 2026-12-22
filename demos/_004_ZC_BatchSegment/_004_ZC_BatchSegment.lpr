program _004_ZC_BatchSegment;

{
  ZChinese 004 批量文本分词 - ZChinese Lazarus/FPC demo.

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
  ZC_BatchSegmentForm;

var
  AppForm: TZCBatchSegmentForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'ZChinese 004 批量文本分词';
  Application.CreateForm(TZCBatchSegmentForm, AppForm);
  Application.Run;
end.
