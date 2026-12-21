# Content specification

Everything needed to add a subject to Coding Academy, or to bring one up to date when its language has a new release, without touching app code.

| File | What it is |
|---|---|
| [SPEC.md](SPEC.md) | The specification (v1): package layout, `subject.json`, Markdown rules, every file format, IDs and progress, versioning, validation. |
| [WORKFLOWS.md](WORKFLOWS.md) | Recipes: add a subject, update for a new release (Java 28 → 29), import a package, fix a mistake, retire a subject. |
| [schemas/](schemas/) | JSON Schemas for `subject.json`, `outcomes.json` and the generated `languages.json`. Editors such as VS Code use them for completion through the `$schema` key. |
| [templates/subject/](templates/subject/) | A complete skeleton package. `academy_content.py new` copies it. |
| [../../tools/content/academy_content.py](../../tools/content/academy_content.py) | The content tool (Python 3.9+, standard library only). |
| [../AUTHORING.md](../AUTHORING.md) | Writing style and the reasoning behind each track. |

## In one minute

Each subject is a self-contained folder:

```
Content/java/
  subject.json      metadata: name, icon, target release, content version, track titles
  CHANGELOG.md      what changed in each content version
  ids.lock.json     generated: every progress ID, so updates can't lose them silently
  intro.md  cheatsheet.md  interview.md  deep-dive.md
  deep-dive-answers.md  deep-dive-exercises.md  deep-dive-card-examples.md
  placement.md  outcomes.json
```

`Content/languages.json`, the index the app reads, is generated from the `subject.json` files.

```bash
alias T='python3 tools/content/academy_content.py'
T status                  # subjects, targets, versions, when each is due for review
T new java --name Java --fence java
T check java --draft      # while writing
T check                   # before committing: every subject + the index
T bump java minor --target-label "Java 29" --target-version java=29 --note "Target: Java 29."
T lock java               # record IDs after an intended change
T index                   # rebuild Content/languages.json
T import ~/Downloads/java --replace   # bring in a package written elsewhere
```

`swift test` in `Packages/StudyCore` runs the app's own parser over every subject and is the final check.
