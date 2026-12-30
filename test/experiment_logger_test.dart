import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_driver_mobile/core/experiment/experiment_logger.dart';
import 'package:voice_driver_mobile/core/semantic/command_executor.dart';
import 'package:voice_driver_mobile/core/semantic/semantic_command_runner.dart';
import 'package:voice_driver_mobile/core/ui_tree/ui_node.dart';
import 'package:voice_driver_mobile/features/tasks/data/task_repository_impl.dart';
import 'package:voice_driver_mobile/features/tasks/presentation/cubit/task_cubit.dart';

class _FakeUiTree implements UiTreeController {
  @override
  Future<bool> tapWhere(UiNode? Function(UiNode root) body) async {
    body(
      const UiNode(
        id: 0,
        children: [UiNode(id: 1, label: 'Добавить; "задачу"', canTap: true)],
      ),
    );
    return true;
  }
}

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('experiment_test');
    file = File('${dir.path}/experiments.csv');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  SemanticCommandRunner runner(ExperimentLogger logger, List<Future<void>> writes) =>
      SemanticCommandRunner(
        executor: CommandExecutor(
          TaskCubit(InMemoryTaskRepository()),
          uiTree: _FakeUiTree(),
        ),
        onOutcome: (o) => writes.add(logger.log(o)),
      );

  test('каждая команда — строка CSV, заголовок один раз', () async {
    final writes = <Future<void>>[];
    await runner(ExperimentLogger(() async => file), writes)
        .run('нажми добавить а потом покажи задачи');
    await Future.wait(writes);
    // Новый запуск приложения дописывает тот же файл.
    writes.clear();
    await runner(ExperimentLogger(() async => file), writes).run('абракадабра');
    await Future.wait(writes);

    final bytes = file.readAsBytesSync();
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);

    final lines = file.readAsStringSync().trim().split('\r\n');
    expect(lines, hasLength(4));
    expect(lines[0], endsWith(ExperimentLogger.columns.join(';')));
    expect(lines[1], contains(';нажми добавить;ui_tap;'));
    expect(lines[1], contains(';found;"Добавить; ""задачу""";0,850;;1;'));
    expect(lines[2], contains(';покажи задачи;show_tasks;'));
    expect(lines[3], contains(';абракадабра;unknown;'));
  });

  test('ошибка записи не ломает команду', () async {
    final writes = <Future<void>>[];
    final logger = ExperimentLogger(() async => throw const FileSystemException());
    final outcomes = await runner(logger, writes).run('покажи задачи');
    await Future.wait(writes);
    expect(outcomes, hasLength(1));
  });
}
