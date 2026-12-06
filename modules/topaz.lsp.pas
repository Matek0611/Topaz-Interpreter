unit Topaz.LSP;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  Topaz.Structure, Topaz.LSP.Protocol, Topaz.LSP.Rpc;

type

  { TTopazLSPState }

  TTopazLSPState = (lsCreated, lsInitializing, lsRunning, lsShutdown, lsClosed);

  { ETopazLSPRequestError }

  ETopazLSPRequestError = class(Exception)
  private
    FCode: Integer;
  public
    constructor Create(ACode: Integer; const AMessage: String);
    property Code: Integer read FCode;
  end;

  { TTopazLSPDocument }

  TTopazLSPDocument = class
  public
    URI, Content: UnicodeString;
    Version: Integer;
    Generation: Int64;
    Module: TTopazASTModule;
  end;

  TTopazLSPStrings = array of UnicodeString;

  TTopazLSPLanguageQuery = function(const AName: String; const AText: UnicodeString;
    ALine, AColumn: Integer): TTopazLSPStrings;

  { TTopazLSPServer }

  TTopazLSPServer = class
  private
    FProjectStructure: TTopazASTProject;
    FConnection: TTopazLSPConnection;
    FRpc: TTopazLSPRpcConnection;
    FDocuments: TStringList;
    FState: TTopazLSPState;
    FExitCode: Integer;
    FDocumentGeneration: Int64;

    function FindDocument(const AURI: UnicodeString): TTopazLSPDocument;
    procedure Initialize(const ARequest, AResponse: TJSONObject);
    procedure DidOpen(const ARequest: TJSONObject);
    procedure DidChange(const ARequest: TJSONObject);
    procedure DidClose(const ARequest: TJSONObject);
    procedure SemanticTokens(const ARequest, AResponse: TJSONObject);
    procedure Diagnostics(const ARequest, AResponse: TJSONObject);
    procedure PositionOf(const ARequest: TJSONObject; out ADoc: TTopazLSPDocument;
      out ALine, AColumn: Integer);
    procedure Completion(const ARequest, AResponse: TJSONObject);
    procedure Hover(const ARequest, AResponse: TJSONObject);
    procedure SignatureHelp(const ARequest, AResponse: TJSONObject);
    procedure Definition(const ARequest, AResponse: TJSONObject);
    procedure References(const ARequest, AResponse: TJSONObject);
    procedure Highlights(const ARequest, AResponse: TJSONObject);
    procedure Rename(const ARequest, AResponse: TJSONObject);
    procedure DocumentSymbols(const ARequest, AResponse: TJSONObject);
    procedure Formatting(const ARequest, AResponse: TJSONObject);
    procedure Folding(const ARequest, AResponse: TJSONObject);
    procedure LanguageTokens(const ADoc: TTopazLSPDocument; AData: TJSONArray);
    procedure LogError(const AMessage: String);
    procedure InitializeStructure;
  public
    constructor Create; overload;
    constructor Create(AInput, AOutput: TStream;
      AOwnsStreams: Boolean = False); overload;
    constructor Create(AConnection: TTopazLSPRpcConnection); overload;
    destructor Destroy; override;

    procedure Run;
    function HandleRequest(const AData: TJSONObject): UnicodeString;
    function ProcessMessage(const AData: UnicodeString): UnicodeString;

    property State: TTopazLSPState read FState;
    property ExitCode: Integer read FExitCode;
  end;

var
  TopazLSPLanguageQuery: TTopazLSPLanguageQuery = nil;

implementation

uses
  {$ifdef Windows}Windows,{$else}BaseUnix,{$endif}
  Topaz.SourceUtils;

const
  ParseError = -32700;
  InvalidRequest = -32600;
  MethodNotFound = -32601;
  InvalidParams = -32602;
  InternalError = -32603;
  ServerNotInitialized = -32002;

function RequireObject(AData: TJSONData; const AName: String): TJSONObject;
begin
  if (AData = nil) or (AData.JSONType <> jtObject) then
    raise ETopazLSPRequestError.Create(InvalidParams, AName + ' must be an object.');
  Result := TJSONObject(AData);
end;

function RequireString(AObject: TJSONObject; const AName: String): UnicodeString;
var
  Value: TJSONData;
begin
  Value := AObject.Find(AName);
  if (Value = nil) or (Value.JSONType <> jtString) then
    raise ETopazLSPRequestError.Create(InvalidParams, AName + ' must be a string.');
  Result := Value.AsUnicodeString;
end;

function RequireInteger(AObject: TJSONObject; const AName: String): Integer;
var
  Value: TJSONData;
begin
  Value := AObject.Find(AName);
  if not (Value is TJSONNumber) or
    not (TJSONNumber(Value).NumberType in [ntInteger, ntInt64]) or
    (Value.AsInt64 < Low(Integer)) or (Value.AsInt64 > High(Integer)) then
    raise ETopazLSPRequestError.Create(InvalidParams, AName + ' must be an LSP integer.');
  Result := Value.AsInteger;
end;

function Params(ARequest: TJSONObject): TJSONObject;
begin
  Result := RequireObject(ARequest.Find('params'), 'params');
end;

function DocumentParams(ARequest: TJSONObject): TJSONObject;
begin
  Result := RequireObject(Params(ARequest).Find('textDocument'), 'textDocument');
end;

function ErrorResponse(AID: TJSONData; ACode: Integer;
  const AMessage: String): UnicodeString;
var
  Response: TJSONObject;
begin
  Response := TJSONObject.Create;
  try
    Response.Add('jsonrpc', '2.0');
    if AID <> nil then Response.Add('id', AID.Clone)
    else Response.Add('id', TJSONNull.Create);
    Response.Add('error', TJSONObject.Create([
      'code', ACode, 'message', AMessage]));
    Result := UTF8Decode(Response.AsJSON);
  finally
    Response.Free;
  end;
end;

function PositionOffset(const AText: UnicodeString; APosition: TJSONObject): SizeInt;
var
  Line, Column, I, Start, Stop: SizeInt;
begin
  Line := RequireInteger(APosition, 'line');
  Column := RequireInteger(APosition, 'character');
  if (Line < 0) or (Column < 0) then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Negative source position.');
  Start := 1;
  for I := 1 to Line do begin
    while (Start <= Length(AText)) and not (AText[Start] in [#10, #13]) do Inc(Start);
    if Start > Length(AText) then
      raise ETopazLSPRequestError.Create(InvalidParams, 'Source line is outside the document.');
    if (AText[Start] = #13) and (Start < Length(AText)) and
      (AText[Start + 1] = #10) then Inc(Start);
    Inc(Start);
  end;
  Stop := Start;
  while (Stop <= Length(AText)) and not (AText[Stop] in [#10, #13]) do Inc(Stop);
  if Column > Stop - Start then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Source column is outside the line.');
  Result := Start + Column;
  if (Result > Start) and (Result < Stop) and
    (Ord(AText[Result - 1]) >= $D800) and (Ord(AText[Result - 1]) <= $DBFF) and
    (Ord(AText[Result]) >= $DC00) and (Ord(AText[Result]) <= $DFFF) then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Source position splits a surrogate pair.');
end;

function LanguageQuery(const AName: String; const ADoc: TTopazLSPDocument; ALine, AColumn: Integer): TTopazLSPStrings;
begin
  Result := nil;
  if Assigned(TopazLSPLanguageQuery) then
    Result := TopazLSPLanguageQuery(AName, ADoc.Content, ALine, AColumn);
end;

function FieldOf(const AText: UnicodeString; AIndex: Integer): UnicodeString;
var
  I, Start, N: SizeInt;
begin
  Result := '';
  N := 0;
  Start := 1;
  for I := 1 to Length(AText) + 1 do
    if (I > Length(AText)) or (AText[I] = '|') then begin
      if N = AIndex then exit(Copy(AText, Start, I - Start));
      Inc(N);
      Start := I + 1;
    end;
end;

function FieldInt(const AText: UnicodeString; AIndex: Integer): Integer;
begin
  Result := StrToIntDef(UTF8Encode(FieldOf(AText, AIndex)), 0);
end;

function RestoreLines(const AText: UnicodeString): UnicodeString;
begin
  Result := StringReplace(AText, #9, #10, [rfReplaceAll]);
end;

function NameColumn(const AText: UnicodeString; ALine, AColumn: Integer; const AName: UnicodeString): Integer;
var
  Start, Stop, Found: SizeInt;
  L: Integer;
  LineText: UnicodeString;
begin
  Result := AColumn;
  Start := 1;
  L := 0;
  while (L < ALine) and (Start <= Length(AText)) do begin
    if AText[Start] = #10 then Inc(L);
    Inc(Start);
  end;
  Stop := Start;
  while (Stop <= Length(AText)) and (AText[Stop] <> #10) do Inc(Stop);
  LineText := LowerCase(Copy(AText, Start, Stop - Start));
  Found := Pos(LowerCase(AName), Copy(LineText, AColumn + 1, MaxInt));
  if (AName <> '') and (Found > 0) then Result := AColumn + Found - 1;
end;

function MakePosition(ALine, AColumn: Integer): TJSONObject;
begin
  Result := TJSONObject.Create(['line', ALine, 'character', AColumn]);
end;

function MakeRange(ALine, AColumn, AEndLine, AEndColumn: Integer): TJSONObject;
begin
  Result := TJSONObject.Create(['start', MakePosition(ALine, AColumn), 'end', MakePosition(AEndLine, AEndColumn)]);
end;

function CompletionKind(const AKind: UnicodeString): Integer;
begin
  if AKind = 'function' then Result := 3
  else if AKind = 'method' then Result := 2
  else if AKind = 'constructor' then Result := 4
  else if AKind = 'keyword' then Result := 14
  else if AKind = 'module' then Result := 9
  else if (AKind = 'component') or (AKind = 'feature') or (AKind = 'class') or (AKind = 'task') then Result := 7
  else if AKind = 'enum' then Result := 13
  else if (AKind = 'record') or (AKind = 'union') then Result := 22
  else if AKind = 'property' then Result := 10
  else if AKind = 'enummember' then Result := 20
  else if AKind = 'const' then Result := 21
  else if AKind = 'event' then Result := 23
  else if (AKind = 'field') then Result := 5
  else Result := 6;
end;

function SymbolKindOf(const AKind: UnicodeString): Integer;
begin
  if AKind = 'function' then Result := 12
  else if AKind = 'method' then Result := 6
  else if AKind = 'constructor' then Result := 9
  else if AKind = 'property' then Result := 7
  else if (AKind = 'record') or (AKind = 'union') then Result := 23
  else if AKind = 'enum' then Result := 10
  else if AKind = 'event' then Result := 24
  else Result := 5;
end;

function IsOutlineKind(const AKind: UnicodeString): Boolean;
begin
  Result := (AKind = 'function') or (AKind = 'method') or (AKind = 'constructor') or (AKind = 'property') or
    (AKind = 'component') or (AKind = 'feature') or (AKind = 'enum') or (AKind = 'record') or (AKind = 'class') or
    (AKind = 'union') or (AKind = 'event') or (AKind = 'attribute') or (AKind = 'task');
end;

procedure TTopazLSPServer.PositionOf(const ARequest: TJSONObject; out ADoc: TTopazLSPDocument;
  out ALine, AColumn: Integer);
var
  P: TJSONObject;
begin
  ADoc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  P := RequireObject(Params(ARequest).Find('position'), 'position');
  ALine := RequireInteger(P, 'line');
  AColumn := RequireInteger(P, 'character');
  if (ALine < 0) or (AColumn < 0) then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Negative source position.');
end;

procedure TTopazLSPServer.Completion(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I: Integer;
  Raw: TTopazLSPStrings;
  Items: TJSONArray;
  Item: TJSONObject;
  Kind, Documentation: UnicodeString;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('complete', Doc, Line, Column);
  Items := TJSONArray.Create;
  try
    for I := 0 to High(Raw) do begin
      Kind := FieldOf(Raw[I], 0);
      Item := TJSONObject.Create(['label', FieldOf(Raw[I], 1), 'kind', CompletionKind(Kind),
        'detail', FieldOf(Raw[I], 2), 'insertText', FieldOf(Raw[I], 4)]);
      Documentation := RestoreLines(FieldOf(Raw[I], 3));
      if Documentation <> '' then Item.Add('documentation', Documentation);
      Items.Add(Item);
    end;
    AResponse.Add('result', TJSONObject.Create(['isIncomplete', False, 'items', Items]));
    Items := nil;
  finally
    Items.Free;
  end;
end;

procedure TTopazLSPServer.Hover(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column: Integer;
  Raw: TTopazLSPStrings;
  Value: UnicodeString;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('hover', Doc, Line, Column);
  if Length(Raw) < 2 then begin
    AResponse.Add('result', TJSONNull.Create);
    exit;
  end;
  Value := '```topaz' + #10 + Raw[1] + #10 + '```';
  if (Length(Raw) > 2) and (Raw[2] <> '') then Value := Value + #10#10 + RestoreLines(Raw[2]);
  AResponse.Add('result', TJSONObject.Create(['contents', TJSONObject.Create(['kind', 'markdown', 'value', Value])]));
end;

procedure TTopazLSPServer.SignatureHelp(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I: Integer;
  Raw: TTopazLSPStrings;
  Params_: TJSONArray;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('signature', Doc, Line, Column);
  if Length(Raw) < 2 then begin
    AResponse.Add('result', TJSONNull.Create);
    exit;
  end;
  Params_ := TJSONArray.Create;
  try
    for I := 2 to High(Raw) do Params_.Add(TJSONObject.Create(['label', Raw[I]]));
    AResponse.Add('result', TJSONObject.Create([
      'signatures', TJSONArray.Create([TJSONObject.Create(['label', Raw[0], 'parameters', Params_])]),
      'activeSignature', 0, 'activeParameter', StrToIntDef(UTF8Encode(Raw[1]), 0)]));
    Params_ := nil;
  finally
    Params_.Free;
  end;
end;

procedure TTopazLSPServer.Definition(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column: Integer;
  Raw, Word: TTopazLSPStrings;
  Size, DefLine, DefColumn: Integer;
  Target: UnicodeString;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('definition', Doc, Line, Column);
  if Length(Raw) < 2 then begin
    AResponse.Add('result', TJSONNull.Create);
    exit;
  end;
  Word := LanguageQuery('wordat', Doc, Line, Column);
  Size := 1;
  Target := '';
  if (Length(Word) > 0) and (Word[0] <> '') then begin
    Size := Length(Word[0]);
    Target := Word[0];
  end;
  DefLine := StrToIntDef(UTF8Encode(Raw[0]), 0);
  DefColumn := NameColumn(Doc.Content, DefLine, StrToIntDef(UTF8Encode(Raw[1]), 0), Target);
  AResponse.Add('result', TJSONObject.Create(['uri', Doc.URI,
    'range', MakeRange(DefLine, DefColumn, DefLine, DefColumn + Size)]));
end;

procedure TTopazLSPServer.References(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I, L, C, N: Integer;
  Raw: TTopazLSPStrings;
  Items: TJSONArray;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('references', Doc, Line, Column);
  Items := TJSONArray.Create;
  try
    for I := 0 to High(Raw) do begin
      L := FieldInt(Raw[I], 0);
      C := FieldInt(Raw[I], 1);
      N := FieldInt(Raw[I], 2);
      Items.Add(TJSONObject.Create(['uri', Doc.URI, 'range', MakeRange(L, C, L, C + N)]));
    end;
    AResponse.Add('result', Items);
    Items := nil;
  finally
    Items.Free;
  end;
end;

procedure TTopazLSPServer.Highlights(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I, L, C, N: Integer;
  Raw: TTopazLSPStrings;
  Items: TJSONArray;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Raw := LanguageQuery('references', Doc, Line, Column);
  Items := TJSONArray.Create;
  try
    for I := 0 to High(Raw) do begin
      L := FieldInt(Raw[I], 0);
      C := FieldInt(Raw[I], 1);
      N := FieldInt(Raw[I], 2);
      Items.Add(TJSONObject.Create(['range', MakeRange(L, C, L, C + N), 'kind', 1]));
    end;
    AResponse.Add('result', Items);
    Items := nil;
  finally
    Items.Free;
  end;
end;

procedure TTopazLSPServer.Rename(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I, L, C, N: Integer;
  Raw: TTopazLSPStrings;
  Edits: TJSONArray;
  NewName: UnicodeString;
begin
  PositionOf(ARequest, Doc, Line, Column);
  NewName := RequireString(Params(ARequest), 'newName');
  Raw := LanguageQuery('references', Doc, Line, Column);
  Edits := TJSONArray.Create;
  try
    for I := 0 to High(Raw) do begin
      L := FieldInt(Raw[I], 0);
      C := FieldInt(Raw[I], 1);
      N := FieldInt(Raw[I], 2);
      Edits.Add(TJSONObject.Create(['range', MakeRange(L, C, L, C + N), 'newText', NewName]));
    end;
    AResponse.Add('result', TJSONObject.Create(['changes', TJSONObject.Create([UTF8Encode(Doc.URI), Edits])]));
    Edits := nil;
  finally
    Edits.Free;
  end;
end;

procedure TTopazLSPServer.DocumentSymbols(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Raw: TTopazLSPStrings;
  Roots: TJSONArray;
  Nodes: array of TJSONObject;
  Names: array of UnicodeString;
  I, J, L, C, E, Count, LastLine: Integer;
  Kind, Name, Parent: UnicodeString;
  Node: TJSONObject;
  Owner: TJSONObject;
  Children: TJSONArray;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Raw := LanguageQuery('symbols', Doc, 0, 0);
  LastLine := 0;
  for I := 1 to Length(Doc.Content) do
    if Doc.Content[I] = #10 then Inc(LastLine);
  Roots := TJSONArray.Create;
  try
    SetLength(Nodes, Length(Raw));
    SetLength(Names, Length(Raw));
    Count := 0;
    for I := 0 to High(Raw) do begin
      Kind := FieldOf(Raw[I], 0);
      if not IsOutlineKind(Kind) then continue;
      Name := FieldOf(Raw[I], 1);
      Parent := FieldOf(Raw[I], 6);
      L := FieldInt(Raw[I], 2);
      C := FieldInt(Raw[I], 3);
      E := FieldInt(Raw[I], 8);
      if E > LastLine then E := LastLine;
      if E < L then E := L;
      C := NameColumn(Doc.Content, L, C, Name);
      Node := TJSONObject.Create(['name', Name, 'detail', FieldOf(Raw[I], 4), 'kind', SymbolKindOf(Kind),
        'range', MakeRange(L, 0, E, 0), 'selectionRange', MakeRange(L, C, L, C + Length(Name))]);
      Owner := nil;
      if Parent <> '' then
        for J := Count - 1 downto 0 do
          if Names[J] = Parent then begin
            Owner := Nodes[J];
            break;
          end;
      if (Parent <> '') and (Owner = nil) then begin
        Node.Free;
        continue;
      end;
      Nodes[Count] := Node;
      Names[Count] := Name;
      Inc(Count);
      if Owner = nil then Roots.Add(Node)
      else begin
        Children := TJSONArray(Owner.Find('children'));
        if Children = nil then begin
          Children := TJSONArray.Create;
          Owner.Add('children', Children);
        end;
        Children.Add(Node);
      end;
    end;
    AResponse.Add('result', Roots);
    Roots := nil;
  finally
    Roots.Free;
  end;
end;

procedure TTopazLSPServer.Formatting(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Raw: TTopazLSPStrings;
  Lines, I: Integer;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Raw := LanguageQuery('format', Doc, 100, 0);
  if (Length(Raw) = 0) or (Raw[0] = Doc.Content) then begin
    AResponse.Add('result', TJSONArray.Create);
    exit;
  end;
  Lines := 0;
  for I := 1 to Length(Doc.Content) do
    if Doc.Content[I] = #10 then Inc(Lines);
  AResponse.Add('result', TJSONArray.Create([TJSONObject.Create([
    'range', MakeRange(0, 0, Lines + 1, 0), 'newText', Raw[0]])]));
end;

procedure TTopazLSPServer.Folding(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Raw: TTopazLSPStrings;
  Items: TJSONArray;
  I: Integer;
  Kind: UnicodeString;
  Item: TJSONObject;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Raw := LanguageQuery('folds', Doc, 0, 0);
  Items := TJSONArray.Create;
  try
    for I := 0 to High(Raw) do begin
      Item := TJSONObject.Create(['startLine', FieldInt(Raw[I], 0), 'endLine', FieldInt(Raw[I], 1)]);
      Kind := FieldOf(Raw[I], 2);
      if Kind = 'comment' then Item.Add('kind', 'comment')
      else Item.Add('kind', 'region');
      Items.Add(Item);
    end;
    AResponse.Add('result', Items);
    Items := nil;
  finally
    Items.Free;
  end;
end;

function SemanticType(const AKind: UnicodeString): Integer;
begin
  if (AKind = 'keyword') or (AKind = 'const') then Result := 0
  else if AKind = 'identifier' then Result := 1
  else if AKind = 'operator' then Result := 2
  else if AKind = 'type' then Result := 3
  else if (AKind = 'comment') or (AKind = 'doc') then Result := 4
  else if AKind = 'number' then Result := 5
  else if AKind = 'string' then Result := 6
  else if AKind = 'function' then Result := 7
  else if AKind = 'property' then Result := 8
  else if AKind = 'enum' then Result := 9
  else Result := -1;
end;

procedure TTopazLSPServer.LanguageTokens(const ADoc: TTopazLSPDocument; AData: TJSONArray);
var
  Raw: TTopazLSPStrings;
  Lengths: array of Integer;
  I, J, L, C, EL, EC, TokenType, PrevLine, PrevColumn, Stop, Start, Current: Integer;
begin
  Raw := LanguageQuery('tokens', ADoc, 0, 0);
  SetLength(Lengths, 1);
  Current := 0;
  J := 1;
  while J <= Length(ADoc.Content) do begin
    if ADoc.Content[J] in [#10, #13] then begin
      Lengths[High(Lengths)] := Current;
      SetLength(Lengths, Length(Lengths) + 1);
      Current := 0;
      if (ADoc.Content[J] = #13) and (J < Length(ADoc.Content)) and (ADoc.Content[J + 1] = #10) then Inc(J);
    end else
      Inc(Current);
    Inc(J);
  end;
  Lengths[High(Lengths)] := Current;
  begin
    PrevLine := 0;
    PrevColumn := 0;
    for I := 0 to High(Raw) do begin
      TokenType := SemanticType(FieldOf(Raw[I], 4));
      if TokenType < 0 then continue;
      L := FieldInt(Raw[I], 0);
      C := FieldInt(Raw[I], 1);
      EL := FieldInt(Raw[I], 2);
      EC := FieldInt(Raw[I], 3);
      while L <= EL do begin
        Start := 0;
        if L = FieldInt(Raw[I], 0) then Start := C;
        Stop := EC;
        if L < EL then begin
          if L < Length(Lengths) then Stop := Lengths[L] else Stop := Start;
        end;
        if (Stop > Start) and ((L > PrevLine) or ((L = PrevLine) and (Start >= PrevColumn))) then begin
          AData.Add(L - PrevLine);
          if L = PrevLine then AData.Add(Start - PrevColumn) else AData.Add(Start);
          AData.Add(Stop - Start);
          AData.Add(TokenType);
          AData.Add(0);
          PrevLine := L;
          PrevColumn := Start;
        end;
        Inc(L);
      end;
    end;
  end;
end;

{ ETopazLSPRequestError }

constructor ETopazLSPRequestError.Create(ACode: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FCode := ACode;
end;

{ TTopazLSPServer }

constructor TTopazLSPServer.Create;
var
  InputStream, OutputStream: THandleStream;
begin
  {$ifdef Windows}
  InputStream := THandleStream.Create(GetStdHandle(STD_INPUT_HANDLE));
  OutputStream := THandleStream.Create(GetStdHandle(STD_OUTPUT_HANDLE));
  {$else}
  InputStream := THandleStream.Create(StdInputHandle);
  OutputStream := THandleStream.Create(StdOutputHandle);
  {$endif}
  Create(InputStream, OutputStream, True);
end;

constructor TTopazLSPServer.Create(AInput, AOutput: TStream; AOwnsStreams: Boolean);
begin
  inherited Create;
  FConnection := TTopazLSPConnection.Create(AInput, AOutput, AOwnsStreams);
  InitializeStructure;
end;

constructor TTopazLSPServer.Create(AConnection: TTopazLSPRpcConnection);
begin
  inherited Create;
  if (AConnection = nil) or AConnection.Closed then
    raise ETopazLSPProtocolError.Create('An open LSP connection is required.');
  FRpc := AConnection;
  FRpc.AddReference;
  InitializeStructure;
end;

procedure TTopazLSPServer.InitializeStructure;
begin
  FState := lsCreated;
  FExitCode := 1;
  FDocuments := TStringList.Create;
  FDocuments.CaseSensitive := True;
  FDocuments.Sorted := True;
  FProjectStructure := TTopazASTProject.Create;
end;

destructor TTopazLSPServer.Destroy;
var
  I: SizeInt;
begin
  if FDocuments <> nil then
    for I := 0 to FDocuments.Count - 1 do FDocuments.Objects[I].Free;
  FDocuments.Free;
  FProjectStructure.Free;
  FConnection.Free;
  if FRpc <> nil then FRpc.ReleaseReference;
  inherited Destroy;
end;

procedure TTopazLSPServer.LogError(const AMessage: String);
begin
  WriteLn(StdErr, 'Topaz LSP: ', AMessage);
end;

function TTopazLSPServer.FindDocument(const AURI: UnicodeString): TTopazLSPDocument;
var
  I: SizeInt;
begin
  I := FDocuments.IndexOf(UTF8Encode(AURI));
  if I < 0 then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Document is not open.');
  Result := TTopazLSPDocument(FDocuments.Objects[I]);
end;

procedure TTopazLSPServer.Initialize(const ARequest, AResponse: TJSONObject);
var
  Capabilities: TJSONObject;
begin
  Params(ARequest);
  if FState <> lsCreated then
    raise ETopazLSPRequestError.Create(InvalidRequest, 'Server was already initialized.');
  Capabilities := TJSONObject.Create([
    'positionEncoding', 'utf-16',
    'textDocumentSync', TJSONObject.Create([
      'openClose', True, 'change', 2]),
    'diagnosticProvider', TJSONObject.Create([
      'interFileDependencies', False, 'workspaceDiagnostics', False]),
    'completionProvider', TJSONObject.Create([
      'triggerCharacters', TJSONArray.Create(['.']), 'resolveProvider', False]),
    'hoverProvider', True,
    'signatureHelpProvider', TJSONObject.Create([
      'triggerCharacters', TJSONArray.Create(['(', ','])]),
    'definitionProvider', True,
    'referencesProvider', True,
    'documentHighlightProvider', True,
    'renameProvider', True,
    'documentSymbolProvider', True,
    'documentFormattingProvider', True,
    'foldingRangeProvider', True,
    'semanticTokensProvider', TJSONObject.Create([
      'legend', TJSONObject.Create([
        'tokenTypes', TJSONArray.Create([
          'keyword', 'variable', 'operator', 'type', 'comment', 'number', 'string',
          'function', 'property', 'enumMember']),
        'tokenModifiers', TJSONArray.Create]),
      'full', True])]);
  AResponse.Add('result', TJSONObject.Create([
    'capabilities', Capabilities,
    'serverInfo', TJSONObject.Create(['name', 'Topaz', 'version', '2026.1'])]));
  FState := lsInitializing;
end;

procedure TTopazLSPServer.DidOpen(const ARequest: TJSONObject);
var
  P: TJSONObject;
  Doc: TTopazLSPDocument;
  URI, Content: UnicodeString;
  Version: Integer;
begin
  P := DocumentParams(ARequest);
  URI := RequireString(P, 'uri');
  RequireString(P, 'languageId');
  Content := RequireString(P, 'text');
  Version := RequireInteger(P, 'version');
  if (URI = '') or (FDocuments.IndexOf(UTF8Encode(URI)) >= 0) then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Document URI is empty or already open.');
  if FProjectStructure.Modules.FindModule(URIToPath(URI)) <> nil then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Document path is already open under another URI.');
  Doc := TTopazLSPDocument.Create;
  try
    Doc.URI := URI;
    Doc.Content := Content;
    Doc.Version := Version;
    Inc(FDocumentGeneration);
    Doc.Generation := FDocumentGeneration;
    FProjectStructure.LoadModule(URIToPath(URI), Content);
    Doc.Module := FProjectStructure.Modules.FindModule(URIToPath(URI));
    FDocuments.AddObject(UTF8Encode(URI), Doc);
  except
    Doc.Free;
    raise;
  end;
end;

procedure TTopazLSPServer.DidChange(const ARequest: TJSONObject);
var
  P, Change, RangeObject: TJSONObject;
  Changes: TJSONData;
  Doc: TTopazLSPDocument;
  Text, Replacement: UnicodeString;
  I, StartOffset, EndOffset: SizeInt;
  Version: Integer;
begin
  P := DocumentParams(ARequest);
  Doc := FindDocument(RequireString(P, 'uri'));
  Version := RequireInteger(P, 'version');
  if Version <= Doc.Version then
    raise ETopazLSPRequestError.Create(InvalidParams, 'Document version must increase.');
  Changes := Params(ARequest).Find('contentChanges');
  if (Changes = nil) or (Changes.JSONType <> jtArray) or (Changes.Count = 0) then
    raise ETopazLSPRequestError.Create(InvalidParams, 'contentChanges must be a nonempty array.');
  Text := Doc.Content;
  for I := 0 to Changes.Count - 1 do begin
    Change := RequireObject(Changes.Items[I], 'content change');
    Replacement := RequireString(Change, 'text');
    if Change.Find('range') = nil then Text := Replacement
    else begin
      RangeObject := RequireObject(Change.Find('range'), 'range');
      StartOffset := PositionOffset(Text, RequireObject(RangeObject.Find('start'), 'range.start'));
      EndOffset := PositionOffset(Text, RequireObject(RangeObject.Find('end'), 'range.end'));
      if EndOffset < StartOffset then
        raise ETopazLSPRequestError.Create(InvalidParams, 'Source range is reversed.');
      Delete(Text, StartOffset, EndOffset - StartOffset);
      Insert(Replacement, Text, StartOffset);
    end;
  end;
  Doc.Module.Update(Text);
  Doc.Content := Text;
  Doc.Version := Version;
end;

procedure TTopazLSPServer.DidClose(const ARequest: TJSONObject);
var
  Doc: TTopazLSPDocument;
  I: SizeInt;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  I := FDocuments.IndexOf(UTF8Encode(Doc.URI));
  FProjectStructure.RemoveModule(URIToPath(Doc.URI));
  FDocuments.Delete(I);
  Doc.Free;
end;

procedure TTopazLSPServer.SemanticTokens(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Tokens: TTopazASTTokenArray;
  Token: TTopazASTToken;
  Data: TJSONArray;
  I, J, Start, Line, Column, PreviousLine, PreviousColumn, PreviousEnd, TokenType: SizeInt;
  PartLength, DeltaColumn: SizeInt;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Data := TJSONArray.Create;
  try
    if Assigned(TopazLSPLanguageQuery) then begin
      LanguageTokens(Doc, Data);
      AResponse.Add('result', TJSONObject.Create(['data', Data]));
      Data := nil;
      exit;
    end;
    Tokens := Doc.Module.TokenSnapshot;
    PreviousLine := 0;
    PreviousColumn := 0;
    PreviousEnd := 0;
    for I := 0 to High(Tokens) do begin
      Token := Tokens[I];
      case Token.Typ of
        ttKeyword, ttConst: TokenType := 0;
        ttIdentifier: TokenType := 1;
        ttOperator, ttSpecial: TokenType := 2;
        ttType: TokenType := 3;
        ttComment, ttDocs: TokenType := 4;
        ttNumber: TokenType := 5;
        ttString, ttChar: TokenType := 6;
      else
        continue;
      end;
      Line := Token.Position.Line - 1;
      Column := Token.Position.Column - 1;
      Start := 1;
      J := 1;
      while J <= Length(Token.SourceText) + 1 do begin
        if (J > Length(Token.SourceText)) or (Token.SourceText[J] in [#10, #13]) then begin
          PartLength := J - Start;
          if (PartLength > 0) and (Line >= 0) and (Column >= 0) then begin
            if (Line < PreviousLine) or ((Line = PreviousLine) and (Column < PreviousColumn)) then
              raise ETopazLSPRequestError.Create(InternalError, 'Semantic tokens are not ordered.');
            if (Line > PreviousLine) or (Column >= PreviousEnd) then begin
              if Line = PreviousLine then DeltaColumn := Column - PreviousColumn
              else DeltaColumn := Column;
              Data.Add(Line - PreviousLine);
              Data.Add(DeltaColumn);
              Data.Add(PartLength);
              Data.Add(TokenType);
              Data.Add(0);
              PreviousLine := Line;
              PreviousColumn := Column;
              PreviousEnd := Column + PartLength;
            end;
          end;
          Inc(Line);
          Column := 0;
          if (J < Length(Token.SourceText)) and (Token.SourceText[J] = #13) and
            (Token.SourceText[J + 1] = #10) then Inc(J);
          Start := J + 1;
        end;
        Inc(J);
      end;
    end;
    AResponse.Add('result', TJSONObject.Create(['data', Data]));
    Data := nil;
  finally
    Data.Free;
  end;
end;

procedure TTopazLSPServer.Diagnostics(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Snapshot: TTopazASTDiagnostics;
  Diagnostic: TTopazASTDiagnostic;
  Items: TJSONArray;
  PreviousResult: TJSONData;
  ResultID: String;
  I, StartLine, StartColumn, EndLine, EndColumn: SizeInt;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  ResultID := IntToStr(Doc.Generation) + ':' + IntToStr(Doc.Version);
  PreviousResult := Params(ARequest).Find('previousResultId');
  if PreviousResult <> nil then begin
    if PreviousResult.JSONType <> jtString then
      raise ETopazLSPRequestError.Create(InvalidParams, 'previousResultId must be a string.');
    if PreviousResult.AsString = ResultID then begin
      AResponse.Add('result', TJSONObject.Create(['kind', 'unchanged', 'resultId', ResultID]));
      exit;
    end;
  end;
  Snapshot := Doc.Module.DiagnosticSnapshot;
  Items := TJSONArray.Create;
  try
    for I := 0 to High(Snapshot) do begin
      Diagnostic := Snapshot[I];
      StartLine := Diagnostic.Range.Start.Line - 1;
      StartColumn := Diagnostic.Range.Start.Column - 1;
      EndLine := Diagnostic.Range.Stop.Line - 1;
      EndColumn := Diagnostic.Range.Stop.Column - 1;
      if (StartLine < 0) or (StartColumn < 0) or (EndLine < StartLine) or
        ((EndLine = StartLine) and (EndColumn < StartColumn)) then
        raise ETopazLSPRequestError.Create(InternalError, 'Invalid diagnostic source range.');
      Items.Add(TJSONObject.Create([
        'range', TJSONObject.Create([
          'start', TJSONObject.Create(['line', StartLine, 'character', StartColumn]),
          'end', TJSONObject.Create(['line', EndLine, 'character', EndColumn])]),
        'severity', 1, 'code', Diagnostic.Code, 'source', 'Topaz',
        'message', UTF8Encode(Diagnostic.Message)]));
    end;
    AResponse.Add('result', TJSONObject.Create([
      'kind', 'full', 'resultId', ResultID, 'items', Items]));
    Items := nil;
  finally
    Items.Free;
  end;
end;

function TTopazLSPServer.HandleRequest(const AData: TJSONObject): UnicodeString;
var
  ID, Value: TJSONData;
  Response: TJSONObject;
  Method: UnicodeString;
  IsNotification: Boolean;
begin
  Result := '';
  if AData = nil then exit(ErrorResponse(nil, InvalidRequest, 'Request must be an object.'));
  ID := AData.Find('id');
  if (ID <> nil) and not ((ID.JSONType = jtString) or
    ((ID is TJSONNumber) and
      (TJSONNumber(ID).NumberType in [ntInteger, ntInt64]) and
      (ID.AsInt64 >= Low(Integer)) and (ID.AsInt64 <= High(Integer)))) then
    exit(ErrorResponse(nil, InvalidRequest, 'Request ID must be a string or integer.'));
  IsNotification := ID = nil;
  Value := AData.Find('jsonrpc');
  if (Value = nil) or (Value.JSONType <> jtString) or (Value.AsString <> '2.0') then
    exit(ErrorResponse(ID, InvalidRequest, 'jsonrpc must be 2.0.'));
  Value := AData.Find('method');
  if (Value = nil) and ((AData.Find('result') <> nil) or
    (AData.Find('error') <> nil)) then begin
    LogError('Unexpected JSON-RPC response; no server request is pending.');
    exit;
  end;
  if (Value = nil) or (Value.JSONType <> jtString) then
    exit(ErrorResponse(ID, InvalidRequest, 'method must be a string.'));
  if (AData.Find('result') <> nil) or (AData.Find('error') <> nil) then
    exit(ErrorResponse(ID, InvalidRequest, 'A request cannot also be a response.'));
  Method := Value.AsUnicodeString;
  Response := TJSONObject.Create;
  try
    try
      if Method = 'exit' then begin
        if not IsNotification then
          raise ETopazLSPRequestError.Create(InvalidRequest, 'exit must be a notification.');
        if FState = lsShutdown then FExitCode := 0;
        FState := lsClosed;
        exit;
      end;
      if Method = 'initialize' then begin
        if IsNotification then
          raise ETopazLSPRequestError.Create(InvalidRequest, 'initialize must be a request.');
        Initialize(AData, Response);
      end else begin
        if FState = lsCreated then begin
          if IsNotification then exit;
          raise ETopazLSPRequestError.Create(ServerNotInitialized, 'Server is not initialized.');
        end;
        if (FState = lsShutdown) or (FState = lsClosed) then
          raise ETopazLSPRequestError.Create(InvalidRequest, 'Server has shut down.');
        if Method = 'initialized' then begin
          if not IsNotification or (FState <> lsInitializing) then
            raise ETopazLSPRequestError.Create(InvalidRequest, 'Unexpected initialized message.');
          Params(AData);
          FState := lsRunning;
        end else if Method = 'shutdown' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 'shutdown must be a request.');
          FState := lsShutdown;
          Response.Add('result', TJSONNull.Create);
        end else if FState <> lsRunning then
          raise ETopazLSPRequestError.Create(InvalidRequest, 'initialized notification is required.')
        else if (Method = 'textDocument/didOpen') or (Method = 'textDocument/didChange') or
          (Method = 'textDocument/didClose') then begin
          if not IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 'Document synchronization must be a notification.');
          if Method = 'textDocument/didOpen' then DidOpen(AData)
          else if Method = 'textDocument/didChange' then DidChange(AData)
          else DidClose(AData);
        end else if Method = 'textDocument/semanticTokens/full' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 'semanticTokens/full must be a request.');
          SemanticTokens(AData, Response);
        end else if Method = 'textDocument/diagnostic' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 'textDocument/diagnostic must be a request.');
          Diagnostics(AData, Response);
        end else if (Method = 'textDocument/completion') or (Method = 'textDocument/hover') or
          (Method = 'textDocument/signatureHelp') or (Method = 'textDocument/definition') or
          (Method = 'textDocument/references') or (Method = 'textDocument/documentHighlight') or
          (Method = 'textDocument/rename') or (Method = 'textDocument/documentSymbol') or
          (Method = 'textDocument/formatting') or (Method = 'textDocument/foldingRange') then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, UTF8Encode(Method) + ' must be a request.');
          if Method = 'textDocument/completion' then Completion(AData, Response)
          else if Method = 'textDocument/hover' then Hover(AData, Response)
          else if Method = 'textDocument/signatureHelp' then SignatureHelp(AData, Response)
          else if Method = 'textDocument/definition' then Definition(AData, Response)
          else if Method = 'textDocument/references' then References(AData, Response)
          else if Method = 'textDocument/documentHighlight' then Highlights(AData, Response)
          else if Method = 'textDocument/rename' then Rename(AData, Response)
          else if Method = 'textDocument/documentSymbol' then DocumentSymbols(AData, Response)
          else if Method = 'textDocument/formatting' then Formatting(AData, Response)
          else Folding(AData, Response);
        end else if IsNotification then
          exit
        else
          raise ETopazLSPRequestError.Create(MethodNotFound, 'Unsupported method: ' + UTF8Encode(Method));
      end;
      if IsNotification then exit;
      Response.Add('jsonrpc', '2.0');
      Response.Add('id', ID.Clone);
      Result := UTF8Decode(Response.AsJSON);
    except
      on E: ETopazLSPRequestError do begin
        if IsNotification then LogError(E.Message)
        else Result := ErrorResponse(ID, E.Code, E.Message);
      end;
      on E: Exception do begin
        LogError(E.ClassName + ': ' + E.Message);
        if not IsNotification then
          Result := ErrorResponse(ID, InternalError, 'Internal server error.');
      end;
    end;
  finally
    Response.Free;
  end;
end;

function TTopazLSPServer.ProcessMessage(const AData: UnicodeString): UnicodeString;
var
  Data: TJSONData;
begin
  Data := nil;
  try
    try
      Data := GetJSON(UTF8Encode(AData));
    except
      on E: EJSONParser do
        exit(ErrorResponse(nil, ParseError, 'Invalid JSON: ' + E.Message));
    end;
    if (Data = nil) or (Data.JSONType <> jtObject) then
      exit(ErrorResponse(nil, InvalidRequest, 'LSP message must be an object; batches are not supported.'));
    Result := HandleRequest(TJSONObject(Data));
  finally
    Data.Free;
  end;
end;

procedure TTopazLSPServer.Run;
var
  Message, Response: UnicodeString;
begin
  try
    if FRpc <> nil then begin
      FRpc.AttachHandler(@ProcessMessage);
      try
        while (FState <> lsClosed) and FRpc.Pump do ;
      finally
        FRpc.DetachHandler;
        FRpc.Close;
      end;
    end else
      while FState <> lsClosed do begin
        if not FConnection.ReadMessage(Message) then break;
        Response := ProcessMessage(Message);
        if Response <> '' then FConnection.SendMessage(Response);
      end;
  finally
    FState := lsClosed;
  end;
end;

end.
