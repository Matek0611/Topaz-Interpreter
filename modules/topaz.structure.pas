{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.Structure;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, SyncObjs, URIParser,
  Topaz.SourceUtils, Topaz.Parser.Common, Topaz.Parser.Expressions,
  Topaz.Parser.Statements, Topaz.ByteCode.Emitter, Topaz.NativesAPI,
  Topaz.FastContainers, Topaz.ByteCode.Types, Topaz.ErrorMessages;

type

  { TTopazASTPosition }

  TTopazASTPosition = record
  public
    Line, Column: SizeInt;
  public
    constructor Create(ALine, AColumn: SizeInt);

    class function Empty: TTopazASTPosition; static;

    class operator = (A, B: TTopazASTPosition): Boolean;
  end;

  { TTopazASTRange }

  TTopazASTRange = record
  public
    Start, Stop: TTopazASTPosition;
  public
    constructor Create(AStart, AStop: TTopazASTPosition);

    class function Empty: TTopazASTRange; static;

    class operator = (A, B: TTopazASTRange): Boolean;
  end;

  TTopazASTTokenType = (
    ttNone,
    ttKeyword, ttIdentifier, ttSpecial, ttOperator, ttSymbol,
    ttType, ttConst,
    ttComment, ttDocs,
    ttNumber, ttChar, ttString
  );

  { TTopazASTToken }

  TTopazASTToken = packed record
  public
    Position: TTopazASTPosition;
    Value: TTopazSourceString;
    SourceText: TTopazSourceString;
    Size: SizeInt;
    Typ: TTopazASTTokenType;
  public
    constructor Create(APosition: TTopazASTPosition; AValue: TTopazSourceString;
      ATyp: TTopazASTTokenType);

    class operator = (A, B: TTopazASTToken): Boolean;

    function ToBytes: TBytes;
  end;

  TTopazASTTokens = class(specialize TTopazList<TTopazASTToken>);

  { TTopazASTTokenArray }

  TTopazASTTokenArray = array of TTopazASTToken;

  { TTopazASTDiagnostic }

  TTopazASTDiagnostic = record
    Range: TTopazASTRange;
    Code: Int64;
    Message: TTopazSourceString;
  end;

  { TTopazASTDiagnostics }

  TTopazASTDiagnostics = array of TTopazASTDiagnostic;

  { TTopazASTIdentifier }

  TTopazASTIdentifier = record
  private
    Raw: TTopazSourceString;
    HashCache: UInt32;

    procedure SetAsText(AValue: TTopazSourceString);
  public
    constructor Create(AText: TTopazSourceString);

    property AsText: TTopazSourceString read Raw write SetAsText;
    property AsHash: UInt32 read HashCache;

    class operator = (A, B: TTopazASTIdentifier): Boolean;
    class operator < (A, B: TTopazASTIdentifier): Boolean;
    class operator := (A: TTopazSourceString): TTopazASTIdentifier;
  end;

  { TTopazASTBase }

  TTopazASTBase = class
  private
    FDocs: TTopazSourceString;
    FRange: TTopazASTRange;
  public
    constructor Create(ARange: TTopazASTRange; ADocs: TTopazSourceString = '');

    property Range: TTopazASTRange read FRange;
    property Docs: TTopazSourceString read FDocs write FDocs;
  end;

  { TTopazASTNamedBase }

  TTopazASTNamedBase = class(TTopazASTBase)
  private
    FName: TTopazASTIdentifier;
  public
    constructor Create(AName: TTopazSourceString; ARange: TTopazASTRange;
      ADocs: TTopazSourceString = '');

    property Name: TTopazASTIdentifier read FName;
  end;

  { TTopazASTType }

  TTopazASTType = class(TTopazASTNamedBase)

  end;

  TTopazASTTypes = class(specialize TTopazObjectList<TTopazASTType>);

  { TTopazASTLocal }

  TTopazASTLocal = class(TTopazASTNamedBase)
  private
    FTyp: TTopazASTType;
  public
    constructor Create(AName: TTopazSourceString; ATyp: TTopazASTType;
      ARange: TTopazASTRange; ADocs: TTopazSourceString = '');

    property Typ: TTopazASTType read FTyp;
    //property DefaultValue:
  end;

  TTopazASTLocals = class(specialize TTopazObjectList<TTopazASTLocal>);
  TTopazASTGlobals = class(TTopazASTLocals);

  { TTopazASTFunctionOverload }

  TTopazASTFunctionOverload = TTopazFunctionPrototype;

  TTopazASTFunctionOverloads = class(specialize TTopazList<TTopazASTFunctionOverload>);

  { TTopazASTFunction }

  TTopazASTFunction = class(TTopazASTNamedBase)
  private
    FOverloads: TTopazASTFunctionOverloads;
  public
    constructor Create(AName: TTopazSourceString; ARange: TTopazASTRange;
      ADocs: TTopazSourceString = '');
    destructor Destroy; override;

    property Overloads: TTopazASTFunctionOverloads read FOverloads;
  end;

  TTopazASTFunctions = class(specialize TTopazObjectList<TTopazASTFunction>);

  { TTopazASTScope }

  TTopazASTScope = class(TTopazASTBase)
  private
    FFunctions: TTopazASTFunctions;
    FLocals: TTopazASTLocals;
  public
    constructor Create(ARange: TTopazASTRange; ADocs: TTopazSourceString = '');
    destructor Destroy; override;

    property Locals: TTopazASTLocals read FLocals;
    property Functions: TTopazASTFunctions read FFunctions;
  end;

  { TTopazASTGlobalsBase }

  TTopazASTGlobalsBase = class(TTopazASTBase)
  private
    FFunctions: TTopazASTFunctions;
    FGlobals: TTopazASTGlobals;
    FTypes: TTopazASTTypes;
  public
    constructor Create(ARange: TTopazASTRange; ADocs: TTopazSourceString = '');
    destructor Destroy; override;

    property Globals: TTopazASTGlobals read FGlobals;
    property Types: TTopazASTTypes read FTypes;
    property Functions: TTopazASTFunctions read FFunctions;
  end;

  TTopazASTProject = class;

  { TTopazASTModule }

  TTopazASTModule = class(TTopazASTGlobalsBase)
  private
    FLock: TCriticalSection;
    FParserError: TTopazExceptionInfo;
    FPath: TTopazASTIdentifier;
    FProject: TTopazASTProject;
    FStatements: TTopazStatements;
    FTokens: TTopazASTTokens;
    FDiagnostics: TTopazASTDiagnostics;

    procedure SetStatements(AValue: TTopazStatements);
  protected
    procedure AnalyzeTokenEvent(constref AToken: TTopazSourceToken);
  public
    constructor Create(AProject: TTopazASTProject; APath: TTopazSourceString);
    destructor Destroy; override;

    procedure Update(AContent: UnicodeString);
    function TokenSnapshot: TTopazASTTokenArray;
    function DiagnosticSnapshot: TTopazASTDiagnostics;

    class function Load(AProject: TTopazASTProject;
      APath, AContent: UnicodeString): TTopazASTModule;

    property Path: TTopazASTIdentifier read FPath write FPath;
    property Statements: TTopazStatements read FStatements write SetStatements;
    property Tokens: TTopazASTTokens read FTokens;
    property ParserError: TTopazExceptionInfo read FParserError;
    // more errors/warnings for diagnostics
  end;

  { TTopazASTModules }

  TTopazASTModules = class(specialize TTopazObjectList<TTopazASTModule>)
  public
    function FindModule(APath: TTopazSourceString): TTopazASTModule;
  end;

  { TTopazASTProject }

  TTopazASTProject = class(TTopazASTGlobalsBase)
  private
    FVM: TTopazVirtualMachineBase;
    FModules: TTopazASTModules;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    procedure LoadModule(APath: UnicodeString); overload;
    procedure LoadModule(APath, AContent: UnicodeString;
      AFindModule: Boolean = True); overload;
    procedure UpdateModule(APath, AContent: UnicodeString);
    procedure RemoveModule(APath: UnicodeString);

    property Modules: TTopazASTModules read FModules;
  end;


function SourceToASTTokenKind(const AKind: TTopazSourceTokenKind): TTopazASTTokenType;
function URIToPath(AURI: UnicodeString): UnicodeString;

implementation

uses Topaz.ByteCode.Interpreter;

function SourceToASTTokenKind(const AKind: TTopazSourceTokenKind): TTopazASTTokenType;
begin
  case AKind of
    stkNone, stkEOF:
      Result := ttNone;
    stkNil, stkTrue, stkFalse, stkResult, stkSelf:
      Result := ttConst;
    stkBegin, stkEnd, stkIf..stkCase, stkType, stkVar..stkComponent,
    stkVia, stkExit..stkMessage, stkBreakpoint, stkUse..stkSynchronized:
      Result := ttKeyword;
    stkPlus..stkShr, stkAssign..stkRangeDots, stkAs, stkNilConditional, stkNilCoalescing:
      Result := ttOperator;
    stkRoundLeft..stkSemicolon:
      Result := ttSymbol;
    stkIdentifier:
      Result := ttIdentifier;
    stkString, stkEnhancedString:
      Result := ttString;
    stkChar:
      Result := ttChar;
    stkInteger, stkFloat:
      Result := ttNumber;
    stkComment:
      Result := ttComment;
    stkDocComment:
      Result := ttDocs;
    stkInterpolationStart, stkInterpolationEnd:
      Result := ttSpecial;
  else
    Result := ttNone;
  end;
end;

function URIToPath(AURI: UnicodeString): UnicodeString;
var
  P, R: String;
begin
  P := UTF8Encode(AURI);
  R := '';

  if not URIToFilename(P, R) then
    exit(AURI);

  Result := TopazUTF8Decode(R);
end;

{ TTopazASTPosition }

constructor TTopazASTPosition.Create(ALine, AColumn: SizeInt);
begin
  Line := ALine;
  Column := AColumn;
end;

class function TTopazASTPosition.Empty: TTopazASTPosition;
begin
  Result := TTopazASTPosition.Create(0, 0);
end;

class operator TTopazASTPosition. = (A, B: TTopazASTPosition): Boolean;
begin
  Result := (A.Line = B.Line) and (A.Column = B.Column);
end;

{ TTopazASTRange }

constructor TTopazASTRange.Create(AStart, AStop: TTopazASTPosition);
begin
  Start := AStart;
  Stop := AStop;
end;

class function TTopazASTRange.Empty: TTopazASTRange;
begin
  Result := TTopazASTRange.Create(TTopazASTPosition.Empty, TTopazASTPosition.Empty);
end;

class operator TTopazASTRange. = (A, B: TTopazASTRange): Boolean;
begin
  Result := (A.Start = B.Start) and (A.Stop = B.Stop);
end;

{ TTopazASTToken }

constructor TTopazASTToken.Create(APosition: TTopazASTPosition;
  AValue: TTopazSourceString; ATyp: TTopazASTTokenType);
begin
  Position := APosition;
  Value := AValue;
  SourceText := AValue;
  Size := Length(Value);
  Typ := ATyp;
end;

class operator TTopazASTToken. = (A, B: TTopazASTToken): Boolean;
begin
  Result := (A.Position = B.Position) and (A.Value = B.Value) and
    (A.SourceText = B.SourceText) and (A.Typ = B.Typ);
end;

function TTopazASTToken.ToBytes: TBytes;
var
  Stream: TBytesStream;
begin
  Result := nil;

  Stream := TBytesStream.Create();
  try
    Stream.WriteQWord(Position.Line);
    Stream.WriteQWord(Position.Column);
    Stream.WriteAnsiString(UTF8Encode(Value));
    Stream.WriteQWord(Size);
    Stream.WriteByte(Ord(Typ));

    Result := Stream.Bytes;
  finally
    Stream.Free;
  end;
end;

{ TTopazASTIdentifier }

procedure TTopazASTIdentifier.SetAsText(AValue: TTopazSourceString);
begin
  if Raw = AValue then
    exit;

  Raw := Trim(AValue);
  HashCache := Hash(TopazUpperCase(Raw));
end;

constructor TTopazASTIdentifier.Create(AText: TTopazSourceString);
begin
  Raw := '';
  HashCache := 0;
  AsText := AText;
end;

class operator TTopazASTIdentifier. = (A, B: TTopazASTIdentifier): Boolean;
begin
  Result := (A.HashCache = B.HashCache) and
    (TopazUpperCase(A.Raw) = TopazUpperCase(B.Raw));
end;

class operator TTopazASTIdentifier.<(A, B: TTopazASTIdentifier): Boolean;
begin
  if A.HashCache <> B.HashCache then Result := A.HashCache < B.HashCache
  else Result := TopazUpperCase(A.Raw) < TopazUpperCase(B.Raw);
end;

class operator TTopazASTIdentifier. := (A: TTopazSourceString
  ): TTopazASTIdentifier;
begin
  Result := TTopazASTIdentifier.Create(A);
end;

{ TTopazASTBase }

constructor TTopazASTBase.Create(ARange: TTopazASTRange;
  ADocs: TTopazSourceString);
begin
  inherited Create;

  FRange := ARange;
  FDocs := ADocs;
end;

{ TTopazASTNamedBase }

constructor TTopazASTNamedBase.Create(AName: TTopazSourceString;
  ARange: TTopazASTRange; ADocs: TTopazSourceString);
begin
  inherited Create(ARange, ADocs);

  FName := AName;
end;

{ TTopazASTLocal }

constructor TTopazASTLocal.Create(AName: TTopazSourceString;
  ATyp: TTopazASTType; ARange: TTopazASTRange; ADocs: TTopazSourceString);
begin
  inherited Create(AName, ARange, ADocs);

  FTyp := ATyp;
end;

{ TTopazASTFunction }

constructor TTopazASTFunction.Create(AName: TTopazSourceString;
  ARange: TTopazASTRange; ADocs: TTopazSourceString);
begin
  inherited Create(AName, ARange, ADocs);

  FOverloads := TTopazASTFunctionOverloads.Create();
end;

destructor TTopazASTFunction.Destroy;
begin
  FOverloads.Free;

  inherited Destroy;
end;

{ TTopazASTScope }

constructor TTopazASTScope.Create(ARange: TTopazASTRange;
  ADocs: TTopazSourceString);
begin
  inherited Create(ARange, ADocs);

  FLocals := TTopazASTLocals.Create;
  FFunctions := TTopazASTFunctions.Create;
end;

destructor TTopazASTScope.Destroy;
begin
  FLocals.Free;
  FFunctions.Free;

  inherited Destroy;
end;

{ TTopazASTGlobalsBase }

constructor TTopazASTGlobalsBase.Create(ARange: TTopazASTRange;
  ADocs: TTopazSourceString);
begin
  inherited Create(ARange, ADocs);

  FGlobals := TTopazASTGlobals.Create;
  FTypes := TTopazASTTypes.Create;
  FFunctions := TTopazASTFunctions.Create;
end;

destructor TTopazASTGlobalsBase.Destroy;
begin
  FGlobals.Free;
  FTypes.Free;
  FFunctions.Free;

  inherited Destroy;
end;

{ TTopazASTModule }

procedure TTopazASTModule.SetStatements(AValue: TTopazStatements);
begin
  if FStatements = AValue then
    exit;

  if Assigned(FStatements) then
    FStatements.Free;

  FStatements := AValue;
end;

procedure TTopazASTModule.AnalyzeTokenEvent(constref AToken: TTopazSourceToken);
var
  Token: TTopazASTToken;
  StartIndex, StopIndex: SizeInt;
  Source: TTopazSourceString;
begin
  Token := TTopazASTToken.Create(
    TTopazASTPosition.Create(AToken.StartPos.Line, AToken.StartPos.Column),
    AToken.Term, SourceToASTTokenKind(AToken.Kind)
  );
  Source := AToken.StartPos.FileSource;
  StartIndex := AToken.StartPos.Index;
  StopIndex := AToken.EndPos.Index;
  Token.SourceText := '';
  if (StartIndex >= 1) and (StartIndex <= Length(Source)) and
    (StopIndex >= StartIndex) then begin
    if (((AToken.Kind in [stkString, stkChar]) and
      (Source[StartIndex] in [#39, '"'])) or (AToken.Kind = stkEnhancedString)) and
      (StopIndex <= Length(Source)) and (Source[StopIndex] in [#39, '"']) then
      Inc(StopIndex)
    else if (AToken.Kind in [stkComment, stkDocComment]) and
      (Source[StartIndex] = '{') and (StopIndex <= Length(Source)) and
      (Source[StopIndex] = '}') then
      Inc(StopIndex);
    if AToken.Kind in [stkInterpolationStart, stkInterpolationEnd] then
      StopIndex := StartIndex + Length(AToken.Term);
    if (AToken.Kind = stkEnhancedString) and (Source[StartIndex] = '}') then begin
      Inc(StartIndex);
      Inc(Token.Position.Column);
    end;
    if (AToken.Kind = stkEnhancedString) and (StopIndex > StartIndex + 1) and
      (Source[StopIndex - 2] = '$') and (Source[StopIndex - 1] = '{') then
      Dec(StopIndex, 2);
    Token.SourceText := Copy(Source, StartIndex, StopIndex - StartIndex);
  end;
  Token.Size := Length(Token.SourceText);
  FTokens.Add(Token);
end;

constructor TTopazASTModule.Create(AProject: TTopazASTProject;
  APath: TTopazSourceString);
begin
  inherited Create(TTopazASTRange.Empty);

  FPath := Trim({$if defined(Windows) or defined(Darwin)}TopazUpperCase{$endif}(APath));
  FProject := AProject;
  FStatements := nil;
  FLock := TCriticalSection.Create;
  FParserError.Clear;
  FTokens := TTopazASTTokens.Create();
end;

destructor TTopazASTModule.Destroy;
begin
  if Assigned(FStatements) then
    FStatements.Free;

  FLock.Free;
  FTokens.Free;

  inherited Destroy;
end;

procedure TTopazASTModule.Update(AContent: UnicodeString);
var
  Parser: TTopazXParser;
  Stmts: TTopazStatements = nil;
  ExcInfo: TTopazExceptionInfo;
  Diagnostic: TTopazASTDiagnostic;
  LineEnd: SizeInt;
begin
  FLock.Enter;
  try
    Parser := TTopazXParser.Create(FProject.FVM);
    try
      Parser.OnTokenAnalysis := @AnalyzeTokenEvent;
      FTokens.Clear;
      FDiagnostics := nil;
      ExcInfo.Clear;
      try
        Parser.Parse(FPath.AsText, AContent, Stmts, ExcInfo, True);
      except
        on E: ETopazSyntaxError do begin
          Diagnostic.Range := TTopazASTRange.Create(
            TTopazASTPosition.Create(E.StartPos.Line, E.StartPos.Column),
            TTopazASTPosition.Create(E.EndPos.Line, E.EndPos.Column));
          Diagnostic.Code := E.Code;
          Diagnostic.Message := E.ToString;
          LineEnd := Pos(#10, Diagnostic.Message);
          if LineEnd > 0 then
            Diagnostic.Message := Copy(Diagnostic.Message, 1, LineEnd - 1);
          Diagnostic.Message := TrimRight(Diagnostic.Message);
          SetLength(FDiagnostics, 1);
          FDiagnostics[0] := Diagnostic;
        end;
      end;
      SetStatements(Stmts);
      Stmts := nil;
      FParserError := ExcInfo;
    finally
      Stmts.Free;
      Parser.Free;
    end;
  finally
    FLock.Leave;
  end;
end;

function TTopazASTModule.TokenSnapshot: TTopazASTTokenArray;
var
  I: SizeInt;
begin
  Result := nil;
  FLock.Enter;
  try
    SetLength(Result, FTokens.Count);
    for I := 0 to FTokens.Count - 1 do Result[I] := FTokens[I];
  finally
    FLock.Leave;
  end;
end;

function TTopazASTModule.DiagnosticSnapshot: TTopazASTDiagnostics;
var
  I: SizeInt;
begin
  Result := nil;
  FLock.Enter;
  try
    SetLength(Result, Length(FDiagnostics));
    for I := 0 to High(FDiagnostics) do Result[I] := FDiagnostics[I];
  finally
    FLock.Leave;
  end;
end;

class function TTopazASTModule.Load(AProject: TTopazASTProject; APath,
  AContent: UnicodeString): TTopazASTModule;
begin
  Result := TTopazASTModule.Create(AProject, APath);
  try
    Result.Update(AContent);
  except
    Result.Free;
    raise;
  end;
end;

{ TTopazASTModules }

function TTopazASTModules.FindModule(APath: TTopazSourceString
  ): TTopazASTModule;
var
  PathI: TTopazASTIdentifier;
  i: SizeInt;
begin
  PathI := Trim({$if defined(Windows) or defined(Darwin)}TopazUpperCase{$endif}(APath));
  Result := nil;

  for i := 0 to Count - 1 do
    if (FArray[i].Path.AsHash = PathI.AsHash) and
      (FArray[i].Path.AsText = PathI.AsText) then
      exit(FArray[i]);
end;

{ TTopazASTProject }

constructor TTopazASTProject.Create;
begin
  inherited Create(TTopazASTRange.Empty);

  FModules := TTopazASTModules.Create;
  FVM := TTopazXVirtualMachine.Create;
end;

destructor TTopazASTProject.Destroy;
begin
  FModules.Free;
  FVM.Free;

  inherited Destroy;
end;

procedure TTopazASTProject.LoadModule(APath: UnicodeString);
var
  S: TStringStream;
  Content: UnicodeString = '';
begin
  if not FileExists(APath) then
    exit;

  S := TStringStream.Create();
  try
    S.LoadFromFile(UTF8Encode(APath));
    Content := S.UnicodeDataString;
  finally
    S.Free;
  end;

  LoadModule(APath, Content);
end;

procedure TTopazASTProject.LoadModule(APath, AContent: UnicodeString;
  AFindModule: Boolean);
var
  Module: TTopazASTModule = nil;
begin
  if AFindModule then
    Module := FModules.FindModule(APath);

  if Assigned(Module) then begin
    Module.Update(AContent);
    exit;
  end;

  Module := TTopazASTModule.Load(Self, APath, AContent);
  FModules.Add(Module);
end;

procedure TTopazASTProject.UpdateModule(APath, AContent: UnicodeString);
var
  Module: TTopazASTModule = nil;
begin
  Module := FModules.FindModule(APath);

  if not Assigned(Module) then begin
    LoadModule(APath, AContent, False);
    exit;
  end;

  Module.Update(AContent);
end;

procedure TTopazASTProject.RemoveModule(APath: UnicodeString);
var
  Module: TTopazASTModule;
begin
  Module := FModules.FindModule(APath);
  if Module = nil then
    raise EArgumentException.Create(TopazMessage(tmModuleIsNotLoaded, [UTF8Encode(APath)]));
  FModules.Remove(Module);
end;

end.

