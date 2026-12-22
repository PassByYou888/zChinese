unit ZChinese.Segmenter;

{
  ZChinese 2.0 - dictionary segmenter with personal-name recognition.

  Segmentation model:
    * Text is split into runs: whitespace, digits, Latin, punctuation, and
      Han/Kana word runs.
    * Each Han/Kana run is segmented by dynamic programming over the lexicon.
      A word of n characters scores (n - 1) * 1000 + 5 * ln(freq + 1), so
      longer lexical words win, while word frequency breaks ties between
      segmentations of equal character-length (the classic 研究生/研究/生命
      ambiguity).
    * Name entries are scored slightly below ordinary words of the same
      length; a name therefore wins only when no ordinary word covers the
      same span.  An optional surname heuristic proposes 2-3 character names
      for characters absent from the lexicon.

  The segmenter is deliberately single-purpose: tokenisation plus personal
  name tags.  Classification, sentiment, keywords and parsing live in Z-NLP
  and are not part of this unit.
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$Q-}
{$R-}
{$ENDIF}

interface

uses
  SysUtils, Math, ZChinese.Types, ZChinese.Lexicon;

type
  TZCSegmenter = class
  private
    FLex: TZCLexicon;
    procedure AddToken(var Arr: TZCTokenArray; var Count, Cap: Integer;
      const Text: TZCString; StartByte, EndByte: Integer;
      Kind: TZCTokenKind; Weight: Integer; Heuristic: Boolean);
    procedure SegmentRun(const Text: TZCString; RunStart, RunEnd: Integer;
      const Opt: TZCOptions; var Arr: TZCTokenArray; var Count, Cap: Integer);
  public
    constructor Create(ALex: TZCLexicon);
    function Segment(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
    function SegmentWords(const Text: TZCString; const Opt: TZCOptions; const Sep: TZCString): TZCString;
    function ExtractNames(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
    property Lexicon: TZCLexicon read FLex;
  end;

function ZCTokensToText(const Tokens: TZCTokenArray; const Sep: TZCString): TZCString;
function ZCTokensToSpaced(const Tokens: TZCTokenArray): TZCString;
function ZCTokensToTagged(const Tokens: TZCTokenArray): TZCString;
function ZCTokensToTSV(const Tokens: TZCTokenArray): TZCString;

implementation

constructor TZCSegmenter.Create(ALex: TZCLexicon);
begin
  inherited Create;
  FLex := ALex;
end;

procedure TZCSegmenter.AddToken(var Arr: TZCTokenArray; var Count, Cap: Integer;
  const Text: TZCString; StartByte, EndByte: Integer;
  Kind: TZCTokenKind; Weight: Integer; Heuristic: Boolean);
begin
  if Count >= Cap then
    begin
      if Cap < 16 then
          Cap := 32
      else
          Cap := Cap * 2;
      SetLength(Arr, Cap);
    end;
  Arr[Count].Text := ZCUtf8SubString(Text, StartByte, EndByte);
  Arr[Count].StartByte := StartByte;
  Arr[Count].EndByte := EndByte;
  Arr[Count].Kind := Kind;
  Arr[Count].Weight := Weight;
  Arr[Count].Heuristic := Heuristic;
  Inc(Count);
end;

function MaskToNameKind(KM: Byte): TZCTokenKind;
begin
  if (KM and ZCKind_NameCN) <> 0 then
      Result := tkNameCN
  else if (KM and ZCKind_NameAncient) <> 0 then
      Result := tkNameAncient
  else if (KM and ZCKind_NameJA) <> 0 then
      Result := tkNameJA
  else if (KM and ZCKind_NameEN) <> 0 then
      Result := tkNameEN
  else
      Result := tkUnknown;
end;

procedure TZCSegmenter.SegmentRun(const Text: TZCString; RunStart, RunEnd: Integer;
  const Opt: TZCOptions; var Arr: TZCTokenArray; var Count, Cap: Integer);
var
  PosArr: array of Integer;
  CPArr: array of Cardinal;
  Best: array of Double;
  Prev: array of Integer;
  PickKind: array of TZCTokenKind;
  PickWeight: array of Integer;
  PickHeur: array of Boolean;
  M, I, P, L, K: Integer;
  CP: Cardinal;
  Local: TZCTokenArray;
  LocalCount, E, S, SurBytes, SurChars, HitChars: Integer;
  KM: Byte;
  FQ, WordChars: Integer;
  Score: Double;
  Kind: TZCTokenKind;
  IsHeur: Boolean;
  AllHan, FoundWord: Boolean;
  Pointer_: PAnsiChar;
begin
  // 1. Decode the run into code-point boundaries.
  M := 0;
  P := RunStart;
  while P < RunEnd do
    begin
      L := ZCUtf8DecodeAt(Text, P, CP);
      if L <= 0 then
          Break;
      Inc(M);
      P := P + L;
    end;
  if M = 0 then
      Exit;

  SetLength(PosArr, M + 1);
  SetLength(CPArr, M);
  P := RunStart;
  for I := 0 to M - 1 do
    begin
      PosArr[I] := P;
      L := ZCUtf8DecodeAt(Text, P, CP);
      CPArr[I] := CP;
      Inc(P, L);
    end;
  PosArr[M] := RunEnd;

  SetLength(Best, M + 1);
  SetLength(Prev, M + 1);
  SetLength(PickKind, M + 1);
  SetLength(PickWeight, M + 1);
  SetLength(PickHeur, M + 1);
  Best[0] := 0.0;
  Prev[0] := -1;

  // 2. Dynamic programming: best segmentation of prefix 0..E.
  for E := 1 to M do
    begin
      Best[E] := -1.0e15;
      Prev[E] := E - 1;
      PickKind[E] := tkUnknown;
      PickWeight[E] := 0;
      PickHeur[E] := False;

      // Single character baseline (E-1 -> E).
      Pointer_ := PAnsiChar(Text) + PosArr[E - 1];
      L := PosArr[E] - PosArr[E - 1];
      if FLex.Lookup(Pointer_, L, KM, FQ, WordChars) and ((KM and ZCKind_General) <> 0) then
        begin
          Kind := tkWord;
          Score := Ln(FQ + 1) * 5.0;
        end
      else if Opt.NameRecognition and (KM <> 0) and ((KM and ZCKind_General) = 0) and
              ((KM and (ZCKind_NameCN or ZCKind_NameAncient or ZCKind_NameJA or ZCKind_NameEN)) <> 0) then
        begin
          Kind := MaskToNameKind(KM);
          Score := -250.0;
          Best[E] := Score;
          Prev[E] := E - 1;
          PickKind[E] := Kind;
          PickWeight[E] := FQ;
          PickHeur[E] := False;
          Continue;
        end
      else
        begin
          Kind := tkUnknown;
          Score := -20.0;
        end;
      Best[E] := Best[E - 1] + Score;
      Prev[E] := E - 1;
      PickKind[E] := Kind;
      PickWeight[E] := FQ;
      PickHeur[E] := False;

      // Multi-character dictionary candidates.
      L := 2;
      while (L <= FLex.MaxWordChars) and (L <= E) do
        begin
          Pointer_ := PAnsiChar(Text) + PosArr[E - L];
          if FLex.Lookup(Pointer_, PosArr[E] - PosArr[E - L], KM, FQ, WordChars) then
            begin
              // A very common ordinary word that also exists as an ancient-name
              // alias (for example 普通, freq 13540) stays an ordinary word.
              // Modern names and rarer historical names keep their name tag even
              // when they also appear in the general frequency list.
              if Opt.NameRecognition and
                 ((KM and (ZCKind_NameCN or ZCKind_NameAncient or ZCKind_NameJA or ZCKind_NameEN)) <> 0) and
                 (not (((KM and ZCKind_General) <> 0) and
                       ((KM and (ZCKind_NameCN or ZCKind_NameJA or ZCKind_NameEN)) = 0) and
                       (FQ >= 3000))) then
                begin
                  Kind := MaskToNameKind(KM);
                  if (KM and ZCKind_General) <> 0 then
                      Score := (L - 1) * 1000.0 + L * L * 10.0 + Ln(FQ + 1) * 5.0
                  else
                      Score := (L - 1) * 1000.0 + L * L * 10.0 - 300.0 + Ln(FQ + 1) * 5.0;
                  if Best[E - L] + Score > Best[E] then
                    begin
                      Best[E] := Best[E - L] + Score;
                      Prev[E] := E - L;
                      PickKind[E] := Kind;
                      PickWeight[E] := FQ;
                      PickHeur[E] := False;
                    end;
                end
              else if (KM and ZCKind_General) <> 0 then
                begin
                  Kind := tkWord;
                  Score := (L - 1) * 1000.0 + L * L * 10.0 + Ln(FQ + 1) * 5.0;
                  IsHeur := False;
                  if Best[E - L] + Score > Best[E] then
                    begin
                      Best[E] := Best[E - L] + Score;
                      Prev[E] := E - L;
                      PickKind[E] := Kind;
                      PickWeight[E] := FQ;
                      PickHeur[E] := False;
                    end;
                end;
            end;
          Inc(L);
        end;

      // Surname + 1..2 characters fallback for out-of-lexicon names.
      if Opt.NameRecognition and Opt.HeuristicNames then
        begin
          for L := 2 to 3 do
            begin
              if E - L < 0 then
                  Continue;
              S := E - L;
              AllHan := True;
              for K := S to E - 1 do
                if not ZCIsHan(CPArr[K]) then
                  begin
                    AllHan := False;
                    Break;
                  end;
              if not AllHan then
                  Continue;
              if not FLex.IsSurnameAt(Text, PosArr[S], SurBytes, SurChars) then
                  Continue;
              if SurChars >= L then
                  Continue;
              if FLex.HasWordStartingAt(Text, PosArr[S], 4, HitChars) then
                  Continue;
              // Do not swallow an ordinary word / name that starts at the
              // second character (e.g. 和姓名, 和纽约).
              if (L >= 3) and FLex.HasWordStartingAt(Text, PosArr[S + 1], 4, HitChars) then
                  Continue;
              // Do not swallow a known name that starts one character later
              // (e.g. surname-like 和 + name 李白 must not become 和李白).
              if FLex.Lookup(PAnsiChar(Text) + PosArr[S + 1], PosArr[E] - PosArr[S + 1], KM, FQ) and
                 ((KM and (ZCKind_NameCN or ZCKind_NameAncient or ZCKind_NameJA or ZCKind_NameEN)) <> 0) then
                  Continue;
              Score := (L - 1) * 1000.0 + L * L * 10.0 - 500.0;
              if Best[S] + Score > Best[E] then
                begin
                  Best[E] := Best[S] + Score;
                  Prev[E] := S;
                  PickKind[E] := tkNameCN;
                  PickWeight[E] := 0;
                  PickHeur[E] := True;
                end;
            end;
        end;
    end;

  // 3. Backtrack and emit segments in source order.
  Local := nil;
  LocalCount := 0;
  SetLength(Local, M);
  E := M;
  while E > 0 do
    begin
      S := Prev[E];
      if S < 0 then
          S := E - 1;
      Local[LocalCount].Text := '';
      Local[LocalCount].StartByte := PosArr[S];
      Local[LocalCount].EndByte := PosArr[E];
      Local[LocalCount].Kind := PickKind[E];
      Local[LocalCount].Weight := PickWeight[E];
      Local[LocalCount].Heuristic := PickHeur[E];
      Inc(LocalCount);
      E := S;
    end;
  for I := LocalCount - 1 downto 0 do
    begin
      AddToken(Arr, Count, Cap, Text, Local[I].StartByte, Local[I].EndByte,
        Local[I].Kind, Local[I].Weight, Local[I].Heuristic);
    end;
end;

function TZCSegmenter.Segment(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
var
  I, J, L, Cap, Count: Integer;
  CP: Cardinal;
  StartPos, LastPos: Integer;
  Kind: TZCTokenKind;
  LengthBytes: Integer;
  NextCP: Cardinal;
  NextLen: Integer;
  IsRun: Boolean;
  Found: Boolean;

  procedure Emit(AStart, AEnd: Integer; AKind: TZCTokenKind);
  begin
    if Count >= Cap then
      begin
        if Cap < 64 then
            Cap := 128
        else
            Cap := Cap * 2;
        SetLength(Result, Cap);
      end;
    Result[Count].Text := ZCUtf8SubString(Text, AStart, AEnd);
    Result[Count].StartByte := AStart;
    Result[Count].EndByte := AEnd;
    Result[Count].Kind := AKind;
    Result[Count].Weight := 0;
    Result[Count].Heuristic := False;
    Inc(Count);
  end;

begin
  Result := nil;
  Count := 0;
  Cap := 0;
  I := 0;
  while I < Length(Text) do
    begin
      L := ZCUtf8DecodeAt(Text, I, CP);
      if L <= 0 then
          Break;

      if ZCIsWhitespaceChar(CP) then
        begin
          J := I + L;
          while J < Length(Text) do
            begin
              NextLen := ZCUtf8DecodeAt(Text, J, NextCP);
              if (NextLen <= 0) or not ZCIsWhitespaceChar(NextCP) then
                  Break;
              Inc(J, NextLen);
            end;
          if Opt.IncludeWhitespace then
              Emit(I, J, tkWhitespace);
          I := J;
        end
      else if ZCIsDigitChar(CP) then
        begin
          J := I + L;
          while J < Length(Text) do
            begin
              NextLen := ZCUtf8DecodeAt(Text, J, NextCP);
              if NextLen <= 0 then
                  Break;
              if not (ZCIsDigitChar(NextCP) or (NextCP = Ord('.')) or (NextCP = Ord(',')) or
                      (NextCP = Ord('%')) or (NextCP = Ord('-')) or (NextCP = Ord('+'))) then
                  Break;
              Inc(J, NextLen);
            end;
          Emit(I, J, tkNumber);
          I := J;
        end
      else if ZCIsLatinLetter(CP) then
        begin
          J := I + L;
          while J < Length(Text) do
            begin
              NextLen := ZCUtf8DecodeAt(Text, J, NextCP);
              if NextLen <= 0 then
                  Break;
              if not (ZCIsLatinLetter(NextCP) or ZCIsDigitChar(NextCP) or
                      (NextCP = Ord('_')) or (NextCP = Ord('-')) or (NextCP = 39)) then
                  Break;
              Inc(J, NextLen);
            end;
          Emit(I, J, tkLatin);
          I := J;
        end
      else if ZCIsWordChar(CP) then
        begin
          J := I + L;
          while J < Length(Text) do
            begin
              NextLen := ZCUtf8DecodeAt(Text, J, NextCP);
              if (NextLen <= 0) or not ZCIsWordChar(NextCP) then
                  Break;
              Inc(J, NextLen);
            end;
          SegmentRun(Text, I, J, Opt, Result, Count, Cap);
          I := J;
        end
      else
        begin
          Emit(I, I + L, tkPunctuation);
          I := I + L;
        end;
    end;
  if Result <> nil then
      SetLength(Result, Count);
end;

function TZCSegmenter.SegmentWords(const Text: TZCString; const Opt: TZCOptions; const Sep: TZCString): TZCString;
var
  Tokens: TZCTokenArray;
begin
  Tokens := Segment(Text, Opt);
  Result := ZCTokensToText(Tokens, Sep);
end;

function TZCSegmenter.ExtractNames(const Text: TZCString; const Opt: TZCOptions): TZCTokenArray;
var
  Tokens: TZCTokenArray;
  LocalOpt: TZCOptions;
  I, N: Integer;
begin
  LocalOpt := Opt;
  LocalOpt.NameRecognition := True;
  Tokens := Segment(Text, LocalOpt);
  Result := nil;
  N := 0;
  SetLength(Result, Length(Tokens));
  for I := 0 to Length(Tokens) - 1 do
    if ZCIsNameKind(Tokens[I].Kind) then
      begin
        Result[N] := Tokens[I];
        Inc(N);
      end;
  SetLength(Result, N);
end;

function ZCTokensToText(const Tokens: TZCTokenArray; const Sep: TZCString): TZCString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Length(Tokens) - 1 do
    begin
      if Tokens[I].Kind = tkWhitespace then
          Continue;
      if Result <> '' then
          Result := Result + Sep;
      Result := Result + Tokens[I].Text;
    end;
end;

function ZCTokensToSpaced(const Tokens: TZCTokenArray): TZCString;
begin
  Result := ZCTokensToText(Tokens, ' ');
end;

function ZCTokensToTagged(const Tokens: TZCTokenArray): TZCString;
var
  I: Integer;
  Line: TZCString;
begin
  Result := '';
  for I := 0 to Length(Tokens) - 1 do
    begin
      Line := Tokens[I].Text + #9 + ZCKindName(Tokens[I].Kind);
      if Tokens[I].Heuristic then
          Line := Line + #9 + 'HEURISTIC';
      if Tokens[I].Weight > 0 then
          Line := Line + #9 + IntToStr(Tokens[I].Weight);
      Result := Result + Line + #13#10;
    end;
end;

function ZCTokensToTSV(const Tokens: TZCTokenArray): TZCString;
var
  I: Integer;
begin
  Result := 'start'#9'end'#9'kind'#9'weight'#9'heuristic'#9'text'#13#10;
  for I := 0 to Length(Tokens) - 1 do
    begin
      Result := Result + IntToStr(Tokens[I].StartByte) + #9 +
        IntToStr(Tokens[I].EndByte) + #9 +
        ZCKindName(Tokens[I].Kind) + #9 +
        IntToStr(Tokens[I].Weight) + #9 +
        IntToStr(Ord(Tokens[I].Heuristic)) + #9 +
        Tokens[I].Text + #13#10;
    end;
end;

end.
