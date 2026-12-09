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
make diff BASE="$BASE"
out="docs/changes/$branch.md"
[ -s "$out" ] || fail "make diff didn't write $out"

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
  "tmp/RadLex-${BASE//\//-}.owl" tmp/RadLex-roundtrip.owl; do
  [ ! -e "$f" ] || fail "make clean left $f"
done

step "All Makefile targets worked."
