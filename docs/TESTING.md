# Testing RadLex.owl

RadLex is tested for logical and structural integrity using
[ROBOT](https://robot.obolibrary.org/), a command-line tool for working with
OWL ontologies. These checks catch problems like inconsistent logic,
accidental duplicate/merged terms, and other curation mistakes before they
land in `RadLex.owl`.

## Continuous integration

Every push to any branch in this repository, and every pull request
(including those from forks), triggers the **ROBOT integrity checks** GitHub
Actions workflow, defined in
[`.github/workflows/robot-integrity.yml`](../.github/workflows/robot-integrity.yml).
The workflow:

1. Installs ROBOT (`make robot`), and checks the setup (`make doctor`).
2. Runs a reasoner-based consistency check and an OWL 2 DL profile check
   (`make test-reason`, which runs `tests/scripts/robot-check.sh`).
3. Runs SPARQL-query-based checks (`make test-report`, which runs
   `tests/scripts/robot-report-tests.sh`).
4. Builds the release artifact (`make build`; see
   [The release artifact](#the-release-artifact)) and uploads
   `build/RadLex.owl.gz` as the `RadLex.owl.gz` artifact, kept for 14 days.

If either check fails, the workflow run is marked failed and the relevant
output is uploaded as a build artifact:

- `robot-unsatisfiable-explanation` — a minimal explanation of why the
  ontology is logically inconsistent or incoherent, if the reasoner check
  fails.
- `robot-dl-profile-report`: The `dl-profile-report.txt` list of OWL 2 DL
  profile violations, if the profile check fails.
- `robot-report`: The `robot-report.tsv` violations report, if the
  SPARQL-query-based checks fail.

To download an artifact from a failed run, open the run on GitHub and scroll
to the **Artifacts** section at the bottom of the summary page (or use
`gh run download <run-id>`).

### The Makefile and its scripts

A second workflow, **Makefile**
([`.github/workflows/makefile.yml`](../.github/workflows/makefile.yml)), checks
that the development tooling works where contributors run it: macOS, Windows
through WSL (set up as [CONTRIBUTING.md](CONTRIBUTING.md#windows-use-wsl)
describes), and Linux. It runs when a push or fork pull request changes the
`Makefile`, `.gitattributes`, or anything in `scripts/` or `tests/scripts/`,
and can be started by hand from the repository's **Actions** tab. On each
platform, `tests/scripts/makefile-test.sh` runs every `make` target and checks
what it produces; macOS and WSL also run `make test`. The script changes the
clone's git config, so run it only in a throwaway clone.

### The release artifact

`make build` runs `scripts/build.sh`, which builds the file a release
publishes, `build/RadLex.owl` (RDF/XML), and a gzipped copy,
`build/RadLex.owl.gz`. The `build/` directory is git-ignored. The build reads `EDIT_FILE`, which is `RadLex.owl` for now; it
will become the OWL Functional Syntax edit file
([#87](https://github.com/RSNA/RadLex/issues/87)).

For now the build only converts the edit file to RDF/XML and compresses it,
so the artifact has the same axioms as the edit file. It doesn't run the
checks; `make test` does. Steps that change the release, such as adding
inferred subclass axioms or removing hierarchy shortcuts, will go in
`scripts/build.sh` once decided. `make build` does nothing if the artifact is
newer than the edit file, `scripts/build.sh` and the installed ROBOT.
`make clean` removes `build/`.

## Running the tests locally

All the scripts below live in `tests/scripts/` and are meant to be run from
the repository root.

> **Shortcut:** if you have `make`, `make test` does steps 1–3: it installs
> the pinned ROBOT if needed and runs both checks with it, without changing
> your PATH. `make test-reason` and `make test-report` run steps 2 and 3 on
> their own.

### 1. Install ROBOT

```sh
tests/scripts/install-robot.sh
```

This downloads the pinned ROBOT version and verifies it against a pinned
checksum, installing it to `tests/scripts/.robot/`. The script prints the
`export PATH=...` line you need; run it (or add it to your shell profile) so
that plain `robot` commands resolve to this install:

```sh
export PATH="$PWD/tests/scripts/.robot:$PATH"
```

You only need to re-run `install-robot.sh` when the pinned `ROBOT_VERSION`
changes — it's a no-op if the correct version is already installed.

### 2. Run the reasoner-based consistency check and the OWL 2 DL profile check

```sh
tests/scripts/robot-check.sh
```

This first runs the ELK reasoner over `RadLex.owl` and fails if the ontology is
logically inconsistent, has unsatisfiable classes, or if the reasoner infers
equivalences between classes that weren't explicitly asserted (a common
symptom of accidentally duplicated or merged terms). On failure, see
`unsatisfiable-explanation.owl` for details.

It then runs `robot validate-profile --profile DL`, which fails if
`RadLex.owl` isn't valid OWL 2 DL. The most likely cause is a property or
class that's used but never declared: every annotation property other than
OWL's built-in ones (`rdfs:label`, `rdfs:comment`, `rdfs:seeAlso`,
`rdfs:isDefinedBy`, `owl:deprecated`, `owl:versionInfo`, `owl:priorVersion`,
`owl:backwardCompatibleWith`, `owl:incompatibleWith`) must be declared in
`RadLex.owl`. The SPARQL-query-based checks below can't catch this, because
ROBOT adds the missing declarations when it loads the ontology for them. On
failure, `dl-profile-report.txt` lists each violation.

### 3. Run the SPARQL-query-based checks

```sh
tests/scripts/robot-report-tests.sh
```

This runs `robot report` using the queries and severity levels listed in
[`tests/robot-report-profile.txt`](../tests/robot-report-profile.txt), and
writes the full results to `robot-report.tsv`. Open that file to see exactly
which terms triggered which violation.

### Adding a new SPARQL check

1. **Add the query file.** Create a new `.rq` SPARQL query file under
   `tests/sparql/robot/`, e.g. `tests/sparql/robot/my_new_check.rq`.

2. **Bind exactly three variables.** `robot report` 
   ([documentation](https://robot.obolibrary.org/report.html)) requires every custom
   query to be a `SELECT` that returns exactly `?entity`, `?property`, and
   `?value` - no more, no fewer:
   - `?entity`: The offending entity (e.g. a class or annotation subject).
     If `?entity` is unbound for a row, that row can't be reported.
   - `?property`: The property involved in the violation (e.g.
     `rdfs:label`).
   - `?value`: The value that's causing the violation (e.g. the malformed
     string).

   A row returned by the query is a violation; a query that returns no rows
   means no violations. See
   [`tests/sparql/robot/leading_trailing_multi_whitespace.rq`](../tests/sparql/robot/leading_trailing_multi_whitespace.rq)
   for a working example.

   **Watch variable scope in `{ }` groups.** SPARQL evaluates each `{ ... }`
   group, including each branch of a `UNION` and each `OPTIONAL`, on its own
   before joining it with the rest of the query. A `BIND` or `FILTER` inside a
   group can see only variables bound inside that group, not ones bound
   outside it, e.g. by a `VALUES` block at the top of the `WHERE`. So in

   ```sparql
   VALUES ?p { rid:Comment }
   { BIND(?p AS ?property) ?entity ?property ?value . } UNION { ... }
   ```

   `?p` is still unbound when the `BIND` runs, `?property` stays unbound, and
   the branch matches every triple in the ontology. (A `FILTER(?property = ?p)`
   there instead matches nothing.) Keep the `BIND` or `FILTER` in the same
   group as the variables it uses, or avoid the nested group.

3. **Reference it from the profile.** Add a line to
   [`tests/robot-report-profile.txt`](../tests/robot-report-profile.txt) with
   the severity level, a tab, then `file:` followed by the query's path
   relative to the repo root:

   ```
   ERROR	file:./tests/sparql/robot/my_new_check.rq
   ```

   Severity is one of `ERROR`, `WARN`, or `INFO`. `ERROR`-level violations
   fail the check (and therefore the CI job); `WARN`/`INFO` are reported but
   don't fail it.

4. **Run it locally** with `tests/scripts/robot-report-tests.sh` to confirm
   the check behaves as expected — check `robot-report.tsv` for the results —
   before pushing. Also run it on a file that should fail (e.g. a copy of
   `RadLex.owl` from before your fix, with
   `robot query --input <file> --query <check>.rq out.tsv`) and confirm it
   reports what you expect. A query with a mistake like the one above runs
   without error; it just matches nothing, or everything.
