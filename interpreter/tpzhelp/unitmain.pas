unit unitmain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, MarkdownProcessor,
  LazStringUtils, LazFileUtils, LazUTF8, Ipfilebroker, IpHtml, IpUtils, IpMsg;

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
  private
    FOldURL: string;
  public
    MainHtmlProvider: TMainHtmlDataProvider;

    procedure LoadNotFound(const AName: String);
    procedure LoadError(const AMessage: String);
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
  LoadMainPage;

  MainHtmlProvider := TMainHtmlDataProvider.Create(self);
  with MainHtmlProvider do begin
    Name := 'MainHtmlProvider';
    OnCanHandle := @MainHtmlDataProviderCanHandle;
    OnGetHtml := @MainHtmlDataProviderGetHtml;
    OnGetImage := @MainHtmlDataProviderGetImage;
    OnCheckURL := @MainHtmlDataProviderCheckURL;
    OnLeave := @MainHtmlDataProviderLeave;
    OnReportReference := @MainHtmlDataProviderReportReference;
  end;
  MainHtmlPanel.DataProvider := MainHtmlProvider;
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
  Content := GetLocalContent(FN);

  if PosI('IMAGE/', Content) > 0 then begin
    try
      Picture := TPicture.Create;
      Picture.LoadFromFile(FN);
    except
      on EInvalidGraphic do begin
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

procedure TMainForm.LoadNotFound(const AName: String);
begin
  LoadError('File "' + AName + '" not found.');
end;

procedure TMainForm.LoadError(const AMessage: String);
begin
  MainHtmlPanel.SetHtmlFromStr(GetTemplate.Format(['<h1>Error</h1><p>' + AMessage + '</p>']));
end;

procedure TMainForm.LoadMainPage;
var
  s, ss: TStringStream;
  iph: TIpHtml;
begin
  s := TStringStream.Create();
  try
    s.LoadFromFile(DocsPath + 'Syntax.md');

    iph := TIpHtml.Create;
    MainHtmlPanel.SetHtml(iph);

    ss := TStringStream.Create(GetHTMLFromMD(s.DataString));
    try
      iph.LoadFromStream(ss);
    finally
      ss.Free;
    end;
  finally
    s.Free;
  end;
end;

function TMainForm.GetHTMLFromMD(AMarkdown: String): String;
var
  mdp: TMarkdownProcessor;
begin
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
  Result := HTML_TEMPLATE.Format([DocsPath + 'topaz.docs.styles.css', '%s']);
end;

initialization
  DocsPath := Application.Location + 'docs' + DirectorySeparator;

end.

