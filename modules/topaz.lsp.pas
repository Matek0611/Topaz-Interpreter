{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.LSP;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  Topaz.Structure, Topaz.LSP.Protocol, Topaz.LSP.Rpc, Topaz.ErrorMessages, Topaz.NativesAPI;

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
  TTopazLSPLengths = array of Integer;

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
    FIndentWidth: Integer;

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
    procedure PrepareRename(const ARequest, AResponse: TJSONObject);
    procedure InlayHints(const ARequest, AResponse: TJSONObject);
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
  TopazLSPDocumentPath: UnicodeString = '';

implementation

uses
  {$ifdef Windows}Windows,{$else}BaseUnix,{$endif}
  URIParser, Topaz.SourceUtils, Topaz.Lexer;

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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmMustBeAnObject, [AName]));
  Result := TJSONObject(AData);
end;

function RequireString(AObject: TJSONObject; const AName: String): UnicodeString;
var
  Value: TJSONData;
begin
  Value := AObject.Find(AName);
  if (Value = nil) or (Value.JSONType <> jtString) then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmMustBeAString, [AName]));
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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmMustBeAnLSPInteger, [AName]));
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
    Result := TopazUTF8Decode(Response.AsJSON);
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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmNegativeSourcePosition));
  Start := 1;
  for I := 1 to Line do begin
    while (Start <= Length(AText)) and not (AText[Start] in [#10, #13]) do Inc(Start);
    if Start > Length(AText) then
      raise ETopazLSPRequestError.Create(InvalidParams, 
          TopazMessage(tmSourceLineIsOutsideTheDocument));
    if (AText[Start] = #13) and (Start < Length(AText)) and
      (AText[Start + 1] = #10) then Inc(Start);
    Inc(Start);
  end;
  Stop := Start;
  while (Stop <= Length(AText)) and not (AText[Stop] in [#10, #13]) do Inc(Stop);
  if Column > Stop - Start then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmSourceColumnIsOutsideTheLine));
  Result := Start + Column;
  if (Result > Start) and (Result < Stop) and
    (Ord(AText[Result - 1]) >= $D800) and (Ord(AText[Result - 1]) <= $DBFF) and
    (Ord(AText[Result]) >= $DC00) and (Ord(AText[Result]) <= $DFFF) then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmSourcePositionSplitsASurrogatePair));
end;

function NormalizeLines(const AText: UnicodeString): UnicodeString;
begin
  Result := AText;
  if Pos(UnicodeString(#13), Result) = 0 then exit;
  Result := UnicodeStringReplace(Result, #13#10, #10, [rfReplaceAll]);
  Result := UnicodeStringReplace(Result, #13, #10, [rfReplaceAll]);
end;

function LanguageQuery(const AName: String; const ADoc: TTopazLSPDocument; ALine, AColumn: Integer): TTopazLSPStrings;
var
  Text: UnicodeString;
begin
  Result := nil;
  if not Assigned(TopazLSPLanguageQuery) then exit;
  if LowerCase(Copy(ADoc.URI, 1, 5)) = 'file:' then TopazLSPDocumentPath := URIToPath(ADoc.URI)
  else TopazLSPDocumentPath := '';
  if AName = 'format' then Text := ADoc.Content
  else Text := NormalizeLines(ADoc.Content);
  try
    Result := TopazLSPLanguageQuery(AName, Text, ALine, AColumn);
  finally
    TopazLSPDocumentPath := '';
  end;
end;

function LineLengths(const AText: UnicodeString): TTopazLSPLengths;
var
  I, Current: Integer;
begin
  Result := nil;
  SetLength(Result, 1);
  Current := 0;
  I := 1;
  while I <= Length(AText) do begin
    if AText[I] in [#10, #13] then begin
      Result[High(Result)] := Current;
      SetLength(Result, Length(Result) + 1);
      Current := 0;
      if (AText[I] = #13) and (I < Length(AText)) and (AText[I + 1] = #10) then Inc(I);
    end else
      Inc(Current);
    Inc(I);
  end;
  Result[High(Result)] := Current;
end;

function LineText(const AText: UnicodeString; ALine: Integer): UnicodeString;
var
  Normal: UnicodeString;
  I, L, Start: Integer;
begin
  Result := '';
  Normal := NormalizeLines(AText);
  L := 0;
  Start := 1;
  for I := 1 to Length(Normal) + 1 do
    if (I > Length(Normal)) or (Normal[I] = #10) then begin
      if L = ALine then exit(Copy(Normal, Start, I - Start));
      Inc(L);
      Start := I + 1;
    end;
end;

function IsKeyword(const AWord: UnicodeString): Boolean;
var
  I: Integer;
  Upper: UnicodeString;
begin
  Upper := UnicodeUpperCase(AWord);
  for I := 0 to High(TOPAZSOURCELEXER_KEYWORDS) do
    if UnicodeString(TOPAZSOURCELEXER_KEYWORDS[I]) = Upper then exit(True);
  Result := False;
end;

function IsIdentifierName(const AName: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := False;
  if AName = '' then exit;
  for I := 1 to Length(AName) do
    if not ((AName[I] in ['A'..'Z', 'a'..'z', '_']) or (Ord(AName[I]) > 191) or
      ((I > 1) and (AName[I] in ['0'..'9'])) or ((I = 1) and (AName[I] = '&'))) then exit;
  Result := not IsKeyword(AName);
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
  else if AKind = 'generator' then Result := 3
  else if AKind = 'type' then Result := 7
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

function SymbolKindOf(const AKind, ATypeName: UnicodeString): Integer;
begin
  if (AKind = 'function') or (AKind = 'generator') then Result := 12
  else if AKind = 'method' then Result := 6
  else if AKind = 'constructor' then Result := 9
  else if AKind = 'property' then Result := 7
  else if AKind = 'enummember' then Result := 22
  else if AKind = 'var' then Result := 13
  else if AKind = 'const' then Result := 14
  else if AKind = 'event' then Result := 24
  else if (ATypeName = 'record') or (ATypeName = 'union') then Result := 23
  else if ATypeName = 'enum' then Result := 10
  else if ATypeName = 'feature' then Result := 11
  else Result := 5;
end;

function IsOutlineKind(const AKind: UnicodeString): Boolean;
begin
  Result := (AKind = 'function') or (AKind = 'generator') or (AKind = 'method') or (AKind = 'constructor') or
    (AKind = 'property') or (AKind = 'type') or (AKind = 'enummember') or (AKind = 'var') or (AKind = 'const');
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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmNegativeSourcePosition));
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
  Word := LanguageQuery('wordat', Doc, Line, Column);
  Size := 1;
  Target := '';
  if (Length(Word) > 0) and (Word[0] <> '') then begin
    Size := Length(Word[0]);
    Target := Word[0];
  end;
  Raw := LanguageQuery('definitionfile', Doc, Line, Column);
  if Length(Raw) = 3 then begin
    DefLine := StrToIntDef(UTF8Encode(Raw[1]), 0);
    DefColumn := StrToIntDef(UTF8Encode(Raw[2]), 0);
    AResponse.Add('result', TJSONObject.Create([
      'uri', TopazUTF8Decode(FilenameToURI(UTF8Encode(Raw[0]))),
      'range', MakeRange(DefLine, DefColumn, DefLine, DefColumn)]));
    exit;
  end;
  Raw := LanguageQuery('definition', Doc, Line, Column);
  if Length(Raw) < 2 then begin
    AResponse.Add('result', TJSONNull.Create);
    exit;
  end;
  DefLine := StrToIntDef(UTF8Encode(Raw[0]), 0);
  DefColumn := NameColumn(NormalizeLines(Doc.Content), DefLine, StrToIntDef(UTF8Encode(Raw[1]), 0), Target);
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
  if not IsIdentifierName(NewName) then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmTheNewNameIsNotAValid));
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

procedure TTopazLSPServer.PrepareRename(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Line, Column, I, L, C, N: Integer;
  Raw, Word: TTopazLSPStrings;
begin
  PositionOf(ARequest, Doc, Line, Column);
  Word := LanguageQuery('wordat', Doc, Line, Column);
  if (Length(Word) > 0) and IsIdentifierName(Word[0]) then begin
    Raw := LanguageQuery('references', Doc, Line, Column);
    for I := 0 to High(Raw) do begin
      L := FieldInt(Raw[I], 0);
      C := FieldInt(Raw[I], 1);
      N := FieldInt(Raw[I], 2);
      if (L = Line) and (Column >= C) and (Column <= C + N) then begin
        AResponse.Add('result', TJSONObject.Create(['range', MakeRange(L, C, L, C + N), 'placeholder', Word[0]]));
        exit;
      end;
    end;
  end;
  AResponse.Add('result', TJSONNull.Create);
end;

procedure TTopazLSPServer.InlayHints(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Range: TJSONObject;
  Raw: TTopazLSPStrings;
  Items: TJSONArray;
  From, Upto, I, J, Start: Integer;
  Entry: UnicodeString;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Range := RequireObject(Params(ARequest).Find('range'), 'range');
  From := RequireInteger(RequireObject(Range.Find('start'), 'range.start'), 'line');
  Upto := RequireInteger(RequireObject(Range.Find('end'), 'range.end'), 'line');
  if From < 0 then From := 0;
  I := High(LineLengths(Doc.Content));
  if Upto > I then Upto := I;
  Items := TJSONArray.Create;
  try
    if Upto >= From then begin
      Raw := LanguageQuery('paramhints', Doc, From, Upto);
      for I := 0 to High(Raw) do begin
        Start := 1;
        for J := 1 to Length(Raw[I]) + 1 do
          if (J > Length(Raw[I])) or (Raw[I][J] = #1) then begin
            Entry := Copy(Raw[I], Start, J - Start);
            if Length(Entry) > 1 then
              Items.Add(TJSONObject.Create(['position', MakePosition(From + I, Ord(Entry[1]) - 1),
                'label', Copy(Entry, 2, MaxInt) + ':', 'kind', 2, 'paddingRight', True]));
            Start := J + 1;
          end;
      end;
    end;
    AResponse.Add('result', Items);
    Items := nil;
  finally
    Items.Free;
  end;
end;

procedure TTopazLSPServer.DocumentSymbols(const ARequest, AResponse: TJSONObject);
var
  Doc: TTopazLSPDocument;
  Raw: TTopazLSPStrings;
  Roots: TJSONArray;
  Nodes: array of TJSONObject;
  Names, Kinds: array of UnicodeString;
  Ends: array of Integer;
  Lengths: TTopazLSPLengths;
  I, J, L, C, E, Count, OwnerIndex: Integer;
  Kind, Name, Parent, Source, Line: UnicodeString;
  Node, Position: TJSONObject;
  Children: TJSONArray;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Raw := LanguageQuery('symbols', Doc, 0, 0);
  Source := NormalizeLines(Doc.Content);
  Lengths := LineLengths(Source);
  Roots := TJSONArray.Create;
  try
    SetLength(Nodes, Length(Raw));
    SetLength(Names, Length(Raw));
    SetLength(Kinds, Length(Raw));
    SetLength(Ends, Length(Raw));
    Count := 0;
    for I := 0 to High(Raw) do begin
      Kind := FieldOf(Raw[I], 0);
      if not IsOutlineKind(Kind) then continue;
      Name := FieldOf(Raw[I], 1);
      Parent := FieldOf(Raw[I], 6);
      L := FieldInt(Raw[I], 2);
      if (Name = '') or (L < 0) or (L > High(Lengths)) then continue;
      C := FieldInt(Raw[I], 3);
      E := FieldInt(Raw[I], 8);
      if (Kind = 'var') or (Kind = 'const') or (Kind = 'property') or (Kind = 'enummember') or
        (FieldOf(Raw[I], 7) = 'enum') or (E < L) then E := L;
      if E > High(Lengths) then E := High(Lengths);
      OwnerIndex := -1;
      if Parent <> '' then begin
        for J := Count - 1 downto 0 do
          if (Names[J] = Parent) and (Kinds[J] <> 'var') and (Kinds[J] <> 'const') then begin
            OwnerIndex := J;
            break;
          end;
        if OwnerIndex < 0 then continue;
        if ((Kind = 'var') or (Kind = 'const')) and (Kinds[OwnerIndex] <> 'type') then continue;
      end else if (Kind = 'var') or (Kind = 'const') then begin
        Line := LineText(Source, L);
        if (Line = '') or (Line[1] <= ' ') then continue;
      end;
      C := NameColumn(Source, L, C, Name);
      Node := TJSONObject.Create(['name', Name, 'detail', FieldOf(Raw[I], 4),
        'kind', SymbolKindOf(Kind, FieldOf(Raw[I], 7)), 'deprecated', False,
        'range', MakeRange(L, 0, E, Lengths[E]), 'selectionRange', MakeRange(L, C, L, C + Length(Name))]);
      Nodes[Count] := Node;
      Names[Count] := Name;
      Kinds[Count] := Kind;
      Ends[Count] := E;
      if OwnerIndex < 0 then Roots.Add(Node)
      else begin
        if E > Ends[OwnerIndex] then begin
          Ends[OwnerIndex] := E;
          Position := TJSONObject(TJSONObject(Nodes[OwnerIndex].Find('range')).Find('end'));
          Position.Integers['line'] := E;
          Position.Integers['character'] := Lengths[E];
        end;
        Children := TJSONArray(Nodes[OwnerIndex].Find('children'));
        if Children = nil then begin
          Children := TJSONArray.Create;
          Nodes[OwnerIndex].Add('children', Children);
        end;
        Children.Add(Node);
      end;
      Inc(Count);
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
  Lengths: TTopazLSPLengths;
  Options: TJSONData;
  Width: Integer;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  Width := 2;
  Options := Params(ARequest).Find('options');
  if (Options is TJSONObject) and (TJSONObject(Options).Find('tabSize') is TJSONNumber) then
    Width := TJSONObject(Options).Integers['tabSize'];
  if FIndentWidth > 0 then Width := FIndentWidth;
  Raw := LanguageQuery('format', Doc, Width, 0);
  if (Length(Raw) = 0) or (Raw[0] = Doc.Content) then begin
    AResponse.Add('result', TJSONArray.Create);
    exit;
  end;
  Lengths := LineLengths(Doc.Content);
  AResponse.Add('result', TJSONArray.Create([TJSONObject.Create([
    'range', MakeRange(0, 0, High(Lengths), Lengths[High(Lengths)]), 'newText', Raw[0]])]));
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
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnOpenLSPConnectionIsRequired));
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
    raise ETopazLSPRequestError.Create(InvalidParams, TopazMessage(tmDocumentIsNotOpen));
  Result := TTopazLSPDocument(FDocuments.Objects[I]);
end;

procedure TTopazLSPServer.Initialize(const ARequest, AResponse: TJSONObject);
var
  Capabilities: TJSONObject;
  Options: TJSONData;
begin
  Options := Params(ARequest).Find('initializationOptions');
  if (Options is TJSONObject) and (TJSONObject(Options).Find('indentWidth') is TJSONNumber) then
    FIndentWidth := TJSONObject(Options).Integers['indentWidth'];
  if FState <> lsCreated then
    raise ETopazLSPRequestError.Create(InvalidRequest, 
        TopazMessage(tmServerWasAlreadyInitialized));
  Capabilities := TJSONObject.Create([
    'positionEncoding', 'utf-16',
    'textDocumentSync', TJSONObject.Create([
      'openClose', True, 'change', 2]),
    'diagnosticProvider', TJSONObject.Create([
      'interFileDependencies', False, 'workspaceDiagnostics', False]),
    'completionProvider', TJSONObject.Create([
      'triggerCharacters', TJSONArray.Create(['.', '@']), 'resolveProvider', False]),
    'hoverProvider', True,
    'signatureHelpProvider', TJSONObject.Create([
      'triggerCharacters', TJSONArray.Create(['(', ','])]),
    'definitionProvider', True,
    'referencesProvider', True,
    'documentHighlightProvider', True,
    'renameProvider', TJSONObject.Create(['prepareProvider', True]),
    'inlayHintProvider', True,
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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmDocumentURIIsEmptyOrAlreadyOpen));
  if (not Assigned(TopazLSPLanguageQuery)) and (FProjectStructure.Modules.FindModule(URIToPath(URI)) <> nil) then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmDocumentPathIsAlreadyOpenUnderAnother));
  Doc := TTopazLSPDocument.Create;
  try
    Doc.URI := URI;
    Doc.Content := Content;
    Doc.Version := Version;
    Inc(FDocumentGeneration);
    Doc.Generation := FDocumentGeneration;
    if not Assigned(TopazLSPLanguageQuery) then begin
      FProjectStructure.LoadModule(URIToPath(URI), Content);
      Doc.Module := FProjectStructure.Modules.FindModule(URIToPath(URI));
    end;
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
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmDocumentVersionMustIncrease));
  Changes := Params(ARequest).Find('contentChanges');
  if (Changes = nil) or (Changes.JSONType <> jtArray) or (Changes.Count = 0) then
    raise ETopazLSPRequestError.Create(InvalidParams, 
        TopazMessage(tmContentChangesMustBeANonemptyArray));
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
        raise ETopazLSPRequestError.Create(InvalidParams, 
            TopazMessage(tmSourceRangeIsReversed));
      Delete(Text, StartOffset, EndOffset - StartOffset);
      Insert(Replacement, Text, StartOffset);
    end;
  end;
  if Doc.Module <> nil then Doc.Module.Update(Text);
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
  if Doc.Module <> nil then FProjectStructure.RemoveModule(URIToPath(Doc.URI));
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
    Tokens := nil;
    if Doc.Module <> nil then Tokens := Doc.Module.TokenSnapshot;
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
              raise ETopazLSPRequestError.Create(InternalError, 
                  TopazMessage(tmSemanticTokensAreNotOrdered));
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
  Raw: TTopazLSPStrings;
  Severity: Integer;
  I, StartLine, StartColumn, EndLine, EndColumn: SizeInt;
begin
  Doc := FindDocument(RequireString(DocumentParams(ARequest), 'uri'));
  ResultID := IntToStr(Doc.Generation) + ':' + IntToStr(Doc.Version);
  PreviousResult := Params(ARequest).Find('previousResultId');
  if PreviousResult <> nil then begin
    if PreviousResult.JSONType <> jtString then
      raise ETopazLSPRequestError.Create(InvalidParams, 
          TopazMessage(tmPreviousResultIdMustBeAString));
    if PreviousResult.AsString = ResultID then begin
      AResponse.Add('result', TJSONObject.Create(['kind', 'unchanged', 'resultId', ResultID]));
      exit;
    end;
  end;
  Items := TJSONArray.Create;
  try
    Snapshot := nil;
    if Assigned(TopazLSPLanguageQuery) then begin
      Raw := nil;
      if LowerCase(Copy(Doc.URI, Length(Doc.URI) - 3, 4)) <> '.tpk' then
        Raw := LanguageQuery('diagnostics', Doc, 0, 0);
      for I := 0 to High(Raw) do begin
        StartLine := FieldInt(Raw[I], 0);
        StartColumn := FieldInt(Raw[I], 1);
        EndColumn := FieldInt(Raw[I], 2);
        if EndColumn < 1 then EndColumn := 1;
        if StartLine < 0 then StartLine := 0;
        if StartColumn < 0 then StartColumn := 0;
        Severity := 1;
        if FieldOf(Raw[I], 3) = 'warning' then Severity := 2
        else if FieldOf(Raw[I], 3) = 'hint' then Severity := 4;
        Items.Add(TJSONObject.Create([
          'range', MakeRange(StartLine, StartColumn, StartLine, StartColumn + EndColumn),
          'severity', Severity, 'source', 'Topaz', 'message', FieldOf(Raw[I], 4)]));
      end;
    end else if Doc.Module <> nil then
      Snapshot := Doc.Module.DiagnosticSnapshot;
    for I := 0 to High(Snapshot) do begin
      Diagnostic := Snapshot[I];
      StartLine := Diagnostic.Range.Start.Line - 1;
      StartColumn := Diagnostic.Range.Start.Column - 1;
      EndLine := Diagnostic.Range.Stop.Line - 1;
      EndColumn := Diagnostic.Range.Stop.Column - 1;
      if (StartLine < 0) or (StartColumn < 0) or (EndLine < StartLine) or
        ((EndLine = StartLine) and (EndColumn < StartColumn)) then
        raise ETopazLSPRequestError.Create(InternalError, 
            TopazMessage(tmInvalidDiagnosticSourceRange));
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
  if AData = nil then exit(ErrorResponse(nil, InvalidRequest, 
      TopazMessage(tmRequestMustBeAnObject)));
  ID := AData.Find('id');
  if (ID <> nil) and not ((ID.JSONType = jtString) or
    ((ID is TJSONNumber) and
      (TJSONNumber(ID).NumberType in [ntInteger, ntInt64]) and
      (ID.AsInt64 >= Low(Integer)) and (ID.AsInt64 <= High(Integer)))) then
    exit(ErrorResponse(nil, InvalidRequest, TopazMessage(tmRequestIDMustBeAStringOr)));
  IsNotification := ID = nil;
  Value := AData.Find('jsonrpc');
  if (Value = nil) or (Value.JSONType <> jtString) or (Value.AsString <> '2.0') then
    exit(ErrorResponse(ID, InvalidRequest, TopazMessage(tmJsonrpcMustBe20)));
  Value := AData.Find('method');
  if (Value = nil) and ((AData.Find('result') <> nil) or
    (AData.Find('error') <> nil)) then begin
    LogError(TopazMessage(tmUnexpectedJSONRPCResponseNoServerRequest));
    exit;
  end;
  if (Value = nil) or (Value.JSONType <> jtString) then
    exit(ErrorResponse(ID, InvalidRequest, TopazMessage(tmMethodMustBeAString)));
  if (AData.Find('result') <> nil) or (AData.Find('error') <> nil) then
    exit(ErrorResponse(ID, InvalidRequest, TopazMessage(tmARequestCannotAlsoBeAResponse)));
  Method := Value.AsUnicodeString;
  Response := TJSONObject.Create;
  try
    try
      if Method = 'exit' then begin
        if not IsNotification then
          raise ETopazLSPRequestError.Create(InvalidRequest, 
              TopazMessage(tmExitMustBeANotification));
        if FState = lsShutdown then FExitCode := 0;
        FState := lsClosed;
        exit;
      end;
      if Method = 'initialize' then begin
        if IsNotification then
          raise ETopazLSPRequestError.Create(InvalidRequest, 
              TopazMessage(tmInitializeMustBeARequest));
        Initialize(AData, Response);
      end else begin
        if FState = lsCreated then begin
          if IsNotification then exit;
          raise ETopazLSPRequestError.Create(ServerNotInitialized, 
              TopazMessage(tmServerIsNotInitialized));
        end;
        if (FState = lsShutdown) or (FState = lsClosed) then
          raise ETopazLSPRequestError.Create(InvalidRequest, 
              TopazMessage(tmServerHasShutDown));
        if Method = 'initialized' then begin
          if not IsNotification or (FState <> lsInitializing) then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmUnexpectedInitializedMessage));
          Params(AData);
          FState := lsRunning;
        end else if Method = 'shutdown' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmShutdownMustBeARequest));
          FState := lsShutdown;
          Response.Add('result', TJSONNull.Create);
        end else if FState <> lsRunning then
          raise ETopazLSPRequestError.Create(InvalidRequest, 
              TopazMessage(tmInitializedNotificationIsRequired))
        else if (Method = 'textDocument/didOpen') or (Method = 'textDocument/didChange') or
          (Method = 'textDocument/didClose') then begin
          if not IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmDocumentSynchronizationMustBeANotification));
          if Method = 'textDocument/didOpen' then DidOpen(AData)
          else if Method = 'textDocument/didChange' then DidChange(AData)
          else DidClose(AData);
        end else if Method = 'textDocument/semanticTokens/full' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmSemanticTokensFullMustBeARequest));
          SemanticTokens(AData, Response);
        end else if Method = 'textDocument/diagnostic' then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmTextDocumentDiagnosticMustBeARequest));
          Diagnostics(AData, Response);
        end else if (Method = 'textDocument/completion') or (Method = 'textDocument/hover') or
          (Method = 'textDocument/signatureHelp') or (Method = 'textDocument/definition') or
          (Method = 'textDocument/references') or (Method = 'textDocument/documentHighlight') or
          (Method = 'textDocument/rename') or (Method = 'textDocument/documentSymbol') or
          (Method = 'textDocument/formatting') or (Method = 'textDocument/foldingRange') or
          (Method = 'textDocument/prepareRename') or (Method = 'textDocument/inlayHint') then begin
          if IsNotification then
            raise ETopazLSPRequestError.Create(InvalidRequest, 
                TopazMessage(tmMustBeARequest, [UTF8Encode(Method)]));
          if Method = 'textDocument/completion' then Completion(AData, Response)
          else if Method = 'textDocument/hover' then Hover(AData, Response)
          else if Method = 'textDocument/signatureHelp' then SignatureHelp(AData, Response)
          else if Method = 'textDocument/definition' then Definition(AData, Response)
          else if Method = 'textDocument/references' then References(AData, Response)
          else if Method = 'textDocument/documentHighlight' then Highlights(AData, Response)
          else if Method = 'textDocument/rename' then Rename(AData, Response)
          else if Method = 'textDocument/documentSymbol' then DocumentSymbols(AData, Response)
          else if Method = 'textDocument/formatting' then Formatting(AData, Response)
          else if Method = 'textDocument/prepareRename' then PrepareRename(AData, Response)
          else if Method = 'textDocument/inlayHint' then InlayHints(AData, Response)
          else Folding(AData, Response);
        end else if IsNotification then
          exit
        else
          raise ETopazLSPRequestError.Create(MethodNotFound, 
              TopazMessage(tmUnsupportedMethod, [UTF8Encode(Method)]));
      end;
      if IsNotification then exit;
      Response.Add('jsonrpc', '2.0');
      Response.Add('id', ID.Clone);
      Result := TopazUTF8Decode(Response.AsJSON);
    except
      on E: ETopazLSPRequestError do begin
        if IsNotification then LogError(E.Message)
        else Result := ErrorResponse(ID, E.Code, E.Message);
      end;
      on E: Exception do begin
        LogError(E.ClassName + ': ' + E.Message);
        if not IsNotification then
          Result := ErrorResponse(ID, InternalError, TopazMessage(tmInternalServerError));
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
      Data := TopazGetJSON(UTF8Encode(AData));
    except
      on E: EJSONParser do
        exit(ErrorResponse(nil, ParseError, TopazMessage(tmInvalidJSON, [E.Message])));
    end;
    if (Data = nil) or (Data.JSONType <> jtObject) then
      exit(ErrorResponse(nil, InvalidRequest, 
          TopazMessage(tmLSPMessageMustBeAnObjectBatches)));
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
