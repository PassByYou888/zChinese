unit ZC_ContactParserForm;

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
  TZCContactParserForm = class(TForm)
  private
    FMemoInput, FMemoOutput: TMemo;
    FFooter: TLabel;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure BuildUI;
    procedure DoShow_;
    procedure BtnParse_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunParse;
    function ParseLine(const Line: string; out Name, Phone, Addr: string): Boolean;
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

const
  CONTACT_SAMPLE =
    '收货人：张三丰  手机：13800138000  地址：四川省成都市武侯区人民南路四段11号'#13#10 +
    '联系人 田中太郎，电话 028-85551234，地址：成都市锦江区红星路三段1号'#13#10 +
    '王小明 15912345678 北京市海淀区中关村大街27号'#13#10 +
    '能昀姝，邮箱 nengjs@example.com，电话 +86-139-0000-1234，地址：上海市浦东新区世纪大道100号';

function FindAddressMarker(const S: string): Integer;
var
  P: Integer;
begin
  Result := 0;
  for P := 1 to Length(S) - 5 do
    if (Ord(S[P]) = $E5) and (Ord(S[P + 1]) = $9C) and (Ord(S[P + 2]) = $B0) and
       (Ord(S[P + 3]) = $E5) and (Ord(S[P + 4]) = $9D) and (Ord(S[P + 5]) = $80) then
      Exit(P);
end;

function StripColonPrefix(const S: string): string;
begin
  Result := Trim(S);
  if (Length(Result) >= 3) and (Ord(Result[1]) = $EF) and (Ord(Result[2]) = $BC) and
     (Ord(Result[3]) = $9A) then
      Delete(Result, 1, 3)
  else if (Length(Result) >= 1) and (Result[1] = ':') then
      Delete(Result, 1, 1);
  Result := Trim(Result);
end;

function TZCContactParserForm.ParseLine(const Line: string; out Name, Phone, Addr: string): Boolean;
var
  I, J, DigitCount, BestStart, BestEnd, MarkerPos: Integer;
  B: Byte;
  Tokens: TZCTokenArray;
  Opt: TZCOptions;
begin
  Name := '';
  Phone := '';
  Addr := '';
  BestStart := 0;
  BestEnd := 0;
  // Longest digit/hyphen/plus run with at least 7 digits is treated as a phone.
  I := 1;
  while I <= Length(Line) do
    begin
      B := Ord(Line[I]);
      if (B in [Ord('0')..Ord('9'), Ord('-'), Ord('+')]) then
        begin
          J := I;
          DigitCount := 0;
          while (J <= Length(Line)) and (Ord(Line[J]) in [Ord('0')..Ord('9'), Ord('-'), Ord('+')]) do
            begin
              if Ord(Line[J]) in [Ord('0')..Ord('9')] then
                  Inc(DigitCount);
              Inc(J);
            end;
          if (DigitCount >= 7) and (J - I > BestEnd - BestStart) then
            begin
              BestStart := I;
              BestEnd := J;
            end;
          I := J;
        end
      else
          Inc(I);
    end;
  if BestEnd > BestStart then
      Phone := Trim(Copy(Line, BestStart, BestEnd - BestStart));

  if FEngine <> nil then
    begin
      Opt := ZCDefaultOptions;
      Opt.NameRecognition := True;
      Opt.HeuristicNames := True;
      Tokens := FEngine.ExtractNames(Line, Opt);
      for I := 0 to Length(Tokens) - 1 do
        begin
          // prefer a name that appears before the phone number / address marker
          if (Phone = '') or (Tokens[I].StartByte < BestStart) then
            begin
              Name := string(Tokens[I].Text);
              Break;
            end;
        end;
      if (Name = '') and (Length(Tokens) > 0) then
          Name := string(Tokens[0].Text);
    end;

  MarkerPos := FindAddressMarker(Line);
  if MarkerPos > 0 then
      Addr := StripColonPrefix(Copy(Line, MarkerPos + 6, MaxInt))
  else if BestEnd > 0 then
    begin
      Addr := StripColonPrefix(Copy(Line, BestEnd, MaxInt));
      if Length(Addr) < 6 then
          Addr := '';
    end;

  Result := (Name <> '') or (Phone <> '') or (Addr <> '');
end;

constructor TZCContactParserForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitFormLook(Self, 'ZChinese 003 · 联系人信息拆分',
    '用分词 + 姓名识别从杂乱的收货信息中拆出姓名、电话、地址', 1180, 980);
  FShown := False;
  BuildUI;
end;

destructor TZCContactParserForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TZCContactParserForm.DoShow;
begin
  inherited DoShow;
  DoShow_;
end;

procedure TZCContactParserForm.BuildUI;
begin
  FFooter := MakeFooter(Self);
  MakeLabel(Self, 16, 88, 300, 22, '输入文本（每行一条联系人信息）', 12, True);
  FMemoInput := MakeMemo(Self, 16, 112, 1148, 190, False);
  FMemoInput.Text := CONTACT_SAMPLE;

  MakeButton(Self, 16, 314, 150, 36, '拆分联系人信息', BtnParse_);
  MakeButton(Self, 176, 314, 110, 36, '载入示例', BtnSample_);

  MakeLabel(Self, 16, 364, 400, 22, '解析结果', 12, True);
  FMemoOutput := MakeMemo(Self, 16, 388, 1148, 550, True);
end;

procedure TZCContactParserForm.DoShow_;
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
      FMemoOutput.Text := '无法加载词库：' + FErr
  else
      RunParse;
  FinishShow(Self);
end;

procedure TZCContactParserForm.BtnSample_(Sender: TObject);
begin
  FMemoInput.Text := CONTACT_SAMPLE;
  RunParse;
end;

procedure TZCContactParserForm.BtnParse_(Sender: TObject);
begin
  RunParse;
end;

procedure TZCContactParserForm.RunParse;
var
  Lines: TStringList;
  I, OkCount: Integer;
  Line, Name, Phone, Addr: string;
  OutText: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := FMemoInput.Text;
    OutText := '';
    OkCount := 0;
    for I := 0 to Lines.Count - 1 do
      begin
        Line := Trim(Lines[I]);
        if Line = '' then
            Continue;
        if ParseLine(Line, Name, Phone, Addr) then
          begin
            Inc(OkCount);
            OutText := OutText + '【第 ' + IntToStr(OkCount) + ' 条】' + sLineBreak;
            if Name <> '' then
                OutText := OutText + '  姓名：' + Name + sLineBreak
            else
                OutText := OutText + '  姓名：（未识别）' + sLineBreak;
            if Phone <> '' then
                OutText := OutText + '  电话：' + Phone + sLineBreak
            else
                OutText := OutText + '  电话：（未识别）' + sLineBreak;
            if Addr <> '' then
                OutText := OutText + '  地址：' + Addr + sLineBreak
            else
                OutText := OutText + '  地址：（未识别）' + sLineBreak;
            OutText := OutText + sLineBreak;
          end;
      end;
    FMemoOutput.Text := OutText;
    SetFooter(FFooter, Format('解析完成：共 %d 条联系人信息', [OkCount]));
  finally
    Lines.Free;
  end;
end;

end.