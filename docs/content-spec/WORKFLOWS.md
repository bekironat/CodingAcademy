# Content workflows

Recipes for the jobs that come up again and again. Each one ends with the same gate:

```bash
python3 tools/content/academy_content.py check     # must print no errors
cd Packages/StudyCore && swift test                # must pass
```

The rules behind every step are in [SPEC.md](SPEC.md). Run everything from the repository root; `T` below is short for the content tool:

```bash
alias T='python3 tools/content/academy_content.py'
```

---

## 1. Add a new subject (for example Java)

1. **Start from the template.**

   ```bash
   T new java --name Java --fence java            # --category fundamentals for a non-language topic
   ```

   This creates `Content/java/` with every file of the spec, filled with placeholders.

2. **Fill in `subject.json`**: SF Symbol, colour, goals, `target` (label, versions, `verifiedOn`), `releaseNotes` and the four track titles.

3. **Write the four tracks** (`intro.md`, `cheatsheet.md`, `interview.md`, `deep-dive.md`) following SPEC §5–6. Anchor every lesson and lecture from the start. Check as you go:

   ```bash
   T check java --draft
   ```

4. **Write the companion files**: answers, exercises and card examples for every lecture, then `placement.md` and `outcomes.json`. Set `answers`, `exercises` and `cardExamples` to `true` on the deep-dive track.

5. **Verify the code.** Compile or run every code block against the target and check every printed output. Set `target.verifiedOn` and `content.reviewed` to today.

6. **Publish.**

   ```bash
   T check java              # no --draft: release minimums now apply
   T lock java               # records every ID
   T index                   # adds Java to Content/languages.json
   ```

7. Add a few expectations for the subject to `CatalogTests.swift` (unit counts, first IDs), run `swift test`, build the app and look at a lesson, a lecture, flashcards and a mock interview on a device.

8. Update the subject tables in `README.md` and `docs/AUTHORING.md`, and commit the package, `languages.json` and the tests together.

9. **Reach readers.** Merging to `main` runs the Publish content workflow, which releases a pack for every subject whose `content.version` changed (SPEC §12). Installed apps pick it up within a day, without an app update.

---

## 2. Update a subject for a new release (for example Java 28 → Java 29)

The goal is to teach the new release without losing anyone's progress.

1. **See what is due.** `T status` lists each subject's target, when it was last reviewed, when the next review is due, and the release-notes pages to read.

2. **Make a list of changes** from the release notes, sorted into:
   - *new features* worth teaching (new lessons, new sections, new questions);
   - *changed behaviour* that makes current text or output wrong;
   - *preview features* that became final, and finals that were deprecated or removed.

   Search the package for version markers (SPEC §5.6) to find text that mentions the old and next release:

   ```bash
   grep -rn "Java 29 preview\|New in Java 28\|Deprecated in" Content/java/
   ```

3. **Bump the version and target first**, so the changelog collects the work as you go:

   ```bash
   T bump java minor --target-label "Java 29" --target-version java=29 \
       --note "Target: Java 29 (was Java 28)."
   ```

4. **Edit in place, keeping IDs** (SPEC §8.2):
   - Fix wrong text and outputs directly (no ID changes).
   - Add a new lesson with the **next free anchor**, wherever it fits in the reading order: `<a id="lesson-21"></a>` above `### Lesson 09 — Value classes`. Renumber the visible labels if you like; never the anchors.
   - Add interview questions and flashcards freely; add exercises only **at the end** of a lecture's list.
   - Turn `**Java 29 preview**` markers into plain text (or `**New in Java 29**`), and add markers for anything you mention from the next preview.
   - Update `placement.md` questions whose answers changed, and give new lessons a question or two.

5. **Re-verify all code** against the new release, not only the code you touched: behaviour and output can change under unchanged code. Set `target.verifiedOn` and `content.reviewed`.

6. **Check, then lock.**

   ```bash
   T check java
   ```

   If `check` lists IDs that disappeared, either restore the anchor or heading (usual), or accept the loss: name it in the changelog, make sure the bump is big enough (MAJOR for lost units, MINOR for lost cards or questions), then `T lock java`. Run `T lock java` in any case to record the new IDs, and `T index` to publish the new `target.label`.

7. Finish the changelog entry, run `swift test`, and commit with a message like `Update Java content to Java 29 (1.1.0)`.

### Version strategy for long-term releases

If people may still need the old release (an LTS such as Java 25 while Java 29 is current), keep one package on the version most learners use and note the others with markers. Two packages for one language (`java` and `java-lts`) double the upkeep and split progress; use them only if the two really are different courses.

---

## 3. Import a package written outside the repository

Content can be written anywhere (by another person, another tool or another Claude session) as long as it is a complete package folder (SPEC §2) with its own `subject.json`.

```bash
T import ~/Downloads/java                      # new subject: validate, copy, index, lock
T import ~/Downloads/java --replace            # update: also needs a higher content.version
T import ~/Downloads/java --replace --allow-removed   # update that knowingly drops IDs
```

`import` validates the folder first and copies nothing if there is any error. For an update it also requires a higher `content.version` than the installed one, compares the new IDs with the installed `ids.lock.json`, and refuses removals unless `--allow-removed` is given **and** the version bump is big enough. It copies only the files the spec names (any `ids.lock.json` in the source is ignored and regenerated), then rebuilds `languages.json` and the lock. Run `swift test` afterwards.

---

## 4. Fix a mistake

1. Edit the text.
2. `T bump <id> patch --note "Fixed: lesson 08 output for String.format."`
3. `T check <id>`, `T index` (the label is unchanged, but this keeps the habit), commit.

---

## 5. Retire a subject

Removing a subject deletes everyone's progress in it from the app's view. Prefer leaving it in place with a changelog note. If it must go: move `Content/<id>/` to a backup, run `T index`, remove its expectations from the tests, and say so in the release notes of the app.

---

## 6. Checklist before committing content

- [ ] `T check` passes with no errors
- [ ] `swift test` passes
- [ ] `content.version` raised and `CHANGELOG.md` entry written
- [ ] `ids.lock.json` and `languages.json` regenerated and committed
- [ ] every code block verified against `target.versions`; `verifiedOn` updated
- [ ] README / AUTHORING subject tables updated if counts or targets changed
