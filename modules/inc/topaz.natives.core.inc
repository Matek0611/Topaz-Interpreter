{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

var
  LangNatives: TStringList = nil;
  LangNativeSeen: TStringList = nil;
  LangProject: TTopazASTProject = nil;
  LangExitRegistered: Boolean = False;
  LangParses: Integer = 0;

const
  LangCasedNames: array[0..375] of UnicodeString = (
    'ActionList', 'AddAction', 'AddChild', 'AddColumn', 'AddElement', 'AddGroup', 'AddIcon', 'AddItem', 'AddKeyframe',
    'AddMasked', 'AddMultiple', 'AddNamed', 'AddNode', 'AddPanel', 'AddRow', 'AddSeparator', 'AddTab', 'AddTask',
    'AnimateFrom', 'AppendText', 'ArcCos', 'ArcCot', 'ArcCovers', 'ArcCrd', 'ArcCsc', 'ArcExSec', 'ArcHav',
    'ArchitectureInfo', 'ArCosh', 'ArCoth', 'ArCsch', 'ArcSec', 'ArcSin', 'ArcSinc', 'ArcTan', 'ArcTo', 'ArcVers',
    'ArExSech', 'ArHCovers', 'ArHCrd', 'ArHHav', 'ArHVers', 'ArSech', 'ArSinh', 'ArSinhc', 'ArTanh', 'AssertFalse',
    'AssertTrue', 'AttributeCount', 'AttributeValue', 'AutoMap', 'Base64Decode', 'Base64Encode', 'BeginMove',
    'BeginPath', 'BeginUpdate', 'CallMethod', 'CallOriginalFunction', 'CallOriginalMethod', 'CenterOnMonitor',
    'ChangeExt', 'CharCode', 'CheckBox', 'CheckMonoTimer', 'ClearFunctionHook', 'ClearKeyframes', 'ClearMethodHook',
    'ClearShadow', 'ClearTasks', 'ClipPath', 'ClipRect', 'ClosePath', 'ComboBox', 'ConfigDir', 'ConsoleSink',
    'ContextMenu', 'CopyFile', 'CpuInfo', 'CpuTopology', 'CreateDir', 'CreateInstance', 'CurveTo', 'CustomControl',
    'DateTime', 'DegToGrad', 'DegToRad', 'DiagnosticsAsync', 'DirName', 'Double2x2', 'Double3x3', 'DrawBox',
    'DrawGrayImage', 'DrawImage', 'DrawLine', 'DrawRichText', 'DrawText', 'EndUpdate', 'EnsureRange', 'EnumNames',
    'EnumParse', 'EventInfo', 'ExePath', 'ExitCode', 'FAbs', 'FadeIn', 'FileName', 'FilePath', 'FileSink', 'FileStream',
    'FillEllipse', 'FillGradient', 'FillPath', 'FillRect', 'FixedClock', 'FoldMap', 'FoldMapAsync', 'FontFamilies',
    'FromCharCode', 'FunctionType', 'GetAttributes', 'GetBitmap', 'GetClipboardRtf', 'GetClipboardText',
    'GetEventNames', 'GetFieldValue', 'GetFunction', 'GetFunctionCode', 'GetGraphic', 'GetIcon', 'GetImage',
    'GetMethodAttributes', 'GetMethodNames', 'GetMethodSignature', 'GetModuleConstants', 'GetModuleFunctions',
    'GetModuleMembers', 'GetModuleType', 'GetModuleTypes', 'GetModuleVariables', 'GetPropertyAttributes',
    'GetPropertyNames', 'GetPropertyType', 'GetPropertyValue', 'GetWorkArea', 'Golden_Ratio', 'GpuInfo', 'GpuList',
    'GpuMemoryInfo', 'GradToDeg', 'GradToRad', 'GraphicList', 'GroupBox', 'GuiAlignment', 'GuiBase', 'GuiDisplay',
    'GuiEvent', 'GuiEvents', 'GuiFlexDirection', 'GuiFlexWrap', 'GuiHandle', 'GuiJustifyContent', 'GuiOverflow',
    'GuiPosition', 'GuiScrollBarColors', 'GuiTextSize', 'HasHandler', 'HashFile', 'HasHint', 'HasTerminal',
    'HasVisibleText', 'HCovers', 'HCrd', 'HexDecode', 'HexEncode', 'HHav', 'HintMessage', 'HmacSha256', 'HomeDir',
    'HtmlEscape', 'HtmlUnescape', 'HVers', 'IndexOf', 'InRange', 'IntersectsDirty', 'InvalidateArea', 'InvokeMethod',
    'IsActive', 'IsAnimating', 'IsDarkMode', 'IsDir', 'IsDone', 'IsEnum', 'IsFinite', 'IsInfinite', 'IsNaN',
    'IsRecordType', 'IsRunning', 'IsValid', 'IsZoomed', 'JoinLines', 'JoinRange', 'JsonFormatter', 'JsonKind',
    'KeyPressed', 'LastError', 'LayersAsync', 'ReferencesAsync', 'LineTo', 'ListBox', 'ListDirs', 'ListenTls', 'ListFiles', 'ListView',
    'LnGamma', 'LoadFromBase64', 'LoadFromBytes', 'LoadFromFile', 'LoadFromHex', 'LoadFromText', 'LogN',
    'MatrixMultiply', 'MeasureRun', 'MeasureTextSize', 'MeasureTextWidth', 'MeasureWords', 'MediaPlayer', 'MemorySink',
    'MemoryStream', 'MemoryUsed', 'MenuItem', 'MonoTime', 'MoveTo', 'NaN', 'NativeToast', 'NativeToastSupported',
    'NavigationKey', 'Negative_Infinity', 'NextWait', 'NormalizeDegrees', 'OpenFile', 'OpenFolder', 'OpenPath',
    'OpenUrl', 'OsInfo', 'OsName', 'PackageInfo', 'PackagesDir', 'ParamHints', 'PlaceholdersMatch', 'PrintLine',
    'ProcessResult', 'ProgressBar', 'QuadTo', 'RadioButton', 'RadToDeg', 'RadToGrad', 'RandomBytes', 'RandomGenerator',
    'RandomHex', 'ReadOutput', 'ReadText', 'ReflectionAttributes', 'ReflectionNames', 'RegexMatch', 'RegexMatches',
    'RelativeToParent', 'RemoveChild', 'RemoveElement', 'RemoveTab', 'RemoveTree', 'ReplaceIcon',
    'RequestAnimationFrame', 'ResetMonoTimer', 'ResizeTerminal', 'RespondEx', 'ResType', 'SameInstance', 'SameType',
    'SaveFile', 'SaveFolder', 'SaveToBase64', 'SaveToBytes', 'SaveToFile', 'SaveToHex', 'SaveToText', 'ScanCode',
    'ScanLine', 'ScriptPath', 'ScrollView', 'SendNativeMessage', 'SetAnimationOpacity', 'SetCaptionAreas', 'SetCell',
    'SetClipboardRich', 'SetClipboardText', 'SetCwd', 'SetEnv', 'SetEventHandler', 'SetFunctionHook', 'SetGraphicList',
    'SetGroup', 'SetImage', 'SetMethodHook', 'SetNode', 'SetOpacity', 'SetOverlay', 'SetPanel', 'SetPropertyValue',
    'SetShadow', 'SetSize', 'SetTheme', 'SetTitlebarCaption', 'SetTitlebarHeight', 'SetTranslation', 'SetTranslations',
    'ShowAtScreen', 'ShowHintRelative', 'ShowRelative', 'ShowToolRelative', 'Silver_Ratio', 'SpinEdit', 'SplitLines',
    'StartTerminal', 'StatusBar', 'StopAnimation', 'StrokeEllipse', 'StrokePath', 'StrokeRect', 'SymbolAt',
    'SystemClock', 'SystemInfo', 'SystemInfoIntegerResult', 'TabControl', 'TempDir', 'TextBlock', 'TextBox',
    'TextFormatter', 'TextLabel', 'TextReader', 'TextWriter', 'TitlebarMetrics', 'ToggleFullScreen', 'ToggleSwitch',
    'ToggleZoom', 'ToGraphic', 'ToolBar', 'TrayIcon', 'TreeView', 'TuiAlign', 'TuiButton', 'TuiCheckBox', 'TuiEvent',
    'TuiEventKind', 'TuiKey', 'TuiLabel', 'TuiLineStyle', 'TuiListView', 'TuiMemo', 'TuiMouseButton', 'TuiProgressBar',
    'TuiTextBox', 'TuiTextStyle', 'TuiTextStyles', 'TuiTheme', 'TuiVerticalAlign', 'TypeDisplayName', 'TypeName',
    'TypeValueName', 'UrlDecode', 'UrlEncode', 'VersionInfo', 'VideoView', 'WordAt', 'WordBlob', 'WriteInput',
    'WriteText');

function LangPretty(const AUpper: UnicodeString): UnicodeString;
var
  Low, High, Middle, Order: SizeInt;
begin
  Result := AUpper;
  if (Length(Result) = 0) or (Result <> TopazUpperCase(Result)) then
    exit;
  Low := 0;
  High := Length(LangCasedNames) - 1;
  while Low <= High do begin
    Middle := (Low + High) div 2;
    Order := CompareStr(TopazUpperCase(LangCasedNames[Middle]), AUpper);
    if Order = 0 then
      exit(LangCasedNames[Middle]);
    if Order < 0 then
      Low := Middle + 1
    else
      High := Middle - 1;
  end;
  Result := UpCase(Result[1]) + LowerCase(Copy(Result, 2, MaxInt));
end;

procedure LangRegisterNative(const AModule, AName: UnicodeString; const ANames: array of UnicodeString;
  const ATypes: array of UnicodeString; const AReturn: UnicodeString);
var
  Params, Sig: UnicodeString;
  I: SizeInt;
begin
  if LangNatives = nil then
    LangNatives := TStringList.Create;
  if LangNativeSeen = nil then begin
    LangNativeSeen := TStringList.Create;
    LangNativeSeen.Sorted := True;
    LangNativeSeen.CaseSensitive := True;
    LangNativeSeen.Duplicates := dupIgnore;
  end;
  Params := '';
  for I := 0 to High(ANames) do begin
    if I > 0 then
      Params := Params + ', ';
    Params := Params + LangPretty(ANames[I]) + ': ' + ATypes[I];
  end;
  Sig := 'function ' + AName + '(' + Params + ')';
  if AReturn <> '' then
    Sig := Sig + ': ' + AReturn;
  Sig := AModule + '|' + AName + '|' + Sig + '|' + Params + '|' + AReturn;
  I := LangNativeSeen.Count;
  LangNativeSeen.Add(UTF8Encode(Sig));
  if LangNativeSeen.Count > I then
    LangNatives.Add(UTF8Encode(Sig));
end;

function SysTypeLabel(AVM: TTopazXVirtualMachine; AType: TTopazXType): UnicodeString;
begin
  Result := '';
  if AType = nil then
    exit;

  if AType = AVM.BasicTypeByKind(okUnicodeString) then
    Result := 'String'
  else if AType = AVM.BasicTypeByKind(okInt64) then
    Result := 'Integer'
  else if AType = AVM.BasicTypeByKind(okBoolean) then
    Result := 'Boolean'
  else if AType = TTopazXType(AVM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))) then
    Result := 'array of String'
  else if AType.SourceName <> '' then
    Result := AType.SourceName
  else
    Result := LangPretty(AType.Name);
end;

procedure SysAddFunc(AVM: TTopazVirtualMachineBase; const AModule, AName: UnicodeString;
  ACode: TTopazXFunctionOverloadCodePtr; const ANames: array of UnicodeString;
  const ATypes: array of TTopazXType; AReturn: TTopazXType; ADefaults: SizeInt = 0);
var
  VM: TTopazXVirtualMachine;
  Proto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  DefaultValue: TTopazXObject;
  K: SizeInt;
  Labels: array of UnicodeString;
begin
  VM := TTopazXVirtualMachine(AVM);
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Labels := nil;
  SetLength(Labels, Length(ANames));
  for K := 0 to High(ANames) do begin
    if K >= Length(ANames) - ADefaults then begin
      DefaultValue := ATypes[K].DefaultValue;
      if Assigned(DefaultValue) and DefaultValue.IsManaged then
        VM.GC.AddRoot(DefaultValue);
      Proto.AddParam(ANames[K], TTopazFunctionPrototypeParamProperty.Create(ATypes[K], prfConst,
        DefaultValue));
    end else
      Proto.AddParam(ANames[K], TTopazFunctionPrototypeParamProperty.Create(ATypes[K], prfConst));
    Labels[K] := SysTypeLabel(VM, ATypes[K]);
  end;
  LangRegisterNative(AModule, LangPretty(AName), ANames, Labels, SysTypeLabel(VM, AReturn));
  Proto.ReturnXType := AReturn;
  Proto.UpdateHash;
  Func := TTopazXFunction.Create(AName);
  Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
  Overload.Prototype := Proto;
  if VM.Modules[Hash(AModule)].Globals.FindOnly(Func.NameHash) then begin
    Func.Free;
    Func := TTopazXFunction(VM.Modules[Hash(AModule)].Globals[Hash(TopazUpperCase(AName))]);
    Func.Overloads.Add(Overload);
    exit;
  end;
  Func.Overloads.Add(Overload);
  VM.Modules[Hash(AModule)].AddVariable(Func);
end;

function SysUtf8(const AArgs: TTopazXObjectArray; AIndex: SizeInt): RawByteString;
begin
  Result := RawByteString(UTF8Encode(TextArg(AArgs, AIndex)));
end;

function EncBase64Encode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(EncodeStringBase64(String(SysUtf8(AArguments, 0)))));
end;

function EncBase64Decode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: String;
begin
  Result := True;
  try
    Text := DecodeStringBase64(String(SysUtf8(AArguments, 0)), False);
  except
    Text := '';
  end;
  AResult := SysStr(AVM, TopazUTF8Decode(Text));
end;

function EncHexEncode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
  Text: UnicodeString;
  I: SizeInt;
begin
  Result := True;
  Raw := SysUtf8(AArguments, 0);
  Text := '';
  for I := 1 to Length(Raw) do
    Text := Text + UnicodeString(LowerCase(IntToHex(Ord(Raw[I]), 2)));
  AResult := SysStr(AVM, Text);
end;

function EncHexDecode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Hex: String;
  Raw: RawByteString;
  I: SizeInt;
  Value: LongInt;
begin
  Result := True;
  Hex := String(SysUtf8(AArguments, 0));
  Raw := '';
  I := 1;
  while I < Length(Hex) do begin
    if not TryStrToInt('$' + Copy(Hex, I, 2), Value) then begin
      Raw := '';
      break;
    end;
    Raw := Raw + Chr(Value);
    Inc(I, 2);
  end;
  AResult := SysStr(AVM, TopazUTF8Decode(Raw));
end;

function EncUrlEncode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
  Text: String;
  I: SizeInt;
begin
  Result := True;
  Raw := SysUtf8(AArguments, 0);
  Text := '';
  for I := 1 to Length(Raw) do
    if Raw[I] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'] then
      Text := Text + Raw[I]
    else
      Text := Text + '%' + IntToHex(Ord(Raw[I]), 2);
  AResult := SysStr(AVM, TopazUTF8Decode(Text));
end;

function EncUrlDecode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw, Text: RawByteString;
  I: SizeInt;
  Value: LongInt;
begin
  Result := True;
  Raw := SysUtf8(AArguments, 0);
  Text := '';
  I := 1;
  while I <= Length(Raw) do begin
    if (Raw[I] = '%') and (I + 2 <= Length(Raw)) and TryStrToInt('$' + Copy(Raw, I + 1, 2), Value) then begin
      Text := Text + Chr(Value);
      Inc(I, 3);
    end else begin
      if Raw[I] = '+' then
        Text := Text + ' '
      else
        Text := Text + Raw[I];
      Inc(I);
    end;
  end;
  AResult := SysStr(AVM, TopazUTF8Decode(Text));
end;

function EncHtmlEscape(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  Text := UnicodeStringReplace(Text, '&', '&amp;', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '<', '&lt;', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '>', '&gt;', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '"', '&quot;', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '''', '&#39;', [rfReplaceAll]);
  AResult := SysStr(AVM, Text);
end;

function EncHtmlUnescape(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  Text := UnicodeStringReplace(Text, '&lt;', '<', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '&gt;', '>', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '&quot;', '"', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '&#39;', '''', [rfReplaceAll]);
  Text := UnicodeStringReplace(Text, '&amp;', '&', [rfReplaceAll]);
  AResult := SysStr(AVM, Text);
end;

procedure RegisterStdEncoding(AVM: TTopazVirtualMachineBase);
var
  S: TTopazXType;
begin
  S := TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString);
  SysAddFunc(AVM, 'CORE.ENCODING', 'BASE64ENCODE', @EncBase64Encode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'BASE64DECODE', @EncBase64Decode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'HEXENCODE', @EncHexEncode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'HEXDECODE', @EncHexDecode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'URLENCODE', @EncUrlEncode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'URLDECODE', @EncUrlDecode, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'HTMLESCAPE', @EncHtmlEscape, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.ENCODING', 'HTMLUNESCAPE', @EncHtmlUnescape, ['TEXT'], [S], S);
end;

type
  TSha256Digest = array[0..31] of Byte;

function CryptoSha256(const AData: RawByteString): TSha256Digest;
const
  K: array[0..63] of LongWord = (
    $428a2f98, $71374491, $b5c0fbcf, $e9b5dba5, $3956c25b, $59f111f1, $923f82a4, $ab1c5ed5,
    $d807aa98, $12835b01, $243185be, $550c7dc3, $72be5d74, $80deb1fe, $9bdc06a7, $c19bf174,
    $e49b69c1, $efbe4786, $0fc19dc6, $240ca1cc, $2de92c6f, $4a7484aa, $5cb0a9dc, $76f988da,
    $983e5152, $a831c66d, $b00327c8, $bf597fc7, $c6e00bf3, $d5a79147, $06ca6351, $14292967,
    $27b70a85, $2e1b2138, $4d2c6dfc, $53380d13, $650a7354, $766a0abb, $81c2c92e, $92722c85,
    $a2bfe8a1, $a81a664b, $c24b8b70, $c76c51a3, $d192e819, $d6990624, $f40e3585, $106aa070,
    $19a4c116, $1e376c08, $2748774c, $34b0bcb5, $391c0cb3, $4ed8aa4a, $5b9cca4f, $682e6ff3,
    $748f82ee, $78a5636f, $84c87814, $8cc70208, $90befffa, $a4506ceb, $bef9a3f7, $c67178f2);
var
  H: array[0..7] of LongWord;
  W: array[0..63] of LongWord;
  Msg: RawByteString;
  BitLen: QWord;
  Block, I, J: SizeInt;
  A, B, C, D, E, F, G, HH, T1, T2: LongWord;

  function Rotr(X: LongWord; N: Integer): LongWord; inline;
  begin
    Result := (X shr N) or (X shl (32 - N));
  end;

begin
  H[0] := $6a09e667;
  H[1] := $bb67ae85;
  H[2] := $3c6ef372;
  H[3] := $a54ff53a;
  H[4] := $510e527f;
  H[5] := $9b05688c;
  H[6] := $1f83d9ab;
  H[7] := $5be0cd19;
  BitLen := QWord(Length(AData)) * 8;
  Msg := AData + #$80;
  while (Length(Msg) mod 64) <> 56 do
    Msg := Msg + #0;
  for I := 7 downto 0 do
    Msg := Msg + Chr((BitLen shr (I * 8)) and $FF);
  for Block := 0 to (Length(Msg) div 64) - 1 do begin
    for I := 0 to 15 do
      W[I] := (LongWord(Ord(Msg[Block * 64 + I * 4 + 1])) shl 24) or
              (LongWord(Ord(Msg[Block * 64 + I * 4 + 2])) shl 16) or
              (LongWord(Ord(Msg[Block * 64 + I * 4 + 3])) shl 8) or
              LongWord(Ord(Msg[Block * 64 + I * 4 + 4]));
    for I := 16 to 63 do
      W[I] := (Rotr(W[I - 2], 17) xor Rotr(W[I - 2], 19) xor (W[I - 2] shr 10)) + W[I - 7] +
              (Rotr(W[I - 15], 7) xor Rotr(W[I - 15], 18) xor (W[I - 15] shr 3)) + W[I - 16];
    A := H[0];
    B := H[1];
    C := H[2];
    D := H[3];
    E := H[4];
    F := H[5];
    G := H[6];
    HH := H[7];
    for I := 0 to 63 do begin
      T1 := HH + (Rotr(E, 6) xor Rotr(E, 11) xor Rotr(E, 25)) + ((E and F) xor ((not E) and G)) + K[I] + W[I];
      T2 := (Rotr(A, 2) xor Rotr(A, 13) xor Rotr(A, 22)) + ((A and B) xor (A and C) xor (B and C));
      HH := G;
      G := F;
      F := E;
      E := D + T1;
      D := C;
      C := B;
      B := A;
      A := T1 + T2;
    end;
    H[0] += A;
    H[1] += B;
    H[2] += C;
    H[3] += D;
    H[4] += E;
    H[5] += F;
    H[6] += G;
    H[7] += HH;
  end;
  for I := 0 to 7 do
    for J := 0 to 3 do
      Result[I * 4 + J] := (H[I] shr (24 - J * 8)) and $FF;
end;

function CryptoHex(const ABytes: array of Byte): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  for I := 0 to High(ABytes) do
    Result := Result + UnicodeString(LowerCase(IntToHex(ABytes[I], 2)));
end;

function CryptoHmacSha256(const AKey, AData: RawByteString): TSha256Digest;
var
  Key, Inner, Outer: RawByteString;
  Digest: TSha256Digest;
  I: SizeInt;
begin
  Key := AKey;
  if Length(Key) > 64 then begin
    Digest := CryptoSha256(Key);
    SetString(Key, PChar(@Digest[0]), 32);
  end;
  while Length(Key) < 64 do
    Key := Key + #0;
  Inner := '';
  Outer := '';
  for I := 1 to 64 do begin
    Inner := Inner + Chr(Ord(Key[I]) xor $36);
    Outer := Outer + Chr(Ord(Key[I]) xor $5C);
  end;
  Digest := CryptoSha256(Inner + AData);
  SetString(Key, PChar(@Digest[0]), 32);
  Result := CryptoSha256(Outer + Key);
end;

function CryptoDigestOf(const AAlgorithm: String; const AData: RawByteString): UnicodeString;
var
  Sha256: TSha256Digest;
  Sha1Digest: TSHA1Digest;
  Md5Digest: TMDDigest;
  Bytes: array of Byte;
  I: SizeInt;
begin
  Result := '';
  if AAlgorithm = 'sha256' then begin
    Sha256 := CryptoSha256(AData);
    Result := CryptoHex(Sha256);
  end else if AAlgorithm = 'sha1' then begin
    Sha1Digest := SHA1String(AData);
    SetLength(Bytes, 20);
    for I := 0 to 19 do
      Bytes[I] := Sha1Digest[I];
    Result := CryptoHex(Bytes);
  end else if AAlgorithm = 'md5' then begin
    Md5Digest := MD5String(AData);
    SetLength(Bytes, 16);
    for I := 0 to 15 do
      Bytes[I] := Md5Digest[I];
    Result := CryptoHex(Bytes);
  end;
end;

function CryptoMd5(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, CryptoDigestOf('md5', SysUtf8(AArguments, 0)));
end;

function CryptoSha1(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, CryptoDigestOf('sha1', SysUtf8(AArguments, 0)));
end;

function CryptoSha256Text(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, CryptoDigestOf('sha256', SysUtf8(AArguments, 0)));
end;

function CryptoHmac(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Digest: TSha256Digest;
begin
  Result := True;
  Digest := CryptoHmacSha256(SysUtf8(AArguments, 0), SysUtf8(AArguments, 1));
  AResult := SysStr(AVM, CryptoHex(Digest));
end;

function CryptoHashFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
  Algo: String;
begin
  Result := True;
  Algo := LowerCase(String(SysUtf8(AArguments, 1)));
  if (Algo <> 'md5') and (Algo <> 'sha1') then
    Algo := 'sha256';
  if SysReadFile(SysPath(AArguments, 0), Raw) then
    AResult := SysStr(AVM, CryptoDigestOf(Algo, Raw))
  else
    AResult := SysStr(AVM, '');
end;

function CryptoUuid(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Id: TGUID;
begin
  Result := True;
  CreateGUID(Id);
  AResult := SysStr(AVM, UnicodeString(LowerCase(Copy(GUIDToString(Id), 2, 36))));
end;

function CryptoRandomHex(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Count, I: Int64;
  Text: UnicodeString;
begin
  Result := True;
  Count := TextInt(AArguments, 0);
  if Count < 0 then
    Count := 0;
  if Count > 4096 then
    Count := 4096;
  Text := '';
  for I := 1 to Count do
    Text := Text + UnicodeString(LowerCase(IntToHex(Random(256), 2)));
  AResult := SysStr(AVM, Text);
end;

procedure RegisterStdCrypto(AVM: TTopazVirtualMachineBase);
var
  S, I: TTopazXType;
begin
  S := TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString);
  I := TTopazXVirtualMachine(AVM).BasicTypeByKind(okInt64);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'MD5', @CryptoMd5, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'SHA1', @CryptoSha1, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'SHA256', @CryptoSha256Text, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'HMACSHA256', @CryptoHmac, ['KEY', 'TEXT'], [S, S], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'HASHFILE', @CryptoHashFile, ['PATH', 'ALGORITHM'], [S, S], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'UUID', @CryptoUuid, [], [], S);
  SysAddFunc(AVM, 'CORE.CRYPTO', 'RANDOMHEX', @CryptoRandomHex, ['BYTES'], [I], S);
end;

function DTFromDateTime(AValue: TDateTime): Int64;
begin
  Result := Round((AValue - UnixDateDelta) * 86400000.0);
end;

function DTToDateTime(AMillis: Int64): TDateTime;
begin
  Result := AMillis / 86400000.0 + UnixDateDelta;
end;

function DTNow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, DTFromDateTime(LocalTimeToUniversal(Now)));
end;

function DTFormat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Moment: TDateTime;
  Pattern: String;
begin
  Result := True;
  Moment := DTToDateTime(TextInt(AArguments, 0));
  Pattern := String(SysUtf8(AArguments, 1));
  if LowerCase(String(SysUtf8(AArguments, 2))) <> 'utc' then
    Moment := UniversalTimeToLocal(Moment);
  if Pattern = '' then
    Pattern := 'yyyy-mm-dd hh:nn:ss';
  AResult := SysStr(AVM, TopazUTF8Decode(FormatDateTime(Pattern, Moment)));
end;

function DTIso(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(FormatDateTime('yyyy-mm-dd"T"hh:nn:ss.zzz"Z"',
    DTToDateTime(TextInt(AArguments, 0)))));
end;

function DTParse(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Moment: TDateTime;
  Pattern, Text: String;
begin
  Result := True;
  Text := String(SysUtf8(AArguments, 0));
  Pattern := String(SysUtf8(AArguments, 1));
  if Pattern = '' then
    Pattern := 'yyyy-mm-dd hh:nn:ss';
  try
    Moment := ScanDateTime(Pattern, Text);
    AResult := SysInt(AVM, DTFromDateTime(LocalTimeToUniversal(Moment)));
  except
    AResult := SysInt(AVM, -1);
  end;
end;

function DTPart(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Moment: TDateTime;
  Name: String;
  Y, M, D, H, N, S, MS: Word;
begin
  Result := True;
  Moment := UniversalTimeToLocal(DTToDateTime(TextInt(AArguments, 0)));
  Name := LowerCase(String(SysUtf8(AArguments, 1)));
  DecodeDate(Moment, Y, M, D);
  DecodeTime(Moment, H, N, S, MS);
  if Name = 'year' then
    AResult := SysInt(AVM, Y)
  else if Name = 'month' then
    AResult := SysInt(AVM, M)
  else if Name = 'day' then
    AResult := SysInt(AVM, D)
  else if Name = 'hour' then
    AResult := SysInt(AVM, H)
  else if Name = 'minute' then
    AResult := SysInt(AVM, N)
  else if Name = 'second' then
    AResult := SysInt(AVM, S)
  else if Name = 'millisecond' then
    AResult := SysInt(AVM, MS)
  else if Name = 'weekday' then
    AResult := SysInt(AVM, DayOfWeek(Moment) - 1)
  else if Name = 'dayofyear' then
    AResult := SysInt(AVM, DayOfTheYear(Moment))
  else
    AResult := SysInt(AVM, -1);
end;

function DTAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Moment: TDateTime;
  Name: String;
  Count: Int64;
begin
  Result := True;
  Moment := DTToDateTime(TextInt(AArguments, 0));
  Name := LowerCase(String(SysUtf8(AArguments, 1)));
  Count := TextInt(AArguments, 2);
  if Name = 'year' then
    Moment := IncYear(Moment, Count)
  else if Name = 'month' then
    Moment := IncMonth(Moment, Count)
  else if Name = 'day' then
    Moment := Moment + Count
  else if Name = 'hour' then
    Moment := Moment + Count / 24
  else if Name = 'minute' then
    Moment := Moment + Count / 1440
  else if Name = 'second' then
    Moment := Moment + Count / 86400
  else if Name = 'millisecond' then
    Moment := Moment + Count / 86400000.0;
  AResult := SysInt(AVM, DTFromDateTime(Moment));
end;

function DTOffset(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, Round((Now - LocalTimeToUniversal(Now)) * 1440));
end;

procedure RegisterStdDateTime(AVM: TTopazVirtualMachineBase);
var
  S, I: TTopazXType;
begin
  S := TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString);
  I := TTopazXVirtualMachine(AVM).BasicTypeByKind(okInt64);
  SysAddFunc(AVM, 'CORE.DATETIME', 'NOW', @DTNow, [], [], I);
  SysAddFunc(AVM, 'CORE.DATETIME', 'FORMAT', @DTFormat, ['MILLIS', 'PATTERN', 'ZONE'], [I, S, S], S);
  SysAddFunc(AVM, 'CORE.DATETIME', 'ISO', @DTIso, ['MILLIS'], [I], S);
  SysAddFunc(AVM, 'CORE.DATETIME', 'PARSE', @DTParse, ['TEXT', 'PATTERN'], [S, S], I);
  SysAddFunc(AVM, 'CORE.DATETIME', 'PART', @DTPart, ['MILLIS', 'NAME'], [I, S], I);
  SysAddFunc(AVM, 'CORE.DATETIME', 'ADD', @DTAdd, ['MILLIS', 'UNIT', 'COUNT'], [I, S, I], I);
  SysAddFunc(AVM, 'CORE.DATETIME', 'OFFSET', @DTOffset, [], [], I);
end;

function StoragePath(const AApp: String): String;
var
  Name: String;
  I: SizeInt;
begin
  Name := '';
  for I := 1 to Length(AApp) do
    if AApp[I] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.'] then
      Name := Name + AApp[I]
    else
      Name := Name + '_';
  if Name = '' then
    Name := 'app';
  Result := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(GetAppConfigDir(False))) + Name +
    '.cfg';
end;

function StorageEscape(const AText: String): String;
begin
  Result := StringReplace(StringReplace(StringReplace(AText, '\', '\\', [rfReplaceAll]),
    #10, '\n', [rfReplaceAll]), #13, '\r', [rfReplaceAll]);
end;

function StorageUnescape(const AText: String): String;
var
  I: SizeInt;
begin
  Result := '';
  I := 1;
  while I <= Length(AText) do begin
    if (AText[I] = '\') and (I < Length(AText)) then begin
      Inc(I);
      case AText[I] of
        'n': Result := Result + #10;
        'r': Result := Result + #13;
      else
        Result := Result + AText[I];
      end;
    end else
      Result := Result + AText[I];
    Inc(I);
  end;
end;

procedure StorageLoad(const AApp: String; AList: TStringList);
var
  Raw: RawByteString;
begin
  AList.Clear;
  if FileExists(StoragePath(AApp)) and SysReadFile(StoragePath(AApp), Raw) then
    AList.Text := String(Raw);
end;

function StorageSave(const AApp: String; AList: TStringList): Boolean;
begin
  ForceDirectories(ExtractFilePath(StoragePath(AApp)));
  Result := SysWriteFile(StoragePath(AApp), RawByteString(AList.Text), False);
end;

function StorageGet(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  List: TStringList;
  Key, Line: String;
  Found: Boolean;
begin
  Result := True;
  List := TStringList.Create;
  try
    StorageLoad(String(SysUtf8(AArguments, 0)), List);
    Key := StorageEscape(String(SysUtf8(AArguments, 1))) + '=';
    Found := False;
    for Line in List do
      if Copy(Line, 1, Length(Key)) = Key then begin
        AResult := SysStr(AVM, TopazUTF8Decode(StorageUnescape(Copy(Line, Length(Key) + 1, MaxInt))));
        Found := True;
        break;
      end;
    if not Found then
      AResult := SysStr(AVM, TextArg(AArguments, 2));
  finally
    List.Free;
  end;
end;

function StorageSet(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  List: TStringList;
  App, Key: String;
  I: SizeInt;
  Done: Boolean;
begin
  Result := True;
  App := String(SysUtf8(AArguments, 0));
  Key := StorageEscape(String(SysUtf8(AArguments, 1))) + '=';
  List := TStringList.Create;
  try
    StorageLoad(App, List);
    Done := False;
    for I := 0 to List.Count - 1 do
      if Copy(List[I], 1, Length(Key)) = Key then begin
        List[I] := Key + StorageEscape(String(SysUtf8(AArguments, 2)));
        Done := True;
        break;
      end;
    if not Done then
      List.Add(Key + StorageEscape(String(SysUtf8(AArguments, 2))));
    AResult := SysBool(AVM, StorageSave(App, List));
  finally
    List.Free;
  end;
end;

function StorageRemove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  List: TStringList;
  App, Key: String;
  I: SizeInt;
begin
  Result := True;
  App := String(SysUtf8(AArguments, 0));
  Key := StorageEscape(String(SysUtf8(AArguments, 1))) + '=';
  List := TStringList.Create;
  try
    StorageLoad(App, List);
    for I := List.Count - 1 downto 0 do
      if Copy(List[I], 1, Length(Key)) = Key then
        List.Delete(I);
    AResult := SysBool(AVM, StorageSave(App, List));
  finally
    List.Free;
  end;
end;

function StorageKeys(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  List: TStringList;
  Items: array of UnicodeString;
  I, P: SizeInt;
begin
  Result := True;
  List := TStringList.Create;
  try
    StorageLoad(String(SysUtf8(AArguments, 0)), List);
    SetLength(Items, List.Count);
    for I := 0 to List.Count - 1 do begin
      P := Pos('=', List[I]);
      if P > 0 then
        Items[I] := TopazUTF8Decode(StorageUnescape(Copy(List[I], 1, P - 1)))
      else
        Items[I] := TopazUTF8Decode(List[I]);
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    List.Free;
  end;
end;

function StorageFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(StoragePath(String(SysUtf8(AArguments, 0)))));
end;

procedure RegisterStdStorage(AVM: TTopazVirtualMachineBase);
var
  S: TTopazXType;
begin
  S := TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString);
  SysAddFunc(AVM, 'CORE.STORAGE', 'READ', @StorageGet, ['APP', 'KEY', 'DEFAULT'], [S, S, S], S);
  SysAddFunc(AVM, 'CORE.STORAGE', 'WRITE', @StorageSet, ['APP', 'KEY', 'VALUE'], [S, S, S],
    TTopazXVirtualMachine(AVM).BasicTypeByKind(okBoolean));
  SysAddFunc(AVM, 'CORE.STORAGE', 'REMOVE', @StorageRemove, ['APP', 'KEY'], [S, S],
    TTopazXVirtualMachine(AVM).BasicTypeByKind(okBoolean));
  SysAddFunc(AVM, 'CORE.STORAGE', 'KEYS', @StorageKeys, ['APP'], [S],
    TTopazXType(TTopazXVirtualMachine(AVM).GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
  SysAddFunc(AVM, 'CORE.STORAGE', 'FILEPATH', @StorageFile, ['APP'], [S], S);
end;
