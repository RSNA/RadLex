# Running `make` with no target shows the help.
.DEFAULT_GOAL := help

# Use the pinned ROBOT that `make robot` installs, ahead of any other `robot` on the PATH. Recipes call it as $(ROBOT):
# the GNU make 3.81 that macOS ships runs a simple recipe line without a shell and looks the command up on the original
# PATH, not the exported one. The scripts recipes run do see the exported PATH.
ROBOT_DIR := tests/scripts/.robot
ROBOT := $(CURDIR)/$(ROBOT_DIR)/robot
export PATH := $(CURDIR)/$(ROBOT_DIR):$(PATH)

# ROBOT's Java heap. RadLex.owl needs several GB; CI uses the same value
# (.github/workflows/robot-integrity.yml). Override with e.g. `make test ROBOT_JAVA_ARGS=-Xmx8g`.
ROBOT_JAVA_ARGS ?= -Xmx4g
export ROBOT_JAVA_ARGS

################################################################################
# SETUP
################################################################################

.PHONY: doctor
doctor:  ## Check the tools and setup development expects, and say what's missing
	@scripts/doctor.sh

# Sets diff.owl.command in this clone's .git/config (never committed) to the driver .gitattributes asks for, so
# `git diff` shows ROBOT diffs of *.owl files. To undo: git config --unset diff.owl.command
.PHONY: git-diff-driver
git-diff-driver: robot  ## Make `git diff` show ROBOT diffs of OWL files, in this clone
	git config diff.owl.command "$(CURDIR)/scripts/robot-git-diff"

################################################################################
# TESTS
################################################################################

# install-robot.sh is a no-op when the pinned version is already installed, so every target that runs ROBOT depends
# on this one.
.PHONY: robot
robot:  ## Install the pinned ROBOT into tests/scripts/.robot/, unless already present
	@tests/scripts/install-robot.sh

.PHONY: test
test: test-reason test-report  ## Run all the CI integrity checks (docs/TESTING.md)

.PHONY: test-reason
test-reason: robot  ## Run the reasoner and OWL 2 DL profile checks (see unsatisfiable-explanation.owl, dl-profile-report.txt)
	tests/scripts/robot-check.sh

.PHONY: test-report
test-report: robot  ## Run the SPARQL-query-based checks (see robot-report.tsv)
	tests/scripts/robot-report-tests.sh

################################################################################
# BUILD
################################################################################

# The file curators edit, and the release artifact built from it (#87). The artifact goes to build/ (git-ignored),
# never to the repository root, where RadLex.owl is still the edit file.
EDIT_FILE ?= RadLex.owl
BUILD_DIR := build
BUILD_OWL := $(BUILD_DIR)/RadLex.owl

.DELETE_ON_ERROR:

.PHONY: build
build: $(BUILD_OWL).gz  ## Build the release artifact from EDIT_FILE: build/RadLex.owl and build/RadLex.owl.gz

# scripts/build.sh writes both files, the .gz last. A build that fails or is interrupted part way therefore leaves no
# new .gz, and the next `make build` runs again; .DELETE_ON_ERROR removes a partly written .gz. The artifact is rebuilt
# when the edit file, the build script or the installed ROBOT changes. install-robot.sh rewrites $(ROBOT_DIR)/VERSION
# only when it installs a different version, so that file's time stamp marks a ROBOT change; the rule for it runs the
# installer when the file is missing or the pinned version in install-robot.sh has changed. `robot` (order-only, as
# installing it must not make the artifact out of date) still reinstalls a ROBOT whose files were removed.
$(BUILD_OWL).gz: $(EDIT_FILE) scripts/build.sh $(ROBOT_DIR)/VERSION | robot
	scripts/build.sh $(EDIT_FILE) $(BUILD_DIR)

$(ROBOT_DIR)/VERSION: tests/scripts/install-robot.sh
	@tests/scripts/install-robot.sh

################################################################################
# REVIEW
################################################################################

# The branch to compare against, and where the diff goes: docs/changes/<current branch>.md, as in step 5 of
# docs/CONTRIBUTING.md. Keep BASE up to date with RSNA's main, or the diff shows main's newer changes as reverted.
BASE ?= main
BRANCH := $(shell git branch --show-current)
DIFF_OUT ?= docs/changes/$(BRANCH).md
# BASE's copy of RadLex.owl. A BASE like upstream/main has a slash, which would name a subdirectory of tmp/.
BASE_OWL = tmp/RadLex-$(subst /,-,$(BASE)).owl

# ROBOT names an entity by whichever of its labels it finds first, which may be a German one, so
# scripts/relabel_robot_diff.py renames everything by its English label. It needs only Python's standard library.
PYTHON ?= python3

.PHONY: diff
diff: robot  ## Write a ROBOT diff of RadLex.owl against BASE (default main) to docs/changes/<branch>.md
	@test -n "$(BRANCH)" || { echo "diff: not on a branch" >&2; exit 1; }
	@test "$(BRANCH)" != "$(BASE)" || { echo "diff: on $(BASE) itself; switch to your working branch" >&2; exit 1; }
	@command -v $(PYTHON) >/dev/null || { echo "diff: needs Python 3 ($(PYTHON) not found)" >&2; exit 1; }
	mkdir -p tmp $(dir $(DIFF_OUT))
	git show $(BASE):RadLex.owl > $(BASE_OWL)
	$(ROBOT) diff --left $(BASE_OWL) --right RadLex.owl --format markdown --output $(DIFF_OUT)
	$(PYTHON) scripts/relabel_robot_diff.py --left $(BASE_OWL) --right RadLex.owl $(DIFF_OUT)
	@echo "Wrote $(DIFF_OUT)"

# Re-saves RadLex.owl with ROBOT into tmp/ and counts the lines that differ. ROBOT round-trips main's RadLex.owl
# unchanged, so after an edit, a large count means the file was re-serialized (e.g. reordered) beyond the edit itself.
# The closing comment naming the OWL API version differs between Protégé and ROBOT, so it is ignored.
.PHONY: roundtrip
roundtrip: robot  ## Count the lines of RadLex.owl that re-saving it with ROBOT would change (re-serialization noise)
	mkdir -p tmp
	$(ROBOT) convert --input RadLex.owl --output tmp/RadLex-roundtrip.owl
	@git diff --no-index --no-ext-diff --stat -I'^<!-- Generated by the OWL API' RadLex.owl tmp/RadLex-roundtrip.owl \
		&& echo "No re-serialization differences." || true

################################################################################
# CURATION
################################################################################

# The highest RID used in BASE's RadLex.owl or the working copy, plus one. Gaps below it are left unused on purpose
# (AGENTS.md). Open PRs may already use the next numbers, so check them too.
.PHONY: next-rid
next-rid:  ## Print the next free RID: one above the highest on BASE (default main) or in the working copy
	@{ git show $(BASE):RadLex.owl; cat RadLex.owl; } \
		| grep -o 'www\.radlex\.org/RID/RID[0-9][0-9]*' \
		| awk -F'RID/RID' '$$2 + 0 > max { max = $$2 + 0 } END { printf "RID%d\n", max + 1 }'
	@echo "Check open PRs for RIDs they already use." >&2

################################################################################
# UTILS
################################################################################

.PHONY: clean
clean:  ## Remove the check outputs, build/, and the copies of RadLex.owl in tmp/ (all git-ignored)
	rm -f unsatisfiable-explanation.owl dl-profile-report.txt robot-report.tsv \
		$(BASE_OWL) tmp/RadLex-roundtrip.owl
	rm -rf $(BUILD_DIR)

# See https://marmelab.com/blog/2016/02/29/auto-documented-makefile.html
.PHONY: help
help:  ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-16s\033[0m %s\n", $$1, $$2}'
