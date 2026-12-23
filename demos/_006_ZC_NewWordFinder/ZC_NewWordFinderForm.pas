unit ZC_NewWordFinderForm;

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
  TCandStat = record
    Word: string;
    Count: Integer;
  end;

  TZCNewWordFinderForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    FCands: array of TCandStat;
    FCandCount: Integer;
    procedure FormShow_(Sender: TObject);
    procedure BtnScan_(Sender: TObject);
    procedure BtnExport_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunScan;
    procedure AddCand(const W: string);
  public
    constructor Create(AHost: TZCDemoHostForm);
    destructor Destroy; override;
  end;

implementation

const
  NEWWORD_SAMPLE =
    '最近昶昀阁平台上线了，昶昀阁提供中文分词服务，很多团队开始试用昶昀阁。'#13#10 +
    '成都本地的翯鸣轩茶馆也备受关注，翯鸣轩计划在明年开三家分店。'#13#10 +
    '此外，彧珩坊工作室发布了新工具，彧珩坊强调离线运行，' +
    '用户可以在昶昀阁和翯鸣轩的示例中看到彧珩坊。'#13#10 +
    '这些词还没有进入词库，适合作为候选新词导入语料库。';

procedure TZCNewWordFinderForm.FormShow_(Sender: TObject);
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
      RunScan;
  FinishShow(FHost);
end;

procedure TZCNewWordFinderForm.AddCand(const W: string);
var
  I: Integer;
begin
  for I := 0 to FCandCount - 1 do
    if FCands[I].Word = W then
      begin
        Inc(FCands[I].Count);
        Exit;
      end;
  if FCandCount >= Length(FCands) then
      SetLength(FCands, FCandCount + 16);
  FCands[FCandCount].Word := W;
  FCands[FCandCount].Count := 1;
  Inc(FCandCount);
end;

procedure TZCNewWordFinderForm.BtnSample_(Sender: TObject);
begin
  FHost.MemoInput.Text := NEWWORD_SAMPLE;
  RunScan;
end;

procedure TZCNewWordFinderForm.BtnScan_(Sender: TObject);
begin
  if FEngine = nil then
    begin
      FHost.MemoOutput1.Text := '词库尚未加载：' + FErr;
      Exit;
    end;
  RunScan;
end;

procedure TZCNewWordFinderForm.BtnExport_(Sender: TObject);
var
  I: Integer;
  Csv: string;
  OutPath: string;
begin
  if FCandCount = 0 then
    begin
      SetFooter(FHost.LblFooter, '当前没有候选新词可导出');
      Exit;
    end;
  Csv := 'word,count'#13#10;
  for I := 0 to FCandCount - 1 do
      Csv := Csv + FCands[I].Word + ',' + IntToStr(FCands[I].Count) + #13#10;
  OutPath := ExeSideFile('new_word_candidates.csv');
  SaveUtf8Text(OutPath, Csv);
  SetFooter(FHost.LblFooter, '已导出：' + RelativeToRoot(OutPath));
end;

procedure TZCNewWordFinderForm.RunScan;
var
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  I, J, K: Integer;
  Buf: string;
  CP: Cardinal;
  TotalOccurrences: Integer;
  Tmp: TCandStat;

  procedure FlushBuf;
  begin
    if ZCUtf8CharCount(Buf) >= 2 then
      begin
        AddCand(Buf);
        Inc(TotalOccurrences);
      end;
    Buf := '';
  end;

begin
  if FEngine = nil then
      Exit;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := False;
  Opt.HeuristicNames := False;
  Tokens := FEngine.Segment(FHost.MemoInput.Text, Opt);

  FCandCount := 0;
  SetLength(FCands, 0);
  TotalOccurrences := 0;
  Buf := '';
  for I := 0 to Length(Tokens) - 1 do
    begin
      if (Tokens[I].Kind = tkUnknown) and
         (ZCUtf8DecodeAt(Tokens[I].Text, 0, CP) > 0) and ZCIsHan(CP) then
          Buf := Buf + string(Tokens[I].Text)
      else if (Buf <> '') and (ZCUtf8CharCount(Buf) >= 2) and
              (ZCUtf8CharCount(Buf) < 5) and (Tokens[I].Kind = tkWord) and
              (ZCUtf8CharCount(Tokens[I].Text) = 1) and
              (ZCUtf8DecodeAt(Tokens[I].Text, 0, CP) > 0) and ZCIsHan(CP) then
        begin
          Buf := Buf + string(Tokens[I].Text);
          FlushBuf;
        end
      else
          FlushBuf;
    end;
  FlushBuf;

  // sort by count descending (simple insertion sort, candidate list is small)
  for I := 1 to FCandCount - 1 do
    begin
      J := I;
      while (J > 0) and (FCands[J].Count > FCands[J - 1].Count) do
        begin
          Tmp := FCands[J];
          FCands[J] := FCands[J - 1];
          FCands[J - 1] := Tmp;
          Dec(J);
        end;
    end;

  FHost.MemoOutput2.Text := Format('扫描完成：发现 %d 个候选新词，共 %d 次出现。', [FCandCount, TotalOccurrences]) +
    sLineBreak + '规则：未登录汉字串 + 可选 1 个已知尾字，长度 >= 2';
  FHost.MemoOutput1.Text := '';
  for I := 0 to FCandCount - 1 do
    begin
      K := FCands[I].Count;
      FHost.MemoOutput1.Text := FHost.MemoOutput1.Text + IntToStr(I + 1) + '. ' +
        FCands[I].Word + '   ' + IntToStr(K) + ' 次' + sLineBreak;
    end;
  if FHost.MemoOutput1.Text = '' then
      FHost.MemoOutput1.Text := '没有发现候选新词。';
  SetFooter(FHost.LblFooter, Format('发现候选新词 %d 个；可导出 CSV 后加入 dict/lexicon.tsv', [FCandCount]));
end;

constructor TZCNewWordFinderForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FCandCount := 0;
  FHost.Caption := 'ZChinese 006 · 新词候选发现';
  FHost.LblTitle.Caption := 'ZChinese 006 · 新词候选发现';
  FHost.LblSubTitle.Caption := '统计分词后连续未登录汉字串，帮助给词库补充新词条';
  FHost.LblInput.Caption := '语料文本';
  FHost.LblOutput1.Caption := '候选新词（按出现次数排序）';
  FHost.LblOutput2.Caption := '扫描摘要';
  FHost.LblOutput3.Caption := '导出说明';
  FHost.BtnPrimary.Caption := '扫描新词候选';
  FHost.BtnSecondary.Caption := '载入示例';
  FHost.BtnTertiary.Caption := '导出 CSV';
  FHost.BtnTertiary.Visible := True;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.Text := NEWWORD_SAMPLE;
  FHost.MemoOutput3.Text :=
    '· 点击“导出 CSV”将候选新词保存到程序旁的 new_word_candidates.csv' + sLineBreak +
    '· 导出文件为 word,count 两列，可直接整理后并入词库' + sLineBreak +
    '· “载入示例”会恢复默认语料并重新扫描';
  FHost.BtnPrimary.OnClick := BtnScan_;
  FHost.BtnSecondary.OnClick := BtnSample_;
  FHost.BtnTertiary.OnClick := BtnExport_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCNewWordFinderForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.