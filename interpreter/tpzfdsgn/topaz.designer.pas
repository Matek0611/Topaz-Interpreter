unit topaz.designer;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, LMessages, LCLType,
  LCLProc, LCLIntf, BGRABitmap, BGRABitmapTypes;

type

  TTopazDesignerFormFrame = class;

  { TTopazDesignerForm }

  TTopazDesignerForm = class(TForm)
  private
    FFrame: TTopazDesignerFormFrame;
  protected
    procedure WndProc(var TheMessage: TLMessage); override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer
      ); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
      override;
  public
    constructor Create(AOwner: TComponent; AParent: TWinControl); reintroduce;

    property Frame: TTopazDesignerFormFrame read FFrame write FFrame;
  end;

  { TTopazDesignerFormFrame }

  TTopazDesignerFormFrame = class(TCustomControl)
  private
    FControl: TControl;
    FLastPos: TPoint;
    FMouseDown: Boolean;

    procedure SetControl(AValue: TControl);
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
      override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
      override;
  public
    constructor Create(AOwner: TComponent); override;

    procedure UpdatePosition;
    function GetFrameWidth: Integer;
    function GetMinFrameSize: Integer;
    function GrabNumber(AX, AY: Integer): Integer;

    property Control: TControl read FControl write SetControl;
  end;

  { TTopazDesignerManager }

  TTopazDesignerManager = class(TComponent)
  private
    FForm: TTopazDesignerForm;
    FFrame: TTopazDesignerFormFrame;
  public
    constructor Create(AOwner: TComponent; AParent: TWinControl); reintroduce;

    property Form: TTopazDesignerForm read FForm;
  end;

const
  TOPAZ_DESIGNER_GRAB_COLOR = TColor($00606060);

implementation

{ TTopazDesignerForm }

procedure TTopazDesignerForm.WndProc(var TheMessage: TLMessage);
begin
  case TheMessage.msg of
    LM_SYSCOMMAND:
      case TheMessage.wParam of
        SC_MOVE, SC_SIZE, SC_MAXIMIZE, SC_KEYMENU: begin
          TheMessage.Result := 0;
          exit;
        end;
      end;
    LM_NCHITTEST: begin
      TheMessage.Result := HTCLIENT;
      exit;
    end;
  end;

  inherited WndProc(TheMessage);
end;

procedure TTopazDesignerForm.Resize;
begin
  inherited Resize;

  if Assigned(FFrame) then
    FFrame.UpdatePosition;
end;

procedure TTopazDesignerForm.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);

  FFrame.MouseMove(Shift, X, Y);
end;

procedure TTopazDesignerForm.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);

  FFrame.MouseDown(Button, Shift, X, Y);
end;

procedure TTopazDesignerForm.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);

  FFrame.MouseUp(Button, Shift, X, Y);
end;

constructor TTopazDesignerForm.Create(AOwner: TComponent; AParent: TWinControl);
begin
  inherited CreateNew(AOwner);

  ParentWindow := AParent.Handle;
end;

{ TTopazDesignerFormFrame }

procedure TTopazDesignerFormFrame.SetControl(AValue: TControl);
begin
  if FControl = AValue then exit;

  FControl := AValue;
  Visible := Assigned(FControl);
  UpdatePosition;
end;

procedure TTopazDesignerFormFrame.Paint;
var
  bmp: TBGRABitmap;
  offset: single;
begin
  inherited Paint;

  offset := GetFrameWidth / 2;

  bmp := TBGRABitmap.Create(Width, Height);
  try
    bmp.PenStyle := psDash;
    bmp.JoinStyle := pjsMiter;
    bmp.RoundRectAntialias(offset, offset, Width - offset - 1, Height - offset - 1, offset / 2, offset / 2, ColorToBGRA(TOPAZ_DESIGNER_GRAB_COLOR), 1, []);

    bmp.PenStyle := psSolid;
    bmp.EllipseAntialias((Width - offset - 1) / 2, Height - 1 - offset, offset - 1, offset - 1, ColorToBGRA(TOPAZ_DESIGNER_GRAB_COLOR), 2, BGRAWhite);
    bmp.EllipseAntialias(Width - 1 - offset, Height - 1 - offset, offset - 1, offset - 1, ColorToBGRA(TOPAZ_DESIGNER_GRAB_COLOR), 2, BGRAWhite);
    bmp.EllipseAntialias(Width - 1 - offset, (Height - 1 - offset) / 2, offset - 1, offset - 1, ColorToBGRA(TOPAZ_DESIGNER_GRAB_COLOR), 2, BGRAWhite);

    bmp.Draw(Canvas, 0, 0, false);
  finally
    bmp.Free;
  end;
end;

procedure TTopazDesignerFormFrame.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  diff, npos: TPoint;
  nrect: TRect;
  gno: integer;
begin
  inherited MouseMove(Shift, X, Y);

  gno := GrabNumber(X, Y);

  case gno of
    0: Cursor := crSizeNS;
    1: Cursor := crSizeNWSE;
    2: Cursor := crSizeWE;
    else Cursor := crDefault;
  end;

  npos := TPoint.Create(X, Y);

  if FMouseDown then begin
    diff.x := npos.x - FLastPos.x;
    diff.y := npos.y - FLastPos.y;

    nrect := FControl.BoundsRect;

    case gno of
      0: nrect.Height := nrect.Height + diff.y;
      1: begin
        nrect.Height := nrect.Height + diff.y;
        nrect.Width := nrect.Width + diff.x;
      end;
      2: nrect.Width := nrect.Width + diff.x;
    end;

    FControl.BoundsRect := nrect;
  end;

  FLastPos := npos;
end;

procedure TTopazDesignerFormFrame.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);

  FMouseDown := true;
  FLastPos := TPoint.Create(X, Y);
end;

procedure TTopazDesignerFormFrame.MouseUp(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);

  Cursor := crDefault;
  FMouseDown := false;
end;

constructor TTopazDesignerFormFrame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  ControlStyle := ControlStyle - [csOpaque];
  DoubleBuffered := true;
  Constraints.MinWidth := GetSystemMetrics(SM_CXSIZE);
  Constraints.MinHeight := GetSystemMetrics(SM_CYSIZE);

  FMouseDown := false;
  FLastPos := TPoint.Zero;
end;

procedure TTopazDesignerFormFrame.UpdatePosition;
var
  r: TRect;
begin
  if not (csDesigning in ComponentState) and Assigned(FControl) then begin
    FControl.Left := GetFrameWidth;
    FControl.Top := GetFrameWidth;

    r := FControl.BoundsRect;
    r.Left := 0;
    r.Top := 0;
    r.Right += GetFrameWidth * 2 + GetSystemMetrics(SM_CXFRAME);
    r.Bottom += GetFrameWidth * 2 + GetSystemMetrics(SM_CYFRAME) + GetSystemMetrics(SM_CYCAPTION);
    BoundsRect := r;

    Parent := FControl.Parent;
    SendToBack;
  end;
end;

function TTopazDesignerFormFrame.GetFrameWidth: Integer;
begin
  Result := Scale96ToForm(10);
end;

function TTopazDesignerFormFrame.GetMinFrameSize: Integer;
begin
  Result := GetFrameWidth * 4;
end;

function TTopazDesignerFormFrame.GrabNumber(AX, AY: Integer): Integer;
begin
  // -1: none, 0: bottom center, 1: right bottom corner, 2: right center
  Result := -1;

  if AY > GetFrameWidth then begin
    if AY >= Height - GetFrameWidth then begin
      if AX >= Width - GetFrameWidth then
        Result := 1
      else if (AX >= (Width - GetFrameWidth) div 2) and (AX <= (Width + GetFrameWidth) div 2) then
        Result := 0;
    end else if (AX >= Width - GetFrameWidth) and (AY >= (Height - GetFrameWidth) div 2) and (AY <= (Height + GetFrameWidth) div 2) then
        Result := 2;
  end;
end;

{ TTopazDesignerManager }

constructor TTopazDesignerManager.Create(AOwner: TComponent;
  AParent: TWinControl);
begin
  inherited Create(AOwner);

  FFrame := TTopazDesignerFormFrame.Create(self);
  FFrame.Parent := AParent;
  FForm := TTopazDesignerForm.Create(self, AParent);
  FForm.Parent := AParent;
  FForm.Show;
  FFrame.Control := FForm;
  FForm.Frame := FFrame;
end;

end.

