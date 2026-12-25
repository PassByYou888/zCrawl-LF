program zCrawl_DocsOutline;
{ ============================================================================
  _1561_zCrawl_DocsOutline - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlDocsOutline.Form.lfm and is paired with zCrawlDocsOutline.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlDocsOutline.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1561_zCrawl_DocsOutline';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlDocsOutline, frmzCrawlDocsOutline);
  Application.Run;
end.
