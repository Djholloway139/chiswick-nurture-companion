#!/bin/sh
# Schema-driven byte helper and doctor checks. Synthetic data and fake transports only.
set -u
unset NURTURE_API_KEY
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P) || exit 1
cd "$root" || exit 1
scratch=$(mktemp -d "${TMPDIR:-/tmp}/companion-transport-tests.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT HUP INT TERM
passed=0; failed=0
check() {
  label=$1; shift
  if "$@"; then printf 'PASS %s\n' "$label"; passed=$((passed+1))
  else printf 'FAIL %s\n' "$label"; failed=$((failed+1)); fi
}
has() { printf '%s\n' "$1" | grep -F "$2" >/dev/null; }
absent() { ! has "$1" "$2"; }
is() { [ "$1" = "$2" ]; }
mkdir -p "$scratch/bin" "$scratch/tmp" "$scratch/git-tmp"
kit="$scratch/doctor kit"
mkdir -p "$kit/scripts" "$kit/.git/objects" "$kit/.git/refs" "$kit/.claude"
cp scripts/doctor.sh scripts/transport.sh scripts/key.sh scripts/nurture-headers.sh scripts/json.awk "$kit/scripts/"
cp .mcp.json "$kit/"
cp -R .claude/skills "$kit/.claude/"
printf 'ref: refs/heads/main\n' > "$kit/.git/HEAD"
export COMPANION_TEST_HOST_OS="$(uname -s)"
export COMPANION_TEST_CYGPATH="$(command -v cygpath || :)"
export COMPANION_TEST_GIT="$(command -v git)"
export COMPANION_TEST_AWK="$(command -v awk)"
export COMPANION_TEST_ICONV="$(command -v iconv)"
export TEST_DOCTOR_KIT="$(cd "$kit" && pwd -P)"
export TEST_HELPER_COMMAND="$(awk -v mode=string-at-path -v target_path=/mcpServers/nurture/headersHelper -f scripts/json.awk .mcp.json)"
export COMPANION_TEST_DIR="$scratch" TMPDIR="$scratch/tmp"
export NURTURE_API_KEY='synthetic-test-marker'
cat > "$scratch/bin/curl" <<'CURL'
#!/bin/sh
set -u
[ -z "${NURTURE_API_KEY:-}" ] || exit 89
[ "$1" = --disable ] || exit 90
header=0; request=''; url=''; proto=0; bound=0
for arg do case "$arg" in *synthetic-test-marker*) exit 91 ;; esac; done
printf 'call\n' >> "$COMPANION_TEST_DIR/calls"
printf '%s\n' "$@" > "$COMPANION_TEST_DIR/argv"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --header) shift; [ "$1" != @- ] || header=1 ;;
    --data-binary) shift; request=${1#@} ;;
    --proto) shift; [ "$1" != '=https' ] || proto=1 ;;
    --max-time) shift; bound=1 ;;
    --location*|--retry*|--insecure|--verbose|--trace*) exit 92 ;;
    https://*) url=$1 ;;
  esac
  shift
done
[ "$header:$proto:$bound" = 1:1:1 ] || exit 93
authorization=$(cat)
[ "$authorization" = 'Authorization: Bearer synthetic-test-marker' ] || exit 94
printf 'matched\n' > "$COMPANION_TEST_DIR/header"
case "$url" in
  'https://app.nurtureoutreach.com/api/v1/docs/schemas?name=upload-document')
    cat "$COMPANION_TEST_DIR/input-schema"; printf '\n200'; exit ;;
  'https://app.nurtureoutreach.com/api/v1/docs/schemas?name=upload-document-result')
    cat "$COMPANION_TEST_DIR/result-schema"; printf '\n200'; exit ;;
  https://app.nurtureoutreach.com/api/v1/documents/upload)
    [ -r "$request" ] || exit 93
    printf 'upload\n' >> "$COMPANION_TEST_DIR/upload-calls"
    if ! grep -q content_base64 "$request"; then
      [ "${TEST_UPLOAD_MODE:-ok}" != reserve-lost ] || { printf 'synthetic-test-marker' >&2; exit 7; }
      [ "${TEST_UPLOAD_MODE:-ok}" != format ] || { printf '{"error":"synthetic-test-marker"}\n415'; exit; }
      endpoint='/api/v1/documents/upload'
      [ "${TEST_UPLOAD_MODE:-ok}" != destination ] || endpoint='https://elsewhere.example.test/upload'
      printf '{"ok":true,"upload_endpoint":"%s","upload_reference":"11111111-1111-4111-8111-111111111111","expires_at":"2030-01-01T00:00:00Z","instructions":"synthetic-test-marker"}\n200' "$endpoint"
      exit
    fi
    printf 'bytes\n' >> "$COMPANION_TEST_DIR/byte-calls"
    # Only synthetic requests are read by this fake transport.
    cp "$request" "$COMPANION_TEST_DIR/byte-request"
    case "${TEST_UPLOAD_MODE:-ok}" in
      lost) printf 'synthetic-test-marker' >&2; exit 7 ;;
      byte-format) printf '{"error":"synthetic-test-marker"}\n415'; exit ;;
      refused) printf '{"error":"synthetic-test-marker"}\n403'; exit ;;
      server) printf '{"error":"synthetic-test-marker"}\n502'; exit ;;
      redirect) printf 'synthetic-test-marker\n307'; exit ;;
      malformed) printf '{"ok":true,"job_id":"not-a-uuid"}\n202'; exit ;;
      duplicate) printf '{"ok":true,"ok":true}\n202'; exit ;;
      reflected) printf '{"ok":true,"job_id":"synthetic-test-marker","document_id":"synthetic-test-marker"}\n202'; exit ;;
    esac
    printf '{"ok":true,"job_id":"22222222-2222-4222-8222-222222222222","document_id":"33333333-3333-4333-8333-333333333333"}\n202'; exit ;;
  'https://app.nurtureoutreach.com/api/v1/documents/33333333-3333-4333-8333-333333333333?include_text=false')
    printf 'read\n' >> "$COMPANION_TEST_DIR/document-calls"
    case "${TEST_UPLOAD_MODE:-ok}" in
      delayed)
        if [ "$(wc -l < "$COMPANION_TEST_DIR/document-calls")" -le 2 ]; then printf '{}\n404'
        else printf '{"id":"33333333-3333-4333-8333-333333333333"}\n200'; fi ;;
      pending) printf '{"error":"synthetic-test-marker"}\n404' ;;
      read-lost) exit 7 ;;
      wrong-document) printf '{"id":"44444444-4444-4444-8444-444444444444"}\n200' ;;
      bad-document) printf '{"id":"33333333-3333-4333-8333-333333333333",}\n200' ;;
      processing-failed) printf '{"id":"33333333-3333-4333-8333-333333333333","ingestion_status":"failed"}\n200' ;;
      *) printf '{"id":"33333333-3333-4333-8333-333333333333","ingestion_status":"pending","name":"synthetic-test-marker"}\n200' ;;
    esac
    exit ;;
esac
[ -r "$request" ] || exit 93
cat "$request" > "$COMPANION_TEST_DIR/request"
[ "$url" = https://app.nurtureoutreach.com/mcp ] || exit 95
case "${TEST_MODE:-ok}" in
 offline) printf 'synthetic-test-marker\n' >&2; exit 7 ;;
 refused) printf '{"error":"Synthetic discovery refusal."}\n403' ;;
 rpc) printf '{"jsonrpc":"2.0","id":1,"error":{"message":"Synthetic RPC refusal."}}\n200' ;;
 embedded) printf '{"jsonrpc":"2.0","id":1,"result":{"isError":true,"content":[{"type":"text","text":"Synthetic bridge refusal."}]}}\n200' ;;
 reflect) printf '{"error":"synthetic-test-marker"}\n403' ;;
 control) printf '{"error":"Synthetic \\u001b[31m refusal."}\n403' ;;
 newline) printf '{"error":"Synthetic first line.\\nSynthetic second line."}\n403' ;;
 malformed) printf '{synthetic-malformed}\n200' ;;
 duplicate) printf '{"jsonrpc":"2.0","id":1,"id":1,"result":{"tools":[]}}\n200' ;;
 wrongid) printf '{"jsonrpc":"2.0","id":2,"result":{"tools":[]}}\n200' ;;
 wrongtype) printf '{"jsonrpc":"2.0","id":"1","result":{"tools":[]}}\n200' ;;
 pointer) printf '{"jsonrpc":"2.0","id":1,"result/tools":[]}\n200' ;;
 partial) printf '{"jsonrpc":"2.0","id":1,"result":{"tools":[],"nextCursor":"synthetic-next"}}\n200' ;;
 *) printf '{"jsonrpc":"2.0","id":1,"result":{"tools":[{"name":"synthetic_capability","description":"Synthetic capability.","inputSchema":{"type":"object"}}]}}\n200' ;;
esac
CURL
cat > "$scratch/bin/claude" <<'CLAUDE'
#!/bin/sh
printf '%s (Claude Code)\n' "${TEST_CLAUDE_VERSION:-2.1.296}"
CLAUDE
cat > "$scratch/bin/uname" <<'UNAME'
#!/bin/sh
printf '%s\n' "${TEST_OS:-Darwin}"
UNAME
cat > "$scratch/bin/git" <<'GIT'
#!/bin/sh
if [ "$1" = -c ]; then
  case "${TEST_HELPER_MODE:-ok}" in
    fail) printf 'synthetic-test-marker' >&2; exit 1 ;;
    malformed) printf 'synthetic-test-marker'; exit 0 ;;
    empty) printf '{}'; exit 0 ;;
    array) printf '[{"Authorization":"synthetic-test-marker"}]'; exit 0 ;;
    duplicate) printf '{"Authorization":"synthetic-test-marker","Authorization":"synthetic-test-marker"}'; exit 0 ;;
    utf16) printf '\377\376{\000"\000A\000u\000t\000h\000o\000r\000i\000z\000a\000t\000i\000o\000n\000"\000:\000"\000s\000"\000}\000'; exit 0 ;;
  esac
  # Apple Git may create an xcrun cache. Keep Git's own temporary files apart
  # from the directory whose doctor request cleanup is checked below.
  TMPDIR="$COMPANION_TEST_DIR/git-tmp" exec "$COMPANION_TEST_GIT" "$@"
fi
[ "$1" != -C ] || shift 2
case "$1" in
 symbolic-ref) printf 'main\n' ;;
 remote) printf 'https://github.com/Djholloway139/chiswick-nurture-companion.git\n' ;;
 rev-parse|check-ignore|ls-files) exit 0 ;;
 *) exit 96 ;;
esac
GIT
cat > "$scratch/bin/cmd.exe" <<'CMD'
#!/bin/sh
[ "$#" -eq 3 ] && [ "$1" = //d ] && [ "$2" = //c ] || exit 91
[ "$3" = 'C:\synthetic batch folder\headers.cmd' ] || exit 92
[ "$PWD" = "$TEST_DOCTOR_KIT" ] || exit 93
batch=$(cat "$COMPANION_TEST_DIR/batch-path") || exit 94
[ -f "$batch" ] || exit 95
printf '@echo off\r\n%s\r\n' "$TEST_HELPER_COMMAND" > "$COMPANION_TEST_DIR/expected-batch"
cmp -s "$COMPANION_TEST_DIR/expected-batch" "$batch" || exit 96
printf 'matched\n' > "$COMPANION_TEST_DIR/cmd-contract"
[ "${TEST_CMD_MODE:-ok}" != fail ] || { printf 'synthetic-test-marker' >&2; exit 1; }
exec /bin/sh -c "$TEST_HELPER_COMMAND"
CMD
cat > "$scratch/bin/powershell.exe" <<'POWERSHELL'
#!/bin/sh
[ "$#" -eq 3 ] && [ "$1" = -NoProfile ] && [ "$2" = -EncodedCommand ] || exit 91
case "$3" in ''|*[!A-Za-z0-9+/=]*) exit 92 ;; esac
decoded=$(printf '%s' "$3" | base64 -d | iconv -f UTF-16LE -t UTF-8) || exit 92
[ "$decoded" = "$TEST_HELPER_COMMAND" ] || exit 92
[ "$PWD" = "$TEST_DOCTOR_KIT" ] || exit 93
printf 'matched\n' > "$COMPANION_TEST_DIR/powershell-contract"
[ "${TEST_POWERSHELL_MODE:-ok}" != fail ] || { printf 'synthetic-test-marker'; exit 1; }
exec /bin/sh -c "$decoded"
POWERSHELL
cat > "$scratch/bin/cygpath" <<'CYGPATH'
#!/bin/sh
[ "$#" -eq 2 ] && [ "$1" = -w ] && [ -f "$2" ] || exit 91
printf '%s\n' "$2" > "$COMPANION_TEST_DIR/batch-path"
[ "${TEST_CYGPATH_MODE:-ok}" != fail ] || { printf 'synthetic-test-marker' >&2; exit 1; }
printf '%s\n' 'C:\synthetic batch folder\headers.cmd'
CYGPATH
cat > "$scratch/bin/iconv" <<'ICONV'
#!/bin/sh
[ "${TEST_ICONV_MODE:-ok}" != fail ] || { printf 'synthetic-test-marker' >&2; exit 1; }
exec "$COMPANION_TEST_ICONV" "$@"
ICONV
chmod +x "$scratch/bin/curl" "$scratch/bin/claude" "$scratch/bin/uname" "$scratch/bin/git" "$scratch/bin/cmd.exe" "$scratch/bin/powershell.exe" "$scratch/bin/cygpath" "$scratch/bin/iconv"
cat > "$scratch/bin/sleep" <<'SLEEP'
#!/bin/sh
[ "$#" -eq 1 ] && [ "$1" = 1 ] || exit 97
printf 'sleep\n' >> "$COMPANION_TEST_DIR/sleep-calls"
SLEEP
cat > "$scratch/bin/awk" <<'AWK'
#!/bin/sh
# An upload must never feed its large body file back into the JSON parser.
for argument do
  if [ -f "$argument" ] && [ "$(wc -c < "$argument")" -gt 65536 ]; then exit 98; fi
done
exec "$COMPANION_TEST_AWK" "$@"
AWK
chmod +x "$scratch/bin/sleep" "$scratch/bin/awk"
cat > "$scratch/bin/file" <<'FILE'
#!/bin/sh
[ "$#" -eq 4 ] && [ "$1" = --mime-type ] && [ "$2" = -b ] && [ "$3" = -- ] && [ -f "$4" ] || exit 96
case "${TEST_FILE_MODE:-synthetic}" in
  known) printf 'application/pdf\n' ;;
  failed) printf 'synthetic-test-marker'; printf 'synthetic-test-marker' >&2; exit 1 ;;
  empty) exit 0 ;;
  unusable) printf 'synthetic-test-marker\n' ;;
  *) printf 'application/synthetic\n' ;;
esac
FILE
chmod +x "$scratch/bin/file"
export PATH="$scratch/bin:$PATH"
private() { absent "$output" 'synthetic-test-marker'; }
cleaned() { [ -z "$(ls -A "$scratch/tmp")" ]; }
# Synthetic schemas exercise the published shape with deliberately synthetic bounds.
cat > "$scratch/input-schema" <<'SCHEMA'
{"type":"object","properties":{"name":{"type":"string","minLength":1,"maxLength":222},"mime_type":{"type":"string","minLength":1,"maxLength":99},"upload_reference":{"type":"string","format":"uuid"},"content_base64":{"type":"string","maxLength":4096}},"required":["name","mime_type"],"additionalProperties":false}
SCHEMA
cat > "$scratch/result-schema" <<'SCHEMA'
{"anyOf":[{"type":"object","properties":{"ok":{"type":"boolean","const":true},"upload_reference":{"type":"string","format":"uuid"},"upload_endpoint":{"type":"string","const":"/api/v1/documents/upload"},"expires_at":{"type":"string","format":"date-time"},"instructions":{"type":"string"}},"required":["ok","upload_reference","upload_endpoint","expires_at","instructions"],"additionalProperties":false},{"type":"object","properties":{"ok":{"type":"boolean","const":true},"job_id":{"type":"string","format":"uuid"},"document_id":{"type":"string","format":"uuid"}},"required":["ok","job_id","document_id"],"additionalProperties":false}]}
SCHEMA
case "$COMPANION_TEST_HOST_OS" in
  MINGW*|MSYS*) original="$scratch/Synthetic original.txt"; expected_name='Synthetic original.txt' ;;
  *) original="$scratch/Synthetic \"quoted\" original.txt"; expected_name='Synthetic "quoted" original.txt' ;;
esac
printf 'SYNTHETIC original bytes\000\377\r\n' > "$original"
upload() { bash scripts/upload.sh "$original"; }
output=$(upload 2>&1); rc=$?
check 'helper confirms saved document only after get_document' is "$rc" 0
check 'helper reports queued before confirmation' has "$output" 'QUEUED:'
check 'helper reads back saved identity' has "$output" 'CONFIRMED: get_document verified'
check 'helper keeps metadata and instructions private' private
check 'helper sends exact binary original through base64' is "$(awk -v mode=string-at-path -v target_path=/content_base64 -f scripts/json.awk "$scratch/byte-request")" "$(base64 < "$original" | tr -d '\r\n')"
check 'helper escapes file metadata as JSON' awk -f scripts/json.awk "$scratch/byte-request"
check 'helper calls byte transfer exactly once' is "$(wc -l < "$scratch/byte-calls" | tr -d ' ')" 1
check 'helper cleans private payloads and receipts' cleaned
cp "$original" "$scratch/known-file.pdf"
output=$(TEST_FILE_MODE=known bash scripts/upload.sh "$scratch/known-file.pdf" 2>&1); rc=$?
check 'known MIME from system-reader stub uploads successfully' is "$rc" 0
check 'known MIME from reader reaches REST' is "$(awk -v mode=string-at-path -v target_path=/mime_type -f scripts/json.awk "$scratch/byte-request")" application/pdf
check 'real filename and extension reach REST' is "$(awk -v mode=string-at-path -v target_path=/name -f scripts/json.awk "$scratch/byte-request")" known-file.pdf
for mode in failed empty unusable; do
  output=$(TEST_FILE_MODE=$mode upload 2>&1); rc=$?
  check "$mode MIME reader falls back without blocking upload" is "$rc" 0
  check "$mode MIME reader sends octet-stream" is "$(awk -v mode=string-at-path -v target_path=/mime_type -f scripts/json.awk "$scratch/byte-request")" application/octet-stream
  check "$mode MIME reader keeps its raw output private" private
done
# Exercise an actually absent command with a small PATH of shell wrappers.
# Wrapping the real test tools avoids copying or symlinking MSYS executables.
missing_file_bin="$scratch/missing-file-bin"
mkdir -p "$missing_file_bin"
for tool in bash dirname awk base64 tr wc tail sed mktemp rm curl cat grep cp sleep; do
  resolved=$(command -v "$tool") || exit 1
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$resolved" > "$missing_file_bin/$tool"
  chmod +x "$missing_file_bin/$tool"
done
output=$(PATH="$missing_file_bin" /bin/sh -c 'command -v file'); rc=$?
check 'missing-file fixture has no file command' is "$rc" 1
output=$(PATH="$missing_file_bin" bash scripts/upload.sh "$original" 2>&1); rc=$?
check 'missing MIME reader does not block upload' is "$rc" 0
check 'missing MIME reader sends octet-stream' is "$(awk -v mode=string-at-path -v target_path=/mime_type -f scripts/json.awk "$scratch/byte-request")" application/octet-stream
check 'missing MIME reader keeps the real filename' is "$(awk -v mode=string-at-path -v target_path=/name -f scripts/json.awk "$scratch/byte-request")" "$expected_name"
for mode in format byte-format; do
  rm -f "$scratch/upload-calls" "$scratch/byte-calls" "$scratch/document-calls"
  output=$(TEST_UPLOAD_MODE=$mode upload 2>&1); rc=$?
  check "$mode refusal fails visibly" is "$rc" 2
  check "$mode refusal explains unsupported type" has "$output" 'This file type is not supported for upload'
  check "$mode refusal says not to retry" has "$output" 'do not retry'
  check "$mode refusal keeps raw service response private" private
  check "$mode refusal performs no document polling" test ! -e "$scratch/document-calls"
  case "$mode" in
    format)
      check 'reservation format refusal is never retried' is "$(wc -l < "$scratch/upload-calls" | tr -d ' ')" 1
      check 'reservation format refusal sends no bytes' test ! -e "$scratch/byte-calls" ;;
    byte-format)
      check 'byte format refusal is never retried' is "$(wc -l < "$scratch/upload-calls" | tr -d ' ')" 2
      check 'byte format refusal transfers only once' is "$(wc -l < "$scratch/byte-calls" | tr -d ' ')" 1 ;;
  esac
done
for mode in lost refused server redirect malformed duplicate reflected pending read-lost wrong-document bad-document processing-failed; do
  rm -f "$scratch/byte-calls" "$scratch/document-calls" "$scratch/sleep-calls"
  output=$(TEST_UPLOAD_MODE=$mode upload 2>&1); rc=$?
  case "$mode" in refused|processing-failed) expected=2 ;; pending) expected=4 ;; *) expected=3 ;; esac
  check "upload $mode exit status" is "$rc" "$expected"
  check "upload $mode key and raw replies stay private" private
  check "upload $mode never retries byte transfer" is "$(wc -l < "$scratch/byte-calls" | tr -d ' ')" 1
  check "upload $mode cleans temporary requests" cleaned
  case "$mode" in processing-failed) check 'saved document processing failure distinguished' has "$output" 'saved but processing failed' ;;
    *) check "upload $mode never claims confirmation" absent "$output" 'CONFIRMED: get_document verified' ;;
  esac
  case "$mode" in
    pending|read-lost)
      check "upload $mode polls a bounded number of times" is "$(wc -l < "$scratch/document-calls" | tr -d ' ')" 4
      check "upload $mode waits briefly between polls" is "$(wc -l < "$scratch/sleep-calls" | tr -d ' ')" 3
      check "upload $mode directs a later MCP readback" has "$output" 'through MCP later'
      check "upload $mode avoids immediate admin handoff" absent "$output" 'platform admin' ;;
  esac
done
rm -f "$scratch/byte-calls" "$scratch/document-calls" "$scratch/sleep-calls"
output=$(TEST_UPLOAD_MODE=delayed upload 2>&1); rc=$?
check 'worker-created document appears on a later poll' is "$rc" 0
check 'delayed document readback confirmed' has "$output" 'CONFIRMED: get_document verified'
check 'delayed document readback uses three reads' is "$(wc -l < "$scratch/document-calls" | tr -d ' ')" 3
check 'delayed readback does not re-upload bytes' is "$(wc -l < "$scratch/byte-calls" | tr -d ' ')" 1
rm -f "$scratch/byte-calls"
output=$(TEST_UPLOAD_MODE=reserve-lost upload 2>&1); rc=$?
check 'lost reservation has no document outcome to reconcile' is "$rc" 3
check 'lost reservation may be reserved again' has "$output" 'Reservations expire; reserve again.'
check 'lost reservation sends no bytes' test ! -e "$scratch/byte-calls"
case "$COMPANION_TEST_HOST_OS" in
  MINGW*|MSYS*)
    mkdir -p "$scratch/windows folder"
    cp "$original" "$scratch/windows folder/consent form.pdf"
    windows_original=$("$COMPANION_TEST_CYGPATH" -w "$scratch/windows folder/consent form.pdf") ;;
  *)
    windows_original="$scratch/C:\Users\SYNTHETIC\Patients\SYNTHETIC Folder\consent form.pdf"
    cp "$original" "$windows_original" ;;
esac
output=$(bash scripts/upload.sh "$windows_original" 2>&1); rc=$?
check 'Windows path default name upload succeeds' is "$rc" 0
check 'Windows default Library name excludes backslash directories' is "$(awk -v mode=string-at-path -v target_path=/name -f scripts/json.awk "$scratch/byte-request")" 'consent form.pdf'
# Time the actual helper, including metadata validation and streaming encoding.
# The fake transport and awk wrapper keep bytes out of awk for both sizes.
cp "$scratch/input-schema" "$scratch/normal-schema"
sed 's/4096/20971520/' "$scratch/normal-schema" > "$scratch/input-schema"
for size in 1 10; do
  dd if=/dev/zero of="$scratch/performance-original.txt" bs=1048576 count="$size" 2>/dev/null
  bash -c 'TIMEFORMAT="real %3R
user %3U
sys %3S"; time bash "$@"' bash scripts/upload.sh "$scratch/performance-original.txt" > "$scratch/performance-output" 2> "$scratch/performance-time"; rc=$?
  elapsed=$(awk '$1=="real" {print $2}' "$scratch/performance-time")
  cpu_user=$(awk '$1=="user" {print $2}' "$scratch/performance-time")
  cpu_sys=$(awk '$1=="sys" {print $2}' "$scratch/performance-time")
  printf 'TIMING %s MiB: real=%ss user=%ss sys=%ss awk=%s\n' "$size" "$elapsed" "$cpu_user" "$cpu_sys" "$COMPANION_TEST_AWK"
  check "$size MiB synthetic file encodes and validates successfully" is "$rc" 0
  case "$COMPANION_TEST_HOST_OS" in
    Darwin) check "$size MiB helper completes under three seconds" awk -v seconds="$elapsed" 'BEGIN {exit !(seconds!="" && seconds+0<3)}' ;;
    *) printf 'NOT RUN strict macOS timing assertion on %s; synthetic encoding still checked.\n' "$COMPANION_TEST_HOST_OS" ;;
  esac
done
cp "$scratch/normal-schema" "$scratch/input-schema"
rm -f "$scratch/byte-calls"
output=$(TEST_UPLOAD_MODE=destination upload 2>&1); rc=$?
check 'reservation cannot redirect the helper' is "$rc" 3
check 'off-host reservation sends no bytes' test ! -e "$scratch/byte-calls"
check 'off-host reservation stays private' private
# A changed live bound must alter admission, without changing helper code.
sed 's/4096/1/' "$scratch/input-schema" > "$scratch/tiny-schema"
mv "$scratch/tiny-schema" "$scratch/input-schema"
output=$(upload 2>&1); rc=$?
check 'helper follows fetched schema bounds' is "$rc" 2
check 'schema refusal sends no bytes' test ! -e "$scratch/byte-calls"
rm -f "$scratch/calls"
doctor() { bash "$kit/scripts/doctor.sh"; }
output=$(unset NURTURE_API_KEY; doctor)
check 'doctor missing key never calls transport' test ! -e "$scratch/calls"
check 'doctor missing key visible' has "$output" 'MISSING NURTURE_API_KEY:'
check 'doctor missing helper header is visible' has "$output" 'header helper: stdout is not a JSON object containing Authorization'
output=$(doctor)
check 'doctor configured helper passes with synthetic key' has "$output" 'header helper: OK'
check 'doctor version displayed' has "$output" 'OK Claude Code: 2.1.296'
check 'doctor uses tools/list only' is "$(cat "$scratch/request")" '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
check 'doctor does not treat discovery as access proof' has "$output" 'this does not verify key access'
check 'doctor identity stays unverified' has "$output" 'UNKNOWN Identity:'
check 'doctor reports every command' is "$(printf '%s\n' "$output" | grep -c '^COMMAND /')" "$(find .claude/skills -name SKILL.md | wc -l | tr -d ' ')"
check 'doctor reports unknown command access' has "$output" 'COMMAND /file-document: unknown'
check 'doctor keeps synthetic tool body private' absent "$output" 'synthetic_capability'
check 'authorization uses stdin and no curl environment key' is "$(cat "$scratch/header")" matched
check 'key absent from doctor output' private
check 'doctor temporary request cleaned' cleaned
output=$(TEST_MODE=refused doctor)
check 'new service error wording printed directly' has "$output" 'Synthetic discovery refusal.'
check 'refused discovery distinguished' has "$output" 'COMMAND /file-document: not allowed for this key'
output=$(TEST_MODE=rpc doctor)
check 'RPC error wording printed directly' has "$output" 'Synthetic RPC refusal.'
output=$(TEST_MODE=embedded doctor)
check 'bridge error wording printed directly' has "$output" 'Synthetic bridge refusal.'
output=$(TEST_MODE=offline doctor)
check 'offline command status' has "$output" 'COMMAND /calendar: offline'
for mode in malformed duplicate wrongid wrongtype pointer; do
  output=$(TEST_MODE=$mode doctor)
  check "$mode discovery remains unknown" has "$output" 'reply unverified'
done
output=$(TEST_MODE=reflect doctor)
check 'reflected marker suppressed' private
output=$(TEST_MODE=control doctor)
check 'unsafe terminal escapes suppressed' absent "$output" 'Synthetic'
output=$(TEST_MODE=newline doctor)
check 'safe newline normalised without copied matching' has "$output" 'Synthetic first line. Synthetic second line.'
output=$(TEST_MODE=partial doctor)
check 'incomplete discovery distinguished' has "$output" 'live schemas received (partial)'
output=$(TEST_OS=MINGW64_NT-10.0 doctor)
check 'Git Bash OS recognised' has "$output" 'OK OS: Windows Git Bash'
check 'doctor cmd helper passes' has "$output" 'header helper (cmd.exe): OK'
check 'doctor PowerShell helper passes' has "$output" 'header helper (PowerShell): OK'
check 'doctor batch file holds only echo off and the exact configured command' is "$(cat "$scratch/cmd-contract")" matched
check 'doctor PowerShell encoded command decodes to the exact configured command' is "$(cat "$scratch/powershell-contract")" matched
batch_dir=$(dirname "$(cat "$scratch/batch-path")")
check 'doctor removes the successful batch file and directory' test ! -e "$batch_dir"
check 'doctor Windows checks keep synthetic key private' private
for mode in fail malformed empty array duplicate utf16; do
  output=$(TEST_HELPER_MODE=$mode doctor)
  check "doctor $mode helper never passes" absent "$output" 'header helper: OK'
  check "doctor $mode helper gives a safe reason" has "$output" 'header helper:'
  check "doctor $mode helper output stays private" private
done
output=$(TEST_OS=MINGW64_NT-10.0 TEST_CMD_MODE=fail TEST_POWERSHELL_MODE=fail doctor)
check 'doctor cmd failure has a safe reason' has "$output" 'header helper (cmd.exe): command failed'
check 'doctor PowerShell failure has a safe reason' has "$output" 'header helper (PowerShell): command failed'
check 'doctor failed Windows checks keep output private' private
batch_dir=$(dirname "$(cat "$scratch/batch-path")")
check 'doctor removes the failed batch file and directory' test ! -e "$batch_dir"
output=$(TEST_OS=MINGW64_NT-10.0 TEST_CYGPATH_MODE=fail doctor)
check 'doctor path conversion failure has a safe reason' has "$output" 'header helper (cmd.exe): could not convert the batch file path to Windows form'
check 'doctor path conversion stderr stays private' private
batch_dir=$(dirname "$(cat "$scratch/batch-path")")
check 'doctor removes batch directory after path conversion failure' test ! -e "$batch_dir"
output=$(TEST_OS=MINGW64_NT-10.0 TEST_ICONV_MODE=fail doctor)
check 'doctor encoding failure has a safe reason' has "$output" 'header helper (PowerShell): could not encode the PowerShell command'
check 'doctor encoding stderr stays private' private
# Change the fixture config to prove doctor does not keep a second command.
printf '%s\n' '{"mcpServers":{"nurture":{"headersHelper":"exit 7 # %"}}}' > "$kit/.mcp.json"
rm "$scratch/cmd-contract"
output=$(TEST_OS=MINGW64_NT-10.0 doctor)
check 'doctor refuses percent expansion in batch commands' has "$output" 'header helper (cmd.exe): helper command contains %; batch check refused'
check 'doctor never runs cmd for a percent command' test ! -e "$scratch/cmd-contract"
printf '%s\n' '{"mcpServers":{"nurture":{"headersHelper":"exit 7"}}}' > "$kit/.mcp.json"
output=$(doctor)
check 'doctor executes command read from changed config' has "$output" 'header helper: command failed'
printf '{synthetic-malformed}\n' > "$kit/.mcp.json"
output=$(doctor)
check 'doctor malformed config fails safely' has "$output" 'header helper: cannot read the command from .mcp.json'
check 'doctor failure cleanup' cleaned
unset NURTURE_API_KEY
printf 'RESULT %s passed, %s failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
