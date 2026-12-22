unit ZC_ModeCompareForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared;

type
  TZCModeCompareForm = class(TForm)
  private
    FMemoInput, FMemo1, FMemo2, FMemo3: TMemo;
    FFoo1, FFoo2, FFoo3: TLabel;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnCompare_(Sender: TObject);
    procedure RunCompare;
    function SegmentModeText(const Text: string; NameRec, Heur: Boolean; out TokenCnt, NameCnt: Integer): string;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

const
  COMPARE_SAMPLE =
    '2026年12月，张三丰和李白在成都遇见田中太郎与约翰，能昀姝也在现场。' +
    '他们讨论中文分词、开源词库和姓名识别，版本号 v2.0，电话 13800138000。';

constructor TZCModeCompareForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 008 · 分词模式对比',
    '同一段文本在“纯词典 / 姓名词典 / 姓名词典+姓氏启发式”三种模式下的切分差异', 1180, 740);
  FShown := False;
  BuildUI;
end;

destructor TZCModeCompareForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCModeCompareForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCModeCompareForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '输入文本', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 1148, 108, False);
  FMemoInput.Text := COMPARE_SAMPLE;

  MakeButton(Self, 16, 226, 150, 34, '重新对比', BtnCompare_);

  MakeLabel(Self, 16, 266, 360, 22, '① 纯词典（不识别姓名）', 12, True);
  MakeLabel(Self, 406, 266, 360, 22, '② 词典 + 姓名词典', 12, True);
  MakeLabel(Self, 796, 266, 360, 22, '③ 词典 + 姓名词典 + 姓氏启发式', 12, True);

  FMemo1 := MakeMemo(Self, 16, 290, 370, 360, True);
  FMemo2 := MakeMemo(Self, 406, 290, 370, 360, True);
  FMemo3 := MakeMemo(Self, 796, 290, 368, 360, True);

  FFoo1 := MakeLabel(Self, 16, 656, 370, 22, '', 11, False);
  FFoo2 := MakeLabel(Self, 406, 656, 370, 22, '', 11, False);
  FFoo3 := MakeLabel(Self, 796, 656, 368, 22, '', 11, False);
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
  Result := TokensToWrapped(Tokens, ' / ', 15);
end;

procedure TZCModeCompareForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
    begin
      FMemo1.Text := '无法加载词库：' + FErr;
      SetFooter(FFooter, '词库未加载');
    end
  else
      RunCompare;
  FinishShow(Self);
end;

procedure TZCModeCompareForm.BtnCompare_(Sender: TObject);
begin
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
  S1 := SegmentModeText(FMemoInput.Text, False, False, T1, N1);
  S2 := SegmentModeText(FMemoInput.Text, True, False, T2, N2);
  S3 := SegmentModeText(FMemoInput.Text, True, True, T3, N3);
  FMemo1.Text := S1;
  FMemo2.Text := S2;
  FMemo3.Text := S3;
  FFoo1.Caption := Format('片段 %d 个，姓名 %d 个', [T1, N1]);
  FFoo2.Caption := Format('片段 %d 个，姓名 %d 个', [T2, N2]);
  FFoo3.Caption := Format('片段 %d 个，姓名 %d 个（含启发式）', [T3, N3]);
  Summary := Format('对比完成：姓名识别增加 %d 个姓名，启发式再增加 %d 个（含 能昀姝）',
    [N2 - N1, N3 - N2]);
  SetFooter(FFooter, Summary);
end;

end.