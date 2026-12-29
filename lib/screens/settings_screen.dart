import 'dart:io';

import 'package:bookmark_xporter/app_scope.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _clientId = TextEditingController();
  String? _exportDirectory;
  String? _status;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final settings = AppScope.of(context).dependencies.settingsStore;
    final clientId = await settings.clientId();
    final directory = await settings.exportDirectory();
    if (!mounted) {
      return;
    }
    setState(() {
      if (_clientId.text.isEmpty && clientId != null) {
        _clientId.text = clientId;
      }
      _exportDirectory = directory;
    });
  }

  Future<void> _saveClientId() async {
    await AppScope.of(context).dependencies.settingsStore
        .setClientId(_clientId.text);
    setState(() => _status = 'Client ID saved.');
  }

  Future<void> _pickDirectory() async {
    final uri = await FilePicker.pickDirectory(
      dialogTitle: 'Choose export folder',
    );
    if (uri == null) {
      return;
    }
    final path = uri.toFilePath();
    if (!mounted) {
      return;
    }
    await AppScope.of(context).dependencies.settingsStore
        .setExportDirectory(path);
    setState(() {
      _exportDirectory = path;
      _status = 'Export folder saved.';
    });
  }

  @override
  void dispose() {
    _clientId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            Text('Settings', style: textTheme.headlineMedium),
            const SizedBox(height: 12),
            const Text(
              'Create an X Native App, enable OAuth 2.0, and register '
              'http://127.0.0.1:17823/callback for desktop and '
              'bookmarkexport://callback for iOS. Then paste the OAuth 2.0 Client ID.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _clientId,
              decoration: const InputDecoration(
                labelText: 'X OAuth 2.0 Client ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saveClientId,
              child: const Text('Save Client ID'),
            ),
            if (!Platform.isIOS) ...[
              const SizedBox(height: 24),
              Text(
                _exportDirectory == null
                    ? 'Exports go to the app documents folder until you choose another folder.'
                    : 'Export folder: $_exportDirectory',
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _pickDirectory,
                child: const Text('Choose export folder'),
              ),
            ],
            if (_status != null) ...[
              const SizedBox(height: 12),
              Text(_status!),
            ],
          ],
        ),
      ),
    );
  }
}
