#!/bin/bash
# Real-launcher check: run on a machine where Claude Code was really installed
# (the checks workflow installs it, by npm and by the native installer).
# Shows which launcher the shell finds and fails unless the set-up check reads
# a version from it. No key or network is used by the check itself.
set -u
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P) || exit 1
label=${1:-installed launcher}
printf '== %s\n' "$label"
type -a claude 2>&1 | sed 's/^/type: /'
for name in claude claude.exe claude.cmd; do
  printf 'command -v %s: %s\n' "$name" "$(command -v "$name" 2>/dev/null || printf 'not found')"
done
claude --version 2>&1 | sed 's/^/claude --version: /'
printf 'exit=%s\n' "${PIPESTATUS[0]}"
line=$(bash "$root/scripts/doctor.sh" 2>/dev/null | grep -F 'Claude Code:')
printf 'doctor: %s\n' "$line"
case "$line" in
  'OK Claude Code: '*) printf 'PASS %s: version read\n' "$label" ;;
  *) printf 'FAIL %s: the set-up check could not read the version\n' "$label"; exit 1 ;;
esac
