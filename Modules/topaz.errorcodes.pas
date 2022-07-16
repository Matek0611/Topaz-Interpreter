unit Topaz.ErrorCodes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  TOPAZ_SOURCE_GENERAL = 100;
  TOPAZ_SOURCE_ILLEGAL_CHAR = TOPAZ_SOURCE_GENERAL + 1;
  TOPAZ_SOURCE_EXPECTED_CHAR = TOPAZ_SOURCE_GENERAL + 2;
  TOPAZ_SOURCE_EXPECTED = TOPAZ_SOURCE_GENERAL + 3;
  TOPAZ_SOURCE_INVALID_NUMBER = TOPAZ_SOURCE_GENERAL + 4;
  TOPAZ_SOURCE_ILLEGAL_QUALIFIER = TOPAZ_SOURCE_GENERAL + 5;
  TOPAZ_SOURCE_ILLEGAL_EXPRESSION = TOPAZ_SOURCE_GENERAL + 6;
  TOPAZ_SOURCE_INVALID_ASSIGNMENT = TOPAZ_SOURCE_GENERAL + 7;

  TOPAZ_RUNTIME_GENERAL = 1000;
  TOPAZ_RUNTIME_ILLEGAL_OPERATOR = TOPAZ_RUNTIME_GENERAL + 1;
  TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED = TOPAZ_RUNTIME_GENERAL + 2;

var
  TOPAZ_RS_SOURCE_ILLEGAL_CHAR: WideString = 'Illegal character "%s".';
  TOPAZ_RS_SOURCE_EXPECTED: WideString = '"%s" expected but "%s" found.';
  TOPAZ_RS_SOURCE_INVALID_NUMBER: WideString = '"%s" is not a valid number.';
  TOPAZ_RS_SOURCE_ILLEGAL_QUALIFIER: WideString = 'Illegal qualifier "%s".';
  TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION: WideString = 'Illegal expression.';
  TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT: WideString = 'Illegal assignment.';

  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR: WideString = 'Illegal operator for build-in type "%s".';
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR: WideString = 'Unary operator is not overloaded: %s "%s".';
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR: WideString = 'Binary operator is not overloaded: "%s" %s "%s".';

implementation

end.

