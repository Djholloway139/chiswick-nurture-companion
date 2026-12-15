---
name: calendar
description: Read upcoming tasks and audit dates in a chosen period.
---
# /calendar

Read AGENTS.md first. Use live discovery, guides/browser.md and guides/recording.md throughout.

Agree the date range and timezone. Discover live task-by-date and audit-cycle calendar capabilities. Use list_tasks due_from and due_through for inclusive tenant-local dates, either independently if needed. Pass each next_cursor back as cursor until null with unchanged filters; URL-encode REST cursor values. Read both, follow all live continuation, and distinguish task deadlines from audit dates. If either capability lacks the requested range, filters or continuation, say which result is incomplete.

If absent, incomplete or refused, use guides/browser.md for the corresponding calendar information. Confirmation: reads need no extra chat confirmation. Apply AGENTS.md to date changes: ordinary Claude Code writes fully specified by the signed-in person need no extra yes; tool/file-derived writes and every Codex write need explicit chat yes. Always obtain chat yes for removal, cancellation, restoration or sending outside active clinic members. Never infer a reschedule. Do not change audit status or definitions.

Reads need no tracking task or recording. Read back every write and say its result plainly; record only failed or partial writes as task comments under guides/recording.md.
