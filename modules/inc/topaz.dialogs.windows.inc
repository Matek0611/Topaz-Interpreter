{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$PUSH}
{$INTERFACES COM}
{$PACKRECORDS C}

type

  { TTopazFilterSpec }

  TTopazFilterSpec = record
    Name, Pattern: UnicodeString;
  end;
  TTopazFilterSpecArray = array of TTopazFilterSpec;
  PTopazComDlgFilterSpec = ^TTopazComDlgFilterSpec;

  { TTopazComDlgFilterSpec }

  TTopazComDlgFilterSpec = record
    pszName: PWideChar;
    pszSpec: PWideChar;
  end;

  ITopazShellItem = interface(IUnknown)
    ['{43826D1E-E718-42EE-BC55-A1E261C37BFE}']
    function BindToHandler(pbc: Pointer; const bhid: TGUID; const riid: TGUID;
      out ppv: Pointer): HRESULT; stdcall;
    function GetParent(out ppsi: ITopazShellItem): HRESULT; stdcall;
    function GetDisplayName(sigdnName: LongWord; out ppszName: PWideChar): HRESULT; stdcall;
    function GetAttributes(sfgaoMask: LongWord; out psfgaoAttribs: LongWord): HRESULT; stdcall;
    function Compare(psi: ITopazShellItem; hint: LongWord;
      out piOrder: Integer): HRESULT; stdcall;
  end;

  ITopazShellItemArray = interface(IUnknown)
    ['{B63EA76D-1F85-456F-A19C-48159EFA858B}']
    function BindToHandler(pbc: Pointer; const bhid: TGUID; const riid: TGUID;
      out ppv: Pointer): HRESULT; stdcall;
    function GetPropertyStore(flags: LongWord; const riid: TGUID;
      out ppv: Pointer): HRESULT; stdcall;
    function GetPropertyDescriptionList(const keyType: TGUID;
      const riid: TGUID; out ppv: Pointer): HRESULT; stdcall;
    function GetAttributes(flags: LongWord; sfgaoMask: LongWord;
      out psfgaoAttribs: LongWord): HRESULT; stdcall;
    function GetCount(out pdwNumItems: LongWord): HRESULT; stdcall;
    function GetItemAt(dwIndex: LongWord; out ppsi: ITopazShellItem): HRESULT; stdcall;
    function EnumItems(out ppenumShellItems: Pointer): HRESULT; stdcall;
  end;

  ITopazFileDialog = interface(IUnknown)
    ['{42F85136-DB7E-439C-85F1-E4075D135FC8}']
    function Show(hwndOwner: HWND): HRESULT; stdcall;
    function SetFileTypes(cFileTypes: LongWord;
      rgFilterSpec: PTopazComDlgFilterSpec): HRESULT; stdcall;
    function SetFileTypeIndex(iFileType: LongWord): HRESULT; stdcall;
    function GetFileTypeIndex(out piFileType: LongWord): HRESULT; stdcall;
    function Advise(pfdo: Pointer; out pdwCookie: LongWord): HRESULT; stdcall;
    function Unadvise(dwCookie: LongWord): HRESULT; stdcall;
    function SetOptions(fos: LongWord): HRESULT; stdcall;
    function GetOptions(out pfos: LongWord): HRESULT; stdcall;
    function SetDefaultFolder(psi: ITopazShellItem): HRESULT; stdcall;
    function SetFolder(psi: ITopazShellItem): HRESULT; stdcall;
    function GetFolder(out ppsi: ITopazShellItem): HRESULT; stdcall;
    function GetCurrentSelection(out ppsi: ITopazShellItem): HRESULT; stdcall;
    function SetFileName(pszName: PWideChar): HRESULT; stdcall;
    function GetFileName(out pszName: PWideChar): HRESULT; stdcall;
    function SetTitle(pszTitle: PWideChar): HRESULT; stdcall;
    function SetOkButtonLabel(pszText: PWideChar): HRESULT; stdcall;
    function SetFileNameLabel(pszLabel: PWideChar): HRESULT; stdcall;
    function GetResult(out ppsi: ITopazShellItem): HRESULT; stdcall;
    function AddPlace(psi: ITopazShellItem; alignment: LongWord): HRESULT; stdcall;
    function SetDefaultExtension(pszDefaultExtension: PWideChar): HRESULT; stdcall;
    function Close(hr: HRESULT): HRESULT; stdcall;
    function SetClientGuid(const guid: TGUID): HRESULT; stdcall;
    function ClearClientData: HRESULT; stdcall;
    function SetFilter(pFilter: Pointer): HRESULT; stdcall;
  end;

  ITopazFileOpenDialog = interface(ITopazFileDialog)
    ['{D57C7288-D4AD-4768-BE02-9D969532D960}']
    function GetResults(out ppenum: ITopazShellItemArray): HRESULT; stdcall;
    function GetSelectedItems(out ppsai: ITopazShellItemArray): HRESULT; stdcall;
  end;

  ITopazFileSaveDialog = interface(ITopazFileDialog)
    ['{84BCCD23-5FDE-4CDB-AEA4-AF64B83D78AB}']
    function SetSaveAsItem(psi: ITopazShellItem): HRESULT; stdcall;
    function SetProperties(pStore: Pointer): HRESULT; stdcall;
    function SetCollectedProperties(pList: Pointer; fAppendDefault: LongBool): HRESULT; stdcall;
    function GetProperties(out ppStore: Pointer): HRESULT; stdcall;
    function ApplyProperties(psi: ITopazShellItem; pStore: Pointer;
      hwnd: HWND; pfProgressSink: Pointer): HRESULT; stdcall;
  end;

  { TTopazLogFontW }

  TTopazLogFontW = record
    lfHeight, lfWidth, lfEscapement, lfOrientation, lfWeight: LongInt;
    lfItalic, lfUnderline, lfStrikeOut, lfCharSet, lfOutPrecision,
      lfClipPrecision, lfQuality, lfPitchAndFamily: Byte;
    lfFaceName: array[0..31] of WideChar;
  end;
  PTopazLogFontW = ^TTopazLogFontW;

  { TTopazChooseColorW }

  TTopazChooseColorW = record
    lStructSize: LongWord;
    hwndOwner: HWND;
    hInstance: HINST;
    rgbResult: LongWord;
    lpCustColors: Pointer;
    Flags: LongWord;
    lCustData: LPARAM;
    lpfnHook: Pointer;
    lpTemplateName: PWideChar;
  end;

  { TTopazChooseFontW }

  TTopazChooseFontW = record
    lStructSize: LongWord;
    hwndOwner: HWND;
    hDC: HDC;
    lpLogFont: PTopazLogFontW;
    iPointSize: LongInt;
    Flags: LongWord;
    rgbColors: LongWord;
    lCustData: LPARAM;
    lpfnHook: Pointer;
    lpTemplateName: PWideChar;
    hInstance: HINST;
    lpszStyle: PWideChar;
    nFontType: Word;
    nSizeMin, nSizeMax: LongInt;
  end;

  { TTopazPrintDlgW }

  TTopazPrintDlgW = record
    lStructSize: LongWord;
    hwndOwner: HWND;
    hDevMode, hDevNames: HGLOBAL;
    hDC: HDC;
    Flags: LongWord;
    nFromPage, nToPage, nMinPage, nMaxPage, nCopies: Word;
    hInstance: HINST;
    lCustData: LPARAM;
    lpfnPrintHook, lpfnSetupHook: Pointer;
    lpPrintTemplateName, lpSetupTemplateName: PWideChar;
    hPrintTemplate, hSetupTemplate: THandle;
  end;
  PTopazDevNames = ^TTopazDevNames;

  { TTopazDevNames }

  TTopazDevNames = packed record
    wDriverOffset, wDeviceOffset, wOutputOffset, wDefault: Word;
  end;

  TTopazTaskDialogButton = CommCtrl.TTASKDIALOG_BUTTON;
  PTopazTaskDialogButton = ^TTopazTaskDialogButton;
  TTopazTaskDialogConfig = CommCtrl.TTASKDIALOGCONFIG;
  PTopazTaskDialogConfig = ^TTopazTaskDialogConfig;
  TTopazTaskDialogIndirect = function(pTaskConfig: PTopazTaskDialogConfig;
    pnButton, pnRadioButton: PInteger; pfVerificationFlagChecked: PBOOL): HRESULT; stdcall;

  ITopazInspectable = interface(IUnknown)
    ['{AF86E2E0-B12D-4C6A-9C5A-D7AA65101E90}']
    function GetIids(out iidCount: LongWord; out iids: Pointer): HRESULT; stdcall;
    function GetRuntimeClassName(out className: Pointer): HRESULT; stdcall;
    function GetTrustLevel(out trustLevel: Integer): HRESULT; stdcall;
  end;

  ITopazAsyncInfo = interface(ITopazInspectable)
    ['{00000036-0000-0000-C000-000000000046}']
    function get_Id(out id: LongWord): HRESULT; stdcall;
    function get_Status(out status: Integer): HRESULT; stdcall;
    function get_ErrorCode(out errorCode: HRESULT): HRESULT; stdcall;
    function Cancel: HRESULT; stdcall;
    function Close: HRESULT; stdcall;
  end;

  ITopazAsyncIntOperation = interface(ITopazInspectable)
    ['{A9B6D6F4-8B57-4D32-8F8A-42E58A7CF1B2}']
    function put_Completed(handler: Pointer): HRESULT; stdcall;
    function get_Completed(out handler: Pointer): HRESULT; stdcall;
    function GetResults(out result: Integer): HRESULT; stdcall;
  end;

  IUserConsentVerifierStatics = interface(ITopazInspectable)
    ['{AF4F3F91-564C-4DDC-B8B5-973447627C65}']
    function CheckAvailabilityAsync(out operation: ITopazAsyncIntOperation): HRESULT; stdcall;
    function RequestVerificationAsync(message: Pointer;
      out operation: ITopazAsyncIntOperation): HRESULT; stdcall;
  end;

const
  TOPAZ_CLSID_FileOpenDialog: TGUID = '{DC1C5A9C-E88A-4DDE-A5A1-60F82A20AEF7}';
  TOPAZ_CLSID_FileSaveDialog: TGUID = '{C0B4E2F3-BA21-4773-8DBA-335EC946EB8B}';
  TOPAZ_IID_ShellItem: TGUID = '{43826D1E-E718-42EE-BC55-A1E261C37BFE}';
  TOPAZ_IID_IUnknown: TGUID = '{00000000-0000-0000-C000-000000000046}';
  TOPAZ_IID_AsyncInfo: TGUID = '{00000036-0000-0000-C000-000000000046}';
  TOPAZ_IID_UserConsentVerifierStatics: TGUID =
    '{AF4F3F91-564C-4DDC-B8B5-973447627C65}';
  TOPAZ_IID_FileOpenDialog: TGUID = '{D57C7288-D4AD-4768-BE02-9D969532D960}';
  TOPAZ_IID_FileSaveDialog: TGUID = '{84BCCD23-5FDE-4CDB-AEA4-AF64B83D78AB}';
  TOPAZ_CLSCTX_INPROC_SERVER = 1;
  TOPAZ_FOS_OVERWRITEPROMPT = $00000002;
  TOPAZ_FOS_NOCHANGEDIR = $00000008;
  TOPAZ_FOS_PICKFOLDERS = $00000020;
  TOPAZ_FOS_FORCEFILESYSTEM = $00000040;
  TOPAZ_FOS_PATHMUSTEXIST = $00000800;
  TOPAZ_FOS_FILEMUSTEXIST = $00001000;
  TOPAZ_FOS_ALLOWMULTISELECT = $00000200;
  TOPAZ_SIGDN_FILESYSPATH = $80058000;
  TOPAZ_HRESULT_CANCELLED = HRESULT($800704C7);
  TOPAZ_PD_RETURNDC = $00000100;
  TOPAZ_PD_PAGENUMS = $00000002;
  TOPAZ_PD_NOSELECTION = $00000004;
  TOPAZ_CC_RGBINIT = $00000001;
  TOPAZ_CF_SCREENFONTS = $00000001;
  TOPAZ_CF_INITTOLOGFONTSTRUCT = $00000040;
  TOPAZ_CF_EFFECTS = $00000100;
  TOPAZ_FW_BOLD = 700;
  TOPAZ_TDF_ALLOW_DIALOG_CANCELLATION = $00000008;
  TOPAZ_RO_INIT_SINGLETHREADED = 0;
  TOPAZ_ASYNC_STARTED = 0;
  TOPAZ_ASYNC_COMPLETED = 1;
  TOPAZ_ASYNC_CANCELED = 2;
  TOPAZ_ASYNC_ERROR = 3;

type
  TRoInitialize = function(initType: LongWord): HRESULT; stdcall;
  TRoUninitialize = procedure; stdcall;
  TRoGetActivationFactory = function(className: Pointer; const iid: TGUID;
    out factory: IUserConsentVerifierStatics): HRESULT; stdcall;
  TWindowsCreateString = function(source: PWideChar; length: LongWord;
    out value: Pointer): HRESULT; stdcall;
  TWindowsDeleteString = procedure(value: Pointer); stdcall;

var
  TopazWinRTModule: HMODULE = 0;
  TopazRoInitializeProc: TRoInitialize = nil;
  TopazRoUninitializeProc: TRoUninitialize = nil;
  TopazRoGetActivationFactoryProc: TRoGetActivationFactory = nil;
  TopazWindowsCreateStringProc: TWindowsCreateString = nil;
  TopazWindowsDeleteStringProc: TWindowsDeleteString = nil;

function TopazCoInitializeEx(pvReserved: Pointer; coInit: LongWord): HRESULT;
  stdcall; external 'ole32.dll' name 'CoInitializeEx';
procedure TopazCoUninitialize; stdcall; external 'ole32.dll' name 'CoUninitialize';
function TopazCoCreateInstance(const clsid: TGUID; pUnkOuter: Pointer;
  clsContext: LongWord; const iid: TGUID; out instance: IUnknown): HRESULT;
  stdcall; external 'ole32.dll' name 'CoCreateInstance';
function TopazSHCreateItemFromParsingName(path: PWideChar; bindContext: Pointer;
  const iid: TGUID; out item: ITopazShellItem): HRESULT;
  stdcall; external 'shell32.dll' name 'SHCreateItemFromParsingName';
procedure TopazCoTaskMemFree(memory: Pointer); stdcall;
  external 'ole32.dll' name 'CoTaskMemFree';
function TopazPrintDlgW(var printDialog: TTopazPrintDlgW): BOOL; stdcall;
  external 'comdlg32.dll' name 'PrintDlgW';
function TopazCommDlgExtendedError: LongWord; stdcall;
  external 'comdlg32.dll' name 'CommDlgExtendedError';
function TopazChooseColorW(var chooseColor: TTopazChooseColorW): BOOL; stdcall;
  external 'comdlg32.dll' name 'ChooseColorW';
function TopazChooseFontW(var chooseFont: TTopazChooseFontW): BOOL; stdcall;
  external 'comdlg32.dll' name 'ChooseFontW';

function TopazLoadWinRT: Boolean;
begin
  Result := False;
  TopazWinRTModule := LoadLibrary('combase.dll');
  if TopazWinRTModule = 0 then
    Exit;
  Pointer(TopazRoInitializeProc) :=
    GetProcAddress(TopazWinRTModule, 'RoInitialize');
  Pointer(TopazRoUninitializeProc) :=
    GetProcAddress(TopazWinRTModule, 'RoUninitialize');
  Pointer(TopazRoGetActivationFactoryProc) :=
    GetProcAddress(TopazWinRTModule, 'RoGetActivationFactory');
  Pointer(TopazWindowsCreateStringProc) :=
    GetProcAddress(TopazWinRTModule, 'WindowsCreateString');
  Pointer(TopazWindowsDeleteStringProc) :=
    GetProcAddress(TopazWinRTModule, 'WindowsDeleteString');
  Result := Assigned(TopazRoInitializeProc) and
    Assigned(TopazRoUninitializeProc) and
    Assigned(TopazRoGetActivationFactoryProc) and
    Assigned(TopazWindowsCreateStringProc) and
    Assigned(TopazWindowsDeleteStringProc);
  if not Result then begin
    FreeLibrary(TopazWinRTModule);
    TopazWinRTModule := 0;
    TopazRoInitializeProc := nil;
    TopazRoUninitializeProc := nil;
    TopazRoGetActivationFactoryProc := nil;
    TopazWindowsCreateStringProc := nil;
    TopazWindowsDeleteStringProc := nil;
  end;
end;

procedure TopazUnloadWinRT;
begin
  if TopazWinRTModule <> 0 then
    FreeLibrary(TopazWinRTModule);
  TopazWinRTModule := 0;
  TopazRoInitializeProc := nil;
  TopazRoUninitializeProc := nil;
  TopazRoGetActivationFactoryProc := nil;
  TopazWindowsCreateStringProc := nil;
  TopazWindowsDeleteStringProc := nil;
end;

function TopazOwnerHandle(const options: TTopazDialogOptions): HWND;
var
  App: PTopazUIApplication;
begin
  Result := 0;
  if Assigned(options.Owner) then
    Result := HWND(options.Owner^.Base.Handle)
  else begin
    App := TopazApplication;
    if App = nil then
      raise Exception.Create(TopazMessage(tmCouldNotInitializeTheTopazUIApplication));
    Result := GetActiveWindow;
  end;
end;

procedure TopazCheckHRESULT(hr: HRESULT; const operation: UnicodeString);
begin
  if hr < 0 then
    raise Exception.Create(
        TopazMessage(tmFailedHRESULT0x, [string(operation), IntToHex(LongWord(hr), 8)]));
end;

function TopazParseFilters(const filter: UnicodeString): TTopazFilterSpecArray;
var
  Fields: array of UnicodeString;
  StartAt, I, Count: SizeInt;
  Part: UnicodeString;
begin
  Result := nil;
  if filter = '' then
    Exit;
  StartAt := 1;
  Count := 0;
  for I := 1 to Length(filter) do
    if filter[I] = '|' then begin
      Part := Copy(filter, StartAt, I - StartAt);
      SetLength(Fields, Count + 1);
      Fields[Count] := Part;
      Inc(Count);
      StartAt := I + 1;
    end;
  Part := Copy(filter, StartAt, Length(filter) - StartAt + 1);
  SetLength(Fields, Count + 1);
  Fields[Count] := Part;
  Inc(Count);
  if (Count < 2) or Odd(Count) then
    raise EArgumentException.Create(TopazMessage(tmFilterMustContainLabelPatternPairs));
  SetLength(Result, Count div 2);
  for I := 0 to High(Result) do begin
    Result[I].Name := Fields[I * 2];
    Result[I].Pattern := Fields[I * 2 + 1];
    if (Result[I].Name = '') or (Result[I].Pattern = '') then
      raise EArgumentException.Create(TopazMessage(tmFilterLabelsAndPatternsMustNotBe));
    if Result[I].Pattern[Length(Result[I].Pattern)] = ';' then
      raise EArgumentException.Create(
          TopazMessage(tmFilterPatternsMustNotContainEmptyEntries));
    StartAt := 1;
    while StartAt <= Length(Result[I].Pattern) do begin
      Count := Pos(';', Copy(Result[I].Pattern, StartAt, MaxInt));
      if Count = 0 then
        Count := Length(Result[I].Pattern) - StartAt + 2;
      if Count = 1 then
        raise EArgumentException.Create(
            TopazMessage(tmFilterPatternsMustNotContainEmptyEntries));
      Inc(StartAt, Count);
    end;
  end;
end;

function TopazCreateShellItem(const path: UnicodeString): ITopazShellItem;
begin
  TopazCheckHRESULT(TopazSHCreateItemFromParsingName(PWideChar(path), nil,
    TOPAZ_IID_ShellItem, Result), TopazMessage(tmCreatingShellItemForPath));
end;

function TopazReadShellItemPath(const item: ITopazShellItem): UnicodeString;
var
  NativePath: PWideChar;
begin
  NativePath := nil;
  TopazCheckHRESULT(item.GetDisplayName(TOPAZ_SIGDN_FILESYSPATH, NativePath),
    TopazMessage(tmReadingSelectedFilesystemPath));
  try
    Result := UnicodeString(NativePath);
    if Result = '' then
      raise Exception.Create(TopazMessage(tmTheNativeDialogReturnedAnEmptyPath));
  finally
    TopazCoTaskMemFree(NativePath);
  end;
end;

procedure TopazSetDialogPath(const dialog: ITopazFileDialog;
  const path: UnicodeString; folderSelection: Boolean);
var
  ParentPath, FileName: UnicodeString;
  Item: ITopazShellItem;
begin
  if path = '' then
    Exit;
  if folderSelection then begin
    Item := TopazCreateShellItem(path);
    TopazCheckHRESULT(dialog.SetFolder(Item), TopazMessage(tmSettingInitialFolder));
    Exit;
  end;
  if DirectoryExists(path) or (IncludeTrailingPathDelimiter(path) = path) then begin
    Item := TopazCreateShellItem(path);
    TopazCheckHRESULT(dialog.SetFolder(Item), TopazMessage(tmSettingInitialFolder));
    Exit;
  end;
  ParentPath := ExtractFileDir(path);
  FileName := ExtractFileName(path);
  if ParentPath <> '' then begin
    Item := TopazCreateShellItem(ParentPath);
    TopazCheckHRESULT(dialog.SetFolder(Item), TopazMessage(tmSettingInitialFolder));
  end;
  if FileName <> '' then
    TopazCheckHRESULT(dialog.SetFileName(PWideChar(FileName)),
      TopazMessage(tmSettingInitialFilename));
end;

function NativeShowFileDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  InitResult: HRESULT;
  DidInitialize: Boolean;
  IsFolder, IsSave: Boolean;
  Dialog: ITopazFileDialog;
  OpenDialog: ITopazFileOpenDialog;
  SaveDialog: ITopazFileSaveDialog;
  Unknown: IUnknown;
  Options, NewOptions: LongWord;
  Filters: TTopazFilterSpecArray;
  NativeFilters: array of TTopazComDlgFilterSpec;
  I, Count: LongWord;
  Item: ITopazShellItem;
  Items: ITopazShellItemArray;
  NativeExtension: UnicodeString;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  IsFolder := AKind in [dkOpenFolder, dkSaveFolder];
  IsSave := AKind in [dkSaveFile, dkSaveFolder];
  Filters := TopazParseFilters(AOptions.Filter);
  if IsFolder and (Length(Filters) <> 0) then
    raise EArgumentException.Create(TopazMessage(tmFilterIsNotSupportedByFolderDialogs));
  InitResult := TopazCoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  DidInitialize := InitResult >= 0;
  if (InitResult < 0) and (InitResult <> HRESULT($80010106)) then
    TopazCheckHRESULT(InitResult, TopazMessage(tmInitializingCOM));
  try
    if IsSave and not IsFolder then begin
      SaveDialog := nil;
      OpenDialog := nil;
      Dialog := nil;
      Unknown := nil;
      TopazCheckHRESULT(TopazCoCreateInstance(TOPAZ_CLSID_FileSaveDialog,
        nil, TOPAZ_CLSCTX_INPROC_SERVER, TOPAZ_IID_IUnknown,
        Unknown), TopazMessage(tmCreatingNativeSaveDialog));
      TopazCheckHRESULT(Unknown.QueryInterface(TOPAZ_IID_FileSaveDialog,
        SaveDialog), TopazMessage(tmQueryingNativeSaveDialog));
      Unknown := nil;
      Dialog := SaveDialog;
    end else begin
      OpenDialog := nil;
      SaveDialog := nil;
      Dialog := nil;
      Unknown := nil;
      TopazCheckHRESULT(TopazCoCreateInstance(TOPAZ_CLSID_FileOpenDialog,
        nil, TOPAZ_CLSCTX_INPROC_SERVER, TOPAZ_IID_IUnknown,
        Unknown), TopazMessage(tmCreatingNativeOpenDialog));
      TopazCheckHRESULT(Unknown.QueryInterface(TOPAZ_IID_FileOpenDialog,
        OpenDialog), TopazMessage(tmQueryingNativeOpenDialog));
      Unknown := nil;
      Dialog := OpenDialog;
    end;

    TopazCheckHRESULT(Dialog.GetOptions(Options), 
        TopazMessage(tmReadingNativeDialogOptions));
    NewOptions := Options or TOPAZ_FOS_FORCEFILESYSTEM or TOPAZ_FOS_NOCHANGEDIR;
    if IsFolder then
      NewOptions := NewOptions or TOPAZ_FOS_PICKFOLDERS or TOPAZ_FOS_PATHMUSTEXIST
    else if IsSave then
      NewOptions := NewOptions or TOPAZ_FOS_OVERWRITEPROMPT or TOPAZ_FOS_PATHMUSTEXIST
    else
      NewOptions := NewOptions or TOPAZ_FOS_FILEMUSTEXIST or TOPAZ_FOS_PATHMUSTEXIST;
    if AOptions.Multiple then
      NewOptions := NewOptions or TOPAZ_FOS_ALLOWMULTISELECT;
    TopazCheckHRESULT(Dialog.SetOptions(NewOptions), 
        TopazMessage(tmSettingNativeDialogOptions));

    if Length(Filters) > 0 then begin
      SetLength(NativeFilters, Length(Filters));
      for I := 0 to High(Filters) do begin
        NativeFilters[I].pszName := PWideChar(Filters[I].Name);
        NativeFilters[I].pszSpec := PWideChar(Filters[I].Pattern);
      end;
      TopazCheckHRESULT(Dialog.SetFileTypes(Length(NativeFilters),
        @NativeFilters[0]), TopazMessage(tmSettingNativeFileFilters));
    end;
    if AOptions.Title <> '' then
      TopazCheckHRESULT(Dialog.SetTitle(PWideChar(AOptions.Title)),
        TopazMessage(tmSettingNativeDialogTitle));
    TopazSetDialogPath(Dialog, AOptions.Path, IsFolder);
    if IsSave and not IsFolder and (AOptions.DefaultExtension <> '') then begin
      NativeExtension := AOptions.DefaultExtension;
      if (Length(NativeExtension) > 0) and (NativeExtension[1] = '.') then
        Delete(NativeExtension, 1, 1);
      TopazCheckHRESULT(Dialog.SetDefaultExtension(PWideChar(NativeExtension)),
        TopazMessage(tmSettingDefaultExtension));
    end;

    InitResult := Dialog.Show(TopazOwnerHandle(AOptions));
    if InitResult = TOPAZ_HRESULT_CANCELLED then
      Exit;
    TopazCheckHRESULT(InitResult, TopazMessage(tmShowingNativeFileDialog));
    if AOptions.Multiple then begin
      TopazCheckHRESULT(OpenDialog.GetResults(Items),
        TopazMessage(tmReadingSelectedPaths));
      TopazCheckHRESULT(Items.GetCount(Count), TopazMessage(tmCountingSelectedPaths));
      SetLength(Result.Paths, Count);
      if Count = 0 then
        raise Exception.Create(TopazMessage(tmTheNativeDialogReturnedNoSelectedPaths));
      for I := 0 to Count - 1 do begin
        Item := nil;
        TopazCheckHRESULT(Items.GetItemAt(I, Item), TopazMessage(tmReadingSelectedPath));
        Result.Paths[I] := TopazReadShellItemPath(Item);
      end;
    end else begin
      Item := nil;
      TopazCheckHRESULT(Dialog.GetResult(Item), TopazMessage(tmReadingSelectedPath));
      SetLength(Result.Paths, 1);
      Result.Paths[0] := TopazReadShellItemPath(Item);
    end;
    for I := 0 to High(Result.Paths) do
      if Result.Paths[I] = '' then
        raise Exception.Create(TopazMessage(tmTheNativeDialogReturnedAnEmptyPath));
    Result.Accepted := True;
    Result.Status := 'accepted';
  finally
    Dialog := nil;
    OpenDialog := nil;
    SaveDialog := nil;
    Unknown := nil;
    Item := nil;
    Items := nil;
    if DidInitialize then
      TopazCoUninitialize;
  end;
end;

function TopazRgbToColorRef(color: TTopazUIColor): LongWord;
var
  Red, Green, Blue: LongWord;
begin
  Red := (LongWord(color) shr 24) and $FF;
  Green := (LongWord(color) shr 16) and $FF;
  Blue := (LongWord(color) shr 8) and $FF;
  Result := Red or (Green shl 8) or (Blue shl 16);
end;

function TopazColorRefToRgb(color: LongWord): TTopazUIColor;
begin
  Result := TTopazUIColor((((color and $FF) shl 24) or
    (((color shr 8) and $FF) shl 16) or
    (((color shr 16) and $FF) shl 8) or $FF));
end;

function NativeShowColorDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Dialog: TTopazChooseColorW;
  CustomColors: array[0..15] of LongWord;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  FillChar(CustomColors, SizeOf(CustomColors), 0);
  FillChar(Dialog, SizeOf(Dialog), 0);
  Dialog.lStructSize := SizeOf(Dialog);
  Dialog.hwndOwner := TopazOwnerHandle(AOptions);
  Dialog.rgbResult := TopazRgbToColorRef(AOptions.Color);
  Dialog.lpCustColors := @CustomColors[0];
  Dialog.Flags := TOPAZ_CC_RGBINIT;
  if TopazChooseColorW(Dialog) then begin
    Result.Accepted := True;
    Result.Color := TopazColorRefToRgb(Dialog.rgbResult);
    Result.Status := 'accepted';
  end else if TopazCommDlgExtendedError <> 0 then
    raise Exception.Create(
        TopazMessage(tmChooseColorWFailedCommonDialogError0x, [IntToHex(TopazCommDlgExtendedError, 8)]));
end;

function NativeShowFontDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Dialog: TTopazChooseFontW;
  LogFont: TTopazLogFontW;
  I, FaceLength: SizeInt;
  ScreenDC: HDC;
  DPI: Integer;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  FillChar(Dialog, SizeOf(Dialog), 0);
  Dialog.lStructSize := SizeOf(Dialog);
  Dialog.hwndOwner := TopazOwnerHandle(AOptions);
  ScreenDC := GetDC(Dialog.hwndOwner);
  if ScreenDC = 0 then
    raise Exception.Create(TopazMessage(tmCouldNotObtainADeviceContextFor));
  try
    DPI := GetDeviceCaps(ScreenDC, LOGPIXELSY);
  finally
    ReleaseDC(Dialog.hwndOwner, ScreenDC);
  end;
  if DPI <= 0 then
    raise Exception.Create(TopazMessage(tmCouldNotDetermineScreenDPIForFont));
  FillChar(LogFont, SizeOf(LogFont), 0);
  FaceLength := Length(AOptions.FontName);
  if FaceLength > High(LogFont.lfFaceName) then
    raise EArgumentException.Create(TopazMessage(tmFontNameExceedsTheNativeLOGFONTLimit));
  for I := 0 to FaceLength - 1 do
    LogFont.lfFaceName[I] := WideChar(AOptions.FontName[I + 1]);
  LogFont.lfHeight := -Round(AOptions.FontSize * DPI / 72);
  LogFont.lfWeight := IfThen(AOptions.Bold, TOPAZ_FW_BOLD, 400);
  if AOptions.Italic then
    LogFont.lfItalic := 1;
  Dialog.lpLogFont := @LogFont;
  Dialog.iPointSize := Round(AOptions.FontSize * 10);
  Dialog.Flags := TOPAZ_CF_SCREENFONTS or TOPAZ_CF_INITTOLOGFONTSTRUCT or
    TOPAZ_CF_EFFECTS;
  if TopazChooseFontW(Dialog) then begin
    Result.Accepted := True;
    Result.FontName := UnicodeString(PWideChar(@LogFont.lfFaceName[0]));
    Result.FontSize := Dialog.iPointSize / 10;
    Result.Bold := LogFont.lfWeight >= TOPAZ_FW_BOLD;
    Result.Italic := LogFont.lfItalic <> 0;
    Result.Status := 'accepted';
  end else if TopazCommDlgExtendedError <> 0 then
    raise Exception.Create(
        TopazMessage(tmChooseFontWFailedCommonDialogError0x, [IntToHex(TopazCommDlgExtendedError, 8)]));
end;

function NativeShowPrintDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Dialog: TTopazPrintDlgW;
  DevNames: PTopazDevNames;
  DeviceName: PWideChar;
  ErrorCode: LongWord;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  FillChar(Dialog, SizeOf(Dialog), 0);
  Dialog.lStructSize := SizeOf(Dialog);
  Dialog.hwndOwner := TopazOwnerHandle(AOptions);
  Dialog.Flags := TOPAZ_PD_RETURNDC or TOPAZ_PD_PAGENUMS or TOPAZ_PD_NOSELECTION;
  Dialog.nMinPage := 1;
  Dialog.nMaxPage := 65535;
  Dialog.nFromPage := AOptions.FromPage;
  Dialog.nToPage := AOptions.ToPage;
  Dialog.nCopies := AOptions.Copies;
  try
    if not TopazPrintDlgW(Dialog) then begin
      ErrorCode := TopazCommDlgExtendedError;
      if ErrorCode <> 0 then
        raise Exception.Create(
            TopazMessage(tmPrintDlgWFailedCommonDialogError0x, [IntToHex(ErrorCode, 8)]));
      Exit;
    end;
    if Dialog.hDevNames = 0 then
      raise Exception.Create(TopazMessage(tmPrintDlgWReturnedNoPrinterInformation));
    DevNames := PTopazDevNames(GlobalLock(Dialog.hDevNames));
    if DevNames = nil then
      raise Exception.Create(TopazMessage(tmCouldNotLockPrinterInformation));
    try
      DeviceName := PWideChar(PByte(DevNames) +
        DevNames^.wDeviceOffset * SizeOf(WideChar));
      Result.Printer := UnicodeString(DeviceName);
      if Result.Printer = '' then
        raise Exception.Create(TopazMessage(tmPrintDlgWReturnedAnEmptyPrinterName));
    finally
      GlobalUnlock(Dialog.hDevNames);
    end;
    Result.Copies := Dialog.nCopies;
    if Result.Copies < 1 then
      raise Exception.Create(TopazMessage(tmPrintDlgWReturnedAnInvalidCopyCount));
    Result.FromPage := Dialog.nFromPage;
    Result.ToPage := Dialog.nToPage;
    if (Result.FromPage < 1) or (Result.ToPage < Result.FromPage) then
      raise Exception.Create(TopazMessage(tmPrintDlgWReturnedAnInvalidPageRange));
    Result.Accepted := True;
    Result.Status := 'accepted';
  finally
    if Dialog.hDC <> 0 then
      DeleteDC(Dialog.hDC);
    if Dialog.hDevMode <> 0 then
      GlobalFree(Dialog.hDevMode);
    if Dialog.hDevNames <> 0 then
      GlobalFree(Dialog.hDevNames);
  end;
end;

function TopazTaskDialogIndirect(pTaskConfig: PTopazTaskDialogConfig;
  pnButton, pnRadioButton: PInteger; pfVerificationFlagChecked: PBOOL): HRESULT; stdcall;
var
  LibraryHandle: HMODULE;
  TaskDialogProc: TTopazTaskDialogIndirect;
begin
  LibraryHandle := LoadLibrary('comctl32.dll');
  if LibraryHandle = 0 then
    raise Exception.Create(
      TopazMessage(tmCouldNotLoadComctl32DllForTaskDialogIndirect));
  try
    Pointer(TaskDialogProc) := GetProcAddress(LibraryHandle, 'TaskDialogIndirect');
    if not Assigned(TaskDialogProc) then
      raise ENotSupportedException.Create(
        TopazMessage(tmTaskDialogIndirectIsUnavailableEnableTheCommonControls));
    Result := TaskDialogProc(pTaskConfig, pnButton, pnRadioButton,
      pfVerificationFlagChecked);
  finally
    FreeLibrary(LibraryHandle);
  end;
end;

function NativeShowTaskDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Dialog: TTopazTaskDialogConfig;
  Buttons: array of TTopazTaskDialogButton;
  I, NativeButton: Integer;
  HR: HRESULT;
begin
  Result := Default(TTopazDialogResult);
  Result.Button := -1;
  Result.Status := 'cancelled';
  FillChar(Dialog, SizeOf(Dialog), 0);
  SetLength(Buttons, Length(AOptions.Buttons));
  for I := 0 to High(Buttons) do begin
    Buttons[I].nButtonID := 1000 + I;
    Buttons[I].pszButtonText := PWideChar(AOptions.Buttons[I]);
  end;
  Dialog.cbSize := SizeOf(Dialog);
  Dialog.hwndParent := TopazOwnerHandle(AOptions);
  Dialog.hInstance := GetModuleHandleW(nil);
  Dialog.dwFlags := 0;
  if AOptions.CancelButton >= 0 then
    Dialog.dwFlags := TOPAZ_TDF_ALLOW_DIALOG_CANCELLATION;
  Dialog.pszWindowTitle := PWideChar(AOptions.Title);
  Dialog.pszMainInstruction := PWideChar(AOptions.Text);
  Dialog.pszContent := PWideChar(AOptions.Detail);
  Dialog.cButtons := Length(Buttons);
  if Length(Buttons) > 0 then
    Dialog.pButtons := @Buttons[0];
  Dialog.nDefaultButton := 1000 + AOptions.DefaultButton;
  NativeButton := 0;
  HR := TopazTaskDialogIndirect(@Dialog, @NativeButton, nil, nil);
  TopazCheckHRESULT(HR, UnicodeString(Format(
    'Showing task dialog (config=%d, button=%d, pointer=%d, count=%d, default=%d, flags=%d, owner=%s)',
    [SizeOf(Dialog), SizeOf(TTopazTaskDialogButton), SizeOf(Pointer),
     Dialog.cButtons, Dialog.nDefaultButton, Dialog.dwFlags,
     IntToHex(PtrUInt(Dialog.hwndParent), SizeOf(Pointer) * 2)])));
  if NativeButton = IDCANCEL then begin
    if AOptions.CancelButton < 0 then
      raise Exception.Create(
          TopazMessage(tmTaskDialogIndirectClosedDespiteCancellationBeingDisabled));
    Result.Button := AOptions.CancelButton;
    Result.Status := 'cancelled';
    Exit;
  end;
  for I := 0 to High(Buttons) do
    if NativeButton = Buttons[I].nButtonID then begin
      Result.Button := I;
      if I = AOptions.CancelButton then begin
        Result.Status := 'cancelled';
        Exit;
      end;
      Result.Accepted := True;
      Result.Status := 'accepted';
      Exit;
    end;
  raise Exception.Create(
      TopazMessage(tmTaskDialogIndirectReturnedUnknownButtonID, [NativeButton]));
end;

function TopazAwaitAsyncOperation(const operation: ITopazAsyncIntOperation;
  out asyncResult: Integer; out appQuit: Boolean): Boolean;
var
  AsyncInfo: ITopazAsyncInfo;
  Status, MessageResult: Integer;
  Msg: TMsg;
  QuitCode: WPARAM;
  ErrorCode, CancelResult: HRESULT;
begin
  Result := False;
  appQuit := False;
  asyncResult := -1;
  QuitCode := 0;
  TopazCheckHRESULT(operation.QueryInterface(TOPAZ_IID_AsyncInfo, AsyncInfo),
    TopazMessage(tmInspectingWindowsHelloOperation));
  try
    repeat
      TopazCheckHRESULT(AsyncInfo.get_Status(Status),
        TopazMessage(tmReadingWindowsHelloOperationStatus));
      if Status = TOPAZ_ASYNC_STARTED then begin
        while PeekMessage(Msg, 0, 0, 0, PM_REMOVE) do begin
          if Msg.message = WM_QUIT then begin
            if not appQuit then begin
              appQuit := True;
              QuitCode := Msg.wParam;
              CancelResult := AsyncInfo.Cancel;
              if CancelResult < 0 then begin
                PostQuitMessage(QuitCode);
                TopazCheckHRESULT(CancelResult,
                  TopazMessage(tmCancellingWindowsHelloDuringApplicationShutdown));
              end;
            end else
              QuitCode := Msg.wParam;
          end else begin
            TranslateMessage(Msg);
            DispatchMessage(Msg);
          end;
        end;
        Sleep(10);
      end;
    until Status <> TOPAZ_ASYNC_STARTED;
    if appQuit then begin
      PostQuitMessage(QuitCode);
      Exit;
    end;
    if Status = TOPAZ_ASYNC_CANCELED then
      Exit;
    if Status = TOPAZ_ASYNC_ERROR then begin
      TopazCheckHRESULT(AsyncInfo.get_ErrorCode(ErrorCode),
        TopazMessage(tmReadingWindowsHelloError));
      TopazCheckHRESULT(ErrorCode, TopazMessage(tmWindowsHelloOperation));
    end;
    if Status <> TOPAZ_ASYNC_COMPLETED then
      raise Exception.Create(
          TopazMessage(tmWindowsHelloReturnedUnknownAsyncStatus, [Status]));
    MessageResult := -1;
    TopazCheckHRESULT(operation.GetResults(MessageResult),
      TopazMessage(tmReadingWindowsHelloResult));
    asyncResult := MessageResult;
    Result := True;
  finally
    AsyncInfo.Close;
  end;
end;

function NativeShowAuthentication(const AOptions: TTopazDialogOptions): TTopazDialogResult;
const
  RUNTIME_CLASS = 'Windows.Security.Credentials.UI.UserConsentVerifier';
var
  InitResult: HRESULT;
  DidInitialize, Completed, AppQuit: Boolean;
  RuntimeName: Pointer;
  ReasonString: Pointer;
  ReasonText: UnicodeString;
  Factory: IUserConsentVerifierStatics;
  Operation: ITopazAsyncIntOperation;
  Availability, Verification: Integer;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'auth-unavailable:api-unavailable';

  if not AOptions.AllowFallback then
    raise ENotSupportedException.Create(
      TopazMessage(tmWindowsUserConsentVerifierMayPermitPINFallbackAnd));
  if not TopazLoadWinRT then
    exit;

  DidInitialize := False;
  RuntimeName := nil;
  ReasonString := nil;
  Factory := nil;
  Operation := nil;
  try
    InitResult := TopazRoInitializeProc(TOPAZ_RO_INIT_SINGLETHREADED);
    DidInitialize := InitResult >= 0;

    if (InitResult < 0) and (InitResult <> HRESULT($80010106)) then
      TopazCheckHRESULT(InitResult, TopazMessage(tmInitializingWindowsRuntime));

    ReasonText := RUNTIME_CLASS;
    TopazCheckHRESULT(TopazWindowsCreateStringProc(PWideChar(ReasonText),
      Length(ReasonText), RuntimeName), TopazMessage(tmCreatingWindowsHelloRuntimeName));
    InitResult := TopazRoGetActivationFactoryProc(RuntimeName,
      TOPAZ_IID_UserConsentVerifierStatics, Factory);

    if InitResult = HRESULT($80040154) then begin
      Result.Status := 'auth-unavailable:api-unavailable';
      exit;
    end;

    TopazCheckHRESULT(InitResult, TopazMessage(tmActivatingWindowsHelloVerifier));
    Operation := nil;
    TopazCheckHRESULT(Factory.CheckAvailabilityAsync(Operation),
      TopazMessage(tmCheckingWindowsHelloAvailability));
    Completed := TopazAwaitAsyncOperation(Operation, Availability, AppQuit);
    Operation := nil;

    if AppQuit then begin
      Result.Status := 'cancelled';
      exit;
    end;
    if not Completed then begin
      Result.Status := 'cancelled';
      exit;
    end;

    case Availability of
      0: ;
      1: begin
        Result.Status := 'auth-unavailable:device-not-present';
        exit;
      end;
      2: begin
        Result.Status := 'auth-unavailable:not-configured';
        exit;
      end;
      3: begin
        Result.Status := 'auth-unavailable:disabled-by-policy';
        exit;
      end;
    else
      raise Exception.Create(
          TopazMessage(tmUnknownWindowsHelloAvailabilityResult, [Availability]));
    end;

    TopazCheckHRESULT(TopazWindowsCreateStringProc(PWideChar(AOptions.Text),
      Length(AOptions.Text), ReasonString), TopazMessage(tmCreatingWindowsHelloReason));
    TopazCheckHRESULT(Factory.RequestVerificationAsync(ReasonString, Operation),
      TopazMessage(tmRequestingWindowsHelloVerification));
    TopazWindowsDeleteStringProc(ReasonString);
    ReasonString := nil;
    Completed := TopazAwaitAsyncOperation(Operation, Verification, AppQuit);
    Operation := nil;

    if AppQuit then begin
      Result.Status := 'cancelled';
      exit;
    end;
    if not Completed then begin
      Result.Status := 'cancelled';
      exit;
    end;

    case Verification of
      0: begin
        Result.Accepted := True;
        Result.Status := 'accepted';
      end;
      1: Result.Status := 'auth-unavailable:device-not-present';
      2: Result.Status := 'auth-unavailable:not-configured';
      3: Result.Status := 'auth-unavailable:disabled-by-policy';
      4: Result.Status := 'auth-unavailable:device-busy';
      5: Result.Status := 'auth-denied:retries-exhausted';
      6: Result.Status := 'cancelled';
    else
      raise Exception.Create(
          TopazMessage(tmUnknownWindowsHelloVerificationResult, [Verification]));
    end;
  finally
    Operation := nil;
    Factory := nil;

    if RuntimeName <> nil then
      TopazWindowsDeleteStringProc(RuntimeName);
    if ReasonString <> nil then
      TopazWindowsDeleteStringProc(ReasonString);
    if DidInitialize then
      TopazRoUninitializeProc;

    TopazUnloadWinRT;
  end;
end;

function NativeShowDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  App: PTopazUIApplication;
begin
  if not Assigned(AOptions.Owner) then begin
    App := TopazApplication;
    if App = nil then
      raise Exception.Create(TopazMessage(tmCouldNotInitializeTheTopazUIApplication));
  end;

  case AKind of
    dkOpenFile, dkSaveFile, dkOpenFolder, dkSaveFolder:
      Result := NativeShowFileDialog(AKind, AOptions);
    dkPrint:
      Result := NativeShowPrintDialog(AOptions);
    dkAuthenticate:
      Result := NativeShowAuthentication(AOptions);
    dkColor:
      Result := NativeShowColorDialog(AOptions);
    dkTask:
      Result := NativeShowTaskDialog(AOptions);
    dkFont:
      Result := NativeShowFontDialog(AOptions);
  else
    raise ENotSupportedException.Create(TopazMessage(tmUnsupportedNativeDialogKind));
  end;
end;

{$POP}
