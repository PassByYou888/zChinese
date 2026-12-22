unit ZChinese;

{
  ZChinese 2.0 - facade.

  Single purpose: Chinese text segmentation plus personal-name recognition
  (modern Chinese, ancient Chinese, Japanese and transliterated Western
  names).  This is intentionally NOT a general NLP toolkit.

  Typical use:
    var
      E: TZChineseEngine;
      Opt: TZCOptions;
      Tokens: TZCTokenArray;
    begin
      E := TZChineseEngine.Create;
      try
        E.LoadDictionary('dict');
        Opt := ZCDefaultOptions;
        Tokens := E.Segment('张三在东京遇见田中太郎', Opt);
      finally
        E.Free;
      end;
    end;
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$Q-}
{$R-}
{$ENDIF}

interface

uses
  ZChinese.Types, ZChinese.Lexicon, ZChinese.Segmenter;

type
  TZChineseEngine = class
  private
    FLexicon: TZCLexicon;
    FSegmenter: TZCSegmenter;
  public
    constructor Create;
    destructor Destroy; override;
    function LoadDictionary(const Dir: string): Boolean;
    procedure Clear;
    function Segment(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
    function SegmentWords(const Text: TZCString; const Opt: TZCOptions; const Sep: TZCString): TZCString;
    function ExtractNames(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
    property Lexicon: TZCLexicon read FLexicon;
    property Segmenter: TZCSegmenter read FSegmenter;
  end;

implementation

constructor TZChineseEngine.Create;
begin
  inherited Create;
  FLexicon := TZCLexicon.Create;
  FSegmenter := TZCSegmenter.Create(FLexicon);
end;

destructor TZChineseEngine.Destroy;
begin
  FSegmenter.Free;
  FLexicon.Free;
  inherited Destroy;
end;

function TZChineseEngine.LoadDictionary(const Dir: string): Boolean;
begin
  Result := FLexicon.LoadDictionaryDir(Dir);
end;

procedure TZChineseEngine.Clear;
begin
  FLexicon.Clear;
end;

function TZChineseEngine.Segment(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
begin
  Result := FSegmenter.Segment(Text, Opt);
end;

function TZChineseEngine.SegmentWords(const Text: TZCString; const Opt: TZCOptions; const Sep: TZCString): TZCString;
begin
  Result := FSegmenter.SegmentWords(Text, Opt, Sep);
end;

function TZChineseEngine.ExtractNames(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
begin
  Result := FSegmenter.ExtractNames(Text, Opt);
end;

end.