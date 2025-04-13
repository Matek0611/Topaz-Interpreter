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
    secExpected,
    secInvalidNumber, secInvalidNumberSeparator, secInvalidAssignment,
    secInvalidEscape, secInvalidCodePoint, secInvalidInline,
    secInvalidTypeDeclaration,
    secDirectiveExists, secDuplicateIdentifier, secIdentifierNotFound,
    secAbstractBody, secReservedName, secOutsideLoop,
    secUnsupportedNativeType, secUnsupportedNativeArch,
    secInvalidPreprocessor, secRegistersOverflow, secMaxArguments
  );

  TTopazRuntimeErrorCode = (
    recUnknown, recInvalidOperation, recAccessViolation,
    recKeyboardInterrupt, recEnterCS, recInvalidObject,
    recVirtualMemory, recKernel,
    recUnknownIdentifier, recExistingElement, recIncompatibileTypes,
    recConstantAssigned, recInvalidUnary, recInvalidBinary, recInvalidLocalParam,
    recArgumentStackOverflow
  );

  TTopazWarningCode = (
    wcUnknown, wcNotification,
    wcBigPtrSize
  );

var
  TopazErrorPositionDescription,
  TopazSyntaxErrorName, TopazRuntimeErrorName, TopazWarningName,
  TopazOtherErrorName: UnicodeString;

  TopazSyntaxErrorNames: array[TTopazSyntaxErrorCode] of UnicodeString;
  TopazRuntimeErrorNames: array[TTopazRuntimeErrorCode] of UnicodeString;
  TopazWarningNames: array[TTopazWarningCode] of UnicodeString;

  TopazHelpInfo: array[0..20] of UnicodeString;

var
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
  TOPAZ_RS_RUNTIME_TYPES_NOT_COMPATIBILE
  : UnicodeString;

  function GetSystemLanguage: UnicodeString;
  procedure TranslateErrorsRes(AName: UnicodeString = '');

implementation

uses Topaz.SourceUtils, Topaz.Parser.Common;

const
  TopazPolishFormatSettings: TFormatSettings = (
    CurrencyFormat: 3;
    NegCurrFormat: 8;
    ThousandSeparator: '.';
    DecimalSeparator: ',';
    CurrencyDecimals: 2;
    DateSeparator: '.';
    TimeSeparator: ':';
    ListSeparator: ',';
    CurrencyString: 'zł';
    ShortDateFormat: 'd.m.y';
    LongDateFormat: 'dd" "mmmm" "yyyy';
    TimeAMString: 'AM';
    TimePMString: 'PM';
    ShortTimeFormat: 'hh:nn';
    LongTimeFormat: 'hh:nn:ss';
    ShortMonthNames: ('Sty','Lut','Mar','Kwi','Maj','Cze',
                      'Lip','Sie','Wrz','Paź','Lis','Gru');
    LongMonthNames: ('Styczeń','Luty','Marzec','Kwiecień','Maj','Czerwiec',
                     'Lipiec','Sierpień','Wrzesień','Październik','Listopad','Grudzień');
    ShortDayNames: ('Niedz.', 'Pon.','Wt.','Śr.','Czw.','Pt.','Sob.');
    LongDayNames:  ('Niedziela','Poniedziałek','Wtorek','Środa','Czwartek','Piątek','Sobota');
    TwoDigitYearCenturyWindow: 50;
  );

procedure TranslateErrorsResENGLISH;
begin
  TopazVMFormatSettings := TopazConvertFormatSettings;

  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Error TS%0.3d';
  TopazRuntimeErrorName := 'Error TR%0.3d';
  TopazWarningName := 'Warning TW%0.3d';
  TopazOtherErrorName := 'Unhandled Error';

  TopazSyntaxErrorNames[secUnknown] := 'Unknown.';
  TopazSyntaxErrorNames[secReadFile] := 'Cannot open or read file "%s".';
  TopazSyntaxErrorNames[secIllegalChar] := 'Illegal character "%s".';
  TopazSyntaxErrorNames[secIllegalQualifier] := 'Illegal qualifier "%s".';
  TopazSyntaxErrorNames[secIllegalExpression] := 'Illegal expression.';
  TopazSyntaxErrorNames[secExpected] := '"%s" expected but "%s" found.';
  TopazSyntaxErrorNames[secInvalidNumber] := '"%s" is not a valid number.';
  TopazSyntaxErrorNames[secInvalidNumberSeparator] := 'Incorrect use of numeric separator.';
  TopazSyntaxErrorNames[secInvalidAssignment] := 'Illegal assignment.';
  TopazSyntaxErrorNames[secInvalidEscape] := 'Invalid escape sequence in enhanced string: \%s.';
  TopazSyntaxErrorNames[secInvalidCodePoint] := 'Invalid Unicode code point: U+%06s.';
  TopazSyntaxErrorNames[secInvalidInline] := 'Invalid inline expression.';
  TopazSyntaxErrorNames[secInvalidTypeDeclaration] := 'Invalid type declaration.';
  TopazSyntaxErrorNames[secDirectiveExists] := 'Directive "%s" is already set.';
  TopazSyntaxErrorNames[secDuplicateIdentifier] := 'Duplicate identifier "%s".';
  TopazSyntaxErrorNames[secIdentifierNotFound] := 'Identifier "%s" not found.';
  TopazSyntaxErrorNames[secAbstractBody] := 'An abstract function cannot have any implementation.';
  TopazSyntaxErrorNames[secReservedName] := 'The names of namespace parts, functions, parameters, modules, aliases and exports cannot be names of built-in elements.';
  TopazSyntaxErrorNames[secOutsideLoop] := '"%s" instruction cannot be placed outside the loop.';
  TopazSyntaxErrorNames[secUnsupportedNativeType] := 'Currently, "%s" type is not supported in a native function.';
  TopazSyntaxErrorNames[secUnsupportedNativeArch] := 'Currently, native functions are not supported on your CPU (%s).';
  TopazSyntaxErrorNames[secInvalidPreprocessor] := 'Invalid preprocessor construction.';
  TopazSyntaxErrorNames[secRegistersOverflow] := 'Register overflow due to too many complex expressions.';
  TopazSyntaxErrorNames[secMaxArguments] := 'No function can accept more than %d arguments.';

  TopazRuntimeErrorNames[recUnknown] := 'Unknown.';
  TopazRuntimeErrorNames[recInvalidOperation] := 'Invalid operation.';
  TopazRuntimeErrorNames[recAccessViolation] := 'Access violation.';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Keyboard interrupt.';
  TopazRuntimeErrorNames[recEnterCS] := 'Cannot enter critical section.';
  TopazRuntimeErrorNames[recInvalidObject] := 'Invalid object found.';
  TopazRuntimeErrorNames[recVirtualMemory] := 'Virtual memory error: %s';
  TopazRuntimeErrorNames[recKernel] := 'GPU compute kernel error: %s';
  TopazRuntimeErrorNames[recUnknownIdentifier] := 'Identifier "%s" is unknown.';
  TopazRuntimeErrorNames[recExistingElement] := 'Element "%s" has already been declared.';
  TopazRuntimeErrorNames[recIncompatibileTypes] := 'Types "%s" and "%s" are not compatibile.';
  TopazRuntimeErrorNames[recConstantAssigned] := 'Constant value cannot be changed.';
  TopazRuntimeErrorNames[recInvalidUnary] := 'Unary operator is not overloaded: %s "%s".';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Binary operator is not overloaded: "%s" %s "%s".';
  TopazRuntimeErrorNames[recInvalidLocalParam] := 'Invalid reference (%d, %d) to a local parameter of a native function.';
  TopazRuntimeErrorNames[recArgumentStackOverflow] := 'Stack overflow of arguments passed during existing function calls.';

  TopazWarningNames[wcUnknown] := 'Unknown.';
  TopazWarningNames[wcNotification] := 'Note: %s';
  TopazWarningNames[wcBigPtrSize] := 'Attempting to allocate a large number of bytes.';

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
  TopazHelpInfo[15] := 'In interactive mode, enables the console IDE interface.';
  TopazHelpInfo[16] := 'Interprets the given Topaz source code (does not work in interactive mode).';
  TopazHelpInfo[17] := 'code';
  TopazHelpInfo[18] := 'Displays basic information about Topaz and exits immediately.';
  TopazHelpInfo[19] := 'file';
  TopazHelpInfo[20] := 'Disassembles the compiled Topaz source code and writes it to file (when a file path is given) or displays it to the console (otherwise).';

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

  TopazHintDirectivesMessages[hdDeprecated] := 'Element "%s" is deprecated';
  TopazHintDirectivesMessages[hdExperimental] := 'Element "%s" is experimental';
  TopazHintDirectivesMessages[hdUnimplemented] := 'Element "%s" is not implemented';
  TopazHintDirectivesMessages[hdPlatform] := 'Element "%s" is not portable';
  TopazHintDirectivesMessages[hdMessage] := 'Element "%s" is described';
  TopazHintDirectivesMessages[hdWarning] := '';
end;

procedure TranslateErrorsResPOLISH;
begin
  TopazVMFormatSettings := TopazPolishFormatSettings;

  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Błąd TS%0.3d';
  TopazRuntimeErrorName := 'Błąd TR%0.3d';
  TopazWarningName := 'Ostrzeżenie TW%0.3d';
  TopazOtherErrorName := 'Nieobsłużony błąd';

  TopazSyntaxErrorNames[secUnknown] := 'Nieznany.';
  TopazSyntaxErrorNames[secReadFile] := 'Nie można otworzyć lub odczytać pliku „%s”.';
  TopazSyntaxErrorNames[secIllegalChar] := 'Niedozwolony znak „%s”.';
  TopazSyntaxErrorNames[secIllegalQualifier] := 'Niedozwolony kwalifikator „%s”.';
  TopazSyntaxErrorNames[secIllegalExpression] := 'Niedozwolone wyrażenie.';
  TopazSyntaxErrorNames[secExpected] := 'Oczekiwano „%s”, ale znaleziono „%s”.';
  TopazSyntaxErrorNames[secInvalidNumber] := '„%s” nie jest poprawną liczbą.';
  TopazSyntaxErrorNames[secInvalidNumberSeparator] := 'Niepoprawne użycie separatora liczbowego.';
  TopazSyntaxErrorNames[secInvalidAssignment] := 'Niedozwolone przypisanie.';
  TopazSyntaxErrorNames[secInvalidEscape] := 'Nieprawidłowa sekwencja wyjścia w rozszerzonym łańcuchu: \%s.';
  TopazSyntaxErrorNames[secInvalidCodePoint] := 'Nieprawidłowy punkt kodowy Unicode: U+%06s.';
  TopazSyntaxErrorNames[secInvalidInline] := 'Nieprawidłowe wyrażenie wbudowane.';
  TopazSyntaxErrorNames[secInvalidTypeDeclaration] := 'Nieprawidłowa deklaracja typu.';
  TopazSyntaxErrorNames[secDirectiveExists] := 'Dyrektywa „%s” jest już ustawiona.';
  TopazSyntaxErrorNames[secDuplicateIdentifier] := 'Zduplikowano identyfikator „%s”.';
  TopazSyntaxErrorNames[secIdentifierNotFound] := 'Nie odnaleziono identyfikatora „%s”.';
  TopazSyntaxErrorNames[secAbstractBody] := 'Funkcja abstrakcyjna nie może mieć żadnej implementacji.';
  TopazSyntaxErrorNames[secReservedName] := 'Nazwy części przestrzeni nazw, funkcji, parametrów, modułów, aliasów i eksportów nie mogą być nazwami elementów wbudowanych.';
  TopazSyntaxErrorNames[secOutsideLoop] := 'Instrukcja „%s” nie może być umieszczona poza pętlą.';
  TopazSyntaxErrorNames[secUnsupportedNativeType] := 'Obecnie typ „%s” nie jest wspierany w natywnych funkcjach.';
  TopazSyntaxErrorNames[secUnsupportedNativeArch] := 'Obecnie natywne funkcje nie są wspierane na twoim CPU (%s).';
  TopazSyntaxErrorNames[secInvalidPreprocessor] := 'Nieprawidłowa konstrukcja preprocesora.';
  TopazSyntaxErrorNames[secRegistersOverflow] := 'Przepełnienie rejestrów ze względu na zbyt dużą liczbę skomplikowanych wyrażeń.';
  TopazSyntaxErrorNames[secMaxArguments] := 'Żadna funkcja nie może przyjmować argumentów powyżej %d.';

  TopazRuntimeErrorNames[recUnknown] := 'Nieznany.';
  TopazRuntimeErrorNames[recInvalidOperation] := 'Niedozwolona operacja.';
  TopazRuntimeErrorNames[recAccessViolation] := 'Naruszenie dostępu.';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Przerwanie klawiaturowe.';
  TopazRuntimeErrorNames[recEnterCS] := 'Nie można wejść do sekcji krytycznej.';
  TopazRuntimeErrorNames[recInvalidObject] := 'Znaleziono nieprawidłowy obiekt.';
  TopazRuntimeErrorNames[recVirtualMemory] := 'Błąd pamięci wirtualnej: %s';
  TopazRuntimeErrorNames[recKernel] := 'Błąd jądra obliczeniowego GPU: %s';
  TopazRuntimeErrorNames[recUnknownIdentifier] := 'Identyfikator „%s” jest nieznany.';
  TopazRuntimeErrorNames[recExistingElement] := 'Element „%s” został już zadeklarowany.';
  TopazRuntimeErrorNames[recIncompatibileTypes] := 'Typy „%s” i „%s” nie są kompatybilne.';
  TopazRuntimeErrorNames[recConstantAssigned] := 'Nie można zmienić wartości stałej.';
  TopazRuntimeErrorNames[recInvalidUnary] := 'Operator jednoargumentowy nie jest przeciążony: %s „%s”.';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Operator dwuargumentowy nie jest przeciążony: „%s” %s „%s”.';
  TopazRuntimeErrorNames[recInvalidLocalParam] := 'Nieprawidłowe odwołanie (%d, %d) do lokalnego parametru natywnej funkcji.';
  TopazRuntimeErrorNames[recArgumentStackOverflow] := 'Przepełnienie stosu argumentów przekazywanych podczas wywoływania dotychczasowych funkcji.';

  TopazWarningNames[wcUnknown] := 'Nieznane.';
  TopazWarningNames[wcNotification] := 'Powiadomienie: %s';
  TopazWarningNames[wcBigPtrSize] := 'Próba alokacji dużej liczby bajtów.';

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
  TopazHelpInfo[15] := 'W trybie interaktywnym włącza konsolowy interfejs IDE.';
  TopazHelpInfo[16] := 'Interpretuje podany kod źródłowy Topaza (nie działa w trybie interaktywnym).';
  TopazHelpInfo[17] := 'kod';
  TopazHelpInfo[18] := 'Wyświetla podstawowe informacje o Topazie i natychmiast kończy działanie.';
  TopazHelpInfo[19] := 'plik';
  TopazHelpInfo[20] := 'Wykonuje dezasemblację skompilowanego kodu źródłowego Topaza i zapisuje go do pliku (jeśli podano ścieżkę do pliku) lub wyświetla na konsoli (w przeciwnym wypadku).';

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

  TopazHintDirectivesMessages[hdDeprecated] := 'Element „%s” jest przestarzały';
  TopazHintDirectivesMessages[hdExperimental] := 'Element „%s” jest eksperymentalny';
  TopazHintDirectivesMessages[hdUnimplemented] := 'Element „%s” nie jest zaimplementowany';
  TopazHintDirectivesMessages[hdPlatform] := 'Element „%s” jest zależny od danej platformy';
  TopazHintDirectivesMessages[hdMessage] := 'Element „%s” jest opisany';
  TopazHintDirectivesMessages[hdWarning] := '';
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

