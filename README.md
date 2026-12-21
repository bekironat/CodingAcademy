# Coding Academy

A daily study app for programming languages and computer science fundamentals, for iPhone, iPad and Mac. It is built on the same design as Swift Academy and renders its lessons with the Markdown Viewer engine.

Every subject has four tracks, each written as one Markdown file:

| Track | What it is | Scheduled? |
|---|---|---|
| **Introduction** | A beginner's course, lesson by lesson | Yes |
| **Cheat Sheet** | Syntax and library lookup, one section per topic | No, browse it any time |
| **Interview** | Interview questions with model answers behind **Answer** | Yes, with spaced reviews |
| **Deep Dive** | Lectures on how the language works underneath, with model answers behind **Show Answers** and exercises at the end | Yes, with reviews when you grade a lecture Partly or Missed |

Current subjects:

| Subject | Category | Targets | Intro | Cheat Sheet | Interview | Deep Dive |
|---|---|---|---|---|---|---|
| **Rust** | Language | Rust 1.100, 2024 edition | 20 lessons | 23 sections | 30 sections | 13 lectures |
| **C#** | Language | C# 14 on .NET 10 LTS, with C# 15 / .NET 11 notes | 20 lessons | 27 sections | 30 sections | 13 lectures |
| **Swift** | Language | Swift 6.4, Swift 6 language mode, iOS 27 | 20 lessons | 106 sections | 30 sections | 68 weekly lectures |
| **CS Fundamentals** | Computer Science | Language-neutral: data structures, algorithms, complexity, concurrency, memory, OS, networking, databases, system design, OOP; examples in Python | 20 lessons | 27 sections | 30 sections | 13 lectures |

Swift's cheat sheet and deep dive (with its model answers, exercises and flashcard examples) are ported from Swift Academy, which stays a separate app; its intro and interview guide were written for Coding Academy.

Game engines (Unity, Unreal Engine, Godot) live in a separate app, GameDev Academy, built on the same design.

## How the daily plan works

- **Daily goal**: 1 hour by default, for the subject selected in Settings (or with the globe button on the Learn tab).
- **Introduction first**: by default the introduction gets all new-material time until it's finished. Turn this off in Settings to mix tracks from day one.
- **Balance**: sliders in Settings set how new-material time is shared between Introduction, Deep Dive and Interview. A finished track hands its time to the others.
- **Spaced reviews**: up to 10 minutes go to reviews of interview sections you've studied, and of deep-dive lectures you graded **Partly** or **Missed**. Intervals are 1, 4, 10, 25 and 60 days.
- **Recall grading**: after a lecture's model answers and at the end of each review, grade yourself **Missed / Partly / Got It**. Got It moves the unit to the next interval, Partly repeats the current one, Missed brings it back tomorrow. Exercise results and mock-interview grades count too (the lowest grade of the day wins); flashcard grades have their own schedule.
- **A stable plan**: each day's plan depends only on what you finished *before* that day, so it doesn't move while you tick items off, and every device computes the same plan.
- Lessons are never split; the last track of the day fills what's left of the hour, but always gets at least one unit.
- **Streaks**: a day counts once you study a few minutes (10 by default, set in Settings), finish the plan, or grade 10 practice items. Every 7 studied days earn a **streak freeze** (hold up to 2), which covers a missed day by itself. Streaks are worked out from your study history, so they sync like everything else.
- **Progress**, **reminders**, the **widget** and **iCloud sync** work as in Swift Academy.

## Features

- **Today**: a progress ring for the plan with an inner ring for the minutes that keep the streak, the streak and freezes, and the day's items, grouped by track, with check-off buttons.
- **Celebrations**: a toast, confetti and a haptic when the streak is kept for the day, the plan is done, a badge is earned or a skill is unlocked.
- **Skills & Career**: what each finished part or phase lets you build and what it adds to your career, plus where the language is used and the roles it leads to (from `Content/<id>/outcomes.json`).
- **Reminders**: the daily reminder, plus an evening streak reminder only on days the streak isn't kept yet.
- **Learn**: the subject's home, with its four tracks, progress in each, and "Continue" links to the next unit of each track.
- **Track lists**: every lesson, section or lecture grouped by part, with search.
- **Reader**: the Markdown Viewer renderer (syntax-highlighted Rust, tables, callouts, Mermaid diagrams, collapsible `<details>` answers), links between sections, previous/next navigation (on the Mac also ⌥⌘← / ⌥⌘→), text size, wrap and line-number options. Links to Markdown on the web (GitHub READMEs, raw `.md` files) open inside the app; other web pages open in the browser.
- **Practice**: short sessions on what you've studied, for the current subject or for all subjects:
  - **Flashcards** from each lecture's Key definitions, with code or diagram examples when the subject has a card-examples file. Cards have their own spaced schedule (1, 3, 7, 16, 35 and 80 days; a missed card comes back tomorrow), up to 10 new cards a day from lectures you've studied. The session menu has **Start Over**, **Practice All Studied Cards** (up to 30, last missed first) and **Reset Card Progress**.
  - **Mock Interview**: random questions from the interview guide against a timer (3–15 questions, 1–5 minutes each). Answer out loud, reveal the model answer and grade yourself; missed or half-known questions come first next time.
  - **Exercises**: up to ten predict-the-output and multiple-choice questions from lectures you've studied, checked by the app. Each lecture's exercises are also at the end of the lecture.
- **Progress**: streaks and freezes, badges (earned and still ahead, with progress), a link to Skills & Career, time studied, per-track forecasts with finish dates, the last 14 days, a 12-week heat map and progress per part.
- **Offline Reading** (Settings): downloads the Markdown documents on the web that lessons link to, after a confirmation, so they open without a connection.
- **Shortcuts and Siri**: *Start Today's Session* opens the next item of today's plan, *Quiz Me* starts flashcards, a mock interview or exercises, and *Today's Study Progress* says how far along today's plan is without opening the app.
- **Live Activity** (iPhone): *Start Study Session* on Today shows the current item, items done and minutes left on the Lock Screen and in the Dynamic Island; it ends by itself when the plan is done.

## Layout

```
Content/
  languages.json             The list of subjects the app reads (generated from each subject.json)
  rust/subject.json          Subject metadata: target release, content version, track titles
  rust/CHANGELOG.md          What changed in each content version
  rust/ids.lock.json         Every progress ID, so updates can't silently lose them (generated)
  rust/intro.md              Introduction
  rust/cheatsheet.md         Cheat Sheet
  rust/interview.md          Interview guide (answers inline in <details>)
  rust/deep-dive.md          Deep Dive lectures
  rust/deep-dive-answers.md  Model answers for the Deep Dive questions
  rust/deep-dive-exercises.md       Multiple-choice exercises per lecture (optional)
  rust/deep-dive-card-examples.md   Code or diagram examples for the flashcards (optional)
  csharp/                    The same files for each other subject
docs/AUTHORING.md            How to write content and add a language
docs/content-spec/           Content specification, workflows, JSON schemas and a subject template
tools/content/               academy_content.py: check, index, lock, bump, new and import subject packages
Packages/StudyCore/          Pure Swift: manifest, splits files into units, daily planner, recall grades, flashcards,
                             interview questions, exercises, streaks, widget snapshot (tested)
App/Sources/Model/           SwiftData records, study store, preferences, reminders, content loader, offline pack,
                             study session (Live Activity)
App/Sources/Views/           Today, Learn, Practice, track lists, reader, progress, settings
App/Sources/Intents/         App Intents and App Shortcuts
Widgets/Sources/             WidgetKit extension: the Today widget and the study-session Live Activity
project.yml                  XcodeGen spec (CodingAcademy.xcodeproj is generated from it)
```

The `MarkdownCore` and `MarkdownRendering` packages come from `~/Claude/MarkdownViewer/Packages` and are referenced by relative path, exactly as in Swift Academy, so the folders must stay side by side:

```
~/Claude/MarkdownViewer
~/Claude/SwiftAcademy
~/Claude/CodingAcademy
```

## Build

```bash
cd ~/Claude/CodingAcademy
xcodegen generate
open CodingAcademy.xcodeproj
```

Signing uses the same team as Swift Academy (`DEVELOPMENT_TEAM` in `project.yml`). The identifiers are new, so Xcode's automatic signing registers them on first build:

- bundle ID `app.codingacademy.CodingAcademy` (widget: `app.codingacademy.CodingAcademy.Widgets`)
- iCloud container `iCloud.app.codingacademy.CodingAcademy`
- App Group `group.app.codingacademy.CodingAcademy`
- URL scheme `codingacademy://`

Simulator builds run without a team. Without a signed iCloud capability, progress is stored on the device only.

Tests:

```bash
cd Packages/StudyCore && swift test
```

The catalog and answer tests run against every language in `Content/languages.json`, so they catch structural mistakes as soon as you add or edit content.

## Adding a language

Adding a subject is a content change; no Swift code changes are needed. See [docs/AUTHORING.md](docs/AUTHORING.md). In short:

1. Create `Content/<id>/` with `intro.md`, `cheatsheet.md`, `interview.md`, `deep-dive.md` and optionally `deep-dive-answers.md`, `deep-dive-exercises.md`, `deep-dive-card-examples.md` and `outcomes.json`, following the authoring guide.
2. Add an entry to `Content/languages.json`.
3. Run `swift test` in `Packages/StudyCore`, then build.

Progress is stored per unit ID (`rust/intro/lesson-05`), so subjects never interfere with each other, and switching subject keeps your progress in each.

## Updating content

Unit IDs are stable across revisions:

- lessons and lectures are identified by their `<a id="...">` anchors (`lesson-05`, `lecture-03`);
- interview and cheat-sheet sections by their title without the number.

Keep anchors when you edit a file and progress carries over. Renaming an interview section's title resets that section's progress. Practice items are identified inside their unit: flashcards by their term, interview questions by their text and exercises by their position, so renaming a term or rewording a question resets only that item's practice history.

### Content updates without an app update

Merging a content change into `main` publishes it: the Publish content workflow packs every subject whose `content.version` changed, signs the catalog and attaches it to a GitHub Release. The app checks that catalog once a day and installs newer content (Settings › Content Updates). Small updates apply at the next launch; big ones that reorganize lessons ask first, and any update can be reverted. Details: [SPEC §12](docs/content-spec/SPEC.md#12-publishing-content-updates).

## License

Copyright (C) 2026 bekironat

Coding Academy is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 (GPL-3.0). If you distribute a modified version, you must release its source code under the same license. See [LICENSE](LICENSE) for the full text. It builds on [MarkdownViewer](https://github.com/bekironat/MarkdownViewer), also GPL-3.0.
