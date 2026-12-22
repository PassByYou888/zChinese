unit ZC_BatchSegmentForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, Dialogs,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared;

type
  TZCBatchSegmentForm = class(TForm)
  private
    FList: TMemo;
    FMemoLog: TMemo;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FDir: string;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnPick_(Sender: TObject);
    procedure BtnRun_(Sender: TObject);
    procedure EnsureSampleDir;
    procedure RefreshList;
    procedure RunBatch;
    function ReadTextFile(const FN: string): string;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

constructor TZCBatchSegmentForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 004 · 批量文本分词',
    '一次处理一个文件夹内的 .txt 文本，汇总词数、姓名数并导出 TSV', 1180, 720);
  FShown := False;
  FDir := '';
  BuildUI;
end;

destructor TZCBatchSegmentForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCBatchSegmentForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCBatchSegmentForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '待处理文件（*.txt）', 12, True);
  FList := MakeMemo(Self, 16, 112, 420, 470, True);

  MakeButton(Self, 16, 600, 130, 36, '选择文件夹', BtnPick_);
  MakeButton(Self, 156, 600, 150, 36, '开始批量分词', BtnRun_);

  MakeLabel(Self, 456, 88, 300, 22, '处理日志', 12, True);
  FMemoLog := MakeMemo(Self, 456, 112, 708, 524, True);
end;

procedure TZCBatchSegmentForm.EnsureSampleDir;
var
  D: string;
begin
  if FDir <> '' then
      Exit;
  D := DemoRootDir + '\samples\batch';
  ForceDirectories(D);
  if not FileExists(D + '\sample_01_news.txt') then
      SaveUtf8Text(D + '\sample_01_news.txt',
        '2026年12月，张三丰在成都发布新版中文分词库。' + sLineBreak +
        '田中太郎和约翰参加了测试，李白与欧阳修也出现在示例里。');
  if not FileExists(D + '\sample_02_notice.txt') then
      SaveUtf8Text(D + '\sample_02_notice.txt',
        '通知：请各位同事于周五前提交周报，联系人王小明，电话 13800138000。');
  if not FileExists(D + '\sample_03_story.txt') then
      SaveUtf8Text(D + '\sample_03_story.txt',
        '能昀姝走进茶馆，看见老朋友欧阳修正在和来自东京的田中太郎下棋。');
  FDir := D;
end;

function TZCBatchSegmentForm.ReadTextFile(const FN: string): string;
var
  FS: TFileStream;
  N: Integer;
begin
  Result := '';
  FS := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    N := FS.Size;
    SetLength(Result, N);
    if N > 0 then
        FS.ReadBuffer(Result[1], N);
  finally
    FS.Free;
  end;
  if (Length(Result) >= 3) and (Ord(Result[1]) = $EF) and (Ord(Result[2]) = $BB) and
     (Ord(Result[3]) = $BF) then
      Delete(Result, 1, 3);
end;

procedure TZCBatchSegmentForm.RefreshList;
var
  SR: TSearchRec;
  Names: string;
begin
  Names := '';
  if (FDir <> '') and DirectoryExists(FDir) then
    if FindFirst(IncludeTrailingPathDelimiter(FDir) + '*.txt', faAnyFile, SR) = 0 then
      begin
        repeat
          if (SR.Attr and faDirectory) = 0 then
            begin
              if Names <> '' then
                  Names := Names + sLineBreak;
              Names := Names + SR.Name;
            end;
        until FindNext(SR) <> 0;
        FindClose(SR);
      end;
  FList.Text := Names;
end;

procedure TZCBatchSegmentForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  EnsureSampleDir;
  RefreshList;
  if FEngine = nil then
      FMemoLog.Text := '无法加载词库：' + FErr
  else
      RunBatch;
  FinishShow(Self);
end;

procedure TZCBatchSegmentForm.BtnPick_(Sender: TObject);
var
  D: string;
begin
  if PickFolder(Self, '选择要批量分词的文本文件夹', D) then
    begin
      FDir := D;
      RefreshList;
    end;
end;

procedure TZCBatchSegmentForm.BtnRun_(Sender: TObject);
begin
  RunBatch;
end;

procedure TZCBatchSegmentForm.RunBatch;
var
  I, J, WordCount, NameCount: Integer;
  Content, Log, LogFolder, OutPath, DisplayOut, Export: string;
  Tokens: TZCTokenArray;
  Opt: TZCOptions;
  StartTick: QWord;
begin
  if FEngine = nil then
      Exit;
  if (FDir = '') or not DirectoryExists(FDir) then
    begin
      FMemoLog.Text := '请先选择文件夹。';
      Exit;
    end;
  RefreshList;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := True;
  Opt.HeuristicNames := True;
  StartTick := GetTickCount64;
  LogFolder := FDir;
  if Pos(DemoRootDir, LogFolder) = 1 then
      LogFolder := '.' + Copy(LogFolder, Length(DemoRootDir) + 1, MaxInt);
  Log := '文件夹：' + LogFolder + sLineBreak + sLineBreak;
  Export := 'file'#9'index'#9'text'#9'kind'#9'weight'#9'heuristic'#13#10;
  for I := 0 to FList.Lines.Count - 1 do
    begin
      Content := ReadTextFile(IncludeTrailingPathDelimiter(FDir) + Trim(FList.Lines[I]));
      Tokens := FEngine.Segment(Content, Opt);
      WordCount := 0;
      NameCount := 0;
      for J := 0 to Length(Tokens) - 1 do
        begin
          if Tokens[J].Kind = tkWord then
              Inc(WordCount)
          else if ZCIsNameKind(Tokens[J].Kind) then
              Inc(NameCount);
          Export := Export + Trim(FList.Lines[I]) + #9 + IntToStr(J + 1) + #9 +
            string(Tokens[J].Text) + #9 + string(ZCKindName(Tokens[J].Kind)) + #9 +
            IntToStr(Tokens[J].Weight) + #9 + IntToStr(Ord(Tokens[J].Heuristic)) + #13#10;
        end;
      Log := Log + Trim(FList.Lines[I]) + '    词 ' + IntToStr(WordCount) +
        '  姓名 ' + IntToStr(NameCount) + '  总片段 ' + IntToStr(Length(Tokens)) + sLineBreak;
    end;
  OutPath := IncludeTrailingPathDelimiter(FDir) + 'batch_segments.tsv';
  SaveUtf8Text(OutPath, Export);
  DisplayOut := OutPath;
  if Pos(DemoRootDir, DisplayOut) = 1 then
      DisplayOut := '.' + Copy(DisplayOut, Length(DemoRootDir) + 1, MaxInt);
  Log := Log + sLineBreak + '已导出：' + DisplayOut;
  FMemoLog.Text := Log;
  SetFooter(FFooter, Format('处理完成：%d 个文件，耗时 %d ms', [FList.Lines.Count, Integer(GetTickCount64 - StartTick)]));
end;

end.