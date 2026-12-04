---
name: flutter-review
description: Reviews uncommitted Flutter/Dart changes before commit and reports risks. Use when the user asks what changed, wants a diff review, a pre-commit check, or says "проверь изменения" / "ревью перед коммитом" / "посмотри diff".
---

## Current changes

!`git diff HEAD`

## Instructions

Review the diff above. Do NOT edit any files.
Use the risk checklist in [checklist.md](checklist.md).

Answer in Russian, in exactly this format:

## Что изменилось

(2-3 bullets)

## Риски

(file:line, problem, fix; or "не найдено")

## Вердикт

(OK to commit / fix first)

If the diff is empty, say there are no uncommitted changes.
