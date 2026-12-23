unit ZC_LexiconInspectForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Lexicon, ZChinese.Segmenter, ZChineseDemo.Kit,
  ZCDemo.Shared, ZCDemo.HostForm;

type
  TZCLexiconInspectForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnQuery_(Sender: TObject);
    procedure RunQuery;
  public
    constructor Create(AHost: TZCDemoHostForm);
    destructor Destroy; override;
  end;

implementation

procedure TZCLexiconInspectForm.FormShow_(Sender: TObject);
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
    begin
      FHost.MemoOutput1.Text :=
        '词库目录：' + ExtractFileName(ExcludeTrailingPathDelimiter(DemoDictDir)) + sLineBreak +
        '词条总数：' + IntToStr(FEngine.Lexicon.EntryCount) +
        '    最大词长：' + IntToStr(FEngine.Lexicon.MaxWordChars) + ' 字' + sLineBreak +
        '加载明细：' + string(FEngine.Lexicon.LoadedFiles);
      RunQuery;
    end;
  FinishShow(FHost);
end;

procedure TZCLexiconInspectForm.BtnQuery_(Sender: TObject);
begin
  if FEngine = nil then
    begin
      FHost.MemoOutput2.Text := '词库尚未加载：' + FErr;
      Exit;
    end;
  RunQuery;
end;

procedure TZCLexiconInspectForm.RunQuery;
var
  Q, SegText: string;
  KM: Byte;
  FQ: Integer;
  Hit: Boolean;
  Flags: string;
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  OutText: string;
  I: Integer;
begin
  if FEngine = nil then
      Exit;
  Q := Trim(FHost.EditInput.Text);
  if Q = '' then
      Q := Trim(FHost.MemoInput.Text);
  if Q = '' then
    begin
      FHost.MemoOutput2.Text := '请输入要查询的词条或文本。';
      Exit;
    end;
  SegText := Trim(FHost.MemoInput.Text);
  if SegText = '' then
      SegText := Q;

  OutText := '查询词条：' + Q + sLineBreak;
  Hit := FEngine.Lexicon.LookupWord(Q, KM, FQ);
  if Hit then
    begin
      Flags := '';
      if (KM and ZCKind_General) <> 0 then Flags := Flags + '通用词 ';
      if (KM and ZCKind_NameCN) <> 0 then Flags := Flags + '中文人名 ';
      if (KM and ZCKind_NameAncient) <> 0 then Flags := Flags + '古代人名 ';
      if (KM and ZCKind_NameJA) <> 0 then Flags := Flags + '日文名 ';
      if (KM and ZCKind_NameEN) <> 0 then Flags := Flags + '外文译名 ';
      if (KM and ZCKind_Surname) <> 0 then Flags := Flags + '姓氏 ';
      OutText := OutText + '  词库命中：是' + sLineBreak;
      OutText := OutText + '  类别：' + Trim(Flags) + sLineBreak;
      OutText := OutText + '  通用词频：' + IntToStr(FQ) + sLineBreak;
    end
  else
      OutText := OutText + '  词库命中：否（未收录，分词时按未登录字或启发式姓名处理）' + sLineBreak;

  OutText := OutText + sLineBreak + '分词结果（' + SegText + '）：' + sLineBreak;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := True;
  Opt.HeuristicNames := True;
  Tokens := FEngine.Segment(SegText, Opt);
  OutText := OutText + TokensToWrapped(Tokens, ' / ', 30) + sLineBreak + sLineBreak;
  for I := 0 to Length(Tokens) - 1 do
    begin
      OutText := OutText + IntToStr(I + 1) + '. ' + string(Tokens[I].Text) +
        '   [' + string(ZCKindName(Tokens[I].Kind)) + ']';
      if Tokens[I].Heuristic then
          OutText := OutText + '  (启发式)';
      if Tokens[I].Weight > 0 then
          OutText := OutText + '  freq=' + IntToStr(Tokens[I].Weight);
      OutText := OutText + sLineBreak;
    end;
  FHost.MemoOutput2.Text := OutText;
  SetFooter(FHost.LblFooter, '词条总数 ' + IntToStr(FEngine.Lexicon.EntryCount) + ' 条');
end;

constructor TZCLexiconInspectForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 007 · 词库体检与查询';
  FHost.LblTitle.Caption := 'ZChinese 007 · 词库体检与查询';
  FHost.LblSubTitle.Caption := '查看词库加载规模、词条类别与词频，并验证单条文本的分词结果';
  FHost.LblInput.Caption := '分词自测文本';
  FHost.LblOutput1.Caption := '词库加载信息';
  FHost.LblOutput2.Caption := '查询结果';
  FHost.LblOutput3.Caption := '操作说明';
  FHost.BtnPrimary.Caption := '查询并分词';
  FHost.BtnSecondary.Visible := False;
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := True;
  FHost.EditInput.Text := '张三丰';
  FHost.MemoInput.Text := '张三丰';
  FHost.MemoOutput3.Text :=
    '· 上方输入框填写要查词库的词条，左侧文本区填写要分词的小段文本' + sLineBreak +
    '· 点击“查询并分词”同时显示词库命中情况与分词明细' + sLineBreak +
    '· 词条类别包括通用词、中文人名、古代人名、日文名、外文译名、姓氏';
  FHost.BtnPrimary.OnClick := BtnQuery_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCLexiconInspectForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.