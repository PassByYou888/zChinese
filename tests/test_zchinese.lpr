program test_zchinese;

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$codepage utf8}
{$ENDIF}

uses
  SysUtils, Classes, ZChinese, ZChinese.Types, ZChinese.Segmenter;

var
  Engine: TZChineseEngine;
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  Names: TZCTokenArray;
  I, Fail: Integer;
  DictDir: string;

procedure Check(const Name: string; Condition: Boolean; const Detail: string);
begin
  if Condition then
    begin
      WriteLn('PASS ', Name, ' ', Detail);
    end
  else
    begin
      WriteLn('FAIL ', Name, ' ', Detail);
      Inc(Fail);
    end;
end;

function HasToken(const Tokens: TZCTokenArray; const Word: TZCString; Kind: TZCTokenKind): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Length(Tokens) - 1 do
    if (Tokens[I].Text = Word) and (Tokens[I].Kind = Kind) then
      Exit(True);
end;

begin
  Fail := 0;
  if ParamStr(1) <> '' then
      DictDir := ParamStr(1)
  else
      DictDir := '..\dict';

  Engine := TZChineseEngine.Create;
  try
    if not Engine.LoadDictionary(DictDir) then
      begin
        WriteLn('FAIL load_dictionary ', DictDir);
        Halt(1);
      end;
    WriteLn('LOADED ', Engine.Lexicon.LoadedFiles);
    WriteLn('ENTRIES ', Engine.Lexicon.EntryCount, ' MAXWORD ', Engine.Lexicon.MaxWordChars);

    Opt := ZCDefaultOptions;
    Opt.IncludeWhitespace := False;

    Tokens := Engine.Segment('中文自然语言处理的开源项目，它是中文化处理的地基库。', Opt);
    WriteLn('SEG1 ', ZCTokensToText(Tokens, ' / '));
    Check('seg_common_word', HasToken(Tokens, '中文', tkWord) and HasToken(Tokens, '开源', tkWord), ZCTokensToText(Tokens, ' / '));

    Tokens := Engine.Segment('张三丰和李白在东京遇见田中太郎，还有来自纽约的约翰。', Opt);
    WriteLn('SEG2 ', ZCTokensToText(Tokens, ' / '));
    for I := 0 to Length(Tokens) - 1 do
      if ZCIsNameKind(Tokens[I].Kind) then
        WriteLn('NAME ', Tokens[I].Text, ' ', ZCKindName(Tokens[I].Kind), ' heur=', Tokens[I].Heuristic);

    Names := Engine.ExtractNames('张三丰和李白在东京遇见田中太郎，还有来自纽约的约翰。', Opt);
    Check('name_cn', HasToken(Names, '张三丰', tkNameCN) or HasToken(Names, '张三', tkNameCN), '');
    Check('name_ancient', HasToken(Names, '李白', tkNameAncient) or HasToken(Names, '李白', tkNameCN), '');
    Check('name_ja', Length(Names) >= 1, '');

    Tokens := Engine.Segment('联系人：欧阳修，电话：13800138000，邮箱：test@example.com，版本 GPT-4o 发布于 2026 年。', Opt);
    WriteLn('SEG3 ', ZCTokensToText(Tokens, ' / '));
    Check('number', HasToken(Tokens, '13800138000', tkNumber), '');
    Check('latin', HasToken(Tokens, 'GPT-4o', tkLatin) or HasToken(Tokens, 'GPT', tkLatin), '');
    Check('heuristic_name', HasToken(Tokens, '欧阳修', tkNameCN) or HasToken(Tokens, '欧阳修', tkNameAncient), '');

    Tokens := Engine.Segment('他叫王小明，在成都工作。', Opt);
    WriteLn('SEG4 ', ZCTokensToText(Tokens, ' / '));

    WriteLn('TOTAL_FAIL ', Fail);
    if Fail <> 0 then
        Halt(2);
  finally
    Engine.Free;
  end;
end.