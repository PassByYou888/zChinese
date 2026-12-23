unit ZCDemo.Shared;

{
  Shared helpers for the ZChinese Lazarus demos.
  Every window is the single form designed in the Lazarus IDE Form Designer
  (ZCDemo.HostForm.lfm); demo units only bind captions and behaviour to the
  existing controls. There is no control creation or layout code here.
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, ZChineseDemo.Kit,
  ZChinese, ZChinese.Types, ZChinese.Segmenter;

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
procedure SetFooter(Label_: TLabel; const Text: string);
function NewEngine(out ErrMsg: string): TZChineseEngine;
procedure FinishShow(AForm: TForm);
function RelativeToRoot(const Path: string): string;
function ColorRGB(R, G, B: Byte): TColor;

implementation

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

function RelativeToRoot(const Path: string): string;
begin
  Result := Path;
  if Pos(DemoRootDir, Result) = 1 then
      Result := '.' + Copy(Result, Length(DemoRootDir) + 1, MaxInt);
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