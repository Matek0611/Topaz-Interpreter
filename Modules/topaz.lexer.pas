unit Topaz.Lexer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Parser.Common;

type

  { ETopazSourceIllegalChar }

  ETopazSourceIllegalChar = class(ETopazSourceError)
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition;
      const AMsg: TTopazSourceString);
  end;

  { ETopazSourceExpectedChar }

  ETopazSourceExpectedChar = class(ETopazSourceError)
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition;
      const AMsg: TTopazSourceString);
  end;

  { TTopazSourceLexer }

  TTopazSourceLexer = class
  private
    FCode: TTopazSourceString;
    FFileName: TTopazSourceString;
    FPosition: TTopazSourcePosition;
    FCurrent: TTopazSourceChar;
    FTokens: TTopazSourceTokenList;
  public
    constructor Create(const AFileName, ACode: TTopazSourceString);
    destructor Destroy; override;

    procedure Next;

    procedure SkipSingleComment;
    procedure SkipMultiComment;

    function Tokenize: TTopazSourceTokenArray;
  end;

implementation

{ ETopazSourceIllegalChar }

constructor ETopazSourceIllegalChar.Create(const AStart,
  AEnd: TTopazSourcePosition; const AMsg: TTopazSourceString);
begin
  inherited Create(AStart, AEnd, AMsg, TOPAZ_SOURCE_ILLEGAL_CHAR);

  FName := 'Illegar Character';
end;

{ ETopazSourceExpectedChar }

constructor ETopazSourceExpectedChar.Create(const AStart,
  AEnd: TTopazSourcePosition; const AMsg: TTopazSourceString);
begin
  inherited Create(AStart, AEnd, AMsg, TOPAZ_SOURCE_EXPECTED_CHAR);

  FName := 'Expected Character';
end;

{ TTopazSourceLexer }

constructor TTopazSourceLexer.Create(const AFileName, ACode: TTopazSourceString
  );
begin
  inherited Create;

  FFileName := AFileName;
  FCode := ACode;
  FCurrent := #0;
  FTokens := TTopazSourceTokenList.Create();
  FPosition := TTopazSourcePosition.Create(ACode, AFileName);

  Next;
end;

destructor TTopazSourceLexer.Destroy;
begin
  FTokens.Free;

  inherited Destroy;
end;

procedure TTopazSourceLexer.Next;
begin
  FPosition.Next(FCurrent);

  if FPosition.Index <= Length(FCode) then
    FCurrent := FCode[FPosition.Index]
  else
    FCurrent := #0;
end;

procedure TTopazSourceLexer.SkipSingleComment;
begin
  Next;

  while not (FCurrent in [#0, #10, #13]) do Next;

  Next;
  if FCurrent = #10 then Next;
end;

procedure TTopazSourceLexer.SkipMultiComment;
begin
  Next;

  while not (FCurrent in [#0, '}']) do Next;

  Next;
end;

function TTopazSourceLexer.Tokenize: TTopazSourceTokenArray;
begin
  FTokens.Clear;

  while FCurrent <> #0 do begin
    case FCurrent of
      #9..#13, #32, #133, #160, #5760, #8192..#8202, #8232, #8233,
      #8239, #8287, #12288: Next; // whitespace
      //...
    end;
  end;
  FTokens.Add(TTopazSourceToken.Create(stkEOF, '', FPosition, TTopazSourcePosition.Empty));
  Result := FTokens.ArrayCopy;
end;

end.

