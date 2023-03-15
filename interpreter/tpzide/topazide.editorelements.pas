unit TopazIDE.EditorElements;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}Windows,{$endif}
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, Themes,
  DwmApi, UxTheme,
  IpHtml, Ipfilebroker, HTML2TextRender,
  LCLType, LCLProc, LCLIntf, LMessages,
  Topaz.SourceUtils;

type

  { THtmlPreview }

  THtmlPreview = class(TIpHtmlPanel)
  protected
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure Click; override;
  end;

  { TTopazCodeHintWindow }

  TTopazCodeHintWindow = class(THintWindowRendered)
  private
    FCode: TTopazSourceString;
    FHtmlPreview: TIpHtmlPanel;
    FIpHTML: TIpHtml;
    FCounter: Integer;
    FTimer: TTimer;
    FMouseIn: Boolean;
    FShowing: Boolean;

    procedure SetCode(AValue: TTopazSourceString);
    procedure TimerDeactivating(AValue: TObject);
  protected
    procedure WMActivate(var Message: TLMActivate); message LM_ACTIVATE;
    procedure Activate; override;
    procedure SetupSize;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Click; override;
  public
    constructor CreateNew(AOwner: TComponent; Num: Integer=0); override;
    constructor Create(TheOwner: TComponent); override;
    procedure AfterConstruction; override;
    destructor Destroy; override;

    procedure ActivateHint(const AX, AY: integer; const AHint: String);
    procedure DeactivateHint;

    property HtmlPreview: TIpHtmlPanel read FHtmlPreview;
    property Code: TTopazSourceString read FCode write SetCode;
  end;

var
  EditorElementHintWindow: TTopazCodeHintWindow = nil;

implementation

{ THtmlPreview }

procedure THtmlPreview.MouseEnter;
begin
  TTopazCodeHintWindow(Parent).MouseEnter;

  inherited MouseEnter;
end;

procedure THtmlPreview.MouseLeave;
begin
  TTopazCodeHintWindow(Parent).MouseLeave;

  inherited MouseLeave;
end;

procedure THtmlPreview.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  TTopazCodeHintWindow(Parent).MouseMove(Shift, X, Y);

  inherited MouseMove(Shift, X, Y);
end;

procedure THtmlPreview.Click;
begin
  TTopazCodeHintWindow(Parent).Click;

  inherited Click;
end;

{ TTopazCodeHintWindow }

procedure TTopazCodeHintWindow.SetCode(AValue: TTopazSourceString);
var
  s: TStream;
begin
  FCode := AValue;
  FIpHTML := nil;

  s := TStringStream.Create(string(AValue));
  try
    FIpHTML := TIpHtml.Create;
    FIpHTML.LoadFromStream(s);
    FHtmlPreview.SetHtml(FIpHTML);
  finally
    s.Free;
  end;

  //FHtmlPreview.SetHtmlFromFile('D:\lazarus\components\turbopower_ipro\examples\simplepage2.html');
end;

procedure TTopazCodeHintWindow.TimerDeactivating(AValue: TObject);
begin
  if FCounter <= 0 then begin
    FTimer.Enabled := false;

    if FShowing then Show
    else if not FMouseIn and not ClientRect.Contains(ScreenToClient(Mouse.CursorPos)) then Hide;
  end else Dec(FCounter);
end;

procedure TTopazCodeHintWindow.WMActivate(var Message: TLMActivate);
begin
  {$ifdef windows}
  if (Message.Active <> WA_INACTIVE) then
    SendMessage(Self.PopupParent.Handle, WM_NCACTIVATE, WPARAM(True), -1);
  {$endif}

  inherited;
end;

procedure TTopazCodeHintWindow.Activate;
begin
  inherited Activate;

  {$ifdef windows}
  SetWindowLong(Self.Handle, GWL_EXSTYLE, GetWindowLong(Self.Handle, GWL_EXSTYLE) or WS_EX_NOACTIVATE);
  SetWindowTheme(FHtmlPreview.Handle, 'DarkMode_Explorer', nil);
  {$endif}
end;

procedure TTopazCodeHintWindow.SetupSize;
var
  h2t: THTML2TextRenderer;
  w, h: integer;
begin
  FHtmlPreview.InvalidatePreferredSize;

  FHtmlPreview.GetPreferredSize(w, h);

  Width := Min(w, 300);
  Height := Min(h, 500);

  if Left + Width > Monitor.BoundsRect.Width then
    Left := Monitor.BoundsRect.Right - Width;

  if Top + Height > Monitor.BoundsRect.Height then
    Top := Monitor.BoundsRect.Bottom - Height;
end;

procedure TTopazCodeHintWindow.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);

  FMouseIn := true;
  FTimer.Enabled := false;
  FCounter := 3;
end;

procedure TTopazCodeHintWindow.MouseEnter;
begin
  inherited MouseEnter;

  FMouseIn := true;
  FTimer.Enabled := false;
  FCounter := 3;
end;

procedure TTopazCodeHintWindow.MouseLeave;
begin
  inherited MouseLeave;

  FMouseIn := true;
  FTimer.Enabled := false;
  FMouseIn := false;
  FCounter := 3;
  FTimer.Enabled := true;
end;

procedure TTopazCodeHintWindow.Click;
begin
  FMouseIn := true;
  FTimer.Enabled := false;
  FMouseIn := false;
  FCounter := 3;
  FTimer.Enabled := true;

  inherited Click;
end;

constructor TTopazCodeHintWindow.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);

  Visible := false;
  BorderStyle := bsNone;
  FormStyle := fsStayOnTop;
  Color := $00404040;

  FMouseIn := false;
  FCode := '';
end;

constructor TTopazCodeHintWindow.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  Visible := false;
  BorderStyle := bsNone;
  FormStyle := fsStayOnTop;
  Color := $00404040;

  FMouseIn := false;
  FCode := '';
end;

procedure TTopazCodeHintWindow.AfterConstruction;
begin
  inherited AfterConstruction;

  FTimer := TTimer.Create(self);
  FTimer.Enabled := false;
  FTimer.Interval := 200;
  FTimer.OnTimer := @TimerDeactivating;

  FHtmlPreview := THtmlPreview.Create(self);
  FHtmlPreview.Parent := self;
  FHtmlPreview.Align := alClient;
  FHtmlPreview.DataProvider := TIpHtmlDataProvider.Create(self);
  FHtmlPreview.ControlStyle := FHtmlPreview.ControlStyle + [csNoFocus];
  FHtmlPreview.BgColor := $00252525;
  FHtmlPreview.TextColor := clWhite;
  FHtmlPreview.BorderSpacing.Around := 1;
  FHtmlPreview.AllowTextSelect := false;
  FHtmlPreview.UsePaintBuffer := true;
  FHtmlPreview.DefaultFontSize := 10;
  FHtmlPreview.MarginHeight := 5;
  FHtmlPreview.MarginWidth := 5;
  FHtmlPreview.WantTabs := false;
  FHtmlPreview.DefaultTypeFace := 'Segoe UI';

  FIpHTML := nil;
end;

destructor TTopazCodeHintWindow.Destroy;
begin
  inherited Destroy;
end;

procedure TTopazCodeHintWindow.ActivateHint(const AX, AY: integer;
  const AHint: String);
begin
  Code := AHint;
  Left := AX;
  Top := AY;
  SetupSize;

  FMouseIn := false;
  FShowing := false;
  FTimer.Enabled := false;
  FShowing := true;
  FCounter := 3;
  FTimer.Enabled := true;
end;

procedure TTopazCodeHintWindow.DeactivateHint;
begin
  if FMouseIn then exit;

  FShowing := true;
  FTimer.Enabled := false;
  FCounter := 3;
  FShowing := false;
  FTimer.Enabled := true;
end;

end.

