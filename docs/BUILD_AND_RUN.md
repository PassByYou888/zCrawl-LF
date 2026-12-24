# zCrawl-LF 构建与运行

## 1. U 盘 zAI_Build 环境（已落地）

- venv：`<zai-root>\envs\scrapy`（Python 3.14.7 + `scrapy==2.20.0`）
- 上游源码：`<zai-root>\repos\scrapy`（Scrapy 2.20.0 tarball 解压）
- 真实爬取冒烟：`<zai-root>\tests\scrapy_smoke.py` → `SMOKE_OK items=100`（quotes.toscrape.com 10 页）

重建方法：

```powershell
python -m venv <zai-root>\envs\scrapy
<zai-root>\envs\scrapy\Scripts\python.exe -m pip install scrapy==2.20.0
<zai-root>\envs\scrapy\Scripts\python.exe <zai-root>\tests\scrapy_smoke.py
```

## 2. 服务端

```powershell
cd <repo>
python crawl_lf_service.py
```

`config\service.local.json`（忽略提交）：

```json
{ "python_candidates": ["<zai-root>/envs/scrapy/Scripts/python.exe"] }
```

冒烟：

```powershell
python tests\lf_client_smoke.py ipc:crawl
python tests\lf_client_smoke.py ipc:crawl --shutdown-server
```

## 3. Pascal 库与 Demo

- 库源码：`<repo>\clients\pascal\`（镜像 `E 盘 zCrawl-LF\clients\pascal\`）
- Q 盘 Demo：`<demo-dir>\`
- Z 核心单元：编译期从 `X 盘根目录` 根目录复制到 `<demo-dir>\Temp\zcore`（或 `<zcore>`）；FPC 无法用 `-FuX 盘根目录` 搜索网络盘根目录。
- 编译：

```powershell
lazbuild <demo-dir>\_1506_zCrawl_CLI\zCrawl_CLI.lpi
lazbuild <demo-dir>\_1507_zCrawl_Studio\zCrawl_Studio.lpi
```

- 运行：

```powershell
<demo-dir>\Binary\_1506_zCrawl_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2
<demo-dir>\Binary\_1507_zCrawl_Studio.exe --auto --mode=extract --pages=2 --shot=<demo-dir>\screenshots\1507_zCrawl_Studio_extract.png
```

## 4. 已知环境注意

- 本机 `R:` 为发布工作盘，`Q:` 为 Demo 盘，`E:` 为 Pascal 库盘，`U:` 为 zAI_Build 构建盘，`X:` 为知识库/核心库网络视图。
- 运行 GUI Demo 时，某些 shell 会等待 GUI 子进程退出而表现为「挂起」；自动化时用后台任务启动并轮询日志/截图。
- 不要用 `Halt()` 在 `try/finally` 中退出 LingoFuse 客户端；正常释放 Facade 后自然退出。