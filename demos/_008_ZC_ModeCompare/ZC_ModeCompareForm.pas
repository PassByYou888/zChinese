unit ZC_ModeCompareForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared,
  ZCDemo.HostForm;

type
  TZCModeCompareForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnCompare_(Sender: TObject);
    procedure RunCompare;
    function SegmentModeText(const Text: string; NameRec, Heur: Boolean; out TokenCnt, NameCnt: Integer): string;
  public
    constructor Create(AHost: TZCDemoHostForm);
    destructor Destroy; override;
  end;

implementation

const
  COMPARE_SAMPLE =
    '2026年12月，张三丰和李白在成都遇见田中太郎与约翰，能昀姝也在现场。' +
    '他们讨论中文分词、开源词库和姓名识别，版本号 v2.0，电话 13800138000。';

procedure TZCModeCompareForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
    begin
      FHost.MemoOutput1.Text := '无法加载词库：' + FErr;
      SetFooter(FHost.LblFooter, '词库未加载');
    end
  else
      RunCompare;
  FinishShow(FHost);
end;

function TZCModeCompareForm.SegmentModeText(const Text: string; NameRec, Heur: Boolean;
  out TokenCnt, NameCnt: Integer): string;
var
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  I: Integer;
begin
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := NameRec;
  Opt.HeuristicNames := Heur;
  Tokens := FEngine.Segment(Text, Opt);
  TokenCnt := Length(Tokens);
  NameCnt := 0;
  for I := 0 to Length(Tokens) - 1 do
    if ZCIsNameKind(Tokens[I].Kind) then
        Inc(NameCnt);
  Result := TokensToWrapped(Tokens, ' / ', 30);
end;

procedure TZCModeCompareForm.BtnCompare_(Sender: TObject);
begin
  if FEngine = nil then
    begin
      FHost.MemoOutput1.Text := '词库尚未加载：' + FErr;
      Exit;
    end;
  RunCompare;
end;

procedure TZCModeCompareForm.RunCompare;
var
  T1, N1, T2, N2, T3, N3: Integer;
  S1, S2, S3: string;
  Summary: string;
begin
  if FEngine = nil then
      Exit;
  S1 := SegmentModeText(FHost.MemoInput.Text, False, False, T1, N1);
  S2 := SegmentModeText(FHost.MemoInput.Text, True, False, T2, N2);
  S3 := SegmentModeText(FHost.MemoInput.Text, True, True, T3, N3);
  FHost.MemoOutput1.Text := Format('片段 %d 个，姓名 %d 个', [T1, N1]) + sLineBreak + sLineBreak + S1;
  FHost.MemoOutput2.Text := Format('片段 %d 个，姓名 %d 个', [T2, N2]) + sLineBreak + sLineBreak + S2;
  FHost.MemoOutput3.Text := Format('片段 %d 个，姓名 %d 个（含启发式）', [T3, N3]) + sLineBreak + sLineBreak + S3;
  Summary := Format('对比完成：姓名识别增加 %d 个姓名，启发式再增加 %d 个（含 能昀姝）',
    [N2 - N1, N3 - N2]);
  SetFooter(FHost.LblFooter, Summary);
end;

constructor TZCModeCompareForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 008 · 分词模式对比';
  FHost.LblTitle.Caption := 'ZChinese 008 · 分词模式对比';
  FHost.LblSubTitle.Caption := '同一段文本在“纯词典 / 姓名词典 / 姓名词典+姓氏启发式”三种模式下的切分差异';
  FHost.LblInput.Caption := '输入文本';
  FHost.LblOutput1.Caption := '① 纯词典（不识别姓名）';
  FHost.LblOutput2.Caption := '② 词典 + 姓名词典';
  FHost.LblOutput3.Caption := '③ 词典 + 姓名词典 + 姓氏启发式';
  FHost.BtnPrimary.Caption := '重新对比';
  FHost.BtnSecondary.Visible := False;
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.Text := COMPARE_SAMPLE;
  FHost.BtnPrimary.OnClick := BtnCompare_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCModeCompareForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.