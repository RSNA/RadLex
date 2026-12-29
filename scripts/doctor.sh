#!/bin/sh
# Check the tools and setup RadLex development expects (`make doctor`, docs/CONTRIBUTING.md). Exits non-zero if a
# required one is missing or too old; optional ones only warn.

cd "$(dirname "$0")/.." || exit 1

status=0

ok() { printf '  ok       %s\n' "$1"; }
warn() { printf '  missing  %s\n' "$1"; }
fail() {
    printf '  MISSING  %s\n' "$1"
    status=1
}

echo "Required:"

if command -v git >/dev/null 2>&1; then
    ok "$(git --version)"
else
    fail "Git"
fi

# ROBOT needs Java 11 or later; CI uses 21. `java -version` prints e.g. `openjdk version "21.0.13"` or, for Java 8,
# `"1.8.0_412"`.
version=$(java -version 2>&1 | sed -n 's/.*version "\([0-9][0-9._]*\)".*/\1/p' | head -n 1)
major=${version%%.*}
if [ -z "$version" ]; then
    fail "Java 11+ (ROBOT runs on it)"
elif [ "$major" -ge 11 ] 2>/dev/null; then
    ok "Java $version"
else
    fail "Java 11+ (found $version)"
fi

# install-robot.sh downloads ROBOT with curl and verifies it with sha256sum or shasum.
if command -v curl >/dev/null 2>&1; then
    ok "curl"
else
    fail "curl (to download ROBOT)"
fi
if command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1; then
    ok "sha256sum or shasum"
else
    fail "sha256sum or shasum (to verify the ROBOT download)"
fi

# The ROBOT version install-robot.sh pins, and the one installed in tests/scripts/.robot/. The make targets that run
# ROBOT install it when it's missing or out of date, so this only warns.
pinned=$(sed -n 's/^ROBOT_VERSION="\${ROBOT_VERSION:-\(.*\)}"$/\1/p' tests/scripts/install-robot.sh)
installed=$(cat tests/scripts/.robot/VERSION 2>/dev/null)
if [ "$installed" = "$pinned" ]; then
    ok "ROBOT $pinned (in tests/scripts/.robot/)"
elif [ -n "$installed" ]; then
    warn "ROBOT $pinned (found $installed in tests/scripts/.robot/): \`make robot\` updates it (\`make test\` does too)"
else
    warn "ROBOT $pinned: \`make robot\` installs it (\`make test\` does too)"
fi

# ROBOT gets a 4 GB heap (ROBOT_JAVA_ARGS in the Makefile), so it needs more memory than that. WSL 2 gets only half of
# Windows' RAM by default; raise it with `memory=` in %UserProfile%\.wslconfig (docs/CONTRIBUTING.md).
if [ "$(uname -s)" = Darwin ]; then
    mem_gb=$(($(sysctl -n hw.memsize) / 1073741824))
else
    mem_gb=$(awk '/^MemTotal:/ { print int($2 / 1048576) }' /proc/meminfo 2>/dev/null)
fi
if [ -z "$mem_gb" ]; then
    warn "memory: couldn't tell how much there is; ROBOT needs more than 4 GB"
elif [ "$mem_gb" -ge 6 ]; then
    ok "memory: $mem_gb GB"
else
    warn "memory: $mem_gb GB; ROBOT needs more than 4 GB (on WSL, see docs/CONTRIBUTING.md)"
fi

echo "Optional:"

# `make diff` runs scripts/relabel_robot_diff.py.
if command -v python3 >/dev/null 2>&1; then
    ok "$(python3 --version 2>&1)"
else
    warn "Python 3: \`make diff\` needs it"
fi

driver=$(git config --get diff.owl.command)
if [ -n "$driver" ]; then
    ok "git diff driver for OWL files ($driver)"
else
    warn "git diff driver for OWL files: \`make git-diff-driver\` sets it up, so \`git diff\` shows ROBOT diffs"
fi

if command -v gh >/dev/null 2>&1; then
    ok "$(gh --version | head -n 1)"
else
    warn "GitHub CLI (gh): handy for PRs and CI runs, e.g. \`gh run download\`"
fi

# Protégé can only be found where macOS installs apps; elsewhere, say nothing.
if [ "$(uname -s)" = Darwin ]; then
    found=
    for app in /Applications/Prot*.app "$HOME"/Applications/Prot*.app; do
        [ -d "$app" ] && found=$app && break
    done
    if [ -n "$found" ]; then
        ok "Protégé ($found)"
    else
        warn "Protégé: the usual editor for RadLex.owl (not found in /Applications or ~/Applications)"
    fi
fi

if [ "$status" -ne 0 ]; then
    echo "Install what's missing: see docs/CONTRIBUTING.md."
fi
exit "$status"
