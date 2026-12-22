#!/usr/bin/env python3
"""Coding Academy content tool.

Checks, indexes, imports and versions subject packages (Content/<id>/) as described in
docs/content-spec/SPEC.md. Standard library only; runs on Python 3.9 or later.

    python3 tools/content/academy_content.py status
    python3 tools/content/academy_content.py check [IDS...] [--draft]
    python3 tools/content/academy_content.py index
    python3 tools/content/academy_content.py lock ID
    python3 tools/content/academy_content.py bump ID major|minor|patch --note "..."
    python3 tools/content/academy_content.py new ID --name NAME --fence LANG
    python3 tools/content/academy_content.py import SRC_DIR [--replace] [--allow-removed]
    python3 tools/content/academy_content.py pack --out DIR --base-url URL [--previous CATALOG]
    python3 tools/content/academy_content.py sign CATALOG   (needs the `cryptography` package)

The app's own parser (Packages/StudyCore, `swift test`) stays the final word. This tool mirrors
its rules closely enough to catch layout mistakes and lost progress before you build.
"""

import argparse
import base64
import datetime
import hashlib
import json
import os
import re
import shutil
import sys
import unicodedata
import zlib
from pathlib import Path

SPEC_VERSION = 1
# Format of catalog.json and of the .pack files the app downloads (SPEC §12). Raise it only for
# changes old apps can't read; they then keep the content they have.
PACK_FORMAT = 1
ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "Content"
SPEC_DIR = ROOT / "docs" / "content-spec"
TEMPLATE_DIR = SPEC_DIR / "templates" / "subject"
MANIFEST = CONTENT / "languages.json"

TRACK_KINDS = ["intro", "cheatsheet", "interview", "deepDive"]
TRACK_FILES = {"intro": "intro.md", "cheatsheet": "cheatsheet.md", "interview": "interview.md",
               "deepDive": "deep-dive.md"}
EXTRA_FILES = {"answers": "deep-dive-answers.md", "exercises": "deep-dive-exercises.md",
               "cardExamples": "deep-dive-card-examples.md"}
KEYPOINTS_FILE = "interview-keypoints.md"
PACKAGE_FILES = {"subject.json", "CHANGELOG.md", "ids.lock.json", "outcomes.json", "placement.md", KEYPOINTS_FILE,
                 *TRACK_FILES.values(), *EXTRA_FILES.values()}
WORDS_PER_MINUTE = {"intro": 40, "cheatsheet": 80, "interview": 45, "deepDive": 30}
COLORS = {"red", "orange", "yellow", "green", "mint", "teal", "cyan", "blue", "indigo", "purple",
          "pink", "brown"}
CATEGORIES = {"language", "fundamentals", "engine"}
GOALS = {"interview", "switch", "systems", "backend", "fundamentals"}
AREA_TAGS = {"core", "systems", "backend", "interview"}
SKIP_TITLES = {"contents"}
REFERENCE_TITLES = {"how to use this guide", "references", "further reading"}
DEEP_DIVE_SECTIONS = ["you will be able to", "why this matters", "key definitions", "how it works",
                      "walk through", "pitfall", "verify it", "check your understanding",
                      "discussion question", "summary"]
# Warnings a subject can turn off with "lint": {"skip": [...]} in subject.json.
LINT_CODES = {"anchor", "title-label", "unit-length", "code-fence", "deep-dive-sections", "interview-answer",
              "placement-coverage", "extra-file"}
ID_RE = re.compile(r"^[a-z][a-z0-9-]{0,23}$")
SEMVER_RE = re.compile(r"^(\d+)\.(\d+)\.(\d+)$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
HEADING_RE = re.compile(r"^ {0,3}(#{1,6})(?:[ \t]+(.*?))?(?:[ \t]+#+)?[ \t]*$")
FENCE_RE = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
ANCHOR_RE = re.compile(r'<a\s+(?:id|name)\s*=\s*"([^"]+)"')
CHECKBOX_RE = re.compile(r"^([-*+])[ \t]+\[([ xX])\][ \t]+")
ORDERED_RE = re.compile(r"^\d{1,9}[.)][ \t]+")


# ---------------------------------------------------------------------------------------------
# Markdown scanning (just enough of CommonMark to mirror the app's catalog builder)

def slug(text):
    """Slugger.baseSlug from MarkdownCore."""
    out = []
    for ch in text.lower():
        cat = unicodedata.category(ch)
        if cat[0] in "LMN" or cat == "Pc":
            out.append(ch)
        elif ch == " ":
            out.append("-")
        elif ch == "-":
            out.append(ch)
    return "".join(out)


def plain(text):
    """Inline Markdown to plain text: links, code spans, emphasis and HTML tags removed."""
    text = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"</?(?:a|b|i|em|strong|code|kbd|sup|sub|span|br)\b[^>]*>", "", text)
    text = text.replace("`", "")
    text = re.sub(r"\*\*|__|\*", "", text)
    return text.strip()


class Heading:
    __slots__ = ("level", "raw", "text", "line")

    def __init__(self, level, raw, line):
        self.level, self.raw, self.text, self.line = level, raw, plain(raw), line


class Doc:
    """A Markdown file as lines, with headings and the lines that are inside fenced code."""

    def __init__(self, text):
        self.lines = text.split("\n")
        self.in_code = [False] * len(self.lines)
        self.headings = []
        fence = None
        for n, line in enumerate(self.lines):
            m = FENCE_RE.match(line)
            if fence:
                self.in_code[n] = True
                if m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence) and not m.group(2).strip():
                    fence = None
                continue
            if m and not (m.group(1)[0] == "`" and "`" in m.group(2)):
                fence = m.group(1)
                self.in_code[n] = True
                continue
            h = HEADING_RE.match(line)
            if h:
                self.headings.append(Heading(len(h.group(1)), (h.group(2) or "").strip(), n))
        self.open_fence = fence

    def fence_languages(self):
        langs = {}
        for n, line in enumerate(self.lines):
            m = FENCE_RE.match(line)
            if m and (n == 0 or not self.in_code[n - 1] or self._closes(n - 1)):
                info = m.group(2).strip().split(" ")[0]
                if info:
                    langs[info] = langs.get(info, 0) + 1
        return langs

    def _closes(self, n):
        m = FENCE_RE.match(self.lines[n])
        return bool(m) and not m.group(2).strip()

    def anchor_above(self, line):
        """`<a id="...">` written just above a heading (blank lines and other HTML may sit between)."""
        n = line - 1
        while n >= 0:
            s = self.lines[n].strip()
            if not s:
                n -= 1
                continue
            if s.startswith("<") and not self.in_code[n]:
                m = ANCHOR_RE.search(s)
                if m:
                    return m.group(1)
                n -= 1
                continue
            return None
        return None

    def section_start(self, line):
        """A unit starts at the anchors written above its heading."""
        n, start = line - 1, line
        while n >= 0:
            s = self.lines[n].strip()
            if not s:
                n -= 1
                continue
            if s.lower().startswith("<a ") and not self.in_code[n]:
                start = n
                n -= 1
                continue
            break
        return start


def split_title(text, is_group):
    t = text.strip()
    if " — " in t:
        label, _, title = t.partition(" — ")
        return label, title
    m = re.match(r"^(\d+)\.\s+(.+)$", t)
    if m:
        return "§" + m.group(1), m.group(2)
    return (t, "") if is_group else ("", t)


class Unit:
    def __init__(self, uid, label, title, group, reference, heading, start, end):
        self.id, self.label, self.title, self.group = uid, label, title, group
        self.reference, self.heading, self.start, self.end = reference, heading, start, end
        self.words = 0


class Group:
    def __init__(self, gid, label, title):
        self.id, self.label, self.title, self.units = gid, label, title, []


class Catalog:
    """CatalogBuilder.build: `##` groups, `###` units, reference and skipped sections."""

    def __init__(self, subject, kind, text):
        self.track = "%s/%s" % (subject, kind)
        self.kind = kind
        self.doc = doc = Doc(text)
        heads = [h for h in doc.headings if h.level <= 3]
        self.units, self.groups = [], []
        orientation = Group(self.track + "/start-here", "", "Start Here")
        reference = Group(self.track + "/reference", "", "Reference")
        current = None
        used = set()

        def section_end(i):
            j = i + 1
            while j < len(heads) and heads[j].level > heads[i].level:
                j += 1
            return j

        def line_of(j):
            return doc.section_start(heads[j].line) if j < len(heads) else len(doc.lines)

        def add(i, end_head, is_ref):
            h = heads[i]
            label, title = split_title(h.text, False)
            base = doc.anchor_above(h.line) or slug(title or h.text)
            uid = "%s/%s" % (self.track, base)
            if uid in used:
                n = 2
                while "%s-%d" % (uid, n) in used:
                    n += 1
                uid = "%s-%d" % (uid, n)
            used.add(uid)
            group = reference if is_ref else (current or orientation)
            unit = Unit(uid, label, title, group.id, is_ref or kind == "cheatsheet", h,
                        doc.section_start(h.line), line_of(end_head))
            unit.words = sum(len(l.split()) for l in doc.lines[unit.start:unit.end])
            group.units.append(unit)
            self.units.append(unit)

        i = 0
        while i < len(heads):
            h = heads[i]
            key = h.text.strip().lower()
            if (i == 0 and h.level == 1) or h.level < 2:
                i += 1
                continue
            end = section_end(i)
            if key in SKIP_TITLES:
                i = end
                continue
            if key in REFERENCE_TITLES:
                add(i, end, True)
                i = end
                continue
            if h.level == 2:
                has_units = any(heads[k].level == 3 and heads[k].text.strip().lower() not in SKIP_TITLES | REFERENCE_TITLES
                                for k in range(i + 1, end))
                if has_units:
                    label, title = split_title(h.text, True)
                    current = Group("%s/%s" % (self.track, slug(h.text)), label, title)
                    self.groups.append(current)
                    i += 1
                else:
                    add(i, end, False)
                    i = end
                continue
            if h.level == 3:
                add(i, i + 1, False)
            i += 1

        self.groups = [g for g in self.groups if g.units]
        self.all_groups = ([orientation] if orientation.units else []) + self.groups + \
                          ([reference] if reference.units else [])
        order = [u.id for g in self.all_groups for u in g.units]
        self.units.sort(key=lambda u: order.index(u.id))
        self.anchors = {}
        for u in self.units:
            for n in range(u.start, u.end):
                if doc.in_code[n]:
                    continue
                for m in ANCHOR_RE.finditer(doc.lines[n]):
                    self.anchors.setdefault(m.group(1), u)
            for h in doc.headings:
                if u.start <= h.line < u.end:
                    self.anchors.setdefault(slug(h.text), u)

    def find(self, name):
        for u in self.units:
            if u.id == name or u.id.endswith("/" + name):
                return u
        return self.anchors.get(name) or self.anchors.get(name.lower()) or self.anchors.get(slug(name))

    def unit_headings(self, unit):
        return [h for h in self.doc.headings if unit.start <= h.line < unit.end]

    def section_lines(self, unit, heading):
        """Lines under `heading` up to the next heading of the same or a higher level in the unit."""
        end = unit.end
        for h in self.doc.headings:
            if h.line > heading.line and h.level <= heading.level and h.line < unit.end:
                end = h.line
                break
        return list(range(heading.line + 1, end))


# ---------------------------------------------------------------------------------------------
# Practice material

def flashcards(cat, unit):
    """Key definitions: `- **Term**: definition` items or `##### Term` headings."""
    heads = cat.unit_headings(unit)
    start = next((h for h in heads if h.text.lower() == "key definitions"), None)
    if not start:
        return []
    cards, seen = [], set()
    for n in cat.section_lines(unit, start):
        line = cat.doc.lines[n]
        if cat.doc.in_code[n]:
            continue
        m = re.match(r"^[-*+][ \t]+\*\*(.+?)\*\*[ \t]*:?[ \t]*(.*)$", line)
        h = HEADING_RE.match(line)
        term = None
        if m:
            term = plain(m.group(1)).rstrip(":").strip()
        elif h and len(h.group(1)) > start.level:
            term = plain(h.group(2) or "")
        if term:
            cid = "%s#card-%s" % (unit.id, slug(term))
            if cid not in seen:
                seen.add(cid)
                cards.append((cid, term))
    return cards


def interview_questions(cat, unit):
    """`####` questions with a `<details>` model answer. Returns (ids, headings without answers)."""
    heads = [h for h in cat.unit_headings(unit) if h.level > 3]
    ids, missing, seen = [], [], set()
    for k, h in enumerate(heads):
        nxt = next((x.line for x in heads[k + 1:] if x.level <= h.level), unit.end)
        body = [cat.doc.lines[n] for n in range(h.line + 1, nxt) if not cat.doc.in_code[n]]
        if not any(l.strip().lower().startswith("<details") for l in body):
            missing.append(h.text)
            continue
        base = "%s#q-%s" % (unit.id, slug(h.text))
        qid, n = base, 2
        while qid in seen:
            qid, n = "%s-%d" % (base, n), n + 1
        seen.add(qid)
        ids.append(qid)
    return ids, missing


def split_by_unit(doc):
    """Answers, exercises and card-example files: `##` names a lecture, `###` an entry."""
    entries, lecture = [], None
    for k, h in enumerate(doc.headings):
        if h.level == 1:
            lecture = None
        elif h.level == 2:
            lecture = h.text
        elif h.level == 3:
            nxt = next((x.line for x in doc.headings[k + 1:] if x.level <= 3), len(doc.lines))
            entries.append((lecture, h, list(range(h.line + 1, nxt))))
    return entries


def checkbox_options(doc, lines):
    """The first checkbox list in `lines`: one bool per option (True = checked)."""
    options, started = [], False
    for n in lines:
        line = doc.lines[n]
        if doc.in_code[n]:
            if started:
                break
            continue
        m = CHECKBOX_RE.match(line)
        if m:
            started = True
            options.append(m.group(2) in "xX")
        elif started and line.strip() and not line.startswith((" ", "\t")):
            break
    return options


def ordered_items(doc, lines):
    return sum(1 for n in lines if not doc.in_code[n] and ORDERED_RE.match(doc.lines[n]))


# ---------------------------------------------------------------------------------------------
# Checking a package

class Report:
    def __init__(self, name):
        self.name, self.errors, self.warnings, self.notes = name, [], [], []
        self.skip = set()

    def error(self, msg):
        self.errors.append(msg)

    def warn(self, msg, code=None):
        if code not in self.skip:
            self.warnings.append(msg if not code else "%s [%s]" % (msg, code))

    def note(self, msg):
        self.notes.append(msg)

    def show(self, verbose=False):
        status = "FAIL" if self.errors else ("ok, with warnings" if self.warnings else "ok")
        print("%s: %s" % (self.name, status))
        for msg in self.errors:
            print("  error: " + msg)
        for msg in self.warnings[:40]:
            print("  warning: " + msg)
        if len(self.warnings) > 40:
            print("  … %d more warnings" % (len(self.warnings) - 40))
        for msg in self.notes:
            print("  " + msg)


def load_json(path, report):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        report.error("%s is missing" % path.name)
    except ValueError as e:
        report.error("%s is not valid JSON: %s" % (path.name, e))
    return None


def check_subject_json(meta, report, folder_name=None):
    if not isinstance(meta, dict):
        report.error("subject.json must be an object")
        return False
    def need(key, kind, where=meta, prefix=""):
        value = where.get(key)
        if not isinstance(value, kind) or (isinstance(value, str) and not value.strip()):
            report.error("subject.json: %s%s is required (%s)" % (prefix, key, kind.__name__ if isinstance(kind, type) else "value"))
            return None
        return value
    if meta.get("specVersion") != SPEC_VERSION:
        report.error("subject.json: specVersion must be %d" % SPEC_VERSION)
    sid = need("id", str)
    if sid and not ID_RE.match(sid):
        report.error("subject.json: id %r must be lowercase letters, digits and dashes, starting with a letter" % sid)
    if sid and folder_name and sid != folder_name:
        report.error("subject.json: id %r doesn't match its folder %r" % (sid, folder_name))
    need("name", str)
    need("systemImage", str)
    need("order", int)
    if need("color", str) and meta["color"] not in COLORS:
        report.error("subject.json: color must be one of " + ", ".join(sorted(COLORS)))
    if meta.get("category", "language") not in CATEGORIES:
        report.error("subject.json: category must be one of " + ", ".join(sorted(CATEGORIES)))
    for goal in meta.get("goals", []):
        if goal not in GOALS:
            report.error("subject.json: unknown goal %r (use %s)" % (goal, ", ".join(sorted(GOALS))))
    need("codeFence", str)
    target = need("target", dict)
    if target:
        need("label", str, target, "target.")
        versions = need("versions", dict, target, "target.")
        if versions is not None and not versions:
            report.error("subject.json: target.versions needs at least one entry")
        if target.get("verifiedOn") and not DATE_RE.match(target["verifiedOn"]):
            report.error("subject.json: target.verifiedOn must be YYYY-MM-DD")
    content = need("content", dict)
    if content:
        if need("version", str, content, "content.") and not SEMVER_RE.match(content["version"]):
            report.error("subject.json: content.version must be MAJOR.MINOR.PATCH")
        for key in ("updated", "reviewed"):
            if content.get(key) is not None and not DATE_RE.match(str(content[key])):
                report.error("subject.json: content.%s must be YYYY-MM-DD" % key)
        need("updated", str, content, "content.")
    for i, src in enumerate(meta.get("releaseNotes", [])):
        if not isinstance(src, dict) or not str(src.get("url", "")).startswith("https://"):
            report.error("subject.json: releaseNotes[%d] needs a title and an https url" % i)
    lint = meta.get("lint", {})
    if not isinstance(lint, dict) or any(code not in LINT_CODES for code in lint.get("skip", [])):
        report.error("subject.json: lint.skip may list only " + ", ".join(sorted(LINT_CODES)))
    tracks = need("tracks", dict)
    if tracks:
        for kind in TRACK_KINDS:
            t = tracks.get(kind)
            if not isinstance(t, dict) or not t.get("title"):
                report.error("subject.json: tracks.%s.title is required" % kind)
        for kind in tracks:
            if kind not in TRACK_KINDS:
                report.error("subject.json: unknown track %r" % kind)
        for key in EXTRA_FILES:
            for kind, t in tracks.items():
                if isinstance(t, dict) and key in t and kind != "deepDive":
                    report.error("subject.json: %s belongs on the deepDive track only" % key)
    return not report.errors


def collect(pkg, meta, report, draft=False):
    """Checks every file of the package. Returns the IDs the app will derive from it."""
    sid = meta["id"]
    tracks = meta["tracks"]
    report.skip = set(meta.get("lint", {}).get("skip", []))
    ids = {"units": {}, "groups": {}, "cards": [], "interviewQuestions": [], "exercises": [], "placement": []}
    cats = {}
    soft = report.warn if draft else report.error

    for kind in TRACK_KINDS:
        path = pkg / TRACK_FILES[kind]
        if not path.exists():
            report.error("%s is missing" % path.name)
            continue
        text = path.read_text(encoding="utf-8")
        cat = Catalog(sid, kind, text)
        cats[kind] = cat
        name = path.name
        if cat.doc.open_fence:
            report.error("%s: a code fence is never closed" % name)
        if not cat.doc.headings or cat.doc.headings[0].level != 1:
            report.warn("%s: should start with a # document title" % name)
        if not cat.units:
            report.error("%s: no units found (use ## groups and ### units)" % name)
        ids["units"][kind] = [u.id for u in cat.units]
        ids["groups"][kind] = [g.id for g in cat.groups]
        wpm = WORDS_PER_MINUTE[kind]
        for u in cat.units:
            if u.reference:
                continue
            if kind in ("intro", "deepDive") and not cat.doc.anchor_above(u.heading.line):
                report.warn("%s: %r has no <a id> anchor, so retitling it would reset progress" % (name, u.heading.text), "anchor")
            if kind in ("intro", "deepDive") and u.heading.level == 3 and not u.label:
                report.warn("%s: %r should be titled 'Label — Title'" % (name, u.heading.text), "title-label")
            minutes = u.words / wpm
            if minutes > 45:
                report.warn("%s: %s is about %d minutes; aim for 10–35" % (name, u.id, minutes), "unit-length")
        for h in cat.doc.headings:
            if h.level >= 2 and not h.text:
                report.error("%s line %d: empty heading" % (name, h.line + 1))
        langs = cat.doc.fence_languages()
        if kind != "cheatsheet" and meta["codeFence"] not in langs and meta.get("category") != "fundamentals":
            report.warn("%s: no ```%s code blocks" % (name, meta["codeFence"]), "code-fence")

    deep = cats.get("deepDive")
    lectures = [u for u in deep.units if not u.reference and u.group != deep.track + "/start-here"] if deep else []
    if deep:
        for u in lectures:
            titles = [h.text.lower() for h in deep.unit_headings(u) if h.level == 4]
            missing = [s for s in DEEP_DIVE_SECTIONS if s not in titles]
            if missing:
                report.warn("deep-dive.md: %s lacks #### %s" % (u.id, ", ".join(missing)), "deep-dive-sections")
            cards = flashcards(deep, u)
            if len(cards) < 3:
                soft("deep-dive.md: %s has %d Key definitions (needs at least 3)" % (u.id, len(cards)))
            ids["cards"].extend(c for c, _ in cards)
    card_set = set(ids["cards"])

    interview = cats.get("interview")
    if interview:
        for u in interview.units:
            if u.reference:
                continue
            qids, missing = interview_questions(interview, u)
            ids["interviewQuestions"].extend(qids)
            for title in missing:
                report.warn("interview.md: %s › %r has no <details> answer" % (u.id, title), "interview-answer")
        if len(ids["interviewQuestions"]) < 50:
            soft("interview.md: %d questions with answers (needs at least 50)" % len(ids["interviewQuestions"]))
        dupes = {q for q in ids["interviewQuestions"] if ids["interviewQuestions"].count(q) > 1}
        for q in sorted(dupes):
            report.error("interview.md: duplicate question %s" % q)
        check_keypoints(pkg / KEYPOINTS_FILE, tracks.get("interview", {}), ids["interviewQuestions"], report)

    dd = tracks.get("deepDive", {})
    for key, fname in EXTRA_FILES.items():
        path = pkg / fname
        if not dd.get(key):
            if path.exists():
                report.warn("%s exists but tracks.deepDive.%s is not true" % (fname, key))
            else:
                soft("tracks.deepDive.%s: the deep dive should have %s" % (key, fname))
            continue
        if not path.exists():
            report.error("%s is declared but missing" % fname)
            continue
        if not deep:
            continue
        doc = Doc(path.read_text(encoding="utf-8"))
        entries = split_by_unit(doc)
        if key == "answers":
            covered = set()
            for lecture, h, lines in entries:
                unit = deep.find(lecture or "")
                if not unit:
                    report.error("%s: unknown lecture %r" % (fname, lecture))
                    continue
                covered.add(unit.id)
                want = h.text.strip(": ").lower()
                target = next((x for x in deep.unit_headings(unit) if x.text.strip(": ").lower() == want), None)
                if not target:
                    report.error("%s: %s has no question heading %r" % (fname, unit.id, h.text))
                    continue
                asked = ordered_items(deep.doc, deep.section_lines(unit, target))
                given = ordered_items(doc, lines)
                if asked and given != asked:
                    report.error("%s: %s › %s answers %d of %d questions" % (fname, unit.id, h.text, given, asked))
            for u in lectures:
                if u.id not in covered:
                    soft("%s: no answers for %s" % (fname, u.id))
        elif key == "exercises":
            count = {}
            for lecture, h, lines in entries:
                unit = deep.find(lecture or "")
                if not unit:
                    report.error("%s: unknown lecture %r (exercise %r)" % (fname, lecture, h.text))
                    continue
                options = checkbox_options(doc, lines)
                if len(options) < 2 or options.count(True) != 1:
                    report.error("%s: %s › %r needs exactly one checked option of at least two" % (fname, unit.id, h.text))
                    continue
                count[unit.id] = count.get(unit.id, 0) + 1
                ids["exercises"].append("%s#ex-%d" % (unit.id, count[unit.id]))
            for u in lectures:
                if count.get(u.id, 0) < 2:
                    soft("%s: %s has %d exercises (needs at least 2)" % (fname, u.id, count.get(u.id, 0)))
        else:
            seen = set()
            for lecture, h, lines in entries:
                unit = deep.find(lecture or "")
                if not unit:
                    report.error("%s: unknown lecture %r" % (fname, lecture))
                    continue
                cid = "%s#card-%s" % (unit.id, slug(h.text))
                if cid not in card_set:
                    report.error("%s: %s › %r is not a Key definition" % (fname, unit.id, h.text))
                elif cid in seen:
                    report.error("%s: duplicate example for %s" % (fname, cid))
                elif not any(doc.lines[n].strip() for n in lines):
                    report.error("%s: empty example for %s" % (fname, cid))
                seen.add(cid)
            for cid in ids["cards"]:
                if cid not in seen:
                    soft("%s: no example for card %s" % (fname, cid))

    if meta.get("outcomes"):
        check_outcomes(pkg / meta["outcomes"], cats, report)
    else:
        report.warn("no outcomes.json: the Skills & Career screen will be empty")
    if meta.get("placement"):
        ids["placement"] = check_placement(pkg / meta["placement"], sid, cats, report)
    else:
        report.warn("no placement.md: the course planner can't place people in this subject")

    check_changelog(pkg / "CHANGELOG.md", meta, report)
    for kind in ids["units"]:
        ids["units"][kind].sort()
    for key in ("cards", "interviewQuestions", "exercises", "placement"):
        ids[key] = sorted(set(ids[key]))
    return ids


POINT_RE = re.compile(r"^[-*][ \t]+(must|bonus):[ \t]*(.*)$", re.I)


def check_keypoints(path, track, question_ids, report):
    """interview-keypoints.md (SPEC §7.7): every entry names an interview question, every point
    is `must:` or `bonus:` with text, and each question has at least one must point."""
    if not track.get("keyPoints"):
        if path.exists():
            report.warn("%s exists but tracks.interview.keyPoints is not true" % path.name)
        return
    if not path.exists():
        report.error("%s is missing (tracks.interview.keyPoints is true)" % path.name)
        return
    by_slug = {}
    for qid in question_ids:
        unit, q = qid.split("#q-", 1)
        by_slug.setdefault(re.sub(r"-\d+$", "", q), []).append(qid)
    section, question, points, covered = "", None, [], set()

    def flush():
        if question is None:
            return
        key = slug(question)
        cands = by_slug.get(key, [])
        if len(cands) > 1:
            sec = slug(re.sub(r"^\d+\.\s*", "", section))
            cands = [c for c in cands if c.split("#q-")[0].endswith("/" + sec)]
        if len(cands) != 1:
            report.error("%s: no single interview question matches %r (section %r)" % (path.name, question, section))
        elif not any(w == "must" for w, _ in points):
            report.error("%s: %r has no must: point" % (path.name, question))
        else:
            if cands[0] in covered:
                report.error("%s: %r appears twice" % (path.name, question))
            covered.add(cands[0])

    in_fence = False
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        t = line.strip()
        if t.startswith("```") or t.startswith("~~~"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        if t.startswith("### "):
            flush()
            question, points = t[4:].strip(), []
        elif t.startswith("## "):
            flush()
            question, points, section = None, [], t[3:].strip()
        elif t.startswith(("- ", "* ")):
            m = POINT_RE.match(t)
            if not m or not m.group(2).split("|")[0].strip():
                report.error("%s line %d: a point reads `- must: text | phrase; phrase` or `- bonus: …`" % (path.name, n))
            elif question is None:
                report.error("%s line %d: point outside a ### question" % (path.name, n))
            else:
                points.append((m.group(1).lower(), m.group(2)))
    flush()
    left = len(set(question_ids)) - len(covered)
    if left:
        report.note("%s: %d of %d questions have no key points yet (answers to them are self-graded)"
                    % (path.name, left, len(set(question_ids))))


def check_outcomes(path, cats, report):
    data = load_json(path, report)
    if data is None:
        return
    if not isinstance(data.get("summary"), str) or not data["summary"].strip():
        report.error("outcomes.json: summary is required")
    for i, role in enumerate(data.get("roles") or []):
        if not role.get("title") or not role.get("detail"):
            report.error("outcomes.json: roles[%d] needs title and detail" % i)
    if not data.get("roles"):
        report.error("outcomes.json: roles is required")
    want = {}
    for kind in ("intro", "deepDive", "interview"):
        if kind in cats:
            for g in cats[kind].groups:
                want[(kind, g.label)] = 0
    for i, skill in enumerate(data.get("skills") or []):
        key = (skill.get("track"), skill.get("group"))
        if key not in want:
            report.error("outcomes.json: skills[%d] names %s %r, which is not a part of that track" % (i, key[0], key[1]))
            continue
        want[key] += 1
        if not skill.get("headline") or not skill.get("career") or not skill.get("canDo"):
            report.error("outcomes.json: skills[%d] needs headline, canDo and career" % i)
    for (kind, label), n in want.items():
        if n != 1:
            report.error("outcomes.json: %s %r has %d skills (needs exactly 1)" % (kind, label, n))


def check_placement(path, sid, cats, report):
    if not path.exists():
        report.error("placement.md is declared but missing")
        return []
    doc = Doc(path.read_text(encoding="utf-8"))
    groups = {}
    for kind in ("intro", "deepDive"):
        for g in (cats[kind].groups if kind in cats else []):
            groups[(kind, g.label)] = g
    section, qids = None, []
    area_count = {}
    for k, h in enumerate(doc.headings):
        if h.level == 2:
            section = h.text.lower()
            if section == "areas":
                nxt = next((x.line for x in doc.headings[k + 1:] if x.level <= 2), len(doc.lines))
                for n in range(h.line + 1, nxt):
                    m = re.match(r"^[-*+][ \t]+(\w+)[ \t]+(.+?)[ \t]*:[ \t]*(.*)$", doc.lines[n])
                    if not m:
                        continue
                    if (m.group(1), m.group(2)) not in groups:
                        report.error("placement.md: area %s %r is not a part of that track" % (m.group(1), m.group(2)))
                    for tag in [t.strip() for t in m.group(3).split(",") if t.strip()]:
                        if tag not in AREA_TAGS:
                            report.error("placement.md: unknown area tag %r (use %s)" % (tag, ", ".join(sorted(AREA_TAGS))))
            continue
        if h.level != 3 or section != "questions":
            continue
        qid = h.text
        nxt = next((x.line for x in doc.headings[k + 1:] if x.level <= 3), len(doc.lines))
        lines = list(range(h.line + 1, nxt))
        if not re.match(r"^[a-z0-9][a-z0-9-]*$", qid):
            report.error("placement.md: question ID %r should be lowercase letters, digits and dashes" % qid)
        full = "%s/placement/%s" % (sid, qid)
        if full in qids:
            report.error("placement.md: duplicate question %s" % qid)
        qids.append(full)
        first = next((doc.lines[n].strip() for n in lines if doc.lines[n].strip()), "")
        m = re.match(r"^Level\s+([123])\s*·\s*(.+)$", first)
        if not m:
            report.error("placement.md: %s needs a 'Level N · track/unit, …' line" % qid)
            continue
        units = [u.strip() for u in m.group(2).split(",") if u.strip()]
        for ref in units:
            kind, _, name = ref.partition("/")
            cat = cats.get(kind)
            if not cat or not any(u.id == "%s/%s/%s" % (sid, kind, name) for u in cat.units):
                report.error("placement.md: %s checks unknown unit %r" % (qid, ref))
        if units:
            kind = units[0].partition("/")[0]
            cat = cats.get(kind)
            unit = next((u for u in cat.units if u.id == "%s/%s" % (cat.track, units[0].partition("/")[2])), None) if cat else None
            if unit:
                area_count[unit.group] = area_count.get(unit.group, 0) + 1
        options = checkbox_options(doc, lines)
        body = " ".join(doc.lines[n] for n in lines)
        if options:
            if len(options) < 2 or options.count(True) != 1:
                report.error("placement.md: %s needs exactly one checked option of at least two" % qid)
        elif "**Model answer**" not in body:
            report.error("placement.md: %s has neither options nor a **Model answer**" % qid)
    for (kind, label), g in groups.items():
        if area_count.get(g.id, 0) < 2:
            report.warn("placement.md: %s %s has %d questions (aim for at least 2)" % (kind, label, area_count.get(g.id, 0)), "placement-coverage")
    if not qids:
        report.error("placement.md: no questions under ## Questions")
    return qids


def check_changelog(path, meta, report):
    if not path.exists():
        report.error("CHANGELOG.md is missing")
        return
    doc = Doc(path.read_text(encoding="utf-8"))
    entries = [h for h in doc.headings if h.level == 2]
    if not entries:
        report.error("CHANGELOG.md: no '## <version> — <date>' entries")
        return
    m = re.match(r"^(\d+\.\d+\.\d+)\s+—\s+(\d{4}-\d{2}-\d{2})", entries[0].text)
    version = meta.get("content", {}).get("version")
    if not m:
        report.error("CHANGELOG.md: the first entry must read '## %s — YYYY-MM-DD'" % version)
    elif m.group(1) != version:
        report.error("CHANGELOG.md: latest entry is %s but subject.json says %s" % (m.group(1), version))


def check_lock(pkg, ids, report):
    """Compares the IDs with ids.lock.json. Returns (removed unit IDs, removed item IDs)."""
    lock_path = pkg / "ids.lock.json"
    if not lock_path.exists():
        report.warn("no ids.lock.json yet: run `lock %s` once the content is final" % pkg.name)
        return [], []
    lock = load_json(lock_path, report)
    if lock is None:
        return [], []
    units, items, added = [], [], 0
    for kind in TRACK_KINDS:
        old, new = set(lock.get("units", {}).get(kind, [])), set(ids["units"].get(kind, []))
        units += sorted(old - new)
        added += len(new - old)
    for key in ("cards", "interviewQuestions", "exercises", "placement"):
        old, new = set(lock.get(key, [])), set(ids[key])
        items += sorted(old - new)
        added += len(new - old)
    removed = units + items
    if removed:
        report.error("%d IDs in ids.lock.json are gone, which resets people's progress on them:" % len(removed))
        for rid in removed[:15]:
            report.error("  - " + rid)
        if len(removed) > 15:
            report.error("  … and %d more" % (len(removed) - 15))
        report.error("Restore the anchors or headings. If the change is intended, bump the content version "
                     "(MAJOR for lost units, at least MINOR for lost cards, questions or exercises), say so in "
                     "CHANGELOG.md and run `lock %s`." % pkg.name)
    if added:
        report.note("%d new IDs since the lock: run `lock %s` before committing" % (added, pkg.name))
    return units, items


def manifest_entry(meta):
    sid = meta["id"]
    entry = {"id": sid, "name": meta["name"], "systemImage": meta["systemImage"], "color": meta["color"],
             "version": meta["target"]["label"], "category": meta.get("category", "language")}
    if meta.get("outcomes"):
        entry["outcomes"] = "%s/%s" % (sid, Path(meta["outcomes"]).stem)
    if meta.get("placement"):
        entry["placement"] = "%s/%s" % (sid, Path(meta["placement"]).stem)
    entry["goals"] = list(meta.get("goals", []))
    tracks = []
    for kind in TRACK_KINDS:
        t = meta["tracks"][kind]
        item = {"kind": kind, "file": "%s/%s" % (sid, Path(TRACK_FILES[kind]).stem), "title": t["title"]}
        for key, fname in EXTRA_FILES.items():
            if t.get(key):
                item[key] = "%s/%s" % (sid, Path(fname).stem)
        if kind == "interview" and t.get("keyPoints"):
            item["keyPoints"] = "%s/%s" % (sid, Path(KEYPOINTS_FILE).stem)
        tracks.append(item)
    entry["tracks"] = tracks
    return entry


def subjects():
    """(folder, meta) for every package in Content/, in manifest order."""
    found = []
    for folder in sorted(p for p in CONTENT.iterdir() if p.is_dir() and (p / "subject.json").exists()):
        with open(folder / "subject.json", encoding="utf-8") as f:
            found.append((folder, json.load(f)))
    found.sort(key=lambda fm: (fm[1].get("order", 999), fm[1].get("id", "")))
    return found


def render_manifest(entries):
    return json.dumps({
        "_generated": "Built by tools/content/academy_content.py index from Content/*/subject.json. "
                      "Edit those files, not this one.",
        "languages": entries}, indent=2, ensure_ascii=False) + "\n"


def check_package(pkg, draft=False, folder_name=None):
    report = Report(folder_name or pkg.name)
    meta = load_json(pkg / "subject.json", report)
    if meta is None or not check_subject_json(meta, report, folder_name):
        return report, meta, None
    ids = collect(pkg, meta, report, draft)
    for f in sorted(p.name for p in pkg.iterdir() if p.is_file() and not p.name.startswith(".")):
        if f not in PACKAGE_FILES:
            report.warn("%s is not part of the spec and is ignored by the app" % f, "extra-file")
    return report, meta, ids


# ---------------------------------------------------------------------------------------------
# Commands

def cmd_check(args):
    failed = False
    packages = subjects()
    wanted = set(args.ids)
    known = {m.get("id") for _, m in packages}
    for sid in wanted - known:
        print("%s: no Content/%s/subject.json" % (sid, sid))
        failed = True
    for folder, _ in packages:
        if wanted and folder.name not in wanted:
            continue
        report, meta, ids = check_package(folder, args.draft, folder.name)
        if ids is not None:
            check_lock(folder, ids, report)
            if not args.draft:
                counts = {k: len(v) for k, v in ids["units"].items()}
                report.note("units %s · cards %d · interview questions %d · exercises %d · placement %d" % (
                    " ".join("%s %d" % kv for kv in counts.items()), len(ids["cards"]),
                    len(ids["interviewQuestions"]), len(ids["exercises"]), len(ids["placement"])))
        report.show()
        failed |= bool(report.errors)
    # The manifest the app reads must match the packages.
    expected = render_manifest([manifest_entry(m) for _, m in packages])
    current = MANIFEST.read_text(encoding="utf-8") if MANIFEST.exists() else ""
    try:
        same = json.loads(current)["languages"] == json.loads(expected)["languages"]
    except (ValueError, KeyError):
        same = False
    if not same:
        print("languages.json: out of date, run `index`")
        failed = True
    else:
        print("languages.json: up to date (%d subjects)" % len(packages))
    return 1 if failed else 0


def cmd_index(args):
    packages = subjects()
    entries = []
    ids = set()
    for folder, meta in packages:
        report = Report(folder.name)
        if not check_subject_json(meta, report, folder.name):
            report.show()
            return 1
        if meta["id"] in ids:
            print("duplicate subject id %s" % meta["id"])
            return 1
        ids.add(meta["id"])
        entries.append(manifest_entry(meta))
    MANIFEST.write_text(render_manifest(entries), encoding="utf-8")
    print("wrote %s: %s" % (MANIFEST.relative_to(ROOT), ", ".join(e["id"] for e in entries)))
    return 0


def cmd_lock(args):
    pkg = CONTENT / args.id
    report, meta, ids = check_package(pkg, getattr(args, "draft", False), args.id)
    if ids is None or report.errors:
        report.show()
        print("not locked: fix the errors first")
        return 1
    lock = {"_about": "Every ID the app derives from this subject. `check` fails when one disappears, "
                      "because progress is stored by ID. Regenerate with `lock <id>`.",
            "subject": meta["id"], "contentVersion": meta["content"]["version"],
            "units": ids["units"], "cards": ids["cards"], "interviewQuestions": ids["interviewQuestions"],
            "exercises": ids["exercises"], "placement": ids["placement"]}
    (pkg / "ids.lock.json").write_text(json.dumps(lock, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    total = sum(len(v) for v in ids["units"].values()) + sum(len(ids[k]) for k in ("cards", "interviewQuestions", "exercises", "placement"))
    print("locked %d IDs for %s %s" % (total, meta["id"], meta["content"]["version"]))
    return 0


def cmd_bump(args):
    pkg = CONTENT / args.id
    path = pkg / "subject.json"
    meta = json.loads(path.read_text(encoding="utf-8"))
    major, minor, patch = (int(x) for x in SEMVER_RE.match(meta["content"]["version"]).groups())
    if args.level == "major":
        major, minor, patch = major + 1, 0, 0
    elif args.level == "minor":
        minor, patch = minor + 1, 0
    else:
        patch += 1
    version = "%d.%d.%d" % (major, minor, patch)
    today = datetime.date.today().isoformat()
    meta["content"]["version"] = version
    meta["content"]["updated"] = today
    if args.target_label:
        meta["target"]["label"] = args.target_label
    for pair in args.target_version or []:
        key, _, value = pair.partition("=")
        meta["target"]["versions"][key] = value
    path.write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    log = pkg / "CHANGELOG.md"
    text = log.read_text(encoding="utf-8") if log.exists() else "# %s content changelog\n" % meta["name"]
    entry = "## %s — %s\n\n%s\n" % (version, today, "\n".join("- " + n for n in (args.note or ["(describe the change)"])))
    head, sep, rest = text.partition("\n## ")
    text = head.rstrip() + "\n\n" + entry + ("\n## " + rest if sep else "")
    log.write_text(text, encoding="utf-8")
    print("%s is now %s; edit CHANGELOG.md, then run `index` and `check %s`" % (args.id, version, args.id))
    return 0


def cmd_new(args):
    sid = args.id
    if not ID_RE.match(sid):
        print("id must be lowercase letters, digits and dashes, starting with a letter")
        return 1
    pkg = CONTENT / sid
    if pkg.exists():
        print("Content/%s exists already" % sid)
        return 1
    order = max([m.get("order", 0) for _, m in subjects()] + [0]) + 10
    values = {"{{id}}": sid, "{{name}}": args.name, "{{fence}}": args.fence,
              "{{today}}": datetime.date.today().isoformat(), "{{order}}": str(order),
              "{{category}}": args.category}
    shutil.copytree(TEMPLATE_DIR, pkg)
    for f in pkg.iterdir():
        text = f.read_text(encoding="utf-8")
        for k, v in values.items():
            text = text.replace(k, v)
        f.write_text(text, encoding="utf-8")
    print("created Content/%s from the template. Write the content, then run `check %s --draft`." % (sid, sid))
    print("When it passes `check %s`, run `lock %s` and `index`." % (sid, sid))
    return 0


def cmd_import(args):
    src = Path(args.src).resolve()
    report, meta, ids = check_package(src, args.draft)
    if ids is None or report.errors:
        report.show()
        print("not imported: fix the errors in %s first" % src)
        return 1
    if report.warnings:
        report.show()
    sid = meta["id"]
    dest = CONTENT / sid
    if dest.exists() and not args.replace:
        print("Content/%s exists: use --replace to update it" % sid)
        return 1
    if dest.exists():
        old = json.loads((dest / "subject.json").read_text(encoding="utf-8"))
        old_v = tuple(int(x) for x in SEMVER_RE.match(old["content"]["version"]).groups())
        new_v = tuple(int(x) for x in SEMVER_RE.match(meta["content"]["version"]).groups())
        if new_v <= old_v:
            print("content.version %s must be higher than the installed %s" % (meta["content"]["version"], old["content"]["version"]))
            return 1
        lost_units, lost_items = check_lock(dest, ids, report)
        if (lost_units or lost_items) and not args.allow_removed:
            report.show()
            print("not imported: the update removes IDs (see above). If that is intended, use --allow-removed.")
            return 1
        if lost_units and new_v[0] == old_v[0]:
            print("not imported: removing units needs a MAJOR version bump (%s → %s)" % (old["content"]["version"], meta["content"]["version"]))
            return 1
        if lost_items and new_v[:2] == old_v[:2]:
            print("not imported: removing cards, questions or exercises needs at least a MINOR version bump")
            return 1
    dest.mkdir(exist_ok=True)
    copied = []
    for f in sorted(src.iterdir()):
        if f.is_file() and f.name in PACKAGE_FILES and f.name != "ids.lock.json":
            shutil.copyfile(f, dest / f.name)
            copied.append(f.name)
    print("copied %d files into Content/%s" % (len(copied), sid))
    cmd_index(args)
    args.id = sid
    return cmd_lock(args)


def cmd_status(args):
    today = datetime.date.today()
    rows = [("subject", "target", "content", "updated", "reviewed", "due")]
    for folder, meta in subjects():
        content = meta.get("content", {})
        reviewed = content.get("reviewed") or content.get("updated")
        due = ""
        if reviewed and content.get("reviewEveryDays"):
            age = (today - datetime.date.fromisoformat(reviewed)).days
            left = content["reviewEveryDays"] - age
            due = "overdue %dd" % -left if left < 0 else "in %dd" % left
        rows.append((meta.get("id", folder.name), meta.get("target", {}).get("label", ""),
                     content.get("version", ""), content.get("updated", ""), reviewed or "", due))
    widths = [max(len(r[i]) for r in rows) for i in range(len(rows[0]))]
    for r in rows:
        print("  ".join(c.ljust(w) for c, w in zip(r, widths)).rstrip())
    for folder, meta in subjects():
        for src in meta.get("releaseNotes", []):
            print("%s: watch %s <%s>" % (meta["id"], src.get("title"), src.get("url")))
    return 0


# ---------------------------------------------------------------------------------------------
# Content packs (SPEC §12): what the app downloads to update content without an app update

def changelog_notes(path, version):
    """The bullet lines of the changelog entry for `version`."""
    if not path.exists():
        return []
    notes, inside = [], False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("## "):
            inside = line[3:].strip().startswith(version + " ")
            continue
        if inside and re.match(r"^[-*] ", line):
            notes.append(line[2:].strip())
    return notes


def build_pack(folder, meta):
    """The bytes of one subject's pack: raw DEFLATE of a JSON object holding every spec file."""
    files = {}
    for path in sorted(folder.iterdir()):
        if path.is_file() and path.name in PACKAGE_FILES:
            files[path.name] = path.read_text(encoding="utf-8")
    body = {"format": PACK_FORMAT, "id": meta["id"], "version": meta["content"]["version"],
            "specVersion": meta.get("specVersion", SPEC_VERSION), "entry": manifest_entry(meta), "files": files}
    raw = json.dumps(body, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")
    compressor = zlib.compressobj(9, zlib.DEFLATED, -15)  # raw DEFLATE, what NSData.decompressed(.zlib) reads
    return compressor.compress(raw) + compressor.flush()


def version_tuple(text):
    m = SEMVER_RE.match(text or "")
    return tuple(int(x) for x in m.groups()) if m else (0, 0, 0)


def cmd_pack(args):
    packages = subjects()
    failed = False
    for folder, _ in packages:
        report, _, _ = check_package(folder)
        if report.errors:
            report.show()
            failed = True
    if failed:
        print("pack: fix the errors above first", file=sys.stderr)
        return 1
    previous = {}
    if args.previous and Path(args.previous).exists():
        with open(args.previous, encoding="utf-8") as f:
            previous = {s["id"]: s for s in json.load(f).get("subjects", [])}
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    base = args.base_url.rstrip("/") + "/"
    now = datetime.datetime.now(datetime.timezone.utc)
    entries, changed = [], []
    for folder, meta in packages:
        sid, version = meta["id"], meta["content"]["version"]
        old = previous.get(sid)
        if old and old.get("version") == version:
            entries.append(old)  # unchanged: keep pointing at the pack already published
            continue
        if old and version_tuple(version) < version_tuple(old.get("version")):
            print("pack: %s %s is older than the published %s" % (sid, version, old["version"]), file=sys.stderr)
            return 1
        data = build_pack(folder, meta)
        name = "%s-%s.pack" % (sid, version)
        (out / name).write_bytes(data)
        entries.append({
            "id": sid, "name": meta["name"], "version": version,
            "specVersion": meta.get("specVersion", SPEC_VERSION),
            "updated": meta["content"].get("updated"), "target": meta["target"]["label"],
            "url": base + name, "sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data),
            "changes": changelog_notes(folder / "CHANGELOG.md", version)})
        changed.append("%s %s" % (sid, version))
    catalog = {"format": PACK_FORMAT, "catalogVersion": int(now.strftime("%Y%m%d%H%M")),
               "published": now.strftime("%Y-%m-%dT%H:%M:%SZ"), "subjects": entries}
    (out / "catalog.json").write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("changed: " + (", ".join(changed) if changed else "nothing"))
    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as f:
            f.write("changed=%s\n" % ("true" if changed else "false"))
            f.write("summary=%s\n" % ", ".join(changed))
    return 0


def cmd_sign(args):
    """Writes CATALOG.sig: the base64 Ed25519 signature of the catalog's bytes. The private key is
    the base64 of its 32 raw bytes, read from $CONTENT_SIGNING_KEY."""
    try:
        from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
    except ImportError:
        print("sign: needs the cryptography package (pip install cryptography)", file=sys.stderr)
        return 1
    key_text = os.environ.get("CONTENT_SIGNING_KEY", "").strip()
    if not key_text:
        print("sign: set CONTENT_SIGNING_KEY", file=sys.stderr)
        return 1
    key = Ed25519PrivateKey.from_private_bytes(base64.b64decode(key_text))
    path = Path(args.catalog)
    signature = key.sign(path.read_bytes())
    Path(str(path) + ".sig").write_text(base64.b64encode(signature).decode("ascii") + "\n", encoding="ascii")
    print("signed %s" % path)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="Coding Academy content tool (docs/content-spec/SPEC.md)")
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("check", help="check subject packages and the manifest")
    p.add_argument("ids", nargs="*")
    p.add_argument("--draft", action="store_true", help="minimum counts are warnings, for work in progress")
    p.set_defaults(func=cmd_check)
    p = sub.add_parser("index", help="rebuild Content/languages.json from Content/*/subject.json")
    p.set_defaults(func=cmd_index)
    p = sub.add_parser("lock", help="record a subject's IDs in ids.lock.json")
    p.add_argument("id")
    p.add_argument("--draft", action="store_true", help="lock a draft that doesn't meet the release minimums yet")
    p.set_defaults(func=cmd_lock)
    p = sub.add_parser("bump", help="raise a subject's content version and start a changelog entry")
    p.add_argument("id")
    p.add_argument("level", choices=["major", "minor", "patch"])
    p.add_argument("--note", action="append", help="a changelog line (repeat for more)")
    p.add_argument("--target-label", help="new target.label, such as 'Java 28 · LTS'")
    p.add_argument("--target-version", action="append", metavar="KEY=VALUE", help="set target.versions[KEY]")
    p.set_defaults(func=cmd_bump)
    p = sub.add_parser("new", help="start a subject from the template")
    p.add_argument("id")
    p.add_argument("--name", required=True)
    p.add_argument("--fence", required=True, help="code fence language, such as java")
    p.add_argument("--category", default="language", choices=sorted(CATEGORIES))
    p.set_defaults(func=cmd_new)
    p = sub.add_parser("import", help="validate a package folder and copy it into Content/")
    p.add_argument("src")
    p.add_argument("--replace", action="store_true", help="update an existing subject")
    p.add_argument("--allow-removed", action="store_true", help="accept removed IDs (needs a MAJOR bump)")
    p.add_argument("--draft", action="store_true")
    p.set_defaults(func=cmd_import)
    p = sub.add_parser("status", help="list subjects, their targets, versions and review dates")
    p.set_defaults(func=cmd_status)
    p = sub.add_parser("pack", help="build the content packs and catalog.json the app downloads")
    p.add_argument("--out", required=True, help="folder for catalog.json and the .pack files")
    p.add_argument("--base-url", required=True, help="where the packs will be downloadable from")
    p.add_argument("--previous", help="the catalog.json published last; unchanged subjects keep their packs")
    p.add_argument("--github-output", help="append changed=true|false to this file (GitHub Actions)")
    p.set_defaults(func=cmd_pack)
    p = sub.add_parser("sign", help="sign a catalog.json with the key in $CONTENT_SIGNING_KEY")
    p.add_argument("catalog")
    p.set_defaults(func=cmd_sign)
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
