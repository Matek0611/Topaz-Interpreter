'use strict';

const vscode = require('vscode');

const declaration =
  /^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|protected|static)\s+)*(?:(function|method|generator|constructor|destructor|operator)\s+([\w.]+|[^\s(]+)|(module|package)\s+([\w.]+)|([A-Za-z_]\w*)\s*=\s*(record|union|component|feature|enum|attribute|task)\b)/i;

const kinds = {
  function: vscode.SymbolKind.Function,
  generator: vscode.SymbolKind.Function,
  method: vscode.SymbolKind.Method,
  constructor: vscode.SymbolKind.Constructor,
  destructor: vscode.SymbolKind.Method,
  operator: vscode.SymbolKind.Operator,
  module: vscode.SymbolKind.Module,
  package: vscode.SymbolKind.Package,
  record: vscode.SymbolKind.Struct,
  union: vscode.SymbolKind.Struct,
  component: vscode.SymbolKind.Class,
  feature: vscode.SymbolKind.Interface,
  enum: vscode.SymbolKind.Enum,
  attribute: vscode.SymbolKind.Class,
  task: vscode.SymbolKind.Class,
};

function provideDocumentSymbols(document) {
  const result = [];
  for (let line = 0; line < document.lineCount; line++) {
    const text = document.lineAt(line).text;
    const match = declaration.exec(text);
    if (!match) continue;
    const name = match[2] || match[4] || match[5];
    const kind = (match[1] || match[3] || match[6]).toLowerCase();
    const whole = document.lineAt(line).range;
    const start = text.indexOf(name);
    result.push(new vscode.DocumentSymbol(name, '', kinds[kind], whole,
      new vscode.Range(line, start, line, start + name.length)));
  }
  return result;
}

module.exports = { provideDocumentSymbols };
