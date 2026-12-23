unit ZC_ContactParserForm;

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
  TZCContactParserForm = class(TObject)
  private
    FHost: TZCDemoHostForm;
    FEngine: TZChineseEngine;
    FErr: string;
    FShown: Boolean;
    procedure FormShow_(Sender: TObject);
    procedure BtnParse_(Sender: TObject);
    procedure BtnSample_(Sender: TObject);
    procedure RunParse;
    function ParseLine(const Line: string; out Name, Phone, Addr: string): Boolean;
  public
    constructor Create(AHost: TZCDemoHostForm);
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

procedure TZCContactParserForm.FormShow_(Sender: TObject);
begin
  if FShown then
      Exit;
  FShown := True;
  FEngine := NewEngine(FErr);
  if FEngine = nil then
      FHost.MemoOutput1.Text := '无法加载词库：' + FErr
  else
      RunParse;
  FinishShow(FHost);
end;

procedure TZCContactParserForm.BtnSample_(Sender: TObject);
begin
  FHost.MemoInput.Text := CONTACT_SAMPLE;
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
  Out1, Out2: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := FHost.MemoInput.Text;
    Out1 := '';
    Out2 := '';
    OkCount := 0;
    for I := 0 to Lines.Count - 1 do
      begin
        Line := Trim(Lines[I]);
        if Line = '' then
            Continue;
        if ParseLine(Line, Name, Phone, Addr) then
          begin
            Inc(OkCount);
            if OkCount <= 2 then
              begin
                Out1 := Out1 + '【第 ' + IntToStr(OkCount) + ' 条】' + sLineBreak;
                if Name <> '' then
                    Out1 := Out1 + '  姓名：' + Name + sLineBreak
                else
                    Out1 := Out1 + '  姓名：（未识别）' + sLineBreak;
                if Phone <> '' then
                    Out1 := Out1 + '  电话：' + Phone + sLineBreak
                else
                    Out1 := Out1 + '  电话：（未识别）' + sLineBreak;
                if Addr <> '' then
                    Out1 := Out1 + '  地址：' + Addr + sLineBreak
                else
                    Out1 := Out1 + '  地址：（未识别）' + sLineBreak;
                Out1 := Out1 + sLineBreak;
              end
            else
              begin
                Out2 := Out2 + '【第 ' + IntToStr(OkCount) + ' 条】' + sLineBreak;
                if Name <> '' then
                    Out2 := Out2 + '  姓名：' + Name + sLineBreak
                else
                    Out2 := Out2 + '  姓名：（未识别）' + sLineBreak;
                if Phone <> '' then
                    Out2 := Out2 + '  电话：' + Phone + sLineBreak
                else
                    Out2 := Out2 + '  电话：（未识别）' + sLineBreak;
                if Addr <> '' then
                    Out2 := Out2 + '  地址：' + Addr + sLineBreak
                else
                    Out2 := Out2 + '  地址：（未识别）' + sLineBreak;
                Out2 := Out2 + sLineBreak;
              end;
          end;
      end;
    FHost.MemoOutput1.Text := Out1;
    FHost.MemoOutput2.Text := Out2;
    FHost.MemoOutput3.Text := Format('共解析 %d 条联系人信息；每条提取姓名、电话、地址三个字段。', [OkCount]);
    SetFooter(FHost.LblFooter, Format('解析完成：共 %d 条联系人信息', [OkCount]));
  finally
    Lines.Free;
  end;
end;

constructor TZCContactParserForm.Create(AHost: TZCDemoHostForm);
begin
  inherited Create;
  FHost := AHost;
  FShown := False;
  FHost.Caption := 'ZChinese 003 · 联系人信息拆分';
  FHost.LblTitle.Caption := 'ZChinese 003 · 联系人信息拆分';
  FHost.LblSubTitle.Caption := '用分词 + 姓名识别从杂乱的收货信息中拆出姓名、电话、地址';
  FHost.LblInput.Caption := '输入文本（每行一条联系人信息）';
  FHost.LblOutput1.Caption := '解析结果（第 1-2 条）';
  FHost.LblOutput2.Caption := '解析结果（第 3 条起）';
  FHost.LblOutput3.Caption := '解析摘要';
  FHost.BtnPrimary.Caption := '拆分联系人信息';
  FHost.BtnSecondary.Caption := '载入示例';
  FHost.BtnTertiary.Visible := False;
  FHost.CheckOption.Visible := False;
  FHost.EditInput.Visible := False;
  FHost.MemoInput.Text := CONTACT_SAMPLE;
  FHost.MemoOutput3.Text := '每行一条联系人信息，自动识别姓名、电话和地址。';
  FHost.BtnPrimary.OnClick := BtnParse_;
  FHost.BtnSecondary.OnClick := BtnSample_;
  FHost.OnShow := FormShow_;
  SetFooter(FHost.LblFooter, '就绪');
end;

destructor TZCContactParserForm.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

end.