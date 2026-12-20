#!/bin/sh
# Launcher-status regressions. Synthetic versions only, no key or network.
# Real installed launchers are covered by tests/launcher-real.sh in the checks workflow.
set -u
unset NURTURE_API_KEY
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P) || exit 1
scratch=$(mktemp -d "${TMPDIR:-/tmp}/companion-version-tests.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT HUP INT TERM
mkdir -p "$scratch/kit/scripts" "$scratch/bin"
cp "$root/scripts/doctor.sh" "$root/scripts/transport.sh" "$root/scripts/key.sh" "$root/scripts/json.awk" "$scratch/kit/scripts/"
printf '%s\n' '{"mcpServers":{"nurture":{"headersHelper":"exit 1"}}}' > "$scratch/kit/.mcp.json"
cat > "$scratch/bin/git" <<'GIT'
#!/bin/sh
exit 1
GIT
cat > "$scratch/bin/claude" <<'CLAUDE'
#!/bin/sh
printf '%s (Claude Code)\n' "${TEST_VERSION:-2.1.296}"
exit "${TEST_VERSION_STATUS:-0}"
CLAUDE
chmod +x "$scratch/bin/git" "$scratch/bin/claude"
passed=0; failed=0
check() {
  if printf '%s\n' "$output" | grep -F "$2" >/dev/null; then
    printf 'PASS %s\n' "$1"; passed=$((passed+1))
  else
    printf 'FAIL %s\n' "$1"; failed=$((failed+1))
  fi
}
version_check() { PATH="$scratch/bin:$PATH" bash "$scratch/kit/scripts/doctor.sh" 2>/dev/null; }
output=$(version_check)
check 'direct launcher version parsed' 'OK Claude Code: 2.1.296'
output=$(TEST_VERSION=1.0.0 version_check)
check 'version stays diagnostic without a minimum refusal' 'OK Claude Code: 1.0.0'
output=$(TEST_VERSION_STATUS=7 version_check)
check 'failed direct launcher with numeric stdout remains unknown' 'UNKNOWN Claude Code:'
check 'failed direct launcher reports exit status' 'version command failed (exit 7)'
check 'failed version read does not stop other diagnostics' 'MISSING NURTURE_API_KEY:'
check 'missing VERSION is reported, not guessed' 'UNKNOWN Companion: VERSION missing or invalid'
printf '1.2.0\n' > "$scratch/kit/VERSION"
output=$(version_check)
check 'companion release shown from VERSION' 'OK Companion: 1.2.0'
printf 'NOTE Real launchers (npm shim and native install, Windows and Mac) are checked by tests/launcher-real.sh in the checks workflow, not here.\n'
printf 'RESULT %s passed, %s failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
