import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:bookmark_xporter/auth/sign_in_service.dart';
import 'package:bookmark_xporter/screens/home_shell.dart';
import 'package:material_ui/material_ui.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, this.onExportRequested});

  final VoidCallback? onExportRequested;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String? _message;
  bool _busy = false;

  Future<void> _addAccount() async {
    final controller = AppScope.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final clientId = await controller.dependencies.settingsStore.clientId();
      await controller.dependencies.signInService.signIn(clientId: clientId);
      await controller.refreshAccounts();
      setState(() => _message = 'Account connected.');
    } on MissingClientIdException {
      setState(() => _message = 'Add your X Client ID in Settings first.');
    } on OAuthCancelledException {
      setState(() => _message = 'Sign-in was cancelled.');
    } on Exception catch (error) {
      setState(() => _message = error.toString());
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Accounts', style: textTheme.headlineMedium),
            const SizedBox(height: 12),
            const Text(
              'Connect the X accounts you control. Tokens stay in the platform secure store.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _addAccount,
              child: Text(_busy ? 'Waiting for X…' : 'Add account'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!),
              if (_message!.contains('Settings'))
                TextButton(
                  onPressed: () => goToSettings(context),
                  child: const Text('Open Settings'),
                ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: controller.accounts.isEmpty
                  ? const Text('No accounts connected yet.')
                  : ListView(
                      children: [
                        for (final account in controller.accounts)
                          ListTile(
                            title: Text(account.name),
                            subtitle: Text(
                              account.needsSignIn
                                  ? '@${account.username} · sign in again'
                                  : '@${account.username}',
                            ),
                            trailing: Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    controller.selectAccount(account);
                                    widget.onExportRequested?.call();
                                  },
                                  child: const Text('Export'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      controller.removeAccount(account),
                                  child: const Text('Remove'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
