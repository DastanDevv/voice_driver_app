---
name: flutter-review
description: Reviews uncommitted Flutter/Dart changes for bugs, state-management mistakes and missing tests. Use when the user asks what changed, wants a review before commit, or says "проверь изменения" / "ревью перед коммитом".
---

## Current changes

!`git diff HEAD`

## Instructions

Review the diff above as a Flutter reviewer:
1. Summarize what changed in 2-3 bullets.
2. Flag risks: missing null checks, setState after dispose, unawaited futures, hardcoded strings or colors, missing tests.
3. Do NOT edit any files. Only report.
If the diff is empty, say there are no uncommitted changes.
Answer in Russian.