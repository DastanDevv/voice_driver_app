import 'dart:math' as math;

import '../semantic/semantic_node.dart';
import 'ui_node.dart';

enum UiMatchStatus { found, ambiguous, notFound }

class UiMatchCandidate {
  const UiMatchCandidate(this.node, this.score);

  final UiNode node;

  /// Вычисленная оценка совпадения, 0..1.
  final double score;
}

class UiMatchResult {
  const UiMatchResult(this.status, this.candidates);

  final UiMatchStatus status;

  /// Кандидаты по убыванию оценки.
  final List<UiMatchCandidate> candidates;

  UiMatchCandidate? get best => candidates.isEmpty ? null : candidates.first;
}

/// Сопоставляет дерево команды с деревом интерфейса.
///
/// Из дерева команды берутся цель (OBJECT → VALUE) и необязательная область
/// (MODIFIER → VALUE). Цель сравнивается с подписью нажимаемого узла, область —
/// с подписями его предков: так различаются одинаковые кнопки в разных карточках.
class UiTreeMatcher {
  const UiTreeMatcher({
    this.minScore = 0.6,
    this.ambiguityMargin = 0.05,
  });

  /// Минимальная оценка, при которой узел считается подходящим.
  final double minScore;

  /// Если второй кандидат отстаёт меньше чем на это значение — выбор неоднозначен.
  final double ambiguityMargin;

  static const double _coverageWeight = 0.7;
  static const double _targetWeight = 0.6;
  static const double _minTokenSimilarity = 0.6;

  static const Set<String> _stopWords = {
    'на', 'в', 'у', 'и', 'с', 'к', 'по', 'для', 'кнопку', 'кнопка',
  };

  static final RegExp _nonWord = RegExp(r'[^a-zа-я0-9]+');

  UiMatchResult match(SemanticTree command, UiNode ui) {
    final target = _tokens(_fieldValue(command.root, 'ui_target') ?? '');
    final scope = _tokens(_fieldValue(command.root, 'ui_scope') ?? '');
    if (target.isEmpty) {
      return const UiMatchResult(UiMatchStatus.notFound, []);
    }

    final candidates = <UiMatchCandidate>[];

    void visit(UiNode node, double ancestorScope) {
      if (node.canTap && node.label.isNotEmpty) {
        final label = _tokens(node.label);
        var score = _coverageWeight * _coverage(target, label) +
            (1 - _coverageWeight) * _coverage(label, target);
        if (scope.isNotEmpty) {
          score = ancestorScope < minScore
              ? 0
              : _targetWeight * score + (1 - _targetWeight) * ancestorScope;
        }
        if (score >= minScore) candidates.add(UiMatchCandidate(node, score));
      }
      final nextScope = scope.isEmpty
          ? 0.0
          : math.max(ancestorScope, _coverage(scope, _tokens(node.label)));
      for (final child in node.children) {
        visit(child, nextScope);
      }
    }

    visit(ui, 0);
    candidates.sort((a, b) => b.score.compareTo(a.score));

    if (candidates.isEmpty) {
      return const UiMatchResult(UiMatchStatus.notFound, []);
    }
    final ambiguous = candidates.length > 1 &&
        candidates[0].score - candidates[1].score < ambiguityMargin;
    return UiMatchResult(
      ambiguous ? UiMatchStatus.ambiguous : UiMatchStatus.found,
      candidates,
    );
  }

  static String? _fieldValue(SemanticNode node, String field) {
    if (node.payload['field'] == field) return node.value;
    for (final child in node.children) {
      final value = _fieldValue(child, field);
      if (value != null) return value;
    }
    return null;
  }

  static List<String> _tokens(String text) {
    final all = text
        .toLowerCase()
        .replaceAll('ё', 'е')
        .split(_nonWord)
        .where((t) => t.isNotEmpty)
        .toList();
    final significant = all.where((t) => !_stopWords.contains(t)).toList();
    return significant.isEmpty ? all : significant;
  }

  /// Средняя похожесть слов [from] на лучшие пары из [to].
  static double _coverage(List<String> from, List<String> to) {
    if (from.isEmpty || to.isEmpty) return 0;
    var sum = 0.0;
    for (final a in from) {
      var best = 0.0;
      for (final b in to) {
        best = math.max(best, _tokenSimilarity(a, b));
      }
      sum += best;
    }
    return sum / from.length;
  }

  /// Доля общего начала слов: терпима к русским окончаниям («историю» — «история»).
  static double _tokenSimilarity(String a, String b) {
    if (a == b) return 1;
    final shortest = math.min(a.length, b.length);
    var prefix = 0;
    while (prefix < shortest && a[prefix] == b[prefix]) {
      prefix++;
    }
    final similarity = prefix / math.max(a.length, b.length);
    return similarity >= _minTokenSimilarity ? similarity : 0;
  }
}
