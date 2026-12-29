import 'package:bookmark_xporter/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the four main destinations', (tester) async {
    await tester.pumpWidget(const BookmarkXporterApp());

    expect(find.text('Accounts'), findsWidgets);
    expect(find.text('Export'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(
      find.text(
        'Connect the X accounts you control. Sign-in is not implemented yet.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('opens Settings from the navigation bar', (tester) async {
    await tester.pumpWidget(const BookmarkXporterApp());

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Add your X OAuth 2.0 Client ID here after the export flow lands.',
      ),
      findsOneWidget,
    );
  });
}
