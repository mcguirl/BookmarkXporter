import 'dart:io';

import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/models/export_result.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  late Future<List<ExportResult>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = AppScope.of(context).dependencies.history.list();
  }

  Future<void> _open(ExportResult result) async {
    if (Platform.isIOS) {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(result.jsonPath),
            XFile(result.csvPath),
            XFile(result.htmlPath),
          ],
        ),
      );
      return;
    }
    await launchUrl(Uri.file(result.directory));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Files', style: textTheme.headlineMedium),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<ExportResult>>(
                future: _future,
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <ExportResult>[];
                  if (items.isEmpty) {
                    return const Text('Completed exports will appear here.');
                  }
                  return ListView(
                    children: [
                      for (final item in items)
                        ListTile(
                          title: Text(
                            '@${item.accountUsername} · ${item.postCount} posts',
                          ),
                          subtitle: Text(
                            item.partial
                                ? 'Partial · ${item.exportedAt.toLocal()}'
                                : '${item.exportedAt.toLocal()}',
                          ),
                          trailing: TextButton(
                            onPressed: () => _open(item),
                            child: Text(
                              Platform.isIOS ? 'Share' : 'Open folder',
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
