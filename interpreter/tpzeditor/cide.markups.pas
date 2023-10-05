unit CIDE.Markups;

{$mode ObjFPC}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Graphics,
  LCLIntf, LCLType, Math,
  Topaz.FastContainers,
  CIDE.TopazHighlighter,
  SynEditHighlighter, SynEditTypes, SynEditStrConst, SynEditMarkup, SynEdit,
  SynEditMiscClasses;

type
   { TTopazHashMapPointFunction }

  TTopazHashMapPointFunction = packed class(specialize TTopazHashMapAbstractFunction<TPoint>)
  public
    class function Hash(AValue: TPoint): UInt32; override;
  end;

  TTopazRainbowBracketInfoList = class(specialize TTopazHashMap<TPoint, Byte, TTopazHashMapPointFunction>);

  { TTopazSynEditMarkupRainbowBrackets }

  TTopazSynEditMarkupRainbowBrackets = class(TSynEditMarkup)
  private
    FNeedInvalidate: Boolean;
    FColors: array[Low(TTopazBracketsLevelColors)..High(TTopazBracketsLevelColors)] of TSynSelectedColor;
    FColorIndex: Byte;
    FList: TTopazRainbowBracketInfoList;
  protected
    procedure DoTopLineChanged(OldTopLine : Integer); override;
    procedure DoLinesInWindoChanged(OldLinesInWindow : Integer); override;
    procedure DoTextChanged(StartLine, EndLine, ACountDiff: Integer); override;
    procedure DoMarkupChanged(AMarkup: TSynSelectedColor); override;
    procedure DoEnabledChanged(Sender: TObject); override;
    procedure DoVisibleChanged(AVisible: Boolean); override;
  public
    constructor Create(ASynEdit: TSynEditBase);
    destructor Destroy; override;

    procedure DecPaintLock; override;
    function GetMarkupAttributeAtRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor; override;
    procedure GetNextMarkupColAfterRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer
      ); override;

    procedure UpdateColors(AHighlighter: TTopazSyntaxHighlighter);
    procedure InvalidateRainbowBrackets;
  end;

implementation

{ TTopazHashMapPointFunction }

class function TTopazHashMapPointFunction.Hash(AValue: TPoint): UInt32;
begin
  Result := AValue.Y + AValue.X;
end;

{ TTopazSynEditMarkupRainbowBrackets }

procedure TTopazSynEditMarkupRainbowBrackets.DoTopLineChanged(
  OldTopLine: Integer);
begin
  inherited DoTopLineChanged(OldTopLine);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoLinesInWindoChanged(
  OldLinesInWindow: Integer);
begin
  inherited DoLinesInWindoChanged(OldLinesInWindow);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoTextChanged(StartLine, EndLine,
  ACountDiff: Integer);
begin
  inherited DoTextChanged(StartLine, EndLine, ACountDiff);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoMarkupChanged(
  AMarkup: TSynSelectedColor);
begin
  inherited DoMarkupChanged(AMarkup);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoEnabledChanged(Sender: TObject);
begin
  inherited DoEnabledChanged(Sender);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoVisibleChanged(AVisible: Boolean
  );
begin
  inherited DoVisibleChanged(AVisible);

  if SynEdit.IsVisible then
    InvalidateRainbowBrackets;
end;

constructor TTopazSynEditMarkupRainbowBrackets.Create(ASynEdit: TSynEditBase);
var
  i: SizeInt;
begin
  inherited Create(ASynEdit);

  for i := Low(FColors) to High(FColors) do
    FColors[i] := TSynSelectedColor.Create('Bracket Color ' + i.ToString);

  FList := TTopazRainbowBracketInfoList.Create();
end;

destructor TTopazSynEditMarkupRainbowBrackets.Destroy;
var
  i: SizeInt;
begin
  FList.Free;

  for i := Low(FColors) to High(FColors) do
    FColors[i].Free;

  inherited Destroy;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DecPaintLock;
begin
  inherited DecPaintLock;

  if (FPaintLock = 0) and FNeedInvalidate then
    InvalidateRainbowBrackets;
end;

function TTopazSynEditMarkupRainbowBrackets.GetMarkupAttributeAtRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor;
var
  id: Byte;
begin
  if FList.FindOnly(TPoint.Create(aRow, aStartCol.Logical), id) then
    Result := FColors[id]
  else
    Result := nil;
end;

procedure TTopazSynEditMarkupRainbowBrackets.GetNextMarkupColAfterRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer);
begin
  if aRow >= SynEdit.Lines.Count then begin
    ANextLog := -1;
  end else begin
    if aStartCol.Logical > SynEdit.Lines[aRow].Length then begin
      ANextLog := 1;
    end else begin
      ANextLog := aStartCol.Logical + 1;
    end;
  end;
end;

procedure TTopazSynEditMarkupRainbowBrackets.UpdateColors(
  AHighlighter: TTopazSyntaxHighlighter);
var
  i: SizeInt;
begin
  if not Assigned(AHighlighter) then exit;

  for i := Low(FColors) to High(FColors) do
    FColors[i].Foreground := AHighlighter.BracketsLevelColors[i];

  if SynEdit.Visible then
    InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.InvalidateRainbowBrackets;
var
  i, j: SizeInt;
  stackp, stackb: specialize TTopazArrayWrapper<TPoint>;
begin
  FNeedInvalidate := True;
  if (not SynEdit.HandleAllocated) or (FPaintLock > 0) or (not SynEdit.IsVisible) then
    exit;
  FNeedInvalidate := False;

  FColorIndex := 0;
  FList.Clear;

  stackp.Reset;
  stackb.Reset;

  for i := SynEdit.TopLine to Min(SynEdit.Lines.Count - 1, SynEdit.TopLine + SynEdit.LinesInWindow - 1) do begin
    for j := 1 to SynEdit.Lines[i-1].Length do begin
      case SynEdit.Lines[i-1][j] of
        '(':
          stackp.Add(TPoint.Create(j, i));
        '[':
          stackb.Add(TPoint.Create(j, i));
        ')':
          if not stackp.Empty then begin
            FList.Insert(stackp.Poll, FColorIndex);
            FList.Insert(TPoint.Create(j, i), FColorIndex);
            FColorIndex := (FColorIndex + 1) mod Length(FColors);
          end;
        ']':
          if not stackb.Empty then begin
            FList.Insert(stackb.Poll, FColorIndex);
            FList.Insert(TPoint.Create(j, i), FColorIndex);
            FColorIndex := (FColorIndex + 1) mod Length(FColors);
          end;
      end;
    end;
  end;
end;

end.

