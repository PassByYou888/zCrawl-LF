program zCrawl_JobRadar;
{ ============================================================================
  _1559_zCrawl_JobRadar - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlJobRadar.Form.lfm and is paired with zCrawlJobRadar.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlJobRadar.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1559_zCrawl_JobRadar';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlJobRadar, frmzCrawlJobRadar);
  Application.Run;
end.
