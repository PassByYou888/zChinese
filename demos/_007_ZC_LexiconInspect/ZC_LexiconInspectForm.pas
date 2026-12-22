unit ZC_LexiconInspectForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Lexicon, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared;

type
  TZCLexiconInspectForm = class(TForm)
  private
    FMemoInfo, FMemoResult: TMemo;
    FEditQuery: TEdit;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnQuery_(Sender: TObject);
    procedure RunQuery;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

constructor TZCLexiconInspectForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 007 · 词库体检与查询',
    '查看词库加载规模、词条类别与词频，并验证单条文本的分词结果', 1180, 720);
  FShown := False;
  BuildUI;
end;

destructor TZCLexiconInspectForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCLexiconInspectForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCLexiconInspectForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '词库加载信息', 12, True);
  FMemoInfo := MakeMemo(Self, 16, 112, 1148, 130, True);

  MakeLabel(Self, 16, 258, 200, 24, '查询词条或文本', 12, True);
  FEditQuery := TEdit.Create(Self);
  FEditQuery.Parent := Self;
  FEditQuery.Left := 180;
  FEditQuery.Top := 254;
  FEditQuery.Width := 560;
  FEditQuery.Height := 30;
  FEditQuery.Font.Name := 'Microsoft YaHei';
  FEditQuery.Font.Size := 12;
  FEditQuery.Color := clWhite;
  FEditQuery.Font.Color := clBlack;
  FEditQuery.Text := '张三丰';

  MakeButton(Self, 756, 252, 130, 36, '查询并分词', BtnQuery_);

  MakeLabel(Self, 16, 306, 300, 22, '查询结果', 12, True);
  FMemoResult := MakeMemo(Self, 16, 330, 1148, 348, True);
end;

procedure TZCLexiconInspectForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
    begin
      FMemoInfo.Text := '无法加载词库：' + FErr;
      SetFooter(FFooter, '词库未加载');
    end
  else
    begin
      FMemoInfo.Text :=
        '词库目录：' + ExtractFileName(ExcludeTrailingPathDelimiter(DemoDictDir)) + sLineBreak +
        '词条总数：' + IntToStr(FEngine.Lexicon.EntryCount) +
        '    最大词长：' + IntToStr(FEngine.Lexicon.MaxWordChars) + ' 字' + sLineBreak +
        '加载明细：' + string(FEngine.Lexicon.LoadedFiles);
      RunQuery;
    end;
  FinishShow(Self);
end;

procedure TZCLexiconInspectForm.BtnQuery_(Sender: TObject);
begin
  RunQuery;
end;

procedure TZCLexiconInspectForm.RunQuery;
var
  Q: string;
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
  Q := Trim(FEditQuery.Text);
  if Q = '' then
      Exit;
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

  OutText := OutText + sLineBreak + '分词结果：' + sLineBreak;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := True;
  Opt.HeuristicNames := True;
  Tokens := FEngine.Segment(Q, Opt);
  OutText := OutText + TokensToWrapped(Tokens, ' / ', 44) + sLineBreak + sLineBreak;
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
  FMemoResult.Text := OutText;
  SetFooter(FFooter, '词条总数 ' + IntToStr(FEngine.Lexicon.EntryCount) + ' 条');
end;

end.