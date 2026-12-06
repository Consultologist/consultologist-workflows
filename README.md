# consultologist-workflows

Workflow package sources for [Consultologist](https://app.consultologist.ai).
This repo is the **canonical authoring home** for repo-owned packages;
the app repo carries the engine that interprets them. Seeded from the app
repo (Consultologist-Blazor) on 2026-07-23; design in its
`docs/customizable-workflow/content-repos.md`.

| Package | What it is |
|---|---|
| `general` | The production consult workflow: one input, one assembled note. |
| `test/general` | The `general` workflow as the editor evolves it, at the newest format (specVersion 30): a nested name (`packages/test/general`), the SNOMED tool guidance read inline as a **snippet** by the four concept prompts (a migrated prelude), the letrozole counselling instruction read inline through the `assessment_plan` standards item (`{{ macro.letrozole_prescription_text.prompt }}`), and one macro appended to the note. A proving ground for the current format, not a clinical release. |
| `example-two-documents` | A demonstration of what specVersion 7 opened — two declared inputs (one optional) and two deliverables. Not intended for clinical use. |
| `example-conditional-documents` | A demonstration of what specVersion 8 opened — a typed date, an enum, a boolean, and two deliverables firing on different values of one *optional* enum, so leaving it unanswered produces nothing and the job is refused at start. Not intended for clinical use. |
| `example-structured-intake` | A demonstration of what specVersion 9 opened — an array of prior notes fanned per element, a patient object read by path (`patient.age >= 65`), a number driving an ordering comparison, an unconditional digest written only from the notes, and an index gated on `count()`. The fanned input is *optional* on purpose: leaving it empty shows the empty-fan refusal and the Failed job record it leaves — the digest has nothing to be written from. Not intended for clinical use. |
| `example-classifier-scope` | A demonstration of what specVersion 10 opened — a classifier node reads the referral and answers `in_scope`, `out_of_scope` or `needs_information`; three deliverables each fire on one answer (`node:scope == in_scope` …), so the package decides what to produce at the boundary rather than asking at intake. A plan fanned over two sections, or a one-section letter. Not intended for clinical use. |
| `example-v12-constructs` | A demonstration of everything specVersion 12 opened — an optional macro with a declared default the run may choose, a macro placed against a section, a closing macro carrying `{{profile:signature}}`, conditional macros gated on a tone classifier (match/case as declarations), a template node whose render IS its output, and two checks: the note's passes against its own extraction, the letter's fixed template text records a deterministic failure. Not intended for clinical use. |
| `example-conditional-sections` | A demonstration of what specVersion 27 opened — a flow node inside a `for`. Three loops: a `case` on each requested section's kind (an `array<object>` input) drafts narrative sections as prose and table sections as a table and skips an `omit` section by condition; an `if` with no `else` writes one patient-facing line for the narrative sections alone; an `if` over a folder of standing sections holds the billing section back unless `include_billing` is set. A closing node reads the loop's elements (`e.skipped`) to name what was left out; the record (storage 9) names every skipped item and its reason. Since specVersion 30 the `sections` input declares `labelField: "title"`, so each requested section is named by its title — its heading, its rail row and History — not *"Sections to produce 1"*. A name drawn from a field is kept in the job's record after its text is deleted, so a `labelField` should name a field without patient detail (a section's title, not a finding). Not intended for clinical use. |
| `example-macros` | A demonstration of every state the Editor's macro pane can show, on one specVersion 30 package — a macro's own `if` (a clause, and a grouped and/or), instances placed before and after a node and on loop body nodes with item gates (a snippet-folder loop and an array-input loop with a `case`), prepend and append on a deliverable with gates, inline reads through a prompt, a snippet and another macro's instruction, a `.content` text read, a macro folder, an optional macro with a default, and the desk notes: never fires, unread, empty prompt. Validates with no warnings. Not intended for clinical use. |
| `example-macros-warnings` | `example-macros` carrying the three states a published package can show only as validator warnings — an instruction that reads its own macro's `.content`, a text `case` branch on an undeclared value, and a text test that is always true. Otherwise identical to `example-macros`; the registry publishes with warnings and refuses errors, so this is the package to open when you want to see the Editor and CI carry them. Not intended for clinical use. |
| `example-problem-list` | A demonstration of what specVersion 29 opened — a count the run discovers. `find_problems` lists the problems the consult draft names, in a package-local custom format (`formats/problem_list.json`: a summary and `problems [{ name, detail }]`), and the `problems` loop iterates that node's list (`for item in node.find_problems.value.problems`), drafting one part per problem: its count is not known when the job starts and settles, once, when the list is found (a `count-resolved` event; the record, storage 10, names the count and when it settled). A standing folder item, the follow-up plan, carries `if: node.follow_up.value == "yes"` — it is decided when the `follow_up` classifier answers, and is drafted or skipped by condition. Not intended for clinical use. |
| `example-nested-note` | A demonstration of what specVersion 30 opened — nesting, a `while` and a `let`. `plan` picks the note's sections (`formats/section_plan.json`: a summary and `sections [{ title, purpose }]`); the `parts` loop over them is named by each section's title (`labelField`), and its body outlines the section (`formats/outline.json`) and then runs an **inner loop over that outline's points** (`for item in node.outline.value.points`), one paragraph per point, each reading its section as `item.parent.value.title` — one count per section, settled when that section's outline is found. `section_count` is a `let` (`node.plan.value.sections \| array.size`, a number, no model call). `refine` is a `while` that redrafts the opening summary until a judge (`formats/verdict.json`) calls it good, at most 3 passes, each redraft reading the last verdict as `pass.previous.node.judge.value.feedback`. The record (storage 11) keeps every pass, every section's paragraphs by path (`draft_paragraph:2/1`) and the `let`'s row, computed. Not intended for clinical use. |
| `example-prior-letters` | A demonstration of a loop that stops early, which specVersion 30 opened. The `letters` loop reads the prior letters one at a time, in the order given, and stops after the first that answers the consult's referral question (`until: node.read_letter.value.answers_question == true`, over `formats/letter_check.json`); the letters after it stay in the record as *not run: stopped early at …*. An assessment reads the letters that were read (`e.skipped` tells the others). It needs at least one prior letter: at specVersion 30 a job whose input list has no entries is refused at start, before anything runs; from 31 the loop settles at zero items and the assessment runs on the draft alone. Not intended for clinical use. |

## specVersion 31 (Milestone 39)

Ten packages are at specVersion 31, version `v2026.12.1`: `general`, `test/general`, `example-two-documents`,
`example-conditional-documents`, `example-structured-intake`, `example-classifier-scope`, `example-v12-constructs`,
`example-conditional-sections`, `example-problem-list` and `example-prior-letters`. Each is the engine's migration of its
30 version (`scripts/migrate-workflow-package.cs --to 31` in Consultologist-Blazor), with the operator's hand edits applied
as `tests/Fixtures/ByteEquivalence/hand-edits/` records them. The descriptions above say what each package demonstrates;
at 31 the same idea is written in 31's files (a folder per kind, typed inputs and formats, in-package tests).

Three packages stay at specVersion 30, under the package author's rulings (Consultologist-Blazor#1508):

- `example-macros` and `example-macros-warnings`: some of their instructions are 30 templates whose 31 form needs a
  design choice the migration does not make, so their edits are not made and publish would refuse them.
- `example-nested-note`: its two loops over lists known only at run time could open more instances than one job may,
  and the migration guesses no loop `max`, so publish would refuse it. Where its idea is wanted at 31, a new package
  is written instead.

Their 30 versions stay published and keep running: the engine runs 5–30 alongside 31.

## Contract

- One directory per package under `packages/` (`manifest.json`, `prompts/`,
  `snippets/`, `macros/`, optional `formats/`, optional `dag.mmd`; `schemas/`
  and `data/` are the layout below specVersion 25).
- The registry's layout — paths, CalVer, immutability, `latest.json` — is the
  contract published as `registry-layout.md` in
  [consultologist-provenance](https://github.com/Consultologist/consultologist-provenance);
  this repo's script and CI conform to it.
- Versions are CalVer (`vYYYY.MM.N`), declared in `manifest.json`, and
  **immutable once published** — the registry refuses re-publishing an
  existing version; `{name}/latest.json` is the only mutable pointer.
- CI here runs **two** validations before any publish. The structural one
  (manifest parse, CalVer, file closure, version-not-yet-published) is inline
  in `validate.yml`. The **engine** one (#185) is
  `scripts/validate-with-engine.sh`, which checks out the app repo with its
  agents submodule and runs the same `WorkflowPackageValidator.Validate` the
  registry runs on every account publish — `specVersion`, node and binding
  rules, reachability, strict template rendering, and schema matching against
  the output-contract catalog. Since #449 the app checkout is the commit the
  **deployed** engine reports at `GET /api/Public/Engine`, so "passed engine
  validation" is a statement about what will run; `main` is used only when
  that endpoint cannot say, and the run's summary names which it was.

  **Errors fail; warnings are annotated and do not.** That is what the app's
  publish already does, and a package must not be publishable through one door
  and refused by the other.

  To run the engine validator yourself before tagging, from the app repo:

  ```
  dotnet run -v q --file scripts/validate-workflow-package.cs -- <package-dir>
  ```

  or from here, against a sibling checkout:

  ```
  ./scripts/validate-with-engine.sh ../app/Consultologist-Blazor packages/<name>
  ```

  Until #185 this repo's CI checked structure only, and the README said so —
  the registry accepted what CI waved through, and the failure surfaced later
  at pin resolve as "registry unavailable", against an immutable version.
- `dag.mmd` is **derived** from `nodes` and `deliverables` — and, from
  specVersion 25, from the reads every prompt, snippet and macro text makes
  (engine #1227) — by the app's `WorkflowDagDiagram` and never authored by
  hand. Nothing regenerates or diffs it automatically; regenerate it whenever
  nodes, bindings, deliverables or their conditions change, or any prompt,
  snippet or macro read does:

  ```
  dotnet run -v q --file scripts/validate-workflow-package.cs -- <package-dir> --dag | sed -n '/^flowchart TD/,$p' > <package-dir>/dag.mmd
  ```

  The `sed` keeps the diagram alone: MSBuild writes restore and compiler
  warnings to stdout even at `-v q`, ahead of the `flowchart TD` line.

  The `-v q` is load-bearing: MSBuild writes build warnings to stdout, so
  a redirect without it captures them into the diagram.
- **Migrating a package to specVersion 25** runs the app repo's offline runner
  over the package directory — a dry run first, then `--write`:

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir>
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --write
  ```

  It stages the package to 24 the editor's way (a prelude becomes a macro
  composed before its prompts), runs the library's 24 → 25 rewriter, writes
  the files, `manifest.json` and a regenerated `dag.mmd`, and prints the
  validator's verdict. What it cannot write it names as errors: a macro that
  is still placed on an output needs an `instruction`, a custom format needs a
  description. Make those edits, re-run the validator, bump the CalVer, tag.
- **Migrating a 25 package to specVersion 26** is the same runner's second
  stage (`--to 26`): the library's 25 → 26 rewriter folds each aggregated fan
  into a `for` node, keys every gate `if`, names each node's prompt file,
  moves a snippet's or macro's label, instruction and gate into the file's
  JSON header (a snippet that had no label gets one invented from its id,
  named in a notice — review it), and writes the files, `manifest.json` and
  `dag.mmd` once the 26 package validates:

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 26
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 26 --write
  ```
- **Raising a 26 package to specVersion 27** is the runner's third stage
  (`--to 27`): a raise, not a rewrite — 27 only permits what 26 refused (a
  flow node inside a `for`, `item.value.<field>` as a case subject), so the
  library's `WorkflowPackageVersionRaise` moves `specVersion` and every file
  stays. The write touches `manifest.json` and `dag.mmd` alone and does not
  bump the CalVer; bump `version` by hand, re-run the validator, tag. The
  runner draws `dag.mmd` as `--dag` draws it, reads included
  (Consultologist-Blazor#1244); for a raise it comes back unchanged:

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 27
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 27 --write
  ```
- **Moving a 27 package to specVersion 28** is the runner's fourth stage
  (`--to 28`): a file's name becomes its id (Consultologist-Blazor#1268).
  The library's `WorkflowPackageMigration27To28` renames every prompt, macro,
  snippet and folder item to the path its id implies (`prompts/<node id>.md`,
  `macros/<id>.md`, `snippets/<id>.md`, `<folder>/<item id>.md`), copying a
  prompt several nodes shared to each node. The manifest drops every `prompt`,
  `macros` and `snippets` become lists of ids (`["closing", "notes/"]`), and
  each folder's `index.json` becomes `{ "items": [...] }` in its 27 order,
  with no `label` invented. The dry run prints the delete/add/rewrite plan and
  validates at 28 before anything is written. It does not bump the CalVer:
  bump `version` by hand, re-run the validator, tag.

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 28
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 28 --write
  ```

  At 28 a file under `prompts/`, `macros/` or `snippets/` that names nothing
  is a warning, not a refusal; the structural check here reads the id lists and
  the index object, and leaves implied prompts to the engine step.
- **Raising a 28 package to specVersion 29** is the runner's fifth stage
  (`--to 29`): a raise, not a rewrite — 29 only permits what 28 refused (a
  loop over a node's list, a folder item's `if` reading a scalar node;
  Consultologist-Blazor#1277). It raises the version through the library's
  `WorkflowPackageVersionRaise`, validates at 29 before writing, and writes
  `manifest.json` and `dag.mmd` alone. It does not bump the CalVer: bump
  `version` by hand, re-run the validator, tag.

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 29
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 29 --write
  ```
- **Raising a 29 package to specVersion 30** is the runner's sixth stage
  (`--to 30`): a raise, not a rewrite — 30 only permits what 29 refused
  (nesting, `while`, a `for`'s `until` and `max`, `let`, `labelField`;
  Consultologist-Blazor#1337). It raises the version through the library's
  `WorkflowPackageVersionRaise`, validates at 30 before writing, and writes
  `manifest.json` and `dag.mmd` alone — the diagram redrawn, since at 30 a
  flow inside a loop is drawn inside the loop's box. It does not bump the
  CalVer: bump `version` by hand, re-run the validator, tag.

  ```
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 30
  dotnet run -v q --file scripts/migrate-workflow-package.cs -- <package-dir> --to 30 --write
  ```

## Publishing (CI-only)

Tag `general-vYYYY.MM.N` (matching the manifest's version) → the publish
workflow authenticates to Azure via GitHub OIDC (no stored secrets) and
runs `scripts/publish-workflow-package.sh` against the public registry,
then smoke-checks the published artifacts anonymously. Human registry
writes are retired; the CI identity is the registry's only writer.

### specVersion 31

A 31 package (a folder of typed files; `manifest.json` with `specVersion` 31
and `inputs` as an object) is compiled at publish, so it is checked and
published by the engine's 31 script rather than the 5–30 validator:

- **Checked** on every pull request by `scripts/validate-with-engine.sh`,
  which reads each manifest's `specVersion` and, at 31, runs the engine's
  `scripts/check-workflow-package-v31.cs -- <package>` (nothing written; a
  committed `dag.mmd` must match the drawing). Its `warning:` lines are
  annotations; `error:` and `refused:` lines fail the run. The same check
  locally, from an engine checkout with submodules:

  ```
  dotnet run -v q --file scripts/check-workflow-package-v31.cs -- <package-dir>
  ```

- **Published** on the tag as above: the script runs again with
  `--write "$RUNNER_TEMP/out" --version <version> --published-by "ci <tag>"`,
  and `scripts/publish-workflow-package-v31.sh` uploads what it wrote, every
  file first, then `LICENSE`, then the stamp `publish.json`, then
  `latest.json`. The engine reads a 31 version through its stamp, so a
  publish that stops part-way leaves nothing a reader loads.
- `resolve.json`, `lock.json`, `publish-report.json` and `publish.json`
  exist only at publish, never in this repository. They are attached, with a
  zip of the whole written folder, to the GitHub Release for the tag.

## Licence

The packages in this repository — manifests, prompts, standards, data and
schemas — are licensed **[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/)**
— © 2026 Tauheed Elahee. Read them, cite them, fork and modify them for
research and trial, and share what you make under the same terms, with
attribution. Not for commercial use *under this licence*. The licence file
travels with every published version (`{name}/{version}/LICENSE`) from the
first publish after 2026-08-25; earlier versions carry none and are covered
by this file all the same.

**Consultologist clients hold a licence that goes beyond this one.** Every
client may use these packages and their forks commercially — inside the app, and in their own
environment outside it — and holds the copyright in what they author. That
permission is part of the client agreement, not this file; this licence is
the public default for everyone else. Anyone who needs more than it grants
can ask.

What it does not reach:

- **The engine.** Consultologist-Blazor is separately licensed (PolyForm
  Strict); nothing here grants a right to run it.
- **The format.** A package that conforms to the published package format is
  not a derivative of these examples unless it copies them; the format's own
  documents are licensed by their registry.
- **Patents and trademarks.** None are granted.

GitHub shows this repository's licence as "Other": it classifies no
NonCommercial licence.
