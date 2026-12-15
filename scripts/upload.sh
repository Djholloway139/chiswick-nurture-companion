#!/usr/bin/env bash
# Local bytes stay inside this helper and the fixed REST transport.
set +x
set -o pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd -P) || exit 1
. "$root/scripts/transport.sh"

stop() { printf '%s\n' "$1" >&2; exit "${2:-1}"; }
[ "$#" -eq 1 ] || stop 'Usage: bash scripts/upload.sh LOCAL_FILE. Apply AGENTS.md confirmation rules.'
[ -f "$1" ] && [ -r "$1" ] || stop 'FAILED: The selected original cannot be read; no upload attempted.'
original=$1
default_name=${original//\\//}
default_name=${default_name##*/}
UPLOAD_MIME=application/octet-stream
if detected_mime=$(file --mime-type -b -- "$original" 2>/dev/null); then
  detected_mime=${detected_mime%$'\r'}
  if [[ "$detected_mime" =~ ^[a-zA-Z0-9][a-zA-Z0-9.+_-]*/[a-zA-Z0-9][a-zA-Z0-9.+_-]*$ ]]; then
    UPLOAD_MIME=$detected_mime
  fi
fi
export UPLOAD_MIME UPLOAD_NAME=$default_name UPLOAD_REFERENCE=''
transport_key_ok || stop 'UNAVAILABLE: Key missing or unsafe; use the private key box.'
command -v curl >/dev/null 2>&1 && command -v base64 >/dev/null 2>&1 || stop 'UNAVAILABLE: Standard shell tools missing; ask IT.'
work=$(mktemp -d "${TMPDIR:-/tmp}/nurture-upload.XXXXXX") || stop 'UNAVAILABLE: Could not prepare a private request.'
trap 'rm -rf -- "$work"' EXIT
trap 'exit 3' HUP INT TERM

# Replies and payloads never go to stdout, a log, or a model argument.
request() {
  local status
  transport_request "$1" "${3:-}" > "$work/reply"; status=$?
  code=$(tail -n 1 "$work/reply")
  sed '$d' "$work/reply" > "$2"
  [ "$status" -eq 0 ]
}
validate() { LC_ALL=C awk -v mode=schema-validate -v schema_file="$2" -f "$root/scripts/json.awk" "$1" >/dev/null 2>&1; }
field() { LC_ALL=C awk -v mode=string-at-path -v target_path="/$2" -f "$root/scripts/json.awk" "$1" 2>/dev/null; }
safe_id() {
  [[ "$1" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] || return 1
  case "$1" in *"$NURTURE_API_KEY"*) return 1 ;; esac
}

request upload-schema "$work/input-schema" && [ "$code" = 200 ] || stop 'UNAVAILABLE: Published upload request schema could not be read; no upload attempted.'
request upload-result-schema "$work/result-schema" && [ "$code" = 200 ] || stop 'UNAVAILABLE: Published upload receipt schema could not be read; no upload attempted.'
awk -v mode=upload-body -f "$root/scripts/json.awk" </dev/null > "$work/reserve" 2>/dev/null || stop 'FAILED: File metadata could not be encoded; no upload attempted.'
validate "$work/reserve" "$work/input-schema" || stop 'FAILED: File metadata does not match the published request schema; no upload attempted.'
max_length=$(LC_ALL=C awk -v mode=number-at-path -v target_path=/properties/content_base64/maxLength -f "$root/scripts/json.awk" "$work/input-schema" 2>/dev/null) || stop 'UNAVAILABLE: Published byte-length constraint could not be read; no upload attempted.'
[[ "$max_length" =~ ^[0-9]+$ ]] || stop 'UNAVAILABLE: Published byte-length constraint is invalid; no upload attempted.'
request upload "$work/reservation" "$work/reserve" || stop 'UNCONFIRMED: Reservation response was lost. No bytes were sent and no document was created. Reservations expire; reserve again.' 3
case "$code" in
  200) ;;
  415) stop 'FAILED: This file type is not supported for upload. No bytes sent; do not retry.' 2 ;;
  400|401|403|404|409|413|429) stop 'FAILED: The service refused the reservation. No bytes sent; check before retrying.' 2 ;;
  *) stop 'UNCONFIRMED: Reservation was not confirmed. No bytes were sent and no document was created. Reservations expire; reserve again.' 3 ;;
esac
validate "$work/reservation" "$work/result-schema" || stop 'UNCONFIRMED: Reservation receipt is malformed. Check before retrying.' 3
endpoint=$(field "$work/reservation" upload_endpoint) || stop 'UNCONFIRMED: Reservation receipt has no upload destination. Check before retrying.' 3
[ "$endpoint" = /api/v1/documents/upload ] || stop 'UNCONFIRMED: Reservation destination differs from the fixed published route. No bytes sent.' 3
UPLOAD_REFERENCE=$(field "$work/reservation" upload_reference) || stop 'UNCONFIRMED: Reservation reference missing. No bytes sent.' 3
safe_id "$UPLOAD_REFERENCE" || stop 'UNCONFIRMED: Reservation reference is unsafe. No bytes sent.' 3
export UPLOAD_REFERENCE
printf 'RESERVED: upload_reference=%s\n' "$UPLOAD_REFERENCE"
LC_ALL=C awk -v mode=upload-body -f "$root/scripts/json.awk" </dev/null > "$work/metadata" 2>/dev/null || stop 'FAILED: File metadata could not be encoded. No bytes sent.' 2
validate "$work/metadata" "$work/input-schema" || stop 'FAILED: File metadata does not match the published schema. No bytes sent.' 2
LC_ALL=C awk -v mode=upload-body -v prefix=1 -f "$root/scripts/json.awk" </dev/null > "$work/bytes" 2>/dev/null || stop 'FAILED: Upload envelope could not be encoded. No bytes sent.' 2
prefix_length=$(wc -c < "$work/bytes")
{ base64 < "$original"; } 2>/dev/null | tr -d '\r\n' >> "$work/bytes" || stop 'FAILED: Could not read and encode the selected original. No bytes sent.' 2
body_length=$(wc -c < "$work/bytes")
encoded_length=$((body_length - prefix_length))
[ "$encoded_length" -le "$max_length" ] || stop 'FAILED: Encoded file exceeds the published byte-length constraint. No bytes sent.' 2
printf '"}' >> "$work/bytes"
request upload "$work/receipt" "$work/bytes" || stop 'UNCONFIRMED: Byte transfer response was lost. Check this upload reference before any retry.' 3
case "$code" in
  200|202) ;;
  415) stop 'FAILED: This file type is not supported for upload; do not retry.' 2 ;;
  400|401|403|404|409|413|429) stop 'FAILED: The service refused this upload. Check the saved result and reservation before retrying.' 2 ;;
  *) stop 'UNCONFIRMED: Transfer response did not establish an outcome. Check before retrying.' 3 ;;
esac
validate "$work/receipt" "$work/result-schema" || stop 'UNCONFIRMED: Upload receipt is malformed. Check this upload reference before any retry.' 3
document_id=$(field "$work/receipt" document_id) && job_id=$(field "$work/receipt" job_id) || stop 'UNCONFIRMED: Upload receipt does not identify a queued document. Check before retrying.' 3
safe_id "$document_id" && safe_id "$job_id" || stop 'UNCONFIRMED: Upload receipt identities are unsafe. Check before retrying.' 3
printf 'QUEUED: document_id=%s job_id=%s; saved document not yet confirmed.\n' "$document_id" "$job_id"
readback=unavailable
for attempt in 1 2 3 4; do
  if request document "$work/document" "$document_id"; then
    case "$code" in
      200)
        saved_id=$(field "$work/document" id) && [ "$saved_id" = "$document_id" ] || stop 'UNCONFIRMED: get_document returned an invalid or different identity. Re-check this document_id through MCP later; do not upload again.' 3
        readback=confirmed; break ;;
      404) readback=pending ;;
      *) readback=unavailable ;;
    esac
  else readback=unavailable
  fi
  [ "$attempt" -eq 4 ] || sleep 1
done
if [ "$readback" = pending ]; then
  stop 'QUEUED: Upload job accepted, but the document is not yet filed. Re-check get_document with this document_id through MCP later; do not upload again.' 4
elif [ "$readback" != confirmed ]; then
  stop 'UNCONFIRMED: Upload job accepted, but saved-document readback is unavailable. Re-check get_document with this document_id through MCP later; do not upload again.' 3
fi
printf 'CONFIRMED: get_document verified saved document_id=%s.\n' "$document_id"
processing=$(field "$work/document" ingestion_status) || processing=''
case "$processing" in
  failed) printf 'FAILED: The document is saved but processing failed; ask a platform admin to check the job_id. Do not upload again.\n'; exit 2 ;;
  *) printf 'Processing and filing are separate results; confirm them through get_document and the filing workflow.\n' ;;
esac
