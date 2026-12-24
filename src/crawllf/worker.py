# -*- coding: utf-8 -*-
"""Scrapy worker process for zCrawl-LF.

Runs one crawl job in an isolated process (Twisted reactor is not
restartable, and a crash in a site parser must never take the service down).

Usage::

    python -m crawllf.worker <job.json> <result.json>
"""

from __future__ import annotations

import json
import os
import re
import sys
import time
from typing import Any, Dict, List
from urllib.parse import urljoin, urlparse

import scrapy
from scrapy.crawler import CrawlerProcess
from scrapy import signals


def _apply_regex(value: str, pattern: str) -> Any:
    try:
        m = re.search(pattern, value)
    except re.error:
        return value
    if not m:
        return None
    if m.groups():
        return m.group(1)
    return m.group(0)


def _extract_field(response: scrapy.http.Response, rule: Dict[str, Any]) -> Any:
    sel = rule["selector"]
    attr = rule.get("attr")
    take_all = bool(rule.get("all", False))
    is_xpath = sel.startswith("/") or sel.startswith("(")
    if is_xpath:
        q = sel
        if attr and "/@" not in q:
            q = q + "/@" + attr if not q.endswith("/@") else q + attr
        nodes = response.xpath(q)
    else:
        q = sel
        if attr and "::" not in q:
            q = q + "::attr(" + attr + ")"
        nodes = response.css(q)
    if take_all:
        values = [v for v in nodes.getall() if v is not None]
    else:
        v = nodes.get()
        values = [] if v is None else [v]
    if rule.get("regex"):
        values = [x for x in (_apply_regex(v, rule["regex"]) for v in values) if x is not None]
    if take_all:
        return values
    if not values:
        return None
    return values[0]


class JobSpider(scrapy.Spider):
    name = "zcrawl_job"

    def __init__(self, job: Dict[str, Any], collector: List[Dict[str, Any]], stats: Dict[str, Any], *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.job = job
        self.collector = collector
        self.stats = stats
        self.start_urls = list(job["urls"])
        self.allowed_domains = []
        if job.get("follow", {}).get("same_domain"):
            doms = []
            for u in self.start_urls:
                host = (urlparse(u).hostname or "").lower()
                if host and host not in doms:
                    doms.append(host)
            self.allowed_domains = doms
        self.pages = 0
        self.max_pages = int(job.get("follow", {}).get("max_pages", 1)) if job.get("follow", {}).get("enabled") else 1
        self.pages_scheduled = len(self.start_urls)
        self.max_items = int(job.get("max_items", 500))

    def parse(self, response):
        self.pages += 1
        mode = self.job["mode"]
        base = {
            "_url": response.url,
            "_status": int(response.status),
            "_depth": int(response.meta.get("depth", 0)),
        }

        if mode == "fetch":
            title = response.css("title::text").get() or ""
            rec = dict(base)
            rec.update(
                {
                    "url": response.url,
                    "status": int(response.status),
                    "title": title.strip(),
                    "html": response.text,
                    "html_bytes": len(response.body),
                    "links_count": len(response.css("a::attr(href)").getall()),
                    "content_type": response.headers.get("Content-Type", b"").decode("latin-1", errors="replace"),
                }
            )
            self.collector.append(rec)
            return

        if mode == "links":
            sel = self.job.get("follow", {}).get("selector", "a::attr(href)")
            if sel.startswith("/") or sel.startswith("("):
                hrefs = response.xpath(sel).getall()
                texts = response.xpath(sel.rsplit("/", 1)[0] + "/text()").getall() if "/@" in sel else []
            else:
                hrefs = response.css(sel).getall()
                texts = response.css(sel.split("::")[0] + " ::text").getall() if "::attr" in sel else []
            pat = self.job.get("follow", {}).get("pattern")
            rx = re.compile(pat) if pat else None
            links = []
            seen = set()
            for i, h in enumerate(hrefs):
                h = (h or "").strip()
                if not h or h.startswith(("javascript:", "mailto:", "#", "data:")):
                    continue
                absolute = urljoin(response.url, h)
                if not absolute.startswith(("http://", "https://")):
                    continue
                if rx and not rx.search(absolute):
                    continue
                if absolute in seen:
                    continue
                seen.add(absolute)
                text = texts[i].strip() if i < len(texts) and texts[i] else ""
                links.append({"url": absolute, "text": text})
            rec = dict(base)
            rec["links"] = links
            self.collector.append(rec)
            yield from self._follow_links(response, [l["url"] for l in links])
            return

        # mode == "extract"
        rec = dict(base)
        for rule in self.job.get("rules", []):
            rec[rule["name"]] = _extract_field(response, rule)
        self.collector.append(rec)

        if len(self.collector) >= self.max_items:
            self.crawler.engine.close_spider(self, "max_items")
            return
        yield from self._follow_links(response, None)

    def _follow_links(self, response, urls):
        follow = self.job.get("follow", {})
        if not follow.get("enabled"):
            return
        if self.pages_scheduled >= self.max_pages:
            return
        if urls is None:
            sel = follow.get("selector", "a::attr(href)")
            if sel.startswith("/") or sel.startswith("("):
                urls = response.xpath(sel).getall()
            else:
                urls = response.css(sel).getall()
        pat = follow.get("pattern")
        rx = re.compile(pat) if pat else None
        my_host = (urlparse(response.url).hostname or "").lower()
        sent = 0
        for h in urls:
            h = (h or "").strip()
            if not h or h.startswith(("javascript:", "mailto:", "#", "data:")):
                continue
            absolute = urljoin(response.url, h)
            if not absolute.startswith(("http://", "https://")):
                continue
            if follow.get("same_domain", True):
                host = (urlparse(absolute).hostname or "").lower()
                if host != my_host and host not in (self.allowed_domains or []):
                    continue
            if rx and not rx.search(absolute):
                continue
            if self.pages_scheduled >= self.max_pages:
                break
            self.pages_scheduled += 1
            sent += 1
            yield response.follow(absolute, callback=self.parse, dont_filter=False)
            if sent >= 100:
                break


def run_job(job: Dict[str, Any], result_path: str) -> int:
    started = time.time()
    collector: List[Dict[str, Any]] = []
    spider_stats: Dict[str, Any] = {}
    settings = {
        "LOG_LEVEL": "ERROR",
        "LOG_ENABLED": True,
        "ROBOTSTXT_OBEY": bool(job.get("obey_robots", False)),
        "DOWNLOAD_TIMEOUT": float(job.get("timeout_s", 20)),
        "USER_AGENT": job.get("user_agent") or "zCrawl-LF/0.1",
        "DEFAULT_REQUEST_HEADERS": dict(job.get("headers") or {}),
        "DOWNLOAD_DELAY": float(job.get("download_delay_s", 0.0)),
        "CONCURRENT_REQUESTS": 8,
        "CONCURRENT_REQUESTS_PER_DOMAIN": 4,
        "RETRY_TIMES": 1,
        "TELNETCONSOLE_ENABLED": False,
        "MEMUSAGE_ENABLED": False,
        "COOKIES_ENABLED": True,
        "REDIRECT_ENABLED": True,
        "CLOSESPIDER_ITEMCOUNT": int(job.get("max_items", 500)),
        "FEED_EXPORT_ENCODING": "utf-8",
    }
    process = CrawlerProcess(settings=settings)
    crawler = process.create_crawler(JobSpider)

    def _on_spider_closed(spider, reason):
        spider_stats["close_reason"] = reason
        spider_stats["pages_crawled"] = int(getattr(spider, "pages", 0))

    crawler.signals.connect(_on_spider_closed, signal=signals.spider_closed)
    process.crawl(crawler, job=job, collector=collector, stats=spider_stats)
    process.start()

    mode = job["mode"]
    if mode == "fetch":
        data: Dict[str, Any] = collector[0] if collector else {"url": job["urls"][0], "status": 0, "html": "", "error": "no response"}
        data["pages_crawled"] = spider_stats.get("pages_crawled", len(collector))
    elif mode == "links":
        links: List[Dict[str, str]] = []
        seen = set()
        for rec in collector:
            for l in rec.get("links", []):
                if l["url"] not in seen:
                    seen.add(l["url"])
                    links.append(l)
        data = {"links": links, "links_count": len(links), "pages_crawled": spider_stats.get("pages_crawled", len(collector))}
    else:
        data = {"items": collector, "items_count": len(collector), "pages_crawled": spider_stats.get("pages_crawled", 0)}
    data["close_reason"] = spider_stats.get("close_reason", "")
    data["elapsed_ms"] = round((time.time() - started) * 1000.0, 1)
    with open(result_path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.stderr.write("usage: python -m crawllf.worker <job.json> <result.json>\n")
        raise SystemExit(2)
    with open(sys.argv[1], "r", encoding="utf-8-sig") as fh:
        _job = json.load(fh)
    os.environ.setdefault("PYTHONIOENCODING", "utf-8")
    raise SystemExit(run_job(_job, sys.argv[2]))