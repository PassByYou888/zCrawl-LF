program zCrawl_SpeedLadder;
{ ============================================================================
  _1568_zCrawl_SpeedLadder - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlSpeedLadder.Form.lfm and is paired with zCrawlSpeedLadder.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlSpeedLadder.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1568_zCrawl_SpeedLadder';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlSpeedLadder, frmzCrawlSpeedLadder);
  Application.Run;
end.
