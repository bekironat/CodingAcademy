#!/usr/bin/env python3
"""Collects each subject's news feeds into one small JSON file per subject.

    python3 tools/news/collect_news.py --out build/news [--previous build/previous] [subject ...]

Reads the `news` sources in Content/<id>/subject.json (RSS, Atom or GitHub releases), keeps the
newest items from the last 90 days, and writes build/news/<id>.json in the format the app reads
(docs/content-spec/SPEC.md §13). The daily "Collect news" workflow uploads the files to the
`news` GitHub Release, so the app fetches one small file per subject instead of every feed.

Each item keeps only a title, link, source, date, kind and a plain-text excerpt of at most 300
characters: the app links to the article and never copies it. A source that fails is skipped
with a warning, and its items from the previous run (--previous) are kept, so one broken feed
never empties a subject's news. Standard library only.
"""

import argparse
import datetime as dt
import email.utils
import gzip
import hashlib
import html
import json
import os
import re
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "Content"
FORMAT = 1
MAX_AGE_DAYS = 90
MAX_ITEMS = 40
MAX_PER_SOURCE = 15
EXCERPT = 300
USER_AGENT = "CodingAcademyNews/1 (+https://github.com/bekironat/CodingAcademy)"
ATOM = "{http://www.w3.org/2005/Atom}"


class _Text(HTMLParser):
    def __init__(self):
        super().__init__()
        self.parts, self.skip = [], 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style"):
            self.skip += 1
        elif tag in ("p", "br", "li", "h1", "h2", "h3", "div"):
            self.parts.append(" ")

    def handle_endtag(self, tag):
        if tag in ("script", "style") and self.skip:
            self.skip -= 1

    def handle_data(self, data):
        if not self.skip:
            self.parts.append(data)


def plain(text):
    """HTML or Markdown-ish text → one line of plain text."""
    if not text:
        return ""
    parser = _Text()
    try:
        parser.feed(text)
        parser.close()
        text = "".join(parser.parts)
    except Exception:
        text = re.sub(r"<[^>]+>", " ", text)
    text = html.unescape(text)
    text = re.sub(r"!\[[^\]]*\]\([^)]*\)", "", text)          # Markdown images
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)      # Markdown links
    text = re.sub(r"[#*_`>]+", "", text)
    return re.sub(r"\s+", " ", text).strip()


def excerpt(text):
    text = plain(text)
    if len(text) <= EXCERPT:
        return text
    cut = text[:EXCERPT - 1].rsplit(" ", 1)[0].rstrip(",;:.-")
    return cut + "…"


def parse_date(value):
    if not value:
        return None
    value = value.strip()
    try:
        d = dt.datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        try:
            d = email.utils.parsedate_to_datetime(value)
        except (TypeError, ValueError):
            return None
    if d.tzinfo is None:
        d = d.replace(tzinfo=dt.timezone.utc)
    return d.astimezone(dt.timezone.utc)


def fetch(url, accept="*/*"):
    headers = {"User-Agent": USER_AGENT, "Accept": accept}
    token = os.environ.get("GITHUB_TOKEN")
    if token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = resp.read()
    # Some servers send gzip even when it wasn't asked for.
    return gzip.decompress(data) if data[:2] == b"\x1f\x8b" else data


def text_of(el, *names):
    for name in names:
        child = el.find(name)
        if child is not None and (child.text or "").strip():
            return child.text.strip()
    return ""


def parse_feed(data):
    """RSS 2.0 or Atom → [{title, link, date, summary}]."""
    root = ET.fromstring(data)
    items = []
    if root.tag == ATOM + "feed":
        for entry in root.findall(ATOM + "entry"):
            link = ""
            for l in entry.findall(ATOM + "link"):
                if l.get("rel", "alternate") == "alternate" and l.get("href"):
                    link = l.get("href")
                    break
            items.append({
                "title": text_of(entry, ATOM + "title"),
                "link": link,
                "date": parse_date(text_of(entry, ATOM + "published", ATOM + "updated")),
                "summary": text_of(entry, ATOM + "summary", ATOM + "content"),
            })
    else:
        channel = root.find("channel")
        for item in (channel if channel is not None else root).findall("item"):
            items.append({
                "title": text_of(item, "title"),
                "link": text_of(item, "link"),
                "date": parse_date(text_of(item, "pubDate", "{http://purl.org/dc/elements/1.1/}date")),
                "summary": text_of(item, "description", "{http://purl.org/rss/1.0/modules/content/}encoded"),
            })
    return items


def github_releases(repo):
    data = json.loads(fetch("https://api.github.com/repos/%s/releases?per_page=20" % repo,
                            "application/vnd.github+json"))
    items = []
    for rel in data:
        if rel.get("draft") or rel.get("prerelease"):
            continue
        items.append({
            "title": (rel.get("name") or rel.get("tag_name") or "").strip(),
            "link": rel.get("html_url", ""),
            "date": parse_date(rel.get("published_at") or rel.get("created_at")),
            "summary": rel.get("body") or "",
        })
    return items


def item_id(link):
    return hashlib.sha256(link.encode("utf-8")).hexdigest()[:16]


def collect(subject, sources, previous, now):
    cutoff = now - dt.timedelta(days=MAX_AGE_DAYS)
    kinds = {"official": "post", "release": "release", "community": "community"}
    items, warnings, ok = [], [], 0
    for source in sources:
        name = source["name"]
        try:
            if source["kind"] == "githubReleases":
                raw = github_releases(source["repo"])
            else:
                raw = parse_feed(fetch(source["url"], "application/atom+xml, application/rss+xml, application/xml;q=0.9, */*;q=0.5"))
            ok += 1
        except (urllib.error.URLError, ET.ParseError, ValueError, OSError) as error:
            warnings.append("%s: %s skipped (%s)" % (subject, name, error))
            raw = None
        if raw is None:
            items.extend(i for i in previous if i.get("source") == name)
            continue
        kept = 0
        for entry in sorted(raw, key=lambda e: e["date"] or cutoff, reverse=True):
            link, title = entry["link"].strip(), plain(entry["title"])
            if not title or not link.startswith("https://") or entry["date"] is None or entry["date"] < cutoff:
                continue
            items.append({
                "id": item_id(link),
                "title": title[:200],
                "link": link,
                "source": name,
                "kind": kinds[source["category"]],
                "date": entry["date"].strftime("%Y-%m-%dT%H:%M:%SZ"),
                "excerpt": excerpt(entry["summary"]),
            })
            kept += 1
            if kept == MAX_PER_SOURCE:
                break
    seen, unique = set(), []
    for item in sorted(items, key=lambda i: i["date"], reverse=True):
        if item["id"] in seen or parse_date(item["date"]) < cutoff:
            continue
        seen.add(item["id"])
        unique.append(item)
    return unique[:MAX_ITEMS], warnings, ok


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--out", required=True, help="folder for <id>.json")
    ap.add_argument("--previous", help="folder with the last published <id>.json files")
    ap.add_argument("subjects", nargs="*", help="subject IDs (default: every subject with news sources)")
    args = ap.parse_args(argv)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    now = dt.datetime.now(dt.timezone.utc)
    all_warnings, wrote = [], 0
    for folder in sorted(p for p in CONTENT.iterdir() if (p / "subject.json").exists()):
        meta = json.loads((folder / "subject.json").read_text(encoding="utf-8"))
        sid, sources = meta["id"], meta.get("news") or []
        if not sources or (args.subjects and sid not in args.subjects):
            continue
        previous = []
        if args.previous and (Path(args.previous) / (sid + ".json")).exists():
            try:
                previous = json.loads((Path(args.previous) / (sid + ".json")).read_text(encoding="utf-8")).get("items", [])
            except ValueError:
                previous = []
        items, warnings, ok = collect(sid, sources, previous, now)
        all_warnings += warnings
        feed = {"format": FORMAT, "subject": sid, "updated": now.strftime("%Y-%m-%dT%H:%M:%SZ"), "items": items}
        (out / (sid + ".json")).write_text(json.dumps(feed, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print("%s: %d items from %d of %d sources" % (sid, len(items), ok, len(sources)))
        wrote += 1
    for warning in all_warnings:
        print("warning: " + warning, file=sys.stderr)
        if os.environ.get("GITHUB_ACTIONS"):
            print("::warning::" + warning)
    return 0 if wrote else 1


if __name__ == "__main__":
    sys.exit(main())
