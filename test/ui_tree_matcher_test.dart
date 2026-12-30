import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_driver_mobile/core/semantic/command_executor.dart';
import 'package:voice_driver_mobile/core/semantic/semantic_command_runner.dart';
import 'package:voice_driver_mobile/core/ui_tree/flutter_ui_tree_controller.dart';
import 'package:voice_driver_mobile/core/ui_tree/ui_node.dart';
import 'package:voice_driver_mobile/features/tasks/data/task_repository_impl.dart';
import 'package:voice_driver_mobile/features/tasks/presentation/cubit/task_cubit.dart';

/// Экран задач в миниатюре: две карточки с одинаковой кнопкой «Удалить».
const _screen = UiNode(
  id: 0,
  children: [
    UiNode(id: 1, label: 'История команд', canTap: true),
    UiNode(id: 2, label: 'Важные', canTap: true),
    UiNode(id: 3, label: 'Завтра'),
    UiNode(
      id: 10,
      label: 'Купить продукты\nВажно',
      canTap: true,
      children: [UiNode(id: 11, label: 'Удалить', canTap: true)],
    ),
    UiNode(
      id: 20,
      label: 'Сходить в аптеку',
      canTap: true,
      children: [UiNode(id: 21, label: 'Удалить', canTap: true)],
    ),
    UiNode(id: 4, label: 'Добавить задачу', canTap: true),
    UiNode(id: 5, label: 'Отмена', canTap: true),
  ],
);

class _FakeUiTree implements UiTreeController {
  final List<int> tapped = [];

  @override
  Future<bool> tapWhere(UiNode? Function(UiNode root) body) async {
    final node = body(_screen);
    if (node != null) tapped.add(node.id);
    return true;
  }
}

SemanticCommandRunner _runner(UiTreeController ui) => SemanticCommandRunner(
      executor: CommandExecutor(
        TaskCubit(InMemoryTaskRepository()),
        uiTree: ui,
      ),
    );

void main() {
  group('ui_tap: дерево команды → дерево интерфейса', () {
    const expected = {
      'нажми добавить': 4,
      'Нажми на кнопку добавить задачу': 4,
      'нажми историю': 1,
      'нажми важные': 2,
      'нажми отмена': 5,
      'нажми сходить в аптеку': 20,
      'нажми удалить у задачи купить продукты': 11,
      'нажми удалить у задачи аптека': 21,
    };
    expected.forEach((phrase, id) {
      test('$phrase → #$id', () async {
        final ui = _FakeUiTree();
        await _runner(ui).run(phrase);
        expect(ui.tapped, [id]);
      });
    });

    test('одинаковые кнопки без уточнения не нажимаются', () async {
      final ui = _FakeUiTree();
      final outcome = (await _runner(ui).run('нажми удалить')).single;
      expect(ui.tapped, isEmpty);
      expect(outcome.execution.data['status'], 'ambiguous');
    });

    test('неизвестный элемент и ненажимаемая подпись не находятся', () async {
      final ui = _FakeUiTree();
      for (final phrase in ['нажми телепорт', 'нажми завтра']) {
        final outcome = (await _runner(ui).run(phrase)).single;
        expect(outcome.execution.data['status'], 'notFound');
      }
      expect(ui.tapped, isEmpty);
    });

    test('нажатие не сбивает контекст диалога', () async {
      final runner = _runner(_FakeUiTree());
      await runner.run('покажи задачи');
      await runner.run('нажми историю');
      final outcome = (await runner.run('только важные')).single;
      expect(outcome.command.intentCode, 'show_tasks');
    });
  });

  testWidgets('контроллер нажимает настоящую кнопку Flutter', (tester) async {
    var deleted = '';
    Widget card(String title) => InkWell(
          onTap: () {},
          child: Row(
            children: [
              Text(title),
              IconButton(
                tooltip: 'Удалить',
                icon: const Icon(Icons.delete),
                onPressed: () => deleted = title,
              ),
            ],
          ),
        );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(children: [card('Купить хлеб'), card('Позвонить маме')]),
        ),
      ),
    );

    final run = _runner(const FlutterUiTreeController())
        .run('нажми удалить у задачи позвонить маме');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await run;

    expect(deleted, 'Позвонить маме');
  }, semanticsEnabled: false);
}
