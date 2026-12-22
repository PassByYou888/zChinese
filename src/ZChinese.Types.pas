unit ZChinese.Types;

{
  ZChinese 2.0 - shared types and UTF-8 helpers.

  The public string type is UTF8String on both FPC and Delphi.  All core
  routines walk UTF-8 bytes explicitly, so behaviour does not depend on the
  ambient Windows code page (CP936 / CP1252 / UTF-8 all give the same result).
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$Q-}
{$R-}
{$ENDIF}

interface

type
  TZCString = UTF8String;

  TZCTokenKind = (
    tkWord,          // dictionary word
    tkNameCN,        // modern Chinese personal name
    tkNameAncient,   // ancient Chinese personal name
    tkNameJA,        // Japanese name written in kanji/kana
    tkNameEN,        // Western name transliterated into Chinese
    tkNumber,
    tkLatin,
    tkPunctuation,
    tkWhitespace,
    tkUnknown        // single character not covered by the lexicon
  );

  TZCToken = record
    Text: TZCString;
    StartByte: Integer;   // 0-based byte offset in the source UTF-8 text
    EndByte: Integer;     // exclusive
    Kind: TZCTokenKind;
    Weight: Integer;      // lexicon frequency for tkWord, otherwise 0
    Heuristic: Boolean;   // name proposed by surname rule rather than lexicon
  end;

  TZCTokenArray = array of TZCToken;

  TZCOptions = record
    NameRecognition: Boolean;  // recognise name dictionaries (CN/ancient/JA/EN)
    HeuristicNames: Boolean;   // surname + 1..2 characters fallback
    IncludeWhitespace: Boolean;
  end;

function ZCDefaultOptions: TZCOptions;
function ZCKindName(Kind: TZCTokenKind): TZCString;
function ZCIsNameKind(Kind: TZCTokenKind): Boolean;

function ZCUtf8DecodeAt(const S: TZCString; BytePos: Integer; out CodePoint: Cardinal): Integer;
function ZCUtf8Encode(CodePoint: Cardinal): TZCString;
function ZCUtf8CharCount(const S: TZCString): Integer;
function ZCUtf8CharLenAt(const S: TZCString; BytePos: Integer): Integer;
function ZCUtf8SubString(const S: TZCString; StartByte, EndByte: Integer): TZCString;

function ZCIsHan(CodePoint: Cardinal): Boolean;
function ZCIsKana(CodePoint: Cardinal): Boolean;
function ZCIsWordChar(CodePoint: Cardinal): Boolean;
function ZCIsDigitChar(CodePoint: Cardinal): Boolean;
function ZCIsLatinLetter(CodePoint: Cardinal): Boolean;
function ZCIsWhitespaceChar(CodePoint: Cardinal): Boolean;

implementation

function ZCDefaultOptions: TZCOptions;
begin
  Result.NameRecognition := True;
  Result.HeuristicNames := True;
  Result.IncludeWhitespace := False;
end;

function ZCKindName(Kind: TZCTokenKind): TZCString;
begin
  case Kind of
    tkWord: Result := 'WORD';
    tkNameCN: Result := 'NAME_CN';
    tkNameAncient: Result := 'NAME_ANCIENT';
    tkNameJA: Result := 'NAME_JA';
    tkNameEN: Result := 'NAME_EN';
    tkNumber: Result := 'NUMBER';
    tkLatin: Result := 'LATIN';
    tkPunctuation: Result := 'PUNCT';
    tkWhitespace: Result := 'SPACE';
  else
    Result := 'UNKNOWN';
  end;
end;

function ZCIsNameKind(Kind: TZCTokenKind): Boolean;
begin
  Result := Kind in [tkNameCN, tkNameAncient, tkNameJA, tkNameEN];
end;

function ZCUtf8DecodeAt(const S: TZCString; BytePos: Integer; out CodePoint: Cardinal): Integer;
var
  B0, B1, B2, B3: Byte;
begin
  CodePoint := 0;
  Result := 0;
  if (BytePos < 0) or (BytePos >= Length(S)) then
      Exit;

  B0 := Ord(S[BytePos + 1]);
  if B0 < $80 then
    begin
      CodePoint := B0;
      Result := 1;
      Exit;
    end;

  if (B0 and $E0) = $C0 then
    begin
      if BytePos + 1 >= Length(S) then
          Exit;
      B1 := Ord(S[BytePos + 2]);
      if (B1 and $C0) <> $80 then
          Exit;
      CodePoint := (Cardinal(B0 and $1F) shl 6) or Cardinal(B1 and $3F);
      if CodePoint < $80 then
          CodePoint := $FFFD;
      Result := 2;
      Exit;
    end;

  if (B0 and $F0) = $E0 then
    begin
      if BytePos + 2 >= Length(S) then
          Exit;
      B1 := Ord(S[BytePos + 2]);
      B2 := Ord(S[BytePos + 3]);
      if ((B1 and $C0) <> $80) or ((B2 and $C0) <> $80) then
          Exit;
      CodePoint := (Cardinal(B0 and $0F) shl 12) or
                   (Cardinal(B1 and $3F) shl 6) or
                   Cardinal(B2 and $3F);
      if CodePoint < $800 then
          CodePoint := $FFFD;
      Result := 3;
      Exit;
    end;

  if (B0 and $F8) = $F0 then
    begin
      if BytePos + 3 >= Length(S) then
          Exit;
      B1 := Ord(S[BytePos + 2]);
      B2 := Ord(S[BytePos + 3]);
      B3 := Ord(S[BytePos + 4]);
      if ((B1 and $C0) <> $80) or ((B2 and $C0) <> $80) or ((B3 and $C0) <> $80) then
          Exit;
      CodePoint := (Cardinal(B0 and $07) shl 18) or
                   (Cardinal(B1 and $3F) shl 12) or
                   (Cardinal(B2 and $3F) shl 6) or
                   Cardinal(B3 and $3F);
      if (CodePoint < $10000) or (CodePoint > $10FFFF) then
          CodePoint := $FFFD;
      Result := 4;
      Exit;
    end;

  // invalid lead byte: consume one byte as replacement
  CodePoint := $FFFD;
  Result := 1;
end;

function ZCUtf8Encode(CodePoint: Cardinal): TZCString;
var
  N: Integer;
begin
  if CodePoint < $80 then
    begin
      SetLength(Result, 1);
      Result[1] := AnsiChar(CodePoint);
    end
  else if CodePoint < $800 then
    begin
      SetLength(Result, 2);
      Result[1] := AnsiChar($C0 or (CodePoint shr 6));
      Result[2] := AnsiChar($80 or (CodePoint and $3F));
    end
  else if CodePoint < $10000 then
    begin
      SetLength(Result, 3);
      Result[1] := AnsiChar($E0 or (CodePoint shr 12));
      Result[2] := AnsiChar($80 or ((CodePoint shr 6) and $3F));
      Result[3] := AnsiChar($80 or (CodePoint and $3F));
    end
  else
    begin
      SetLength(Result, 4);
      Result[1] := AnsiChar($F0 or (CodePoint shr 18));
      Result[2] := AnsiChar($80 or ((CodePoint shr 12) and $3F));
      Result[3] := AnsiChar($80 or ((CodePoint shr 6) and $3F));
      Result[4] := AnsiChar($80 or (CodePoint and $3F));
    end;
  N := Length(Result);
  if N < 0 then ;
end;

function ZCUtf8CharLenAt(const S: TZCString; BytePos: Integer): Integer;
var
  CP: Cardinal;
begin
  Result := ZCUtf8DecodeAt(S, BytePos, CP);
  if Result <= 0 then
      Result := 0;
end;

function ZCUtf8CharCount(const S: TZCString): Integer;
var
  I, L: Integer;
  CP: Cardinal;
begin
  Result := 0;
  I := 0;
  while I < Length(S) do
    begin
      L := ZCUtf8DecodeAt(S, I, CP);
      if L <= 0 then
          Break;
      Inc(I, L);
      Inc(Result);
    end;
end;

function ZCUtf8SubString(const S: TZCString; StartByte, EndByte: Integer): TZCString;
begin
  if StartByte < 0 then
      StartByte := 0;
  if EndByte > Length(S) then
      EndByte := Length(S);
  if EndByte <= StartByte then
      Result := ''
  else
      Result := Copy(S, StartByte + 1, EndByte - StartByte);
end;

function ZCIsHan(CodePoint: Cardinal): Boolean;
begin
  Result := ((CodePoint >= $4E00) and (CodePoint <= $9FFF)) or
            ((CodePoint >= $3400) and (CodePoint <= $4DBF)) or
            ((CodePoint >= $F900) and (CodePoint <= $FAFF)) or
            ((CodePoint >= $20000) and (CodePoint <= $2A6DF)) or
            ((CodePoint >= $2A700) and (CodePoint <= $2EBEF));
end;

function ZCIsKana(CodePoint: Cardinal): Boolean;
begin
  Result := ((CodePoint >= $3040) and (CodePoint <= $309F)) or
            ((CodePoint >= $30A0) and (CodePoint <= $30FF)) or
            ((CodePoint >= $31F0) and (CodePoint <= $31FF));
end;

function ZCIsWordChar(CodePoint: Cardinal): Boolean;
begin
  Result := ZCIsHan(CodePoint) or ZCIsKana(CodePoint);
end;

function ZCIsDigitChar(CodePoint: Cardinal): Boolean;
begin
  Result := ((CodePoint >= Ord('0')) and (CodePoint <= Ord('9'))) or
            ((CodePoint >= $FF10) and (CodePoint <= $FF19));
end;

function ZCIsLatinLetter(CodePoint: Cardinal): Boolean;
begin
  Result := ((CodePoint >= Ord('A')) and (CodePoint <= Ord('Z'))) or
            ((CodePoint >= Ord('a')) and (CodePoint <= Ord('z'))) or
            ((CodePoint >= $FF21) and (CodePoint <= $FF3A)) or
            ((CodePoint >= $FF41) and (CodePoint <= $FF5A));
end;

function ZCIsWhitespaceChar(CodePoint: Cardinal): Boolean;
begin
  Result := (CodePoint = 9) or (CodePoint = 10) or (CodePoint = 11) or
            (CodePoint = 12) or (CodePoint = 13) or (CodePoint = 32) or
            (CodePoint = $00A0) or (CodePoint = $3000) or
            (CodePoint = $FEFF);
end;

end.