unit Topaz.Dialogs;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$ifdef Darwin}
  {$modeswitch objectivec1}
  {$linkframework LocalAuthentication}
{$endif}

interface

uses
  Classes, SysUtils, Math, Topaz.UI, CTypes;

type

  TTopazDialogKind = (dkOpenFile, dkSaveFile, dkOpenFolder, dkSaveFolder,
    dkPrint, dkAuthenticate, dkColor, dkTask, dkFont);
  TTopazDialogStrings = array of UnicodeString;

  { TTopazDialogOptions }

  TTopazDialogOptions = record
    Owner: PTopazUIWindow;
    Title, Text, Detail, Path, Filter, DefaultExtension: UnicodeString;
    Multiple, AllowFallback: Boolean;
    Color: TTopazUIColor;
    FontName: UnicodeString;
    FontSize: Double;
    Bold, Italic: Boolean;
    Buttons: TTopazDialogStrings;
    DefaultButton, CancelButton: Integer;
    Copies, FromPage, ToPage: Integer;
    class function Defaults: TTopazDialogOptions; static;
  end;

  { TTopazDialogResult }

  TTopazDialogResult = record
    Accepted: Boolean;
    Paths: TTopazDialogStrings;
    Color: TTopazUIColor;
    FontName: UnicodeString;
    FontSize: Double;
    Bold, Italic: Boolean;
    Button: Integer;
    Printer: UnicodeString;
    Copies, FromPage, ToPage: Integer;
    Status: UnicodeString;
  end;

function TopazShowDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;

implementation

uses
  {$if defined(Windows)}
  Windows, ActiveX, ShlObj, CommDlg, CommCtrl
  {$elseif defined(Darwin)}
  CocoaAll, MacOSAll
  {$else}
  Types
  {$endif};

class function TTopazDialogOptions.Defaults: TTopazDialogOptions;
begin
  Result := Default(TTopazDialogOptions);
  Result.AllowFallback := True;
  Result.Color := $000000FF;
  Result.FontName := 'Arial';
  Result.FontSize := 12;
  Result.Buttons := ['OK', 'Cancel'];
  Result.DefaultButton := 0;
  Result.CancelButton := 1;
  Result.Copies := 1;
  Result.FromPage := 1;
  Result.ToPage := 1;
end;

{$if defined(Windows)}
  {$i inc/topaz.dialogs.windows.inc}
{$elseif defined(Darwin)}
  {$i inc/topaz.dialogs.macos.inc}
{$endif}

function TopazShowDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  I: SizeInt;
begin
  if GetCurrentThreadID <> MainThreadID then
    raise EInvalidOperation.Create('Dialogs must be shown on the main thread.');
  if Assigned(AOptions.Owner) and (AOptions.Owner^.Base.Handle = 0) then
    raise EArgumentException.Create('The dialog owner must be an open window.');
  if AOptions.Multiple and not (AKind in [dkOpenFile, dkOpenFolder]) then
    raise EArgumentException.Create('Multiple is only supported by open dialogs.');
  if AKind = dkTask then begin
    if (Length(AOptions.Buttons) = 0) or (Length(AOptions.Buttons) > 32) then
      raise EArgumentException.Create('Task dialogs require between 1 and 32 buttons.');
    if (AOptions.DefaultButton < 0) or
       (AOptions.DefaultButton >= Length(AOptions.Buttons)) then
      raise EArgumentException.Create('DefaultButton is outside the button list.');
    if (AOptions.CancelButton < -1) or
       (AOptions.CancelButton >= Length(AOptions.Buttons)) then
      raise EArgumentException.Create('CancelButton is outside the button list.');
    for I := 0 to High(AOptions.Buttons) do
      if AOptions.Buttons[I] = '' then
        raise EArgumentException.Create('Task button captions must not be empty.');
  end;
  if (AKind = dkFont) and
     (IsNan(AOptions.FontSize) or IsInfinite(AOptions.FontSize) or
      (AOptions.FontSize <= 0) or (AOptions.FontSize > 1000)) then
    raise EArgumentException.Create('FontSize must be greater than 0 and at most 1000.');
  if (AKind = dkFont) and (Trim(AOptions.FontName) = '') then
    raise EArgumentException.Create('FontName must not be empty.');
  if (AKind = dkSaveFile) and (AOptions.DefaultExtension <> '') then begin
    if AOptions.DefaultExtension[1] = '.' then
      raise EArgumentException.Create('DefaultExtension must not start with a dot.');
    for I := 1 to Length(AOptions.DefaultExtension) do
      if AOptions.DefaultExtension[I] in [#0, '*', '?', ';', '|', '/', '\', ':'] then
        raise EArgumentException.Create('DefaultExtension must be a filename extension.');
  end;
  if (AKind = dkPrint) and
     ((AOptions.Copies < 1) or (AOptions.Copies > 9999) or
      (AOptions.FromPage < 1) or (AOptions.ToPage < AOptions.FromPage) or
      (AOptions.ToPage > 65535)) then
    raise EArgumentException.Create('Invalid copies or page range.');
  if (AKind = dkAuthenticate) and (Trim(AOptions.Text) = '') then
    raise EArgumentException.Create('Authentication requires a nonempty Text reason.');
  {$if defined(Windows) or defined(Darwin)}
  Result := NativeShowDialog(AKind, AOptions);
  if (Result.Status = '') or
     (Result.Accepted <> (Result.Status = 'accepted')) then
    raise EInvalidOperation.Create('Native dialog returned an inconsistent status.');
  if Result.Accepted and (AKind in [dkOpenFile, dkSaveFile, dkOpenFolder, dkSaveFolder]) then begin
    if Length(Result.Paths) = 0 then
      raise EInvalidOperation.Create('Native file dialog returned no selected path.');
    for I := 0 to High(Result.Paths) do
      if Result.Paths[I] = '' then
        raise EInvalidOperation.Create('Native file dialog returned an empty selected path.');
  end;
  if AKind = dkTask then begin
    if (Result.Button < 0) or (Result.Button >= Length(AOptions.Buttons)) then
      raise EInvalidOperation.Create('Native task dialog returned an invalid button.');
    if Result.Accepted <> (Result.Button <> AOptions.CancelButton) then
      raise EInvalidOperation.Create('Native task dialog returned an inconsistent button.');
  end;
  if Result.Accepted and (AKind = dkPrint) and (Result.Printer = '') then
    raise EInvalidOperation.Create('Native print dialog returned no printer.');
  {$else}
  raise ENotSupportedException.Create('Core.Dialogs requires Windows or macOS.');
  {$endif}
end;

end.
