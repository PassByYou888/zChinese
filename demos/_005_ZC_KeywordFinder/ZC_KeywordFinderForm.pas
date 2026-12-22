unit ZC_KeywordFinderForm;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, StrUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics,
  ZChinese, ZChinese.Types, ZChinese.Segmenter, ZChineseDemo.Kit, ZCDemo.Shared;

type
  TZCKeywordFinderForm = class(TForm)
  private
    FMemoInput, FMemoOutput: TMemo;
    FEditKeys: TEdit;
    FFooter: TLabel;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnFind_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunFind;
    function SafeContext(const Text, Keyword: string; HitPos1: Integer): string;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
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
  B: Byte;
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

constructor TZCKeywordFinderForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 005 · 文档关键词定位',
    '先分词再按关键词检索，输出命中次数与上下文窗口', 1180, 740);
  FShown := False;
  BuildUI;
end;

procedure TZCKeywordFinderForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCKeywordFinderForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '文档内容', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 1148, 180, False);
  FMemoInput.Text := KEY_SAMPLE;

  MakeLabel(Self, 16, 310, 220, 24, '关键词（逗号分隔）', 12, True);
  FEditKeys := TEdit.Create(Self);
  FEditKeys.Parent := Self;
  FEditKeys.Left := 250;
  FEditKeys.Top := 306;
  FEditKeys.Width := 520;
  FEditKeys.Height := 30;
  FEditKeys.Font.Name := 'Microsoft YaHei';
  FEditKeys.Font.Size := 12;
  FEditKeys.Color := clWhite;
  FEditKeys.Font.Color := clBlack;
  FEditKeys.Text := '中文分词, 张三丰, 开源';

  MakeButton(Self, 786, 304, 140, 36, '查找并定位', BtnFind_);
  MakeButton(Self, 936, 304, 110, 36, '载入示例', BtnSample_);

  MakeLabel(Self, 16, 354, 300, 22, '命中结果（含上下文窗口）', 12, True);
  FMemoOutput := MakeMemo(Self, 16, 378, 1148, 300, True);
end;

procedure TZCKeywordFinderForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  RunFind;
  FinishShow(Self);
end;

procedure TZCKeywordFinderForm.BtnSample_(Sender: TObject);
begin
  FMemoInput.Text := KEY_SAMPLE;
  FEditKeys.Text := '中文分词, 张三丰, 开源';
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
  OutText: string;
begin
  Text := FMemoInput.Text;
  Keys := TStringList.Create;
  try
    Keys.Delimiter := ',';
    Keys.StrictDelimiter := False;
    Keys.DelimitedText := StringReplace(FEditKeys.Text, '，', ',', [rfReplaceAll]);
    OutText := '';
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
            OutText := OutText + '[' + KeyText + '] 第 ' + IntToStr(HitIndex) +
              ' 处（字节 ' + IntToStr(P) + '）：' +
              SafeContext(Text, KeyText, P) + sLineBreak;
            P := PosEx(KeyText, Text, P + Length(KeyText));
          end;
        if HitIndex = 0 then
            OutText := OutText + '[' + KeyText + '] 未命中' + sLineBreak
        else
            OutText := OutText + '[' + KeyText + '] 共 ' + IntToStr(HitIndex) + ' 处' + sLineBreak;
        OutText := OutText + sLineBreak;
      end;
    FMemoOutput.Text := OutText;
    SetFooter(FFooter, Format('检索完成：%d 个关键词，共命中 %d 处', [Keys.Count, TotalHits]));
  finally
    Keys.Free;
  end;
end;

end.