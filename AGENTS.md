# AGENTS.md

Guidance for AI coding agents working in this repository. Humans should start with
[README.md](README.md) and [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md); this file points
into those documents rather than repeating them, and adds what an agent most needs to know.

## What this repository is

The source of the RSNA RadLex® radiology ontology. The product is one file,
`RadLex.owl` (RDF/XML, about 50 MB, about 48,000 classes).

The main tool is [ROBOT](https://robot.obolibrary.org/), the OBO community's
command-line tool for OWL ontologies (a Java program, with a pinned version installed
by `tests/scripts/install-robot.sh`). We use it to investigate, test, and edit the ontology.
That includes running the integrity checks (reasoning, OWL 2 DL profile, SPARQL-based 
`robot report`) and diffing versions of `RadLex.owl`. Editing via ROBOT is via SPARQL UPDATE 
queries and templates that turn TSV files into classes.

Everything else in the repository supports `RadLex.owl`:

| Path | What it is |
|---|---|
| `RadLex.owl` | The ontology. Most PRs change only this file. |
| `tests/scripts/` | ROBOT install and check scripts, run by CI and locally. |
| `tests/sparql/robot/*.rq` | Custom `robot report` checks, listed in `tests/robot-report-profile.txt`. |
| `templates/` | ROBOT templates that generated bulk additions, with READMEs explaining them. |
| `scripts/` | One-off and release tools, such as `punning-tool/` for BioPortal. |
| `docs/` | Contributing, testing and BioPortal release guides; `docs/changes/` holds committed ROBOT diffs. |
| `tmp/` | Git-ignored scratch space. |

## Commands

Run everything from the repository root.

```sh
tests/scripts/install-robot.sh                  # pinned ROBOT (see ROBOT_VERSION in the CI workflow)
export PATH="$PWD/tests/scripts/.robot:$PATH"
tests/scripts/robot-check.sh                    # ELK reasoner + OWL 2 DL profile check
tests/scripts/robot-report-tests.sh             # SPARQL checks -> robot-report.tsv
```

Both check scripts must pass before a PR can merge. ROBOT needs several GB of memory for
this file (CI sets `ROBOT_JAVA_ARGS=-Xmx4g`). Failure output: `unsatisfiable-explanation.owl`,
`dl-profile-report.txt`, `robot-report.tsv` (all git-ignored). See
[docs/TESTING.md](docs/TESTING.md) for what each check means and how to add one.

To show reviewers what changed, generate a ROBOT diff against `main`
([CONTRIBUTING step 5](docs/CONTRIBUTING.md#5-generate-a-diff-with-robot-recommended)).

## Editing `RadLex.owl`

- **Edit the graph, not the text.** Prefer ROBOT, e.g. a SPARQL UPDATE with
  `robot query --input RadLex.owl --update change.ru --output RadLex.owl`, or a ROBOT
  template for bulk additions, over regex or Python text patches to the XML. Text patches
  have put lines inside nested restrictions or other wrong places.
- **Check the serialization afterwards.** `.gitattributes` routes `*.owl` through a ROBOT
  diff driver, so `git diff` may show a semantic diff. Also look at the raw text diff
  (`git diff --no-ext-diff --stat`, then the diff itself) for re-serialization churn beyond
  what Protégé would write. Known noise: `robot query --update` reorders roughly 30
  unrelated `hasExactSynonym` lines; `robot convert` round-trips `main` cleanly. If an
  update reorders things, a small hand edit verified with `robot diff` against the
  ROBOT-produced output ("Ontologies are identical") is acceptable; say so in the PR.
- **Don't open the whole file into context.** It is about 50 MB. Use `grep`, ROBOT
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
- **Never delete a class**; obsolete it, as described in
  [Obsoleting a Class](docs/CONTRIBUTING.md#obsoleting-a-class). Today that means
  moving it under `RID15849` ("Obsolete RadLex Term"); RadLex does **not** yet use
  `owl:deprecated`, so don't add it unless the task asks for it. RadLex will probably
  adopt it later, along with other OWL and OBO obsoletion practice (e.g. the
  `obsolete ` label prefix, `IAO:0100001` replaced-by, `IAO:0000231` obsolescence
  reason), as part of bringing RadLex into closer alignment with OWL and OBO
  recommended practices. Even then, `RID15849` will stay the single parent of every
  obsolete class, so that obsolete classes don't land at the root of browsers.
- **Align with OBO only where no expressiveness is lost.** RadLex is moving toward OBO
  conventions (e.g. `IAO_0000115` definitions, `oboInOwl:hasExactSynonym`), and BFO
  upper-level classes are being restored, not removed as out of scope.
- **Synonym kinds are separate properties**, under the abstract `RID:mapping_term`
  (`RID:Acronym`, `RID:Misspelling`, `RID:Unsanctioned_Term`, `RID:has_abbreviation`,
  ...). Don't propose collapsing them into `oboInOwl:hasSynonymType` axiom annotations,
  which a naive query silently ignores. Making a standard property a *local* subproperty
  of a RadLex property (e.g. `hasExactSynonym ⊑ RID:mapping_term`) is fine and is not
  ontology hijacking; asserting relations between external terms, or adding
  `rdfs:range`/domain constraints to external properties, would be.
- **Under-assert when unsure**, e.g. choose the more general obsolescence reason.

## Git and PRs

- Do not push unless specifically asked.
- `main` is protected: every change goes through a PR that is up to date with `main`,
  approved by someone other than its author, and passing `robot-integrity`. History is
  linear: rebase onto `main` (`git rebase origin/main`, push with
  `--force-with-lease`); don't merge `main` into a branch.
- One logical change per PR. Fill in
  [the PR template](.github/PULL_REQUEST_TEMPLATE.md), including the affected classes
  by `RIDnnnnn` and label, and the ROBOT diff (pasted if short, committed under
  `docs/changes/<branch>.md` if long).
- Don't commit generated or large artifacts: check outputs, `RadLex-bioportal.owl`,
  compressed copies of `RadLex.owl`, or scratch TSVs. Put scratch files in `tmp/`.
- Never merge a PR yourself, and never upload to BioPortal; releases follow
  [docs/BIOPORTAL.md](docs/BIOPORTAL.md) and are done by a person.

## Writing style for docs and PRs

Plain, direct English. Cite RIDs with their labels (`RID1301` lung). Give counts when
describing bulk changes. Keep docs up to date in the same PR as the change they describe.

## Help maintain this file
Recommend updates when: 
- Changes in PRs would otherwise render it outdated.
- They would have avoided issues or made work more efficient.

