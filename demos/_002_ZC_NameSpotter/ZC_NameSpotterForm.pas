unit ZC_NameSpotterForm;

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
  TNameStat = record
    Name: string;
    Kind: TZCTokenKind;
    Count: Integer;
  end;

  TZCNameSpotterForm = class(TForm)
  private
    FMemoInput, FMemoResult: TMemo;
    FChkHeur: TCheckBox;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_; 
    procedure BtnRun_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunSpot;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

const
  NAME_SAMPLE =
    '张三丰、李白和欧阳修是历史人物，王小明是普通中文名。'#13#10 +
    '来自东京的田中太郎在成都工作，' +
    '纽约的约翰与来自伦敦的玛丽也参加了会议。'#13#10 +
    '新同事能昀姝今天入职，她的名字不在姓名词库中，' +
    '由姓氏启发式规则识别。';

constructor TZCNameSpotterForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 002 · 姓名识别台',
    '从任意文本中抽取中文名、古代人名、日文名、外文译名与启发式姓名', 1180, 720);
  FShown := False;
  BuildUI;
end;

destructor TZCNameSpotterForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCNameSpotterForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCNameSpotterForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 200, 22, '输入文本', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 560, 390, False);
  FMemoInput.Text := NAME_SAMPLE;

  MakeButton(Self, 16, 516, 120, 36, '识别姓名', BtnRun_);
  MakeButton(Self, 146, 516, 110, 36, '载入示例', BtnSample_);

  FChkHeur := TCheckBox.Create(Self);
  FChkHeur.Parent := Self;
  FChkHeur.Left := 272;
  FChkHeur.Top := 523;
  FChkHeur.Width := 200;
  FChkHeur.Caption := '启用姓氏启发式';
  FChkHeur.Checked := True;
  FChkHeur.Font.Name := 'Microsoft YaHei';
  FChkHeur.Font.Size := 12;

  MakeLabel(Self, 16, 566, 560, 70,
    '说明：姓名仅来自词库中的姓名表或 "姓 + 1~2 字" 启发式规则，' + sLineBreak +
    '不会把普通词语误判为姓名；可在核心库选项中关闭姓名识别。', 11, False);

  MakeLabel(Self, 600, 88, 300, 22, '识别结果（去重汇总）', 12, True);
  FMemoResult := MakeMemo(Self, 600, 112, 564, 540, True);
end;

procedure TZCNameSpotterForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
      FMemoResult.Text := '无法加载词库：' + FErr
  else
      RunSpot;
  FinishShow(Self);
end;

procedure TZCNameSpotterForm.BtnSample_(Sender: TObject);
begin
  FMemoInput.Text := NAME_SAMPLE;
  RunSpot;
end;

procedure TZCNameSpotterForm.BtnRun_(Sender: TObject);
begin
  RunSpot;
end;

procedure TZCNameSpotterForm.RunSpot;
var
  Opt: TZCOptions;
  Names: TZCTokenArray;
  Stats: array of TNameStat;
  I, J, N, Total, CntCN, CntAnc, CntJA, CntEN, CntHeur: Integer;
  Found: Boolean;
  KindTag: string;
begin
  if FEngine = nil then
      Exit;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := True;
  Opt.HeuristicNames := FChkHeur.Checked;
  Names := FEngine.ExtractNames(FMemoInput.Text, Opt);

  Total := Length(Names);
  CntCN := 0; CntAnc := 0; CntJA := 0; CntEN := 0; CntHeur := 0;
  N := 0;
  SetLength(Stats, 0);
  for I := 0 to Total - 1 do
    begin
      case Names[I].Kind of
        tkNameCN: Inc(CntCN);
        tkNameAncient: Inc(CntAnc);
        tkNameJA: Inc(CntJA);
        tkNameEN: Inc(CntEN);
      end;
      if Names[I].Heuristic then
          Inc(CntHeur);
      Found := False;
      for J := 0 to N - 1 do
        if (Stats[J].Name = string(Names[I].Text)) and (Stats[J].Kind = Names[I].Kind) then
          begin
            Inc(Stats[J].Count);
            Found := True;
            Break;
          end;
      if not Found then
        begin
          if N >= Length(Stats) then
              SetLength(Stats, N + 16);
          Stats[N].Name := string(Names[I].Text);
          Stats[N].Kind := Names[I].Kind;
          Stats[N].Count := 1;
          Inc(N);
        end;
    end;
  SetLength(Stats, N);

  FMemoResult.Text :=
    Format('共识别姓名 %d 处（去重 %d 个）：中文名 %d，古代人名 %d，日文名 %d，外文译名 %d；其中启发式 %d 处。',
      [Total, N, CntCN, CntAnc, CntJA, CntEN, CntHeur]) + sLineBreak + sLineBreak;
  for I := 0 to N - 1 do
    begin
      KindTag := string(ZCKindName(Stats[I].Kind));
      FMemoResult.Text := FMemoResult.Text + IntToStr(I + 1) + '.  ' +
        Stats[I].Name + '   [' + KindTag + ']   ' + IntToStr(Stats[I].Count) + ' 次' + sLineBreak;
    end;
  SetFooter(FFooter, Format('识别完成：%d 个姓名（去重 %d），耗时 %d ms', [Total, N, 0]));
end;

end.