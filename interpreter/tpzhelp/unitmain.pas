unit unitmain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, MarkdownProcessor,
  LazStringUtils, LazFileUtils, LazUTF8, HtmlView, HtmlGlobals, StrUtils,
  Clipbrd, ActnList, ExtCtrls, ComCtrls, IpUtils, LMessages, Math;

type

  { TMainForm }

  TMainForm = class(TForm)
    acRefresh: TAction;
    acColorMode: TAction;
    acCopy: TAction;
    acCopyHTML: TAction;
    MainActionList: TActionList;
    MainToolBar: TToolBar;
    ToolButton1: TToolButton;
    ToolButton2: TToolButton;
    procedure acColorModeExecute(Sender: TObject);
    procedure acColorModeUpdate(Sender: TObject);
    procedure acCopyExecute(Sender: TObject);
    procedure acCopyHTMLExecute(Sender: TObject);
    procedure acRefreshExecute(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure MainToolBarPaint(Sender: TObject);
    procedure MainToolBarPaintButton(Sender: TToolButton; State: integer);
  private
    FDarkMode: Boolean;
    FViewer: THtmlViewer;
    FStream: TMemoryStream;
    FURL: ThtString;
    FLastURL: ThtString;

    procedure AddSystemMenus;
    procedure FrameViewerImageRequest(Sender: TObject; const SRC: ThtString;
      var Stream: TStream);
    procedure FrameViewerHotSpotClick(Sender: TObject; const SRC: ThtString;
      var Handled: Boolean);
  protected
    procedure WndProc(var TheMessage: TLMessage); override;
  public
    procedure LoadNotFound(const AName: String);
    procedure LoadError(const AMessage: String);
    procedure LoadURL(AURL: String);
    procedure LoadMainPage;
    procedure LoadHelpPage(AURL: String);
    function GetHTMLFromMD(AMarkdown: String): String;
    function GetTemplate: String;
  end;

var
  MainForm: TMainForm;
  DocsPath: String;

const
  HTML_TEMPLATE = '<html>' +
    '<head> <meta charset="utf-8"> <link rel="stylesheet" href="%s" type="text/css"> </head>' +
    '<body> %s </body>' +
    '</html>';

implementation

{$IFDEF WINDOWS}
uses windows, DwmApi, Themes, UxTheme;
{$ENDIF}

{$R *.lfm}

function SCharIs(const S: String; Index: Integer; const Chars: TSysCharSet): Boolean; overload;
begin
  Result := (Index <= Length(s)) and CharInSet(S[index], Chars);
end;

function IsPathAbsolute(const Path: string): boolean;
begin
  Result := {$ifdef UNIX} SCharIs(Path, 1, [PathDelim]) {$endif}
            {$ifdef MSWINDOWS} SCharIs(Path, 2, [DriveDelim]) {$endif};
end;

function IsPathAbsoluteOnDrive(const Path: string): boolean;
begin
  Result := IsPathAbsolute(Path)
    {$ifdef MSWINDOWS} or SCharIs(Path, 1, AllowDirectorySeparators) {$endif}
end;

function CombinePaths(BasePath, RelPath: string): string;
begin
  if IsPathAbsolute(RelPath) then
    result := RelPath else
  {$ifdef MSWINDOWS}
  if IsPathAbsoluteOnDrive(RelPath) then
    result := BasePath[1] +DriveDelim +RelPath else
  {$endif}
  begin
    repeat
      if (Copy(RelPath, 1, 2) = './')
        {$ifdef MSWINDOWS} or (Copy(RelPath, 1, 2) = '.\') {$endif} then
        RelPath := Copy(RelPath, 3) else
      if (Copy(RelPath, 1, 3) = '../')
        {$ifdef MSWINDOWS} or (Copy(RelPath, 1, 3) = '..\') {$endif} then
      begin
        BasePath := ExtractFileDir(ExcludeTrailingPathDelimiter(BasePath));
        RelPath := Copy(RelPath, 4);
      end else
        Break;
    until false;

    result := IncludeTrailingPathDelimiter(BasePath) + RelPath;
  end;

  Result := Result.Replace('\', PathDelim).Replace('/', PathDelim);
end;

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  AddSystemMenus;

  FDarkMode := false;

  FStream := TMemoryStream.Create;
  FURL := DocsPath;
  FLastURL := '';

  FViewer := THtmlViewer.Create(self);
  FViewer.Parent := self;
  FViewer.Align := alClient;
  FViewer.OnImageRequest := @FrameViewerImageRequest;
  FViewer.OnHotSpotClick := @FrameViewerHotSpotClick;

  LoadMainPage;
end;

procedure TMainForm.acRefreshExecute(Sender: TObject);
begin
  LoadHelpPage(FLastURL);
end;

procedure TMainForm.acColorModeUpdate(Sender: TObject);
begin
  acColorMode.Checked := FDarkMode;
end;

procedure TMainForm.acCopyExecute(Sender: TObject);
begin
  if FViewer.SelText <> '' then
    CopyToClipBoardAsText(FViewer.SelText);
end;

procedure TMainForm.acCopyHTMLExecute(Sender: TObject);
begin
  if FViewer.SelHtml <> '' then
    CopyToClipBoardAsHtml(FViewer.SelHtml);
end;

procedure TMainForm.acColorModeExecute(Sender: TObject);
begin
  FDarkMode := not FDarkMode;

  {$IFDEF WINDOWS}
  if FDarkMode then begin
    SetWindowTheme(FViewer.VScrollBar.Handle, 'DarkMode_Explorer', nil);
    SetWindowTheme(FViewer.HScrollBar.Handle, 'DarkMode_Explorer', nil);
  end else begin
    SetWindowTheme(FViewer.VScrollBar.Handle, 'Explorer', nil);
    SetWindowTheme(FViewer.HScrollBar.Handle, 'Explorer', nil);
  end;

  CheckMenuItem(GetSystemMenu(Handle, false), 1001, IfThen(FDarkMode, MFS_CHECKED, MFS_DEFAULT));
  {$ENDIF}

  acRefresh.Execute;

  MainToolBar.Font.Color := specialize IfThen<TColor>(FDarkMode, clWhite, clBlack);
  MainToolBar.Repaint;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FStream.Free;
end;

procedure TMainForm.MainToolBarPaint(Sender: TObject);
begin
  if FDarkMode then
    MainToolBar.Canvas.Brush.Color := $17110d
  else
    MainToolBar.Canvas.Brush.Color := clWhite;

  MainToolBar.Canvas.FillRect(MainToolBar.ClientRect);
end;

procedure TMainForm.MainToolBarPaintButton(Sender: TToolButton; State: integer);
begin

end;

procedure TMainForm.AddSystemMenus;
{$IFDEF WINDOWS}
var
  item: TMenuItemInfo;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  ZeroMemory(@item, SizeOf(item));
  with item do
  begin
    cbSize := SizeOf(MenuItemInfo);
    fMask := MIIM_STRING or MIIM_ID;
    fType := MFT_STRING;
    wID := 1000;
    dwTypeData := PChar(acRefresh.Caption);
    cch := Length(acRefresh.Caption);
  end;
  InsertMenuItem(GetSystemMenu(Handle, false), 0, true, item);

  ZeroMemory(@item, SizeOf(item));
  with item do
  begin
    cbSize := SizeOf(MenuItemInfo);
    fMask := MIIM_STRING or MIIM_ID or MIIM_STATE;
    fType := MFT_STRING;
    wID := 1001;
    dwTypeData := PChar(acColorMode.Caption);
    cch := Length(acRefresh.Caption);
    fState := fState or MFS_DEFAULT;
  end;
  InsertMenuItem(GetSystemMenu(Handle, false), 1, true, item);

  ZeroMemory(@item, SizeOf(item));
  with item do
  begin
    cbSize := SizeOf(MenuItemInfo);
    fMask := MIIM_FTYPE or MIIM_ID;
    fType := MFT_SEPARATOR;
    wID := 1002;
  end;
  InsertMenuItem(GetSystemMenu(Handle, false), 2, true, item);
  {$ENDIF}
end;

procedure TMainForm.FrameViewerImageRequest(Sender: TObject;
  const SRC: ThtString; var Stream: TStream);
var
  FN: String;
  FileAddrRec: TIpAddrRec;
begin
  FileAddrRec := Default(TIpAddrRec);
  IpParseURL(String(SRC), FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);
  FN := CombinePaths(FURL, FN);

  FStream.LoadFromFile(FN);
  Stream := FStream;
end;

procedure TMainForm.FrameViewerHotSpotClick(Sender: TObject;
  const SRC: ThtString; var Handled: Boolean);
var
  FN: String;
  FileAddrRec: TIpAddrRec;
begin
  Handled := true;

  FileAddrRec := Default(TIpAddrRec);
  IpParseURL(String(SRC), FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);
  FN := CombinePaths(FURL, FN);
  FURL := ExtractFilePath(FN);

  LoadHelpPage(FN);
end;

procedure TMainForm.WndProc(var TheMessage: TLMessage);
begin
  case TheMessage.msg of
    LM_SYSCOMMAND: begin
      case TheMessage.wParamlo of
        1000: acRefresh.Execute();
        1001: acColorMode.Execute();
      end;
    end;
    else inherited WndProc(TheMessage);
  end;
end;

procedure TMainForm.LoadNotFound(const AName: String);
begin
  FURL := DocsPath;
  LoadError('File "' + AName + '" not found.');
end;

procedure TMainForm.LoadError(const AMessage: String);
begin
  FURL := DocsPath;
  FViewer.LoadFromString(GetTemplate.Format(['<div style="font-family: ''Segoe UI'', ''Open Sans'', Arial, sans-serif;"><h1>Error</h1><p>' + AMessage + '</p><br><p><a href="' + DocsPath + 'README.md' + '" title="Go to the home page">&lt; Home Page &gt;</a></p></div>']));
end;

procedure TMainForm.LoadURL(AURL: String);
var
  s, ss: TStringStream;
begin
  s := TStringStream.Create();
  try
    s.LoadFromFile(AURL);

    ss := TStringStream.Create(GetHTMLFromMD(s.DataString));
    try
      FViewer.LoadFromStream(ss, '');
      FLastURL := AURL;
      FURL := ExtractFilePath(AURL);
    finally
      ss.Free;
    end;
  finally
    s.Free;
  end;
end;

procedure TMainForm.LoadMainPage;
begin
  FURL := DocsPath;
  LoadURL(DocsPath + 'README.md');
end;

procedure TMainForm.LoadHelpPage(AURL: String);
begin
  try
    LoadURL(AURL);
  except
    on e: Exception do LoadError(e.Message);
  end;
end;

function TMainForm.GetHTMLFromMD(AMarkdown: String): String;
var
  mdp: TMarkdownProcessor;
begin
  {
    Markdown Processor Changes (HTML Tags, Better Code Preview):

    * Line 1041: b.Append('<table width="100%" border="0" cellspacing="0" cellpadding="10" class="verbatim language-'+lang+'"><tbody><td class="code"><pre>')
    * Line 1043: b.Append('<table width="100%" border="0" cellspacing="0" cellpadding="10" class="verbatim"><tbody><td class="code"><pre>');
    * Line 1049: b.Append('</pre></td></tbody></table>');
    * Line 2711: nodes.addText(lexer.location, '<'); //&lt;
    * Line 3270: nodes.addText(lexer.location, {htmlEscape}(lexer.grab(cmCode)))
    * Line 3275: '>', '"' : nodes.addText(lexer.location, {htmlEscape}(lexer.grab(cmText)));
    * Line 3649: b.Append('<table cellspacing="0">'#10);
  }

  try
    mdp := TMarkdownProcessor.CreateDialect(mdCommonMark);
    try
      Result := mdp.process(AMarkdown);
      Result := GetTemplate.Format([Result]);
    finally
      mdp.Free;
    end;
  except
    on e: Exception do
      LoadError(e.ToString);
  end;
end;

function TMainForm.GetTemplate: String;
begin
  Result := HTML_TEMPLATE.Format([DocsPath + 'topaz.docs.' + IfThen(FDarkMode, 'dark', 'light') + '.css', '%s']);
end;

initialization
  DocsPath := Application.Location + 'docs' + DirectorySeparator;

  {$IFDEF WINDOWS}
  InitDwmLibrary;
  {$ENDIF}

end.

