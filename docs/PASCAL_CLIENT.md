# zCrawl-LF Pascal 客户端

库源码：`<repo>\clients\pascal\`；正式副本：`E 盘 zCrawl-LF\clients\pascal\`；Demo 内副本：`<demo-dir>\Common\`（由 `clients\pascal\` 复制）。

## 单元

- `Crawl.Types.pas` — 常量、记录：`TCRAWLServiceInfo`、`TCRAWLHealth`、`TCRAWLBlobRef`、`TCRAWLFetchResult`、`TCRAWLExtractResult`、`TCRAWLLinksResult`。
- `Crawl.Json.pas` — `TZ_JsonObject` 辅助与 `CRAWLJsonArrayText`。
- `Crawl.Protocol.pas` — 请求包装与响应解析。
- `Crawl.Client.pas` — `TCrawlClient`：`Connect`、`Sync`、`Disconnect`、`ServicePresent`、`WaitForApi`、`Ping`、`CallRaw`、`CallRawText`、`CallRawParams`、`Info`、`Health`、`Fetch`、`Extract`、`ExtractUrl`、`Links`、`LinksUrl`、`Bye`、`Shutdown`。
- `Crawl.Blob.pas` — `TCrawlBlobView`：Windows `CreateFileW` + `GetFileSize` + `CreateFileMappingW` + `MapViewOfFile` 零拷贝映射；非 Windows 退化为读入内存。`OpenRef(BlobRef)` 打开映射。
- `Crawl.Service.Manager.pas` — `TCrawlServiceManager`：查找 `crawl_lf_service.py` 与解释器、`TShellRunner` 启动服务、`EnsureRunning`。
- `Crawl.Facade.pas` — `TCrawlFacade`：`EnsureService`、`Info`、`Health`、`Fetch`、`Extract`、`ExtractUrl`、`Links`、`LinksUrl`、`StopService`。
- `lf\lingofuse_import.pas`、`lf\lingofuse_helper.pas` — LingoFuse Pascal 绑定（MIT，未修改）。

## 最小用法

```pascal
uses Crawl.Facade, Crawl.Types, Crawl.Blob;

var F: TCrawlFacade; E: TCRAWLExtractResult; B: TCrawlBlobView;
begin
  F := TCrawlFacade.Create;
  try
    F.EnsureService;                     // 找到并拉起本地服务
    E := F.ExtractUrl('https://quotes.toscrape.com/', [], True); // 示例：规则为空时返回基本信息
    // 正式提取请构造 TCRAWLRule 数组并调用 ExtractUrl(url, rules, saveBlob)
  finally
    F.Free;
  end;
end;
```

说明：`TCrawlFacade.ExtractUrl` 的规则数组类型与字段以 `Crawl.Types.pas` 为准（`name/selector/attr/all/regex/join`）。

## 零拷贝读取 Blob

```pascal
var View: TCrawlBlobView;
begin
  if View.OpenRef(E.ItemsBlob) then
  try
    // View.Data / View.Size 指向映射内存，只读使用
  finally
    View.Close;
  end;
end;
```

Demo 1506 的 `blob` 模式实跑日志：`zero-copy map OK: mapped=True size=11064 ptr=0x00000000056D0000 path=<repo>/spool/blob_e2b927bab6d7.html`。

## 编译

```powershell
fpc -Mobjfpc -Sh -Fu<zcore> -Fu <repo>\clients\pascal -Fu <repo>\clients\pascal\lf `
  -FU <repo>\Temp\dcu\client Crawl.Facade.pas
```

`<zcore>` 为从 `X 盘根目录` 根目录复制的 Z 核心单元（编译期本地暂存）。

## 已知小问题

- `TCrawlClient.Extract/Fetch` 返回的 `WallMs` 在日志中显示 `0.00s wall`（实际请求耗时正常，服务端 `meta.elapsed_ms` 正确）；后续版本修正。