unit Topaz.Regex;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$inline on}

interface

uses
  Classes, SysUtils;

type

  TRegExpFlag = (reInvalid := 0, reGlobal := 'g', reIgnoreCase := 'i',
    reMultiline := 'm', reDotAll := 's', reUnicode := 'u', reSticky := 'y');
  TRegExpFlags = set of TRegExpFlag;

type

  { TRegExpFlagParsing }

  TRegExpFlagParsing = bitpacked record
  public
    function ParseFlag(AValue: UnicodeChar): TRegExpFlag; inline;
    function ParseFlags(AValue: UnicodeString): TRegExpFlags;
  end;

  { IRegExpMatchResult }

  IRegExpMatchResult = interface
    function GetGroupCount: Integer;

    function Start: Integer; overload;
    function Start(AGroup: Integer): Integer; overload;
    function Stop: Integer; overload;
    function Stop(AGroup: Integer): Integer; overload;
    function Group: UnicodeString; overload;
    function Group(AGroup: Integer): UnicodeString; overload;

    property GroupCount: Integer read GetGroupCount;
  end;

  { TRegExpMatcher }

  TRegExpMatcher = class(TInterfacedObject, IRegExpMatchResult)
  private
    FGroupCount: Integer;
  public
    function GetGroupCount: Integer;
    function Group(AGroup: Integer): UnicodeString; overload;
    function Group: UnicodeString; overload;
    function Start(AGroup: Integer): Integer; overload;
    function Start: Integer; overload;
    function Stop(AGroup: Integer): Integer; overload;
    function Stop: Integer; overload;
  end;

implementation

{ TRegExpFlagParsing }

function TRegExpFlagParsing.ParseFlag(AValue: UnicodeChar): TRegExpFlag;
begin
  if TRegExpFlag(AValue) in [reGlobal..reSticky] then
    Result := TRegExpFlag(AValue)
  else
    Result := reInvalid;
end;

function TRegExpFlagParsing.ParseFlags(AValue: UnicodeString): TRegExpFlags;
var
  c: UnicodeChar;
  f: TRegExpFlag;
begin
  Result := [];

  for c in AValue do begin
    f := ParseFlag(c);
    if f <> reInvalid then
      Result += [f];
  end;
end;

{ TRegExpMatcher }

function TRegExpMatcher.GetGroupCount: Integer;
begin

end;

function TRegExpMatcher.Group(AGroup: Integer): UnicodeString;
begin

end;

function TRegExpMatcher.Group: UnicodeString;
begin

end;

function TRegExpMatcher.Start(AGroup: Integer): Integer;
begin

end;

function TRegExpMatcher.Start: Integer;
begin

end;

function TRegExpMatcher.Stop(AGroup: Integer): Integer;
begin

end;

function TRegExpMatcher.Stop: Integer;
begin

end;

end.

