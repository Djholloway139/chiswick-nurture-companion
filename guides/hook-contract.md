# Locally verified hook contract

No network was used for this round. The hook fields and output behaviour were checked in the local official documentation snapshot at ../r2-work/sources/hooks.md and the installed Claude Code bundle at /Users/dh/.local/share/claude/versions/2.1.296.

The snapshot documents common session_id input at line 752, command onFailure at line 456, UserPromptSubmit exit-code blocking at lines 1013-1036, and UserPromptSubmit stdin at lines 1528-1545. SessionStart cannot block. UserPromptSubmit exit 2 blocks the prompt and displays stderr. onFailure: block also blocks when a synchronous command cannot start, crashes or times out. The snapshot states that field requires Claude Code 2.1.295 or later.

The local bundle confirms:
- the common hook input schema includes session_id as a string;
- the command-hook schema includes type, command, shell, timeout and onFailure;
- the onFailure enum is continue or block and its description includes prompt blocking;
- the UserPromptSubmit handler has a blocking-message path.

These are the only hook contract features used. No unsupported decision field was added. The committed prompt hook runs the guard and daily check in one command so the check cannot run before readiness passes. Do not split them into independent hooks.

State is atomic and stored under .git/companion-startup/, keyed by a validated session ID. When no ID is supplied, a per-start slot is overwritten before work begins. Pending or absent state blocks after a timeout. Only startup mode writes last-startup.state. A new conversation ID on resume, clear or compact may initialise from a ready latest startup, then run the fetch-only resume check. Any other latest outcome creates a failed state for the new ID; a restart outcome retains the restart message. Existing failed, pending or restart states remain blocked. Restart Claude Code after an applied update; clearing the conversation alone cannot clear that requirement. Codex aliases are optional for Claude; the Codex launcher enforces its own link requirement.

The contract and shell behaviour are checked locally. Actual enforcement in the signed-in person's desktop app remains unverified. The doctor reports versions diagnostically and adds no minimum-version refusal. The named hook feature requires a client that supports onFailure:block; verify the actual block on the signed-in person's machine and explain any missing feature.

References: [Claude hooks](https://code.claude.com/docs/en/hooks) and [Claude settings](https://code.claude.com/docs/en/settings-reference). These URLs were not fetched during this round.

Upload contract reconciliation, 15 December 2026: the supplied T2 source publishes upload-document and upload-document-result through the existing /api/v1/docs/schemas route. The helper reads these live schemas, reserves and sends local bytes only to the fixed /api/v1/documents/upload destination, validates receipts and reads get_document metadata. No product schema or numeric product bound is copied into this kit. Source publication was checked; live deployment and real-client uploads remain unverified.
