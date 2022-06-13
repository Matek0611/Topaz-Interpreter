unit Topaz.Lexer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils;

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

implementation

{ ETopazSourceIllegalChar }

constructor ETopazSourceIllegalChar.Create(const AStart,
  AEnd: TTopazSourcePosition; const AMsg: TTopazSourceString);
begin
  inherited Create(AStart, AEnd, AMsg);

  FName := 'Illegar Character';
  FCode := 10;
end;

{ ETopazSourceExpectedChar }

constructor ETopazSourceExpectedChar.Create(const AStart,
  AEnd: TTopazSourcePosition; const AMsg: TTopazSourceString);
begin
  inherited Create(AStart, AEnd, AMsg);

  FName := 'Expected Character';
  FCode := 11;
end;

end.

