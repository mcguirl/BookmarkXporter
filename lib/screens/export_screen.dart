import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/models/export_result.dart';
import 'package:material_ui/material_ui.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String _progress = '';
  String? _error;
  ExportResult? _result;
  bool _busy = false;

  Future<void> _export() async {
    final controller = AppScope.of(context);
    final account = controller.selectedAccount;
    if (account == null) {
      setState(() => _error = 'Connect an account first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
      _progress = 'Starting export…';
    });
    try {
      final result = await controller.dependencies.exportService.exportAccount(
        account,
        onProgress: (message) {
          if (mounted) {
            setState(() => _progress = message);
          }
        },
      );
      await controller.dependencies.history.add(result);
      setState(() {
        _result = result;
        _progress = result.partial ? 'Partial export saved.' : 'Export saved.';
      });
    } on Exception catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final account = controller.selectedAccount;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            Text('Export', style: textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(
              account == null
                  ? 'Select an account on the Accounts screen.'
                  : 'Export bookmarks for @${account.username}.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || account == null ? null : _export,
              child: Text(_busy ? 'Exporting…' : 'Start export'),
            ),
            if (_progress.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_progress),
            ],
            if (_error != null) ...[const SizedBox(height: 12), Text(_error!)],
            if (_result != null) ...[
              const SizedBox(height: 16),
              Text('${_result!.postCount} posts written.'),
              Text(_result!.jsonPath),
              Text(_result!.csvPath),
              Text(_result!.htmlPath),
              if (_result!.partial) const Text('This export is partial.'),
              for (final warning in _result!.warnings) Text(warning),
            ],
          ],
        ),
      ),
    );
  }
}
