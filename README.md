# zCrawl-LF

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/](https://zpascal.net/) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/zCrawl-LF/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**面向 Pascal 的本地网页抓取服务：输入网址与规则，输出结构化条目、页面链接或整页 HTML；Scrapy 负责抓取，LingoFuse 负责跨语言 IPC，大结果走 spool 文件 + mmap 零拷贝。**

zCrawl-LF 是 z 系列独立仓库。服务端是一个常驻 Python 进程（`App Crawl`，端点 `ipc:crawl`），把 Scrapy 2.20.0 封装成语义明确的 JSON API：`crawl.info`、`crawl.health`、`crawl.ping`、`crawl.fetch`、`crawl.extract`、`crawl.links`、`crawl.bye`、`crawl.shutdown`。每个抓取任务在独立子进程中运行 `python -m crawllf.worker`，隔离 Twisted reactor，单任务超时与并发数都有上限，不会因一个站点卡死整个服务。Pascal 客户端由 7 个 `Crawl.*.pas` 单元组成，同时附带 13 个已实跑 Demo：命令行 Demo 1506、LCL Studio Demo 1507、10 个实际应用 LCL 窗口 Demo 1559–1568，以及 1 个 Delphi 兼容程序 1569。

协议与零拷贝设计从第一天就与语言无关：服务端返回 JSON envelope，`save_blob=true` 时大 payload（整页 HTML 或 items JSON）写入 spool 文件并返回 `{blob:{path,name,size,sha256,mime}}`，Pascal 侧用 Windows `CreateFileMappingW` + `MapViewOfFile` 直接映射读取。以后接入 C++、Go、Rust、C# 等 30 多种语言时，只需各自实现同一套 JSON envelope 与文件映射，不需要改服务端。

## 本版本验证结果

以下数字均来自 2026-12-25 在单台 Windows x64 机器上的真实运行：

- U 盘 `<zai-root>\tests\scrapy_smoke.py` 用 Scrapy 2.20.0（Python 3.14）实爬 `https://quotes.toscrape.com/` 10 页，得到 100 条 quote，输出 `SMOKE_OK items=100`。
- `python tests\lf_client_smoke.py ipc:crawl` → `SMOKE PASS passed=10/10`，覆盖 info、health、ping、fetch、fetch+save_blob、extract、extract+save_blob、links、非法 URL 报错、非法规则报错。
- Pascal CLI Demo 1506 四种模式实跑均为 `DEMO_OK`：`fetch`（HTTP 200）、`extract`（items=2，pages=2，每页 10 条）、`links`、`blob`（日志 `zero-copy map OK: mapped=True size=11064`）。
- Pascal LCL Demo 1507 `--auto --mode=extract --pages=2` → `items=2 pages=2`、`DEMO_OK`，截图 `True 996x719`，中文界面渲染正常。
- 2026-12-25 补充 1559–1568 十个实际应用 GUI 全部 `DEMO_OK`（职位雷达 17 职位、活动看板 24 场、文档目录 277 条、名言卡片 20 张、标签云 23 标签、书架 40 本、链接地图 36 条、批量巡检 4 站、零拷贝归档 52243 字节、性能阶梯 6 组耗时），1569 Delphi 兼容程序 `DELPHI_COMPAT_OK`；截图见 `demos\pascal\screenshots\`，台账见 `demos\pascal\LEDGER.md`。
- FPC 3.2.2 + Lazarus `lazbuild` 编译 CLI 与 Studio 工程均通过，退出码 0。
- `python -m compileall src crawl_lf_service.py` 通过。

零拷贝当前实现为「spool 文件 + 客户端内存映射」，不依赖共享内存协议扩展；该边界如实说明，不作为 ABI 级零拷贝宣传。

## 环境要求

- Windows x64（零拷贝映射使用 Windows API；非 Windows 下客户端退化为读入内存）。
- Python 3.11–3.14 之一，安装 `requirements\worker-scrapy.txt`（`scrapy==2.20.0`）；本版本在 Python 3.14 上验证。
- LingoFuse 运行时 DLL：`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`，放在 `deploy\` 或 Demo 的 `Binary\` 目录，不提交进 Git。
- 编译 Pascal 需要 Lazarus 2.x（FPC 3.2.2）与 Z 核心单元（`Z.Core` 等，来自本机 `X 盘根目录` 根目录，编译期复制到 `Temp\zcore`，不随仓库分发）。

## 快速开始（Windows）

1. **准备 Python 环境**（可放在 U 盘 zAI_Build 目录）：
   ```powershell
   python -m venv <zai-root>\envs\scrapy
   <zai-root>\envs\scrapy\Scripts\python.exe -m pip install -r requirements\worker-scrapy.txt
   ```
2. **写本地配置** `config\service.local.json`（已在 `.gitignore` 中）：
   ```json
   { "python_candidates": ["<zai-root>/envs/scrapy/Scripts/python.exe"] }
   ```
   不写时默认使用当前启动服务的 Python 解释器。
3. **启动服务**：
   ```powershell
   python crawl_lf_service.py
   ```
   日志写入 `logs\service.log`（标准输出/错误在 `logs\service_out.log`、`logs\service_err.log`）；pid 写入 `logs\service.pid`。
4. **自检**：
   ```powershell
   python tests\lf_client_smoke.py ipc:crawl
   python tests\lf_client_smoke.py ipc:crawl --shutdown-server
   ```
5. **编译并运行 Pascal Demo**（源码在 `demos\pascal\`，Q 盘工作副本在 `<demo-dir>`）：
   ```powershell
   lazbuild <demo-dir>\_1506_zCrawl_CLI\zCrawl_CLI.lpi
   lazbuild <demo-dir>\_1507_zCrawl_Studio\zCrawl_Studio.lpi
   <demo-dir>\Binary\_1506_zCrawl_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2
   <demo-dir>\Binary\_1507_zCrawl_Studio.exe --auto --mode=extract --pages=2
   ```
   客户端会自动查找 `<repo>\crawl_lf_service.py` 并拉起服务，可用 `--base=`、`--endpoint=`、`--no-start` 覆盖。

## 服务 API 摘要

请求为 LingoFuse call：`app=Crawl`，API 名如 `crawl.extract`，参数是 JSON 对象；响应统一为 `{ "ok": true, "v": 1, "api": "...", "data": {...}, "meta": {...} }` 或 `{ "ok": false, "v": 1, "error": {"code":"...","message":"...","detail":"..."} }`。

- `crawl.info` — 名称、版本、App、端点、后端与 Scrapy 版本、并发上限。
- `crawl.health` — `status`、`backend_ready`、`active`、`jobs`、`ok`、`failed`、`uptime_s`。
- `crawl.ping` — `{pong:true, ts}`。
- `crawl.fetch` — `{url, save_blob?, timeout_s?}`；返回状态码、最终 URL、HTML 长度/前若干字符，或 `save_blob=true` 时返回 `blob` 引用。
- `crawl.extract` — `{url | urls[], rules:[{name, selector, attr?, all?, regex?, join?}], follow?:{enabled, selector?, pattern?, max_pages?, same_domain?}, save_blob?, timeout_s?}`；返回 `items` 或 `items_blob`、`items_count`、`pages_crawled`、`duration_ms`。
- `crawl.links` — `{url, follow?:{selector?, pattern?, max_pages?, same_domain?}}`；返回去重后的链接列表、`pages_crawled`。
- `crawl.bye` — 客户端告别（不计入错误）。
- `crawl.shutdown` — 请求服务正常退出。

错误码：`BAD_REQUEST`、`INVALID_URL`、`INVALID_RULE`、`BACKEND_UNAVAILABLE`、`JOB_TIMEOUT`、`JOB_FAILED`、`TOO_MANY_URLS`、`BUSY`、`INTERNAL`。完整字段与示例见 `docs\API.md`。

## 仓库结构

- `crawl_lf_service.py` — 服务入口（LingoFuse App `Crawl`）。
- `src\crawllf\` — `config.py`、`proto.py`、`rules.py`、`worker.py`（Scrapy 子进程，Twisted 隔离）、`engine.py`（任务队列、信号量并发、超时、spool 清理）、`lfbridge.py`（LingoFuse Python 绑定封装）。
- `config\service.json` — 公共配置；`config\service.local.json` — 本机解释器路径（忽略提交）。
- `clients\pascal\` — Pascal 客户端库：`Crawl.Types`、`Crawl.Json`、`Crawl.Protocol`、`Crawl.Client`、`Crawl.Blob`、`Crawl.Service.Manager`、`Crawl.Facade` 与 `lf\` 绑定；正式副本另放 `E 盘 zCrawl-LF\clients\pascal\`。
- `demos\pascal\` — Demo 源码、说明与截图（1506 CLI、1507 Studio）。
- `tests\` — `lf_client_smoke.py`（10 项服务冒烟）。
- `deploy\` — 本地 DLL 目录（忽略提交）。
- `docs\` — `API.md`、`PASCAL_CLIENT.md`、`BUILD_AND_RUN.md`、`ECOSYSTEM.md`。
- `scripts\`、`source-data\`、`requirements\`、`LICENSES\`、`THIRD_PARTY_NOTICES.md`、`LICENSE`、`llms.txt`。

## 依赖关系

- Python 运行时依赖：`scrapy==2.20.0`（BSD-3-Clause）及其传递依赖（Twisted、lxml、parsel、w3lib、queuelib、itemadapter、itemloaders、protego、cssselect、PyDispatcher、service-identity、 cryptography 等，随 pip 安装）；服务端不依赖任何模型权重或 GPU。
- LingoFuse：Python 侧从本机已安装的 `lingofuse` 包导入绑定（MIT，作者 Lao Zhang，不随仓库分发），原生侧使用 `deploy\` 中四个 DLL（不随 Git 分发，由本机 LingoFuse 发行目录复制）；Pascal 侧使用 `clients\pascal\lf\lingofuse_import.pas` 与 `lingofuse_helper.pas`（MIT，未修改）。
- Pascal 编译依赖：FPC 3.2.2、Lazarus LCL（Demo 1507）、Z 核心单元（`Z.Core` 等，来自本机核心库，不随仓库分发）。
- 参考项目：zCaption-LF（服务骨架、Pascal 客户端单元风格与 Q 盘 Demo 布局）、zTTS / TTS-LF；上游 Scrapy 2.20.0（https://github.com/scrapy/scrapy）。

## 技术体系构成

- **S07 跨语言 RPC 与分布式系统** — LingoFuse 服务（App `Crawl`，端点 `ipc:crawl`）、JSON envelope v1 协议、Pascal 客户端 7 单元、服务自动拉起管理与零拷贝 Blob 映射。
- **网页抓取与结构化提取** — Scrapy 2.20.0 子进程 worker、CSS/XPath 规则提取、正则后处理、翻页/链接发现、并发信号量与任务超时、spool 大结果文件与哈希校验。

## 代码量统计

只统计仓库内源码文件（排除 `Binary`、`Temp`、`logs`、`deploy`、`spool`、`__pycache__`、配置文件与文档、图片）。统计口径：物理行数；代码行排除空行与纯注释行。

- 共 34 个代码文件，15,220 物理行，12,517 代码行。
- Pascal：22 个文件，13,681 物理行，11,174 代码行（客户端 7 单元、LingoFuse 绑定 2 单元、Demo 1506/1507 与 `CrawlDemo.Kit`、`demos\pascal\Common` 库副本）。
- Python：9 个文件，1,304 物理行，1,119 代码行（服务入口、`src\crawllf\*`、`tests\lf_client_smoke.py`）。
- PowerShell：2 个文件，68 物理行，57 代码行（`scripts\start_service.ps1`、`demos\pascal\build_demo.ps1`）。
- Lazarus 窗体：1 个文件，167 物理行（`zCrawlStudio.Form.lfm`）。

## AI 重生成成本假设估算

以下为假设性估算，不代表实际发生费用，代码不一定全部由 AI 生成。沿用保守口径：阅读按 20 倍输入 token、生成按 8 倍输出 token 计。

- 工程输入约 182,000 × 20 = 3,640,000 tokens；输出约 182,000 × 8 = 1,456,000 tokens。
- 低价编码套餐价格约 CNY 184 / 464k 源 token：约 CNY 72（USD 10）。
- 高档前沿模型价格约 CNY 395 / 464k 源 token：约 CNY 155（USD 22）。
- 另需人工审阅、U 盘虚拟环境搭建、真实站点抓取调试与多轮编译验证，均未计入上述金额。

## Demo 与真实截图

Demo 编号沿用 z 系列 Q 盘约定：1506 命令行、1507 Studio 图形界面；均基于真实站点 `https://quotes.toscrape.com/` 与真实 LingoFuse 服务运行。

**1506 zCrawl CLI** — 支持 `fetch`、`extract`、`links`、`blob` 四种模式，输出结果 JSON 与运行日志；`blob` 模式验证 spool 文件内存映射零拷贝。源码与实跑证据在 `demos\pascal\_1506_zCrawl_CLI\`、`<demo-dir>\Binary\_1506_*`。

**1507 zCrawl Studio** — LCL 图形界面（`.lfm` + `.pas` 成对，中文 14pt），可输入网址、选择抓取模式与最大页数并查看日志；`--auto` 自动运行并保存截图。

![zCrawl Studio demo 1507](demos/pascal/screenshots/1507_zCrawl_Studio_extract.png)

## 关于作者

**老张（Lao Zhang）** — 独立开发者，z 系列开源工具。

- QQ: 600585
- GitHub: [PassByYou888](https://github.com/PassByYou888)
- ModelScope: [PassByYou888](https://www.modelscope.cn/models/PassByYou888)
