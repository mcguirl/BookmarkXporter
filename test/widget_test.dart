import 'package:bookmark_xporter/app.dart';
import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/models/token_set.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the four main destinations', (tester) async {
    await tester.pumpWidget(
      BookmarkXporterApp(dependencies: AppDependencies.memory()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accounts'), findsWidgets);
    expect(find.text('Export'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Add account'), findsOneWidget);
  });

  testWidgets('blocks sign-in when Client ID is missing', (tester) async {
    await tester.pumpWidget(
      BookmarkXporterApp(dependencies: AppDependencies.memory()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add account'));
    await tester.pumpAndSettle();

    expect(
      find.text('Add your X Client ID in Settings first.'),
      findsOneWidget,
    );
  });

  testWidgets('lists a saved account and can remove it', (tester) async {
    final tokens = MemoryTokenStore();
    await tokens.save(
      account: const XAccount(id: '1', username: 'matt', name: 'Matt'),
      tokens: const TokenSet(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAtEpochMs: 1,
      ),
    );

    await tester.pumpWidget(
      BookmarkXporterApp(
        dependencies: AppDependencies.memory(tokenStore: tokens),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Matt'), findsOneWidget);
    expect(find.text('@matt'), findsOneWidget);

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Matt'), findsNothing);
    expect(find.text('No accounts connected yet.'), findsOneWidget);
  });

  testWidgets('opens Settings from the navigation bar', (tester) async {
    await tester.pumpWidget(
      BookmarkXporterApp(dependencies: AppDependencies.memory()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('X OAuth 2.0 Client ID'), findsOneWidget);
  });
}
