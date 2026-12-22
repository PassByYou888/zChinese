unit ZCDemo.Shared;

{
  Shared UI and engine helpers for the ZChinese Lazarus demos.
  All demo forms are built in code so each demo stays a single .pas file plus
  its .lpr project file.
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, Dialogs,
  LCLType, ZChineseDemo.Kit, ZChinese, ZChinese.Types, ZChinese.Segmenter;

const
  SAMPLE_NEWS =
    '2026年12月，成都的开发者张三丰'#13#10 +
    '在开源社区发布了新版中文分词库。'#13#10 +
    '他邀请来自东京的田中太郎和纽约的约翰'#13#10 +
    '一起测试，李白、欧阳修等历史人物也能被准确识别。'#13#10 +
    '项目支持 Python、Lazarus 与 Delphi，版本号 v2.0，'#13#10 +
    '邮箱 dev@example.com，电话 13800138000。';

function DemoArgValue(const Key: string): string;
function TokensToWrapped(const Tokens: TZCTokenArray; const Sep: string; MaxChars: Integer): string;
function DemoRootDir: string;
function DemoDictDir: string;
procedure InitFormLook(AForm: TForm; const Title, SubTitle: string; AWidth, AHeight: Integer);
function MakeHeader(AForm: TForm; const Title, SubTitle: string): TPanel;
function MakeMemo(AForm: TForm; Left, Top, Width, Height: Integer; ReadOnlyMode: Boolean): TMemo;
function MakeButton(AForm: TForm; Left, Top, Width, Height: Integer; const Caption: string; OnClick: TNotifyEvent): TButton;
function MakeLabel(AForm: TForm; Left, Top, Width, Height: Integer; const Caption: string; FontSize: Integer = 12; Bold: Boolean = False): TLabel;
function MakeFooter(AForm: TForm): TLabel;
procedure SetFooter(Label_: TLabel; const Text: string);
function NewEngine(out ErrMsg: string): TZChineseEngine;
procedure FinishShow(AForm: TForm);
function ColorRGB(R, G, B: Byte): TColor;

implementation

uses
  Math;

function ColorRGB(R, G, B: Byte): TColor;
begin
  Result := TColor(R + G * 256 + B * 65536);
end;

function DemoArgValue(const Key: string): string;
var
  I: Integer;
  P, Prefix: string;
begin
  Result := '';
  Prefix := '--' + Key + '=';
  for I := 1 to ParamCount do
    begin
      P := ParamStr(I);
      if Pos(Prefix, P) = 1 then
          Exit(Copy(P, Length(Prefix) + 1, MaxInt));
      if Pos(Key + '=', P) = 1 then
          Exit(Copy(P, Length(Key) + 2, MaxInt));
    end;
end;

function DemoRootDir: string;
var
  P: string;
begin
  // exe lives in <root>\demos\binary
  P := ExcludeTrailingPathDelimiter(ExeFolder);
  P := ExtractFileDir(P);   // ...\demos
  Result := ExtractFileDir(P); // <root>
end;

function DemoDictDir: string;
var
  D: string;
begin
  D := DemoArgValue('dict');
  if D <> '' then
      Exit(D);
  D := GetEnvironmentVariable('ZCHINESE_DICT');
  if D <> '' then
      Exit(D);
  if FileExists(DemoRootDir + '\dict\lexicon.tsv') then
      Exit(DemoRootDir + '\dict');
  if FileExists(ExeFolder + '\dict\lexicon.tsv') then
      Exit(ExeFolder + '\dict');
  if FileExists(ExtractFileDir(ExeFolder) + '\dict\lexicon.tsv') then
      Exit(ExtractFileDir(ExeFolder) + '\dict');
  Result := DemoRootDir + '\dict';
end;

procedure InitFormLook(AForm: TForm; const Title, SubTitle: string; AWidth, AHeight: Integer);
begin
  AForm.Caption := Title;
  AForm.Width := AWidth;
  AForm.Height := AHeight;
  AForm.Position := poScreenCenter;
  AForm.BorderStyle := bsSizeable;
  AForm.Color := ColorRGB(245, 247, 250);
  AForm.Font.Name := 'Microsoft YaHei';
  AForm.Font.Size := 12;
  AForm.ShowHint := True;
  MakeHeader(AForm, Title, SubTitle);
end;

function MakeHeader(AForm: TForm; const Title, SubTitle: string): TPanel;
var
  P: TPanel;
  L1, L2: TLabel;
begin
  P := TPanel.Create(AForm);
  P.Parent := AForm;
  P.Left := 0;
  P.Top := 0;
  P.Width := AForm.ClientWidth;
  P.Height := 76;
  P.Align := alTop;
  P.Color := ColorRGB(27, 61, 105);
  P.ParentBackground := False;
  P.BevelOuter := bvNone;

  L1 := TLabel.Create(AForm);
  L1.Parent := P;
  L1.Left := 20;
  L1.Top := 10;
  L1.AutoSize := True;
  L1.Caption := Title;
  L1.Font.Name := 'Microsoft YaHei';
  L1.Font.Size := 18;
  L1.Font.Style := [fsBold];
  L1.Font.Color := clWhite;

  L2 := TLabel.Create(AForm);
  L2.Parent := P;
  L2.Left := 20;
  L2.Top := 45;
  L2.AutoSize := True;
  L2.Caption := SubTitle;
  L2.Font.Name := 'Microsoft YaHei';
  L2.Font.Size := 11;
  L2.Font.Color := ColorRGB(208, 224, 242);
  Result := P;
end;

function MakeMemo(AForm: TForm; Left, Top, Width, Height: Integer; ReadOnlyMode: Boolean): TMemo;
begin
  Result := TMemo.Create(AForm);
  Result.Parent := AForm;
  Result.Left := Left;
  Result.Top := Top;
  Result.Width := Width;
  Result.Height := Height;
  Result.Anchors := [akLeft, akTop, akRight, akBottom];
  Result.Font.Name := 'Microsoft YaHei';
  Result.Font.Size := 12;
  Result.ReadOnly := ReadOnlyMode;
  Result.ScrollBars := ssVertical;
  Result.Color := clWhite;
  Result.Font.Color := clBlack;
  Result.WordWrap := True;
  Result.BorderStyle := bsSingle;
end;

function MakeButton(AForm: TForm; Left, Top, Width, Height: Integer; const Caption: string; OnClick: TNotifyEvent): TButton;
begin
  Result := TButton.Create(AForm);
  Result.Parent := AForm;
  Result.Left := Left;
  Result.Top := Top;
  Result.Width := Width;
  Result.Height := Height;
  Result.Anchors := [akLeft, akTop];
  Result.Caption := Caption;
  Result.Font.Name := 'Microsoft YaHei';
  Result.Font.Size := 12;
  Result.OnClick := OnClick;
end;

function MakeLabel(AForm: TForm; Left, Top, Width, Height: Integer; const Caption: string;
  FontSize: Integer = 12; Bold: Boolean = False): TLabel;
var
  Box: TPanel;
begin
  // A direct TLabel child of a form is a graphic control and is not included
  // in the offscreen form capture; placing it in a bevel-less panel makes the
  // caption part of the windowed control tree.
  Box := TPanel.Create(AForm);
  Box.Parent := AForm;
  Box.Left := Left;
  Box.Top := Top;
  Box.Width := Width;
  Box.Height := Height;
  Box.Anchors := [akLeft, akTop];
  Box.Color := AForm.Color;
  Box.ParentBackground := False;
  Box.BevelOuter := bvNone;

  Result := TLabel.Create(AForm);
  Result.Parent := Box;
  Result.Left := 0;
  Result.Top := 0;
  Result.Width := Width;
  Result.Height := Height;
  Result.Anchors := [akLeft, akTop];
  Result.Caption := Caption;
  Result.Font.Name := 'Microsoft YaHei';
  Result.Font.Size := FontSize;
  if Bold then
      Result.Font.Style := [fsBold];
  Result.Transparent := True;
end;

function MakeFooter(AForm: TForm): TLabel;
var
  P: TPanel;
begin
  P := TPanel.Create(AForm);
  P.Parent := AForm;
  P.Align := alBottom;
  P.Height := 34;
  P.Color := ColorRGB(232, 238, 246);
  P.ParentBackground := False;
  P.BevelOuter := bvNone;
  Result := TLabel.Create(AForm);
  Result.Parent := P;
  Result.Align := alClient;
  Result.Layout := tlCenter;
  Result.Left := 12;
  Result.Caption := '就绪';
  Result.Font.Name := 'Microsoft YaHei';
  Result.Font.Size := 11;
  Result.Font.Color := ColorRGB(40, 60, 88);
end;

procedure SetFooter(Label_: TLabel; const Text: string);
begin
  if Label_ <> nil then
      Label_.Caption := Text;
end;

function NewEngine(out ErrMsg: string): TZChineseEngine;
var
  D: string;
begin
  Result := nil;
  ErrMsg := '';
  D := DemoDictDir;
  if not FileExists(IncludeTrailingPathDelimiter(D) + 'lexicon.tsv') then
    begin
      ErrMsg := '未找到词库目录：' + D + '（请确认 dict 目录在程序旁边或通过 --dict= 指定）';
      Exit;
    end;
  Result := TZChineseEngine.Create;
  if not Result.LoadDictionary(D) then
    begin
      ErrMsg := '加载词库失败：' + D;
      FreeAndNil(Result);
    end;
end;

function TokensToWrapped(const Tokens: TZCTokenArray; const Sep: string; MaxChars: Integer): string;
var
  I, CurChars: Integer;
  Part: string;
begin
  Result := '';
  CurChars := 0;
  for I := 0 to Length(Tokens) - 1 do
    begin
      if Tokens[I].Kind = tkWhitespace then
          Continue;
      Part := string(Tokens[I].Text);
      if (CurChars > 0) and (CurChars + ZCUtf8CharCount(Tokens[I].Text) > MaxChars) then
        begin
          Result := Result + #13#10;
          CurChars := 0;
        end;
      if CurChars > 0 then
          Result := Result + Sep;
      Result := Result + Part;
      Inc(CurChars, ZCUtf8CharCount(Tokens[I].Text));
    end;
end;

procedure FinishShow(AForm: TForm);
var
  Shot: string;
begin
  Shot := DemoArgValue('shot');
  if Shot <> '' then
    begin
      Application.ProcessMessages;
      SaveFormPng(AForm, Shot);
      Application.Terminate;
    end;
end;

end.
