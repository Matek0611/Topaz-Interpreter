unit CIDE.CodeHints;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, StdCtrls,
  LCLType, LCLProc, LCLIntf, LMessages,
  CIDE.Utils, CIDE.TopazHighlighter,
  Topaz.SourceUtils,
  JvHtControls;

type

  { TTopazCodeHintWindow }

  TTopazCodeHintWindow = class(THintWindow)
  protected
    procedure WMActivate(var Message: TLMActivate); message LM_ACTIVATE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure Activate; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;

    function CalcHintRect(MaxWidth: Integer; const AHint: String; AData: pointer
      ): TRect; override;
  end;

var
  TopazHintWindowHighlighter: TTopazSyntaxHighlighter = nil;

implementation

{ TTopazCodeHintWindow }

procedure TTopazCodeHintWindow.WMActivate(var Message: TLMActivate);
begin
  {$ifdef windows}
  if (Message.Active <> WA_INACTIVE) then
    SendMessage(Application.MainForm.Handle, LM_NCACTIVATE, WPARAM(True), -1);
  {$endif}

  inherited;
end;

procedure TTopazCodeHintWindow.WMNCHitTest(var Message: TLMessage);
begin
  Message.Result := HTCLIENT;
end;

procedure TTopazCodeHintWindow.Activate;
begin
  inherited Activate;

  SetControlDarkMode(self, DarkModeActive);
end;

procedure TTopazCodeHintWindow.KeyDown(var Key: Word; Shift: TShiftState);
var
  old: Word;
begin
  old := Key;

  inherited KeyDown(Key, Shift);

  if old = VK_ESCAPE then
    Hide;
end;

procedure TTopazCodeHintWindow.Paint;
var
  hl: TTopazSyntaxHighlighter absolute TopazHintWindowHighlighter;
  r: TRect;
begin
  if not Assigned(TopazHintWindowHighlighter) then begin
    inherited Paint;
    exit;
  end;

  r := ClientRect;

  Canvas.Font.Name := 'default';
  Canvas.Font.Color := hl.IdentifierAttr.Foreground;
  Canvas.Pen.Color := hl.LinesColor;
  Canvas.Pen.Width := Scale96ToForm(2);
  Canvas.Brush.Color := hl.BgColor;
  Canvas.Rectangle(r);

  r.Inflate(-Scale96ToForm(5), -Scale96ToForm(5));
  ItemHTDrawHL(Canvas, r, [], Caption, -1, -1, DefaultSuperSubScriptRatio);
end;

constructor TTopazCodeHintWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  Visible := false;
  KeyPreview := True;
end;

function TTopazCodeHintWindow.CalcHintRect(MaxWidth: Integer;
  const AHint: String; AData: pointer): TRect;
var
  nwidth, nheight: Integer;
begin
  Result := inherited CalcHintRect(MaxWidth, AHint, AData);

  nwidth := ItemHTWidth(Canvas, Bounds(0, 0, 0, 0), [], AHint, DefaultSuperSubScriptRatio);
  nheight := ItemHTHeight(Canvas, AHint, DefaultSuperSubScriptRatio);

  Result.Width := Min(nwidth + Scale96ToForm(10), MaxWidth);
  Result.Height := nheight + Scale96ToForm(10);
end;

end.
