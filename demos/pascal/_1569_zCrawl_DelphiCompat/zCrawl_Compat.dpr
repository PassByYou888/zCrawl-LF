program zCrawl_Compat;
{ ============================================================================
  zCrawl_Compat - lightweight Delphi compatibility demo for zCrawl-LF.
  One representative flow: ensure service -> Info -> Fetch(save_blob) ->
  zero-copy TCrawlBlobView.  Lazarus/FPC demos 1506-1507 + 1559-1568 are the main set.
  ============================================================================ }
{$APPTYPE CONSOLE}

uses
  SysUtils, Crawl.Types, Crawl.Facade, Crawl.Blob;

var
  F: TCrawlFacade;
  Info: TCRAWLServiceInfo;
  R: TCRAWLFetchResult;
  V: TCrawlBlobView;
  Base, OkText: string;
begin
  ExitCode := 1;
  Base := '';
  if ParamCount >= 1 then Base := ParamStr(1);
  F := TCrawlFacade.Create(Base, CRAWL_DEFAULT_ENDPOINT, True);
  try
    if not F.EnsureService then
      begin
        WriteLn('SERVICE_NOT_READY: ', F.LastMessage.Text);
        Exit;
      end;
    Info := F.Info;
    WriteLn('INFO ok=', Info.Ok, ' ', Info.Summary.Text);
    R := F.Fetch('https://www.python.org/', True);
    WriteLn('FETCH ok=', R.Ok, ' ', R.Summary.Text);
    OkText := '';
    if R.Ok and R.Blob.Present then
      begin
        V := TCrawlBlobView.Create;
        try
          if V.OpenRef(R.Blob) and (V.Size > 0) then
            begin
              OkText := V.AsString;
              WriteLn(Format('BLOB mapped=%s size=%d ptr=0x%p chars=%d',
                [BoolToStr(V.IsMapped, True), V.Size, Pointer(V.Data), Length(OkText)]));
            end;
        finally
          V.Free;
        end;
      end;
    if Info.Ok and R.Ok and (Length(OkText) > 0) then
      begin
        WriteLn('DELPHI_COMPAT_OK');
        ExitCode := 0;
      end
    else
      WriteLn('DELPHI_COMPAT_FAILED');
  finally
    F.Free;
  end;
end.