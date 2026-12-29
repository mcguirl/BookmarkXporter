import 'dart:io';

import 'package:path/path.dart' as p;

class ExportFileSet {
  const ExportFileSet({
    required this.jsonPath,
    required this.csvPath,
    required this.htmlPath,
  });

  final String jsonPath;
  final String csvPath;
  final String htmlPath;
}

ExportFileSet nextExportFiles({
  required String directory,
  required String handle,
  required DateTime date,
}) {
  final day =
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  var suffix = '';
  var n = 2;
  while (true) {
    final base = '$handle-bookmarks-$day$suffix';
    final jsonPath = p.join(directory, '$base.json');
    final csvPath = p.join(directory, '$base.csv');
    final htmlPath = p.join(directory, '$base.html');
    if (!File(jsonPath).existsSync() &&
        !File(csvPath).existsSync() &&
        !File(htmlPath).existsSync()) {
      return ExportFileSet(
        jsonPath: jsonPath,
        csvPath: csvPath,
        htmlPath: htmlPath,
      );
    }
    suffix = '-$n';
    n += 1;
  }
}
