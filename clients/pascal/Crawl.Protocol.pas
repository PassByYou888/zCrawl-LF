unit Crawl.Protocol;
{ ============================================================================
  Crawl.Protocol - request builders and response parsers for the zCrawl-LF
  v1 JSON envelope (crawl_lf_service.py, App "Crawl", protocol v1).

  Envelope (JSON objects, shown here without braces):
      success  ok=true, v=1, api, data, meta
      failure  ok=false, v=1, api, error.code, error.message, meta
  Parsers never raise: a malformed payload fills Ok=False with an error text.
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json, Z.UnicodeMixedLib, Z.ListEngine,
  Crawl.Types, Crawl.Json;

function CRAWLWrapRequest(const Params: TZ_JsonObject; Seq: Integer = 0): TZ_JsonObject;
function CRAWLBuildUrlRequest(const Url: string; SaveBlob: Boolean; Seq: Integer = 0): TZ_JsonObject;
function CRAWLBuildExtractRequest(const ParamsJson: TPascalString; Seq: Integer = 0): TZ_JsonObject;
function CRAWLBuildLinksRequest(const ParamsJson: TPascalString; Seq: Integer = 0): TZ_JsonObject;

function CRAWLEnvelopeOk(root: TZ_JsonObject): Boolean;
procedure CRAWLReadError(root: TZ_JsonObject; out Code, Msg: TPascalString);
procedure CRAWLParseBlob(root: TZ_JsonObject; out Blob: TCRAWLBlobRef);

function CRAWLParseInfo(root: TZ_JsonObject; const Raw: TPascalString): TCRAWLServiceInfo;
function CRAWLParseHealth(root: TZ_JsonObject; const Raw: TPascalString): TCRAWLHealth;
function CRAWLParseFetch(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLFetchResult;
function CRAWLParseExtract(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLExtractResult;
function CRAWLParseLinks(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLLinksResult;

implementation

{ ---------------------------------------------------------------- builders }

function CRAWLWrapRequest(const Params: TZ_JsonObject; Seq: Integer): TZ_JsonObject;
var
  inner: TZ_JsonString;
  dataObj: TZ_JsonObject;
begin
  Result := TZ_JsonObject.Create;
  Result.I['v'] := CRAWL_PROTOCOL_VERSION;
  Result.I['seq'] := Seq;
  if Params = nil then
    Exit;
  inner := Params.ToJSONString(False);
  dataObj := Result.O['data'];
  dataObj.ParseText(inner, True);
end;

function CRAWLJsonObjectFromText(const Text: TPascalString): TZ_JsonObject;
begin
  Result := TZ_JsonObject.Create;
  if (Text <> '') and (Trim(Text.Text) <> '') then
    try
      Result.ParseText(Text.Text, True);
    except
    end;
end;

function CRAWLBuildUrlRequest(const Url: string; SaveBlob: Boolean; Seq: Integer): TZ_JsonObject;
var
  params: TZ_JsonObject;
begin
  params := CRAWLNewObject;
  try
    CRAWLSetS(params, 'url', Url);
    if SaveBlob then
      CRAWLSetB(params, 'save_blob', True);
    Result := CRAWLWrapRequest(params, Seq);
  finally
    DisposeObject(params);
  end;
end;

function CRAWLBuildExtractRequest(const ParamsJson: TPascalString; Seq: Integer): TZ_JsonObject;
begin
  Result := CRAWLWrapRequest(CRAWLJsonObjectFromText(ParamsJson), Seq);
end;

function CRAWLBuildLinksRequest(const ParamsJson: TPascalString; Seq: Integer): TZ_JsonObject;
begin
  Result := CRAWLWrapRequest(CRAWLJsonObjectFromText(ParamsJson), Seq);
end;

{ ---------------------------------------------------------------- envelope }

function CRAWLEnvelopeOk(root: TZ_JsonObject): Boolean;
begin
  Result := (root <> nil) and CRAWLGetB(root, 'ok', False);
end;

procedure CRAWLReadError(root: TZ_JsonObject; out Code, Msg: TPascalString);
var
  err: TZ_JsonObject;
begin
  Code := '';
  Msg := '';
  if root = nil then
    Exit;
  err := CRAWLObj(root, 'error');
  if err <> nil then
    begin
      Code := CRAWLGetS(err, 'code');
      Msg := CRAWLGetS(err, 'message');
      if CRAWLGetS(err, 'detail') <> '' then
        Msg := Msg + ' [' + Copy(CRAWLGetS(err, 'detail').Text, 1, 400) + ']';
    end
  else
    Msg := CRAWLGetS(root, 'message');
end;

procedure CRAWLParseBlob(root: TZ_JsonObject; out Blob: TCRAWLBlobRef);
var
  b: TZ_JsonObject;
begin
  Blob.Present := False;
  Blob.Path := '';
  Blob.Name := '';
  Blob.Mime := '';
  Blob.Sha256 := '';
  Blob.Size := 0;
  if root = nil then
    Exit;
  b := CRAWLObj(root, 'blob');
  if b = nil then
    Exit;
  Blob.Path := CRAWLGetS(b, 'path');
  Blob.Name := CRAWLGetS(b, 'name');
  Blob.Mime := CRAWLGetS(b, 'mime');
  Blob.Sha256 := CRAWLGetS(b, 'sha256');
  Blob.Size := CRAWLGetI64(b, 'size', 0);
  Blob.Present := Blob.Path <> '';
end;

{ ---------------------------------------------------------------- parsers }

function CRAWLParseInfo(root: TZ_JsonObject; const Raw: TPascalString): TCRAWLServiceInfo;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := CRAWLEnvelopeOk(root);
  if not Result.Ok then
    begin
      CRAWLReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := CRAWLObj(root, 'data');
  Result.Service := CRAWLGetS(data, 'service');
  Result.Version := CRAWLGetS(data, 'version');
  Result.App := CRAWLGetS(data, 'app');
  Result.Endpoint := CRAWLGetS(data, 'endpoint');
  Result.Backend := CRAWLGetS(data, 'backend');
  Result.BackendVersion := CRAWLGetS(data, 'backend_version');
  Result.Python := CRAWLGetS(data, 'python');
  Result.SpoolDir := CRAWLGetS(data, 'spool_dir');
  Result.MaxParallel := CRAWLGetI(data, 'max_parallel', 0);
  Result.Clients := CRAWLGetI(data, 'clients', 0);
end;

function CRAWLParseHealth(root: TZ_JsonObject; const Raw: TPascalString): TCRAWLHealth;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := CRAWLEnvelopeOk(root);
  if not Result.Ok then
    begin
      CRAWLReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := CRAWLObj(root, 'data');
  Result.Status := CRAWLGetS(data, 'status');
  Result.BackendReady := CRAWLGetB(data, 'backend_ready', False);
  Result.ActiveJobs := CRAWLGetI(data, 'active_jobs', 0);
  Result.JobsTotal := CRAWLGetI(data, 'jobs_total', 0);
  Result.JobsOk := CRAWLGetI(data, 'jobs_ok', 0);
  Result.JobsFailed := CRAWLGetI(data, 'jobs_failed', 0);
  Result.UptimeS := CRAWLGetF(data, 'uptime_s', 0);
end;

function CRAWLParseFetch(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLFetchResult;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := CRAWLEnvelopeOk(root);
  if not Result.Ok then
    begin
      CRAWLReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := CRAWLObj(root, 'data');
  Result.Url := CRAWLGetS(data, 'url');
  Result.Status := CRAWLGetI(data, 'status', 0);
  Result.Title := CRAWLGetS(data, 'title');
  Result.Html := CRAWLGetS(data, 'html');
  Result.HtmlBytes := CRAWLGetI(data, 'html_bytes', 0);
  Result.LinksCount := CRAWLGetI(data, 'links_count', 0);
  Result.ContentType := CRAWLGetS(data, 'content_type');
  Result.CloseReason := CRAWLGetS(data, 'close_reason');
  Result.ElapsedMs := CRAWLGetF(data, 'elapsed_ms', 0);
  Result.JobId := CRAWLGetS(data, 'job_id');
  CRAWLParseBlob(data, Result.Blob);
end;

function CRAWLParseExtract(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLExtractResult;
var
  data: TZ_JsonObject;
  arr: TZ_JsonArray;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := CRAWLEnvelopeOk(root);
  if not Result.Ok then
    begin
      CRAWLReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := CRAWLObj(root, 'data');
  Result.ItemsCount := CRAWLGetI(data, 'items_count', 0);
  Result.PagesCrawled := CRAWLGetI(data, 'pages_crawled', 0);
  Result.CloseReason := CRAWLGetS(data, 'close_reason');
  Result.ElapsedMs := CRAWLGetF(data, 'elapsed_ms', 0);
  Result.JobId := CRAWLGetS(data, 'job_id');
  CRAWLParseBlob(data, Result.Blob);
  if data <> nil then
    begin
      arr := CRAWLArr(data, 'items');
      if arr <> nil then
        Result.ItemsJson := CRAWLJsonArrayText(arr);
    end;
end;

function CRAWLParseLinks(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TCRAWLLinksResult;
var
  data: TZ_JsonObject;
  arr: TZ_JsonArray;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := CRAWLEnvelopeOk(root);
  if not Result.Ok then
    begin
      CRAWLReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := CRAWLObj(root, 'data');
  Result.LinksCount := CRAWLGetI(data, 'links_count', 0);
  Result.PagesCrawled := CRAWLGetI(data, 'pages_crawled', 0);
  Result.CloseReason := CRAWLGetS(data, 'close_reason');
  Result.ElapsedMs := CRAWLGetF(data, 'elapsed_ms', 0);
  Result.JobId := CRAWLGetS(data, 'job_id');
  CRAWLParseBlob(data, Result.Blob);
  if data <> nil then
    begin
      arr := CRAWLArr(data, 'links');
      if arr <> nil then
        Result.LinksJson := CRAWLJsonArrayText(arr);
    end;
end;

end.