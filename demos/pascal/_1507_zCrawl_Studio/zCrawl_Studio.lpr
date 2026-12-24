program zCrawl_Studio;
{ ============================================================================
  _1507_zCrawl_Studio - LCL GUI demo for the zCrawl-LF service (App "Crawl").

  The window layout is designed in zCrawlStudio.Form.lfm (Lazarus form
  designer) and paired with zCrawlStudio.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlStudio.Form;

begin
  Application.Scaled := True;
  Application.Title := 'zCrawl-LF Studio';
  Application.Initialize;
  Application.CreateForm(TfrmCrawlStudio, frmCrawlStudio);
  Application.Run;
end.