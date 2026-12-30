import 'package:flutter_test/flutter_test.dart';
import 'package:voice_driver_mobile/core/nlp/russian_nlp_engine.dart';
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
        children: [UiNode(id: 1, label: 'Добавить задачу', canTap: true)],
      ),
    );
    return true;
  }
}

void main() {
  final engine = RussianNlpEngine();

  group('создание без слова «задача»', () {
    const phrases = {
      'напомни купить хлеб': 'купить хлеб',
      'напомни мне позвонить маме завтра': 'позвонить маме',
      'запиши сдать отчёт': 'сдать отчет',
      'добавь купить молоко': 'купить молоко',
      'напомни через два часа выключить духовку': 'выключить духовку',
    };
    phrases.forEach((phrase, title) {
      test(phrase, () {
        final c = engine.parse(phrase);
        expect(c.intentCode, 'create_task');
        expect(c.entities['title'], title);
      });
    });
  });

  group('статус не попадает в название', () {
    const phrases = {
      'отметь задачу купить хлеб выполненной': 'купить хлеб',
      'отметь купить хлеб как выполненную': 'купить хлеб',
      'отметь задачу готовить ужин как готовую': 'готовить ужин',
      'выполни последнюю задачу': null,
      'отметь выполненной': null,
    };
    phrases.forEach((phrase, query) {
      test(phrase, () {
        final c = engine.parse(phrase);
        expect(c.intentCode, 'complete_task');
        expect(c.entities['title_query'], query);
      });
    });
  });

  group('уверенность вычисляется', () {
    test('понятная фраза — 1, лишние слова снижают', () {
      expect(engine.parse('открой аналитику').confidence, 1);
      expect(engine.parse('открой пожалуйста аналитику').confidence, 1);
      expect(engine.parse('открой быстренько вон ту аналитику').confidence, 0.4);
      expect(engine.parse('абракадабра').confidence, 0);
    });

    test('у нажатия — оценка совпадения деревьев', () async {
      final runner = SemanticCommandRunner(
        executor: CommandExecutor(
          TaskCubit(InMemoryTaskRepository()),
          uiTree: _FakeUiTree(),
        ),
      );
      final found = (await runner.run('нажми добавить')).single;
      expect(found.command.confidence, closeTo(0.85, 0.001));
      expect(found.tree.confidence, found.command.confidence);
      final missing = (await runner.run('нажми телепорт')).single;
      expect(missing.command.confidence, 0);
    });
  });

  test('«выполни» не снимает отметку с готовой задачи', () async {
    final cubit = TaskCubit(InMemoryTaskRepository());
    await cubit.addTask('первая');
    await cubit.addTask('вторая');
    final runner = SemanticCommandRunner(executor: CommandExecutor(cubit));
    for (var i = 0; i < 3; i++) {
      await runner.run('выполни');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(cubit.state.tasks.every((t) => t.isCompleted), isTrue);
  });
}
