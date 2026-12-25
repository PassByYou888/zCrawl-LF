program zCrawl_TagCloud;
{ ============================================================================
  _1563_zCrawl_TagCloud - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlTagCloud.Form.lfm and is paired with zCrawlTagCloud.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlTagCloud.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1563_zCrawl_TagCloud';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlTagCloud, frmzCrawlTagCloud);
  Application.Run;
end.
