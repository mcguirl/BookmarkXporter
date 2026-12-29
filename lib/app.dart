import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/screens/home_shell.dart';
import 'package:material_ui/material_ui.dart';

class BookmarkXporterApp extends StatefulWidget {
  const BookmarkXporterApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  @override
  State<BookmarkXporterApp> createState() => _BookmarkXporterAppState();
}

class _BookmarkXporterAppState extends State<BookmarkXporterApp> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController(
      widget.dependencies ?? AppDependencies.production(),
    );
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: MaterialApp(
        title: 'BookmarkXporter',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D9BF0)),
          useMaterial3: true,
        ),
        home: const HomeShell(),
      ),
    );
  }
}
