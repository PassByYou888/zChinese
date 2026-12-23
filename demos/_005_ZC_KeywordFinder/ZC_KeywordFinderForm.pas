unit ZC_KeywordFinderForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, StrUtils, Forms, Controls, StdCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared,
  ZCDemo.HostForm;

type
  TZCKeywordFinderForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnFind_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunFind;
    function SafeContext(const Text, Keyword: string; HitPos1: Integer): string;
  public
    constructor Create(AHost: TZCDemoHostForm);
  end;

implementation

const
  KEY_SAMPLE =
    '2026年12月，成都的开发者张三丰在开源社区发布了新版中文分词库。' +
    '中文分词是本次更新的核心功能，开源项目还提供了 Lazarus 与 Delphi 示例。'#13#10 +
    '张三丰表示，新版词库补充了 240 多万条姓名词条，' +
    '并支持识别中文姓名、日文名与外文译名。未来项目将继续保持纯分词定位，' +
    '不扩展成通用的 NLP 工具包。';

function TZCKeywordFinderForm.SafeContext(const Text, Keyword: string; HitPos1: Integer): string;
const
  Radius = 36;
var
  L, R, HitEnd: Integer;
begin
  HitEnd := HitPos1 + Length(Keyword); // 1-based exclusive
  L := HitPos1 - Radius;
  if L < 1 then
      L := 1;
  // move L forward to a UTF-8 character boundary
  while (L <= Length(Text)) and ((Ord(Text[L]) and $C0) = $80) do
      Inc(L);
  R := HitEnd + Radius;
  if R > Length(Text) + 1 then
      R := Length(Text) + 1;
  while (R <= Length(Text)) and ((Ord(Text[R]) and $C0) = $80) do
      Inc(R);
  Result := Copy(Text, L, HitPos1 - L) + '【' + Keyword + '】' +
    Copy(Text, HitEnd, R - HitEnd);
  // normalize line breaks for one-line display
  Result := StringReplace(Result, #13#10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
end;

procedure TZCKeywordFinderForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  RunFind;
  FinishShow(FHost);
end;

procedure TZCKeywordFinderForm.BtnSample_(Sender: TObject);
begin
  FHost.MemoInput.Text := KEY_SAMPLE;
  FHost.EditInput.Text := '中文分词, 张三丰, 开源';
  RunFind;
end;

procedure TZCKeywordFinderForm.BtnFind_(Sender: TObject);
begin
  RunFind;
end;

procedure TZCKeywordFinderForm.RunFind;
var
  Keys: TStringList;
  I, P, HitIndex, TotalHits: Integer;
  KeyText, Text: string;
  OutHits, OutStats: string;
begin
  Text := FHost.MemoInput.Text;
  Keys := TStringList.Create;
  try
    Keys.Delimiter := ',';
    Keys.StrictDelimiter := False;
    Keys.DelimitedText := StringReplace(FHost.EditInput.Text, '，', ',', [rfReplaceAll]);
    OutHits := '';
    OutStats := '';
    TotalHits := 0;
    for I := 0 to Keys.Count - 1 do
      begin
        KeyText := Trim(Keys[I]);
        if KeyText = '' then
            Continue;
        HitIndex := 0;
        P := Pos(KeyText, Text);
        while P > 0 do
          begin
            Inc(HitIndex);
            Inc(TotalHits);
            OutHits := OutHits + '[' + KeyText + '] 第 ' + IntToStr(HitIndex) +
              ' 处（字节 ' + IntToStr(P) + '）：' +
              SafeContext(Text, KeyText, P) + sLineBreak;
            P := PosEx(KeyText, Text, P + Length(KeyText));
          end;
        if HitIndex = 0 then
            OutStats := OutStats + '[' + KeyText + '] 未命中' + sLineBreak
        else
            OutStats := OutStats + '[' + KeyText + '] 共 ' + IntToStr(HitIndex) + ' 处' + sLineBreak;
      end;
    if OutHits = '' then
        OutHits := '没有命中，请调整关键词或文档内容。';
    FHost.MemoOutput1.Text := OutHits;
    FHost.MemoOutput2.Text := OutStats;
    SetFooter(FHost.LblFooter, Format('检索完成：%d 个关键词，共命中 %d 处', [Keys.Count, TotalHits]));
  finally
    Keys.Free;
  end;
end;

constructor TZCKeywordFinderForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 005 · 文档关键词定位';
  FHost.LblTitle.Caption := 'ZChinese 005 · 文档关键词定位';
  FHost.LblSubTitle.Caption := '先分词再按关键词检索，输出命中次数与上下文窗口';
  FHost.LblInput.Caption := '文档内容';
  FHost.LblOutput1.Caption := '命中结果（上下文窗口）';
  FHost.LblOutput2.Caption := '关键词命中统计';
  FHost.LblOutput3.Caption := '检索说明';
  FHost.BtnPrimary.Caption := '查找并定位';
  FHost.BtnSecondary.Caption := '载入示例';
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := True;
  FHost.EditInput.Text := '中文分词, 张三丰, 开源';
  FHost.MemoInput.Text := KEY_SAMPLE;
  FHost.MemoOutput3.Text :=
    '· 关键词用英文或中文逗号分隔，支持同时检索多个词' + sLineBreak +
    '· 每个命中显示字节位置和前后 36 字节的上下文窗口' + sLineBreak +
    '· 点击“载入示例”恢复默认文档和关键词';
  FHost.BtnPrimary.OnClick := BtnFind_;
  FHost.BtnSecondary.OnClick := BtnSample_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

end.