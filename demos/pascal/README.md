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


## 2026-12-25 补充实际应用 Demo（1559–1569，实跑与截图）

本次全部新增 Demo 均按知识库 UI 刚性红线用 `.lfm` + `.pas` 成对实现（`{$R *.lfm}`、`Application.Scaled := False`、正文 `Font.Height = -16`），全部经 `lazbuild` 编译并通过 `--auto` 实跑，日志末尾 `DEMO_OK`；截图为真实窗口 PNG（归档在 `screenshots\`），业务导出文件写在 Q 盘工作副本的 `Binary\`。

- **1559 `_1559_zCrawl_JobRadar`** — 职位雷达：抓取 Python 官方招聘页并整理职位表；实跑：采集 17 个职位，页面 1；截图 `screenshots\1559_zCrawl_JobRadar.png`。
- **1560 `_1560_zCrawl_EventBoard`** — 活动看板：抓取 Python 官方活动列表；实跑：收录 24 场活动，页面 1；截图 `screenshots\1560_zCrawl_EventBoard.png`。
- **1561 `_1561_zCrawl_DocsOutline`** — 文档目录提取：抓取 Python 标准库目录树；实跑：目录条目 277 条，页面 1；截图 `screenshots\1561_zCrawl_DocsOutline.png`。
- **1562 `_1562_zCrawl_QuoteCards`** — 名言卡片：分页提取 quotes.toscrape.com 名言；实跑：整理 20 张名言卡片，页面 2；截图 `screenshots\1562_zCrawl_QuoteCards.png`。
- **1563 `_1563_zCrawl_TagCloud`** — 标签云：统计名言标签频次；实跑：标签出现 40 次，独立标签 23 个，页面 2；截图 `screenshots\1563_zCrawl_TagCloud.png`。
- **1564 `_1564_zCrawl_Bookshelf`** — 书架盘点：分页采集图书名称与价格；实跑：采集 40 本图书，页面 2；截图 `screenshots\1564_zCrawl_Bookshelf.png`。
- **1565 `_1565_zCrawl_LinkAtlas`** — 链接地图：按 tag/author/page 分类链接；实跑：链接 36 条（tag=36）；截图 `screenshots\1565_zCrawl_LinkAtlas.png`。
- **1566 `_1566_zCrawl_BatchPulse`** — 批量站点脉搏：多站点 HTTP 可用性巡检；实跑：巡检 4 站，HTTP 有响应 4 站；截图 `screenshots\1566_zCrawl_BatchPulse.png`。
- **1567 `_1567_zCrawl_BlobVault`** — 零拷贝归档：保存网页 Blob 到磁盘并校验；实跑：归档 52243 字节，mmap=True，已写 blob_vault.html；截图 `screenshots\1567_zCrawl_BlobVault.png`。
- **1568 `_1568_zCrawl_SpeedLadder`** — 性能阶梯：对比 fetch 与 1/3 页 extract 耗时；实跑：fetch=6140ms；extract 1页=5829ms / 3页=9766ms；截图 `screenshots\1568_zCrawl_SpeedLadder.png`。
- **1569 Delphi 兼容** — zCrawl_Compat.exe（Delphi 37 Win64 控制台）；实跑：DELPHI_COMPAT_OK，BLOB mapped=True size=52243。

常用运行方式（示例）：

```powershell
.\Binary\_1559_zCrawl_JobRadar.exe --auto --base=<demo-dir> --json=result.json --log=run.log --shot=screen.png
```

每个新增 GUI Demo 都接受 `--auto --base=<demo-dir> --json=<result.json> --log=<run.log> --shot=<screen.png>`，并支持 `--url=` / `--input1=` / `--extra=` / `--input2=` 覆盖默认输入；默认值均指向可访问的真实公开站点，可直接点击窗口按钮复跑。
