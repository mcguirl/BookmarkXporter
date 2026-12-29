import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:bookmark_xporter/auth/sign_in_service.dart';
import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/export/export_history.dart';
import 'package:bookmark_xporter/export/export_service.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:bookmark_xporter/settings/settings_store.dart';
import 'package:flutter/widgets.dart';

class AppDependencies {
  AppDependencies({
    required this.tokenStore,
    required this.settingsStore,
    required this.oauthClient,
    required this.signInService,
    required this.exportService,
    required this.history,
  });

  factory AppDependencies.production() {
    final tokenStore = SecureTokenStore();
    final settingsStore = PrefsSettingsStore();
    final oauthClient = OAuthClient();
    return AppDependencies(
      tokenStore: tokenStore,
      settingsStore: settingsStore,
      oauthClient: oauthClient,
      signInService: SignInService(
        tokenStore: tokenStore,
        oauthClient: oauthClient,
      ),
      exportService: ExportService(
        tokenStore: tokenStore,
        settingsStore: settingsStore,
        oauthClient: oauthClient,
      ),
      history: PrefsExportHistory(),
    );
  }

  factory AppDependencies.memory({
    TokenStore? tokenStore,
    SettingsStore? settingsStore,
    SignInService? signInService,
    ExportService? exportService,
    ExportHistory? history,
  }) {
    final tokens = tokenStore ?? MemoryTokenStore();
    final settings = settingsStore ?? MemorySettingsStore();
    final oauth = OAuthClient();
    return AppDependencies(
      tokenStore: tokens,
      settingsStore: settings,
      oauthClient: oauth,
      signInService:
          signInService ??
          SignInService(tokenStore: tokens, oauthClient: oauth),
      exportService:
          exportService ??
          ExportService(
            tokenStore: tokens,
            settingsStore: settings,
            oauthClient: oauth,
          ),
      history: history ?? MemoryExportHistory(),
    );
  }

  final TokenStore tokenStore;
  final SettingsStore settingsStore;
  final OAuthClient oauthClient;
  final SignInService signInService;
  final ExportService exportService;
  final ExportHistory history;
}

class AppController extends ChangeNotifier {
  AppController(this.dependencies);

  final AppDependencies dependencies;
  List<XAccount> accounts = const [];
  XAccount? selectedAccount;
  bool loading = true;

  Future<void> load() async {
    accounts = await dependencies.tokenStore.listAccounts();
    selectedAccount ??= accounts.isEmpty ? null : accounts.first;
    loading = false;
    notifyListeners();
  }

  Future<void> refreshAccounts() async {
    accounts = await dependencies.tokenStore.listAccounts();
    if (selectedAccount != null) {
      final selectedId = selectedAccount!.id;
      selectedAccount = accounts.cast<XAccount?>().firstWhere(
        (account) => account?.id == selectedId,
        orElse: () => accounts.isEmpty ? null : accounts.first,
      );
    } else if (accounts.isNotEmpty) {
      selectedAccount = accounts.first;
    }
    notifyListeners();
  }

  void selectAccount(XAccount account) {
    selectedAccount = account;
    notifyListeners();
  }

  Future<void> removeAccount(XAccount account) async {
    await dependencies.tokenStore.delete(account.id);
    if (selectedAccount?.id == account.id) {
      selectedAccount = null;
    }
    await refreshAccounts();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing');
    return scope!.notifier!;
  }
}
