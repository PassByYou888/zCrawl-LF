# zCrawl-LF Pascal Demo

本目录是 **zCrawl-LF**（LingoFuse 服务，App `Crawl`，端点 `ipc:crawl`，后端 Scrapy 2.20.0）的 Pascal / Lazarus 客户端演示源码，与 Q 盘工作副本 `<demo-dir>\` 对应。

## 目录结构

- `Common\` — Pascal 客户端库（`Crawl.Types/Json/Protocol/Client/Blob/Service.Manager/Facade.pas`）与 LingoFuse 绑定（`lingofuse_import.pas`、`lingofuse_helper.pas`）的副本。
- `_1506_zCrawl_CLI\` — 命令行 Demo 源码（`zCrawl_CLI.lpr/.lpi`），四种模式：单页抓取、规则提取、链接发现、零拷贝 Blob。
- `_1507_zCrawl_Studio\` — LCL 图形界面 Demo（`.lfm` + `.pas` 成对，标题「zCrawl-LF Studio」），支持 `--auto` 自动跑并用 `PrintWindow` 存 PNG 截图。
- `CrawlDemo.Kit.pas` — 纯 LCL 演示工具（参数读取、文件捕获、窗体截图 `CapCaptureForm`）。
- `screenshots\1507_zCrawl_Studio_extract.png` — GUI 自动模式截图（996x719）。
- `LEDGER.md` — Demo 编号与验收台账。

Q 盘工作副本另有 `Binary\`（exe、4 个 LingoFuse DLL、实跑日志与结果 JSON）与 `Temp\zcore\`（编译期 Z 核心单元副本）。

## 运行前提

- 服务端仓库位于 `<repo>`，本地配置 `<repo>\config\service.local.json` 指向 U 盘 venv `<zai-root>\envs\scrapy\Scripts\python.exe`。
- 客户端 `TCrawlFacade.EnsureService` 会自动查找并拉起服务；也可手动在 `<repo>` 运行 `python crawl_lf_service.py`。
- 服务端自检：`python <repo>\tests\lf_client_smoke.py ipc:crawl`（应 10/10 PASS）。

## CLI Demo（1506）

```powershell
cd <demo-dir>
.\Binary\_1506_zCrawl_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2 `
  --json=<demo-dir>\Binary\_1506_extract_result.json --log=<demo-dir>\Binary\_1506_extract_run.log
```

`--mode=fetch|extract|links|blob`；`--no-start` 禁止自动拉起服务；`--base=`、`--endpoint=` 覆盖服务路径与端点。

## GUI Demo（1507）

```powershell
cd <demo-dir>
.\Binary\_1507_zCrawl_Studio.exe --auto --mode=extract --pages=2 `
  --url=https://quotes.toscrape.com/ --json=<demo-dir>\Binary\_1507_extract_result.json `
  --log=<demo-dir>\Binary\_1507_extract_run.log --shot=<demo-dir>\screenshots\1507_zCrawl_Studio_extract.png
```

界面字段：目标网址、抓取模式（单页抓取、规则提取、链接发现、零拷贝 Blob 验证）、最大页数、开始爬取按钮、状态标签、只读日志框；正文 14pt、标题 15pt 加粗，窗体为 `.lfm` + `.pas` 成对实现（保留 `{$R *.lfm}`）。

## 编译（FPC 3.2.2 / lazbuild）

```powershell
cd <demo-dir>
lazbuild _1506_zCrawl_CLI\zCrawl_CLI.lpi
lazbuild _1507_zCrawl_Studio\zCrawl_Studio.lpi
```

在仓库内构建时，需先把 Z 核心单元从 `X 盘根目录` 根目录的 `*.pas`、`*.inc` 复制到 `demos\pascal\Temp\zcore\`，并把四个 LingoFuse DLL 放到 `demos\pascal\Binary\`；工程文件中的相对路径（`..\Common`、`..\Temp\zcore`、`..\Binary`）与 Q 盘布局一致。

## 实跑结果（2026-12-25）

- fetch：DEMO_OK，HTTP 200，HTML 已保存到 spool；证据 `Binary\_1506_fetch_run.log`、`_1506_fetch_result.json`。
- extract：DEMO_OK，items=2，pages=2（每页 10 条 quote）；证据 `Binary\_1506_extract_run.log`、`_1506_extract_result.json`。
- links：DEMO_OK，返回页面链接；证据 `Binary\_1506_links_run.log`、`_1506_links_result.json`。
- blob：DEMO_OK，日志 `zero-copy map OK: mapped=True size=11064`；证据 `Binary\_1506_blob_run.log`、`_1506_blob_result.json`。
- GUI auto extract：DEMO_OK，items=2，pages=2，截图 `True 996x719`；证据 `Binary\_1507_extract_run.log`、`screenshots\1507_zCrawl_Studio_extract.png`。

## 已知事项

- Q 盘 `Binary\_1506_zCrawl_CLI.exe` 为旧版本文件，因两个已终止进程句柄未释放而处于删除挂起状态，当前交付二进制为 `_1506_zCrawl_CLI_run.exe`（源码与行为一致）。
- 日志中的 `(0.00s wall)` 为客户端计时字段展示问题，请求实际耗时正常，后续版本修正。