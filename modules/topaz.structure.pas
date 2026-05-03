unit Topaz.Structure;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, SyncObjs, URIParser,
  Topaz.SourceUtils, Topaz.Parser.Common, Topaz.Parser.Expressions,
  Topaz.Parser.Statements, Topaz.ByteCode.Emitter, Topaz.NativesAPI,
  Topaz.FastContainers, Topaz.ByteCode.Types;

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
    Size: SizeInt;
    Typ: TTopazASTTokenType;
  public
    constructor Create(APosition: TTopazASTPosition; AValue: TTopazSourceString;
      ATyp: TTopazASTTokenType);

    class operator = (A, B: TTopazASTToken): Boolean;

    function ToBytes: TBytes;
  end;

  TTopazASTTokens = class(specialize TTopazList<TTopazASTToken>);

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
    FTokensChanging: Boolean;
    FTokens: TTopazASTTokens;

    procedure SetStatements(AValue: TTopazStatements);
  protected
    procedure AnalyzeTokenEvent(constref AToken: TTopazSourceToken);
  public
    constructor Create(AProject: TTopazASTProject; APath: TTopazSourceString);
    destructor Destroy; override;

    procedure Update(AContent: UnicodeString);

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
    stkInherited, stkExit..stkMessage, stkUse..stkSynchronized:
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

  Result := UTF8Decode(R);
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
  Size := Length(Value);
  Typ := ATyp;
end;

class operator TTopazASTToken. = (A, B: TTopazASTToken): Boolean;
begin
  Result := (A.Position = B.Position) and (A.Value = B.Value) and (A.Typ = B.Typ);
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
  Result := A.HashCache = B.HashCache;
end;

class operator TTopazASTIdentifier.<(A, B: TTopazASTIdentifier): Boolean;
begin
  Result := A.HashCache < B.HashCache;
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
begin
  FTokens.Add(TTopazASTToken.Create(
    TTopazASTPosition.Create(AToken.StartPos.Line, AToken.StartPos.Column),
    AToken.Term, SourceToASTTokenKind(AToken.Kind)
  ));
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
  FTokensChanging := False;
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
begin
  Parser := TTopazXParser.Create(FProject.FVM);
  try
    Parser.OnTokenAnalysis := @AnalyzeTokenEvent;

    while FTokensChanging do
      Sleep(100);

    FTokensChanging := True;

    FLock.Enter;
    try
      FTokens.Clear;
      Parser.Parse(FPath.AsText, AContent, Stmts, ExcInfo);
    finally
      FTokensChanging := False;
      FLock.Leave;
    end;
  finally
    Parser.Free;
  end;

  if ExcInfo.Occured then begin
    if Assigned(Stmts) then
      Stmts.Free;

    FParserError := ExcInfo;
    exit;
  end;

  if not Assigned(FStatements) then
    FStatements := Stmts
  else begin
    specialize Swap<TTopazStatements>(FStatements, Stmts);
    Stmts.Free;
  end;
end;

class function TTopazASTModule.Load(AProject: TTopazASTProject; APath,
  AContent: UnicodeString): TTopazASTModule;
begin
  Result := TTopazASTModule.Create(AProject, APath);
  Result.Update(AContent);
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

  for i := Low(FArray) to High(FArray) do
    if FArray[i].Path.AsHash = PathI.AsHash then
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

end.

