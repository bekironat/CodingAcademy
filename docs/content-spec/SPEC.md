# Subject Content Specification

**Spec version 1** · applies to Coding Academy (and GameDev Academy, which shares the format)

This document is the contract between content and the app. A folder that follows it can be dropped into `Content/`, checked with one command, and shipped without code changes. It covers new subjects (a new language such as Java or Go, or a topic such as Databases) and new releases of existing ones (Java 28 replacing Java 27).

The key words **must**, **should** and **may** are used as in RFC 2119. "The tool" means `tools/content/academy_content.py`; "the tests" means `swift test` in `Packages/StudyCore`.

Related documents:

- [WORKFLOWS.md](WORKFLOWS.md): step-by-step recipes (add a subject, update for a new release, import from outside the repo).
- [../AUTHORING.md](../AUTHORING.md): writing style and the reasoning behind each track.
- [templates/subject/](templates/subject/): a skeleton package to copy.
- [schemas/](schemas/): JSON Schemas for `subject.json`, `outcomes.json` and `languages.json`.

---

## 1. Terms

| Term | Meaning |
|---|---|
| **Subject** | One thing to learn: a programming language (`rust`), a computer-science topic (`cs`) or a game engine (GameDev Academy). |
| **Package** | The folder `Content/<id>/` holding everything about one subject. |
| **Track** | One of the four documents of a subject: `intro`, `cheatsheet`, `interview`, `deepDive`. |
| **Group** | A `##` part or phase inside a track ("Part II — Ownership"). |
| **Unit** | A `###` lesson, section or lecture: the thing the daily plan schedules. |
| **Item** | Something practised on its own schedule: a flashcard, an interview question, an exercise, a placement question. |
| **ID** | The string the app stores progress under. Units and items each have one (§8). |
| **Target** | The language or tool release the content teaches (Rust 1.100, Java 28). |
| **Content version** | The version of the package itself (`1.2.0`), raised on every published change (§9). |

---

## 2. Package layout

```
Content/
  languages.json                  ← index the app reads; generated, never edited by hand (§4)
  <id>/
    subject.json                  ← required · metadata: name, target, content version, tracks (§3)
    CHANGELOG.md                  ← required · what changed in each content version (§7.6)
    ids.lock.json                 ← required · generated record of every ID (§8.3)
    intro.md                      ← required · Introduction track (§6.1)
    cheatsheet.md                 ← required · Cheat Sheet track (§6.2)
    interview.md                  ← required · Interview track (§6.3)
    deep-dive.md                  ← required · Deep Dive track (§6.4)
    deep-dive-answers.md          ← required for release, optional in drafts (§7.1)
    deep-dive-exercises.md        ← required for release, optional in drafts (§7.2)
    deep-dive-card-examples.md    ← required for release, optional in drafts (§7.3)
    placement.md                  ← should · placement quiz for the course planner (§7.4)
    outcomes.json                 ← should · Skills & Career screen (§7.5)
```

Rules:

- The folder name **must** equal the subject `id`.
- File names are fixed. The tool warns about any other file (`extra-file`), because the app never reads it.
- All text files **must** be UTF-8 with LF line endings. Markdown files **should** end with a newline.
- A package **must not** contain images or other binaries. Use Mermaid, tables or `text` diagrams instead.

---

## 3. `subject.json`

The single source of truth for a subject's metadata. Schema: [schemas/subject.schema.json](schemas/subject.schema.json).

```json
{
  "$schema": "../../docs/content-spec/schemas/subject.schema.json",
  "specVersion": 1,
  "id": "java",
  "name": "Java",
  "category": "language",
  "order": 50,
  "systemImage": "cup.and.saucer",
  "color": "brown",
  "goals": ["backend", "switch"],
  "codeFence": "java",
  "target": {
    "label": "Java 28 · LTS",
    "versions": { "java": "28", "jdk": "28" },
    "verifiedOn": "2027-03-20",
    "notes": "Every code block compiled with JDK 28.0.1."
  },
  "content": { "version": "1.0.0", "updated": "2027-03-20", "reviewed": "2027-03-20", "reviewEveryDays": 180 },
  "releaseNotes": [ { "title": "JDK release notes", "url": "https://openjdk.org/projects/jdk/" } ],
  "tracks": {
    "intro":      { "title": "Java from Zero" },
    "cheatsheet": { "title": "Java Cheat Sheet" },
    "interview":  { "title": "Java Interview Guide" },
    "deepDive":   { "title": "Java Deep Dive", "answers": true, "exercises": true, "cardExamples": true }
  },
  "outcomes": "outcomes.json",
  "placement": "placement.md"
}
```

| Field | Req. | Meaning |
|---|---|---|
| `specVersion` | must | `1` for this document. A future breaking change to the format raises it. |
| `id` | must | `^[a-z][a-z0-9-]{0,23}$`. Prefix of every unit and item ID. **Never change it** once shipped: all progress is lost. |
| `name` | must | Display name ("C#", "CS Fundamentals"). |
| `category` | should | `language` (default), `fundamentals` (shown under "Computer Science") or `engine` (GameDev Academy). |
| `order` | must | Position in pickers and the manifest; lower first. Leave gaps of 10. |
| `systemImage` | must | SF Symbol name. |
| `color` | must | One of `red orange yellow green mint teal cyan blue indigo purple pink brown`. |
| `goals` | should | Course-planner goals the subject is suggested for: `interview`, `switch`, `systems`, `backend`, `fundamentals`. |
| `codeFence` | must | Main code-block language (`java`). The tool warns when a track has no such block (`code-fence`). |
| `target.label` | must | One line shown in the app ("Java 28 · LTS"). Becomes `version` in `languages.json`. |
| `target.versions` | must | Machine-readable versions taught: `{ "java": "28" }`. Free keys; used to see what a package targets. |
| `target.verifiedOn` | should | Date the code blocks were last compiled or run against the target. |
| `target.notes` | may | How it was verified, preview features covered, and so on. |
| `content.version` | must | `MAJOR.MINOR.PATCH` (§9). Must equal the newest `CHANGELOG.md` entry. |
| `content.updated` | must | Date of the last published change. |
| `content.reviewed` | should | Date of the last full correctness review. |
| `content.reviewEveryDays` | should | How often to re-check against new releases. Match the target's release cycle (Rust: 84, six-monthly languages: 180, slow topics: 365). `status` shows when it is due. |
| `releaseNotes` | should | Where new releases are announced. `status` lists them so updates are not missed. |
| `news` | should | Feeds for the subject's News (§13): `{ "name", "kind": "rss" \| "atom" \| "githubReleases", "url" or "repo", "category": "official" \| "release" \| "community" }`. |
| `tracks.<kind>.title` | must | Full title of each of the four tracks. |
| `tracks.deepDive.answers` / `exercises` / `cardExamples` | must for release | `true` when the matching file exists. Only valid on `deepDive`. |
| `outcomes` | should | `"outcomes.json"`. |
| `placement` | should | `"placement.md"`. |
| `lint.skip` | may | Warning codes to turn off for this subject (§10.2), for imported material with a different house style. |

---

## 4. `languages.json` (the index)

The app reads only `Content/languages.json`. It is **generated** from every `Content/*/subject.json` by `index`, sorted by `order`:

```bash
python3 tools/content/academy_content.py index
```

Never edit it by hand: `check` fails when it differs from what `index` would write. The mapping is mechanical (`target.label` → `version`, track files → `<id>/<file stem>`), so the app needs no change when a subject is added. Its `_generated` key is ignored by the app. Schema: [schemas/languages.schema.json](schemas/languages.schema.json).

---

## 5. Markdown rules for every track

Content is rendered by the Markdown Viewer engine: CommonMark, GitHub tables, task lists and strikethrough, footnotes, math, `<details>`, GitHub callouts (`> [!NOTE]`, `> [!TIP]`, `> [!WARNING]`, `> [!IMPORTANT]`, `> [!CAUTION]`) and ` ```mermaid ` diagrams.

### 5.1 Headings

| Level | Role |
|---|---|
| `#` | Document title. Exactly one, first line. Not shown as a unit. |
| (text before the first `##`) | Introduction paragraph. Not shown in the app; use it for authoring notes and the target statement. |
| `##` | A **group** (part or phase) when it has `###` units under it; otherwise the whole `##` section is one unit. |
| `###` | A **unit**. |
| `####`–`######` | Structure inside a unit. In the interview track, `####` is a question (§6.3). |

- Headings **must** be ATX style (`## Title`), not underlined.
- A `##` before the first group with no units under it becomes a unit in "Start Here".
- Reserved titles (case-insensitive): **Contents** is skipped entirely; **How to use this guide**, **References** and **Further reading** become unscheduled reference units, listed last.

### 5.2 Titles and labels

- Groups and units **should** be titled `Label — Title`, with an em dash and a space on each side: `## Part II — Ownership`, `### Lesson 05 — Borrowing`. The label is shown in lists, the title in the reader. The tool warns otherwise (`title-label`).
- A numbered title `### 7. Generics` gets the label `§7` (cheat sheet and interview sections).
- Group subtitles may come from a contents list: `- [Phase I](#phase-i) · Ownership and borrowing`.

Standard labels:

| Track | Group label | Unit label | Unit anchor |
|---|---|---|---|
| intro | `Part I`, `Part II`… | `Lesson 01`… | `lesson-01` |
| cheatsheet | (optional parts) | `N.` → `§N` | heading slug |
| interview | (optional parts) | `N.` → `§N` | heading slug |
| deepDive | `Phase I`, `Phase II`… | `Lecture 01`… (or `Week 01` for weekly courses) | `lecture-01` (`week-01`) |

### 5.3 Anchors

Every intro lesson and deep-dive lecture **must** have an anchor on the line above its heading, so its ID survives retitling:

```markdown
<a id="lesson-05"></a>
### Lesson 05 — Borrowing
```

Anchors are zero-padded to two digits and never reused for a different topic (§8.2).

### 5.4 Links

- Between units of the same track: `[lesson 5](#lesson-05)` or a heading slug.
- To web pages: full `https://` URLs. Links to Markdown on the web (GitHub READMEs, raw `.md`) open inside the app and are saved by Offline Reading; prefer them for official docs where they exist.

### 5.5 Code

- Fence every code block with a language: the subject's `codeFence`, or `bash`, `text`, `json`, `toml`, `xml`, `sql`, `mermaid`… Unknown languages render as plain monospaced text.
- Every block **must** compile or run on the target as shown, unless it is clearly marked as a deliberate error (`// error[E0382]: borrow of moved value`, "This doesn't compile:").
- Printed output goes in a comment or a following ` ```text ` block, and **must** be real output from the target.

### 5.6 Version markers

Mark anything not in the base target so readers know what they need and updates can find it with a search:

- `**New in Java 28**` for features added in the target release itself, when worth pointing out.
- `**Java 29 preview**` (or `**C# 15**` in a C# 14 package) for features beyond the target. Collect these in the intro paragraph of the file ("Features added in C# 15 are marked as such").
- `**Deprecated in Java 28**` / `**Removed in Java 28**` for things readers may still meet in old code.

When the target moves on, search for the markers ([WORKFLOWS.md](WORKFLOWS.md), "Update for a new release").

### 5.7 Study time

The app estimates minutes from the word count (code included): intro 40 words/min, cheat sheet 80, interview 45, deep dive 30. Units **should** take 10–35 minutes; the tool warns over 45 (`unit-length`).

---

## 6. The four tracks

### 6.1 Introduction (`intro.md`)

- 15–25 lessons in 4–6 parts (`## Part I — …`), anchored `lesson-NN`.
- One concept per lesson. Each lesson ends with `#### Try it` (exercises) and `#### Recap`.
- Starts at zero for the subject (install, first program) and ends at the point where the deep dive begins.

### 6.2 Cheat Sheet (`cheatsheet.md`)

- 20–30 numbered sections (`### 1. Variables`), optionally grouped by `##` parts.
- Dense tables and short code; every unit is reference material and never scheduled.

### 6.3 Interview Guide (`interview.md`)

- 25–35 numbered sections, each with several `####` questions; **at least 50** questions in total.
- Every question has a model answer in a `<details>` block, with blank lines around the Markdown inside:

````markdown
#### What is the difference between `==` and `equals()`?

```java
String a = new String("hi");
System.out.println(a == "hi");
```

<details>
<summary>Answer</summary>

`==` compares references…

</details>
````

- Text between the `####` heading and `<details>` (such as code to read) is shown with the question. A `####` heading without `<details>` is left out of Mock Interview and the tool warns (`interview-answer`).

### 6.4 Deep Dive (`deep-dive.md`)

- 10–15 lectures in 3–5 phases (`## Phase I — …`), anchored `lecture-NN`. Weekly courses may use `Week NN` / `week-NN`.
- Each lecture has these `####` sections, in this order (the tool warns about missing ones: `deep-dive-sections`):

  1. **You will be able to**
  2. **Why this matters**
  3. **Key definitions**: at least 3 flashcards, as `- **Term**: definition` (or a `#####` heading per term)
  4. **How it works**
  5. **<Name> example** ("Java example"; "Code example" for language-neutral subjects)
  6. **Walk through**
  7. **Pitfall**
  8. **Verify it**
  9. **Check your understanding**: a numbered list
  10. **Discussion question**
  11. **Summary**

---

## 7. Companion files

### 7.1 Deep-dive answers (`deep-dive-answers.md`)

```markdown
# Java Deep Dive — Answers

## lecture-03                          ← lecture anchor
### Check your understanding           ← same text as the lecture's heading
1. …                                   ← one numbered answer per question, same count
### Discussion question
…
```

Every lecture needs answers; heading text and question counts must match.

### 7.2 Exercises (`deep-dive-exercises.md`)

````markdown
## lecture-01

### Predict the output                 ← title

```java
System.out.println(0.1 + 0.2 == 0.3);
```

- [ ] true
- [x] false                            ← exactly one checked option, at least two options
- [ ] It doesn't compile

Doubles can't represent 0.1 exactly…  ← explanation, shown after answering
````

At least 2 per lecture; vary the position of the right answer. Exercise IDs are numbered in file order (§8.1), so **only append** to a lecture's list; never insert or delete in the middle of a shipped list (replace the text of a retired exercise instead).

### 7.3 Card examples (`deep-dive-card-examples.md`)

````markdown
## lecture-01

### Escape analysis                    ← the Key definitions term, exactly

```java
…
```

Optional caption.
````

Every flashcard needs exactly one non-empty example.

### 7.4 Placement quiz (`placement.md`)

```markdown
# Java Placement Quiz

Intro paragraph (how the quiz works, which target the outputs come from).

## Areas

- intro Part I: core
- intro Part II: core, backend
- deepDive Phase I: systems

## Questions

### p1-1a
Level 1 · intro/lesson-01, intro/lesson-02

Question text and code…

- [x] Right answer
- [ ] Wrong answer

Explanation…

### p2-3a
Level 3 · intro/lesson-07

A short-answer question…

**Model answer**

The answer, graded by the reader.
```

- `## Areas` names every intro part and deep-dive phase by its label, with tags from `core`, `systems`, `backend`, `interview` (none = every goal).
- Question IDs are lowercase, unique and never reused. Convention: `p<part>-<level><letter>` for intro parts, `d<phase>-<level><letter>` for deep-dive phases.
- The `Level` line gives 1 (basic), 2 (working) or 3 (advanced) and the units checked as `<track>/<unit anchor>`. The first unit decides the area.
- Choice questions have exactly one `- [x]` of at least two; short answers have no options and a `**Model answer**`.
- Aim for 2+ questions per area per level used (`placement-coverage`).

### 7.5 Skills & Career (`outcomes.json`)

Schema: [schemas/outcomes.schema.json](schemas/outcomes.schema.json). A `summary` paragraph, 3–6 `roles` (`title`, `detail`) and exactly **one `skills` entry per group** of the intro, deep dive and interview tracks:

```json
{ "track": "intro", "group": "Part II", "headline": "…", "canDo": ["…"], "career": "…" }
```

`group` is the group's label exactly as in the Markdown.

### 7.6 Changelog (`CHANGELOG.md`)

```markdown
# Java content changelog

## 1.1.0 — 2027-09-20

- Target: Java 29 (was Java 28).
- New lesson 21 — Value classes; lecture 05 rewritten for the new GC defaults.
- Fixed: lesson 08 output for `String.format` with locales.

## 1.0.0 — 2027-03-20

- First release.
```

Newest first. Each entry heading is `## <version> — <YYYY-MM-DD>`; the newest must equal `content.version`. Say what changed for the reader, and name anything that resets progress.

---

## 8. Identity and progress

People's progress, review schedules and practice history are stored by ID, in iCloud. Changing an ID silently throws that history away, so IDs are part of the contract.

### 8.1 How IDs are derived

| Thing | ID | Comes from |
|---|---|---|
| Unit | `<id>/<track>/<anchor>` | `<a id>` above the heading, else the slug of the title without its label |
| Group | `<id>/<track>/<slug of the whole ## heading>` | the `##` heading text |
| Flashcard | `<unit ID>#card-<slug of term>` | the Key definitions term |
| Interview question | `<unit ID>#q-<slug of question>` | the `####` heading text |
| Exercise | `<unit ID>#ex-<n>` | position in the lecture's list, from 1 |
| Placement question | `<id>/placement/<question id>` | the `###` heading |
| Skill | `<track>/<group label>` | `outcomes.json` |

Slugs are lowercased, spaces become `-`, and punctuation other than `-` and `_` is dropped ("What is Box&lt;T&gt;?" → `what-is-boxt`).

### 8.2 What resets progress

| Change | Effect | Allowed in |
|---|---|---|
| Edit body text, code, definitions, answers | none | PATCH |
| Retitle an anchored unit | none | PATCH |
| Add units, questions, cards, exercises at the end | new items appear | MINOR |
| Reword an interview question heading | that question's history resets | MINOR, noted in changelog |
| Rename a flashcard term | that card's schedule resets | MINOR, noted in changelog |
| Delete or reorder exercises in a shipped list | later exercises take over earlier IDs | avoid; replace text instead |
| Rename a group heading | group ID changes; update `outcomes.json` and `placement.md` labels | MINOR |
| Remove a unit or change its anchor | its progress and reviews are lost | MAJOR, noted in changelog |
| Change the subject `id` | everything is lost | never |

Never reuse a removed anchor or ID for different material: old progress would attach to the wrong thing. Retire it and pick the next free number (`lesson-21`), even if the lesson sits earlier in the file. Anchor numbers are identities, not positions; the label (`Lesson 08`) is what readers see and can be renumbered freely.

### 8.3 `ids.lock.json`

Generated by `lock <id>`: every unit, card, question, exercise and placement ID of the published package. `check` compares the current files with it and **fails** if any locked ID disappeared, listing them. When a removal is intended, bump the version (§9), say so in the changelog, and run `lock` again. New IDs only produce a note to re-lock. Commit the lock file with the content.

---

## 9. Versioning

There are two independent versions.

**Target version** (`target`): what release the material teaches. It changes when the language moves on (Java 28 → 29) and the content is brought up to date.

**Content version** (`content.version`, semantic versioning) for the package:

| Bump | When |
|---|---|
| **MAJOR** | Units removed or re-anchored (progress lost), or a restructure of a track. |
| **MINOR** | A new target release, new units or items, reworded questions or renamed terms, a new companion file. |
| **PATCH** | Corrections and clarifications that keep every ID. |

Every published change raises the content version, adds a changelog entry, and updates `content.updated` (`bump` does all three). A full correctness review also sets `content.reviewed`.

---

## 10. Validation

### 10.1 Commands

```bash
python3 tools/content/academy_content.py check            # every subject + the index
python3 tools/content/academy_content.py check java --draft  # minimum counts as warnings while writing
cd Packages/StudyCore && swift test                       # the app's own parser: final word
```

`check` mirrors the app's parser and reports, per subject: missing files, units with no anchor, duplicate IDs, unknown lectures or terms in companion files, answer counts, exercises without exactly one right option, placement references to missing units, outcomes that don't match the groups, a changelog that disagrees with `subject.json`, lost IDs against `ids.lock.json`, and a stale `languages.json`. It exits non-zero on any error, so it can run in CI or a pre-commit hook.

### 10.2 Warning codes

| Code | Meaning |
|---|---|
| `anchor` | An intro lesson or deep-dive lecture has no `<a id>` |
| `title-label` | A unit title isn't `Label — Title` |
| `unit-length` | A unit is longer than about 45 minutes |
| `code-fence` | A track has no code block in the subject's `codeFence` |
| `deep-dive-sections` | A lecture lacks one of the standard `####` sections |
| `interview-answer` | An interview `####` has no `<details>` answer |
| `placement-coverage` | A placement area has fewer than 2 questions |
| `extra-file` | A file in the package that the app never reads |

A subject may list codes in `lint.skip` (Swift does, for its ported weekly course).

### 10.3 Release minimums

`check` without `--draft` enforces what the tests enforce: at least 3 Key definitions per lecture, at least 50 interview questions with answers, the three deep-dive companion files present and complete (answers for every lecture, 2+ exercises per lecture, an example for every card).

---

## 11. Changing this specification

The spec, the tool and the app's parser change together. A change that existing packages already satisfy keeps `specVersion` at 1 and is noted at the end of this file. A change that requires edits to existing packages raises `specVersion`, and the tool learns to read both versions until every package is migrated.

### History

- **1** (2026-12-21): first version. Formalises the format the four launch subjects use, and adds `subject.json`, `CHANGELOG.md`, `ids.lock.json` and the generated `languages.json`.
- **1** (2026-12-21): §12, publishing content updates, added. No package changes.
- **1** (2026-12-26): §13, news, and the optional `news` key in `subject.json` added. No package changes.

---

## 12. Publishing content updates

The app updates its content from GitHub without a new app build. What it downloads is built from the same `Content/<id>/` packages.

### 12.1 What is published

`academy_content.py pack` checks every package, then writes into one folder:

- `<id>-<version>.pack` for each subject whose `content.version` changed since the last publish: the raw DEFLATE of a JSON object `{format, id, version, specVersion, entry, files}`, where `entry` is the subject's `languages.json` entry and `files` maps each spec file name to its text.
- `catalog.json`: `format`, `catalogVersion` (`YYYYMMDDHHMM`, grows with every publish), `published`, and one entry per subject with `id`, `name`, `version`, `specVersion`, `updated`, `target`, `url`, `sha256`, `bytes` and `changes` (the bullet lines of that version's changelog entry). Unchanged subjects keep the entry, and the pack URL, of the previous catalog.

`academy_content.py sign catalog.json` writes `catalog.json.sig`, the base64 Ed25519 signature of the catalog's bytes, with the private key in `$CONTENT_SIGNING_KEY`. The app holds the public key and ignores a catalog whose signature doesn't match; each pack is then checked against the `sha256` and `bytes` in the signed catalog.

### 12.2 How it is published

The **Publish content** workflow (`.github/workflows/publish-content.yml`) runs when a push to `main` changes `Content/` or the tool, and on demand. It runs `check`, downloads the catalog published last, packs, signs, and creates a GitHub Release named `content-YYYYMMDD-HHMM` with the new packs and the catalog, marked as latest. Nothing is released when no version changed.

So **merging to `main` is the approval**: drafts on branches and in pull requests never reach the app. Bump `content.version` (`T bump`) in every change that should reach readers; a change without a bump is published with the next bump of that subject.

The app reads `https://github.com/bekironat/CodingAcademy/releases/latest/download/catalog.json`. Don't create other releases in the repository, or create them with "Set as latest release" off.

### 12.3 What the app does

- Checks the catalog at most once a day, and when you tap Check for Updates in Settings.
- Uses a pack only when its version is newer than the content bundled in the app, and its `specVersion` and `format` are ones the app reads.
- With Update Automatically on (the default), PATCH and MINOR updates download on Wi-Fi and apply at the next launch. MAJOR updates always ask, because they can remove units (§8.2).
- Installing from Settings applies at once. Settings can revert a subject to its previous version, or to the bundled content.

### 12.4 The signing key

The private key is the base64 of 32 raw Ed25519 bytes, stored as the repository secret `CONTENT_SIGNING_KEY` and kept offline by the maintainer. If it is ever lost, generate a new pair, put the new public key in `ContentUpdater.publicKey`, and ship an app update: older builds then stop taking content updates, but keep the content they have.

---

## 13. News

Each subject can list news sources under `news` in `subject.json`: its official blog, its release page and a few well-known community sites. Prefer official sources; add a community source only when it is long-running, free to read and about the subject itself.

```json
"news": [
  { "name": "Rust Blog", "kind": "atom", "url": "https://blog.rust-lang.org/feed.xml", "category": "official" },
  { "name": "Rust releases", "kind": "githubReleases", "repo": "rust-lang/rust", "category": "release" },
  { "name": "This Week in Rust", "kind": "atom", "url": "https://this-week-in-rust.org/atom.xml", "category": "community" }
]
```

### 13.1 How it is collected

The **Collect news** workflow (`.github/workflows/news.yml`) runs `tools/news/collect_news.py` once a day and uploads one `<id>.json` per subject to the `news` GitHub Release (never marked latest, so it doesn't affect content updates). It keeps the 40 newest items of the last 90 days, at most 15 per source, skips GitHub pre-releases and drafts, and keeps a failing source's items from the day before. Run it by hand with "Run workflow", or locally with `python3 tools/news/collect_news.py --out build/news`.

### 13.2 The news file

```json
{ "format": 1, "subject": "rust", "updated": "2026-12-26T05:17:00Z",
  "items": [ { "id": "3f2a…", "title": "Announcing Rust 1.93.0", "link": "https://blog.rust-lang.org/…",
               "source": "Rust Blog", "kind": "post", "date": "2026-12-20T00:00:00Z", "excerpt": "…" } ] }
```

`kind` is `release`, `post` (official) or `community`. `excerpt` is plain text of at most 300 characters: the app links to the article and never copies it. The app ignores items with a non-https link, an unknown kind or a date over 90 days old.

### 13.3 What the app does

Today shows *What's New in <subject>* for today's subject: the three newest items, with a release from the last 14 days first, and a link to the full list. News has every item, filtered by kind and subject, and marks items you haven't opened. The app checks for new news at launch and when it comes back to the foreground, at most every four hours, and keeps the last news for offline use.
