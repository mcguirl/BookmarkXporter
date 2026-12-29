import 'package:bookmark_xporter/widgets/placeholder_panel.dart';
import 'package:material_ui/material_ui.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPanel(
      title: 'Accounts',
      message:
          'Connect the X accounts you control. Sign-in is not implemented yet.',
    );
  }
}
