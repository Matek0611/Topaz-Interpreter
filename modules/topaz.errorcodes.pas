{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Error Codes And Their Descriptions
}

unit Topaz.ErrorCodes;

{$codepage utf8}
{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gettext;

type

  TTopazSyntaxErrorCode = (
    secUnknown,
    secReadFile,
    secIllegalChar, secIllegalQualifier, secIllegalExpression,
    secExpected, secExpectedChar,
    secInvalidNumber, secInvalidNumberSeparator, secInvalidAssignment,
    secInvalidDirective, secInvalidEscape, secInvalidCodePoint, secInvalidInline,
    secInvalidTypeDeclaration, secInvalidVariableDeclaration,
    secInvalidConstantDeclaration,
    secDirectiveExists, secDuplicateIdentifier, secIdentifierNotFound,
    secAbstractBody, secReservedName, secOutsideLoop, secInitItself
  );

  TTopazRuntimeErrorCode = (
    recUnknown,
    recKeyboardInterrupt
  );

var
  TopazErrorPositionDescription,
  TopazSyntaxErrorName, TopazRuntimeErrorName, TopazOtherErrorName: UnicodeString;

  TopazSyntaxErrorNames: array[TTopazSyntaxErrorCode] of UnicodeString;
  TopazRuntimeErrorNames: array[TTopazRuntimeErrorCode] of UnicodeString;

  TopazHelpInfo: array[0..20] of UnicodeString;

const
  TOPAZ_GENERAL = 0;
  TOPAZ_SIGNAL_CTRL = 10;

  TOPAZ_SOURCE_GENERAL = 1000;
  TOPAZ_SOURCE_ILLEGAL_CHAR = TOPAZ_SOURCE_GENERAL + 1;
  TOPAZ_SOURCE_EXPECTED_CHAR = TOPAZ_SOURCE_GENERAL + 2;
  TOPAZ_SOURCE_EXPECTED = TOPAZ_SOURCE_GENERAL + 3;
  TOPAZ_SOURCE_INVALID_NUMBER = TOPAZ_SOURCE_GENERAL + 4;
  TOPAZ_SOURCE_ILLEGAL_QUALIFIER = TOPAZ_SOURCE_GENERAL + 5;
  TOPAZ_SOURCE_ILLEGAL_EXPRESSION = TOPAZ_SOURCE_GENERAL + 6;
  TOPAZ_SOURCE_INVALID_ASSIGNMENT = TOPAZ_SOURCE_GENERAL + 7;
  TOPAZ_SOURCE_INVALID_TYPE_DECL = TOPAZ_SOURCE_GENERAL + 8;
  TOPAZ_SOURCE_DIRECTIVE_EXISTS = TOPAZ_SOURCE_GENERAL + 9;
  TOPAZ_SOURCE_INVALID_VAR_DECL = TOPAZ_SOURCE_GENERAL + 10;
  TOPAZ_SOURCE_INVALID_CONST_DECL = TOPAZ_SOURCE_GENERAL + 11;
  TOPAZ_SOURCE_INVALID_USE_NUMSEP = TOPAZ_SOURCE_GENERAL + 12;
  TOPAZ_SOURCE_INVALID_DIRECTIVE_FOR_FUNC = TOPAZ_SOURCE_GENERAL + 13;
  TOPAZ_SOURCE_DUPLICATE_IDENT = TOPAZ_SOURCE_GENERAL + 14;
  TOPAZ_SOURCE_ABSTRACT_HAS_BODY = TOPAZ_SOURCE_GENERAL + 15;
  TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED = TOPAZ_SOURCE_GENERAL + 16;
  TOPAZ_SOURCE_INVALID_ESCAPE = TOPAZ_SOURCE_GENERAL + 17;
  TOPAZ_SOURCE_INVALID_CODEPOINT = TOPAZ_SOURCE_GENERAL + 18;
  TOPAZ_SOURCE_ELEMENT_EXISTS = TOPAZ_SOURCE_GENERAL + 19;

  TOPAZ_RESOLVER_GENERAL = 2000;
  TOPAZ_RESOLVER_INIT_ITSELF = TOPAZ_RESOLVER_GENERAL + 1;
  TOPAZ_RESOLVER_OUTSIDE_LOOP = TOPAZ_RESOLVER_GENERAL + 2;

  TOPAZ_RUNTIME_GENERAL = 3000;
  TOPAZ_RUNTIME_ILLEGAL_OPERATOR = TOPAZ_RUNTIME_GENERAL + 1;
  TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED = TOPAZ_RUNTIME_GENERAL + 2;
  TOPAZ_RUNTIME_CONST_ASSIGNMENT = TOPAZ_RUNTIME_GENERAL + 3;
  TOPAZ_RUNTIME_TYPES_INCOMPATIBILE = TOPAZ_RUNTIME_GENERAL + 4;
  TOPAZ_RUNTIME_NO_PROPERTY_ACCESS = TOPAZ_RUNTIME_GENERAL + 5;
  TOPAZ_RUNTIME_VARIABLE_EXPECTED = TOPAZ_RUNTIME_GENERAL + 6;
  TOPAZ_RUNTIME_ABSTRACT_CALLED = TOPAZ_RUNTIME_GENERAL + 7;
  TOPAZ_RUNTIME_INVALID_CALL = TOPAZ_RUNTIME_GENERAL + 8;
  TOPAZ_RUNTIME_IDENT_NOT_FOUND = TOPAZ_RUNTIME_GENERAL + 9;
  TOPAZ_RUNTIME_INVALID_TYPE = TOPAZ_RUNTIME_GENERAL + 10;
  TOPAZ_RUNTIME_INVALID_RANGE = TOPAZ_RUNTIME_GENERAL + 11;
  TOPAZ_RUNTIME_INVALID_PARAM_COUNT = TOPAZ_RUNTIME_GENERAL + 12;
  TOPAZ_RUNTIME_INVALID_INPUT = TOPAZ_RUNTIME_GENERAL + 13;
  TOPAZ_RUNTIME_ILLEGAL_OPERATION = TOPAZ_RUNTIME_GENERAL + 14;
  TOPAZ_RUNTIME_VAR_NOT_FOUND = TOPAZ_RUNTIME_GENERAL + 15;
  TOPAZ_RUNTIME_INBUILT_ILLEGAL_MODIFY = TOPAZ_RUNTIME_GENERAL + 16;
  TOPAZ_RUNTIME_DLL_DEF_ERROR = TOPAZ_RUNTIME_GENERAL + 17;
  TOPAZ_RUNTIME_DLL_INVOKE_ERROR = TOPAZ_RUNTIME_GENERAL + 18;
  TOPAZ_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR = TOPAZ_RUNTIME_GENERAL + 19;
  TOPAZ_RUNTIME_INVALID_TYPEINFO = TOPAZ_RUNTIME_GENERAL + 20;
  TOPAZ_RUNTIME_INVALID_INLINE = TOPAZ_RUNTIME_GENERAL + 21;
  TOPAZ_RUNTIME_INVALID_BREAK_PARAM = TOPAZ_RUNTIME_GENERAL + 22;
  TOPAZ_RUNTIME_INVALID_PARAM_BYREF = TOPAZ_RUNTIME_GENERAL + 23;
  TOPAZ_RUNTIME_INVALID_ASM_INSTRUCTION = TOPAZ_RUNTIME_GENERAL + 24;
  TOPAZ_RUNTIME_ASM_HALT = TOPAZ_RUNTIME_GENERAL + 25;
  TOPAZ_RUNTIME_ASM_INVALID_FILE = TOPAZ_RUNTIME_GENERAL + 26;
  TOPAZ_RUNTIME_ASM_INVALID_INSTRUCTION_ID = TOPAZ_RUNTIME_GENERAL + 27;
  TOPAZ_RUNTIME_INVALID_PARAM_BYREF_TYPE = TOPAZ_RUNTIME_GENERAL + 28;
  TOPAZ_RUNTIME_INVALID_GENERIC_SPEC = TOPAZ_RUNTIME_GENERAL + 29;
  TOPAZ_RUNTIME_TYPE_STATIC_ONLY = TOPAZ_RUNTIME_GENERAL + 30;
  TOPAZ_RUNTIME_ILLEGAL_QUALIFIER = TOPAZ_RUNTIME_GENERAL + 31;
  TOPAZ_RUNTIME_NOT_ENTER_CS = TOPAZ_RUNTIME_GENERAL + 32;
  TOPAZ_RUNTIME_MODULE_NOT_FOUND = TOPAZ_RUNTIME_GENERAL + 33;
  TOPAZ_RUNTIME_MODULE_INVALID = TOPAZ_RUNTIME_GENERAL + 34;
  TOPAZ_RUNTIME_MODULE_NAMESPACE_REMOVE = TOPAZ_RUNTIME_GENERAL + 35;
  TOPAZ_RUNTIME_DETERMINE_FUNC = TOPAZ_RUNTIME_GENERAL + 36;
  TOPAZ_RUNTIME_ASSERT_FAILED = TOPAZ_RUNTIME_GENERAL + 37;
  TOPAZ_RUNTIME_INVALID_TYPECAST = TOPAZ_RUNTIME_GENERAL + 38;
  TOPAZ_RUNTIME_INVALID_TYPECAST_PARAMS = TOPAZ_RUNTIME_GENERAL + 39;
  TOPAZ_RUNTIME_ILLEGAL_PROC = TOPAZ_RUNTIME_GENERAL + 40;
  TOPAZ_RUNTIME_INVALID_INC = TOPAZ_RUNTIME_GENERAL + 41;
  TOPAZ_RUNTIME_INVALID_DEC = TOPAZ_RUNTIME_GENERAL + 42;
  TOPAZ_RUNTIME_IMMUTABLE_ALIASES = TOPAZ_RUNTIME_GENERAL + 43;
  TOPAZ_RUNTIME_INVALID_PTR_ACTION = TOPAZ_RUNTIME_GENERAL + 44;
  TOPAZ_RUNTIME_TYPES_NOT_COMPATIBILE = TOPAZ_RUNTIME_GENERAL + 45;

var
  TOPAZ_RS_ERROR_MSG_NATIVE,
  TOPAZ_RS_ERROR_MSG,
  TOPAZ_RS_ERROR_MSG_POS,

  TOPAZ_RS_SIGNAL_CTRL,

  TOPAZ_RS_WARNING_PTR_BIGSIZE,

  TOPAZ_RS_SOURCE_ILLEGAL_CHAR,
  TOPAZ_RS_SOURCE_EXPECTED,
  TOPAZ_RS_SOURCE_INVALID_NUMBER,
  TOPAZ_RS_SOURCE_ILLEGAL_QUALIFIER,
  TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION,
  TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT,
  TOPAZ_RS_SOURCE_INVALID_TYPE_DECL,
  TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS,
  TOPAZ_RS_SOURCE_INVALID_VAR_DECL,
  TOPAZ_RS_SOURCE_INVALID_CONST_DECL,
  TOPAZ_RS_SOURCE_INVALID_USE_NUMSEP,
  TOPAZ_RS_SOURCE_INVALID_DIRECTIVE_FOR_FUNC,
  TOPAZ_RS_SOURCE_DUPLICATE_IDENT,
  TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY,
  TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED,
  TOPAZ_RS_SOURCE_INVALID_ESCAPE,
  TOPAZ_RS_SOURCE_INVALID_CODEPOINT,
  TOPAZ_RS_SOURCE_ELEMENT_EXISTS,

  TOPAZ_RS_RESOLVER_INIT_ITSELF,
  TOPAZ_RS_RESOLVER_OUTSIDE_LOOP,

  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR,
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR,
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR,
  TOPAZ_RS_RUNTIME_CONST_ASSIGNMENT,
  TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE,
  TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS,
  TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED,
  TOPAZ_RS_RUNTIME_ABSTRACT_CALLED,
  TOPAZ_RS_RUNTIME_INVALID_CALL,
  TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND,
  TOPAZ_RS_RUNTIME_INVALID_TYPE,
  TOPAZ_RS_RUNTIME_INVALID_RANGE,
  TOPAZ_RS_RUNTIME_INVALID_PARAM_COUNT,
  TOPAZ_RS_RUNTIME_INVALID_INPUT,
  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION,
  TOPAZ_RS_RUNTIME_VAR_NOT_FOUND,
  TOPAZ_RS_RUNTIME_INBUILT_ILLEGAL_MODIFY,
  TOPAZ_RS_RUNTIME_DLL_DEF_ERROR,
  TOPAZ_RS_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR,
  TOPAZ_RS_RUNTIME_DLL_INVOKE_ERROR,
  TOPAZ_RS_RUNTIME_INVALID_TYPEINFO,
  TOPAZ_RS_RUNTIME_INVALID_INLINE,
  TOPAZ_RS_RUNTIME_INVALID_BREAK_PARAM,
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF,
  TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION,
  TOPAZ_RS_RUNTIME_ASM_HALT,
  TOPAZ_RS_RUNTIME_ASM_INVALID_FILE,
  TOPAZ_RS_RUNTIME_ASM_INVALID_INSTRUCTION_ID,
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF_TYPE,
  TOPAZ_RS_RUNTIME_INVALID_GENERIC_SPEC,
  TOPAZ_RS_RUNTIME_TYPE_STATIC_ONLY,
  TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER,
  TOPAZ_RS_RUNTIME_NOT_ENTER_CS,
  TOPAZ_RS_RUNTIME_MODULE_NOT_FOUND,
  TOPAZ_RS_RUNTIME_MODULE_INVALID,
  TOPAZ_RS_RUNTIME_MODULE_NAMESPACE_REMOVE,
  TOPAZ_RS_RUNTIME_DETERMINE_FUNC,
  TOPAZ_RS_RUNTIME_ASSERT_FAILED,
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST,
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST_PARAMS,
  TOPAZ_RS_RUNTIME_ILLEGAL_PROC,
  TOPAZ_RS_RUNTIME_INVALID_INC,
  TOPAZ_RS_RUNTIME_INVALID_DEC,
  TOPAZ_RS_RUNTIME_IMMUTABLE_ALIASES,
  TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION,
  TOPAZ_RS_RUNTIME_TYPES_NOT_COMPATIBILE,

  TOPAZ_RS_HINT_DEPRECATED,
  TOPAZ_RS_HINT_EXPERIMENTAL,
  TOPAZ_RS_HINT_UNIMPLEMENTED,
  TOPAZ_RS_HINT_PLATFORM,
  TOPAZ_RS_HINT_MESSAGE,
  TOPAZ_RS_HINT_WARNING
  : UnicodeString;

  function GetSystemLanguage: UnicodeString;
  procedure TranslateErrorsRes(AName: UnicodeString = '');

implementation

uses Topaz.SourceUtils;

procedure TranslateErrorsResENGLISH;
begin
  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Error TS%0.3d';
  TopazRuntimeErrorName := 'Error TR%0.3d';
  TopazOtherErrorName := 'Unhandled Error';

  TopazSyntaxErrorNames[secUnknown] := 'Unknown';
  TopazSyntaxErrorNames[secReadFile] := 'Cannot open or read file "%s".';

  TopazRuntimeErrorNames[recUnknown] := 'Unknown';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Keyboard interrupt.';

  TopazHelpInfo[0] := 'Usage: ';
  TopazHelpInfo[1] := '[options] [file] [arguments]';
  TopazHelpInfo[2] := 'Available options:';
  TopazHelpInfo[3] := 'Option';
  TopazHelpInfo[4] := 'Parameter';
  TopazHelpInfo[5] := 'Description';
  TopazHelpInfo[6] := 'Displays this help message and exits immediately.';
  TopazHelpInfo[7] := 'Enters interactive mode, which uses standard console streams (input, output and error).';
  TopazHelpInfo[8] := 'language name';
  TopazHelpInfo[9] := 'Changes the language of all messages to the one given as a parameter: en - English (default), pl - Polish, auto - automatic language detection).';
  TopazHelpInfo[10] := 'path';
  TopazHelpInfo[11] := 'Changes the search path for all packages to the one specified in the parameter.';
  TopazHelpInfo[12] := 'verbosity level';
  TopazHelpInfo[13] := 'Sets the verbosity level to one of the following: s/silent (no notifications), m/moderate (errors only), l/loud (all message types).';
  TopazHelpInfo[14] := 'Forces formatting of the virtual terminal.';
  TopazHelpInfo[15] := 'Displays basic information about Topaz and exits immediately.';

  TOPAZ_RS_ERROR_MSG_NATIVE :=
    'Exception class "%s" was raised with the message:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG :=
    'Exception class "%s" named "%s" was raised with the message:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG_POS :=
    'In file "%s" at line %d, column %d:' + LineEnding + '  %s' + LineEnding;

  TOPAZ_RS_WARNING_PTR_BIGSIZE := 'Attempting to allocate a large number of bytes.';

  TOPAZ_RS_SIGNAL_CTRL := 'Keyboard interrupt.';

  TOPAZ_RS_SOURCE_ILLEGAL_CHAR := 'Illegal character "%s".';
  TOPAZ_RS_SOURCE_EXPECTED := '"%s" expected but "%s" found.';
  TOPAZ_RS_SOURCE_INVALID_NUMBER := '"%s" is not a valid number.';
  TOPAZ_RS_SOURCE_ILLEGAL_QUALIFIER := 'Illegal qualifier "%s".';
  TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION := 'Illegal expression.';
  TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT := 'Illegal assignment.';
  TOPAZ_RS_SOURCE_INVALID_TYPE_DECL := 'Invalid type declaration.';
  TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS := 'Directive "%s" is already set.';
  TOPAZ_RS_SOURCE_INVALID_VAR_DECL := 'Invalid variable declaration.';
  TOPAZ_RS_SOURCE_INVALID_CONST_DECL := 'Invalid constant declaration.';
  TOPAZ_RS_SOURCE_INVALID_USE_NUMSEP := 'Incorrect use of numeric separator.';
  TOPAZ_RS_SOURCE_INVALID_DIRECTIVE_FOR_FUNC := 'Invalid directive "%s" for function type "%s".';
  TOPAZ_RS_SOURCE_DUPLICATE_IDENT := 'Duplicate identifier "%s".';
  TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY := 'An abstract function cannot have any implementation.';
  TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED := 'The names of namespace parts, functions, parameters, modules, alises and exports cannot be names of built-in elements.';
  TOPAZ_RS_SOURCE_INVALID_ESCAPE := 'Invalid escape sequence in enhanced string: \%s.';
  TOPAZ_RS_SOURCE_INVALID_CODEPOINT := 'Invalid Unicode code point: U+%06s.';
  TOPAZ_RS_SOURCE_ELEMENT_EXISTS := 'Element "%s" is already declared in this context. Consider using a different name.';

  TOPAZ_RS_RESOLVER_INIT_ITSELF := 'Cannot initialize the element with itself.';
  TOPAZ_RS_RESOLVER_OUTSIDE_LOOP := '"%s" instruction cannot be placed outside the loop.';

  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR := 'Illegal operator for build-in type "%s".';
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR := 'Unary operator is not overloaded: %s "%s".';
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR := 'Binary operator is not overloaded: "%s" %s "%s".';
  TOPAZ_RS_RUNTIME_CONST_ASSIGNMENT := 'Constant value cannot be changed.';
  TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE := 'Types are not compatibile.';
  TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS := 'No member is provided to access this property.';
  TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED := 'Variable identifier expected.';
  TOPAZ_RS_RUNTIME_ABSTRACT_CALLED := 'Abstract function called.';
  TOPAZ_RS_RUNTIME_INVALID_CALL := 'Illegal function call.';
  TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND := 'Identifier "%s" not found.';
  TOPAZ_RS_RUNTIME_INVALID_TYPE := 'Invalid type definition.';
  TOPAZ_RS_RUNTIME_INVALID_RANGE := 'Invalid range definition.';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_COUNT := 'Invalid parameters count.';
  TOPAZ_RS_RUNTIME_INVALID_INPUT := 'Invalid input data.';
  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION := 'Illegal operation.';
  TOPAZ_RS_RUNTIME_VAR_NOT_FOUND := 'Variable "%s" not found.';
  TOPAZ_RS_RUNTIME_INBUILT_ILLEGAL_MODIFY := 'Cannot modify build-in element "%s".';
  TOPAZ_RS_RUNTIME_DLL_DEF_ERROR := 'Invalid external function definition.';
  TOPAZ_RS_RUNTIME_DLL_INVOKE_ERROR := 'External function call process failed: "%s".';
  TOPAZ_RS_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR := 'Complex types in an external function definition cannot be used.';
  TOPAZ_RS_RUNTIME_INVALID_TYPEINFO := 'Object type information cannot be determined.';
  TOPAZ_RS_RUNTIME_INVALID_INLINE := 'Invalid inline expression.';
  TOPAZ_RS_RUNTIME_INVALID_BREAK_PARAM := 'Invalid loop break parameter: "%s".';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF := 'Argument no. %d must be passed by reference, not by value.';
  TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION := 'Invalid TopazAssembly instruction.';
  TOPAZ_RS_RUNTIME_ASM_HALT := 'Execution of the TopazAssembly instruction has stopped.';
  TOPAZ_RS_RUNTIME_ASM_INVALID_FILE := 'Invalid TopazAssembly file.';
  TOPAZ_RS_RUNTIME_ASM_INVALID_INSTRUCTION_ID := 'An error occurred while TopazAssembly instruction #%d.';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF_TYPE := 'For a variable parameter, the argument must be of exactly the same type.';
  TOPAZ_RS_RUNTIME_INVALID_GENERIC_SPEC := 'Invalid generic type specialization.';
  TOPAZ_RS_RUNTIME_TYPE_STATIC_ONLY := 'A non-static method cannot be referenced from a static context.';
  TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER := 'Illegal qualifier "%s".';
  TOPAZ_RS_RUNTIME_NOT_ENTER_CS := 'Cannot enter critical section.';
  TOPAZ_RS_RUNTIME_MODULE_NOT_FOUND := 'Module "%s" not found.';
  TOPAZ_RS_RUNTIME_MODULE_INVALID := 'Could not load module "%s" correctly.';
  TOPAZ_RS_RUNTIME_MODULE_NAMESPACE_REMOVE := 'Once loaded, namespaces cannot be modified or deleted.';
  TOPAZ_RS_RUNTIME_DETERMINE_FUNC := 'Cannot determine which function to select.';
  TOPAZ_RS_RUNTIME_ASSERT_FAILED := 'Debug assertion failed%s.';
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST := 'Invalid object type cast from "%s" to "%s".';
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST_PARAMS := 'Only one object type can be cast at a time.';
  TOPAZ_RS_RUNTIME_ILLEGAL_PROC := 'The procedure is not allowed here.';
  TOPAZ_RS_RUNTIME_INVALID_INC := 'Cannot increase the value of an object by one.';
  TOPAZ_RS_RUNTIME_INVALID_DEC := 'Cannot decrease the value of an object by one.';
  TOPAZ_RS_RUNTIME_IMMUTABLE_ALIASES := 'Element aliases are immutable.';
  TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION := 'Invalid pointer action: %s';
  TOPAZ_RS_RUNTIME_TYPES_NOT_COMPATIBILE := 'Types "%s" and "%s" are not compatibile.';

  TOPAZ_RS_HINT_DEPRECATED := 'Element "%s" is deprecated';
  TOPAZ_RS_HINT_EXPERIMENTAL := 'Element "%s" is experimental';
  TOPAZ_RS_HINT_UNIMPLEMENTED := 'Element "%s" is not implemented';
  TOPAZ_RS_HINT_PLATFORM := 'Element "%s" is not portable';
  TOPAZ_RS_HINT_MESSAGE := 'Element "%s" is described';
  TOPAZ_RS_HINT_WARNING := 'A warning occurred regarding "%s"';

  TopazTokenKindStrings[stkNone] := 'null';
  TopazTokenKindStrings[stkBegin] := '';
  TopazTokenKindStrings[stkEnd] := '';
  TopazTokenKindStrings[stkPlus] := '+';
  TopazTokenKindStrings[stkMinus] := '-';
  TopazTokenKindStrings[stkAsterisk] := '*';
  TopazTokenKindStrings[stkDivI] := 'div';
  TopazTokenKindStrings[stkDivR] := '/';
  TopazTokenKindStrings[stkMod] := '';
  TopazTokenKindStrings[stkPower] := '**';
  TopazTokenKindStrings[stkAt] := '@';
  TopazTokenKindStrings[stkCaret] := '^';
  TopazTokenKindStrings[stkShl] := '';
  TopazTokenKindStrings[stkShr] := '';
  TopazTokenKindStrings[stkRoundLeft] := '(';
  TopazTokenKindStrings[stkRoundRight] := ')';
  TopazTokenKindStrings[stkSquareLeft] := '[';
  TopazTokenKindStrings[stkSquareRight] := ']';
  TopazTokenKindStrings[stkCurlyLeft] := '{';
  TopazTokenKindStrings[stkCurlyRight] := '}';
  TopazTokenKindStrings[stkDot] := '.';
  TopazTokenKindStrings[stkComma] := ',';
  TopazTokenKindStrings[stkColon] := ':';
  TopazTokenKindStrings[stkSemicolon] := ';';
  TopazTokenKindStrings[stkAssign] := ':=';
  TopazTokenKindStrings[stkPlusEqual] := '+=';
  TopazTokenKindStrings[stkMinusEqual] := '-=';
  TopazTokenKindStrings[stkAsteriskEqual] := '*=';
  TopazTokenKindStrings[stkDivEqual] := '/=';
  TopazTokenKindStrings[stkNot] := '';
  TopazTokenKindStrings[stkNotEqual] := '<>';
  TopazTokenKindStrings[stkEqual] := '=';
  TopazTokenKindStrings[stkLess] := '<';
  TopazTokenKindStrings[stkGreater] := '>';
  TopazTokenKindStrings[stkLessEqual] := '<=';
  TopazTokenKindStrings[stkGreaterEqual] := '>=';
  TopazTokenKindStrings[stkDifference] := '><';
  TopazTokenKindStrings[stkIn] := '';
  TopazTokenKindStrings[stkIs] := '';
  TopazTokenKindStrings[stkAnd] := '';
  TopazTokenKindStrings[stkOr] := '';
  TopazTokenKindStrings[stkXor] := '';
  TopazTokenKindStrings[stkArrow] := '=>';
  TopazTokenKindStrings[stkIf] := '';
  TopazTokenKindStrings[stkThen] := '';
  TopazTokenKindStrings[stkFor] := '';
  TopazTokenKindStrings[stkWhile] := '';
  TopazTokenKindStrings[stkBreak] := '';
  TopazTokenKindStrings[stkContinue] := '';
  TopazTokenKindStrings[stkTo] := '';
  TopazTokenKindStrings[stkDownto] := '';
  TopazTokenKindStrings[stkDo] := '';
  TopazTokenKindStrings[stkOf] := '';
  TopazTokenKindStrings[stkArray] := '';
  TopazTokenKindStrings[stkRepeat] := '';
  TopazTokenKindStrings[stkUntil] := '';
  TopazTokenKindStrings[stkElse] := '';
  TopazTokenKindStrings[stkCase] := '';
  TopazTokenKindStrings[stkString] := '';
  TopazTokenKindStrings[stkInteger] := '';
  TopazTokenKindStrings[stkFloat] := 'floating point number';
  TopazTokenKindStrings[stkChar] := 'character';
  TopazTokenKindStrings[stkIdentifier] := '';
  TopazTokenKindStrings[stkType] := '';
  TopazTokenKindStrings[stkEnhancedString] := 'enhanced string';
  TopazTokenKindStrings[stkInterpolationStart] := '${';
  TopazTokenKindStrings[stkInterpolationEnd] := '}';
  TopazTokenKindStrings[stkNil] := '';
  TopazTokenKindStrings[stkTrue] := '';
  TopazTokenKindStrings[stkFalse] := '';
  TopazTokenKindStrings[stkAs] := '';
  TopazTokenKindStrings[stkVar] := '';
  TopazTokenKindStrings[stkConst] := '';
  TopazTokenKindStrings[stkClass] := '';
  TopazTokenKindStrings[stkSelf] := '';
  TopazTokenKindStrings[stkInherited] := '';
  TopazTokenKindStrings[stkResult] := '';
  TopazTokenKindStrings[stkExit] := '';
  TopazTokenKindStrings[stkFunction] := '';
  TopazTokenKindStrings[stkProcedure] := '';
  TopazTokenKindStrings[stkConstructor] := '';
  TopazTokenKindStrings[stkDestructor] := '';
  TopazTokenKindStrings[stkEnumerator] := '';
  TopazTokenKindStrings[stkOperator] := '';
  TopazTokenKindStrings[stkSpecialize] := '';
  TopazTokenKindStrings[stkGeneric] := '';
  TopazTokenKindStrings[stkRangeDots] := '..';
  TopazTokenKindStrings[stkInterface] := '';
  TopazTokenKindStrings[stkProperty] := '';
  TopazTokenKindStrings[stkRead] := '';
  TopazTokenKindStrings[stkWrite] := '';
  TopazTokenKindStrings[stkPrivate] := '';
  TopazTokenKindStrings[stkProtected] := '';
  TopazTokenKindStrings[stkPublic] := '';
  TopazTokenKindStrings[stkDeprecated] := '';
  TopazTokenKindStrings[stkExperimental] := '';
  TopazTokenKindStrings[stkUnimplemented] := '';
  TopazTokenKindStrings[stkPlatform] := '';
  TopazTokenKindStrings[stkMessage] := '';
  TopazTokenKindStrings[stkDocComment] := 'documentation comment';
  TopazTokenKindStrings[stkUse] := '';
  TopazTokenKindStrings[stkRaise] := '';
  TopazTokenKindStrings[stkTry] := '';
  TopazTokenKindStrings[stkFinally] := '';
  TopazTokenKindStrings[stkExcept] := '';
  TopazTokenKindStrings[stkOn] := '';
  TopazTokenKindStrings[stkWith] := '';
  TopazTokenKindStrings[stkAsm] := '';
  TopazTokenKindStrings[stkStatic] := '';
  TopazTokenKindStrings[stkVarArgs] := '';
  TopazTokenKindStrings[stkAsync] := '';
  TopazTokenKindStrings[stkAwait] := '';
  TopazTokenKindStrings[stkAbstract] := '';
  TopazTokenKindStrings[stkLocal] := '';
  TopazTokenKindStrings[stkSealed] := '';
  TopazTokenKindStrings[stkExternal] := '';
  TopazTokenKindStrings[stkInline] := '';
  TopazTokenKindStrings[stkExtract] := '';
  TopazTokenKindStrings[stkNilConditional] := '?';
  TopazTokenKindStrings[stkNilCoalescing] := '??';
  TopazTokenKindStrings[stkAttribute] := '';
  TopazTokenKindStrings[stkEOF] := 'end of file';
end;

procedure TranslateErrorsResPOLISH;
begin
  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Błąd TS%0.3d';
  TopazRuntimeErrorName := 'Błąd TR%0.3d';
  TopazOtherErrorName := 'Nieobsłużony błąd';

  TopazSyntaxErrorNames[secUnknown] := 'Nieznany';
  TopazSyntaxErrorNames[secReadFile] := 'Nie można otworzyć lub odczytać pliku „%s”.';

  TopazRuntimeErrorNames[recUnknown] := 'Nieznany';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Przerwanie klawiaturowe.';

  TopazHelpInfo[0] := 'Użycie: ';
  TopazHelpInfo[1] := '[opcje] [plik] [argumenty]';
  TopazHelpInfo[2] := 'Dostępne opcje:';
  TopazHelpInfo[3] := 'Opcja';
  TopazHelpInfo[4] := 'Parametr';
  TopazHelpInfo[5] := 'Opis';
  TopazHelpInfo[6] := 'Wyświetla ten komunikat pomocy i natychmiast kończy działanie.';
  TopazHelpInfo[7] := 'Przechodzi w tryb interaktywny, który wykorzystuje standardowe strumienie konsoli (wejścia, wyjścia i błędów).';
  TopazHelpInfo[8] := 'nazwa języka';
  TopazHelpInfo[9] := 'Zmienia język wszystkich komunikatów na określony w parametrze: en - angielski (domyślny), pl - polski, auto - automatyczne wykrywanie języka).';
  TopazHelpInfo[10] := 'ścieżka';
  TopazHelpInfo[11] := 'Zmienia ścieżkę poszukiwań dla wszystkich pakietów na tę podaną w parametrze.';
  TopazHelpInfo[12] := 'poziom gadatliwości';
  TopazHelpInfo[13] := 'Ustawia poziom gadatliwości na jeden z podanych: s/silent (brak powiadomień), m/moderate (tylko błędy), l/loud (wszystkie typy komunikatów).';
  TopazHelpInfo[14] := 'Wymusza formatowanie wirtualnego terminala.';
  TopazHelpInfo[15] := 'Wyświetla podstawowe informacje o Topazie i natychmiast kończy działanie.';
  TopazHelpInfo[16] := '';

  TOPAZ_RS_ERROR_MSG_NATIVE :=
    'Wyjątek klasy „%s” został zgłoszony wraz z wiadomością:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG :=
    'Wyjątek klasy „%s” o nazwie „%s” został zgłoszony wraz z wiadomością:' + LineEnding +
    '  %s';
  TOPAZ_RS_ERROR_MSG_POS :=
    'W pliku „%s”, w wierszu %d. i kolumnie %d.:' + LineEnding + '  %s' + LineEnding;

  TOPAZ_RS_WARNING_PTR_BIGSIZE := 'Próba alokacji dużej liczby bajtów.';

  TOPAZ_RS_SIGNAL_CTRL := 'Przerwanie klawiaturowe.';

  TOPAZ_RS_SOURCE_ILLEGAL_CHAR := 'Niedozwolony znak „%s”.';
  TOPAZ_RS_SOURCE_EXPECTED := 'Oczekiwano „%s”, ale znaleziono „%s”.';
  TOPAZ_RS_SOURCE_INVALID_NUMBER := '„%s” nie jest poprawną liczbą.';
  TOPAZ_RS_SOURCE_ILLEGAL_QUALIFIER := 'Niedozwolony kwalifikator „%s”.';
  TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION := 'Niedozwolone wyrażenie.';
  TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT := 'Niedozwolone przypisanie.';
  TOPAZ_RS_SOURCE_INVALID_TYPE_DECL := 'Nieprawidłowa deklaracja typu.';
  TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS := 'Dyrektywa „%s” jest już ustawiona.';
  TOPAZ_RS_SOURCE_INVALID_VAR_DECL := 'Nieprawidłowa deklaracja zmiennej.';
  TOPAZ_RS_SOURCE_INVALID_CONST_DECL := 'Nieprawidłowa deklaracja stałej.';
  TOPAZ_RS_SOURCE_INVALID_USE_NUMSEP := 'Niepoprawne użycie separatora liczbowego.';
  TOPAZ_RS_SOURCE_INVALID_DIRECTIVE_FOR_FUNC := 'Nieprawidłowa dyrektywa „%s” dla funkcji typu „%s”.';
  TOPAZ_RS_SOURCE_DUPLICATE_IDENT := 'Zduplikowano identyfikator „%s”.';
  TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY := 'Funkcja abstrakcyjna nie może mieć żadnej implementacji.';
  TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED := 'Nazwy części przestrzeni nazw, funkcji, parametrów, modułów, aliasów i eksportów nie mogą być nazwami elementów wbudowanych.';
  TOPAZ_RS_SOURCE_INVALID_ESCAPE := 'Nieprawidłowa sekwencja wyjścia w rozszerzonym łańcuchu: \%s.';
  TOPAZ_RS_SOURCE_INVALID_CODEPOINT := 'Nieprawidłowy punkt kodowy Unicode: U+%06s.';
  TOPAZ_RS_SOURCE_ELEMENT_EXISTS := 'Element „%s” jest już zadeklarowany w tym kontekście. Rozważ użycie innej nazwy.';

  TOPAZ_RS_RESOLVER_INIT_ITSELF := 'Nie można zainicjować elementu z samym sobą.';
  TOPAZ_RS_RESOLVER_OUTSIDE_LOOP := 'Instrukcja „%s” nie może być umieszczona poza pętlą.';

  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR := 'Niedozwolony operator dla wbudowanego typu „%s”.';
  TOPAZ_RS_RUNTIME_UNARY_OPERATOR := 'Operator jednoargumentowy nie jest przeciążony: %s „%s”.';
  TOPAZ_RS_RUNTIME_BINARY_OPERATOR := 'Operator dwuargumentowy nie jest przeciążony: „%s” %s „%s”.';
  TOPAZ_RS_RUNTIME_CONST_ASSIGNMENT := 'Nie można zmienić wartości stałej.';
  TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE := 'Typy nie są kompatybilne.';
  TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS := 'Żaden członek nie ma dostępu do tej właściwości.';
  TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED := 'Oczekiwano identyfikatora zmiennej.';
  TOPAZ_RS_RUNTIME_ABSTRACT_CALLED := 'Wywołano funkcję abstrakcyjną.';
  TOPAZ_RS_RUNTIME_INVALID_CALL := 'Niedozwolone wywołanie funkcji.';
  TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND := 'Nie odnaleziono identyfikatora „%s”.';
  TOPAZ_RS_RUNTIME_INVALID_TYPE := 'Nieprawidłowa definicja typu.';
  TOPAZ_RS_RUNTIME_INVALID_RANGE := 'Nieprawidłowa definicja przedziału.';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_COUNT := 'Nieprawidłowa liczba parametrów.';
  TOPAZ_RS_RUNTIME_INVALID_INPUT := 'Niewłaściwe dane wejściowe.';
  TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION := 'Niedozwolona operacja.';
  TOPAZ_RS_RUNTIME_VAR_NOT_FOUND := 'Nie odnaleziono zmiennej „%s”.';
  TOPAZ_RS_RUNTIME_INBUILT_ILLEGAL_MODIFY := 'Nie można zmodyfikować wbudowanego elementu „%s”.';
  TOPAZ_RS_RUNTIME_DLL_DEF_ERROR := 'Nieprawidłowa definicja funkcji zewnętrznej.';
  TOPAZ_RS_RUNTIME_DLL_INVOKE_ERROR := 'Proces wywołania funkcji zewnętrznej nie powiódł się: „%s”.';
  TOPAZ_RS_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR := 'Nie można używać typów złożonych w definicji funkcji zewnętrznej.';
  TOPAZ_RS_RUNTIME_INVALID_TYPEINFO := 'Nie można określić informacji o typie obiektu.';
  TOPAZ_RS_RUNTIME_INVALID_INLINE := 'Nieprawidłowe wyrażenie wbudowane.';
  TOPAZ_RS_RUNTIME_INVALID_BREAK_PARAM := 'Niepoprawny parametr przerwania pętli: „%s”.';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF := 'Argument nr %d musi być przekazany przez referencję, a nie przez wartość.';
  TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION := 'Nieprawidłowa instrukcja TopazAssembly.';
  TOPAZ_RS_RUNTIME_ASM_HALT := 'Wykonywanie instrukcji TopazAssembly zostało zatrzymane.';
  TOPAZ_RS_RUNTIME_ASM_INVALID_FILE := 'Niepoprawny plik TopazAssembly.';
  TOPAZ_RS_RUNTIME_ASM_INVALID_INSTRUCTION_ID := 'Wystąpił błąd podczas wykonywania instrukcji TopazAssembly nr %d.';
  TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF_TYPE := 'W przypadku parametru referencyjnego argument musi mieć dokładnie ten sam typ.';
  TOPAZ_RS_RUNTIME_INVALID_GENERIC_SPEC := 'Nieprawidłowa specjalizacja typu generycznego.';
  TOPAZ_RS_RUNTIME_TYPE_STATIC_ONLY := 'Do elementu niestatycznego nie można odwoływać się z kontekstu statycznego.';
  TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER := 'Niedozwolony kwalifikator „%s”.';
  TOPAZ_RS_RUNTIME_NOT_ENTER_CS := 'Nie można wejść do sekcji krytycznej.';
  TOPAZ_RS_RUNTIME_MODULE_NOT_FOUND := 'Nie można odnaleźć modułu „%s”.';
  TOPAZ_RS_RUNTIME_MODULE_INVALID := 'Moduł „%s” nie może zostać załadowany poprawnie.';
  TOPAZ_RS_RUNTIME_MODULE_NAMESPACE_REMOVE := 'Przestrzeni nazw po jej załadowaniu nie można modyfikować ani usuwać.';
  TOPAZ_RS_RUNTIME_DETERMINE_FUNC := 'Nie można określić, którą funkcję wybrać.';
  TOPAZ_RS_RUNTIME_ASSERT_FAILED := 'Asercja debugowania nie powiodła się%s.';
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST := 'Nieprawidłowe rzutowanie typu obiektu z „%s” na „%s”.';
  TOPAZ_RS_RUNTIME_INVALID_TYPECAST_PARAMS := 'Jednocześnie można rzutować tylko jeden typ obiektu.';
  TOPAZ_RS_RUNTIME_ILLEGAL_PROC := 'Procedura nie jest tutaj dozwolona.';
  TOPAZ_RS_RUNTIME_INVALID_INC := 'Nie można zwiększyć wartości obiektu o jeden.';
  TOPAZ_RS_RUNTIME_INVALID_DEC := 'Nie można zmniejszyć wartości obiektu o jeden.';
  TOPAZ_RS_RUNTIME_IMMUTABLE_ALIASES := 'Aliasy elementów są niezmienne.';
  TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION := 'Nieprawidłowe działanie wskaźnika: %s';
  TOPAZ_RS_RUNTIME_TYPES_NOT_COMPATIBILE := 'Typy „%s” oraz „%s” nie są kompatybilne.';

  TOPAZ_RS_HINT_DEPRECATED := 'Element „%s” jest przestarzały';
  TOPAZ_RS_HINT_EXPERIMENTAL := 'Element „%s” jest eksperymentalny';
  TOPAZ_RS_HINT_UNIMPLEMENTED := 'Element „%s” nie jest zaimplementowany';
  TOPAZ_RS_HINT_PLATFORM := 'Element „%s” jest zależny od danej platformy';
  TOPAZ_RS_HINT_MESSAGE := 'Element „%s” jest opisany';
  TOPAZ_RS_HINT_WARNING := 'Wystąpiło ostrzeżenie dotyczące „%s”';

  TopazTokenKindStrings[stkNone] := 'null';
  TopazTokenKindStrings[stkBegin] := '';
  TopazTokenKindStrings[stkEnd] := '';
  TopazTokenKindStrings[stkPlus] := '+';
  TopazTokenKindStrings[stkMinus] := '-';
  TopazTokenKindStrings[stkAsterisk] := '*';
  TopazTokenKindStrings[stkDivI] := 'div';
  TopazTokenKindStrings[stkDivR] := '/';
  TopazTokenKindStrings[stkMod] := '';
  TopazTokenKindStrings[stkPower] := '**';
  TopazTokenKindStrings[stkAt] := '@';
  TopazTokenKindStrings[stkCaret] := '^';
  TopazTokenKindStrings[stkShl] := '';
  TopazTokenKindStrings[stkShr] := '';
  TopazTokenKindStrings[stkRoundLeft] := '(';
  TopazTokenKindStrings[stkRoundRight] := ')';
  TopazTokenKindStrings[stkSquareLeft] := '[';
  TopazTokenKindStrings[stkSquareRight] := ']';
  TopazTokenKindStrings[stkCurlyLeft] := '{';
  TopazTokenKindStrings[stkCurlyRight] := '}';
  TopazTokenKindStrings[stkDot] := '.';
  TopazTokenKindStrings[stkComma] := ',';
  TopazTokenKindStrings[stkColon] := ':';
  TopazTokenKindStrings[stkSemicolon] := ';';
  TopazTokenKindStrings[stkAssign] := ':=';
  TopazTokenKindStrings[stkPlusEqual] := '+=';
  TopazTokenKindStrings[stkMinusEqual] := '-=';
  TopazTokenKindStrings[stkAsteriskEqual] := '*=';
  TopazTokenKindStrings[stkDivEqual] := '/=';
  TopazTokenKindStrings[stkNot] := '';
  TopazTokenKindStrings[stkNotEqual] := '<>';
  TopazTokenKindStrings[stkEqual] := '=';
  TopazTokenKindStrings[stkLess] := '<';
  TopazTokenKindStrings[stkGreater] := '>';
  TopazTokenKindStrings[stkLessEqual] := '<=';
  TopazTokenKindStrings[stkGreaterEqual] := '>=';
  TopazTokenKindStrings[stkDifference] := '><';
  TopazTokenKindStrings[stkIn] := '';
  TopazTokenKindStrings[stkIs] := '';
  TopazTokenKindStrings[stkAnd] := '';
  TopazTokenKindStrings[stkOr] := '';
  TopazTokenKindStrings[stkXor] := '';
  TopazTokenKindStrings[stkArrow] := '=>';
  TopazTokenKindStrings[stkIf] := '';
  TopazTokenKindStrings[stkThen] := '';
  TopazTokenKindStrings[stkFor] := '';
  TopazTokenKindStrings[stkWhile] := '';
  TopazTokenKindStrings[stkBreak] := '';
  TopazTokenKindStrings[stkContinue] := '';
  TopazTokenKindStrings[stkTo] := '';
  TopazTokenKindStrings[stkDownto] := '';
  TopazTokenKindStrings[stkDo] := '';
  TopazTokenKindStrings[stkOf] := '';
  TopazTokenKindStrings[stkArray] := '';
  TopazTokenKindStrings[stkRepeat] := '';
  TopazTokenKindStrings[stkUntil] := '';
  TopazTokenKindStrings[stkElse] := '';
  TopazTokenKindStrings[stkCase] := '';
  TopazTokenKindStrings[stkString] := 'tekst';
  TopazTokenKindStrings[stkInteger] := 'liczba całkowita';
  TopazTokenKindStrings[stkFloat] := 'liczba zmiennoprzecinkowa';
  TopazTokenKindStrings[stkChar] := 'znak';
  TopazTokenKindStrings[stkIdentifier] := 'identyfikator';
  TopazTokenKindStrings[stkType] := '';
  TopazTokenKindStrings[stkEnhancedString] := 'rozszerzony łańcuch';
  TopazTokenKindStrings[stkInterpolationStart] := '${';
  TopazTokenKindStrings[stkInterpolationEnd] := '}';
  TopazTokenKindStrings[stkNil] := '';
  TopazTokenKindStrings[stkTrue] := '';
  TopazTokenKindStrings[stkFalse] := '';
  TopazTokenKindStrings[stkAs] := '';
  TopazTokenKindStrings[stkVar] := '';
  TopazTokenKindStrings[stkConst] := '';
  TopazTokenKindStrings[stkClass] := '';
  TopazTokenKindStrings[stkSelf] := '';
  TopazTokenKindStrings[stkInherited] := '';
  TopazTokenKindStrings[stkResult] := '';
  TopazTokenKindStrings[stkExit] := '';
  TopazTokenKindStrings[stkFunction] := '';
  TopazTokenKindStrings[stkProcedure] := '';
  TopazTokenKindStrings[stkConstructor] := '';
  TopazTokenKindStrings[stkDestructor] := '';
  TopazTokenKindStrings[stkEnumerator] := '';
  TopazTokenKindStrings[stkOperator] := '';
  TopazTokenKindStrings[stkSpecialize] := '';
  TopazTokenKindStrings[stkGeneric] := '';
  TopazTokenKindStrings[stkRangeDots] := '..';
  TopazTokenKindStrings[stkInterface] := '';
  TopazTokenKindStrings[stkProperty] := '';
  TopazTokenKindStrings[stkRead] := '';
  TopazTokenKindStrings[stkWrite] := '';
  TopazTokenKindStrings[stkPrivate] := '';
  TopazTokenKindStrings[stkProtected] := '';
  TopazTokenKindStrings[stkPublic] := '';
  TopazTokenKindStrings[stkDeprecated] := '';
  TopazTokenKindStrings[stkExperimental] := '';
  TopazTokenKindStrings[stkUnimplemented] := '';
  TopazTokenKindStrings[stkPlatform] := '';
  TopazTokenKindStrings[stkMessage] := '';
  TopazTokenKindStrings[stkDocComment] := 'komentarz dokumentacyjny';
  TopazTokenKindStrings[stkUse] := '';
  TopazTokenKindStrings[stkRaise] := '';
  TopazTokenKindStrings[stkTry] := '';
  TopazTokenKindStrings[stkFinally] := '';
  TopazTokenKindStrings[stkExcept] := '';
  TopazTokenKindStrings[stkOn] := '';
  TopazTokenKindStrings[stkWith] := '';
  TopazTokenKindStrings[stkAsm] := '';
  TopazTokenKindStrings[stkStatic] := '';
  TopazTokenKindStrings[stkVarArgs] := '';
  TopazTokenKindStrings[stkAsync] := '';
  TopazTokenKindStrings[stkAwait] := '';
  TopazTokenKindStrings[stkAbstract] := '';
  TopazTokenKindStrings[stkLocal] := '';
  TopazTokenKindStrings[stkSealed] := '';
  TopazTokenKindStrings[stkExternal] := '';
  TopazTokenKindStrings[stkInline] := '';
  TopazTokenKindStrings[stkExtract] := '';
  TopazTokenKindStrings[stkNilConditional] := '?';
  TopazTokenKindStrings[stkNilCoalescing] := '??';
  TopazTokenKindStrings[stkAttribute] := '';
  TopazTokenKindStrings[stkEOF] := 'koniec pliku';
end;

procedure TranslateErrorsResSYSTEM; inline;
begin
  TranslateErrorsRes(GetSystemLanguage);
end;

procedure TranslateErrorsResCUSTOM(const AFileName: UnicodeString);
begin
  if not FileExists(AFileName) then begin
    TranslateErrorsResENGLISH;
    exit;
  end;

  //...
end;

function GetSystemLanguage: UnicodeString;
var
  tmpres: String = '';
  defloc: String = 'en-US';
  c: UnicodeChar;
  p: SizeInt;
begin
  GetLanguageIDs(tmpres, defloc);
  Result := UnicodeString(StringReplace(tmpres, '_', '-', [rfReplaceAll]));

  for c in ['.', '/', '\', ':', '|', ','] do begin
    p := Pos(c, Result);
    if p > 0 then
      Delete(Result, p, Length(Result));
  end;
end;

procedure TranslateErrorsRes(AName: UnicodeString = '');
var
  p: SizeInt;
begin
  p := Pos('-', AName);
  if p > 0 then
    Delete(AName, p, Length(AName));

  case TopazLowerCase(AName) of
    'en': TranslateErrorsResENGLISH;
    'pl': TranslateErrorsResPOLISH;
    'auto': TranslateErrorsResSYSTEM;
    else TranslateErrorsResCUSTOM(AName);
  end;
end;

initialization
  TranslateErrorsResSYSTEM;

end.

