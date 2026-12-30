import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// На Android — внешняя папка приложения: её можно забрать через `adb pull`.
Future<File> resolveExperimentFile() async {
  final external = Platform.isAndroid ? await getExternalStorageDirectory() : null;
  final dir = external ?? await getApplicationDocumentsDirectory();
  return File('${dir.path}/experiments.csv');
}
