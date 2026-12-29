import 'package:bookmark_xporter/widgets/placeholder_panel.dart';
import 'package:material_ui/material_ui.dart';

class FilesScreen extends StatelessWidget {
  const FilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPanel(
      title: 'Files',
      message: 'Completed exports will appear here.',
    );
  }
}
