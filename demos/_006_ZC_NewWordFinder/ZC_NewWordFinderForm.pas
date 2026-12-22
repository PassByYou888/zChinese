unit ZC_NewWordFinderForm;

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
  TCandStat = record
    Word: string;
    Count: Integer;
  end;

  TZCNewWordFinderForm = class(TForm)
  private
    FMemoInput, FMemoOutput: TMemo;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    FCands: array of TCandStat;
    FCandCount: Integer;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnScan_(Sender: TObject);
    procedure BtnExport_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunScan;
    procedure AddCand(const W: string);
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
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

constructor TZCNewWordFinderForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 006 · 新词候选发现',
    '统计分词后连续未登录汉字串，帮助给词库补充新词条', 1180, 720);
  FShown := False;
  FCandCount := 0;
  BuildUI;
end;

destructor TZCNewWordFinderForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCNewWordFinderForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCNewWordFinderForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '语料文本', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 560, 430, False);
  FMemoInput.Text := NEWWORD_SAMPLE;

  MakeButton(Self, 16, 556, 150, 36, '扫描新词候选', BtnScan_);
  MakeButton(Self, 176, 556, 110, 36, '载入示例', BtnSample_);
  MakeButton(Self, 296, 556, 130, 36, '导出 CSV', BtnExport_);

  MakeLabel(Self, 600, 88, 400, 22, '候选新词（按出现次数排序）', 12, True);
  FMemoOutput := MakeMemo(Self, 600, 112, 564, 540, True);
end;

procedure TZCNewWordFinderForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
      FMemoOutput.Text := '无法加载词库：' + FErr
  else
      RunScan;
  FinishShow(Self);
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
  FMemoInput.Text := NEWWORD_SAMPLE;
  RunScan;
end;

procedure TZCNewWordFinderForm.BtnScan_(Sender: TObject);
begin
  RunScan;
end;

procedure TZCNewWordFinderForm.BtnExport_(Sender: TObject);
var
  I: Integer;
  Csv: string;
  OutPath: string;
begin
  if FCandCount = 0 then
      Exit;
  Csv := 'word,count'#13#10;
  for I := 0 to FCandCount - 1 do
      Csv := Csv + FCands[I].Word + ',' + IntToStr(FCands[I].Count) + #13#10;
  OutPath := ExeSideFile('new_word_candidates.csv');
  SaveUtf8Text(OutPath, Csv);
  SetFooter(FFooter, '已导出：' + OutPath);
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
  Tokens := FEngine.Segment(FMemoInput.Text, Opt);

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

  FMemoOutput.Text := Format('扫描完成：发现 %d 个候选新词，共 %d 次出现。' +
    '（未登录汉字串 + 可选 1 个已知尾字，长度 >= 2）', [FCandCount, TotalOccurrences]) +
    sLineBreak + sLineBreak;
  for I := 0 to FCandCount - 1 do
    begin
      K := FCands[I].Count;
      FMemoOutput.Text := FMemoOutput.Text + IntToStr(I + 1) + '. ' +
        FCands[I].Word + '   ' + IntToStr(K) + ' 次' + sLineBreak;
    end;
  SetFooter(FFooter, Format('发现候选新词 %d 个；可导出 CSV 后加入 dict/lexicon.tsv', [FCandCount]));
end;

end.