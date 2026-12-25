# zCrawl-LF Pascal Demo 台账

- 所属项目：zCrawl-LF（LingoFuse 服务化爬虫，App `Crawl`，端点 `ipc:crawl`，首个后端 Scrapy 2.20.0）
- 建立日期：2026-12-25
- 库源码：`<repo>\clients\pascal\`（同步副本 `E 盘 zCrawl-LF\clients\pascal\`）
- 服务端：`<repo>\`
- 构建缓存：`<zai-root>\envs\scrapy`（venv）、`<zai-root>\repos\scrapy`（上游源码）

## Demo 编号

- 1506 `_1506_zCrawl_CLI` — 命令行（4 模式），通过（2026-12-25），证据 `<demo-dir>\Binary\_1506_{fetch,extract,links,blob}_run.log` 与 `_result.json`。
- 1507 `_1507_zCrawl_Studio` — LCL 图形界面（`.lfm`+`.pas`，中文 14pt），通过（2026-12-25），证据 `<demo-dir>\Binary\_1507_extract_run.log` 与 `<demo-dir>\screenshots\1507_zCrawl_Studio_extract.png`。

编号说明：Q 盘 `QPascal_Demo` / `CaptionPascal_Demo` 已用至 1505，本目录顺延从 1506 起。

## 验收摘要

- 1506 四模式均打印 `DEMO_OK`；`blob` 模式输出 `zero-copy map OK: mapped=True size=11064`。
- 1507 `--auto --mode=extract --pages=2` 输出 `items=2 pages=2`、`DEMO_OK`，截图 996x719，中文渲染正常。
- 服务端自检 `<repo>\tests\lf_client_smoke.py` 10/10 PASS。

## 已知事项

- Q 盘 `Binary\_1506_zCrawl_CLI.exe` 为旧版本文件，因两个已终止进程（PID 3160/4512）句柄未释放而删除挂起；请使用 `_1506_zCrawl_CLI_run.exe`。
- 客户端日志中的 `(0.00s wall)` 为计时字段展示问题（功能与耗时正常），后续版本修正。

## 补充 Demo 验收（2026-12-25，1559–1568）

- **1559 JobRadar**：职位雷达：抓取 Python 官方招聘页并整理职位表；实跑结果：采集 17 个职位，页面 1；`DEMO_OK`；截图 `screenshots\1559_zCrawl_JobRadar.png`。
- **1560 EventBoard**：活动看板：抓取 Python 官方活动列表；实跑结果：收录 24 场活动，页面 1；`DEMO_OK`；截图 `screenshots\1560_zCrawl_EventBoard.png`。
- **1561 DocsOutline**：文档目录提取：抓取 Python 标准库目录树；实跑结果：目录条目 277 条，页面 1；`DEMO_OK`；截图 `screenshots\1561_zCrawl_DocsOutline.png`。
- **1562 QuoteCards**：名言卡片：分页提取 quotes.toscrape.com 名言；实跑结果：整理 20 张名言卡片，页面 2；`DEMO_OK`；截图 `screenshots\1562_zCrawl_QuoteCards.png`。
- **1563 TagCloud**：标签云：统计名言标签频次；实跑结果：标签出现 40 次，独立标签 23 个，页面 2；`DEMO_OK`；截图 `screenshots\1563_zCrawl_TagCloud.png`。
- **1564 Bookshelf**：书架盘点：分页采集图书名称与价格；实跑结果：采集 40 本图书，页面 2；`DEMO_OK`；截图 `screenshots\1564_zCrawl_Bookshelf.png`。
- **1565 LinkAtlas**：链接地图：按 tag/author/page 分类链接；实跑结果：链接 36 条（tag=36）；`DEMO_OK`；截图 `screenshots\1565_zCrawl_LinkAtlas.png`。
- **1566 BatchPulse**：批量站点脉搏：多站点 HTTP 可用性巡检；实跑结果：巡检 4 站，HTTP 有响应 4 站；`DEMO_OK`；截图 `screenshots\1566_zCrawl_BatchPulse.png`。
- **1567 BlobVault**：零拷贝归档：保存网页 Blob 到磁盘并校验；实跑结果：归档 52243 字节，mmap=True，已写 blob_vault.html；`DEMO_OK`；截图 `screenshots\1567_zCrawl_BlobVault.png`。
- **1568 SpeedLadder**：性能阶梯：对比 fetch 与 1/3 页 extract 耗时；实跑结果：fetch=6140ms；extract 1页=5829ms / 3页=9766ms；`DEMO_OK`；截图 `screenshots\1568_zCrawl_SpeedLadder.png`。
- **1569 DelphiCompat**：zCrawl_Compat.exe（Delphi 37 Win64 控制台）；dcc64 编译通过并实跑：DELPHI_COMPAT_OK，BLOB mapped=True size=52243。

新增 GUI 均为 `.lfm` + `.pas` 成对实现并通过实机复验，源码与截图已同步到 `demos\pascal\`；Q 盘工作副本保留各自的 `result.json` 与 `run.log`。
