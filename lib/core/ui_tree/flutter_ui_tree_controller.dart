import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'ui_node.dart';

/// Читает настоящее дерево Flutter Semantics и нажимает его узлы.
///
/// Semantics включается только на время команды, чтобы не нагружать отрисовку.
class FlutterUiTreeController implements UiTreeController {
  const FlutterUiTreeController();

  static const Duration _frameTimeout = Duration(seconds: 1);

  /// Пауза после нажатия: экран успевает смениться до следующей команды.
  static const Duration _settleDelay = Duration(milliseconds: 350);

  @override
  Future<bool> tapWhere(UiNode? Function(UiNode root) body) async {
    final handle = SemanticsBinding.instance.ensureSemantics();
    try {
      // Дерево строится в конце кадра.
      await SchedulerBinding.instance.endOfFrame
          .timeout(_frameTimeout, onTimeout: () {});

      final views = RendererBinding.instance.renderViews;
      final owner = views.isEmpty ? null : views.first.owner?.semanticsOwner;
      final root = owner?.rootSemanticsNode;
      if (owner == null || root == null) return false;

      final node = body(_convert(root));
      if (node != null) {
        debugPrint('[UiTree] tap #${node.id} "${node.title}"');
        owner.performAction(node.id, SemanticsAction.tap);
        await Future<void>.delayed(_settleDelay);
      }
      return true;
    } finally {
      handle.dispose();
    }
  }

  static UiNode _convert(SemanticsNode node) {
    final data = node.getSemanticsData();
    final children = <UiNode>[];
    node.visitChildren((child) {
      if (!child.isMergedIntoParent &&
          !child.isInvisible &&
          !child.getSemanticsData().flagsCollection.isHidden) {
        children.add(_convert(child));
      }
      return true;
    });
    return UiNode(
      id: node.id,
      label: [data.label, data.tooltip]
          .where((s) => s.trim().isNotEmpty)
          .join('\n'),
      canTap: data.hasAction(SemanticsAction.tap),
      children: children,
    );
  }
}
