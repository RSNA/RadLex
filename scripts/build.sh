#!/bin/sh
# Build the release artifact from the edit file (#87): OUT_DIR/RadLex.owl (RDF/XML) and OUT_DIR/RadLex.owl.gz.
# `make build` runs it; run it from the repository root.
#
# Usage: scripts/build.sh [EDIT_FILE] [OUT_DIR]   (defaults: RadLex.owl, build)
#
# For now it only converts and compresses, so the artifact has the same axioms as EDIT_FILE. Steps that change the
# release, such as adding inferred subclass axioms or removing hierarchy shortcuts, belong here once decided. The
# checks are separate: `make test`.
set -eu

edit_file=${1:-RadLex.owl}
out_dir=${2:-build}
owl=$out_dir/RadLex.owl

# Use the pinned ROBOT from this repository when it's installed (`make robot`), else `robot` on PATH.
robot=$(dirname "$0")/../tests/scripts/.robot/robot
[ -x "$robot" ] || robot=robot

# RadLex needs several GB; the Makefile and CI set the same default.
ROBOT_JAVA_ARGS=${ROBOT_JAVA_ARGS:--Xmx4g}
export ROBOT_JAVA_ARGS

[ -f "$edit_file" ] || { echo "build.sh: no such file: $edit_file" >&2; exit 1; }
mkdir -p "$out_dir"

set -x
"$robot" convert --input "$edit_file" --output "$owl"
# -n leaves the name and time out of the gzip header, so the same artifact always compresses to the same bytes.
gzip -9 -n -c "$owl" >"$owl.gz"
