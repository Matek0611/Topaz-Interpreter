{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Code Analyzer
}

unit Topaz.CodeAnalyzer;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.Interpreter, Topaz.FastContainers, Topaz.SourceUtils,
  Topaz.Parser.Common;

type

  { TTopazDocComment }

  TTopazDocComment = packed record
  public
    Author: TTopazSourceStringArray;
    See: TTopazSourceStringArray;
    Since: TTopazSourceStringArray;
    Version: TTopazSourceString;
    Directives: TTopazSourceStringArray;
    Param: TTopazSourceStringArray;
    Returns: TTopazSourceString;
    Raises: TTopazSourceStringArray;

    Description: TTopazSourceString;
  public
    class function Generate(AStmt: TTopazStatement): TTopazDocComment; static;
    function GetHtmlSource: TTopazSourceString;
  end;

  { TTopazDocNode }

  TTopazDocNode = packed class
  private
    FStatement: TTopazStatement;

    function GetDocComment: TTopazDocComment;
  public
    property Statement: TTopazStatement read FStatement;
    property DocComment: TTopazDocComment read GetDocComment;
  end;

implementation

{ TTopazDocComment }

class function TTopazDocComment.Generate(AStmt: TTopazStatement
  ): TTopazDocComment;
begin
  Result := Default(TTopazDocComment);
  if not Assigned(AStmt) then exit;


end;

function TTopazDocComment.GetHtmlSource: TTopazSourceString;
begin
  Result := '';


end;

{ TTopazDocNode }

function TTopazDocNode.GetDocComment: TTopazDocComment;
begin
  Result := TTopazDocComment.Generate(FStatement);
end;

end.

