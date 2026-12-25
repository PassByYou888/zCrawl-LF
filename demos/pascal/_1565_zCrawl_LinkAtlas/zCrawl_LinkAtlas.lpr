program zCrawl_LinkAtlas;
{ ============================================================================
  _1565_zCrawl_LinkAtlas - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlLinkAtlas.Form.lfm and is paired with zCrawlLinkAtlas.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlLinkAtlas.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1565_zCrawl_LinkAtlas';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlLinkAtlas, frmzCrawlLinkAtlas);
  Application.Run;
end.
