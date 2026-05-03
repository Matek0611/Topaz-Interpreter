{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit TopazPkg;

{$warn 5023 off : no warning about unused units}
interface

uses
  Topaz.SourceUtils, Topaz.Lexer, Topaz.FastContainers, 
  Topaz.Parser.Statements, Topaz.Parser.Common, Topaz.Parser.Expressions, 
  Topaz.ErrorCodes, Topaz.Externals.Calls, Topaz.Externals.Libraries, 
  Topaz.Regex, Topaz.ByteCode.Interpreter, Topaz.ByteCode.Natives, 
  Topaz.ByteCode.Emitter, Topaz.Packages, Topaz.ByteCode.GC, 
  Topaz.ByteCode.Operators, Topaz.NativesAPI, Topaz.JIT, Topaz.CUI, 
  Topaz.ByteCode.Types, Topaz.GPU, Topaz.UI, Topaz.Threading, 
  Topaz.UniversalAssembly, Topaz.TUI, Topaz.LSP, Topaz.Structure, 
  LazarusPackageIntf;

implementation

procedure Register;
begin
end;

initialization
  RegisterPackage('TopazPkg', @Register);
end.
