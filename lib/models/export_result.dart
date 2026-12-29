class ExportResult {
  const ExportResult({
    required this.accountUsername,
    required this.directory,
    required this.jsonPath,
    required this.csvPath,
    required this.htmlPath,
    required this.postCount,
    required this.warnings,
    required this.partial,
    required this.exportedAt,
  });

  final String accountUsername;
  final String directory;
  final String jsonPath;
  final String csvPath;
  final String htmlPath;
  final int postCount;
  final List<String> warnings;
  final bool partial;
  final DateTime exportedAt;
}
