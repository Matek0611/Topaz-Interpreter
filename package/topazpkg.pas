{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit TopazPkg;

{$warn 5023 off : no warning about unused units}
interface

uses
  Topaz.SourceUtils, Topaz.Lexer, Topaz.ErrorCodes, Topaz.FastContainers, 
  Topaz.Parser.Statements, Topaz.Parser.Common, Topaz.Parser.Expressions, 
  Topaz.Externals.Calls, Topaz.Externals.Libraries, Topaz.Regex, 
  Topaz.ByteCode.Interpreter, Topaz.ByteCode.Natives, Topaz.ByteCode.Emitter, 
  Topaz.ByteCode.GC, Topaz.ByteCode.Operators, Topaz.ByteCode.Types, 
  Topaz.NativesAPI, Topaz.Packages, Topaz.GPU, Topaz.UI, Topaz.JIT, 
  Topaz.Threading, Topaz.UniversalAssembly, Topaz.TUI, Topaz.LSP, 
  Topaz.Structure, Topaz.Dialogs, Topaz.ErrorMessages, Topaz.Translations, 
  LazarusPackageIntf;

implementation

procedure Register;
begin
end;

initialization
  RegisterPackage('TopazPkg', @Register);
end.
