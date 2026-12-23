unit ZC_BatchSegmentForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, Dialogs,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared,
  ZCDemo.HostForm;

type
  TZCBatchSegmentForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FDir: string;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnPick_(Sender: TObject);
    procedure BtnRun_(Sender: TObject);
    procedure EnsureSampleDir;
    procedure RefreshList;
    procedure RunBatch;
    function ReadTextFile(const FN: string): string;
  public
    constructor Create(AHost: TZCDemoHostForm);
    destructor Destroy; override;
  end;

implementation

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
  FHost.MemoInput.Text := Names;
end;

procedure TZCBatchSegmentForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  EnsureSampleDir;
  RefreshList;
  if FEngine = nil then
    begin
      FHost.MemoOutput1.Text := '无法加载词库：' + FErr;
      SetFooter(FHost.LblFooter, '词库未加载');
    end
  else
      RunBatch;
  FinishShow(FHost);
end;

procedure TZCBatchSegmentForm.BtnPick_(Sender: TObject);
var
  D: string;
begin
  if PickFolder(FHost, '选择要批量分词的文本文件夹', D) then
    begin
      FDir := D;
      RefreshList;
      FHost.MemoOutput2.Text := '已选择文件夹：' + RelativeToRoot(FDir) + sLineBreak +
        '点击“开始批量分词”处理列表中的文本。';
    end;
end;

procedure TZCBatchSegmentForm.BtnRun_(Sender: TObject);
begin
  if FEngine = nil then
    begin
      FHost.MemoOutput1.Text := '词库尚未加载：' + FErr;
      Exit;
    end;
  RunBatch;
end;

procedure TZCBatchSegmentForm.RunBatch;
var
  I, J, WordCount, NameCount, FileCount, TotalWords, TotalNames, TotalTokens: Integer;
  Content, Log, LogFolder, OutPath, DisplayOut, Export, Summary: string;
  Tokens: TZCTokenArray;
  Opt: TZCOptions;
  StartTick: QWord;
begin
  if FEngine = nil then
      Exit;
  if (FDir = '') or not DirectoryExists(FDir) then
    begin
      FHost.MemoOutput1.Text := '请先选择文件夹。';
      Exit;
    end;
  RefreshList;
  Opt := ZCDefaultOptions;
  Opt.NameRecognition := True;
  Opt.HeuristicNames := True;
  StartTick := GetTickCount64;
  LogFolder := RelativeToRoot(FDir);
  Log := '文件夹：' + LogFolder + sLineBreak + sLineBreak;
  Export := 'file'#9'index'#9'text'#9'kind'#9'weight'#9'heuristic'#13#10;
  FileCount := 0;
  TotalWords := 0;
  TotalNames := 0;
  TotalTokens := 0;
  for I := 0 to FHost.MemoInput.Lines.Count - 1 do
    begin
      if Trim(FHost.MemoInput.Lines[I]) = '' then
          Continue;
      Content := ReadTextFile(IncludeTrailingPathDelimiter(FDir) + Trim(FHost.MemoInput.Lines[I]));
      Tokens := FEngine.Segment(Content, Opt);
      WordCount := 0;
      NameCount := 0;
      for J := 0 to Length(Tokens) - 1 do
        begin
          if Tokens[J].Kind = tkWord then
              Inc(WordCount)
          else if ZCIsNameKind(Tokens[J].Kind) then
              Inc(NameCount);
          Export := Export + Trim(FHost.MemoInput.Lines[I]) + #9 + IntToStr(J + 1) + #9 +
            string(Tokens[J].Text) + #9 + string(ZCKindName(Tokens[J].Kind)) + #9 +
            IntToStr(Tokens[J].Weight) + #9 + IntToStr(Ord(Tokens[J].Heuristic)) + #13#10;
        end;
      Inc(FileCount);
      Inc(TotalWords, WordCount);
      Inc(TotalNames, NameCount);
      Inc(TotalTokens, Length(Tokens));
      Log := Log + Trim(FHost.MemoInput.Lines[I]) + '    词 ' + IntToStr(WordCount) +
        '  姓名 ' + IntToStr(NameCount) + '  总片段 ' + IntToStr(Length(Tokens)) + sLineBreak;
    end;
  OutPath := IncludeTrailingPathDelimiter(FDir) + 'batch_segments.tsv';
  SaveUtf8Text(OutPath, Export);
  DisplayOut := RelativeToRoot(OutPath);
  Log := Log + sLineBreak + '已导出：' + DisplayOut;
  FHost.MemoOutput1.Text := Log;
  Summary := Format('处理文件 %d 个', [FileCount]) + sLineBreak +
    Format('普通词 %d 个，姓名 %d 个，总片段 %d 个', [TotalWords, TotalNames, TotalTokens]) + sLineBreak +
    '导出文件：' + ExtractFileName(OutPath) + sLineBreak +
    Format('耗时 %d ms', [Integer(GetTickCount64 - StartTick)]);
  FHost.MemoOutput2.Text := Summary;
  SetFooter(FHost.LblFooter, Format('处理完成：%d 个文件，耗时 %d ms', [FileCount, Integer(GetTickCount64 - StartTick)]));
end;

constructor TZCBatchSegmentForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FDir := '';
  FHost.Caption := 'ZChinese 004 · 批量文本分词';
  FHost.LblTitle.Caption := 'ZChinese 004 · 批量文本分词';
  FHost.LblSubTitle.Caption := '一次处理一个文件夹内的 .txt 文本，汇总词数、姓名数并导出 TSV';
  FHost.LblInput.Caption := '待处理文件（*.txt）';
  FHost.LblOutput1.Caption := '处理日志';
  FHost.LblOutput2.Caption := '批量摘要';
  FHost.LblOutput3.Caption := '使用说明';
  FHost.BtnPrimary.Caption := '开始批量分词';
  FHost.BtnSecondary.Caption := '选择文件夹';
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.ReadOnly := True;
  FHost.MemoInput.Text := '点击“选择文件夹”挑选待处理文本';
  FHost.MemoOutput3.Text :=
    '· 默认处理 samples\batch 下的 3 个示例文本' + sLineBreak +
    '· 点击“选择文件夹”可切换为任意本地文件夹' + sLineBreak +
    '· 分词结果导出到所选文件夹的 batch_segments.tsv' + sLineBreak +
    '· 日志中的路径相对项目根目录显示';
  FHost.BtnPrimary.OnClick := BtnRun_;
  FHost.BtnSecondary.OnClick := BtnPick_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCBatchSegmentForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.