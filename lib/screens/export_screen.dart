import 'package:bookmark_xporter/widgets/placeholder_panel.dart';
import 'package:material_ui/material_ui.dart';

class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPanel(
      title: 'Export',
      message: 'Export bookmarks as JSON, CSV, and HTML. Export is not implemented yet.',
    );
  }
}
