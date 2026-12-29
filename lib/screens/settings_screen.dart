import 'package:bookmark_xporter/widgets/placeholder_panel.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPanel(
      title: 'Settings',
      message:
          'Add your X OAuth 2.0 Client ID here after the export flow lands.',
    );
  }
}
