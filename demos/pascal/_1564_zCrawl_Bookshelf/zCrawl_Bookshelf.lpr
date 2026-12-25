program zCrawl_Bookshelf;
{ ============================================================================
  _1564_zCrawl_Bookshelf - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlBookshelf.Form.lfm and is paired with zCrawlBookshelf.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlBookshelf.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1564_zCrawl_Bookshelf';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlBookshelf, frmzCrawlBookshelf);
  Application.Run;
end.
