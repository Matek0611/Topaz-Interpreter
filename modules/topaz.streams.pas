{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit topaz.streams;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, Math, SysUtils, Topaz.ErrorMessages;

type

  { TTopazStreamHandle }

  TTopazStreamHandle = class
  private
    FReferences: SizeInt;
    FClosed: Boolean;
  public
    Stream: TStream;
    constructor Create(AStream: TStream);
    procedure AddReference;
    procedure ReleaseReference;
    procedure Close;
    function ReadByte(out AByte: Byte): Boolean;
    procedure WriteBytes(const ABytes; ACount: SizeInt);
    function ReadText(ACount: SizeInt; AReadAll: Boolean): UnicodeString;
    function ReadLine(out ALine: UnicodeString): Boolean;
    property Closed: Boolean read FClosed;
    property References: SizeInt read FReferences;
  end;

  { TTopazCsvFields }

  TTopazCsvFields = array of UnicodeString;

  { TTopazCsvDialect }

  TTopazCsvDialect = record
    Delimiter: AnsiChar;
    Quote: AnsiChar;
    Escape: AnsiChar;
    NewLine: RawByteString;
    HasHeader: Boolean;
    MaxFieldLength: SizeInt;
    MaxRecordLength: SizeInt;
    class function Standard: TTopazCsvDialect; static;
    procedure Validate;
  end;

  { TTopazCsvReader }

  TTopazCsvReader = class
  private
    FHandle: TTopazStreamHandle;
    FDialect: TTopazCsvDialect;
    FRowNumber: Int64;
    function ReadRecord(out AFields: TTopazCsvFields): Boolean;
    procedure AppendByte(ABuffer: TMemoryStream; AByte: Byte;
      ARecordBytes: SizeInt);
    function ReadRequiredByte(out AByte: Byte): Boolean;
  public
    constructor Create(AHandle: TTopazStreamHandle;
      const ADialect: TTopazCsvDialect);
    function ReadRow(out AFields: TTopazCsvFields): Boolean;
    property RowNumber: Int64 read FRowNumber;
  end;

  { TTopazCsvWriter }

  TTopazCsvWriter = class
  private
    FHandle: TTopazStreamHandle;
    FDialect: TTopazCsvDialect;
    function EscapeField(const AValue: UnicodeString;
      AMitigateFormula: Boolean): RawByteString;
  public
    constructor Create(AHandle: TTopazStreamHandle;
      const ADialect: TTopazCsvDialect);
    procedure WriteRow(const AFields: TTopazCsvFields;
      AMitigateFormula: Boolean = False);
  end;

implementation

uses Topaz.NativesAPI;

function DecodeStreamUtf8(const ABytes: RawByteString): UnicodeString;
var
  I, J, Count: SizeInt;
  CodePoint, Minimum: LongWord;
  B: Byte;
begin
  I := 1;
  while I <= Length(ABytes) do begin
    B := Ord(ABytes[I]);
    Count := 0;
    Minimum := 0;
    if B < $80 then
      CodePoint := B
    else if B in [$C2..$DF] then begin
      Count := 1;
      Minimum := $80;
      CodePoint := B and $1F;
    end else if B in [$E0..$EF] then begin
      Count := 2;
      Minimum := $800;
      CodePoint := B and $0F;
    end else if B in [$F0..$F4] then begin
      Count := 3;
      Minimum := $10000;
      CodePoint := B and $07;
    end else
      raise EConvertError.Create(TopazMessage(tmInvalidUTF8LeadingByte));

    if I + Count > Length(ABytes) then
      raise EConvertError.Create(TopazMessage(tmIncompleteUTF8Sequence));
    for J := 1 to Count do begin
      B := Ord(ABytes[I + J]);
      if (B and $C0) <> $80 then
        raise EConvertError.Create(TopazMessage(tmInvalidUTF8ContinuationByte));
      CodePoint := (CodePoint shl 6) or (B and $3F);
    end;
    if (CodePoint < Minimum) or (CodePoint > $10FFFF) or
      ((CodePoint >= $D800) and (CodePoint <= $DFFF)) then
      raise EConvertError.Create(TopazMessage(tmInvalidUTF8CodePoint));
    Inc(I, Count + 1);
  end;
  Result := TopazUTF8Decode(ABytes);
end;

constructor TTopazStreamHandle.Create(AStream: TStream);
begin
  inherited Create;
  if AStream = nil then
    raise EArgumentNilException.Create('AStream');
  Stream := AStream;
  FReferences := 1;
end;

procedure TTopazStreamHandle.AddReference;
begin
  if FClosed then
    raise EInvalidOperation.Create(TopazMessage(tmStreamIsClosed));
  Inc(FReferences);
end;

procedure TTopazStreamHandle.ReleaseReference;
begin
  Dec(FReferences);
  if FReferences <= 0 then begin
    FReferences := 0;
    Close;
    Free;
  end;
end;

procedure TTopazStreamHandle.Close;
begin
  if FClosed then
    Exit;
  FClosed := True;
  FreeAndNil(Stream);
end;

function TTopazStreamHandle.ReadByte(out AByte: Byte): Boolean;
begin
  if FClosed or (Stream = nil) then
    raise EInvalidOperation.Create(TopazMessage(tmStreamIsClosed));
  Result := Stream.Read(AByte, SizeOf(AByte)) = SizeOf(AByte);
end;

procedure TTopazStreamHandle.WriteBytes(const ABytes; ACount: SizeInt);
begin
  if FClosed or (Stream = nil) then
    raise EInvalidOperation.Create(TopazMessage(tmStreamIsClosed));
  if ACount < 0 then
    raise EArgumentOutOfRangeException.Create('ACount');
  if ACount > 0 then
    Stream.WriteBuffer(ABytes, ACount);
end;

function TTopazStreamHandle.ReadText(ACount: SizeInt;
  AReadAll: Boolean): UnicodeString;
var
  Bytes: RawByteString;
  Buffer: TMemoryStream;
  Count, Extra, I: SizeInt;
  B: Byte;
begin
  if FClosed or (Stream = nil) then
    raise EInvalidOperation.Create(TopazMessage(tmStreamIsClosed));
  if ACount < 0 then
    raise EArgumentOutOfRangeException.Create('ACount');

  Buffer := TMemoryStream.Create;
  try
    Count := 0;
    while (AReadAll or (Count < ACount)) and ReadByte(B) do begin
      Buffer.WriteBuffer(B, 1);
      if B < $80 then Extra := 0
      else if B in [$C2..$DF] then Extra := 1
      else if B in [$E0..$EF] then Extra := 2
      else if B in [$F0..$F4] then Extra := 3
      else raise EConvertError.Create(TopazMessage(tmInvalidUTF8LeadingByte));
      for I := 1 to Extra do begin
        if not ReadByte(B) then
          raise EConvertError.Create(TopazMessage(tmIncompleteUTF8Sequence));
        Buffer.WriteBuffer(B, 1);
      end;
      Inc(Count);
    end;
    SetLength(Bytes, Buffer.Size);
    if Buffer.Size > 0 then
      Move(Buffer.Memory^, Bytes[1], Buffer.Size);
    Result := DecodeStreamUtf8(Bytes);
  finally
    Buffer.Free;
  end;
end;

function TTopazStreamHandle.ReadLine(out ALine: UnicodeString): Boolean;
var
  Bytes: RawByteString;
  B: Byte;
begin
  if FClosed or (Stream = nil) then
    raise EInvalidOperation.Create(TopazMessage(tmStreamIsClosed));
  Bytes := '';
  Result := False;
  while ReadByte(B) do begin
    Result := True;
    if B = 10 then
      Break;
    Bytes := Bytes + AnsiChar(B);
  end;
  if not Result then begin
    ALine := '';
    Exit;
  end;
  if (Length(Bytes) > 0) and (Bytes[Length(Bytes)] = #13) then
    Delete(Bytes, Length(Bytes), 1);
  ALine := DecodeStreamUtf8(Bytes);
end;

class function TTopazCsvDialect.Standard: TTopazCsvDialect;
begin
  Result.Delimiter := ',';
  Result.Quote := '"';
  Result.Escape := '"';
  Result.NewLine := #13#10;
  Result.HasHeader := False;
  Result.MaxFieldLength := 1024 * 1024;
  Result.MaxRecordLength := 4 * 1024 * 1024;
end;

procedure TTopazCsvDialect.Validate;
begin
  if (Delimiter = #0) or (Quote = #0) or (Escape = #0) then
    raise EArgumentException.Create(TopazMessage(tmCSVDelimiterQuoteAndEscapeMustBe));
  if (Delimiter in [#10, #13]) or (Quote in [#10, #13]) or
    (Escape in [#10, #13]) then
    raise EArgumentException.Create(TopazMessage(tmCSVSyntaxCharactersCannotBeNewlines));
  if (Delimiter = Quote) or (Delimiter = Escape) then
    raise EArgumentException.Create(TopazMessage(tmCSVDelimiterMustDifferFromQuoteAnd));
  if (MaxFieldLength < 1) or (MaxRecordLength < 1) or
     (MaxFieldLength > MaxRecordLength) then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmCSVSizeLimitsAreInvalid));
  if (NewLine <> #10) and (NewLine <> #13) and (NewLine <> #13#10) then
    raise EArgumentException.Create(TopazMessage(tmCSVNewlineMustBeLFCROr));
end;

constructor TTopazCsvReader.Create(AHandle: TTopazStreamHandle;
  const ADialect: TTopazCsvDialect);
begin
  inherited Create;
  if AHandle = nil then
    raise EArgumentNilException.Create('AHandle');
  FDialect := ADialect;
  FDialect.Validate;
  FHandle := AHandle;
end;

function TTopazCsvReader.ReadRequiredByte(out AByte: Byte): Boolean;
begin
  Result := FHandle.ReadByte(AByte);
end;

procedure TTopazCsvReader.AppendByte(ABuffer: TMemoryStream; AByte: Byte;
  ARecordBytes: SizeInt);
begin
  if ABuffer.Size >= FDialect.MaxFieldLength then
    raise EInvalidOperation.Create(
        TopazMessage(tmCSVFieldExceedsItsLimitAtRow, [FRowNumber + 1]));
  if ARecordBytes > FDialect.MaxRecordLength then
    raise EInvalidOperation.Create(
        TopazMessage(tmCSVRecordExceedsItsLimitAtRow, [FRowNumber + 1]));
  ABuffer.WriteBuffer(AByte, SizeOf(AByte));
end;

function TTopazCsvReader.ReadRecord(out AFields: TTopazCsvFields): Boolean;
var
  FieldBuffer: TMemoryStream;
  FieldBytes: RawByteString;
  FieldText: UnicodeString;
  B, NextByte: Byte;
  RecordBytes, FieldCount: SizeInt;
  AtStart, InQuotes, QuotedField, FieldDone, RecordDone, SawByte: Boolean;

  procedure FinishField;
  begin
    SetLength(FieldBytes, FieldBuffer.Size);
    if FieldBuffer.Size > 0 then
      Move(FieldBuffer.Memory^, FieldBytes[1], FieldBuffer.Size);
    FieldText := DecodeStreamUtf8(FieldBytes);
    SetLength(AFields, Length(AFields) + 1);
    AFields[High(AFields)] := FieldText;
    Inc(FieldCount);
    FieldBuffer.Clear;
  end;

  procedure ConsumeRecordTerminator(AByte: Byte);
  begin
    if AByte = 13 then begin
      if FHandle.ReadByte(NextByte) then
        if NextByte = 10 then begin
          Inc(RecordBytes);
          if RecordBytes > FDialect.MaxRecordLength then
            raise EInvalidOperation.Create(
                TopazMessage(tmCSVRecordExceedsItsLimitAtRow, [FRowNumber + 1]));
        end else
          FHandle.Stream.Position := FHandle.Stream.Position - 1;
    end;
  end;

begin
  AFields := nil;
  Result := False;
  FieldBuffer := TMemoryStream.Create;
  try
    RecordBytes := 0;
    FieldCount := 0;
    RecordDone := False;
    SawByte := False;
    while not RecordDone do begin
      if not FHandle.ReadByte(B) then begin
        if not SawByte and (FieldCount = 0) then
          Exit(False);
        FinishField;
        Break;
      end;
      SawByte := True;
      Inc(RecordBytes);
      if RecordBytes > FDialect.MaxRecordLength then
        raise EInvalidOperation.Create(
            TopazMessage(tmCSVRecordExceedsItsLimitAtRow, [FRowNumber + 1]));

      AtStart := True;
      InQuotes := False;
      QuotedField := B = Ord(FDialect.Quote);
      FieldDone := False;
      if QuotedField then
        InQuotes := True
      else if B = Ord(FDialect.Delimiter) then begin
        FinishField;
        Continue;
      end else if (B = 10) or (B = 13) then begin
        ConsumeRecordTerminator(B);
        FinishField;
        Break;
      end else
        AppendByte(FieldBuffer, B, RecordBytes);

      while not FieldDone do begin
        if not FHandle.ReadByte(B) then begin
          if InQuotes then
            raise EInvalidOperation.Create(
                TopazMessage(tmUnterminatedQuotedCSVFieldAtRowColumn, [FRowNumber + 1, FieldCount + 1]));
          FinishField;
          RecordDone := True;
          FieldDone := True;
          Continue;
        end;
        Inc(RecordBytes);
        if RecordBytes > FDialect.MaxRecordLength then
          raise EInvalidOperation.Create(
              TopazMessage(tmCSVRecordExceedsItsLimitAtRow, [FRowNumber + 1]));

        if InQuotes then begin
          if B = Ord(FDialect.Escape) then begin
            if not FHandle.ReadByte(NextByte) then begin
              if FDialect.Escape = FDialect.Quote then begin
                InQuotes := False;
                FinishField;
                RecordDone := True;
                FieldDone := True;
                Continue;
              end;
              raise EInvalidOperation.Create(
                  TopazMessage(tmUnterminatedEscapeAtRowColumn, [FRowNumber + 1, FieldCount + 1]));
            end;
            Inc(RecordBytes);
            if RecordBytes > FDialect.MaxRecordLength then
              raise EInvalidOperation.Create(
                  TopazMessage(tmCSVRecordExceedsItsLimitAtRow, [FRowNumber + 1]));
            if (FDialect.Escape = FDialect.Quote) and
               (NextByte = Ord(FDialect.Quote)) then begin
              AppendByte(FieldBuffer, NextByte, RecordBytes);
            end else if FDialect.Escape <> FDialect.Quote then begin
              AppendByte(FieldBuffer, NextByte, RecordBytes);
            end else begin
              InQuotes := False;
              if NextByte = Ord(FDialect.Delimiter) then begin
                FinishField;
                FieldDone := True;
              end else if (NextByte = 10) or (NextByte = 13) then begin
                ConsumeRecordTerminator(NextByte);
                FinishField;
                RecordDone := True;
                FieldDone := True;
              end else if NextByte = Ord(FDialect.Quote) then
                AppendByte(FieldBuffer, NextByte, RecordBytes)
              else if NextByte = Ord(FDialect.Escape) then
                AppendByte(FieldBuffer, NextByte, RecordBytes)
              else
                raise EInvalidOperation.Create(
                    TopazMessage(tmUnexpectedCharacterAfterQuotedCSVFieldAt, [FRowNumber + 1, FieldCount + 1]));
            end;
          end else if B = Ord(FDialect.Quote) then begin
            InQuotes := False;
          end else
            AppendByte(FieldBuffer, B, RecordBytes);
        end else if QuotedField and AtStart then begin
          AtStart := False;
          if B = Ord(FDialect.Delimiter) then begin
            FinishField;
            FieldDone := True;
          end else if (B = 10) or (B = 13) then begin
            ConsumeRecordTerminator(B);
            FinishField;
            RecordDone := True;
            FieldDone := True;
          end else
            raise EInvalidOperation.Create(
                TopazMessage(tmUnexpectedCharacterAfterQuotedCSVFieldAt, [FRowNumber + 1, FieldCount + 1]));
        end else if B = Ord(FDialect.Delimiter) then begin
          FinishField;
          FieldDone := True;
        end else if (B = 10) or (B = 13) then begin
          ConsumeRecordTerminator(B);
          FinishField;
          RecordDone := True;
          FieldDone := True;
        end else if B = Ord(FDialect.Quote) then
          raise EInvalidOperation.Create(
              TopazMessage(tmQuoteInsideUnquotedCSVFieldAtRow, [FRowNumber + 1, FieldCount + 1]))
        else
          AppendByte(FieldBuffer, B, RecordBytes);
      end;
    end;
    Inc(FRowNumber);
    Result := True;
  finally
    FieldBuffer.Free;
  end;
end;

function TTopazCsvReader.ReadRow(out AFields: TTopazCsvFields): Boolean;
begin
  Result := ReadRecord(AFields);
end;

constructor TTopazCsvWriter.Create(AHandle: TTopazStreamHandle;
  const ADialect: TTopazCsvDialect);
begin
  inherited Create;
  if AHandle = nil then
    raise EArgumentNilException.Create('AHandle');
  FDialect := ADialect;
  FDialect.Validate;
  FHandle := AHandle;
end;

function TTopazCsvWriter.EscapeField(const AValue: UnicodeString;
  AMitigateFormula: Boolean): RawByteString;
var
  Value: UnicodeString;
  Encoded: RawByteString;
  I: SizeInt;
  NeedsQuote: Boolean;
begin
  Value := AValue;
  if AMitigateFormula then begin
    I := 1;
    while (I <= Length(Value)) and (Value[I] <= ' ') do
      Inc(I);
    if (I <= Length(Value)) and (Value[I] in ['=', '+', '-', '@']) then
      Value := '''' + Value;
  end;
  Encoded := UTF8Encode(Value);
  if Length(Encoded) > FDialect.MaxFieldLength then
    raise EInvalidOperation.Create(TopazMessage(tmCSVFieldExceedsItsLimit));
  NeedsQuote := (Pos(FDialect.Delimiter, Encoded) > 0) or
    (Pos(FDialect.Quote, Encoded) > 0) or (Pos(#10, Encoded) > 0) or
    (Pos(#13, Encoded) > 0);
  if not NeedsQuote then
    Exit(Encoded);
  Result := FDialect.Quote;
  for I := 1 to Length(Encoded) do begin
    if (Encoded[I] = FDialect.Quote) or
      ((FDialect.Escape <> FDialect.Quote) and (Encoded[I] = FDialect.Escape)) then
      Result := Result + FDialect.Escape;
    Result := Result + Encoded[I];
  end;
  Result := Result + FDialect.Quote;
end;

procedure TTopazCsvWriter.WriteRow(const AFields: TTopazCsvFields;
  AMitigateFormula: Boolean);
var
  I: SizeInt;
  Line, Field: RawByteString;
begin
  Line := '';
  for I := 0 to High(AFields) do begin
    if I > 0 then
      Line := Line + FDialect.Delimiter;
    Field := EscapeField(AFields[I], AMitigateFormula);
    if Length(Line) + Length(Field) + Length(FDialect.NewLine) >
      FDialect.MaxRecordLength then
      raise EInvalidOperation.Create(TopazMessage(tmCSVRecordExceedsItsLimit));
    Line := Line + Field;
  end;
  Line := Line + FDialect.NewLine;
  FHandle.WriteBytes(Line[1], Length(Line));
end;

end.
