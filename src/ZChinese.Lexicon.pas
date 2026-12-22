unit ZChinese.Lexicon;

{
  ZChinese 2.0 - lexicon storage.

  All words live in one UTF-8 byte pool and one open-addressing hash table.
  There are no per-word heap strings and no Generics.Collections dependency,
  so loading 2 million entries stays fast on both FPC and Delphi.

  Kind bits:
    bit 0  general word (with frequency)
    bit 1  modern Chinese name
    bit 2  ancient Chinese name
    bit 3  Japanese name
    bit 4  Western name transliterated into Chinese
    bit 5  Chinese surname (used by the out-of-dictionary name heuristic)
}

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$Q-}
{$R-}
{$ENDIF}

interface

uses
  SysUtils, Classes, ZChinese.Types;

const
  ZCKind_General = 1;
  ZCKind_NameCN = 2;
  ZCKind_NameAncient = 4;
  ZCKind_NameJA = 8;
  ZCKind_NameEN = 16;
  ZCKind_Surname = 32;

type
  TZCLexiconEntry = record
    WordOff: Integer;
    WordLen: Integer;
    CharLen: ShortInt;
    KindMask: Byte;
    Freq: Integer;
    Hash: Cardinal;
  end;

  TZCLexicon = class
  private
    FPool: TMemoryStream;
    FEntries: array of TZCLexiconEntry;
    FHash: array of Integer;      // 0 = empty, otherwise entry index + 1
    FEntryCount: Integer;
    FHashSize: Integer;
    FMaxWordChars: Integer;
    FLoadedFiles: string;
    function HashBytes(P: PAnsiChar; Len: Integer): Cardinal;
    function FindEntry(P: PAnsiChar; Len: Integer): Integer;
    procedure GrowHash(MinCount: Integer);
    procedure InsertWord(P: PAnsiChar; Len, CharLen: Integer; KindBit: Byte; Freq: Integer);
    function LoadWordFile(const FileName: string; KindBit: Byte; HasFreq: Boolean): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function LoadDictionaryDir(const Dir: string): Boolean;
    function LoadLexiconFile(const FileName: string; KindBit: Byte; HasFreq: Boolean): Integer;

    function Lookup(const P: PAnsiChar; Len: Integer;
      out KindMask: Byte; out Freq: Integer; out CharLen: Integer): Boolean; overload;
    function Lookup(const P: PAnsiChar; Len: Integer;
      out KindMask: Byte; out Freq: Integer): Boolean; overload;
    function Contains(const W: TZCString): Boolean;
    function LookupWord(const W: TZCString; out KindMask: Byte; out Freq: Integer): Boolean;
    function IsSurnameAt(const S: TZCString; BytePos: Integer; out SurByteLen, SurCharLen: Integer): Boolean;
    function HasWordStartingAt(const S: TZCString; BytePos, MaxChars: Integer; out CharLen: Integer): Boolean;

    property EntryCount: Integer read FEntryCount;
    property MaxWordChars: Integer read FMaxWordChars;
    property LoadedFiles: string read FLoadedFiles;
  end;

implementation

constructor TZCLexicon.Create;
begin
  inherited Create;
  FPool := TMemoryStream.Create;
end;

destructor TZCLexicon.Destroy;
begin
  FPool.Free;
  inherited Destroy;
end;

procedure TZCLexicon.Clear;
begin
  FPool.Clear;
  SetLength(FEntries, 0);
  SetLength(FHash, 0);
  FEntryCount := 0;
  FHashSize := 0;
  FMaxWordChars := 1;
  FLoadedFiles := '';
end;

function TZCLexicon.HashBytes(P: PAnsiChar; Len: Integer): Cardinal;
var
  I: Integer;
begin
  Result := 2166136261;
  for I := 0 to Len - 1 do
      Result := (Result xor Cardinal(Ord(P[I]))) * 16777619;
end;

function TZCLexicon.FindEntry(P: PAnsiChar; Len: Integer): Integer;
var
  H: Cardinal;
  Idx, Slot: Integer;
  E: TZCLexiconEntry;
begin
  Result := -1;
  if (FHashSize <= 0) or (Len <= 0) then
      Exit;

  H := HashBytes(P, Len);
  Idx := Integer(H and Cardinal(FHashSize - 1));
  while True do
    begin
      Slot := FHash[Idx];
      if Slot = 0 then
          Exit;
      E := FEntries[Slot - 1];
      if (E.Hash = H) and (E.WordLen = Len) then
        if CompareMem(P, PAnsiChar(FPool.Memory) + E.WordOff, Len) then
          begin
            Result := Slot - 1;
            Exit;
          end;
      Idx := (Idx + 1) and (FHashSize - 1);
    end;
end;

procedure TZCLexicon.GrowHash(MinCount: Integer);
var
  NewSize, I, Idx: Integer;
  Mask: Cardinal;
begin
  NewSize := 1024;
  while NewSize < MinCount * 2 do
      NewSize := NewSize * 2;

  SetLength(FHash, NewSize);
  for I := 0 to NewSize - 1 do
      FHash[I] := 0;
  FHashSize := NewSize;

  Mask := Cardinal(FHashSize - 1);
  for I := 0 to FEntryCount - 1 do
    begin
      Idx := Integer(FEntries[I].Hash and Mask);
      while FHash[Idx] <> 0 do
          Idx := (Idx + 1) and Integer(Mask);
      FHash[Idx] := I + 1;
    end;
end;

procedure TZCLexicon.InsertWord(P: PAnsiChar; Len, CharLen: Integer; KindBit: Byte; Freq: Integer);
var
  Idx: Integer;
  E: TZCLexiconEntry;
  Mask: Cardinal;
  Off: Integer;
begin
  if (Len <= 0) or (P = nil) then
      Exit;

  if FHashSize > 0 then
    begin
      Idx := FindEntry(P, Len);
      if Idx >= 0 then
        begin
          FEntries[Idx].KindMask := FEntries[Idx].KindMask or KindBit;
          if Freq > FEntries[Idx].Freq then
              FEntries[Idx].Freq := Freq;
          if CharLen > FEntries[Idx].CharLen then
              FEntries[Idx].CharLen := ShortInt(CharLen);
          Exit;
        end;
    end;

  if (FHashSize = 0) or ((FEntryCount + 1) * 2 > FHashSize) then
      GrowHash(FEntryCount + 1);

  Off := FPool.Size;
  FPool.WriteBuffer(P^, Len);

  E.WordOff := Off;
  E.WordLen := Len;
  E.CharLen := ShortInt(CharLen);
  E.KindMask := KindBit;
  E.Freq := Freq;
  E.Hash := HashBytes(P, Len);

  Idx := FEntryCount;
  if Idx >= Length(FEntries) then
      SetLength(FEntries, Idx + 65536);
  FEntries[Idx] := E;
  Inc(FEntryCount);

  if CharLen > FMaxWordChars then
      FMaxWordChars := CharLen;

  Mask := Cardinal(FHashSize - 1);
  Idx := Integer(E.Hash and Mask);
  while FHash[Idx] <> 0 do
      Idx := (Idx + 1) and Integer(Mask);
  FHash[Idx] := FEntryCount;
end;

function CountUtf8Chars(P: PAnsiChar; Len: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  I := 0;
  while I < Len do
    begin
      if (Ord(P[I]) and $C0) <> $80 then
          Inc(Result);
      Inc(I);
    end;
end;

function TZCLexicon.LoadWordFile(const FileName: string; KindBit: Byte; HasFreq: Boolean): Integer;
var
  FS: TFileStream;
  Data: TZCString;
  I, J, N, LineStart, LineEnd, K, WordLen, Freq, CharLen: Integer;
  WordPtr: PAnsiChar;
begin
  Result := 0;
  if not FileExists(FileName) then
      Exit;

  FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    N := FS.Size;
    SetLength(Data, N);
    if N > 0 then
        FS.ReadBuffer(Data[1], N);
  finally
    FS.Free;
  end;

  // UTF-8 BOM is tolerated
  I := 1;
  if (N >= 3) and (Ord(Data[1]) = $EF) and (Ord(Data[2]) = $BB) and (Ord(Data[3]) = $BF) then
      I := 4;

  while I <= N do
    begin
      J := I;
      while (J <= N) and (Data[J] <> #10) do
          Inc(J);
      LineStart := I;
      LineEnd := J - 1;
      if (LineEnd >= LineStart) and (Data[LineEnd] = #13) then
          Dec(LineEnd);

      if LineEnd >= LineStart then
        begin
          K := LineEnd + 1;
          if HasFreq then
            begin
              K := LineStart;
              while (K <= LineEnd) and (Data[K] <> #9) do
                  Inc(K);
            end;
          WordLen := K - LineStart;
          if WordLen > 0 then
            begin
              Freq := 0;
              if HasFreq and (K <= LineEnd) then
                begin
                  Inc(K);
                  while (K <= LineEnd) and (Data[K] >= '0') and (Data[K] <= '9') do
                    begin
                      Freq := Freq * 10 + Ord(Data[K]) - Ord('0');
                      Inc(K);
                    end;
                end;
              if not HasFreq then
                  Freq := 0;
              WordPtr := PAnsiChar(Data) + (LineStart - 1);
              CharLen := CountUtf8Chars(WordPtr, WordLen);
              InsertWord(WordPtr, WordLen, CharLen, KindBit, Freq);
              Inc(Result);
            end;
        end;

      I := J + 1;
    end;
end;

function TZCLexicon.LoadLexiconFile(const FileName: string; KindBit: Byte; HasFreq: Boolean): Integer;
begin
  Result := LoadWordFile(FileName, KindBit, HasFreq);
end;

function TZCLexicon.LoadDictionaryDir(const Dir: string): Boolean;
var
  Root: string;
  N: Integer;

  procedure AddLog(const Name: string; Count: Integer);
  begin
    if FLoadedFiles <> '' then
        FLoadedFiles := FLoadedFiles + ', ';
    FLoadedFiles := FLoadedFiles + Name + '=' + IntToStr(Count);
  end;

begin
  Clear;
  Root := IncludeTrailingPathDelimiter(Dir);

  N := LoadWordFile(Root + 'lexicon.tsv', ZCKind_General, True);
  AddLog('lexicon', N);

  N := LoadWordFile(Root + 'names_cn.txt', ZCKind_NameCN, False);
  AddLog('names_cn', N);

  N := LoadWordFile(Root + 'names_ancient.txt', ZCKind_NameAncient, False);
  AddLog('names_ancient', N);

  N := LoadWordFile(Root + 'names_ja.txt', ZCKind_NameJA, False);
  AddLog('names_ja', N);

  N := LoadWordFile(Root + 'names_en.txt', ZCKind_NameEN, False);
  AddLog('names_en', N);

  N := LoadWordFile(Root + 'surnames_cn.txt', ZCKind_Surname, False);
  AddLog('surnames', N);

  Result := FEntryCount > 0;
end;

function TZCLexicon.Lookup(const P: PAnsiChar; Len: Integer;
  out KindMask: Byte; out Freq: Integer; out CharLen: Integer): Boolean;
var
  Idx: Integer;
begin
  KindMask := 0;
  Freq := 0;
  CharLen := 0;
  Idx := FindEntry(P, Len);
  if Idx < 0 then
    begin
      Result := False;
      Exit;
    end;
  KindMask := FEntries[Idx].KindMask;
  Freq := FEntries[Idx].Freq;
  CharLen := FEntries[Idx].CharLen;
  Result := True;
end;

function TZCLexicon.Lookup(const P: PAnsiChar; Len: Integer;
  out KindMask: Byte; out Freq: Integer): Boolean;
var
  CL: Integer;
begin
  Result := Lookup(P, Len, KindMask, Freq, CL);
end;

function TZCLexicon.Contains(const W: TZCString): Boolean;
var
  KM: Byte;
  FQ: Integer;
begin
  if Length(W) = 0 then
    begin
      Result := False;
      Exit;
    end;
  Result := Lookup(PAnsiChar(W), Length(W), KM, FQ);
end;

function TZCLexicon.LookupWord(const W: TZCString; out KindMask: Byte; out Freq: Integer): Boolean;
begin
  if Length(W) = 0 then
    begin
      KindMask := 0;
      Freq := 0;
      Result := False;
      Exit;
    end;
  Result := Lookup(PAnsiChar(W), Length(W), KindMask, Freq);
end;

function TZCLexicon.IsSurnameAt(const S: TZCString; BytePos: Integer;
  out SurByteLen, SurCharLen: Integer): Boolean;
var
  L1, L2: Integer;
  CP: Cardinal;
  KM: Byte;
  FQ: Integer;
begin
  Result := False;
  SurByteLen := 0;
  SurCharLen := 0;
  if (BytePos < 0) or (BytePos >= Length(S)) then
      Exit;

  L1 := ZCUtf8DecodeAt(S, BytePos, CP);
  if L1 <= 0 then
      Exit;
  L2 := ZCUtf8DecodeAt(S, BytePos + L1, CP);

  // Compound surnames first, then single-character surnames.
  if L2 > 0 then
    if Lookup(PAnsiChar(S) + BytePos, L1 + L2, KM, FQ) and ((KM and ZCKind_Surname) <> 0) then
      begin
        SurByteLen := L1 + L2;
        SurCharLen := 2;
        Result := True;
        Exit;
      end;

  if Lookup(PAnsiChar(S) + BytePos, L1, KM, FQ) and ((KM and ZCKind_Surname) <> 0) then
    begin
      SurByteLen := L1;
      SurCharLen := 1;
      Result := True;
    end;
end;

function TZCLexicon.HasWordStartingAt(const S: TZCString; BytePos, MaxChars: Integer;
  out CharLen: Integer): Boolean;
var
  I, P, L, FQ: Integer;
  KM: Byte;
  CP: Cardinal;
begin
  Result := False;
  CharLen := 0;
  P := BytePos;
  I := 1;
  while (I <= MaxChars) and (P < Length(S)) do
    begin
      L := ZCUtf8DecodeAt(S, P, CP);
      if L <= 0 then
          Break;
      Inc(P, L);
      if I >= 2 then
        if Lookup(PAnsiChar(S) + BytePos, P - BytePos, KM, FQ) then
          begin
            // Only a general word or name entry counts as a real dictionary word;
            // an entry that is merely a surname is not enough to block the heuristic.
            if (KM and (ZCKind_General or ZCKind_NameCN or ZCKind_NameAncient or
               ZCKind_NameJA or ZCKind_NameEN)) <> 0 then
              begin
                CharLen := I;
                Result := True;
                Exit;
              end;
          end;
      Inc(I);
    end;
end;

end.