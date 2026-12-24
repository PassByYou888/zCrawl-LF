# source-data

本目录说明 zCrawl-LF 的原始数据与证据来源。

- **爬虫开源生态索引原始数据**：`D 盘 CrawlerWork\raw_search.json`、`raw_search2.json`、`raw_search3.json`（GitHub Search API 三次抓取）；合并脚本 `D 盘 CrawlerWork\merge_index.py`；合并产物 `crawler_ecosystem_index.csv`（1016 条）与 `merged_index.json`。知识库页面：`X 盘根目录Z-KB\70_L5_AI\爬虫开源生态索引.md`（配套 CSV 同目录）。
- **Scrapy 真实爬取冒烟**：`<zai-root>\tests\scrapy_smoke.py` → `<zai-root>\tests\scrapy_smoke_out.json`（quotes.toscrape.com 10 页 100 条）。
- **服务冒烟**：`<repo>\tests\lf_client_smoke.py`（10/10 PASS）。
- **Pascal Demo 实跑证据**：`<demo-dir>\Binary\_1506_{fetch,extract,links,blob}_run.log` + `_result.json`、`_1507_extract_run.log` + `_result.json`，以及 `<demo-dir>\screenshots\1507_zCrawl_Studio_extract.png`。

本仓库不重复提交上述大体积原始数据与二进制证据，保留本说明供回溯。