unit ZC_SegmentDeskForm;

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
  TZCSegmentDeskForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnSegment_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunSegment;
  public
    constructor Create(AHost: TZCDemoHostForm);
    destructor Destroy; override;
  end;

implementation

procedure TZCSegmentDeskForm.FormShow_(Sender: TObject);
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
      RunSegment;
  FinishShow(FHost);
end;

procedure TZCSegmentDeskForm.BtnSample_(Sender: TObject);
begin
  FHost.MemoInput.Text := SAMPLE_NEWS;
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
  Opt.NameRecognition := FHost.CheckOption.Checked;
  Opt.HeuristicNames := FHost.CheckOption.Checked;
  Opt.IncludeWhitespace := False;

  Tokens := FEngine.Segment(FHost.MemoInput.Text, Opt);
  FHost.MemoOutput1.Text := TokensToWrapped(Tokens, ' / ', 18);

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
  FHost.MemoOutput2.Text := Detail;
  SetFooter(FHost.LblFooter, Format('分词完成：%d 个词（普通词 %d，姓名 %d，未登录 %d），耗时 %d ms | 词库 %d 条',
    [Length(Tokens), WordCount, NameCount, UnknownCount,
     Integer(GetTickCount64 - StartTick), FEngine.Lexicon.EntryCount]));
end;

constructor TZCSegmentDeskForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 001 · 分词工作台';
  FHost.LblTitle.Caption := 'ZChinese 001 · 分词工作台';
  FHost.LblSubTitle.Caption := '词典分词 + 姓名识别（中文 / 古代 / 日文 / 外文译名）；纯分词库，不是 NLP 全家桶';
  FHost.LblInput.Caption := '输入文本';
  FHost.LblOutput1.Caption := '分词结果（斜杠分隔）';
  FHost.LblOutput2.Caption := '逐词明细（词 / 类别 / 词频）';
  FHost.LblOutput3.Caption := '功能说明';
  FHost.BtnPrimary.Caption := '开始分词';
  FHost.BtnSecondary.Caption := '载入示例';
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Caption := '识别姓名';
  FHost.CheckOption.Checked := True;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.Text := SAMPLE_NEWS;
  FHost.MemoOutput3.Text :=
    '· 词典由 44.5 万条高频通用词 + 246 万条姓名词条组成' + sLineBreak +
    '· 中文人名、古代人名、日文名、外文译名均用独立标签标出' + sLineBreak +
    '· 未收录的人名用姓氏 + 1~2 字的启发式规则补识别' + sLineBreak +
    '· 所有演示与核心库只做分词和姓名识别，不包含情感、摘要等 NLP 功能';
  FHost.BtnPrimary.OnClick := BtnSegment_;
  FHost.BtnSecondary.OnClick := BtnSample_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCSegmentDeskForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.