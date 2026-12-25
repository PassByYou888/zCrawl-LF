program zCrawl_BatchPulse;
{ ============================================================================
  _1566_zCrawl_BatchPulse - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlBatchPulse.Form.lfm and is paired with zCrawlBatchPulse.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlBatchPulse.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1566_zCrawl_BatchPulse';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlBatchPulse, frmzCrawlBatchPulse);
  Application.Run;
end.
