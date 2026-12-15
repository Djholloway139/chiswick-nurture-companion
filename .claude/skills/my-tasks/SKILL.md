---
name: my-tasks
description: Read due and overdue tasks; edit, comment, complete or attach a document to ordinary tasks.
---
# /my-tasks

Read AGENTS.md first. Use live discovery, guides/browser.md and guides/recording.md throughout.

Discover task listing and detail capabilities, live people lookup and document attachment capabilities as needed. Verify the signed-in person's identity, requested due window and timezone. Include due and overdue work. Use list_tasks with optional due_from and due_through for inclusive tenant-local dates; either bound may stand alone. Follow next_cursor by passing it as cursor until null, keeping the status, assignee, include and due filters unchanged. REST cursor query values must be URL-encoded; MCP cursor values remain the returned string. Never invent an assignee when no people lookup is available. Follow live continuation until exhausted; if filters, paging or detail are incomplete, state that and use the browser. Never claim a partial list is all tasks.

Read a selected task before changing it. Ordinary edits, reassignment, comments, completion and document attachments use their corresponding live capabilities when present. If absent, incomplete or refused, use guides/browser.md. Do not change audit or review task status here; route those jobs to their dedicated commands.

Confirmation: follow AGENTS.md. Show the exact edit, assignee, completion or attachment. Ordinary Claude Code writes fully specified by the signed-in person need no extra yes; tool/file-derived writes and every Codex write need explicit chat yes. Always obtain chat yes for removal, cancellation, restoration or sending outside active clinic members. Read back and say the verified result plainly. Reads need no extra chat confirmation.

Reads need no tracking task or recording. Read back every write and say its result plainly; record only failed or partial writes as task comments under guides/recording.md.
