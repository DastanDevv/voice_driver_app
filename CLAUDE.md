# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**Всегда общайся с пользователем на русском языке.**

## Проект

Магистерский проект (КГТУ, программная инженерия): Flutter-приложение «Smart Task Assistant» —
Разработка мобильного приложения архитектуры голосового управления интерфейсом (Voice-Driven UI) на основе анализа семантического дерева с помощью мобильных технологий.
Результат: приложение, научная статья, магистерская диссертация.
Интерфейс, голосовые команды, комментарии и названия тестов — на **русском**; новые строки
интерфейса и NLP-словарь тоже добавлять на русском.

## Commands

```bash
flutter pub get
flutter run
flutter analyze                                   # lints: flutter_lints; platform dirs excluded
flutter test                                      # all tests
flutter test test/semantic_tree_test.dart         # single file
flutter test --plain-name "создай задачу"         # single test by name substring
```

## Architecture

### Voice command pipeline (`lib/core/`)

```
STT → CommandSplitter → RussianNlpEngine → ContextManager → SemanticTreeBuilder → CommandExecutor → TTS
```

- `SemanticCommandRunner` (`core/semantic/semantic_command_runner.dart`) is the glue: `run(text)` splits a compound phrase into segments and runs each through parse → context → tree → execute, returning one `RunOutcome` per segment. `parseTree(text)` builds the tree without executing (used by NLP Lab) — note it still mutates `ContextManager` state.
- `RussianNlpEngine` (rule-based, no ML) produces a flat `SemanticCommand { intentCode, entities, confidence }`. Intent codes are plain **strings**; the `VoiceIntentType` enum in `features/tasks/domain` is legacy.
- `confidence` is computed, not hardcoded: for parsed commands it is the share of phrase words the parser understood (`_coverage`; extend `_knownTokenRe` when adding vocabulary), for `ui_tap` it is the tree match score.
- `ContextManager` merges fragmentary follow-ups (e.g. "только важные" parsed as `unknown` + entities) into the previous intent. Incoming `create_task`/`complete_task` are never merged; `complete_task` resets context, while `create_task` still becomes the new context (so a fragment right after it merges into `create_task`).
- `SemanticTreeBuilder` builds the hierarchical `ROOT → ACTION → OBJECT → MODIFIERS → VALUE` tree (`SemanticNode`/`SemanticTree`) — it's for visualization/history, the executor works off the flat `SemanticCommand`.
- `CommandExecutor` switches on `intentCode` and calls `TaskCubit`. UI-level intents (`navigate`, `theme_toggle`) are **not** executed there — it returns `ExecutionResult.data`, and `HomeShell` performs the navigation/theme change.
- `ui_tap` («нажми X [у задачи Y]») is the only intent driven by the tree itself: `UiTreeMatcher` (`core/ui_tree`, pure Dart) scores the command `SemanticTree` against the on-screen `UiNode` tree, and `FlutterUiTreeController` reads Flutter Semantics and performs the tap. Icon-only controls need a tooltip or semantics label to be reachable by voice.
- `ExperimentLogger` (`core/experiment`) appends every `RunOutcome` to `experiments.csv` on the device (via `SemanticCommandRunner.onOutcome`) — data for the research article. Changing `columns` requires starting a new file.
- `PipelineEventBus` (`core/pipeline`) emits a `PipelineStage` event at each step; the Architecture page subscribes to animate the live graph. Add an `emit` when adding a pipeline stage.
- `VoiceCommandCoordinator` (`core/voice`) owns mic handling (push-to-talk and wake-word loop "Привет, ассистент…"), runs the pipeline, and speaks the response via `VoiceService` (`VoiceServiceImpl` wraps speech_to_text + flutter_tts; `VoiceFeedback` builds response text).

Adding a new intent typically touches: `RussianNlpEngine` (detection), `CommandExecutor` (execution), `SemanticTreeBuilder` (tree labels), possibly `HomeShell` (UI-side effects) and `VoiceFeedback` (spoken reply).

### App wiring

`app.dart` manually constructs all singletons (no DI container). It also seeds demo tasks on first launch.

### Features (`lib/features/`)

Clean-architecture-ish folders (`data/ domain/ presentation/{cubit,pages,widgets}`), state via BLoC **Cubits**. `HomeShell` is the root navigation shell. UI strings are centralized in `AppStrings` (`shared/strings/app_strings.dart`); typography uses `google_fonts` (Inter) via `shared/theme/app_theme.dart`.

### Persistence

Hive CE without type adapters: boxes store plain `Map`s (entities have `toJson`/`fromJson`-style mapping). Box names live in `HiveBoxes` (`core/storage/hive_storage.dart`); `HiveStorage.ensureInitialized()` runs in `main()` before `runApp`.

### Tests

Tests are pure Dart logic tests (no Hive, no platform channels): they use `InMemoryTaskRepository` (`features/tasks/data/task_repository_impl.dart`) with a real `TaskCubit` + `CommandExecutor`/`RussianNlpEngine`. Keep core pipeline code free of Flutter-plugin dependencies so it stays testable this way. Widget tests that pump the app are deliberately avoided: the UI has infinite animations that hang the test runner (see `test/widget_test.dart`), so UI is verified manually via `flutter run`.
