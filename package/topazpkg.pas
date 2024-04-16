{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit TopazPkg;

{$warn 5023 off : no warning about unused units}
interface

uses
  Topaz.SourceUtils, Topaz.Lexer, Topaz.FastContainers, 
  Topaz.Parser.Statements, Topaz.Parser.Common, Topaz.Parser.Expressions, 
  Topaz.Interpreter, Topaz.ErrorCodes, Topaz.ExternalCalls, 
  Topaz.NativeElements, Topaz.TopazAssembly, Topaz.Console, 
  Topaz.CodeAnalyzer, Topaz.Regex, Topaz.ByteCode.Interpreter, 
  LazarusPackageIntf;

implementation

procedure Register;
begin
end;

initialization
  RegisterPackage('TopazPkg', @Register);
end.
