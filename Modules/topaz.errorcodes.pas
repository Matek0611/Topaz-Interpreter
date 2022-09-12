unit Topaz.ErrorCodes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  TOPAZ_GENERAL = 0;
  TOPAZ_SIGNAL_CTRL = 10;

  TOPAZ_SOURCE_GENERAL = 100;
  TOPAZ_SOURCE_ILLEGAL_CHAR = TOPAZ_SOURCE_GENERAL + 1;
  TOPAZ_SOURCE_EXPECTED_CHAR = TOPAZ_SOURCE_GENERAL + 2;
  TOPAZ_SOURCE_EXPECTED = TOPAZ_SOURCE_GENERAL + 3;
  TOPAZ_SOURCE_INVALID_NUMBER = TOPAZ_SOURCE_GENERAL + 4;
  TOPAZ_SOURCE_ILLEGAL_QUALIFIER = TOPAZ_SOURCE_GENERAL + 5;
  TOPAZ_SOURCE_ILLEGAL_EXPRESSION = TOPAZ_SOURCE_GENERAL + 6;
  TOPAZ_SOURCE_INVALID_ASSIGNMENT = TOPAZ_SOURCE_GENERAL + 7;
  TOPAZ_SOURCE_INVALID_TYPE_DECL = TOPAZ_SOURCE_GENERAL + 8;
  TOPAZ_SOURCE_DIRECTIVE_EXISTS = TOPAZ_SOURCE_GENERAL + 9;

  TOPAZ_RUNTIME_GENERAL = 1000;
  TOPAZ_RUNTIME_ILLEGAL_OPERATOR = TOPAZ_RUNTIME_GENERAL + 1;
  TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED = TOPAZ_RUNTIME_GENERAL + 2;
  TOPAZ_RUNTIME_CONST_ASSIGNMENT = TOPAZ_RUNTIME_GENERAL + 3;
  TOPAZ_RUNTIME_TYPES_INCOMPATIBILE = TOPAZ_RUNTIME_GENERAL + 4;
  TOPAZ_RUNTIME_NO_PROPERTY_ACCESS = TOPAZ_RUNTIME_GENERAL + 5;
  TOPAZ_RUNTIME_VARIABLE_EXPECTED = TOPAZ_RUNTIME_GENERAL + 6;
  TOPAZ_RUNTIME_ABSTRACT_CALLED = TOPAZ_RUNTIME_GENERAL + 7;
  TOPAZ_RUNTIME_INVALID_CALL = TOPAZ_RUNTIME_GENERAL + 8;
  TOPAZ_RUNTIME_IDENT_NOT_FOUND = TOPAZ_RUNTIME_GENERAL + 9;

var
  TOPAZ_RS_ERROR_MSG_NATIVE: WideString =
    'Exception class "%s" was raised with the message:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG: WideString =
    'Exception class "%s" named "%s" was raised with the message:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG_POS: WideString =
    'In file "%s" at line %d, column %d:' + LineEnding + '  %s' + LineEnding;

  TOPAZ_RS_SIGNAL_CTRL: WideString = 'Keyboard interrupt.';

  TOPAZ_RS_SOURCE_ILLEGAL_CHAR: WideString = 'Illegal character "%s".';
  TOPAZ_RS_SOURCE_EXPECTED: WideString = '"%s" expected but "%s" found.';
  TOPAZ_RS_SOURCE_INVALID_NUMBER: WideString = '"%s" is not a valid number.';
  TOPAZ_RS_SOURCE_ILLEGAL_QUALIFIER: WideString = 'Illegal qualifier "%s".';
  TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION: WideString = 'Illegal expression.';
  TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT: WideString = 'Illegal assignment.';
  TOPAZ_RS_SOURCE_INVALID_TYPE_DECL: WideString = 'Invalid type declaration.';
  TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS: WideString = 'Directive "%s" is already set.';

  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR: WideString = 'Illegal operator for build-in type "%s".';
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR: WideString = 'Unary operator is not overloaded: %s "%s".';
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR: WideString = 'Binary operator is not overloaded: "%s" %s "%s".';
  TOPAZ_RS_RUNTIME_CONST_ASSIGNMENT: WideString = 'Cannot assign values to const variable.';
  TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE: WideString = 'Types are not compatibile.';
  TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS: WideString = 'No member is provided to access property.';
  TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED: WideString = 'Variable identifier expected.';
  TOPAZ_RS_RUNTIME_ABSTRACT_CALLED: WideString = 'Abstract function called.';
  TOPAZ_RS_RUNTIME_INVALID_CALL: WideString = 'Illegal object call.';
  TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND: WideString = 'Identifier "%s" not found.';

  TOPAZ_RS_HINT_DEPRECATED: WideString = 'Element "%s" is deprecated';
  TOPAZ_RS_HINT_EXPERIMENTAL: WideString = 'Element "%s" is experimental';
  TOPAZ_RS_HINT_UNIMPLEMENTED: WideString = 'Element "%s" is not implemented';
  TOPAZ_RS_HINT_PLATFORM: WideString = 'Element "%s" is not portable';
  TOPAZ_RS_HINT_MESSAGE: WideString = 'Element "%s" is described';

implementation

end.

