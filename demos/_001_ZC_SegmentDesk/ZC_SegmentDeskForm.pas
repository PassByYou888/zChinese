unit ZC_SegmentDeskForm;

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
  TZCSegmentDeskForm = class(TForm)
  private
    FMemoInput: TMemo;
    FMemoOutput: TMemo;
    FMemoDetail: TMemo;
    FChkName: TCheckBox;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure FormShow_(Sender: TObject);
    procedure BtnSegment_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunSegment;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

constructor TZCSegmentDeskForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 001 · 分词工作台',
    '词典分词 + 姓名识别（中文 / 古代 / 日文 / 外文译名）；纯分词库，不是 NLP 全家桶', 1180, 750);
  FShown := False;
  BuildUI;
end;

destructor TZCSegmentDeskForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCSegmentDeskForm.DoShow;
begin
  inherited DoShow;
  FormShow_(nil);
end;

procedure TZCSegmentDeskForm.BuildUI;
begin
  FFooter := MakeFooter(Self);

  MakeLabel(Self, 16, 88, 200, 22, '输入文本', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 550, 250, False);
  FMemoInput.Text := SAMPLE_NEWS;

  MakeButton(Self, 16, 374, 110, 36, '开始分词', BtnSegment_);
  MakeButton(Self, 136, 374, 110, 36, '载入示例', BtnSample_);

  FChkName := TCheckBox.Create(Self);
  FChkName.Parent := Self;
  FChkName.Left := 264;
  FChkName.Top := 381;
  FChkName.Width := 150;
  FChkName.Caption := '识别姓名';
  FChkName.Checked := True;
  FChkName.Font.Name := 'Microsoft YaHei';
  FChkName.Font.Size := 12;

  MakeLabel(Self, 16, 430, 500, 22, '功能说明', 12, True);
  FMemoDetail := nil;
  MakeLabel(Self, 16, 458, 550, 130,
    '· 词典由 44.5 万条高频通用词 + 246 万条姓名词条组成' + sLineBreak +
    '· 中文人名、古代人名、日文名、外文译名均用独立标签标出' + sLineBreak +
    '· 未收录的人名用姓氏 + 1~2 字的启发式规则补识别' + sLineBreak +
    '· 所有演示与核心库只做分词和姓名识别，不包含情感、摘要等 NLP 功能', 12, False);

  MakeLabel(Self, 586, 88, 300, 22, '分词结果（斜杠分隔）', 12, True);
  FMemoOutput := MakeMemo(Self, 586, 112, 578, 250, True);

  MakeLabel(Self, 586, 374, 300, 22, '逐词明细（词 / 类别 / 词频）', 12, True);
  FMemoDetail := MakeMemo(Self, 586, 398, 578, 262, True);
  FMemoDetail.Font.Name := 'Consolas';
  FMemoDetail.Font.Size := 12;
end;

procedure TZCSegmentDeskForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
    begin
      FMemoOutput.Text := '无法加载词库：' + FErr;
      SetFooter(FFooter, '词库未加载');
    end
  else
      RunSegment;
  FinishShow(Self);
end;

procedure TZCSegmentDeskForm.BtnSample_(Sender: TObject);
begin
  FMemoInput.Text := SAMPLE_NEWS;
  RunSegment;
end;

procedure TZCSegmentDeskForm.BtnSegment_(Sender: TObject);
begin
  RunSegment;
end;

procedure TZCSegmentDeskForm.RunSegment;
var
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  I, WordCount, NameCount, UnknownCount: Integer;
  Detail, OneLine: string;
  StartTick: QWord;
begin
  if FEngine = nil then
      Exit;
  StartTick := GetTickCount64;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := FChkName.Checked;
  Opt.HeuristicNames := FChkName.Checked;
  Opt.IncludeWhitespace := False;

  Tokens := FEngine.Segment(FMemoInput.Text, Opt);
  FMemoOutput.Text := TokensToWrapped(Tokens, ' / ', 18);

  Detail := '';
  WordCount := 0;
  NameCount := 0;
  UnknownCount := 0;
  for I := 0 to Length(Tokens) - 1 do
    begin
      if Tokens[I].Kind in [tkWord, tkNameCN, tkNameAncient, tkNameJA, tkNameEN] then
        begin
          if Tokens[I].Kind = tkWord then
              Inc(WordCount)
          else
              Inc(NameCount);
        end
      else if Tokens[I].Kind = tkUnknown then
          Inc(UnknownCount);

      OneLine := IntToStr(I + 1) + '. ' + string(Tokens[I].Text) + '  [' +
        string(ZCKindName(Tokens[I].Kind)) + ']';
      if Tokens[I].Kind = tkWord then
          OneLine := OneLine + '  freq=' + IntToStr(Tokens[I].Weight)
      else if ZCIsNameKind(Tokens[I].Kind) then
        begin
          OneLine := OneLine + '  ★ 姓名';
          if Tokens[I].Heuristic then
              OneLine := OneLine + '（姓氏启发式）';
          if Tokens[I].Weight > 0 then
              OneLine := OneLine + '  freq=' + IntToStr(Tokens[I].Weight);
        end;
      Detail := Detail + OneLine + sLineBreak;
    end;
  FMemoDetail.Text := Detail;
  SetFooter(FFooter, Format('分词完成：%d 个词（普通词 %d，姓名 %d，未登录 %d），耗时 %d ms | 词库 %d 条',
    [Length(Tokens), WordCount, NameCount, UnknownCount,
     Integer(GetTickCount64 - StartTick), FEngine.Lexicon.EntryCount]));
end;

end.