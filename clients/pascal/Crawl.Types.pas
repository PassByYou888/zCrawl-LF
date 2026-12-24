unit Crawl.Types;
{ ============================================================================
  Crawl.Types - value types shared by every unit of the zCrawl-LF Pascal
  interface (App "Crawl", endpoint ipc:crawl, protocol v1, Scrapy backend).

  Nothing here knows about LingoFuse, JSON or a GUI, so the unit compiles
  unchanged under Delphi and FPC/Lazarus.
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings;

const
  CRAWL_DEFAULT_ENDPOINT   = 'ipc:crawl';
  CRAWL_SERVICE_APP_NAME   = 'Crawl';
  CRAWL_PROTOCOL_VERSION   = 1;
  CRAWL_SERVICE_VERSION    = '0.1.0';

  CRAWL_API_INFO     = 'crawl.info';
  CRAWL_API_HEALTH   = 'crawl.health';
  CRAWL_API_PING     = 'crawl.ping';
  CRAWL_API_FETCH    = 'crawl.fetch';
  CRAWL_API_EXTRACT  = 'crawl.extract';
  CRAWL_API_LINKS    = 'crawl.links';
  CRAWL_API_BYE      = 'crawl.bye';
  CRAWL_API_SHUTDOWN = 'crawl.shutdown';

  CRAWL_TIMEOUT_FAST_MS    = 15000;
  CRAWL_TIMEOUT_INFO_MS    = 15000;
  CRAWL_TIMEOUT_FETCH_MS   = 90000;
  CRAWL_TIMEOUT_EXTRACT_MS = 180000;
  CRAWL_TIMEOUT_STARTUP_MS = 60000;

  CRAWL_EXIT_NOT_READY = 3;

type
  TCRAWLBlobRef = record
    Present: Boolean;
    Path: TPascalString;
    Name: TPascalString;
    Mime: TPascalString;
    Sha256: TPascalString;
    Size: Int64;
    function Summary: TPascalString;
  end;

  TCRAWLServiceInfo = record
    Ok: Boolean;
    Service: TPascalString;
    Version: TPascalString;
    App: TPascalString;
    Endpoint: TPascalString;
    Backend: TPascalString;
    BackendVersion: TPascalString;
    Python: TPascalString;
    SpoolDir: TPascalString;
    MaxParallel: Integer;
    Clients: Integer;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TCRAWLHealth = record
    Ok: Boolean;
    Status: TPascalString;
    BackendReady: Boolean;
    ActiveJobs: Integer;
    JobsTotal: Integer;
    JobsOk: Integer;
    JobsFailed: Integer;
    UptimeS: Double;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TCRAWLBoolResult = record
    Ok: Boolean;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
  end;

  TCRAWLFetchResult = record
    Ok: Boolean;
    Url: TPascalString;
    Status: Integer;
    Title: TPascalString;
    Html: TPascalString;
    HtmlBytes: Integer;
    LinksCount: Integer;
    ContentType: TPascalString;
    Blob: TCRAWLBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TCRAWLExtractResult = record
    Ok: Boolean;
    ItemsJson: TPascalString;   { JSON array text; empty when save_blob=true }
    ItemsCount: Integer;
    PagesCrawled: Integer;
    Blob: TCRAWLBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TCRAWLLinksResult = record
    Ok: Boolean;
    LinksJson: TPascalString;   { JSON array text; empty when save_blob=true }
    LinksCount: Integer;
    PagesCrawled: Integer;
    Blob: TCRAWLBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

implementation

function TCRAWLBlobRef.Summary: TPascalString;
begin
  if not Present then
    Exit('(no blob)');
  Result := 'blob ' + Name + '  ' + IntToStr(Size) + ' bytes  sha256=' + Copy(Sha256.Text, 1, 12) + '...';
end;

function TCRAWLServiceInfo.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'INFO FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'zCrawl-LF ' + Version + '  app=' + App + '  backend=' + Backend + ' ' + BackendVersion +
    '  endpoint=' + Endpoint + '  max_parallel=' + IntToStr(MaxParallel);
end;

function TCRAWLHealth.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'HEALTH FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'status=' + Status + ' backend_ready=' + BoolToStr(BackendReady, True) +
    ' active=' + IntToStr(ActiveJobs) + ' jobs=' + IntToStr(JobsTotal) +
    ' ok=' + IntToStr(JobsOk) + ' failed=' + IntToStr(JobsFailed) +
    ' uptime=' + FormatFloat('0.0', UptimeS) + 's';
end;

function TCRAWLFetchResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'FETCH FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  if Blob.Present then
    Result := 'HTTP ' + IntToStr(Status) + ' "' + Title + '"  ' + Blob.Summary +
      '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)'
  else
    Result := 'HTTP ' + IntToStr(Status) + ' "' + Title + '"  html=' + IntToStr(HtmlBytes) +
      ' bytes  links=' + IntToStr(LinksCount) +
      '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
end;

function TCRAWLExtractResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'EXTRACT FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'items=' + IntToStr(ItemsCount) + '  pages=' + IntToStr(PagesCrawled) +
    '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
  if Blob.Present then
    Result := Result + '  ' + Blob.Summary;
end;

function TCRAWLLinksResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'LINKS FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'links=' + IntToStr(LinksCount) + '  pages=' + IntToStr(PagesCrawled) +
    '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
  if Blob.Present then
    Result := Result + '  ' + Blob.Summary;
end;

end.