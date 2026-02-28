
function FileExitEvent(AObject: TObject): Boolean;
begin
  Result := True;
  Application.TUITerminal.Stop;
end;
