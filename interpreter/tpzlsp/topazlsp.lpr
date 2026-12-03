program topazlsp;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes, SysUtils, CustApp,
  Topaz.LSP, Topaz.NativesAPI;

type

  { TTopazLSP }

  TTopazLSP = class(TCustomApplication)
  private
    Server: TTopazLSPServer;
  protected
    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;
    procedure WriteHelp; virtual;
  end;

{ TTopazLSP }

procedure TTopazLSP.DoRun;
begin
  if HasOption('h', 'help') then begin
    WriteHelp;
    Terminate;
    exit;
  end;

  Server.Run;
  ExitCode := Server.ExitCode;
  Terminate;
end;

constructor TTopazLSP.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  StopOnException := True;
  Server := TTopazLSPServer.Create;
end;

destructor TTopazLSP.Destroy;
begin
  Server.Free;

  inherited Destroy;
end;

procedure TTopazLSP.WriteHelp;
begin
  writeln('Usage: ', ExeName, ' -h');
end;

var
  Application: TTopazLSP;

{$R *.res}

begin
  Application := TTopazLSP.Create(nil);
  Application.Title := 'Topaz LSP';
  Application.Run;
  Application.Free;
end.

