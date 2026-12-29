# Contributing to RadLex

**Repository:** [https://github.com/RSNA/RadLex](https://github.com/RSNA/RadLex)  
**Ontology:** [radlex.org](https://radlex.org/)  
**Review Team:** RadLex Curators

## Overview

RadLex is a unified ontology for radiology, developed and maintained by the Radiological Society of North America (RSNA). Contributions are welcome from the radiology and informatics communities. All proposed changes are submitted as GitHub pull requests (PRs) and reviewed for approval by the RadLex Curators team.

## Setup

### Prerequisites

Before contributing, ensure you have the following installed:

| Tool | Purpose | Download |
| ----- | ----- | ----- |
| **Git** | Version control via a terminal | [git-scm.com](https://git-scm.com/) |
| **GitHub Desktop** *(optional)* | Graphical app for Git and GitHub, for contributors who prefer it to the terminal. It can clone or fork the repository, create branches, show what changed in your working copy, commit, push, and open a pull request. This guide gives terminal commands, but each step has a GitHub Desktop equivalent | [Download](https://desktop.github.com/download/); [GitHub Desktop documentation](https://docs.github.com/en/desktop) (installing, setting up, and using it) |
| **Desktop Protégé** (v5.x) | OWL ontology editor | [protege.stanford.edu](https://protege.stanford.edu/) |
| **Java** (11 or later; CI uses 21) | To run ROBOT. Check with `java -version`; macOS and Linux may already have it | [Eclipse Temurin install guide](https://adoptium.net/installation/) (installers and package managers for each platform) |
| **[ROBOT](https://robot.obolibrary.org/)** | Command-line tool for running the integrity checks and generating diffs *(recommended)* | Install the pinned version with `tests/scripts/install-robot.sh` (see [step 4](#4-run-the-integrity-checks)); docs at [robot.obolibrary.org](https://robot.obolibrary.org/) |
| **Python 3** *(optional)* | To run `make diff`. Check with `python3 --version`; no extra packages are needed | [python.org](https://www.python.org/downloads/) |

Running `make doctor` checks for these tools and says what's missing. `make` with no target lists everything the `Makefile` can do.

### Windows: Use WSL

The `Makefile` and scripts need a Unix shell. On Windows, run them in [WSL](https://learn.microsoft.com/windows/wsl/install) (e.g. Ubuntu):

* **Install the tools inside WSL:** `sudo apt install git make curl openjdk-21-jre python3`. A Java installed on the Windows side doesn't count.
* **Clone inside WSL** (e.g. into `~/RadLex`) with WSL's `git`, not under `/mnt/c/`. Files there are much faster to work with, and line endings stay as the repository has them. Protégé on Windows can still open the file, at `\\wsl$\Ubuntu\home\<user>\RadLex\RadLex.owl`.
* **Give WSL enough memory.** ROBOT needs more than 4 GB, and WSL gets half of Windows' memory by default. If `make doctor` warns about memory, set e.g. `memory=8GB` under `[wsl2]` in `%UserProfile%\.wslconfig`, then run `wsl --shutdown` from Windows.
* **Use one git per clone.** Don't also open a WSL clone with Git for Windows or GitHub Desktop. Among other things, `make git-diff-driver` records a WSL path that Windows git can't run.

### Viewing Ontology Changes in Git *(Optional)*

Protégé can reorder large parts of `RadLex.owl` when it saves, so an ordinary `git diff` of the file is often long and hard to read. You can instead have git show changes to `.owl` and `.ofn` files as a ROBOT diff, listing the axioms and annotations added and removed for each class: the same output as [step 5](#5-generate-a-diff-with-robot-recommended).

The repository's `.gitattributes` file assigns those files to a diff driver named `owl`. Until you configure that driver, git ignores the assignment and shows ordinary text diffs, so this setup is entirely optional.

> **Shortcut:** `make git-diff-driver` does the setup below in one step. It points git at the repository's copy of the script, [`scripts/robot-git-diff`](../scripts/robot-git-diff), which uses the pinned ROBOT, so it doesn't need `robot` on your PATH.

To configure it by hand:

1. **Put ROBOT on your PATH** (see [step 4](#4-run-the-integrity-checks)). Git runs the driver in a separate process, so `robot` must resolve wherever you run `git`, e.g. by adding the `export PATH=...` line to your shell profile.

2. **Save this script** as `robot-git-diff` in a directory on your PATH (e.g. `~/bin/robot-git-diff`), and make it executable (`chmod +x ~/bin/robot-git-diff`):

   ```sh
   #!/bin/sh
   # Git external diff driver: show a ROBOT diff of two OWL files instead of a line diff.
   # Git calls it with 7 arguments: path old-file old-hex old-mode new-file new-hex new-mode
   echo "DIFFERENCES in $1:"
   # Piping through cat makes the script exit 0 even if ROBOT fails (e.g. on a file with merge-conflict
   # markers). Otherwise git stops the whole diff at that file, without showing the remaining files.
   robot diff --left "$2" --right "$5" --format markdown | cat
   ```

3. **Tell git to use it** in your clone of this repository:

   ```sh
   git config diff.owl.command robot-git-diff
   ```

   This setting lives in your clone's `.git/config`; git never commits or shares it.

Once it's configured:

* `git diff` uses the driver automatically. Diffing `RadLex.owl` takes several seconds and about 1.5 GB of memory, since ROBOT loads both versions of the file.
* `git log -p` and `git show` use it only when you add `--ext-diff`, e.g. `git show --ext-diff HEAD`.
* To see the ordinary text diff instead, add `--no-ext-diff`. Summary options such as `git diff --stat` are unaffected.
* GitHub's web view and most IDE diff views don't use git's diff drivers, so they still show text diffs.

## Contribution Workflow

### 1. Fork and Clone the Repository

> **If you have write access to `RSNA/RadLex`**, you don't need a fork: clone `https://github.com/RSNA/RadLex.git` directly and push your branches there. In that clone, `origin` is the RSNA repository, so skip adding `upstream` below, and wherever this guide says `upstream`, use `origin` instead.

Otherwise, fork the repository on GitHub, then clone your fork locally:

```sh
git clone https://github.com/<your-username>/RadLex.git
cd RadLex
```

In your clone, `origin` refers to your fork. Add the RSNA repository as a second remote, named `upstream`, so you can stay in sync with it:

```sh
git remote add upstream https://github.com/RSNA/RadLex.git
```

Ensure you are on the `main` branch, and that it's up-to-date with respect to the RSNA GitHub repository:

```sh
git checkout main
git pull upstream main
```

### 2. Create a Working Branch

Create a descriptively named branch for your changes:

```sh
git checkout -b add-term-pulmonary-nodule
```

Use a short, lowercase, hyphen-separated name that reflects the nature of your edit (e.g., `fix-synonym-liver`, `deprecate-obsolete-terms`, `add-cardiac-terms`).

### 3. Edit the Ontology in Protégé

Open the ontology file (`.owl`) in Protégé and make your changes. Common contribution types include:

* **New terms** — add a class with the required annotations; see [Adding a Class](#adding-a-class)  
* **Corrections** — fix definitions, labels, or logical axioms  
* **Obsoletions** — retire a term without deleting it; see [Obsoleting a Class](#obsoleting-a-class)  
* **Synonym additions** — add `hasExactSynonym` or `RID:Acronym` annotations

> **Tip:** Follow existing term patterns for consistency. Review nearby terms before adding new ones to avoid duplicates.

Save the file from Protégé when done. Avoid making unrelated edits in the same branch.

### 4. Run the Integrity Checks

Every push and PR runs the **ROBOT integrity checks** in CI, and a PR can't be merged until they pass. To catch issues sooner, you can run the same checks locally first, from the repository root:

One-time ROBOT setup:
```sh
tests/scripts/install-robot.sh                  # installs the pinned ROBOT version; no-op if already installed
export PATH="$PWD/tests/scripts/.robot:$PATH"   # so that `robot` resolves to that install
```

Run checks:
```sh
tests/scripts/robot-check.sh                    # reasoner-based consistency check and OWL 2 DL profile check
tests/scripts/robot-report-tests.sh             # SPARQL-query-based checks
```

> **Shortcut:** `make test` runs both, after installing the pinned ROBOT if needed, without changing your PATH. `make test-reason` and `make test-report` run them one at a time.

If `robot-check.sh` fails, see `unsatisfiable-explanation.owl` (reasoner check) or `dl-profile-report.txt` (OWL 2 DL profile check, e.g. an undeclared property) for why. If `robot-report-tests.sh` fails, `robot-report.tsv` lists each violation and the term that caused it. [TESTING.md](TESTING.md) explains each check, and how to read and fix its failures.

### 5. Generate a Diff with ROBOT *(Recommended)*

Providing a diff file helps reviewers quickly understand the scope of your changes. With ROBOT on your PATH (see [step 4](#4-run-the-integrity-checks)), run this from the repository root. It compares your working copy of `RadLex.owl` against the version on your local `main` branch, and writes the diff to `docs/changes/`, in a file named after your branch (e.g. `docs/changes/add-term-pulmonary-nodule.md`):

```sh
mkdir -p docs/changes tmp
git show main:RadLex.owl > tmp/RadLex-main.owl   # main's version of the file (git ignores tmp/)
robot diff \
  --left tmp/RadLex-main.owl \
  --right RadLex.owl \
  --output "docs/changes/$(git branch --show-current).md" \
  --format markdown
python3 scripts/relabel_robot_diff.py \
  --left tmp/RadLex-main.owl \
  --right RadLex.owl \
  "docs/changes/$(git branch --show-current).md"
```

The last command, which needs Python 3, names each class and property by its English label; ROBOT alone may pick another language's.

> `--format markdown` produces a diff that renders readably on GitHub. Omit it to get ROBOT's default plain-text format.

> **Shortcut:** `make diff` runs the commands above.

Before running it, make sure your local `main` is up to date with RSNA's (see [step 1](#1-fork-and-clone-the-repository)) and your branch is rebased onto it (see [step 8](#8-respond-to-review-and-keep-your-branch-up-to-date)). Otherwise the diff will also show changes made on `main` since your branch started, as if your branch had reverted them.

Include the diff in your PR in one of two ways:
 - **If the diff is short**, paste its contents into the **ROBOT diff** section of the PR description, and don't commit the file.
 - **If the diff is long**, commit the file (see step 6), and link to it from the **ROBOT diff** section of the PR description.

To see ROBOT diffs locally whenever you run `git diff`, see [Viewing Ontology Changes in Git](#viewing-ontology-changes-in-git-optional).

### 6. Commit and Push

Stage and commit your changes with a clear, descriptive message:

```sh
git add RadLex.owl
git add docs/changes/add-term-pulmonary-nodule.md   # only if you are committing the diff (see step 5)
git commit -m "Add term: pulmonary nodule (RID12345) with parent lung lesion"
```

Push the branch to `origin` (your fork, or `RSNA/RadLex` if you have write access):

```sh
git push origin add-term-pulmonary-nodule
```

### 7. Open a Pull Request

1. Navigate to [github.com/RSNA/RadLex](https://github.com/RSNA/RadLex) and click **Compare & pull request**.  
2. Set the base branch to `main`.  
3. Fill in the [pull request template](../.github/PULL_REQUEST_TEMPLATE.md), which GitHub pre-fills in the description box:  
   * **Fixes** — the issue this PR resolves, if any (e.g. `Fixes #42`); delete the line otherwise  
   * **Summary** — one or two sentences on what the PR changes  
   * **Details** *(optional)* — modelling choices, alternatives considered, open questions  
   * **Motivation** — why the change is needed, citing sources (ACR guidance, literature, etc.) where they apply  
   * **Affected classes and properties** — what was added, changed, or obsoleted, listed by RID and label (or by property name); a group with more than 25 entries can be summarised with a description and a count  
4. If you generated a ROBOT diff (see [step 5](#5-generate-a-diff-with-robot-recommended)), paste it into the template's **ROBOT diff** section, or link to it there if you committed it under `docs/changes/`; otherwise delete that section.  
5. Submit the pull request.

Before it can be merged, your PR must meet the [Merge Requirements](#merge-requirements).

### 8. Respond to Review and Keep Your Branch Up to Date

While your PR is open:

* **Address review comments** by committing further changes to the same branch and pushing them; the PR updates automatically. After each change to `RadLex.owl`, re-run the integrity checks ([step 4](#4-run-the-integrity-checks)) and regenerate the ROBOT diff ([step 5](#5-generate-a-diff-with-robot-recommended)).
* **Keep your branch up to date with `main`.** A PR can't be merged until its branch includes everything on RSNA's `main` (see [Merge Requirements](#merge-requirements)). If `main` has moved on since you created your branch, rebase the branch onto it (with `upstream` set up as in [step 1](#1-fork-and-clone-the-repository)):

  ```sh
  git fetch upstream
  git rebase upstream/main
  git push --force-with-lease origin <your-branch>
  ```

  Rebasing rewrites the branch's commits, so the push must be forced; `--force-with-lease` refuses to overwrite commits on the remote branch that you haven't fetched. We prefer rebasing to merging `main` into your branch. GitHub's **Update branch** button is turned off for this repository, so update the branch locally as above.

## Editing Conventions

How to make common kinds of edits to `RadLex.owl`.

### Adding a Class

Give each new class:

* an IRI of the form `http://www.radlex.org/RID/RIDnnnnn`, with the same `RIDnnnnn` as its `RID:RadLexID` value (CI fails otherwise)
* a preferred name as an English `rdfs:label` (language tag `en`)
* a parent class, via `rdfs:subClassOf`
* a definition, as `obo:IAO_0000115` (definition), with its source in `RID:Source`
* any synonyms (see **Synonym additions** in [step 3](#3-edit-the-ontology-in-protégé))
* `RID:Radlex_version_of_class_change` set to the release that introduces it, e.g. `4.4 new`, and `oboInOwl:created_by` / `oboInOwl:creation_date`, as recently added terms have

### Obsoleting a Class

RadLex never deletes a class or reuses its RID. When a term should no longer be used (for example, it duplicates another term or is erroneous), it is *obsoleted*: moved under `RID15849` ("Obsolete RadLex Term") and marked with `owl:deprecated`. The CI checks treat a class as retired by where it is filed, and require the two to agree; `owl:deprecated` is what makes Protégé, BioPortal and other OWL tools show it as deprecated.

A term that is merely *medically* outdated is not necessarily a candidate: it may be kept as a live term, with an `rdfs:comment` noting its status.

To obsolete a class:

1. **Replace its parents.** Remove its existing `rdfs:subClassOf` parents and all of its logical axioms (e.g. `some` restrictions), and make it a direct subclass of `RID15849`.
2. **Keep its identity.** Leave its IRI and `RID:RadLexID` unchanged.
3. **Mark it deprecated.** Add the annotation `owl:deprecated` with the value `true`, typed `xsd:boolean` (not the string "true"). CI fails if an obsolete class lacks it, or if a class has it without being under `RID15849`.
4. **Keep its name.** Keep its `rdfs:label` value(s), but if another class has the same name, add a suffix to its English label so that the two can be told apart. Compare English labels ignoring case and any suffix already added:
   * **Only live classes have the same name:** add " (obsolete)", e.g. `cricopharyngeus (obsolete)`.
   * **Another obsolete class has the same name**, whether or not a live class does too: give every one of those obsolete classes the suffix " (obsolete RIDnnnnn)" with its own RID, e.g. `bronchoalveolar cell carcinoma (obsolete RID34654)`. Relabel the ones that were already obsolete, replacing any " (obsolete)" suffix.

   Never change the live class's label. CI fails if an obsolete class has no English label, or if its suffix is missing or wrong.
5. **Point to its replacement**, if there is one: add `RID:Replaced_by`, referencing the live class to use instead.
6. **Record why.** Add `IAO:0000231` ("has obsolescence reason") with a reason class as its value (see [Obsolescence reasons](#obsolescence-reasons) below). Put any further explanation in an `rdfs:comment`, but name the replacement with `RID:Replaced_by`, not in the comment.
7. **Handle its subclasses.** Every subclass of an obsolete class is itself obsolete, and needs `owl:deprecated` too; CI fails otherwise. Before obsoleting a class, re-parent any subclasses that should stay live.
8. **Re-point references.** Any live class whose axioms name the obsoleted class must be updated to name its replacement instead; CI fails otherwise. In Protégé, the class's **Usage** view lists these references.

Some obsolete classes also carry `RID:Radlex_version_of_class_change` with the release that obsoleted them, e.g. `4.4 obs`.

In your PR, list each obsoleted class under **Obsoleted** in the template.

#### Obsolescence reasons

The values of `IAO:0000231` are subclasses of `RID51967` obsolescence reason. IAO uses a fixed set of reason *individuals* as values; RadLex uses *classes* instead, so that a reason can have more specific kinds. Each top-level reason links to the IAO or OMO reason it corresponds to with `RID:ExternalRefID`.

| Reason | IAO/OMO reason | Use when |
|---|---|---|
| `RID51968` concepts merged | `IAO:0000227` | the class was combined with another, and one class was kept |
| &nbsp;&nbsp;`RID51969` duplicate term | | it meant the same as another class |
| &nbsp;&nbsp;`RID51970` misspelled term | | its name misspelled another class's name |
| &nbsp;&nbsp;`RID51971` variant word form | | its name was a plural, singular or other variant of another class's name |
| `RID51972` failed exploratory term | `IAO:0000103` | it was an attempt at structuring the ontology that didn't work out |
| &nbsp;&nbsp;`RID51973` instance-level procedure slot | | it was an instance-level slot for a procedure |
| &nbsp;&nbsp;`RID51974` procedure duplicated as step | | it modeled a procedure as a procedure step, and a class for the same procedure was kept (this reason is also a kind of duplicate term) |
| &nbsp;&nbsp;`RID51975` conjoined or disjoint term | | it joined entities with "and" or "or" |
| &nbsp;&nbsp;`RID51976` restructured grouping | | a restructuring made the grouping unnecessary |
| `RID51977` domain entity does not exist | `OMO:0001002` | the entity it named doesn't exist |
| `RID51978` out of scope | `OMO:0001000` | it turned out to be outside RadLex's scope |
| `RID51979` concept split | `IAO:0000229` | it was split into two or more classes |

- Use the most specific reason you know to be true. If in doubt, use the more general one.
- A class may have more than one reason (e.g. a duplicate whose name was also erroneous), but not both a reason and one of its ancestors, nor the same reason twice through different properties.
- Never use `RID51967` obsolescence reason itself. If the reason is unknown, leave `IAO:0000231` out.
- If no reason fits, propose a new subclass of `RID51967` obsolescence reason in a PR.

The CI checks enforce this. `IAO:0000231` declares `RID:subclass_domain` `RID15849` Obsolete RadLex Term, so only obsolete classes may carry it (but not `RID15849` itself). It also declares `RID:subclass_range` `RID51967` obsolescence reason, so every value must be a reason class: not free text, and not an IAO individual. An obsolete class with no reason is reported as a warning, not an error, because many classes obsoleted before this model was added have no recorded reason. The goal is a reason for every obsolete class, and then an error, but it isn't yet known whether every reason can be determined.

### Guidelines for Good Contributions

* **One logical change per pull request.** Avoid bundling unrelated edits.  
* **Include definitions.** New terms should have a clear, source-referenced textual definition.  
* **Cite sources.** Link to authoritative references (e.g., ACR guidelines, peer-reviewed literature) where applicable.  
* **Check for existing terms.** Search RadLex at [radlex.org](https://radlex.org/) before adding a new term.  
* **Preserve ontology hygiene.** Do not remove or alter IRIs of existing terms; obsolete them instead (see [Obsoleting a Class](#obsoleting-a-class)).

## Repository Policies

How changes reach `main`, and how releases are made.

### Merge Requirements

`main` is protected by a GitHub ruleset that applies to everyone, including repository admins:

1. **All changes go through a PR.** Nobody can push to `main` directly, force-push to it, or delete it.
2. **The PR's branch must be up to date with `main`.** If `main` has moved on since the branch was created, rebase the branch (see [step 8](#8-respond-to-review-and-keep-your-branch-up-to-date)).
3. **The PR must be approved** by at least one repository editor who is not its author.
4. **The ROBOT integrity checks must pass.** The `robot-integrity` CI job runs on every push and PR (see [step 4](#4-run-the-integrity-checks) and [TESTING.md](TESTING.md)).
5. **Merges keep `main`'s history linear.** A PR is merged with **Squash and merge** or **Rebase and merge**; **Create a merge commit** is not allowed. After the merge, GitHub deletes the PR's branch automatically.

### Review Process

Pull requests are reviewed by the **RadLex Curators** team. Reviewers may:

* Approve and merge the contribution as submitted  
* Request clarifications or modifications before merging  
* Close contributions that fall outside the scope of RadLex

Please respond promptly to reviewer comments. Contributions that remain unaddressed for an extended period may be closed and can be resubmitted.

### Versioning

Releases are given a version number of the form MAJOR.MINOR, e.g. `4.3`:  
   1. "Breaking" (incompatible) changes get a new major version-number (e.g., for 4.3, the major-version is "4").  
   2. All other changes get a new minor number.

### Releases

Releases are made from the `main` branch:  
   1. **Push a git tag** against the `main` branch. The tag should be just the version number, e.g. `4.4`.  
   2. **Create a Release** against that tag. In GitHub, that is done at [https://github.com/RSNA/RadLex/releases/new](https://github.com/RSNA/RadLex/releases/new). (creation of the tag can be simultaneous with the release-creation, in that interface)

## Reporting Problems and Requesting Terms

You don't need to edit the ontology to contribute. [Open an issue](https://github.com/RSNA/RadLex/issues/new/choose) and pick the form that fits:

* **Problem with an existing term**: a wrong or missing label, synonym, definition or parent, or a duplicate term
* **New term, synonym or acronym**: including translations
* **Modeling or policy change**: how RadLex records things, across many classes
* **Repository, CI or documentation**: the checks, `Makefile`, scripts or docs
* **Other**: anything else, such as a problem with radlex.org or BioPortal

Give terms as their RID and label, e.g. `RID58` liver.

Issues record their kind as a GitHub issue type (Bug, Feature or Task), and their area as labels (e.g. `terms`, `anatomy`, `modeling`, `infrastructure`, `documentation`). The one exception is the `enhancement` label, for an issue that adds to the ontology rather than fixing it, such as new terms, synonyms or translations, without being a new feature. The forms set what they can, and curators set the rest when triaging.

## Questions and Discussions

For questions about RadLex terms, its scope or the contribution process, ask in the [Q&A category of GitHub Discussions](https://github.com/RSNA/RadLex/discussions/categories/q-a). Releases and process changes are posted under [Announcements](https://github.com/RSNA/RadLex/discussions/categories/announcements). Use [an issue](https://github.com/RSNA/RadLex/issues/new/choose) for a problem to fix or a change to make.

## To-Do

* Establish RadLex ID "ranges" for different contributors, to allow for work on multiple PRs simultaneously.
* Add a "Configuring Protégé" section, covering for example:
  * giving Protégé enough memory (Java heap) to open the ~50 MB `RadLex.owl`
  * showing classes by their `rdfs:label` rather than their RID
  * new-entity settings, so that new classes get RID-style IRIs
  * saving in RDF/XML, the file's current format, and checking `git diff --stat` afterwards for unexpected re-serialisation churn
* Decide whether to adopt [Semantic Versioning](https://semver.org/) (MAJOR.MINOR.PATCH) for releases, and if so, define what counts as a "breaking" change to the ontology.
* Determine preferred contact methods for the RadLex Curators and the RadLex chair, then update [Questions and Discussions](#questions-and-discussions):
  * RSNA's [RadLex page](https://www.rsna.org/practice-tools/data-tools-and-standards/radlex-radiology-lexicon) lists two feedback addresses: `radlexfeedback@lists.rsna.org` (term comments and suggestions) and `radlex-feedback@lists.rsna.org` (Playbook questions). Does either reach the curators or the chair? Which spelling is correct, and should they be merged?
  * Is that list the address to publish for contribution questions?
