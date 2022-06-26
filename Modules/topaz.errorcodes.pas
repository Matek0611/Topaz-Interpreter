unit Topaz.ErrorCodes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  TOPAZ_SOURCE_GENERAL = 100;
  TOPAZ_SOURCE_ILLEGAL_CHAR = TOPAZ_SOURCE_GENERAL + 1;
  TOPAZ_SOURCE_EXPECTED_CHAR = TOPAZ_SOURCE_GENERAL + 2;

  TOPAZ_RUNTIME_GENERAL = 1000;
  TOPAZ_RUNTIME_ILLEGAL_OPERATOR = TOPAZ_RUNTIME_GENERAL + 1;
  TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED = TOPAZ_RUNTIME_GENERAL + 2;

var
  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR: WideString = 'Illegal operator for build-in type "%s".';
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR: WideString = 'Unary operator is not overloaded: %s "%s".';
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR: WideString = 'Binary operator is not overloaded: "%s" %s "%s".';

implementation

end.

