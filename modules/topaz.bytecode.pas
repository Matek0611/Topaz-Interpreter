unit Topaz.ByteCode;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazByteCodeInstruction = (
    ciNone = 0,
    ciDot,
    ciSeparator,
    ciBlock,
    ciLiteral
  );

  { TTopazByteCodeInstructionElement }

  TTopazByteCodeInstructionElement = packed class
  public type
    TParametersList = specialize TTopazObjectList<TTopazByteCodeInstructionElement>;
    TValues = specialize TTopazArrayWrapper<TTopazSourceToken>;
  private
    FInstruction: TTopazByteCodeInstruction;
    FParameters: TParametersList;
    FValues: TValues;
  public
    constructor Create(const AInstruction: TTopazByteCodeInstruction);
    destructor Destroy; override;

    function GenerateBytes: TBytes;

    property Instruction: TTopazByteCodeInstruction read FInstruction;
    property Parameters: TParametersList read FParameters;
    property Values: TValues read FValues;
  end;

  { TTopazByteCodeBlock }

  TTopazByteCodeBlock = packed class(TTopazByteCodeInstructionElement.TParametersList)
  public

  end;

  operator +(a, b: TBytes): TBytes;
  operator +(a: TBytes; b: Byte): TBytes;
  operator +(b: Byte; a: TBytes): TBytes;

implementation

operator +(a, b: TBytes): TBytes;
var
  i: SizeInt;
begin
  SetLength(Result, Length(a) + Length(b));

  for i := 0 to High(a) do Result[i] := a[i];
  for i := 0 to High(b) do Result[i + Length(a)] := b[i];
end;

operator +(a: TBytes; b: Byte): TBytes;
begin
  Result := Copy(a, 0, Length(a));
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := b;
end;

operator +(b: Byte; a: TBytes): TBytes;
var
  i: SizeInt;
begin
  SetLength(Result, Length(a) + 1);

  Result[0] := b;
  for i := 0 to High(a) do Result[i + 1] := a[i];
end;

{ TTopazByteCodeInstructionElement }

constructor TTopazByteCodeInstructionElement.Create(
  const AInstruction: TTopazByteCodeInstruction);
begin
  inherited Create;

  FInstruction := AInstruction;
  FParameters := TParametersList.Create;
  FValues.Reset;
end;

destructor TTopazByteCodeInstructionElement.Destroy;
begin
  FParameters.Free;

  inherited Destroy;
end;

function TTopazByteCodeInstructionElement.GenerateBytes: TBytes;
begin
  SetLength(Result, 1);
  Result[0] := Ord(FInstruction);

  //case FInstruction of
  //
  //end;
end;

end.

