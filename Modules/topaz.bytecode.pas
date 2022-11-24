unit Topaz.ByteCode;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils;

type

  TTopazByteCodeInstruction = (
    ciNone = 0,

    // basic
    ciGroupBasic = 1,
    ciLiteral,

    // operators
    ciGroupOperators = Ord(ciGroupBasic) shl 4,

    // types
    ciGroupTypes = Ord(ciGroupOperators) shl 4,
    ciPtr, ciByte, ciShort, ciSmall, ciWord, ciI32, ciLword, ciI64, ciQword,
    ciF32, ciF64, ciFi64, ciBool, ciChr, ciWchr, ciAstr, ciWstr, ciRstr,
    ciUstr, ciPchr, ciPwchr, ciEnum, ciRange, ciArray, ciMeta, ciRec, ciType
  );

  { TTopazByteCodeChunk }

  TTopazByteCodeChunk = packed record
  public type
    TTopazByteCodeChunkArray = packed array of TTopazByteCodeChunk;
  public
    Instruction: TTopazByteCodeInstruction;
    Data: TTopazSourceToken;
    Elements: TTopazByteCodeChunkArray;
  public
    constructor Create(const AInstruction: TTopazByteCodeInstruction;
      AData: TTopazSourceToken; AElements: TTopazByteCodeChunkArray);
  end;

  TTopazByteCodeArray = TTopazByteCodeChunk.TTopazByteCodeChunkArray;

  { TTopazByteCode }

  TTopazByteCode = packed record
  private
    Data: TTopazByteCodeArray;
    function GetElement(AID: SizeInt): TTopazByteCodeChunk;
    procedure SetElement(AID: SizeInt; AValue: TTopazByteCodeChunk);
  public
    procedure Clear;
    procedure Add(const AChunk: TTopazByteCodeChunk);
    function Size: SizeInt;

    property Element[AID: SizeInt]: TTopazByteCodeChunk read GetElement write SetElement; default;
  end;

implementation

{ TTopazByteCodeChunk }

constructor TTopazByteCodeChunk.Create(
  const AInstruction: TTopazByteCodeInstruction; AData: TTopazSourceToken;
  AElements: TTopazByteCodeChunkArray);
begin
  Instruction := AInstruction;
  Data := AData;
  Elements := AElements;
end;

{ TTopazByteCode }

function TTopazByteCode.GetElement(AID: SizeInt): TTopazByteCodeChunk;
begin
  Result := Data[AID];
end;

procedure TTopazByteCode.SetElement(AID: SizeInt; AValue: TTopazByteCodeChunk);
begin
  Data[AID] := AValue;
end;

procedure TTopazByteCode.Clear;
begin
  SetLength(Data, 0);
end;

procedure TTopazByteCode.Add(const AChunk: TTopazByteCodeChunk);
begin
  SetLength(Data, Length(Data) + 1);
  Data[High(Data)] := AChunk;
end;

function TTopazByteCode.Size: SizeInt;
begin
  Result := Length(Data);
end;

end.

