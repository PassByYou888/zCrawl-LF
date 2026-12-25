program zCrawl_BlobVault;
{ ============================================================================
  _1567_zCrawl_BlobVault - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlBlobVault.Form.lfm and is paired with zCrawlBlobVault.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlBlobVault.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1567_zCrawl_BlobVault';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlBlobVault, frmzCrawlBlobVault);
  Application.Run;
end.
