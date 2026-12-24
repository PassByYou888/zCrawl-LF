unit Crawl.Facade;
{ ============================================================================
  Crawl.Facade - the smallest entry point for Pascal callers of zCrawl-LF.

      F := TCrawlFacade.Create(ExeDir, CRAWL_DEFAULT_ENDPOINT, True);
      try
        if not F.EnsureService then Halt(1);
        R := F.Fetch('https://quotes.toscrape.com/');
        if R.Ok then WriteLn(R.Title, ' ', R.HtmlBytes);
      finally
        F.Free;
      end;

  EnsureService probes the endpoint, attaches to a running service or starts
  crawl_lf_service.py from the repository root (config/service.json).
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings,
  Crawl.Types, Crawl.Json, Crawl.Protocol, Crawl.Client, Crawl.Service.Manager;

type
  TCrawlFacade = class(TCore_Object)
  private
    FBaseDir: string;
    FEndpoint: string;
    FAutoStart: Boolean;
    FClient: TCrawlClient;
    FManager: TCRAWLServiceManager;
    FLastMessage: TPascalString;
    FServiceEnsured: Boolean;
    function GetLastMessage: TPascalString;
  public
    constructor Create(const BaseDir: string = ''; const Endpoint: string = CRAWL_DEFAULT_ENDPOINT;
      AutoStart: Boolean = True);
    destructor Destroy; override;

    function EnsureService: Boolean;
    function ServiceAlive: Boolean;
    function Info: TCRAWLServiceInfo;
    function Health: TCRAWLHealth;
    function Fetch(const Url: string; SaveBlob: Boolean = False): TCRAWLFetchResult;
    function Extract(const ParamsJson: TPascalString): TCRAWLExtractResult;
    function ExtractUrl(const Url: string; const RulesJson: TPascalString;
      MaxPages: Integer = 1; SaveBlob: Boolean = False): TCRAWLExtractResult;
    function Links(const ParamsJson: TPascalString): TCRAWLLinksResult;
    function LinksUrl(const Url: string; Pattern: string = ''; MaxPages: Integer = 1): TCRAWLLinksResult;
    function StopService: Boolean;

    property Endpoint: string read FEndpoint;
    property Client: TCrawlClient read FClient;
    property Manager: TCRAWLServiceManager read FManager;
    property LastMessage: TPascalString read GetLastMessage;
  end;

implementation

constructor TCrawlFacade.Create(const BaseDir, Endpoint: string; AutoStart: Boolean);
begin
  inherited Create;
  if BaseDir <> '' then
    FBaseDir := BaseDir
  else
    FBaseDir := CRAWLExeDir;
  FEndpoint := Endpoint;
  FAutoStart := AutoStart;
  FLastMessage := '';
  FServiceEnsured := False;
  FClient := TCrawlClient.Create(FEndpoint, CRAWL_SERVICE_APP_NAME);
  FManager := nil;
end;

destructor TCrawlFacade.Destroy;
begin
  if FClient <> nil then
    DisposeObject(FClient);
  if FManager <> nil then
    DisposeObject(FManager);
  inherited Destroy;
end;

function TCrawlFacade.GetLastMessage: TPascalString;
begin
  if FLastMessage <> '' then
    Result := FLastMessage
  else if FClient <> nil then
    Result := FClient.LastError
  else
    Result := '';
end;

function TCrawlFacade.ServiceAlive: Boolean;
begin
  Result := (FClient <> nil) and FClient.ServicePresent(1500);
end;

function TCrawlFacade.EnsureService: Boolean;
var
  cfg: TCRAWLServiceConfig;
  msg: TPascalString;
begin
  if FServiceEnsured then
    Exit(True);
  if ServiceAlive then
    begin
      FServiceEnsured := True;
      FLastMessage := 'zCrawl-LF service already running at ' + FEndpoint;
      Exit(True);
    end;
  if not FAutoStart then
    begin
      FLastMessage := 'zCrawl-LF service is not answering at ' + FEndpoint + ' (auto-start disabled)';
      Exit(False);
    end;
  cfg := CRAWLDefaultServiceConfig(FBaseDir, FEndpoint, '');
  FManager := TCRAWLServiceManager.Create(cfg);
  if not FManager.EnsureRunning(msg) then
    begin
      FLastMessage := msg;
      Exit(False);
    end;
  FLastMessage := msg;
  FServiceEnsured := True;
  Result := True;
end;

function TCrawlFacade.Info: TCRAWLServiceInfo;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Info(CRAWL_TIMEOUT_INFO_MS);
end;

function TCrawlFacade.Health: TCRAWLHealth;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Health(CRAWL_TIMEOUT_INFO_MS);
end;

function TCrawlFacade.Fetch(const Url: string; SaveBlob: Boolean): TCRAWLFetchResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Fetch(Url, SaveBlob, CRAWL_TIMEOUT_FETCH_MS);
end;

function TCrawlFacade.Extract(const ParamsJson: TPascalString): TCRAWLExtractResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Extract(ParamsJson, CRAWL_TIMEOUT_EXTRACT_MS);
end;

function TCrawlFacade.ExtractUrl(const Url: string; const RulesJson: TPascalString;
  MaxPages: Integer; SaveBlob: Boolean): TCRAWLExtractResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.ExtractUrl(Url, RulesJson, MaxPages, SaveBlob, CRAWL_TIMEOUT_EXTRACT_MS);
end;

function TCrawlFacade.Links(const ParamsJson: TPascalString): TCRAWLLinksResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Links(ParamsJson, CRAWL_TIMEOUT_EXTRACT_MS);
end;

function TCrawlFacade.LinksUrl(const Url: string; Pattern: string; MaxPages: Integer): TCRAWLLinksResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.LinksUrl(Url, Pattern, MaxPages, CRAWL_TIMEOUT_EXTRACT_MS);
end;

function TCrawlFacade.StopService: Boolean;
begin
  Result := False;
  if FManager <> nil then
    Result := FManager.StopService(15000)
  else if FClient <> nil then
    Result := FClient.Shutdown;
end;

end.