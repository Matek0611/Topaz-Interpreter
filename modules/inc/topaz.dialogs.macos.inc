{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazDialogBlock }

  TTopazDialogBlock = record
    Isa: Pointer;
    Flags, Reserved: cint;
    Invoke, Descriptor: Pointer;
    Context: Pointer;
  end;
  PTopazDialogBlock = ^TTopazDialogBlock;

  { TTopazDialogBlockDescriptor }

  TTopazDialogBlockDescriptor = record
    Reserved, Size: PtrUInt;
    CopyHelper, DisposeHelper: Pointer;
  end;

  { TTopazDialogWait }

  TTopazDialogWait = record
    Done: Boolean;
    Response: NSInteger;
    Succeeded: ObjCBOOL;
    Error: NSError;
    Lock: NSLock;
  end;
  PTopazDialogWait = ^TTopazDialogWait;

  TTopazLAContext = objcclass external name 'LAContext' (NSObject)
    function canEvaluatePolicy_error(policy: NSInteger; error: NSErrorPtr): ObjCBOOL;
      message 'canEvaluatePolicy:error:';
    procedure evaluatePolicy_localizedReason_reply(policy: NSInteger;
      reason: NSString; reply: Pointer);
      message 'evaluatePolicy:localizedReason:reply:';
    procedure invalidate; message 'invalidate';
  end;

  TTopazNSOpenPanel = objcclass external name 'NSOpenPanel' (NSOpenPanel)
    procedure beginSheetModalForWindow_completionHandler(window: NSWindow;
      handler: Pointer); message 'beginSheetModalForWindow:completionHandler:';
  end;

  TTopazNSSavePanel = objcclass external name 'NSSavePanel' (NSSavePanel)
    procedure beginSheetModalForWindow_completionHandler(window: NSWindow;
      handler: Pointer); message 'beginSheetModalForWindow:completionHandler:';
  end;

  TTopazNSAlert = objcclass external name 'NSAlert' (NSAlert)
  end;

  TTopazNSWindow = objcclass external name 'NSWindow' (NSWindow)
    procedure beginSheet_completionHandler(sheet: NSWindow; handler: Pointer);
      message 'beginSheet:completionHandler:';
    procedure endSheet_returnCode(sheet: NSWindow; returnCode: NSInteger);
      message 'endSheet:returnCode:';
  end;

  TTopazNSPrintPanel = objcclass external name 'NSPrintPanel' (NSPrintPanel)
  end;

  TTopazModalButtonTarget = objcclass(NSObject)
  public
    Wait: PTopazDialogWait;
    Panel, Owner: NSWindow;
    procedure buttonPressed(sender: id); message 'topazDialogButtonPressed:';
  end;

  TTopazPrintPanelTarget = objcclass(NSObject)
  public
    Wait: PTopazDialogWait;
    procedure printPanelDidEnd_returnCode_contextInfo(panel: NSPrintPanel;
      returnCode: NSInteger; contextInfo: Pointer);
      message 'printPanelDidEnd:returnCode:contextInfo:';
  end;

  { TTopazDialogFilter }

  TTopazDialogFilter = record
    FileTypes: NSMutableArray;
    HasFilter, AllowAny: Boolean;
  end;

var
  TopazDialogBlockDescriptor: TTopazDialogBlockDescriptor;
  _NSConcreteStackBlock: Pointer; cvar; external 'c';
  TopazStackBlockClass: Pointer absolute _NSConcreteStackBlock;

const
  TOPAZ_NS_WINDOW_CLOSE_BUTTON = 0;
  TOPAZ_LA_POLICY_DEVICE_OWNER_AUTHENTICATION = 2;
  TOPAZ_LA_POLICY_BIOMETRICS = 1;
  TOPAZ_LA_ERROR_AUTHENTICATION_FAILED = -1;
  TOPAZ_LA_ERROR_USER_CANCEL = -2;
  TOPAZ_LA_ERROR_SYSTEM_CANCEL = -4;
  TOPAZ_LA_ERROR_APP_CANCEL = -9;

function TopazBlockCopy(ABlock: Pointer): Pointer; cdecl;
  external 'c' name '_Block_copy';
procedure TopazBlockRelease(ABlock: Pointer); cdecl;
  external 'c' name '_Block_release';

procedure TopazDialogFileCompletionInvoke(ABlock: Pointer;
  AResponse: NSInteger); cdecl; forward;
procedure TopazDialogAuthCompletionInvoke(ABlock: Pointer;
  ASucceeded: ObjCBOOL; AError: NSError); cdecl; forward;
procedure TopazDialogPanelCompletionInvoke(ABlock: Pointer;
  AResponse: NSInteger); cdecl; forward;
procedure TopazInitDialogWait(var AWait: TTopazDialogWait); forward;
procedure TopazReleaseDialogWait(var AWait: TTopazDialogWait); forward;
function TopazDialogWaitDone(AWait: PTopazDialogWait): Boolean; forward;

function TopazMakeDialogBlock(AContext: PTopazDialogWait;
  AInvoke: Pointer): Pointer;
var
  Block: TTopazDialogBlock;
begin
  TopazDialogBlockDescriptor.Reserved := 0;
  TopazDialogBlockDescriptor.Size := SizeOf(TTopazDialogBlock);
  TopazDialogBlockDescriptor.CopyHelper := nil;
  TopazDialogBlockDescriptor.DisposeHelper := nil;
  FillChar(Block, SizeOf(Block), 0);
  Block.Isa := @TopazStackBlockClass;
  Block.Flags := 0;
  Block.Invoke := AInvoke;
  Block.Descriptor := @TopazDialogBlockDescriptor;
  Block.Context := AContext;
  Result := TopazBlockCopy(@Block);

  if Result = nil then
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotAllocateAnObjectiveCCompletion));
end;

procedure TopazDialogFileCompletionInvoke(ABlock: Pointer;
  AResponse: NSInteger); cdecl;
begin
  with PTopazDialogWait(PTopazDialogBlock(ABlock)^.Context)^ do begin
    Lock.lock;
    Response := AResponse;
    Done := True;
    Lock.unlock;
  end;
end;

procedure TopazDialogAuthCompletionInvoke(ABlock: Pointer;
  ASucceeded: ObjCBOOL; AError: NSError); cdecl;
begin
  with PTopazDialogWait(PTopazDialogBlock(ABlock)^.Context)^ do begin
    Lock.lock;
    Succeeded := ASucceeded;

    if Assigned(AError) then
      Error := AError.retain;

    Done := True;
    Lock.unlock;
  end;
end;

procedure TopazDialogPanelCompletionInvoke(ABlock: Pointer;
  AResponse: NSInteger); cdecl;
begin
  with PTopazDialogWait(PTopazDialogBlock(ABlock)^.Context)^ do begin
    Lock.lock;
    Response := AResponse;
    Done := True;
    Lock.unlock;
  end;
end;

procedure TopazInitDialogWait(var AWait: TTopazDialogWait);
begin
  FillChar(AWait, SizeOf(AWait), 0);
  AWait.Lock := NSLock.alloc.init;

  if not Assigned(AWait.Lock) then
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateADialogCompletionLock));
end;

procedure TopazReleaseDialogWait(var AWait: TTopazDialogWait);
begin
  if Assigned(AWait.Error) then
    AWait.Error.release;
  if Assigned(AWait.Lock) then
    AWait.Lock.release;

  AWait.Lock := nil;
end;

function TopazDialogWaitDone(AWait: PTopazDialogWait): Boolean;
begin
  AWait^.Lock.lock;
  Result := AWait^.Done;
  AWait^.Lock.unlock;
end;

procedure TopazWaitForDialog(AWait: PTopazDialogWait);
var
  Pool: NSAutoreleasePool;
  Event: NSEvent;
  App: NSApplication;
begin
  App := NSApplication.sharedApplication;

  while not TopazDialogWaitDone(AWait) do begin
    Pool := NSAutoreleasePool.alloc.init;
    try
      Event := App.nextEventMatchingMask_untilDate_inMode_dequeue(
        NSAnyEventMask, NSDate.dateWithTimeIntervalSinceNow(0.05),
        NSDefaultRunLoopMode, True);
      if Assigned(Event) then
        App.sendEvent(Event);
      App.updateWindows;
    finally
      Pool.release;
    end;
  end;
end;

function TopazDialogString(AString: NSString): UnicodeString;
begin
  if Assigned(AString) and Assigned(AString.UTF8String) then
    Result := TopazUTF8Decode(AString.UTF8String)
  else
    Result := '';
end;

function TopazDialogNSString(const AString: UnicodeString): NSString;
var
  UTF8Str: UTF8String;
begin
  UTF8Str := UTF8Encode(AString);
  Result := NSString.alloc.initWithUTF8String(PAnsiChar(UTF8Str)).autorelease;
end;

function TopazDialogPathURL(const APath: UnicodeString): NSURL;
begin
  Result := NSURL.fileURLWithPath(TopazDialogNSString(APath));
end;

procedure TopazDialogApplyOwnerAppearance(AWindow, AOwner: NSWindow;
  out APrevious: NSAppearance); overload;
begin
  APrevious := nil;

  if Assigned(AWindow) and Assigned(AOwner) then begin
    APrevious := AWindow.appearance.retain;
    AWindow.setAppearance(AOwner.appearance);
  end;
end;

procedure TopazDialogApplyOwnerAppearance(APanel: NSPanel; AOwner: NSWindow;
  out APrevious: NSAppearance); overload;
begin
  APrevious := nil;

  if Assigned(APanel) and Assigned(AOwner) then begin
    APrevious := APanel.appearance.retain;
    APanel.setAppearance(AOwner.appearance);
  end;
end;

procedure TopazDialogRestoreAppearance(AWindow: NSWindow;
  APrevious: NSAppearance); overload;
begin
  if Assigned(AWindow) then
    AWindow.setAppearance(APrevious);
  if Assigned(APrevious) then
    APrevious.release;
end;

procedure TopazDialogRestoreAppearance(APanel: NSPanel;
  APrevious: NSAppearance); overload;
begin
  if Assigned(APanel) then
    APanel.setAppearance(APrevious);
  if Assigned(APrevious) then
    APrevious.release;
end;

{ TTopazModalButtonTarget }

procedure TTopazModalButtonTarget.buttonPressed(sender: id);
var
  Response: NSInteger;
begin
  if not Assigned(Wait) then
    exit;

  if NSButton(sender).tag = 1 then
    Response := 1
  else
    Response := 0;

  if Assigned(Owner) then begin
    TTopazNSWindow(Owner).endSheet_returnCode(Panel, Response);
    Panel.orderOut(nil);
  end else
    NSApplication.sharedApplication.stopModalWithCode(Response);
end;

{ TTopazPrintPanelTarget }

procedure TTopazPrintPanelTarget.printPanelDidEnd_returnCode_contextInfo(
  panel: NSPrintPanel; returnCode: NSInteger; contextInfo: Pointer);
begin
  if Assigned(Wait) then begin
    Wait^.Lock.lock;
    Wait^.Response := returnCode;
    Wait^.Done := True;
    Wait^.Lock.unlock;
  end;
end;

function TopazDialogUTF8Char(AChar: AnsiChar): NSString;
var
  S: UTF8String;
begin
  S := AChar;
  Result := NSString.stringWithUTF8String(PAnsiChar(S));
end;

function TopazParseDialogFilter(const AFilter: UnicodeString): TTopazDialogFilter;
var
  I, J, K, N, StartAt: SizeInt;
  LabelText, Pattern, Extension: UnicodeString;
  AnyPattern: Boolean;
  C: System.WideChar;
begin
  Result.FileTypes := NSMutableArray.array_;
  Result.HasFilter := AFilter <> '';
  Result.AllowAny := False;

  if AFilter = '' then
    exit;

  I := 1;
  N := Length(AFilter);
  while I <= N do begin
    StartAt := I;

    while (I <= N) and (AFilter[I] <> '|') do
      Inc(I);

    if I > N then
      raise EArgumentException.Create(TopazMessage(tmFilterMustContainLabelPatternsPairs));

    LabelText := Copy(AFilter, StartAt, I - StartAt);
    Inc(I);
    StartAt := I;

    while (I <= N) and (AFilter[I] <> '|') do
      Inc(I);

    Pattern := Copy(AFilter, StartAt, I - StartAt);

    if (LabelText = '') or (Pattern = '') then
      raise EArgumentException.Create(TopazMessage(tmFilterLabelsAndPatternsMustNotBe));
    if Pattern[Length(Pattern)] = ';' then
      raise EArgumentException.Create(TopazMessage(tmFilterPatternListsMustNotEndWith));

    AnyPattern := False;
    J := 1;
    while J <= Length(Pattern) do begin
      StartAt := J;
      while (J <= Length(Pattern)) and (Pattern[J] <> ';') do
        Inc(J);

      Extension := Copy(Pattern, StartAt, J - StartAt);
      if (Extension = '*') or (Extension = '*.*') then begin
        AnyPattern := True;
        Result.AllowAny := True;
      end else if Copy(Extension, 1, 2) = '*.' then begin
        Extension := Copy(Extension, 3, MaxInt);
        if (Extension = '') or (Extension[1] = '.') or
          (Extension[Length(Extension)] = '.') or (Pos('..', Extension) > 0) then
            raise EArgumentException.Create(TopazMessage(tmUnsupportedFileFilterPattern));
        for K := 1 to Length(Extension) do begin
          C := Extension[K];
          if not (((C >= 'a') and (C <= 'z')) or ((C >= 'A') and (C <= 'Z')) or
            ((C >= '0') and (C <= '9')) or (C in ['.', '_', '+', '-'])) then
              raise EArgumentException.Create(TopazMessage(tmUnsupportedFileFilterPattern));
        end;
        Result.FileTypes.addObject(TopazDialogNSString(Extension));
      end else
        raise EArgumentException.Create(
            TopazMessage(tmOnlyAndExtensionFileFiltersAreSupported));
      Inc(J);
    end;

    if I <= N then
      Inc(I);
  end;
  if (N > 0) and (AFilter[N] = '|') then
    raise EArgumentException.Create(TopazMessage(tmFilterMustContainLabelPatternsPairs));
end;

procedure TopazConfigurePanelPath(APanel: NSSavePanel;
  AKind: TTopazDialogKind; const AOptions: TTopazDialogOptions);
var
  Path, Directory, Name: UnicodeString;
begin
  Path := AOptions.Path;
  if Path = '' then
    Exit;
  if AKind = dkOpenFolder then begin
    APanel.setDirectoryURL(TopazDialogPathURL(Path));
    Exit;
  end;
  Directory := ExtractFileDir(Path);
  Name := ExtractFileName(Path);
  if Directory <> '' then
    APanel.setDirectoryURL(TopazDialogPathURL(Directory));
  if (AKind in [dkSaveFile, dkSaveFolder]) and (Name <> '') then begin
    if (AKind = dkSaveFile) and (AOptions.DefaultExtension <> '') and
       (ExtractFileExt(Name) = '') then
      Name := Name + '.' + AOptions.DefaultExtension;
    APanel.setNameFieldStringValue(TopazDialogNSString(Name));
  end else if AKind = dkOpenFile then
    APanel.setNameFieldStringValue(TopazDialogNSString(Name));
end;

function TopazNSPanelResponse(APanel: NSSavePanel;
  AOwner: NSWindow; AOpenPanel: Boolean): NSInteger;
var
  Wait: TTopazDialogWait;
  Block: Pointer;
begin
  if not Assigned(AOwner) then
    Exit(APanel.runModal);
  TopazInitDialogWait(Wait);
  Block := nil;
  try
    Block := TopazMakeDialogBlock(@Wait, @TopazDialogFileCompletionInvoke);
    if AOpenPanel then
      TTopazNSOpenPanel(APanel).beginSheetModalForWindow_completionHandler(AOwner, Block)
    else
      TTopazNSSavePanel(APanel).beginSheetModalForWindow_completionHandler(AOwner, Block);
    TopazWaitForDialog(@Wait);
    Result := Wait.Response;
  finally
    if Assigned(Block) then
      TopazBlockRelease(Block);
    TopazReleaseDialogWait(Wait);
  end;
end;

function TopazGetPanelPaths(APanel: NSSavePanel;
  AOpenPanel: Boolean): TTopazDialogStrings;
var
  URLs: NSArray;
  I: SizeInt;
begin
  if AOpenPanel then begin
    URLs := NSOpenPanel(APanel).URLs;
    SetLength(Result, URLs.count);

    for I := 0 to High(Result) do
      Result[I] := TopazDialogString(NSURL(URLs.objectAtIndex(I)).path);
  end else begin
    SetLength(Result, 1);
    Result[0] := TopazDialogString(APanel.URL.path);
  end;
end;

function TopazShowFileDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Panel: NSSavePanel;
  OpenPanel: Boolean;
  OwnerWindow: NSWindow;
  PreviousAppearance: NSAppearance;
  Filter: TTopazDialogFilter;
  Response: SizeInt;
  Pool: NSAutoreleasePool;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  OpenPanel := AKind in [dkOpenFile, dkOpenFolder, dkSaveFolder];
  Pool := NSAutoreleasePool.alloc.init;
  Panel := nil;
  PreviousAppearance := nil;
  FillChar(Filter, SizeOf(Filter), 0);
  try
    if OpenPanel then
      Panel := NSOpenPanel.alloc.init
    else
      Panel := NSSavePanel.alloc.init;

    if not Assigned(Panel) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheNativeFileDialog));

    OwnerWindow := nil;

    if Assigned(AOptions.Owner) then
      OwnerWindow := NSWindow(AOptions.Owner^.Base.Handle);

    TopazDialogApplyOwnerAppearance(Panel, OwnerWindow, PreviousAppearance);
    Panel.setTitle(TopazDialogNSString(AOptions.Title));
    TopazConfigurePanelPath(Panel, AKind, AOptions);

    if OpenPanel then begin
      NSOpenPanel(Panel).setAllowsMultipleSelection(AOptions.Multiple and
        (AKind in [dkOpenFile, dkOpenFolder]));
      NSOpenPanel(Panel).setCanChooseFiles(AKind = dkOpenFile);
      NSOpenPanel(Panel).setCanChooseDirectories(AKind in [dkOpenFolder, dkSaveFolder]);
      NSSavePanel(Panel).setCanCreateDirectories(AKind = dkSaveFolder);

      if AKind = dkSaveFolder then
        NSSavePanel(Panel).setPrompt(TopazDialogNSString('Choose'));
      if (AKind in [dkOpenFile]) and (AOptions.Filter <> '') then
        Filter := TopazParseDialogFilter(AOptions.Filter)
      else if AOptions.Filter <> '' then
        raise EArgumentException.Create(
            TopazMessage(tmFileFiltersAreNotSupportedForFolder));
      if Filter.HasFilter then begin
        if Filter.AllowAny then
          NSSavePanel(Panel).setAllowedFileTypes(nil)
        else
          NSSavePanel(Panel).setAllowedFileTypes(Filter.FileTypes);
      end;
    end else begin
      NSSavePanel(Panel).setCanCreateDirectories(True);
      Filter := TopazParseDialogFilter(AOptions.Filter);
      if Filter.HasFilter then begin
        if Filter.AllowAny then
          NSSavePanel(Panel).setAllowedFileTypes(nil)
        else
          NSSavePanel(Panel).setAllowedFileTypes(Filter.FileTypes);
      end;
    end;

    Response := TopazNSPanelResponse(Panel, OwnerWindow, OpenPanel);

    if Response = NSModalResponseOK then begin
      Result.Paths := TopazGetPanelPaths(Panel, OpenPanel);

      if Length(Result.Paths) = 0 then
        raise EInvalidOperation.Create(
            TopazMessage(tmNativeFileDialogReturnedNoSelectedPath));

      for Response := 0 to High(Result.Paths) do
        if Result.Paths[Response] = '' then
          raise EInvalidOperation.Create(
              TopazMessage(tmNativeFileDialogReturnedAnEmptySelected));

      if (AKind = dkSaveFile) and (AOptions.DefaultExtension <> '') and
        (ExtractFileExt(Result.Paths[0]) = '') then
          Result.Paths[0] := Result.Paths[0] + '.' + AOptions.DefaultExtension;

      Result.Accepted := True;
      Result.Status := 'accepted';
    end else if Response <> 0 then
      raise EInvalidOperation.Create(
          TopazMessage(tmNativeFileDialogFailedResponse, [Response]));
  finally
    if Assigned(Panel) then
      Panel.release;
    Pool.release;
  end;
end;

function TopazRunAlert(Alert: NSAlert; AOwner: NSWindow): NSInteger;
var
  Wait: TTopazDialogWait;
  Block: Pointer;
begin
  if not Assigned(AOwner) then
    Exit(Alert.runModal);
  TopazInitDialogWait(Wait);
  Block := nil;
  try
    Block := TopazMakeDialogBlock(@Wait, @TopazDialogPanelCompletionInvoke);
    TTopazNSAlert(Alert).beginSheetModalForWindow_completionHandler(AOwner, Block);
    TopazWaitForDialog(@Wait);
    Result := Wait.Response;
  finally
    if Assigned(Block) then
      TopazBlockRelease(Block);
    TopazReleaseDialogWait(Wait);
  end;
end;

function TopazShowTaskDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Alert: NSAlert;
  AlertWindow: NSWindow;
  OwnerWindow: NSWindow;
  PreviousAppearance: NSAppearance;
  Buttons: NSArray;
  CloseButton: NSButton;
  CloseEnabled: Boolean;
  I: SizeInt;
  Response: NSInteger;
  Pool: NSAutoreleasePool;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  Pool := NSAutoreleasePool.alloc.init;
  Alert := NSAlert.alloc.init;
  AlertWindow := nil;
  CloseButton := nil;
  CloseEnabled := False;
  PreviousAppearance := nil;

  try
    if not Assigned(Alert) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheNativeTaskDialog));

    OwnerWindow := nil;

    if Assigned(AOptions.Owner) then
      OwnerWindow := NSWindow(AOptions.Owner^.Base.Handle);

    AlertWindow := Alert.window;
    CloseButton := AlertWindow.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON);
    CloseEnabled := CloseButton.isEnabled;

    if AOptions.CancelButton < 0 then
      CloseButton.setEnabled(False);

    TopazDialogApplyOwnerAppearance(AlertWindow, OwnerWindow, PreviousAppearance);
    Alert.setMessageText(TopazDialogNSString(AOptions.Title));
    Alert.setInformativeText(TopazDialogNSString(AOptions.Text + LineEnding + AOptions.Detail));
    Alert.setAlertStyle(NSInformationalAlertStyle);

    for I := 0 to High(AOptions.Buttons) do
      Alert.addButtonWithTitle(TopazDialogNSString(AOptions.Buttons[I]));

    Buttons := Alert.buttons;

    for I := 0 to High(AOptions.Buttons) do begin
      NSButton(Buttons.objectAtIndex(I)).setKeyEquivalent(TopazDialogNSString(''));

      if I = AOptions.DefaultButton then
        NSButton(Buttons.objectAtIndex(I)).setKeyEquivalent(TopazDialogUTF8Char(#13));
      if (I = AOptions.CancelButton) and (I <> AOptions.DefaultButton) then
        NSButton(Buttons.objectAtIndex(I)).setKeyEquivalent(TopazDialogUTF8Char(#27));
    end;

    Response := TopazRunAlert(Alert, OwnerWindow);

    if (Response >= NSAlertFirstButtonReturn) and
       (Response < NSAlertFirstButtonReturn + Length(AOptions.Buttons)) then begin
      Result.Button := Response - NSAlertFirstButtonReturn;
    end else if (Response = 0) and (AOptions.CancelButton >= 0) then
      Result.Button := AOptions.CancelButton
    else
      raise EInvalidOperation.Create(
          TopazMessage(tmTaskDialogEndedWithoutAConfiguredButton));

    Result.Accepted := Result.Button <> AOptions.CancelButton;

    if Result.Accepted then
      Result.Status := 'accepted';
    if not Result.Accepted then
      Result.Status := 'cancelled';
  finally
    if Assigned(AlertWindow) and Assigned(CloseButton) and
       (AOptions.CancelButton < 0) then
      CloseButton.setEnabled(CloseEnabled);

    TopazDialogRestoreAppearance(AlertWindow, PreviousAppearance);
    Alert.release;
    Pool.release;
  end;
end;

function TopazShowAuthenticationDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Context: TTopazLAContext;
  Wait: TTopazDialogWait;
  Block: Pointer;
  Policy: NSInteger;
  Error: NSError;
  StatusCode: NSInteger;
  Pool: NSAutoreleasePool;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'error';
  Pool := NSAutoreleasePool.alloc.init;
  Context := TTopazLAContext.alloc.init;
  try
    if not Assigned(Context) then
      raise EInvalidOperation.Create(
          TopazMessage(tmCouldNotCreateTheSystemAuthenticationContext));

    if AOptions.AllowFallback then
      Policy := TOPAZ_LA_POLICY_DEVICE_OWNER_AUTHENTICATION
    else
      Policy := TOPAZ_LA_POLICY_BIOMETRICS;

    Error := nil;
    if not Context.canEvaluatePolicy_error(Policy, @Error) then begin
      Result.Status := 'unavailable';
      exit;
    end;

    TopazInitDialogWait(Wait);
    Block := nil;
    try
      Block := TopazMakeDialogBlock(@Wait, @TopazDialogAuthCompletionInvoke);
      Context.evaluatePolicy_localizedReason_reply(Policy,
        TopazDialogNSString(AOptions.Text), Block);
      TopazWaitForDialog(@Wait);
      Result.Accepted := Wait.Succeeded;
      if Wait.Succeeded then
        Result.Status := 'accepted'
      else if Assigned(Wait.Error) then begin
        StatusCode := Wait.Error.code;
        if StatusCode = TOPAZ_LA_ERROR_AUTHENTICATION_FAILED then
          Result.Status := 'denied'
        else if (StatusCode = -3) or (StatusCode = TOPAZ_LA_ERROR_USER_CANCEL) or
          (StatusCode = TOPAZ_LA_ERROR_SYSTEM_CANCEL) or (StatusCode = TOPAZ_LA_ERROR_APP_CANCEL) then
            Result.Status := 'cancelled'
        else if (StatusCode <= -5) and (StatusCode >= -11) then
          Result.Status := 'unavailable'
        else
          raise EInvalidOperation.Create(TopazDialogString(Wait.Error.localizedDescription));
      end else
        raise EInvalidOperation.Create(
            TopazMessage(tmSystemAuthenticationFailedWithoutAnErrorResult));
    finally
      if Assigned(Block) then
        TopazBlockRelease(Block);
      TopazReleaseDialogWait(Wait);
    end;
  finally
    Context.invalidate;
    Context.release;
    Pool.release;
  end;
end;

function TopazShowPrintDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  PrintInfo: NSPrintInfo;
  SharedInfo: NSPrintInfo;
  Panel: NSPrintPanel;
  Target: TTopazPrintPanelTarget;
  OwnerWindow: NSWindow;
  PreviousAppearance: NSAppearance;
  Wait: TTopazDialogWait;
  Response: NSInteger;
  Pool: NSAutoreleasePool;
  WaitInitialized: Boolean;
begin
  Result := Default(TTopazDialogResult);
  Result.Status := 'cancelled';
  Result.Copies := AOptions.Copies;
  Result.FromPage := AOptions.FromPage;
  Result.ToPage := AOptions.ToPage;
  Pool := NSAutoreleasePool.alloc.init;
  PreviousAppearance := nil;
  PrintInfo := nil;
  Panel := nil;
  Target := nil;
  WaitInitialized := False;
  try
    SharedInfo := NSPrintInfo.sharedPrintInfo;
    PrintInfo := NSPrintInfo.alloc.initWithDictionary(SharedInfo.dictionary);

    if not Assigned(PrintInfo) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreatePrintSettings));

    PrintInfo.dictionary.setObject_forKey(NSNumber.numberWithInteger(AOptions.Copies).autorelease,
      NSPrintCopies);
    PrintInfo.dictionary.setObject_forKey(NSNumber.numberWithInteger(AOptions.FromPage).autorelease,
      NSPrintFirstPage);
    PrintInfo.dictionary.setObject_forKey(NSNumber.numberWithInteger(AOptions.ToPage).autorelease,
      NSPrintLastPage);
    Panel := NSPrintPanel.printPanel;

    if not Assigned(Panel) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheNativePrintPanel));

    OwnerWindow := nil;
    if Assigned(AOptions.Owner) then
        OwnerWindow := NSWindow(AOptions.Owner^.Base.Handle);

    if Assigned(OwnerWindow) then begin
      TopazInitDialogWait(Wait);
      WaitInitialized := True;
      Target := TTopazPrintPanelTarget.alloc.init;

      if not Assigned(Target) then
        raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateThePrintPanelCallback));

      Target.Wait := @Wait;
      TTopazNSPrintPanel(Panel).beginSheetWithPrintInfo_modalForWindow_delegate_didEndSelector_contextInfo(
        PrintInfo, OwnerWindow, Target, sel_registerName('printPanelDidEnd:returnCode:contextInfo:'),
        @Wait);
      TopazWaitForDialog(@Wait);
      Response := Wait.Response;
    end else
      Response := Panel.runModalWithPrintInfo(PrintInfo);
    if Response = NSModalResponseOK then begin
      Result.Copies := NSNumber(PrintInfo.dictionary.objectForKey(NSPrintCopies)).longValue;
      Result.FromPage := NSNumber(PrintInfo.dictionary.objectForKey(NSPrintFirstPage)).longValue;
      Result.ToPage := NSNumber(PrintInfo.dictionary.objectForKey(NSPrintLastPage)).longValue;

      if not Assigned(PrintInfo.printer) then
        raise EInvalidOperation.Create(TopazMessage(tmThePrintPanelReturnedNoPrinter));

      Result.Printer := TopazDialogString(PrintInfo.printer.name);

      if Result.Printer = '' then
        raise EInvalidOperation.Create(TopazMessage(tmThePrintPanelReturnedAnEmptyPrinter));

      Result.Accepted := True;
      Result.Status := 'accepted';
    end else if Response <> 0 then
      raise EInvalidOperation.Create(
          TopazMessage(tmPrintPanelFailedResponse, [Response]));
  finally
    if Assigned(Target) then
      Target.release;
    if WaitInitialized then
      TopazReleaseDialogWait(Wait);
    if Assigned(PrintInfo) then
      PrintInfo.release;

    Pool.release;
  end;
end;

function TopazShowColorDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Panel: NSColorPanel;
  OwnerWindow: NSWindow;
  PreviousAppearance: NSAppearance;
  OldFrame: NSRect;
  OldColor, SelectedColor: NSColor;
  OldCloseEnabled: Boolean;
  OldTitle: NSString;
  OldShowsAlpha: ObjCBOOL;
  Content, OldAccessory: NSView;
  AcceptButton, CancelButton: NSButton;
  Target: TTopazModalButtonTarget;
  Wait: TTopazDialogWait;
  CompletionBlock: Pointer;
  Response: NSInteger;
  Red, Green, Blue, Alpha: CGFloat;
  Pool: NSAutoreleasePool;
  WaitInitialized: Boolean;
begin
  Result := Default(TTopazDialogResult);
  Result.Color := AOptions.Color;
  Result.Status := 'cancelled';
  Pool := NSAutoreleasePool.alloc.init;
  Panel := NSColorPanel.sharedColorPanel;
  if not Assigned(Panel) then begin
    Pool.release;
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheNativeColorPanel));
  end;
  Target := nil;
  CompletionBlock := nil;
  AcceptButton := nil;
  CancelButton := nil;
  WaitInitialized := False;
  OldFrame := Panel.frame;
  OldColor := Panel.color.retain;
  OldTitle := Panel.title.retain;
  OldShowsAlpha := Panel.showsAlpha;
  OldAccessory := Panel.accessoryView.retain;
  Content := nil;
  OldCloseEnabled := Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).isEnabled;
  PreviousAppearance := nil;
  try
    OwnerWindow := nil;

    if Assigned(AOptions.Owner) then
      OwnerWindow := NSWindow(AOptions.Owner^.Base.Handle);

    TopazDialogApplyOwnerAppearance(Panel, OwnerWindow, PreviousAppearance);
    Panel.setTitle(TopazDialogNSString(AOptions.Title));
    Panel.setShowsAlpha(True);
    Panel.setColor(NSColor.colorWithCalibratedRed_green_blue_alpha(
      ((AOptions.Color shr 24) and $FF) / 255,
      ((AOptions.Color shr 16) and $FF) / 255,
      ((AOptions.Color shr 8) and $FF) / 255,
      (AOptions.Color and $FF) / 255));
    Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).setEnabled(False);
    Content := NSView.alloc.initWithFrame(NSMakeRect(0, 0,
      Panel.contentView.frame.size.width, 44));
    Content.setAutoresizingMask(NSViewWidthSizable);
    AcceptButton := NSButton.alloc.initWithFrame(NSMakeRect(
      Content.frame.size.width - 178, 7, 80, 30));
    CancelButton := NSButton.alloc.initWithFrame(NSMakeRect(
      Content.frame.size.width - 90, 7, 80, 30));
    AcceptButton.setTitle(TopazDialogNSString('OK'));
    CancelButton.setTitle(TopazDialogNSString('Cancel'));
    AcceptButton.setKeyEquivalent(TopazDialogUTF8Char(#13));
    CancelButton.setKeyEquivalent(TopazDialogUTF8Char(#27));
    AcceptButton.setTag(1);
    CancelButton.setTag(0);
    TopazInitDialogWait(Wait);
    WaitInitialized := True;
    Target := TTopazModalButtonTarget.alloc.init;

    if not Assigned(Target) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheColorPanelCallback));

    Target.Wait := @Wait;
    Target.Panel := Panel;
    Target.Owner := OwnerWindow;
    AcceptButton.setTarget(Target);
    CancelButton.setTarget(Target);
    AcceptButton.setAction(sel_registerName('topazDialogButtonPressed:'));
    CancelButton.setAction(sel_registerName('topazDialogButtonPressed:'));
    Content.addSubview(AcceptButton);
    Content.addSubview(CancelButton);
    AcceptButton.setAutoresizingMask(NSViewMinXMargin);
    CancelButton.setAutoresizingMask(NSViewMinXMargin);
    Panel.setAccessoryView(Content);

    if Assigned(OwnerWindow) then begin
      CompletionBlock := TopazMakeDialogBlock(@Wait, @TopazDialogPanelCompletionInvoke);
      TTopazNSWindow(OwnerWindow).beginSheet_completionHandler(Panel,
        CompletionBlock);
      TopazWaitForDialog(@Wait);
      Response := Wait.Response;
    end else
      Response := NSApplication.sharedApplication.runModalForWindow(Panel);
    if Response = 1 then begin
      SelectedColor := Panel.color.colorUsingColorSpaceName(NSCalibratedRGBColorSpace);

      if not Assigned(SelectedColor) then
        raise EInvalidOperation.Create(TopazMessage(tmCouldNotReadTheSelectedColor));

      Red := SelectedColor.redComponent;
      Green := SelectedColor.greenComponent;
      Blue := SelectedColor.blueComponent;
      Alpha := SelectedColor.alphaComponent;
      Result.Color := (Trunc(Red * 255 + 0.5) shl 24) or
        (Trunc(Green * 255 + 0.5) shl 16) or
        (Trunc(Blue * 255 + 0.5) shl 8) or Trunc(Alpha * 255 + 0.5);
      Result.Accepted := True;
      Result.Status := 'accepted';
    end else if Response <> 0 then
      raise EInvalidOperation.Create(
          TopazMessage(tmColorPanelFailedResponse, [Response]));
  finally
    if Assigned(AcceptButton) then
      AcceptButton.removeFromSuperview;
    if Assigned(CancelButton) then
      CancelButton.removeFromSuperview;
    if Assigned(Target) then
      Target.release;
    if Assigned(CompletionBlock) then
      TopazBlockRelease(CompletionBlock);
    if WaitInitialized then
      TopazReleaseDialogWait(Wait);
    if Assigned(AcceptButton) then
      AcceptButton.release;
    if Assigned(CancelButton) then
      CancelButton.release;

    Panel.setAccessoryView(OldAccessory);
    if Assigned(Content) then
      Content.release;
    if Assigned(OldAccessory) then
      OldAccessory.release;
    Panel.setFrame_display(OldFrame, True);
    Panel.setTitle(OldTitle);
    Panel.setShowsAlpha(OldShowsAlpha);
    Panel.orderOut(nil);
    Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).setEnabled(OldCloseEnabled);
    TopazDialogRestoreAppearance(Panel, PreviousAppearance);

    if not Result.Accepted then
      Panel.setColor(OldColor);
    if Assigned(OldColor) then
      OldColor.release;
    if Assigned(OldTitle) then
      OldTitle.release;

    Pool.release;
  end;
end;

function TopazShowFontDialog(const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Panel: NSFontPanel;
  FontManager: NSFontManager;
  OwnerWindow: NSWindow;
  PreviousAppearance: NSAppearance;
  OldFrame: NSRect;
  OldFont, SelectedFont: NSFont;
  OldTitle: NSString;
  OldCloseEnabled: Boolean;
  Content, OldAccessory: NSView;
  AcceptButton, CancelButton: NSButton;
  Target: TTopazModalButtonTarget;
  Wait: TTopazDialogWait;
  CompletionBlock: Pointer;
  Response: NSInteger;
  Traits: NSUInteger;
  Pool: NSAutoreleasePool;
  WaitInitialized: Boolean;
begin
  Result := Default(TTopazDialogResult);
  Result.FontName := AOptions.FontName;
  Result.FontSize := AOptions.FontSize;
  Result.Bold := AOptions.Bold;
  Result.Italic := AOptions.Italic;
  Result.Status := 'cancelled';
  Pool := NSAutoreleasePool.alloc.init;
  Panel := NSFontPanel.sharedFontPanel;

  if not Assigned(Panel) then begin
    Pool.release;
    raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheNativeFontPanel));
  end;

  FontManager := NSFontManager.sharedFontManager;
  OldFont := FontManager.selectedFont;

  if Assigned(OldFont) then
    OldFont.retain;

  OldFrame := Panel.frame;
  OldTitle := Panel.title.retain;
  OldAccessory := Panel.accessoryView.retain;
  Content := nil;
  OldCloseEnabled := Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).isEnabled;
  PreviousAppearance := nil;
  Target := nil;
  AcceptButton := nil;
  CancelButton := nil;
  CompletionBlock := nil;
  WaitInitialized := False;

  try
    OwnerWindow := nil;

    if Assigned(AOptions.Owner) then
      OwnerWindow := NSWindow(AOptions.Owner^.Base.Handle);

    TopazDialogApplyOwnerAppearance(Panel, OwnerWindow, PreviousAppearance);
    Panel.setTitle(TopazDialogNSString(AOptions.Title));
    SelectedFont := NSFont.fontWithName_size(TopazDialogNSString(AOptions.FontName),
      AOptions.FontSize);

    if not Assigned(SelectedFont) then
      raise EInvalidOperation.Create(
          TopazMessage(tmTheRequestedFontIsUnavailable, [AOptions.FontName]));
    if AOptions.Bold then
      SelectedFont := FontManager.convertFont_toHaveTrait(SelectedFont, NSBoldFontMask)
    else
      SelectedFont := FontManager.convertFont_toNotHaveTrait(SelectedFont, NSBoldFontMask);
    if AOptions.Italic then
      SelectedFont := FontManager.convertFont_toHaveTrait(SelectedFont, NSItalicFontMask)
    else
      SelectedFont := FontManager.convertFont_toNotHaveTrait(SelectedFont, NSItalicFontMask);
    if not Assigned(SelectedFont) then
      raise EInvalidOperation.Create(
          TopazMessage(tmCouldNotInitializeTheSelectedFontTraits));

    FontManager.setSelectedFont_isMultiple(SelectedFont, False);
    Panel.setPanelFont_isMultiple(SelectedFont, False);
    Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).setEnabled(False);
    Content := NSView.alloc.initWithFrame(NSMakeRect(0, 0,
      Panel.contentView.frame.size.width, 44));
    Content.setAutoresizingMask(NSViewWidthSizable);
    AcceptButton := NSButton.alloc.initWithFrame(NSMakeRect(
      Content.frame.size.width - 178, 7, 80, 30));
    CancelButton := NSButton.alloc.initWithFrame(NSMakeRect(
      Content.frame.size.width - 90, 7, 80, 30));
    AcceptButton.setTitle(TopazDialogNSString('OK'));
    CancelButton.setTitle(TopazDialogNSString('Cancel'));
    AcceptButton.setKeyEquivalent(TopazDialogUTF8Char(#13));
    CancelButton.setKeyEquivalent(TopazDialogUTF8Char(#27));
    AcceptButton.setTag(1);
    CancelButton.setTag(0);
    TopazInitDialogWait(Wait);
    WaitInitialized := True;
    Target := TTopazModalButtonTarget.alloc.init;

    if not Assigned(Target) then
      raise EInvalidOperation.Create(TopazMessage(tmCouldNotCreateTheFontPanelCallback));

    Target.Wait := @Wait;
    Target.Panel := Panel;
    Target.Owner := OwnerWindow;
    AcceptButton.setTarget(Target);
    CancelButton.setTarget(Target);
    AcceptButton.setAction(sel_registerName('topazDialogButtonPressed:'));
    CancelButton.setAction(sel_registerName('topazDialogButtonPressed:'));
    Content.addSubview(AcceptButton);
    Content.addSubview(CancelButton);
    AcceptButton.setAutoresizingMask(NSViewMinXMargin);
    CancelButton.setAutoresizingMask(NSViewMinXMargin);
    Panel.setAccessoryView(Content);

    if Assigned(OwnerWindow) then begin
      CompletionBlock := TopazMakeDialogBlock(@Wait, @TopazDialogPanelCompletionInvoke);
      TTopazNSWindow(OwnerWindow).beginSheet_completionHandler(Panel,
        CompletionBlock);
      TopazWaitForDialog(@Wait);
      Response := Wait.Response;
    end else
      Response := NSApplication.sharedApplication.runModalForWindow(Panel);
    if Response = 1 then begin
      SelectedFont := FontManager.selectedFont;

      if not Assigned(SelectedFont) then
        raise EInvalidOperation.Create(TopazMessage(tmCouldNotReadTheSelectedFont));

      Traits := FontManager.traitsOfFont(SelectedFont);
      Result.FontName := TopazDialogString(SelectedFont.fontName);
      Result.FontSize := SelectedFont.pointSize;

      if (Result.FontName = '') or (Result.FontSize <= 0) then
        raise EInvalidOperation.Create(
            TopazMessage(tmTheFontPanelReturnedInvalidFontSettings));

      Result.Bold := (Traits and NSBoldFontMask) <> 0;
      Result.Italic := (Traits and NSItalicFontMask) <> 0;
      Result.Accepted := True;
      Result.Status := 'accepted';
    end else if Response <> 0 then
      raise EInvalidOperation.Create(
          TopazMessage(tmFontPanelFailedResponse, [Response]));
  finally
    if Assigned(AcceptButton) then
      AcceptButton.removeFromSuperview;
    if Assigned(CancelButton) then
      CancelButton.removeFromSuperview;
    if Assigned(Target) then
      Target.release;
    if Assigned(CompletionBlock) then
      TopazBlockRelease(CompletionBlock);
    if WaitInitialized then
      TopazReleaseDialogWait(Wait);
    if Assigned(AcceptButton) then
      AcceptButton.release;
    if Assigned(CancelButton) then
      CancelButton.release;

    Panel.setAccessoryView(OldAccessory);
    if Assigned(Content) then
      Content.release;
    if Assigned(OldAccessory) then
      OldAccessory.release;
    Panel.setFrame_display(OldFrame, True);
    Panel.setTitle(OldTitle);
    Panel.orderOut(nil);
    Panel.standardWindowButton(TOPAZ_NS_WINDOW_CLOSE_BUTTON).setEnabled(OldCloseEnabled);
    TopazDialogRestoreAppearance(Panel, PreviousAppearance);

    if not Result.Accepted and Assigned(OldFont) then begin
      FontManager.setSelectedFont_isMultiple(OldFont, False);
      Panel.setPanelFont_isMultiple(OldFont, False);
    end;

    if Assigned(OldFont) then
      OldFont.release;
    if Assigned(OldTitle) then
      OldTitle.release;

    Pool.release;
  end;
end;

function NativeShowDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
begin
  case AKind of
    dkOpenFile, dkSaveFile, dkOpenFolder, dkSaveFolder:
      Result := TopazShowFileDialog(AKind, AOptions);
    dkPrint:
      Result := TopazShowPrintDialog(AOptions);
    dkAuthenticate:
      Result := TopazShowAuthenticationDialog(AOptions);
    dkColor:
      Result := TopazShowColorDialog(AOptions);
    dkTask:
      Result := TopazShowTaskDialog(AOptions);
    dkFont:
      Result := TopazShowFontDialog(AOptions);
  else
    raise EInvalidOperation.Create(TopazMessage(tmUnsupportedDialogKind));
  end;
end;
