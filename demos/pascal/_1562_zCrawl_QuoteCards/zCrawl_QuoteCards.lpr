program zCrawl_QuoteCards;
{ ============================================================================
  _1562_zCrawl_QuoteCards - LCL GUI demo for the zCrawl-LF service (ipc:crawl).

  Layout lives in zCrawlQuoteCards.Form.lfm and is paired with zCrawlQuoteCards.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zCrawlQuoteCards.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1562_zCrawl_QuoteCards';
  Application.Initialize;
  Application.CreateForm(TfrmzCrawlQuoteCards, frmzCrawlQuoteCards);
  Application.Run;
end.
