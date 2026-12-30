/// Узел дерева интерфейса — упрощённая копия узла Flutter Semantics.
///
/// Не зависит от Flutter, поэтому сопоставление деревьев тестируется на чистом Dart.
class UiNode {
  const UiNode({
    required this.id,
    this.label = '',
    this.canTap = false,
    this.children = const [],
  });

  final int id;

  /// Подпись, которую озвучила бы программа чтения с экрана.
  final String label;
  final bool canTap;
  final List<UiNode> children;

  /// Первая строка подписи — для коротких голосовых ответов.
  String get title => label.split('\n').first.trim();
}

/// Доступ к дереву текущего экрана.
abstract class UiTreeController {
  /// Читает дерево и передаёт его в [body]; узел, который вернул [body], нажимается.
  /// Возвращает `false`, если дерево экрана недоступно.
  Future<bool> tapWhere(UiNode? Function(UiNode root) body);
}
