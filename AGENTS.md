# AGENTS.md

Guidance for AI coding agents working in this repository. Humans: start with
[README.md](README.md) and [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md).

## What this repository is

The source of the RSNA RadLex® radiology ontology. The product is one file,
`RadLex.owl` (RDF/XML, about 50 MB, about 48,000 classes).

The main tool is [ROBOT](https://robot.obolibrary.org/), the OBO community's
command-line tool for OWL ontologies (a Java program, with a pinned version installed
by `make robot`). We use it to read the ontology (e.g. SPARQL queries
when planning a change), to test and diff it, and to edit it (SPARQL UPDATE, and templates
that turn TSV files into classes).

Everything else in the repository supports `RadLex.owl`:

| Path | What it is |
|---|---|
| `RadLex.owl` | The ontology. Most PRs change only this file. |
| `Makefile` | Entry point for setup, checks, diffs and RID lookup. `make` lists the targets. |
| `tests/scripts/` | ROBOT install and check scripts, run by CI and locally. |
| `tests/sparql/robot/*.rq` | Custom `robot report` checks, listed in `tests/robot-report-profile.txt`. |
| `templates/` | ROBOT templates that generated bulk additions, with READMEs explaining them. |
<<<<<<< HEAD
| `scripts/` | Development and release tools: `doctor.sh`, `build.sh` (`make build`), the `robot-git-diff` driver, `punning-tool/` for BioPortal. |
=======
| `scripts/` | Development and release tools: `doctor.sh`, the `robot-git-diff` driver, `punning-tool/` for BioPortal. |
| `.github/` | CI workflows, the PR template, and issue forms (`ISSUE_TEMPLATE/`). |
>>>>>>> 9fb1dc2 (Add GitHub issue forms)
| `docs/` | Contributing, testing and BioPortal release guides; `docs/changes/` holds committed ROBOT diffs. |
| `build/` | Git-ignored output of `make build`: the release artifact. |
| `tmp/` | Git-ignored scratch space. |

## Commands

Run everything from the repository root. Prefer the `Makefile` targets; CI runs the same
ones. Each target that needs ROBOT installs the pinned version first and uses it, without
changing your PATH.

```sh
make doctor          # check the tools and setup, and say what's missing
make test            # both CI checks: test-reason + test-report
make test-reason     # ELK reasoner + OWL 2 DL profile check (tests/scripts/robot-check.sh)
make test-report     # SPARQL checks -> robot-report.tsv (tests/scripts/robot-report-tests.sh)
make build           # release artifact -> build/RadLex.owl and build/RadLex.owl.gz (git-ignored)
make diff            # ROBOT diff of RadLex.owl against main -> docs/changes/<branch>.md
make roundtrip       # count lines a ROBOT re-save would change (re-serialization noise)
make next-rid        # next free RID above the highest on main or in the working copy
make clean           # remove check outputs, build/ and tmp/ copies of RadLex.owl
```

Both checks must pass before a PR can merge. ROBOT needs several GB of memory for this
file; the `Makefile` sets `ROBOT_JAVA_ARGS=-Xmx4g`, as CI does (override with e.g.
`make test ROBOT_JAVA_ARGS=-Xmx8g`). Failure output: `unsatisfiable-explanation.owl`,
`dl-profile-report.txt`, `robot-report.tsv` (all git-ignored). See
[docs/TESTING.md](docs/TESTING.md) for what each check means and how to add one.

For ad-hoc `robot` commands (queries, updates, extracts), put the pinned install on your
PATH: `export PATH="$PWD/tests/scripts/.robot:$PATH"`.

## Editing `RadLex.owl`

- **Edit the graph, not the text.** Prefer ROBOT, e.g. a SPARQL UPDATE with
  `robot query --input RadLex.owl --update change.ru --output RadLex.owl`, or a ROBOT
  template for bulk additions, over regex or Python text patches to the XML. Text patches
  have put lines inside nested restrictions or other wrong places.
- **Check the serialization afterwards.** `.gitattributes` routes `*.owl` through a ROBOT
  diff driver, so in a clone set up with `make git-diff-driver`, `git diff` shows a semantic
  diff. Also look at the raw text diff (`git diff --no-ext-diff --stat`, then the diff
  itself) for re-serialization churn beyond what Protégé would write. Known noise:
  `robot query --update` reorders roughly 30 unrelated `hasExactSynonym` lines;
  `make roundtrip` reports no differences on `main`. If an
  update reorders things, a small hand edit verified with `robot diff` against the
  ROBOT-produced output ("Ontologies are identical") is acceptable; say so in the PR.
- **Don't open the whole file into context.** Use `grep`, ROBOT
  queries (`robot query --query q.rq out.tsv`), or `robot extract` to look at parts of it.
- **Declare every annotation property you use**, or the OWL 2 DL profile check fails.
  The SPARQL checks can't catch this, because ROBOT adds missing declarations on load.
- **Whitespace and labels are checked**: no leading, trailing or doubled spaces, no line
  breaks or tabs in names, one label per language, no synonym equal to its label.

## Modeling conventions

[CONTRIBUTING: Editing Conventions](docs/CONTRIBUTING.md#editing-conventions) is the
reference for adding and obsoleting classes. Points agents get wrong:

- **Every non-imported class has a `RIDnnnnn` IRI**
  (`http://www.radlex.org/RID/RIDnnnnn`), matching its `RID:RadLexID`. This includes new
  modeling classes (e.g. obsolescence reasons). Meaning goes in `rdfs:label` (with
  `@en`), never in the IRI. Never reuse or change an existing RID.
- **New RIDs go above the highest one on `main`** (`make next-rid` prints the next one).
  Check open PRs for collisions, and
  don't fill gaps: some lower numbers were left unused on purpose. (Per-contributor RID
  ranges are a to-do in CONTRIBUTING.)
- **Mind the two hosts.** Classes and properties are under `http://www.radlex.org/RID/`,
  but the ontology IRI is `http://radlex.org/RID/RadLex.owl`, without `www`.
- **Never delete a class**; obsolete it, as described in
  [Obsoleting a Class](docs/CONTRIBUTING.md#obsoleting-a-class). Today that means
  moving it under `RID15849` ("Obsolete RadLex Term") **and** adding
  `owl:deprecated "true"^^xsd:boolean`; CI requires the two to agree. `RID15849` stays
  the single parent of every obsolete class, so that obsolete classes don't land at the
  root of browsers, even though OBO practice removes the parents of obsolete classes.
- **Record the obsolescence reason** with `IAO:0000231`. Its value is a reason *class*
  under `RID51967` (obsolescence reason), not one of IAO's reason
  individuals and not free text (`RID:subclass_range` enforces this). Never use `RID51967`
  obsolescence reason itself; if the reason is unknown, leave the property out.
- **Align with OWL and OBO practice only where no expressiveness is lost.** RadLex is
  moving toward OBO conventions (e.g. `IAO_0000115` definitions,
  `oboInOwl:hasExactSynonym`), and BFO upper-level classes are being restored, not
  removed as out of scope. When unsure, under-assert (e.g. choose the more general
  obsolescence reason).
- **Synonym kinds are separate properties**, under the abstract `RID:mapping_term`
  (`RID:Acronym`, `RID:Misspelling`, `RID:Unsanctioned_Term`, `RID:has_abbreviation`,
  ...). Don't propose collapsing them into `oboInOwl:hasSynonymType` axiom annotations,
  which a naive query silently ignores. Making a standard property a *local* subproperty
  of a RadLex property (e.g. `hasExactSynonym ⊑ RID:mapping_term`) is fine and is not
  ontology hijacking; asserting relations between external terms, or adding
  `rdfs:range`/domain constraints to external properties, would be.

## Git and PRs

- Do not push unless specifically asked.
- `main` is protected: every change goes through a PR that is up to date with `main`,
  approved by someone other than its author, and passing `robot-integrity`. History is
  linear: rebase onto `main` (`git rebase origin/main`, push with
  `--force-with-lease`); don't merge `main` into a branch.
- One logical change per PR. Fill in
  [the PR template](.github/PULL_REQUEST_TEMPLATE.md), including the affected classes
  and the ROBOT diff (pasted if short, committed under
  `docs/changes/<branch>.md` if long). `make diff` writes that file; rebase onto an
  up-to-date `main` first, or the diff shows `main`'s newer changes as reverted.
- Changing the `Makefile`, `.gitattributes`, `scripts/` or `tests/scripts/` triggers the
  **Makefile** workflow on macOS, WSL and Linux. Update `tests/scripts/makefile-test.sh`
  for new or changed targets, and run it only in a throwaway clone (it changes git config).
  Keep shell scripts and the `Makefile` POSIX-portable (macOS ships GNU make 3.81 and BSD tools).
- Don't commit generated or large artifacts: check outputs, `build/`,
  `RadLex-bioportal.owl`, compressed copies of `RadLex.owl`, or scratch TSVs. Put scratch files in `tmp/`.
- When filing an issue, use the headings of the matching form in `.github/ISSUE_TEMPLATE/`.
- Never merge a PR yourself, and never upload to BioPortal; releases follow
  [docs/BIOPORTAL.md](docs/BIOPORTAL.md) and are done by a person.

## Writing style for docs and PRs

Plain, direct English. Give RIDs with their labels (`RID1301` lung). Give counts when
describing bulk changes. Keep docs up to date in the same PR as the change they describe.

## Help maintain this file

Recommend updates when:
- Changes in PRs would otherwise render it outdated.
- They would have avoided issues or made work more efficient.

