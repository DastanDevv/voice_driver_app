import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../semantic/semantic_command_runner.dart';

/// Пишет каждую выполненную команду строкой в CSV — данные для эксперимента.
///
/// Формат рассчитан на русский Excel: UTF-8 с BOM, разделитель `;`,
/// десятичная запятая. Файл остаётся на устройстве.
class ExperimentLogger {
  ExperimentLogger(this._resolveFile);

  final Future<File> Function() _resolveFile;

  /// Записи идут строго по очереди, чтобы строки не перемешались.
  Future<void> _queue = Future<void>.value();

  static const List<String> columns = [
    'time',
    'phrase',
    'intent',
    'entities',
    'status',
    'element',
    'score',
    'second_score',
    'candidates',
    'parse_ms',
    'read_ui_ms',
    'match_ms',
    'execute_ms',
    // Заполняются вручную при разметке.
    'expected',
    'correct',
  ];

  /// Ошибка записи не должна ломать выполнение команды.
  Future<void> log(RunOutcome outcome) {
    final line = _line(_row(outcome, DateTime.now()));
    return _queue = _queue.then((_) => _append(line)).catchError(
      (Object e) => debugPrint('[Experiment] write failed: $e'),
    );
  }

  Future<void> _append(String line) async {
    final file = await _resolveFile();
    final isNew = !await file.exists() || await file.length() == 0;
    await file.writeAsString(
      isNew ? '\uFEFF${_line(columns)}$line' : line,
      mode: FileMode.append,
      flush: true,
    );
    if (isNew) debugPrint('[Experiment] file: ${file.path}');
  }

  static List<Object?> _row(RunOutcome o, DateTime time) {
    final data = o.execution.data;
    return [
      time.toIso8601String(),
      o.rawText,
      o.command.intentCode,
      jsonEncode(o.command.entities),
      data['status'],
      data['element'],
      data['score'],
      data['second_score'],
      data['candidates'],
      _ms(o.parseTime),
      _ms(data['read_time']),
      _ms(data['match_time']),
      _ms(o.executeTime),
      null,
      null,
    ];
  }

  static double? _ms(Object? d) =>
      d is Duration ? d.inMicroseconds / 1000 : null;

  static String _line(List<Object?> cells) => '${cells.map(_cell).join(';')}\r\n';

  static String _cell(Object? value) {
    if (value == null) return '';
    if (value is double) return value.toStringAsFixed(3).replaceAll('.', ',');
    final s = '$value';
    return s.contains(RegExp('[;"\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }
}
