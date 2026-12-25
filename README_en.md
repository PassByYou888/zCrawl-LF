# zCrawl-LF

> **Z-series open-source navigation**: this project is part of the Z-series open-source ecosystem. Project entry [zpascal.net/](https://zpascal.net/) · Capability and download overview [zpascal.net](https://zpascal.net/) · Desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub [@PassByYou888](https://github.com/PassByYou888) · Feedback [Issues](https://github.com/PassByYou888/zCrawl-LF/issues)

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

**A local web-crawling service for Pascal: give it URLs and rules, get structured items, page links or raw HTML. Scrapy does the crawling, LingoFuse carries the cross-language IPC, and large results travel through spool files mapped with `MapViewOfFile`.**

zCrawl-LF is a standalone repository in the **z** series. A resident Python process (LingoFuse App `Crawl`, endpoint `ipc:crawl`) wraps Scrapy 2.20.0 behind a small JSON API: `crawl.info`, `crawl.health`, `crawl.ping`, `crawl.fetch`, `crawl.extract`, `crawl.links`, `crawl.bye`, `crawl.shutdown`. Every job runs in its own child process (`python -m crawllf.worker`) so Twisted's reactor never has to restart inside the service, and the engine caps concurrency, job timeout and spool lifetime.

The Pascal client consists of seven `Crawl.*.pas` units and ships with 13 verified demos: CLI 1506, LCL Studio 1507, ten real-world LCL apps 1559–1568, and Delphi compatibility demo 1569. The protocol is language-neutral from day one: a JSON envelope plus a blob reference (`{path,name,size,sha256,mime}`) when `save_blob=true`; clients in other languages only need to map the same file, so adding C++, Go, Rust, C# and the rest does not touch the service.

## Verified in this release

All numbers come from real runs on one Windows x64 machine on 2026-12-25:

- `<zai-root>\tests\scrapy_smoke.py` crawled `https://quotes.toscrape.com/` (10 pages, 100 quotes) with Scrapy 2.20.0 on Python 3.14 → `SMOKE_OK items=100`.
- `python tests\lf_client_smoke.py ipc:crawl` → `SMOKE PASS passed=10/10` (info, health, ping, fetch, fetch+blob, extract, extract+blob, links, invalid URL, invalid rule).
- Pascal CLI demo 1506: `fetch`, `extract`, `links`, `blob` all printed `DEMO_OK`; `blob` logged `zero-copy map OK: mapped=True size=11064`.
- Pascal Studio demo 1507 `--auto --mode=extract --pages=2` → `items=2 pages=2`, `DEMO_OK`, screenshot `True 996x719`, Chinese UI rendered correctly.
- 2026-12-25 backfill: real-world GUI demos 1559–1568 all `DEMO_OK`, Delphi compat 1569 `DELPHI_COMPAT_OK`; see `demos/pascal/LEDGER.md` and `demos/pascal/screenshots/`.
- FPC 3.2.2 + Lazarus `lazbuild` built both demo projects with exit code 0.
- `python -m compileall src crawl_lf_service.py` passed.

Zero-copy here means spool file plus client memory mapping; it is not an ABI-level shared-memory channel, and we state that boundary plainly.

## Requirements

- Windows x64 (the zero-copy view uses Windows file mapping; other OSes fall back to reading into memory).
- Python 3.11–3.14 with `requirements\worker-scrapy.txt` (`scrapy==2.20.0`); verified on Python 3.14.
- LingoFuse runtime DLLs (`LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, `mimalloc-redirect.dll`) copied from a local LingoFuse distribution into `deploy\` (not committed).
- FPC 3.2.2 / Lazarus and the Z core units (`Z.Core` etc., copied at build time from the local core library, not redistributed).

## Quick start (Windows)

1. Create a worker venv (zAI_Build directory on drive U in our setup):
   ```powershell
   python -m venv <zai-root>\envs\scrapy
   <zai-root>\envs\scrapy\Scripts\python.exe -m pip install -r requirements\worker-scrapy.txt
   ```
2. Write `config\service.local.json` (git-ignored):
   ```json
   { "python_candidates": ["<zai-root>/envs/scrapy/Scripts/python.exe"] }
   ```
3. Start the service: `python crawl_lf_service.py` (logs in `logs\service.log`, pid in `logs\service.pid`).
4. Self-test:
   ```powershell
   python tests\lf_client_smoke.py ipc:crawl
   python tests\lf_client_smoke.py ipc:crawl --shutdown-server
   ```
5. Build and run the Pascal demos (working copy on drive Q):
   ```powershell
   lazbuild <demo-dir>\_1506_zCrawl_CLI\zCrawl_CLI.lpi
   lazbuild <demo-dir>\_1507_zCrawl_Studio\zCrawl_Studio.lpi
   <demo-dir>\Binary\_1506_zCrawl_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2
   <demo-dir>\Binary\_1507_zCrawl_Studio.exe --auto --mode=extract --pages=2
   ```

## API summary

Requests are LingoFuse calls to app `Crawl` with a JSON object; responses are `{ok,v,api,data,meta}` or `{ok:false,v,error:{code,message,detail}}`.

- `crawl.info`, `crawl.health`, `crawl.ping` — service identity, readiness/metrics, liveness.
- `crawl.fetch` — `{url, save_blob?, timeout_s?}`.
- `crawl.extract` — `{url|urls[], rules:[{name,selector,attr?,all?,regex?,join?}], follow?:{enabled,selector?,pattern?,max_pages?,same_domain?}, save_blob?, timeout_s?}`.
- `crawl.links` — `{url, follow?:{selector?,pattern?,max_pages?,same_domain?}}`.
- `crawl.bye`, `crawl.shutdown` — client goodbye and graceful exit.

Error codes: `BAD_REQUEST`, `INVALID_URL`, `INVALID_RULE`, `BACKEND_UNAVAILABLE`, `JOB_TIMEOUT`, `JOB_FAILED`, `TOO_MANY_URLS`, `HTTP_ERROR`, `BUSY`, `INTERNAL`. See `docs\API.md` for details.

## Repository layout

- `crawl_lf_service.py` — LingoFuse service entry.
- `src\crawllf\` — `config.py`, `proto.py`, `rules.py`, `worker.py`, `engine.py`, `lfbridge.py`.
- `clients\pascal\` — `Crawl.*.pas` plus `lf\lingofuse_import.pas` and `lingofuse_helper.pas` (mirrored to `zCrawl-LF\clients\pascal\`).
- `demos\pascal\` — CLI 1506, Studio 1507, shared demo kit, README/LEDGER, screenshot.
- `tests\lf_client_smoke.py` — 10-check service smoke test.
- `docs\` — `API.md`, `PASCAL_CLIENT.md`, `BUILD_AND_RUN.md`, `ECOSYSTEM.md`.
- `scripts\start_service.ps1`, `source-data\README.md`, `requirements\`, `LICENSES\`.

## Dependencies

- Python: `scrapy==2.20.0` (BSD-3-Clause) and its transitive dependencies installed by pip; no model weights, no GPU.
- LingoFuse: the local `lingofuse` Python package, four native DLLs in `deploy\`, and the two MIT Pascal binding units under `clients\pascal\lf\` (unmodified).
- Pascal: FPC 3.2.2, Lazarus LCL for Studio 1507, Z core units from the local core library.
- Related projects: zCaption-LF (service skeleton, Pascal unit style, Q-drive demo layout), zTTS / TTS-LF; upstream Scrapy 2.20.0 (https://github.com/scrapy/scrapy).

## Technical systems

- **S07 Cross-Language RPC and Distributed System** — LingoFuse service (`Crawl`, `ipc:crawl`), JSON envelope v1, seven Pascal client units, attach-or-start manager, zero-copy blob view.
- **Web crawling and structured extraction** — Scrapy 2.20.0 child-process worker, CSS/XPath rule extraction, regex and join post-processing, pagination/link discovery, concurrency semaphore and job timeout, hashed spool files.

## Code statistics

Tracked source files only; runtime folders (`Binary`, `Temp`, `logs`, `deploy`, `spool`), docs, config and images excluded. Physical lines; code lines exclude blank and comment-only lines.

- 34 code files, 15,220 physical lines, 12,517 code lines in total.
- Pascal: 22 files, 13,681 physical lines, 11,174 code lines (7 client units, 2 LingoFuse binding units, demos 1506/1507, `CrawlDemo.Kit`, and the `demos\pascal\Common` library copies).
- Python: 9 files, 1,304 physical lines, 1,119 code lines.
- PowerShell: 2 files, 68 physical lines, 57 code lines.
- Lazarus form: 1 file, 167 physical lines.

## Hypothetical AI regeneration cost estimate

This is a hypothetical estimate for regenerating the tracked code from scratch with a large language model; it is not a record of actual spending and does not claim all code was AI-generated. Conservative convention: reading at 20x input tokens, generation at about 8x output tokens.

- Engineering input about 182,000 × 20 = 3,640,000 tokens; output about 182,000 × 8 = 1,456,000 tokens.
- Low-cost coding-plan rate (about CNY 184 per 464k source tokens): about CNY 72 (USD 10).
- Upper-tier frontier rate (about CNY 395 per 464k source tokens): about CNY 155 (USD 22).
- Human review, U-drive venv setup, live-site debugging and multiple compile/run rounds are not included.

## Demos and real screenshots

Demo numbers follow the z-series Q-drive convention: 1506 console, 1507 Studio. Both run against the real `https://quotes.toscrape.com/` site through the real LingoFuse service.

**1506 zCrawl CLI** — four modes `fetch`, `extract`, `links`, `blob`; writes a result JSON and run log; `blob` verifies the zero-copy spool mapping.

**1507 zCrawl Studio** — LCL window built from paired `.lfm` + `.pas` (Chinese UI, 14pt body); accepts URL, mode and max pages, shows the log, and `--auto` runs and saves a screenshot.

![zCrawl Studio demo 1507](demos/pascal/screenshots/1507_zCrawl_Studio_extract.png)

## About the author

**Lao Zhang** — independent developer, z-series open-source tools.

- QQ: 600585
- GitHub: [PassByYou888](https://github.com/PassByYou888)
- ModelScope: [PassByYou888](https://www.modelscope.cn/models/PassByYou888)
