unit ZChineseDemo.Kit;

{
  Shared infrastructure for the NLP demo port (Delphi VCL -> Lazarus/LCL).

  Why a kit: every one of the 501..589 demos needs the same five things and
  nothing more - an evidence log beside the exe, a window capture beside the
  exe, readable colours on light surfaces, a status line that trims long paths
  with an ellipsis instead of clipping a glyph, and the command line switches
  the Delphi original already used (--selftest, --shot=<file>).

  What it deliberately does NOT do: layout.  Every window in this port is
  designed in its own .lfm; this unit only touches colour, metrics and files.
  The Delphi build could lean on Z.NLP.DemoUI, but on FPC that unit compiles to
  an empty stub by design, so the presentation helpers live here instead.

  File policy (identical to the source demos):
    ExeFolder            folder of the running exe, trailing delimiter
    ExeBase              exe name without extension, e.g. _501_NLP_TextLab
    ExeSideFile('x')     <folder>\<base>_x
  Nothing here builds a path from a literal directory, so the exe and the files
  that carry its prefix can be moved anywhere together and still run.
}

{$MODE DELPHI}{$H+}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Grids,
  Graphics, Dialogs, LCLType, LazUTF8;

{ ---------------------------------------------------------------- paths --- }

function ExeFolder: string;
function ExeBase: string;
{ <exe folder>\<exe base>_<suffix> - the only naming rule of this port. }
function ExeSideFile(const Suffix: string): string;

{ ------------------------------------------------------------- evidence --- }
{ Opens <exe>_run.log, truncating it, and writes the boot banner: local time,
  exe path and the NLP data root resolution.  That single banner is what an
  unattended run is diagnosed from when the window never appears. }
procedure EvidenceBegin;
{ Appends one line and lets the OS see it at once; a frozen demo still shows
  how far it got.  The line is prefixed with HH:MM:SS. }
procedure EvidenceNote(const Text: string);
procedure EvidenceFinish;
function EvidencePath: string;

{ --------------------------------------------------------------- image ---- }

{ Captures the whole window.  GetFormImage returns the client area plus the
  border, which is what proves the layout in a review. }
function SaveFormPng(AForm: TCustomForm; const FileName: string): Boolean;
{ Same capture, named by the port's suffix rule: <exe>_<suffix>. }
function SaveFormShot(AForm: TCustomForm; const Suffix: string): Boolean;

{ ------------------------------------------------------------------ ui ---- }

{ Dark ink on every light surface, white ink on the dark header band.  A port
  of the Delphi Z.NLP.DemoUI.MakeReadable walk, limited to LCL classes. }
procedure ApplyReadablePalette(AForm: TCustomForm);
{ Forces a fresh measurement of every auto-sized label.  A label streamed from
  an .lfm can keep a provisional height and clip the ascenders of CJK glyphs;
  flipping AutoSize makes LCL measure it again. }
procedure FixLabelMetrics(AForm: TCustomForm);
{ Long status text (a resolved data path is longer than the panel) is cut at a
  character boundary and closed with an ellipsis; the full text stays in Hint. }
procedure SetStatusText(APanel: TPanel; const Text: string); overload;
{ Same contract for a real TStatusBar, whose text lives in SimpleText. }
procedure SetStatusText(AStatus: TStatusBar; const Text: string); overload;

{ --------------------------------------------------------------- input ---- }

{ Command line helpers, the same contract the Delphi demos use:
    --selftest        run the checks, write artefacts, exit
    --shot=<file>     show the window, capture it, exit }
function ArgValue(const Key: string): string;
function HasArg(const Value: string): Boolean;

function PickOpenFile(AForm: TForm; const Title, Filter: string;
  out FileName: string): Boolean;
function PickFolder(AForm: TForm; const Title: string; out Dir: string): Boolean;

{ ------------------------------------------------------------- evidence2 --- }

{ The acceptance ledger the source demos called TDemoChecks.  Same output
  contract - one "PASS name detail" line per assertion, then CHECKS / TOTAL_FAIL
  / result - so a runner that already reads the Delphi reports keeps working. }
type
  TPortChecks = class
  private
    FLines: TStringList;
    FPass: Integer;
    FFail: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Check(const AName: string; const AOk: Boolean;
      const ADetail: string = '');
    procedure CheckClose(const AName: string; const AActual, AExpected,
      ATol: Double);
    procedure CheckRejected(const AName: string; const AWasAccepted: Boolean;
      const ADetail: string = '');
    function Report: string;
    property PassCount: Integer read FPass;
    property FailCount: Integer read FFail;
  end;

{ ------------------------------------------------------------- wordsets --- }

{ Exact-byte word set, for lookups over UTF-8 Chinese text.

  TStringList is the wrong tool here twice over: with Sorted=True its IndexOf goes
  through AnsiCompareText, which raises EOSError 6 in this LCL build (measured in
  demo 502), and a locale-aware comparison of UTF-8 bytes is not a word comparison
  anyway.  FNV-1a over the bytes plus CompareByte equality is stable regardless of
  the ambient code page and needs no dictionary of the whole corpus. }
type
  TByteWordSet = class
  private
    FBuckets: array of Integer;   // slot index + 1, 0 = empty
    FNext: array of Integer;
    FText: array of string;
    FCount: Integer;
    function Hash_(const S: string): Cardinal;
    procedure Grow;
  public
    constructor Create(const Capacity_: Integer = 4096);
    { Index of the word, or -1. }
    function Find_(const S: string): Integer;
    { True when the word was not in the set yet. }
    function Add_(const S: string): Boolean;
    property Count: Integer read FCount;
  end;

{ Fixed point formatting used by every report in this suite: one shape of
  number, whatever the demo. }
function Num_(const V: Double; const Digits: Integer = 4): string;

{ Two-argument string selector; the RTL's IfThen for strings lives in StrUtils
  but this keeps the call sites short and the dependency list stable. }
function IfThenStr(const Cond: Boolean; const Yes, No: string): string;

function SaveBitmapPng(ABitmap: TBitmap; const FileName: string): Boolean;

{ Routes an unhandled exception to <exe>_error.log and exits non-zero, so a
  crashed demo can never be read as a pass.  The handler object is deliberately
  never freed: it must outlive the message loop. }
procedure InstallCrashLog;

{ Writes a text file as UTF-8 (with BOM).  Every artefact of this port that a
  human opens - CSV, log, report - goes through here so the encoding is one
  decision, not one per demo. }
function SaveUtf8Text(const FileName, Content: string): Boolean;

{ Gives a fixed-geometry form the anchors it should have had from the start.
  These demos were laid out once, at creation, with numbers computed from the
  client size of that moment; dragging the window edge therefore left every
  control where it was and the layout fell apart.  This pass reads the geometry
  that is already there and decides, per control, which edges follow the window:

    - a band that spans the client width keeps its left and right edges pinned
      (akLeft, akTop, akRight);
    - a small control parked at the right edge keeps its top-right corner;
    - a control whose bottom edge is within 60 px of the parent's bottom is pinned on
      all four edges, so a tall column grows and shrinks with the window instead of
      hanging out of it once the frame gets shorter;
    - the single tallest child absorbs the remaining space and carries all four
      edges, which is what makes the middle of a desk window grow with it.

  Only controls whose Align is alNone are touched: an aligned control already
  follows its parent, and setting anchors on it would fight the alignment. }
procedure Anchor_Desk_Layout_(AForm: TCustomForm);

{ Puts the window on the screen before the pipeline loads its tables.

  Loading nlp_data costs 12-25 s on this machine (measured with probe_stage:
  2.4 s for the 840k word frequency table alone), and a demo that loads first
  and shows afterwards sits there as a dead process - no window, no title, the
  user concludes it crashed.  Showing the form first costs nothing and turns
  the wait into a window that fills in a moment later, which is what every
  desktop application does.

  Call it after the controls exist (BuildUI) and before the first heavy call. }
procedure Paint_Before_Load_(AForm: TForm);

implementation

uses
  Math;

{$IFDEF MSWINDOWS}
{ Declared instead of pulling in the Windows unit: that unit also exports TBitmap (the
  BITMAP record), which shadows Graphics.TBitmap for everything below it and breaks every
  bitmap signature in this kit.

  Why the capture talks to the OS at all: LCL's Form.PaintTo sends WM_PRINT with
  PRF_CHECKVISIBLE, and this agent session never has a composited desktop, so the child
  windows count as not visible and are skipped - the picture came out with the labels in
  and every TMemo / TStringGrid / TButton an empty box (measured: 7 KB, flat dark pixel
  profile below the title).

  Why a screen-compatible DC: printing an EDIT control (the widget behind TMemo) into a
  DIB section paints its frame and scrollbars and nothing else - 8 dark pixels across the
  whole word-list band.  A DC made with CreateCompatibleDC takes the text normally. }
function _SendMessage(hwnd: PtrUInt; msg: Cardinal; wp: PtrUInt; lp: PtrUInt): PtrUInt;
  stdcall; external 'user32' name 'SendMessageW';
function _GetDC(hwnd: PtrUInt): PtrUInt; stdcall; external 'user32' name 'GetDC';
function _ReleaseDC(hwnd: PtrUInt; hdc: PtrUInt): Integer; stdcall;
  external 'user32' name 'ReleaseDC';
function _CreateCompatibleDC(dc: PtrUInt): PtrUInt; stdcall;
  external 'gdi32' name 'CreateCompatibleDC';
function _CreateCompatibleBitmap(dc: PtrUInt; w, h: Integer): PtrUInt; stdcall;
  external 'gdi32' name 'CreateCompatibleBitmap';
function _SelectObject(dc, obj: PtrUInt): PtrUInt; stdcall;
  external 'gdi32' name 'SelectObject';
function _DeleteObject(obj: PtrUInt): LongBool; stdcall; external 'gdi32' name 'DeleteObject';
function _DeleteDC(dc: PtrUInt): LongBool; stdcall; external 'gdi32' name 'DeleteDC';
function _PatBlt(dc: PtrUInt; x, y, w, h: Integer; rop: Cardinal): LongBool; stdcall;
  external 'gdi32' name 'PatBlt';
function _BitBlt(dest: PtrUInt; x, y, w, h: Integer; src: PtrUInt; sx, sy: Integer;
  rop: Cardinal): LongBool; stdcall; external 'gdi32' name 'BitBlt';
{$ENDIF}

const
  WM_PRINT_ = $0317;
  WM_PRINTCLIENT_ = $0318;
  PRF_NONCLIENT = $00000002;
  PRF_CLIENT = $00000004;
  PRF_ERASEBKGND = $00000008;
  ROP_WHITENESS = $00FF0062;
  ROP_SRCCOPY = $00CC0020;

{ A DC plus a bitmap it can draw on, both screen compatible.  Caller frees both. }
function Make_Compat_DC_(const AWidth, AHeight: Integer; out ADC, ABitmapObj: PtrUInt): Boolean;
var
  ScreenDC: PtrUInt;
begin
  Result := False;
  ADC := 0;
  ABitmapObj := 0;
  ScreenDC := _GetDC(0);
  if ScreenDC = 0 then
      Exit;
  try
    ADC := _CreateCompatibleDC(ScreenDC);
    if ADC = 0 then
        Exit;
    ABitmapObj := _CreateCompatibleBitmap(ScreenDC, Max(1, AWidth), Max(1, AHeight));
    if ABitmapObj = 0 then
      begin
        _DeleteDC(ADC);
        ADC := 0;
        Exit;
      end;
    _SelectObject(ADC, ABitmapObj);
    Result := True;
  finally
    _ReleaseDC(0, ScreenDC);
  end;
end;

procedure Free_Compat_DC_(var ADC, ABitmapObj: PtrUInt);
begin
  if ABitmapObj <> 0 then
    begin
      _DeleteObject(ABitmapObj);
      ABitmapObj := 0;
    end;
  if ADC <> 0 then
    begin
      _DeleteDC(ADC);
      ADC := 0;
    end;
end;

{ Prints every visible windowed control into the bitmap, one level at a time, each control
  into its own compatible DC and then blitted to its place.  Recursion is done here rather
  than through PRF_CHILDREN: a child printing itself would land at the origin of the DC.

  Graphic controls (TLabel, TShape) need nothing here - their parent's own paint draws
  them, which is why the labels were the only text in the earlier broken captures. }
{ Fallback for the native EDIT control behind TMemo / TEdit.

  Measured on this host: WM_PRINT into a DIB paints frame and scrollbars only; WM_PRINT
  into a screen-compatible DC paints the frame and leaves the client white; the
  widgetset's own PaintTo paints nothing either.  All three were counted pixel by pixel,
  so this is not a guess - an EDIT will not render its text without a visible desktop.

  What is left is to lay the lines out with the control's own font and colours inside the
  control's own rectangle, which reproduces exactly what the reviewer would see for the
  state this port keeps: no soft wrap, scrolled to the top, default colours.  It is a
  picture of the text, not a substitute for the widget, and the comment says so. }
procedure Print_Edit_Text_(AEdit: TCustomEdit; ADC: PtrUInt; AW, AH: Integer);
var
  Tmp: Graphics.TBitmap;
  Bod: TStringList;
  LineH, Y, I: Integer;

  procedure DrawWrapped(const S: string);
  var
    Cur, Ch: string;
    N, K: Integer;
  begin
    if S = '' then
      begin
        Inc(Y, LineH);
        Exit;
      end;
    Cur := '';
    N := UTF8Length(S);
    for K := 1 to N do
      begin
        Ch := UTF8Copy(S, K, 1);
        if (Cur <> '') and (Tmp.Canvas.TextWidth(Cur + Ch) > Tmp.Width - 8) then
          begin
            if Y + LineH > Tmp.Height then
                Exit;
            Tmp.Canvas.TextOut(3, Y, Cur);
            Inc(Y, LineH);
            Cur := '';
          end;
        Cur := Cur + Ch;
      end;
    if Cur <> '' then
      begin
        if Y + LineH > Tmp.Height then
            Exit;
        Tmp.Canvas.TextOut(3, Y, Cur);
        Inc(Y, LineH);
      end;
  end;

begin
  Tmp := Graphics.TBitmap.Create;
  Bod := TStringList.Create;
  try
    Tmp.PixelFormat := pf24bit;
    Tmp.Width := Max(1, AW);
    Tmp.Height := Max(1, AH);
    Tmp.Canvas.Brush.Color := clWhite;
    Tmp.Canvas.FillRect(0, 0, Tmp.Width, Tmp.Height);
    Tmp.Canvas.Font.Assign(AEdit.Font);
    Tmp.Canvas.Brush.Style := bsClear;
    // TCustomEdit has no Lines (that is TMemo), but every edit control has Text
    Bod.Text := AEdit.Text;
    LineH := Abs(Tmp.Canvas.TextHeight('Hg')) + 3;
    Y := 2;
    for I := 0 to Bod.Count - 1 do
      begin
        if Y + LineH > Tmp.Height then
            Break;
        DrawWrapped(Bod[I]);
      end;
    _BitBlt(ADC, 0, 0, Tmp.Width, Tmp.Height, PtrUInt(Tmp.Canvas.Handle), 0, 0, ROP_SRCCOPY);
  finally
    Bod.Free;
    Tmp.Free;
  end;
end;

{ Fills a device context with one colour through a tiny offscreen bitmap; used before
  WM_PRINT so an unpainted area shows the control colour instead of white. }
procedure Fill_Compat_DC_(ADC: PtrUInt; const AWidth, AHeight: Integer; AColor: TColor);
var
  Tmp: Graphics.TBitmap;
begin
  if (ADC = 0) or (AWidth <= 0) or (AHeight <= 0) then
      Exit;
  Tmp := Graphics.TBitmap.Create;
  try
    Tmp.PixelFormat := pf24bit;
    Tmp.Width := AWidth;
    Tmp.Height := AHeight;
    Tmp.Canvas.Brush.Color := ColorToRGB(AColor);
    Tmp.Canvas.FillRect(0, 0, AWidth, AHeight);
    _BitBlt(ADC, 0, 0, AWidth, AHeight, PtrUInt(Tmp.Canvas.Handle), 0, 0, ROP_SRCCOPY);
  finally
    Tmp.Free;
  end;
end;

procedure Paint_Tree_(AControl: TWinControl; ACanvas: TCanvas; Ox, Oy: Integer);
var
  I: Integer;
  C: TControl;
  W: TWinControl;
  Bg: TColor;
  {$IFDEF MSWINDOWS}
  MemDC, BmpObj: PtrUInt;
  {$ENDIF}
begin
  for I := 0 to AControl.ControlCount - 1 do
    begin
      C := AControl.Controls[I];
      if not C.Visible then
          Continue;
      if C is TLabel then
        begin
          { TLabel is a graphic control, so it is not part of the windowed
            control tree painted below. Draw its caption on the offscreen
            canvas so labels streamed from a .lfm show up in the capture. }
          ACanvas.Brush.Style := bsClear;
          ACanvas.Font.Assign(TLabel(C).Font);
          ACanvas.TextOut(Ox + C.Left, Oy + C.Top, TLabel(C).Caption);
          Continue;
        end;
      if not (C is TWinControl) then
          Continue;
      W := TWinControl(C);
      if (W.Width <= 0) or (W.Height <= 0) then
        begin
          Paint_Tree_(W, ACanvas, Ox + C.Left, Oy + C.Top);
          Continue;
        end;
      {$IFDEF MSWINDOWS}
      if Make_Compat_DC_(W.Width, W.Height, MemDC, BmpObj) then
        try
          { paint the control's own colour first: WM_PRINT returns a partially
            painted DC for wide controls on this host, so the unpainted rest would
            otherwise read as white and look like a hole in the layout }
          Bg := W.Color;
          if W is TCustomEdit then
              Bg := clWhite;
          Fill_Compat_DC_(MemDC, W.Width, W.Height, Bg);
          try
            if W is TCustomEdit then
              begin
                _SendMessage(PtrUInt(W.Handle), WM_PRINT_, MemDC,
                  PRF_CLIENT or PRF_NONCLIENT or PRF_ERASEBKGND);
                Print_Edit_Text_(TCustomEdit(W), MemDC, W.Width, W.Height);
              end
            else
                _SendMessage(PtrUInt(W.Handle), WM_PRINT_, MemDC,
                  PRF_CLIENT or PRF_NONCLIENT or PRF_ERASEBKGND);
          except
            // a control that cannot print itself keeps the white background
          end;
          _BitBlt(PtrUInt(ACanvas.Handle), Ox + C.Left, Oy + C.Top, W.Width, W.Height,
            MemDC, 0, 0, ROP_SRCCOPY);
          if W is TCustomEdit then
            begin
              { Print_Edit_Text_ redraws the whole client area, so restore the
                sunken frame that the real memo/edit shows on screen. }
              ACanvas.Brush.Style := bsClear;
              ACanvas.Pen.Color := clGray;
              ACanvas.Rectangle(Ox + C.Left, Oy + C.Top, Ox + C.Left + W.Width,
                Oy + C.Top + W.Height);
            end;
        finally
          Free_Compat_DC_(MemDC, BmpObj);
        end;
      {$ELSE}
      try
        W.PaintTo(ACanvas, Ox + C.Left, Oy + C.Top);
      except
      end;
      {$ENDIF}
      Paint_Tree_(W, ACanvas, Ox + C.Left, Oy + C.Top);
    end;
end;

constructor TByteWordSet.Create(const Capacity_: Integer);
var
  N, I: Integer;
begin
  inherited Create;
  N := 16;
  while N < Capacity_ do
      N := N * 2;
  SetLength(FBuckets, N);
  for I := 0 to N - 1 do
      FBuckets[I] := 0;
  SetLength(FNext, 0);
  SetLength(FText, 0);
  FCount := 0;
end;

function TByteWordSet.Hash_(const S: string): Cardinal;
var
  I: Integer;
begin
  // FNV-1a over the bytes: stable regardless of the ambient code page.
  Result := 2166136261;
  for I := 1 to Length(S) do
      Result := (Result xor Cardinal(Ord(S[I]))) * 16777619;
end;

procedure TByteWordSet.Grow;
var
  NewBuckets: array of Integer;
  N, I, Idx: Integer;
begin
  N := Length(FBuckets) * 2;
  SetLength(NewBuckets, N);
  for I := 0 to N - 1 do
      NewBuckets[I] := 0;
  for I := 0 to FCount - 1 do
    begin
      Idx := Integer(Hash_(FText[I]) and Cardinal(N - 1));
      FNext[I] := NewBuckets[Idx];
      NewBuckets[Idx] := I + 1;
    end;
  FBuckets := NewBuckets;
end;

function TByteWordSet.Find_(const S: string): Integer;
var
  Slot, Idx, L: Integer;
begin
  Result := -1;
  if FCount = 0 then
      Exit;
  L := Length(S);
  Idx := Integer(Hash_(S) and Cardinal(Length(FBuckets) - 1));
  Slot := FBuckets[Idx];
  while Slot <> 0 do
    begin
      if (Length(FText[Slot - 1]) = L) and
         (CompareByte(FText[Slot - 1][1], S[1], L) = 0) then
          Exit(Slot - 1);
      Slot := FNext[Slot - 1];
    end;
end;

function TByteWordSet.Add_(const S: string): Boolean;
var
  Idx: Integer;
begin
  if Find_(S) >= 0 then
      Exit(False);
  if FCount >= Length(FBuckets) then
      Grow;
  Idx := Integer(Hash_(S) and Cardinal(Length(FBuckets) - 1));
  SetLength(FText, FCount + 1);
  SetLength(FNext, FCount + 1);
  FText[FCount] := S;
  FNext[FCount] := FBuckets[Idx];
  FBuckets[Idx] := FCount + 1;
  Inc(FCount);
  Result := True;
end;

const
  CL_DEMO_TEXT = TColor($001A1A1A);
  CL_DEMO_SURFACE = TColor($00FFFFFF);
  CL_DEMO_FIXED = TColor($00E4E4E4);

var
  GLog: TFileStream = nil;
  GLogPath: string = '';

function ExeFolder: string;
begin
  Result := ExtractFileDir(ParamStr(0));
  if Result = '' then
      Result := GetCurrentDir;
  Result := IncludeTrailingPathDelimiter(Result);
end;

function ExeBase: string;
begin
  Result := ChangeFileExt(ExtractFileName(ParamStr(0)), '');
  if Result = '' then
      Result := 'demo';
end;

function ExeSideFile(const Suffix: string): string;
begin
  Result := ExeFolder + ExeBase + '_' + Suffix;
end;

function EvidencePath: string;
begin
  Result := ExeSideFile('run.log');
end;

procedure RawWrite(const S: string);
var
  B: RawByteString;
begin
  if GLog = nil then
      Exit;
  { Measured on this machine: an FPC SystemString already holds UTF-8 bytes for
    Chinese text (a literal 'zhe' came back as E8 BF 99), and UTF8Encode would
    transcode those bytes a second time and destroy them.  So the bytes are
    copied verbatim: no encoding call anywhere on the write path. }
  B := S;
  if Length(B) > 0 then
      GLog.WriteBuffer(B[1], Length(B));
end;

procedure EvidenceBegin;
var
  B: array[0..2] of Byte;
begin
  GLogPath := EvidencePath;
  try
    GLog := TFileStream.Create(GLogPath, fmCreate);
  except
    GLog := nil;
    Exit;
  end;
  { UTF-8 BOM: the log carries Chinese state text, and a reader that has to
    guess the code page guesses CP936 on this machine and shows mojibake. }
  B[0] := $EF; B[1] := $BB; B[2] := $BF;
  GLog.WriteBuffer(B, 3);
  RawWrite(FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) +
    '  boot exe=' + ParamStr(0) + sLineBreak);
  RawWrite('exe_dir=' + ExeFolder + sLineBreak);
end;

procedure EvidenceNote(const Text: string);
begin
  RawWrite(FormatDateTime('hh:nn:ss', Now) + '  ' + Text + sLineBreak);
end;

procedure EvidenceFinish;
begin
  if GLog = nil then
      Exit;
  RawWrite(FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) + '  stop' + sLineBreak);
  FreeAndNil(GLog);
end;

function SaveBitmapPng(ABitmap: TBitmap; const FileName: string): Boolean;
var
  Png: TPortableNetworkGraphic;
begin
  Result := False;
  if (ABitmap = nil) or (FileName = '') then
      Exit;
  try
    Png := TPortableNetworkGraphic.Create;
    try
      { Assign, not SaveToFile on the bitmap: TBitmap would write BMP bytes into
        a file with a .png name. }
      Png.Assign(ABitmap);
      Png.SaveToFile(FileName);
      Result := FileExists(FileName);
    finally
      Png.Free;
    end;
  except
    Result := False;
  end;
end;

function SaveFormPng(AForm: TCustomForm; const FileName: string): Boolean;
var
  { Qualified: the Windows unit also exports a TBitmap (the BITMAP record), and an
    implementation-section unit shadows an interface-section one in this dialect. }
  Bmp: Graphics.TBitmap;
begin
  Result := False;
  if (AForm = nil) or (FileName = '') then
      Exit;
  { Three attempts, each measured, and the failures matter:
      1. GetFormImage inside OnShow: one flat colour, the window was not mapped yet.
      2. AForm.PaintTo: labels yes, every windowed child an empty box.  A 1180x760
         capture of this desk weighed 7 KB with a flat dark pixel profile below the
         title - a picture of an empty form.
      3. PrintWindow and a screen BitBlt at the window rect: both all black on this
         host, because the agent session has no composited desktop to copy from.
    What ships is a background fill plus a recursive offscreen paint of the whole
    control tree (see Paint_All_).  It is pure GDI, so it works with no desktop, and it
    is the only variant that renders the memos and the grid. }
  Bmp := Graphics.TBitmap.Create;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.Width := AForm.Width;
    Bmp.Height := AForm.Height;
    Bmp.Canvas.Brush.Color := AForm.Color;
    Bmp.Canvas.FillRect(0, 0, Bmp.Width, Bmp.Height);
    { Paint only the client control tree: AForm.PaintTo draws the window title
      bar at the top, which would cover the first rows of the .lfm layout. }
    Paint_Tree_(AForm, Bmp.Canvas, 0, 0);
    Result := SaveBitmapPng(Bmp, FileName);
  finally
    Bmp.Free;
  end;
end;

function SaveFormShot(AForm: TCustomForm; const Suffix: string): Boolean;
begin
  Result := SaveFormPng(AForm, ExeSideFile(Suffix));
end;

function ColorLuma(C: TColor): Double;
var
  R, G, B: Byte;
  RGB_: Cardinal;
begin
  { LCL's Graphics unit has Red/Green/Blue; GetRValue and friends are the
    Windows API spelling and are not exported by the widgetset-neutral unit. }
  RGB_ := ColorToRGB(C);
  R := Red(RGB_);
  G := Green(RGB_);
  B := Blue(RGB_);
  Result := (0.299 * R + 0.587 * G + 0.114 * B) / 255;
end;

function IsGrayish(C: TColor): Boolean;
var
  R, G, B: Byte;
  RGB_: Cardinal;
begin
  RGB_ := ColorToRGB(C);
  R := Red(RGB_);
  G := Green(RGB_);
  B := Blue(RGB_);
  Result := (Abs(Integer(R) - Integer(G)) < 12) and
            (Abs(Integer(G) - Integer(B)) < 12);
end;

function ParentBackLuma(C: TControl): Double;
begin
  Result := 1.0;
  if (C = nil) or (C.Parent = nil) then
      Exit;
  if C.Parent is TPanel then
      Result := ColorLuma(TPanel(C.Parent).Color)
  else if C.Parent is TForm then
      Result := ColorLuma(TForm(C.Parent).Color)
  else if C.Parent is TCustomForm then
      Result := ColorLuma(TCustomForm(C.Parent).Color)
  else
      Result := ColorLuma(clBtnFace);
end;

procedure WalkPalette(C: TControl);
var
  I: Integer;
  Ink: TColor;
begin
  if ParentBackLuma(C) < 0.45 then
      Ink := clWhite
  else
      Ink := CL_DEMO_TEXT;

  if C is TLabel then
    begin
      if ParentBackLuma(C) < 0.45 then
        begin
          if ColorLuma(TLabel(C).Font.Color) < 0.55 then
              TLabel(C).Font.Color := clWhite;
        end
      else if IsGrayish(TLabel(C).Font.Color) then
          TLabel(C).Font.Color := Ink;
    end
  else if C is TPanel then
    begin
      if ColorToRGB(TPanel(C).Color) = ColorToRGB(clBtnFace) then
          TPanel(C).Color := TColor($00ECECEC);
      if IsGrayish(TPanel(C).Font.Color) then
          TPanel(C).Font.Color := Ink;
    end
  else if C is TMemo then
    begin
      TMemo(C).Color := CL_DEMO_SURFACE;
      TMemo(C).Font.Color := CL_DEMO_TEXT;
    end
  else if C is TEdit then
    begin
      TEdit(C).Color := CL_DEMO_SURFACE;
      TEdit(C).Font.Color := CL_DEMO_TEXT;
    end
  else if C is TListBox then
    begin
      TListBox(C).Color := CL_DEMO_SURFACE;
      TListBox(C).Font.Color := CL_DEMO_TEXT;
    end
  else if C is TStringGrid then
    begin
      TStringGrid(C).Color := CL_DEMO_SURFACE;
      TStringGrid(C).FixedColor := CL_DEMO_FIXED;
      TStringGrid(C).Font.Color := CL_DEMO_TEXT;
    end
  else if C is TListView then
    begin
      TListView(C).Color := CL_DEMO_SURFACE;
      TListView(C).Font.Color := CL_DEMO_TEXT;
    end
  else if C is TTreeView then
    begin
      TTreeView(C).Color := CL_DEMO_SURFACE;
      TTreeView(C).Font.Color := CL_DEMO_TEXT;
    end;

  if C is TWinControl then
    for I := 0 to TWinControl(C).ControlCount - 1 do
        WalkPalette(TWinControl(C).Controls[I]);
end;

procedure ApplyReadablePalette(AForm: TCustomForm);
var
  I: Integer;
begin
  if AForm = nil then
      Exit;
  AForm.Font.Color := CL_DEMO_TEXT;
  for I := 0 to AForm.ControlCount - 1 do
      WalkPalette(AForm.Controls[I]);
end;

procedure WalkLabels(C: TControl);
var
  I: Integer;
begin
  if C is TLabel then
    begin
      if TLabel(C).AutoSize then
        begin
          TLabel(C).AutoSize := False;
          TLabel(C).AutoSize := True;
        end;
    end;
  if C is TWinControl then
    for I := 0 to TWinControl(C).ControlCount - 1 do
        WalkLabels(TWinControl(C).Controls[I]);
end;

procedure FixLabelMetrics(AForm: TCustomForm);
var
  I: Integer;
begin
  if AForm = nil then
      Exit;
  for I := 0 to AForm.ControlCount - 1 do
      WalkLabels(AForm.Controls[I]);
end;

procedure SetStatusText(APanel: TPanel; const Text: string); overload;
var
  W, P: Integer;
  S: string;
  Bmp: TBitmap;
begin
  if APanel = nil then
      Exit;
  S := Text;
  { 24 px of margin, not 10: the last glyph of a long path otherwise sits on the
    panel border.  Measured on the 501 capture. }
  W := APanel.ClientWidth - 40;
  if W > 60 then
    begin
      Bmp := TBitmap.Create;
      try
        Bmp.Canvas.Font.Assign(APanel.Font);
        if Bmp.Canvas.TextWidth(S) > W then
          begin
            { Trim whole characters, not bytes: these captions hold Chinese
              status text, and deleting one byte of a 3-byte glyph leaves an
              invalid sequence that the font paints as a box. }
            while (Length(S) > 8) and
                  (Bmp.Canvas.TextWidth(S + '…') > W) do
              begin
                P := Length(S);
                Dec(P);
                while (P > 1) and ((Ord(S[P]) and $C0) = $80) do
                    Dec(P);
                Delete(S, P, Length(S) - P + 1);
              end;
            S := S + '…';
          end;
      finally
        Bmp.Free;
      end;
    end;
  APanel.Caption := S;
  APanel.Hint := Text;
end;

{ A TStatusBar keeps its text in SimpleText, not Caption.  Same trimming, so a
  long Chinese status line also ends on whole glyphs. }
procedure SetStatusText(AStatus: TStatusBar; const Text: string); overload;
var
  W, P: Integer;
  S: string;
  Bmp: TBitmap;
begin
  if AStatus = nil then
      Exit;
  S := Text;
  W := AStatus.ClientWidth - 40;
  if W > 60 then
    begin
      Bmp := TBitmap.Create;
      try
        Bmp.Canvas.Font.Assign(AStatus.Font);
        if Bmp.Canvas.TextWidth(S) > W then
          begin
            while (Length(S) > 8) and
                  (Bmp.Canvas.TextWidth(S + '…') > W) do
              begin
                P := Length(S);
                Dec(P);
                while (P > 1) and ((Ord(S[P]) and $C0) = $80) do
                    Dec(P);
                Delete(S, P, Length(S) - P + 1);
              end;
            S := S + '…';
          end;
      finally
        Bmp.Free;
      end;
    end;
  AStatus.SimpleText := S;
  AStatus.Hint := Text;
end;

function ArgValue(const Key: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to ParamCount do
      if Pos(Key, ParamStr(I)) = 1 then
          Exit(Copy(ParamStr(I), Length(Key) + 1, MaxInt));
end;

function HasArg(const Value: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
      if ParamStr(I) = Value then
          Exit(True);
end;

function PickOpenFile(AForm: TForm; const Title, Filter: string;
  out FileName: string): Boolean;
var
  Dlg: TOpenDialog;
begin
  FileName := '';
  Dlg := TOpenDialog.Create(AForm);
  try
    Dlg.Title := Title;
    Dlg.Filter := Filter;
    Result := Dlg.Execute;
    if Result then
        FileName := Dlg.FileName;
  finally
    Dlg.Free;
  end;
end;

function PickFolder(AForm: TForm; const Title: string; out Dir: string): Boolean;
var
  Dlg: TSelectDirectoryDialog;
begin
  Dir := '';
  Dlg := TSelectDirectoryDialog.Create(AForm);
  try
    Dlg.Title := Title;
    Dlg.Options := [ofPathMustExist, ofFileMustExist, ofEnableSizing];
    Result := Dlg.Execute;
    if Result then
        Dir := Dlg.FileName;
  finally
    Dlg.Free;
  end;
end;

function SaveUtf8Text(const FileName, Content: string): Boolean;
var
  Fs: TFileStream;
  B: RawByteString;
  Bom: array[0..2] of Byte;
begin
  Result := False;
  try
    Fs := TFileStream.Create(FileName, fmCreate);
    try
      Bom[0] := $EF; Bom[1] := $BB; Bom[2] := $BF;
      Fs.WriteBuffer(Bom, 3);
      { The caller's text is already UTF-8 bytes (see RawWrite); write them as
        they are.  A text-mode writer here would let the RTL decide the code
        page, which is how a CSV of Chinese turns into mojibake on a CP936 host. }
      B := Content;
      if Length(B) > 0 then
          Fs.WriteBuffer(B[1], Length(B));
      Result := True;
    finally
      Fs.Free;
    end;
    Result := FileExists(FileName);
  except
    Result := False;
  end;
end;

constructor TPortChecks.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TPortChecks.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TPortChecks.Check(const AName: string; const AOk: Boolean;
  const ADetail: string);
var
  Tag: string;
begin
  if AOk then
    begin
      Inc(FPass);
      Tag := 'PASS';
    end
  else
    begin
      Inc(FFail);
      Tag := 'FAIL';
    end;
  FLines.Add(Tag + '  ' + AName + '  ' + ADetail);
end;

procedure TPortChecks.CheckClose(const AName: string; const AActual,
  AExpected, ATol: Double);
begin
  { Tolerance must be positive, otherwise every comparison would pass. }
  if ATol <= 0 then
      Check(AName, False, Format('bad tolerance %.6f', [ATol]))
  else
      Check(AName, Abs(AActual - AExpected) <= ATol,
        Format('actual=%.6f expected=%.6f tol=%.6f', [AActual, AExpected, ATol]));
end;

procedure TPortChecks.CheckRejected(const AName: string;
  const AWasAccepted: Boolean; const ADetail: string);
begin
  Check(AName, not AWasAccepted, ADetail);
end;

function TPortChecks.Report: string;
begin
  Result := FLines.Text + sLineBreak +
    Format('CHECKS=%d PASS=%d FAIL=%d', [FPass + FFail, FPass, FFail]) + sLineBreak +
    'TOTAL_FAIL=' + IntToStr(FFail) + sLineBreak +
    'result=' + IfThenStr(FFail = 0, 'PASS', 'FAIL');
end;

function IfThenStr(const Cond: Boolean; const Yes, No: string): string;
begin
  if Cond then
      Result := Yes
  else
      Result := No;
end;

function Num_(const V: Double; const Digits: Integer): string;
begin
  Result := FormatFloat('0.' + StringOfChar('0', Digits), V);
end;

type
  TCrashGuard = class
    procedure Handle(Sender: TObject; E: Exception);
  end;

procedure TCrashGuard.Handle(Sender: TObject; E: Exception);
begin
  try
    EvidenceNote('EXCEPTION ' + E.ClassName + ': ' + E.Message);
    SaveUtf8Text(ExeSideFile('error.log'),
      'EXCEPTION ' + E.ClassName + sLineBreak + E.Message + sLineBreak);
  except
    { A crash handler that raises would hide the original fault. }
  end;
  Halt(1);
end;

var
  GCrashGuard: TCrashGuard = nil;

procedure InstallCrashLog;
begin
  if GCrashGuard = nil then
      GCrashGuard := TCrashGuard.Create;
  Application.OnException := GCrashGuard.Handle;
end;
{ ---------------------------------------------------------------- anchoring --- }

procedure _Anchor_Children_(AParent: TWinControl; const ADepth: Integer);
var
  I, Tallest, Tallest_H, CW, CH: Integer;
  C: TControl;
begin
  if ADepth > 2 then
      Exit;
  CW := AParent.ClientWidth;
  CH := AParent.ClientHeight;
  if (CW <= 0) or (CH <= 0) then
      Exit;

  { The tallest child is the one that has to absorb the vertical slack, so it is picked first. }
  Tallest := -1;
  Tallest_H := 0;
  for I := 0 to AParent.ControlCount - 1 do
    begin
      C := AParent.Controls[I];
      if (C.Align = alNone) and (C.Visible) and (C.Height > Tallest_H) then
        begin
          Tallest_H := C.Height;
          Tallest := I;
        end;
    end;

  for I := 0 to AParent.ControlCount - 1 do
    begin
      C := AParent.Controls[I];
      if not C.Visible then
          Continue;

      { An aligned control already follows its parent, so it needs no anchors -
        but its children do, and most of these desks hang the whole page inside
        one alClient panel.  Descending into it is the difference between an
        anchored window and a window that still scatters, which is exactly the
        bug this pass exists to remove. }
      if C.Align <> alNone then
        begin
          if (C is TWinControl) and (ADepth < 3) then
              _Anchor_Children_(TWinControl(C), ADepth + 1);
          Continue;
        end;

      if C.Width >= CW - 40 then
        begin
          { A band across the window: both side edges have to follow. }
          if C.Top + C.Height >= CH - 60 then
              C.Anchors := [akLeft, akTop, akRight, akBottom]
          else
              C.Anchors := [akLeft, akTop, akRight];
        end
      else if (C.Left + C.Width >= CW - 40) and (C.Left > CW div 3) then
        begin
          { Something parked in the top-right corner, typically a close button. }
          if C.Top + C.Height >= CH - 60 then
              C.Anchors := [akTop, akRight, akBottom]
          else
              C.Anchors := [akTop, akRight];
        end
      else if (I = Tallest) or (C.Top + C.Height >= CH - 60) then
          C.Anchors := [akLeft, akTop, akRight, akBottom];

      if (C is TWinControl) and (ADepth < 3) then
          _Anchor_Children_(TWinControl(C), ADepth + 1);
    end;
end;

procedure Anchor_Desk_Layout_(AForm: TCustomForm);
begin
  if AForm = nil then
      Exit;
  _Anchor_Children_(AForm, 0);
end;

procedure Paint_Before_Load_(AForm: TForm);
begin
  if AForm = nil then
      Exit;
  { Show alone only queues the paint; Update makes it happen now, before the
    caller blocks the main thread for the length of a table load. }
  AForm.Show;
  AForm.Update;
  Application.ProcessMessages;
end;
initialization

finalization
  { A run killed mid-way must not leave the handle open and lock the log. }
  if GLog <> nil then
      FreeAndNil(GLog);
end.
