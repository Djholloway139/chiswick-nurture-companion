# Changes

## 1.2.0

- Detect upload MIME with the system file reader, falling back to application/octet-stream and retaining the real filename and extension. Supported formats remain server-owned; a format refusal stops without retry.

- Stream encoded bytes outside awk, validating the small metadata envelope and the published encoded-length bound.
- Poll for the worker-created document before reporting a queued, not-yet-filed upload; later checks use get_document without uploading again.
- Strip both Windows and Unix directory separators from default Library names.
- Use the signed-in person's own identity, key and role; named reviewers keep confirmations, acceptance and audit closure in the dashboard.
- Remove unreproduced Windows launcher fallback branches; retain only the reproduced exit-status fix.

- Fixed the doctor reporting a numeric version as OK after a failed launcher command. Retain the reported launcher exit status; version checks remain diagnostic. The checks now install real Claude Code on Windows and Mac (npm and native installer) and confirm the version is read.
- The set-up check now shows the installed companion release.

- Restored local-file uploads using live published schemas, the fixed protected REST route, reservation receipts and get_document readback. Queued and unconfirmed outcomes require checking before retry.
- Kept reviewer checklist lines and named-input confirmations human-only, including Chrome, while retaining automatic approved-reference and system-receipt capture.
- Added optional subject and existing topic suggestions from complete live vocabulary and valid team choices, without blocking upload or manual filing when suggestions are unavailable.
- Follow task next_cursor pages with unchanged filters and inclusive tenant-local due bounds; URL-encode REST cursors.
- Guide each person to their own connection key, with private entry and live permission discovery.

- Kept every-write chat confirmation in Codex, protected removal, cancellation, restoration and outside sends, and aligned the remaining command guides.
- Added complete reader continuation, private path handling, hash-prompt explanation and a filing/deletion injection fixture.

- File existing and newly uploaded Library documents from the whole verified local original and complete live guidance, then confirm and read back the saved metadata.
- Read files containing patient details without a preliminary question; never repeat, quote or store those details. Unreadable pages use the dropdowns.
- Confirm writes derived from tool or file text in chat. Ordinary Claude Code writes fully specified by the signed-in person need no extra yes. Browser deletes remain that person's own clicks.
- Keep filing choices after stale refusals and review refreshed metadata and guidance before another save.

## 1.1.2

- Nurture lookups no longer ask for confirmation. At that release, Nurture marked writes for confirmation boxes. This historical behaviour is not a current promise: discover live confirmation rules, apply AGENTS.md and keep confirmations, acceptance and audit closure with the named reviewer in the dashboard.
- Auto mode is available again, so routine steps in this folder stop asking for permission.

## 1.1.1

- Fixed the private key box on Windows. Cancelling the box and a box failure now give different messages, with a safe failure line to send Dan.
- The Nurture connection now uses Git's own shell to find Bash on Windows, without changing Windows settings or PATH.
- The doctor checks the connection's header command without displaying the key. On Windows it also checks Command Prompt and PowerShell.

## 1.1.0

- Install is now one message: paste the repo link and say install. The README holds the steps for Claude.
- Bela pastes his key into a private pop-up box; it is stored in the ignored .env in the companion folder. No shell profile or environment variables.
- The Nurture connection reads the key through a headers helper, so a new session connects without restarting the app.
- Claude in Chrome set-up moved out of install; the companion walks Bela through it the first time a job needs the browser.
- Removed the separate Mac and Windows guides and the install sentence.

## 1.0.0

- Added commands for every agreed job, with a browser fallback for missing capabilities.
- Put Nurture calls on ask while server safeguards are being completed.
- Kept review acceptance and audit closure with Bela.
- Removed copied product instructions, limits and error matches.
- Added safe startup updates, daily checks and shared skills for Claude Code and Codex.
- Blocked prompts after incomplete startup or an update that needs a new session.
- Made Codex link failure a warning for Claude Code and a stop for Codex.
- Clarified desktop browser setup, personal key preparation and local installation folders.
- At that release, removed the copied byte upload adapter while request and receipt schemas were unpublished. The 1.2.0 helper now reads the published schemas; Chrome remains the approved fallback.
- Removed result comments for successful reads and writes; failed or partial writes still get task comments.
