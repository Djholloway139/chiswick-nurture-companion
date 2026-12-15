# Nurture companion for clinic staff

This kit helps clinic staff work with their own Nurture tasks, documents, reports and audits through Claude Code. Ordinary Claude Code writes fully specified by the signed-in person need no extra chat yes; the confirmation rules in AGENTS.md still apply. Reviewer checklist lines, named-input confirmations, review acceptance and audit closure belong to the named reviewer in the dashboard.

## How to install it

Open a new session in Claude Code, paste this and send it:

> Install https://github.com/Djholloway139/chiswick-nurture-companion into ~/Nurture/chiswick-nurture-companion, then follow the install steps in its README.

## Install steps (for Claude)

Explain each step in one plain sentence, do everything a computer can do, and only stop when they have to click something. Never ask for their key in chat, never read or print it, and never handle passwords. Claude may read files that contain patient details when filing them, but never repeats, quotes or stores those details. If a step fails, say plainly what failed and what to send Dan; do not work around it.

1. **Git.** Run `git --version`. If Git is missing, tell them how to install it (Windows: [Git for Windows](https://git-scm.com/download/win), keeping Git Bash; Mac: run `xcode-select --install` and click Install in the box that appears), then wait.
2. **Folder.** Use `~/Nurture/chiswick-nurture-companion` on Mac and `%USERPROFILE%\Nurture\chiswick-nurture-companion` on Windows. If that is inside OneDrive (the `OneDrive`, `OneDriveConsumer` or `OneDriveCommercial` folders) or on a network drive, use `C:\Nurture\chiswick-nurture-companion` instead. If the folder already exists, do not replace or delete it: stop and tell them to send Dan the full path.
3. **Download.** Create the `Nurture` folder if needed, then run `git clone https://github.com/Djholloway139/chiswick-nurture-companion.git chiswick-nurture-companion` inside it. Change nothing anywhere else.
4. **Key.** Run `bash scripts/save-key.sh` from the downloaded folder. Tell them first: "A small box will pop up. Paste your Nurture key into it and click Save. I can't see what you type." It prints only `SAVED` or `NOT SAVED` with a reason. If they have no key, have them open their own connection-key page in their signed-in dashboard and create their key privately. Use get_tutorial when available; without a key or page discovery, they open the page themselves. If Developers is unavailable, ask a workspace owner to enable the existing setting. Never borrow another person's key or change the signed-in person's role. Set-up will offer the box again later.
5. **Hand over.** If you have a tool that starts a new Claude Code session in another folder, start one in the companion folder with the message **set me up**, and tell the signed-in person to open it, click **Trust** if asked, and pin it. Otherwise give them these steps with the folder's full path filled in:
   1. Click **+ New** in the left sidebar (Ctrl+N on Windows, Cmd+N on Mac).
   2. Under the message box, click the folder control and choose the companion folder (full path).
   3. If Claude asks whether to trust the folder, click **Trust**.
   4. Type **set me up** and send it.
   5. Pin the session: hover over it in the left sidebar, open its menu and choose **Pin**. Use that pinned session whenever you work in Nurture.

Nothing else is needed at install time. Claude in Chrome is only needed when a job falls back to the browser; the companion walks the signed-in person through it then.

## Commands

| Command | Your job |
| --- | --- |
| /setup | Check connection, identity and what works |
| /my-tasks | Due and overdue work; read, edit, comment, complete ordinary tasks |
| /create-task | Create, assign or reassign |
| /split-task | Create replacement tasks, then cancel the original with links |
| /review-meeting-tasks | Approve, edit then approve, or reject meeting proposals |
| /calendar | Task deadlines and audit dates |
| /run-report | Completed, overdue, team figures and weekly summary |
| /find-document | Search, read and download originals |
| /file-document | Upload, type, metadata and replacement |
| /rollback-document | Restore a replaced document through Chrome when offered |
| /complete-audit | Read the pack, prepare answers, attach evidence, return a stage or defer with a reason |
| /evidence-pack | Prepare and download governance or appraisal evidence |
| /nurture-help | What can I do? |

The kit discovers what Nurture offers each time. If a capability is missing or refused, Claude explains the fallback and asks the signed-in person's OK before switching to their Chrome, then follows AGENTS.md for every write. Claude may read documents that contain patient details to file them, but never repeats, quotes or stores those details, and never controls a clinical records system. Safe personal notes go in `my-notes/` and requested downloads in `downloads/`. These folders and the key file `.env` are excluded from Git and updates; they are not encrypted.

Updates apply when a new session starts. If you see **update ready, restart to apply**, finish the current job and start a new session. See [update details](guides/maintenance.md) and [troubleshooting](install/troubleshooting.md). Codex users follow [Codex setup](install/codex.md).

Library uploads use the supplied helper under the AGENTS.md confirmation rules, with bytes going directly to REST. A queued job is not proof of a saved document; get_document readback establishes that result. Missing optional filing suggestions do not block upload or manual filing.

Maintainers run `sh tests/run.sh`, `sh tests/upload.sh`, `sh tests/drift.sh` and `sh tests/doctor-version.sh` before publication. These run offline with synthetic responses and fake transports, without Git writes. `sh tests/doctor-version.sh` is the diagnostic regression check, also wired into the Windows/Mac workflow. The doctor captures the claude --version exit status and reports a failed version read without stopping independent checks. Unreproduced executable and command-shim fallback branches have been removed. Windows launcher discovery awaits real failure output. Real Windows execution and the signed-in person's actual installation remain unverified; no Windows readiness is claimed.
