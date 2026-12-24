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