import 'package:bookmark_xporter/screens/home_shell.dart';
import 'package:material_ui/material_ui.dart';

class BookmarkXporterApp extends StatelessWidget {
  const BookmarkXporterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BookmarkXporter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D9BF0)),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}
