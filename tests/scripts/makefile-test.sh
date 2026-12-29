#!/bin/bash
set -euo pipefail

#
# exercise the Makefile's targets and check what they produce (.github/workflows/makefile.yml)
#
# Meant for a throwaway CI clone: it sets diff.owl.command in the clone's git config and writes
# docs/changes/<branch>.md. Run it from the repository root, on a branch, with BASE (default origin/main) naming a ref
# that has RadLex.owl. Set RUN_CHECKS=0 to skip `make test`, the slow part.
#

BASE="${BASE:-origin/main}"
RUN_CHECKS="${RUN_CHECKS:-1}"

step() { printf '\n==> %s\n' "$*"; }
fail() {
  echo "FAIL: $*" >&2
  exit 1
}

step "make (help)"
help=$(make)
echo "$help"
# Every target with a `##` description must be listed.
esc=$(printf '\033')
listed=$(sed "s/$esc\[[0-9;]*m//g" <<<"$help" | awk '{print $1}')
for target in $(grep -oE '^[a-zA-Z_-]+:.*## ' Makefile | cut -d: -f1); do
  grep -qx "$target" <<<"$listed" || fail "help doesn't list $target"
done

step "make robot"
make robot
[ -x tests/scripts/.robot/robot ] || fail "no ROBOT launcher in tests/scripts/.robot/"
# A second run must not download again.
if make robot 2>&1 | grep -q Downloading; then
  fail "make robot downloaded ROBOT again"
fi

step "make doctor"
make doctor

step "make next-rid"
rid=$(make --no-print-directory next-rid BASE="$BASE" 2>/dev/null)
echo "$rid"
[[ "$rid" =~ ^RID[0-9]+$ ]] || fail "next-rid printed '$rid', not RID<number>"

step "make git-diff-driver"
make git-diff-driver
driver=$(git config --get diff.owl.command)
[ "$driver" = "$PWD/scripts/robot-git-diff" ] || fail "diff.owl.command is '$driver'"
[ -x "$driver" ] || fail "$driver isn't executable"

step "make diff"
branch=$(git branch --show-current)
log=$(make diff BASE="$BASE")
echo "$log"
grep -q 'scripts/relabel_robot_diff.py' <<<"$log" || fail "make diff didn't relabel the diff"
out="docs/changes/$branch.md"
[ -s "$out" ] || fail "make diff didn't write $out"

step "make build"
make build
[ -s build/RadLex.owl ] || fail "make build didn't write build/RadLex.owl"
gzip -t build/RadLex.owl.gz || fail "build/RadLex.owl.gz isn't a valid gzip file"
# The build adds no axioms (Makefile), so the artifact must match the edit file.
identical=$(tests/scripts/.robot/robot diff --left RadLex.owl --right build/RadLex.owl | head -n 1)
[ "$identical" = "Ontologies are identical" ] || fail "build/RadLex.owl differs from RadLex.owl: $identical"
# An up-to-date artifact must not be rebuilt. (The output is captured first: with pipefail, `make | grep -q` fails
# whenever grep matches, because grep exits early and make gets SIGPIPE.)
out=$(make build 2>&1)
if grep -q 'scripts/build.sh' <<<"$out"; then
  fail "make build rebuilt an up-to-date artifact"
fi
# A newly installed ROBOT (install-robot.sh rewrites VERSION) must rebuild it.
sleep 1
touch tests/scripts/.robot/VERSION
out=$(make build 2>&1)
grep -q 'scripts/build.sh' <<<"$out" || fail "make build didn't rebuild after a ROBOT change"

step "make roundtrip"
make roundtrip

if [ "$RUN_CHECKS" = 1 ]; then
  step "make test"
  make test
  # unsatisfiable-explanation.owl is written only when a check fails.
  for f in dl-profile-report.txt robot-report.tsv; do
    [ -e "$f" ] || fail "make test didn't write $f"
  done
fi

step "make clean"
# Make sure there's something for each removal to remove.
mkdir -p tmp
touch unsatisfiable-explanation.owl dl-profile-report.txt robot-report.tsv
make clean BASE="$BASE"
for f in unsatisfiable-explanation.owl dl-profile-report.txt robot-report.tsv \
  "tmp/RadLex-${BASE//\//-}.owl" tmp/RadLex-roundtrip.owl build; do
  [ ! -e "$f" ] || fail "make clean left $f"
done

step "All Makefile targets worked."
