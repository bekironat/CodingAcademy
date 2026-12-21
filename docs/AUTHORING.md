# Authoring guide

> The formal rules (package layout, `subject.json`, IDs, versioning, validation) are in the [content specification](content-spec/README.md); recipes for adding a subject or updating one for a new release are in [content-spec/WORKFLOWS.md](content-spec/WORKFLOWS.md). This guide covers how to write each track.

All content is Markdown, rendered by the Markdown Viewer engine (CommonMark + GitHub extensions, callouts, Mermaid, `<details>`, footnotes, math). The app cuts each file into study units by its headings, so the heading layout matters; everything else is free-form.

## The manifest

Each subject is a package folder, `Content/<id>/`, with a `subject.json` that holds its metadata: name, SF Symbol, colour, category, course-planner goals, the release it targets, its content version and the titles of its four tracks. `Content/languages.json`, the list the app reads, is generated from those files, so never edit it by hand:

```bash
python3 tools/content/academy_content.py index
```

The optional `category` decides where the subject appears in the app's pickers: `"language"` subjects are listed under Languages and `"fundamentals"` subjects (language-neutral computer science, such as `cs`) under Computer Science. Game engines belong in GameDev Academy, which shares this format and uses `"engine"`. The subject `id` is used in every unit ID: never rename it once people have progress.

Start a new subject with `python3 tools/content/academy_content.py new <id> --name <Name> --fence <lang>`, which copies [the template](content-spec/templates/subject/). Every field of `subject.json` is described in [SPEC.md §3](content-spec/SPEC.md#3-subjectjson).

`outcomes.json` feeds the Skills & Career screen: a `summary` of where the language is used, `roles` (`title`, `detail`), and one `skills` entry per part or phase of the intro, deep dive and interview tracks (`track`, `group` as the part's label such as `"Part II"`, `headline`, `canDo` list, `career`). The tests check that every part has exactly one skill. See `Content/rust/outcomes.json`.

## Heading layout (all four tracks)

```markdown
# Document title                     ← skipped

Intro paragraph                      ← not shown in the app

## How to use this guide             ← a reference unit (unscheduled)

## Contents                          ← skipped entirely

## Part I — Getting started          ← a group: label "Part I", title "Getting started"

<a id="lesson-01"></a>               ← optional stable ID for the next unit
### Lesson 01 — Hello, Cargo         ← a unit: label "Lesson 01", title "Hello, Cargo"

#### Any subheading                  ← inside the unit

### 2. Borrowing                     ← numbered units get the label "§2"

## References                        ← a reference unit, shown last
```

Rules:

- `##` starts a group (part or phase); `###` starts a unit. Use `####` and below inside units.
- A `##` section with no `###` units under it becomes a single unit (in "Start Here" if it comes before the first group).
- Sections titled **Contents** are skipped; **How to use this guide**, **References** and **Further reading** become unscheduled reference units.
- Unit IDs come from an `<a id="...">` anchor right above the heading if there is one, otherwise from the title (without its label). Anchor every lesson and lecture so you can retitle them freely.
- Titles: `Label — Title` (em dash with spaces) or `N. Title`.
- Links between sections: `[lesson 5](#lesson-05)` or a heading slug. Links open the right unit.

Estimated study time comes from the word count (code included): Introduction 40 words/minute, Interview 45, Deep Dive 30. Keep units roughly 10–35 minutes.

## Track conventions

**Introduction**: one concept per lesson; end each with **Try it** exercises and a short **Recap**.

**Cheat Sheet**: dense lookup tables and code; every unit is reference, so it is never scheduled.

**Interview**: each `###` section holds several `####` questions. Put each model answer in a collapsible block, with blank lines around the Markdown inside:

```markdown
#### What is ownership?

<details>
<summary>Answer</summary>

Every value has exactly one owner...

</details>
```

The Practice tab's **Mock Interview** uses these questions: every `####` heading in a section is a question, anything between the heading and the `<details>` block (such as code to read) is shown with it, and the inside of the `<details>` block is the model answer. A heading with no `<details>` block after it is left out. Question IDs come from the heading text, so rewording a question resets its practice history.

**Deep Dive**: each lecture has these `####` sections: You will be able to, Why this matters, Key definitions, How it works, *Subject* example (Rust example, C# example; Code example for CS Fundamentals), Walk through, Pitfall, Verify it, **Check your understanding** (a numbered list), **Discussion question**, Summary.

**Key definitions** become the Practice tab's flashcards: the term on the front, the definition on the back. Write them as a bullet list, one term per item, with the term in bold followed by a colon:

```markdown
#### Key definitions

- **Size**: the number of bytes between consecutive elements in an array of the type.
- **Niche**: a bit pattern a type can never hold.
```

A `#####` heading per term with the definition below it works too. A card's ID is `<lecture ID>#card-<term as a slug>` (`rust/deepDive/lecture-01#card-size`), so renaming a term resets that card's schedule; editing the definition doesn't.

## Current subjects

| ID | Category | Targets | Intro | Cheat sheet | Interview | Deep Dive |
|---|---|---|---|---|---|---|
| `rust` | language | Rust 1.100, 2024 edition | 20 lessons | 23 sections | 30 sections | 13 lectures |
| `csharp` | language | C# 14 / .NET 10 LTS, C# 15 notes | 20 lessons | 27 sections | 30 sections | 13 lectures |
| `swift` | language | Swift 6.4, Swift 6 language mode | 20 lessons | 106 sections | 30 sections | 68 weekly lectures (labelled `Week NN`, anchors `week-NN`) |
| `cs` | fundamentals | Language-neutral; examples in Python (Rust, C, SQL where needed) | 20 lessons | 27 sections | 30 sections | 13 lectures |

Code blocks use the fence language of the subject (`rust`, `csharp`, `xml`, `bash`, …; `python` for CS Fundamentals); the renderer highlights the languages it knows and shows others as plain monospaced text.

## Model answers for the Deep Dive

The answers live in a separate file so lecture files stay clean:

```markdown
## lecture-03                        ← the lecture's anchor
### Check your understanding         ← same text as the lecture's question heading
1. ...                               ← one numbered answer per question
### Discussion question
...
```

The app shows each answer block right after its question section, behind **Show Answers**. The tests fail if an answer heading doesn't match a question heading, if a lecture is missing answers, or if the numbers of questions and answers differ.

## Exercises for the Deep Dive

`<id>/deep-dive-exercises.md` holds multiple-choice exercises, checked by the app. They are shown at the end of each lecture and in the Practice tab's **Exercises** session:

````markdown
## lecture-01                         ← the lecture's anchor (or its unit ID)

### Predict the output                ← one exercise; the heading is its title

```rust
println!("{}", std::mem::size_of::<Option<&u8>>());
```

- [ ] 1
- [x] 8                               ← exactly one option is checked: the right answer
- [ ] 16

`&u8` is never null, so `None` uses the null niche and the option stays 8 bytes.   ← the explanation
````

Everything between the `###` heading and the option list is the question; everything after the list is the explanation shown once the reader answers. Give each lecture at least two exercises and vary the position of the right answer. Exercise IDs are `<lecture ID>#ex-<n>`, numbered in file order, so add new exercises at the end of a lecture's list.

## Card examples for the Deep Dive

`<id>/deep-dive-card-examples.md` gives each flashcard an example, shown under the definition when the card is flipped:

````markdown
## lecture-01                         ← the lecture's anchor

### Size                              ← the term exactly as in Key definitions

```rust
#[repr(C)] struct Record { a: u8, b: u32 }
assert_eq!(std::mem::size_of::<Record>(), 8);
```

Optional caption or text diagram.
````

## Checking your work

```bash
python3 tools/content/academy_content.py check      # layout, companion files, lost IDs, index
cd Packages/StudyCore && swift test                 # the app's own parser
```

`check` also compares each subject with its `ids.lock.json` and fails if an ID that people may have progress on has disappeared (see [SPEC.md §8](content-spec/SPEC.md#8-identity-and-progress)).

`ManifestTests` checks every language: all four files exist and parse into unique, non-overlapping units, and references come last. Add a few language-specific expectations (unit counts, first IDs) to `CatalogTests.swift` when you add a language.

`PracticeContentTests` checks the practice material of every subject: each lecture has at least three Key definitions, each interview guide has at least 50 questions with answers, and every deep-dive track declares its exercises and card-examples files. When those files exist it parses them and fails on any problem: an unknown lecture anchor, an exercise without exactly one checked option among at least two, a lecture with fewer than two exercises, an example for a term that isn't a card, a duplicate example, or a card without an example. When a file doesn't exist yet, it is skipped.
