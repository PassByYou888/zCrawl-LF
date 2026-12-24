unit Crawl.Client;
{ ============================================================================
  Crawl.Client - the Pascal side of the zCrawl-LF web crawling service.

      Client := TCrawlClient.Create(CRAWL_DEFAULT_ENDPOINT, CRAWL_SERVICE_APP_NAME);
      try
        if Client.Connect then
          R := Client.Fetch('https://quotes.toscrape.com/');
      finally
        Client.Free;
      end;

  Transport is the same proven pattern as Caption.Client / TTS.Client: a
  process-wide ref-counted LingoFuse mesh, a serialising critical section and
  UTF-8 JSON text carried through string-bytes handles.
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes, SyncObjs,
  {$IFDEF MSWINDOWS}
  {$IFDEF FPC}Windows{$ELSE}Winapi.Windows{$ENDIF},
  {$ENDIF}
  Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json, Z.UnicodeMixedLib, Z.ListEngine,
  lingofuse_import, lingofuse_helper,
  Crawl.Types, Crawl.Json, Crawl.Protocol;

type
  TCrawlClient = class(TCore_Object)
  private
    FEndpoint: string;
    FServiceApp: string;
    FLock: TCritical;
    FConnected: Boolean;
    FPreparedAttempt: Boolean;
    FQuiet: Boolean;
    FWarm: Boolean;
    FSeq: Integer;
    FLastError: TPascalString;
    FLastRaw: TPascalString;
    FCallCount: Integer;
    FTimeoutCount: Integer;
    function NextSeq: Integer;
    function CallBytes(const Api: string; const ReqBytes: TBytes; TimeoutMs: UInt64): TPascalString;
  public
    constructor Create(const Endpoint: string = CRAWL_DEFAULT_ENDPOINT;
      const ServiceApp: string = CRAWL_SERVICE_APP_NAME);
    destructor Destroy; override;

    function Connect(SettleMs: Integer = 0): Boolean;
    procedure Sync;
    procedure Disconnect;
    function WaitForApi(const ApiName: string; TimeoutMs: Integer = 15000): Boolean;
    function ServicePresent(TimeoutMs: Integer = 800): Boolean;
    function Ping(TimeoutMs: UInt64 = CRAWL_TIMEOUT_INFO_MS): Boolean;

    function CallRaw(const Api: string; Request: TZ_JsonObject;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_FETCH_MS): TPascalString;
    function CallRawText(const Api: string; const RequestJson: TPascalString;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_FETCH_MS): TPascalString;
    function CallRawParams(const Api: string; const ParamsJson: TPascalString;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_FETCH_MS): TPascalString;

    function Info(TimeoutMs: UInt64 = CRAWL_TIMEOUT_INFO_MS): TCRAWLServiceInfo;
    function Health(TimeoutMs: UInt64 = CRAWL_TIMEOUT_INFO_MS): TCRAWLHealth;
    function Fetch(const Url: string; SaveBlob: Boolean = False;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_FETCH_MS): TCRAWLFetchResult;
    function Extract(const ParamsJson: TPascalString;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_EXTRACT_MS): TCRAWLExtractResult;
    function ExtractUrl(const Url: string; const RulesJson: TPascalString;
      MaxPages: Integer = 1; SaveBlob: Boolean = False;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_EXTRACT_MS): TCRAWLExtractResult;
    function Links(const ParamsJson: TPascalString;
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_EXTRACT_MS): TCRAWLLinksResult;
    function LinksUrl(const Url: string; Pattern: string = '';
      MaxPages: Integer = 1; TimeoutMs: UInt64 = CRAWL_TIMEOUT_EXTRACT_MS): TCRAWLLinksResult;
    function Bye(const Reason: string = 'client done';
      TimeoutMs: UInt64 = CRAWL_TIMEOUT_FAST_MS): Boolean;
    function Shutdown: Boolean;

    property Connected: Boolean read FConnected;
    property Endpoint: string read FEndpoint;
    property ServiceApp: string read FServiceApp;
    property LastError: TPascalString read FLastError;
    property LastRaw: TPascalString read FLastRaw;
    property CallCount: Integer read FCallCount;
    property TimeoutCount: Integer read FTimeoutCount;
  end;

var
  { Process-wide mesh state (shared by every TCrawlClient in this process). }
  CRAWLMeshPrepared: Boolean = False;
  CRAWLMeshRefCount: Integer = 0;

implementation

const
  CRAWL_CONNECT_WAIT_MS = 5000;
  CRAWL_WARM_RETRIES = 24;
  CRAWL_WARM_RETRY_DELAY_MS = 250;

function NowMs64: UInt64;
begin
{$IFDEF MSWINDOWS}
  Result := UInt64(GetTickCount64);
{$ELSE}
  Result := UInt64(Trunc(Now * 86400000));
{$ENDIF}
end;

constructor TCrawlClient.Create(const Endpoint, ServiceApp: string);
begin
  inherited Create;
  FEndpoint := Endpoint;
  FServiceApp := ServiceApp;
  FLock := TCritical.Create;
  FConnected := False;
  FPreparedAttempt := False;
  FQuiet := True;
  FWarm := True;
  FSeq := 0;
  FCallCount := 0;
  FTimeoutCount := 0;
end;

destructor TCrawlClient.Destroy;
begin
  if FConnected or FPreparedAttempt then
    Disconnect;
  DisposeObject(FLock);
  inherited Destroy;
end;

function TCrawlClient.NextSeq: Integer;
begin
  Inc(FSeq);
  Result := FSeq;
end;

function TCrawlClient.Connect(SettleMs: Integer): Boolean;
var
  t0: UInt64;
begin
  FLock.Acquire;
  try
    if FConnected then
      Exit(True);
    if CRAWLMeshPrepared then
      begin
        Inc(CRAWLMeshRefCount);
        FConnected := True;
        FWarm := False;
        Exit(True);
      end;

    LF.Set_Opt_Quiet(FQuiet);
    LF.Set_Opt_Wait_Connection_ReadyOk(False);
    LF.Set_Opt_Wait_Connection_Timeout(CRAWL_CONNECT_WAIT_MS);
    LF.ResetPrepare;
    FPreparedAttempt := True;
    if LF.PrepareClient(FEndpoint, nil) < 0 then
      begin
        FLastError := 'LF_PrepareClient rejected the address: ' + FEndpoint;
        FPreparedAttempt := False;
        Exit(False);
      end;
    if not LF.PrepareDone then
      begin
        FLastError := 'LF_PrepareDone failed (service not running?): ' + FEndpoint;
        try
          LF.ExitMainThread;
        except
        end;
        try
          LF.Shutdown;
        except
        end;
        FPreparedAttempt := False;
        Exit(False);
      end;
    CRAWLMeshPrepared := True;
    CRAWLMeshRefCount := 1;
    if SettleMs > 0 then
      begin
        t0 := NowMs64;
        while (NowMs64 - t0) < UInt64(SettleMs) do
          begin
            LF.Sync;
            Sleep(20);
          end;
      end;
    FConnected := True;
    FWarm := True;
    FLastError := '';
    Result := True;
  finally
    FLock.Release;
  end;
end;

procedure TCrawlClient.Sync;
begin
  if FConnected then
    LF.Sync;
end;

procedure TCrawlClient.Disconnect;
begin
  FLock.Acquire;
  try
    if FConnected or FPreparedAttempt then
      begin
        if CRAWLMeshRefCount > 1 then
          Dec(CRAWLMeshRefCount)
        else
          begin
            try
              LF.ExitMainThread;
              LF.Shutdown;
            except
            end;
            CRAWLMeshPrepared := False;
            CRAWLMeshRefCount := 0;
          end;
        FConnected := False;
        FPreparedAttempt := False;
        FWarm := True;
      end;
  finally
    FLock.Release;
  end;
end;

function TCrawlClient.WaitForApi(const ApiName: string; TimeoutMs: Integer): Boolean;
var
  t0: UInt64;
begin
  Result := False;
  if not Connect then
    Exit;
  t0 := NowMs64;
  repeat
    LF.Sync;
    if LF.CheckApi(FServiceApp, ApiName) then
      Exit(True);
    Sleep(50);
  until (NowMs64 - t0) >= UInt64(TimeoutMs);
end;

function TCrawlClient.ServicePresent(TimeoutMs: Integer): Boolean;
var
  t0: UInt64;
begin
  Result := False;
  if not Connect then
    Exit;
  t0 := NowMs64;
  repeat
    LF.Sync;
    if LF.CheckApi(FServiceApp, CRAWL_API_INFO) then
      Exit(True);
    Sleep(40);
  until (NowMs64 - t0) >= UInt64(TimeoutMs);
end;

function TCrawlClient.Ping(TimeoutMs: UInt64): Boolean;
var
  r: TCRAWLServiceInfo;
begin
  r := Info(TimeoutMs);
  Result := r.Ok;
end;

function TCrawlClient.CallBytes(const Api: string; const ReqBytes: TBytes;
  TimeoutMs: UInt64): TPascalString;
var
  hnd, res: LF.TDataHandle;
  resBytes: TBytes;
  attempt, attempts: Integer;
  isLeaving, gotIt: Boolean;
begin
  Result := '';
  if not Connect then
    Exit;

  isLeaving := SameText(Api, CRAWL_API_SHUTDOWN);
  FLock.Acquire;
  try
    Inc(FCallCount);
    if FWarm and (not isLeaving) then
      attempts := CRAWL_WARM_RETRIES
    else
      attempts := 1;
    gotIt := False;
    for attempt := 1 to attempts do
      begin
        if FWarm then
          LF.Sync;
        hnd := LF.TDataHandle.Create(Api);
        try
          hnd.WriteStringBytes(ReqBytes);
          res := LF.CallApp(FServiceApp, hnd, TimeoutMs);
          try
            if (res <> nil) and (res.Handle <> nil) then
              begin
                resBytes := res.ReadStringBytes();
                if Length(resBytes) > 0 then
                  begin
                    Result.Bytes := resBytes;
                    FLastRaw := Result;
                    FLastError := '';
                    gotIt := True;
                  end;
              end;
          finally
            if res <> nil then
              res.Free;
          end;
        finally
          hnd.Free;
        end;
        if gotIt then
          begin
            FWarm := False;
            Break;
          end;
        if attempt < attempts then
          Sleep(CRAWL_WARM_RETRY_DELAY_MS);
      end;
    if not gotIt then
      begin
        Inc(FTimeoutCount);
        FLastError := 'call timed out or service vanished: ' + Api;
      end;
  finally
    FLock.Release;
  end;
end;

function TCrawlClient.CallRawText(const Api: string; const RequestJson: TPascalString;
  TimeoutMs: UInt64): TPascalString;
begin
  Result := CallBytes(Api, RequestJson.Bytes, TimeoutMs);
end;

function TCrawlClient.CallRaw(const Api: string; Request: TZ_JsonObject;
  TimeoutMs: UInt64): TPascalString;
begin
  Result := CallBytes(Api, CRAWLJsonBytes(Request), TimeoutMs);
end;

function TCrawlClient.CallRawParams(const Api: string; const ParamsJson: TPascalString;
  TimeoutMs: UInt64): TPascalString;
var
  req: TZ_JsonObject;
begin
  req := CRAWLBuildExtractRequest(ParamsJson, NextSeq);
  try
    Result := CallRaw(Api, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
end;

function TCrawlClient.Info(TimeoutMs: UInt64): TCRAWLServiceInfo;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
begin
  req := CRAWLNewObject;
  try
    raw := CallRaw(CRAWL_API_INFO, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  root := CRAWLParseText(raw);
  try
    Result := CRAWLParseInfo(root, raw);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.Health(TimeoutMs: UInt64): TCRAWLHealth;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
begin
  req := CRAWLNewObject;
  try
    raw := CallRaw(CRAWL_API_HEALTH, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  root := CRAWLParseText(raw);
  try
    Result := CRAWLParseHealth(root, raw);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.Fetch(const Url: string; SaveBlob: Boolean; TimeoutMs: UInt64): TCRAWLFetchResult;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
  t0: UInt64;
  wall: Double;
begin
  t0 := NowMs64;
  req := CRAWLBuildUrlRequest(Url, SaveBlob, NextSeq);
  try
    raw := CallRaw(CRAWL_API_FETCH, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  wall := Double(NowMs64 - t0);
  root := CRAWLParseText(raw);
  try
    Result := CRAWLParseFetch(root, wall, raw);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.Extract(const ParamsJson: TPascalString; TimeoutMs: UInt64): TCRAWLExtractResult;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
  t0: UInt64;
  wall: Double;
begin
  t0 := NowMs64;
  req := CRAWLBuildExtractRequest(ParamsJson, NextSeq);
  try
    raw := CallRaw(CRAWL_API_EXTRACT, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  wall := Double(NowMs64 - t0);
  root := CRAWLParseText(raw);
  try
    Result := CRAWLParseExtract(root, wall, raw);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.ExtractUrl(const Url: string; const RulesJson: TPascalString;
  MaxPages: Integer; SaveBlob: Boolean; TimeoutMs: UInt64): TCRAWLExtractResult;
var
  s: string;
begin
  s := '{"url":"' + Url + '","max_pages":' + IntToStr(MaxPages) +
    ',"follow":{"enabled":' + BoolToStr(MaxPages > 1, True) + ',"max_pages":' + IntToStr(MaxPages) + '}';
  if SaveBlob then
    s := s + ',"save_blob":true';
  s := s + ',"rules":' + RulesJson.Text + '}';
  Result := Extract(TPascalString(s), TimeoutMs);
end;

function TCrawlClient.Links(const ParamsJson: TPascalString; TimeoutMs: UInt64): TCRAWLLinksResult;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
  t0: UInt64;
  wall: Double;
begin
  t0 := NowMs64;
  req := CRAWLBuildLinksRequest(ParamsJson, NextSeq);
  try
    raw := CallRaw(CRAWL_API_LINKS, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  wall := Double(NowMs64 - t0);
  root := CRAWLParseText(raw);
  try
    Result := CRAWLParseLinks(root, wall, raw);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.LinksUrl(const Url: string; Pattern: string;
  MaxPages: Integer; TimeoutMs: UInt64): TCRAWLLinksResult;
var
  s: string;
begin
  s := '{"url":"' + Url + '","follow":{"enabled":' + BoolToStr(MaxPages > 1, True) +
    ',"max_pages":' + IntToStr(MaxPages);
  if Pattern <> '' then
    s := s + ',"pattern":"' + Pattern + '"';
  s := s + '}}';
  Result := Links(TPascalString(s), TimeoutMs);
end;

function TCrawlClient.Bye(const Reason: string; TimeoutMs: UInt64): Boolean;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
begin
  Result := False;
  req := CRAWLNewObject;
  try
    CRAWLSetS(req, 'reason', Reason);
    raw := CallRaw(CRAWL_API_BYE, req, TimeoutMs);
  finally
    DisposeObject(req);
  end;
  root := CRAWLParseText(raw);
  try
    Result := CRAWLEnvelopeOk(root);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

function TCrawlClient.Shutdown: Boolean;
var
  req: TZ_JsonObject;
  raw: TPascalString;
  root: TZ_JsonObject;
begin
  Result := False;
  req := CRAWLNewObject;
  try
    raw := CallRaw(CRAWL_API_SHUTDOWN, req, 5000);
  finally
    DisposeObject(req);
  end;
  root := CRAWLParseText(raw);
  try
    Result := CRAWLEnvelopeOk(root);
  finally
    if root <> nil then
      DisposeObject(root);
  end;
end;

end.