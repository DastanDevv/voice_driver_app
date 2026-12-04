# Flutter risk checklist

- setState called after await without checking `mounted`
- Future not awaited and not wrapped in unawaited()
- print() left in code (use debugPrint or a logger)
- Hardcoded strings or colors instead of theme/l10n
- Missing dispose() for controllers, streams, timers
- New logic without a test
