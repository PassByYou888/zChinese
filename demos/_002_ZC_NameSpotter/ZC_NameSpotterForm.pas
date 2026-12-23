unit ZC_NameSpotterForm;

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
  TNameStat = record
    Name: string;
    Kind: TZCTokenKind;
    Count: Integer;
  end;

  TZCNameSpotterForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnRun_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunSpot;
  public
    constructor Create(AHost: TZCDemoHostForm);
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

procedure TZCNameSpotterForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
      FHost.MemoOutput1.Text := '无法加载词库：' + FErr
  else
      RunSpot;
  FinishShow(FHost);
end;

procedure TZCNameSpotterForm.BtnSample_(Sender: TObject);
begin
  FHost.MemoInput.Text := NAME_SAMPLE;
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
  Opt.HeuristicNames := FHost.CheckOption.Checked;
  Names := FEngine.ExtractNames(FHost.MemoInput.Text, Opt);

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

  FHost.MemoOutput2.Text :=
    Format('共识别姓名 %d 处（去重 %d 个）：中文名 %d，古代人名 %d，日文名 %d，外文译名 %d；其中启发式 %d 处。',
      [Total, N, CntCN, CntAnc, CntJA, CntEN, CntHeur]);
  FHost.MemoOutput1.Text := '';
  for I := 0 to N - 1 do
    begin
      KindTag := string(ZCKindName(Stats[I].Kind));
      FHost.MemoOutput1.Text := FHost.MemoOutput1.Text + IntToStr(I + 1) + '.  ' +
        Stats[I].Name + '   [' + KindTag + ']   ' + IntToStr(Stats[I].Count) + ' 次' + sLineBreak;
    end;
  SetFooter(FHost.LblFooter, Format('识别完成：%d 个姓名（去重 %d）', [Total, N]));
end;

constructor TZCNameSpotterForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 002 · 姓名识别台';
  FHost.LblTitle.Caption := 'ZChinese 002 · 姓名识别台';
  FHost.LblSubTitle.Caption := '从任意文本中抽取中文名、古代人名、日文名、外文译名与启发式姓名';
  FHost.LblInput.Caption := '输入文本';
  FHost.LblOutput1.Caption := '识别结果（去重汇总）';
  FHost.LblOutput2.Caption := '统计摘要';
  FHost.LblOutput3.Caption := '说明';
  FHost.BtnPrimary.Caption := '识别姓名';
  FHost.BtnSecondary.Caption := '载入示例';
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Caption := '启用姓氏启发式';
  FHost.CheckOption.Checked := True;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.Text := NAME_SAMPLE;
  FHost.MemoOutput3.Text :=
    '姓名仅来自词库中的姓名表或 "姓 + 1~2 字" 启发式规则，' + sLineBreak +
    '不会把普通词语误判为姓名；可在核心库选项中关闭姓名识别。';
  FHost.BtnPrimary.OnClick := BtnRun_;
  FHost.BtnSecondary.OnClick := BtnSample_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCNameSpotterForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.