{ Files }

function ActionFileNewModule(AObject: TObject): Boolean;
begin
  Result := True;
  TTUIMultiScriptEditor(Application.TUISourceWnd.Children[0]).AddScript('New', '');
end;

function ActionFileExit(AObject: TObject): Boolean;
begin
  Result := True;
  Application.TUITerminal.Stop;
end;

{ Object Actions }

type

  { TTUIActions }

  TTUIActions = packed class
  public
    procedure FileNewModule(AObject: TObject);
  end;

var
  TUIActions: TTUIActions;

procedure TTUIActions.FileNewModule(AObject: TObject);
begin
  ActionFileNewModule(AObject);
end;

