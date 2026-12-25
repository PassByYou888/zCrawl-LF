program zCrawl_EventBoard;
{ ============================================================================
  _1560_zCrawl_EventBoard - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlEventBoard.Form.lfm and is paired with zCrawlEventBoard.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlEventBoard.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1560_zCrawl_EventBoard';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlEventBoard, frmzCrawlEventBoard);
  Application.Run;
end.
