unit unitmain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, MarkdownProcessor,
  LazStringUtils, LazFileUtils, LazUTF8, Ipfilebroker, IpHtml, IpUtils, IpMsg,
  StrUtils, Clipbrd;

type

  { TMainHtmlDataProvider }

  TMainHtmlDataProvider = class(TIpHtmlDataProvider)
  protected
    function DoGetStream(const URL: string): TStream; override;
  public

  end;

  { TMainForm }

  TMainForm = class(TForm)
    MainHtmlPanel: TIpHtmlPanel;
    procedure FormCreate(Sender: TObject);
    function MainHtmlDataProviderCanHandle(Sender: TObject; const URL: string
      ): Boolean;
    procedure MainHtmlDataProviderCheckURL(Sender: TObject; const URL: string;
      var Available: Boolean; var ContentType: string);
    procedure MainHtmlDataProviderGetHtml(Sender: TObject; const URL: string;
      const PostData: TIpFormDataEntity; var Stream: TStream);
    procedure MainHtmlDataProviderGetImage(Sender: TIpHtmlNode;
      const URL: string; var Picture: TPicture);
    procedure MainHtmlDataProviderLeave(Sender: TIpHtml);
    procedure MainHtmlDataProviderReportReference(Sender: TObject; const URL: string);
    procedure MainHtmlPanelHotClick(Sender: TObject);
  private
    FOldURL, FURL: string;
    FDarkMode: Boolean;
  public
    MainHtmlProvider: TMainHtmlDataProvider;

    procedure LoadNotFound(const AName: String);
    procedure LoadError(const AMessage: String);
    procedure LoadURL(AURL: String);
    procedure LoadMainPage;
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
end;

{ TMainHtmlDataProvider }

function TMainHtmlDataProvider.DoGetStream(const URL: string): TStream;
var
  ms: TMemoryStream;
begin
  Result := nil;

  if FileExistsUTF8(URL) then begin
    ms := TMemoryStream.Create;

    try
      ms.LoadFromFile(URL);
      ms.Position := 0;
    except
      ms.Free;
    end;

    Result := ms;
  end;
end;

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FDarkMode := false;
  FURL := DocsPath;

  MainHtmlProvider := TMainHtmlDataProvider.Create(self);
  with MainHtmlProvider do begin
    Name := 'MainHtmlProvider';
    HandledProtocols.Add('FILE');
    OnCanHandle := @MainHtmlDataProviderCanHandle;
    OnGetHtml := @MainHtmlDataProviderGetHtml;
    OnGetImage := @MainHtmlDataProviderGetImage;
    OnCheckURL := @MainHtmlDataProviderCheckURL;
    OnLeave := @MainHtmlDataProviderLeave;
    OnReportReference := @MainHtmlDataProviderReportReference;
  end;
  MainHtmlPanel.DataProvider := MainHtmlProvider;

  LoadMainPage;
end;

function TMainForm.MainHtmlDataProviderCanHandle(Sender: TObject;
  const URL: string): Boolean;
var
  FileAddrRec: TIpAddrRec;
  ContentType, FN: String;
begin
  Initialize(FileAddrRec);

  FN := BuildURL(FOldURL, URL);
  IpParseURL(FN, FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);
  ContentType := GetLocalContent(FN);
  Result := FileExistsUTF8(FN) and ((PosI('TEXT/MD', ContentType) > 0) or (PosI('IMAGE/', ContentType) > 0) or (PosI('TEXT/HTML', ContentType) > 0) or (PosI('TEXT/CSS', ContentType) > 0));

  Finalize(FileAddrRec);
end;

procedure TMainForm.MainHtmlDataProviderCheckURL(Sender: TObject;
  const URL: string; var Available: Boolean; var ContentType: string);
var
  FileAddrRec: TIpAddrRec;
  FN: String;
begin
  Initialize(FileAddrRec);
  IpParseURL(URL, FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);
  Available := FileExistsUTF8(FN);
  ContentType := GetLocalContent(FN);
  Finalize(FileAddrRec);
end;

procedure TMainForm.MainHtmlDataProviderGetHtml(Sender: TObject;
  const URL: string; const PostData: TIpFormDataEntity; var Stream: TStream);
var
  FileAddrRec: TIpAddrRec;
  FN: String;
  CodeStream: TStringStream;
begin
  Initialize(FileAddrRec);
  IpParseURL(URL, FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);

  CodeStream := TStringStream.Create();
  try
    CodeStream.LoadFromFile(UTF8ToSys(FN));
    Stream := TStringStream.Create(GetHTMLFromMD(CodeStream.DataString));
  finally
    CodeStream.Free;
  end;

  FOldURL := URL;
  Finalize(FileAddrRec);
end;

procedure TMainForm.MainHtmlDataProviderGetImage(Sender: TIpHtmlNode;
  const URL: string; var Picture: TPicture);
var
  FileAddrRec: TIpAddrRec;
  Content, FN: string;
begin
  Initialize(FileAddrRec);
  Picture := nil;
  IpParseURL(URL, FileAddrRec);
  FN := NetToDosPath(FileAddrRec.Path);
  FN := CombinePaths(DocsPath, FN);
  Content := GetLocalContent(FN);

  if PosI('IMAGE/', Content) > 0 then begin
    try
      Picture := TPicture.Create;
      Picture.LoadFromFile(FN);
    except
      if Assigned(Picture) then begin
        Picture.Free;
        Picture := nil;
      end;
    end;
  end;

  Finalize(FileAddrRec);
end;

procedure TMainForm.MainHtmlDataProviderLeave(Sender: TIpHtml);
begin

end;

procedure TMainForm.MainHtmlDataProviderReportReference(Sender: TObject;
  const URL: string);
begin

end;

procedure TMainForm.MainHtmlPanelHotClick(Sender: TObject);
var
  ref, url: String;
begin
  if MainHtmlPanel.HotNode is TIpHtmlNodeA then begin
    ref := TIpHtmlNodeA(MainHtmlPanel.HotNode).HRef;
    url := CombinePaths(FURL, ref);

    if not FileExists(url) then
      LoadNotFound(ref)
    else begin
      LoadURL(url);
      FURL := ExtractFilePath(url);
    end;
  end;
end;

procedure TMainForm.LoadNotFound(const AName: String);
begin
  LoadError('File "' + AName + '" not found.');
end;

procedure TMainForm.LoadError(const AMessage: String);
begin
  MainHtmlPanel.SetHtmlFromStr(GetTemplate.Format(['<div style="font-family: ''Segoe UI'', ''Open Sans'', Arial, sans-serif;"><h1>Error</h1><p>' + AMessage + '</p><br><p><a href="' + DocsPath + 'README.md' + '" title="Go to the home page">&lt; Home Page &gt;</a></p></div>']));
end;

procedure TMainForm.LoadURL(AURL: String);
var
  s, ss: TStringStream;
  iph: TIpHtml;
begin
  s := TStringStream.Create();
  try
    s.LoadFromFile(AURL);

    iph := TIpHtml.Create;
    MainHtmlPanel.SetHtml(iph);

    ss := TStringStream.Create(GetHTMLFromMD(s.DataString));
    //ShowMessage(GetHTMLFromMD(s.DataString));
    try
      iph.LoadFromStream(ss);
    finally
      ss.Free;
    end;
  finally
    s.Free;
  end;
end;

procedure TMainForm.LoadMainPage;
begin
  LoadURL(DocsPath + 'README.md');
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
    * Line 3649: b.Append('<table border="1" cellspacing="0">'#10);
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

end.

