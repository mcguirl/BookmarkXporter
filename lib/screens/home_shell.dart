import 'package:bookmark_xporter/app_scope.dart';
import 'package:bookmark_xporter/screens/accounts_screen.dart';
import 'package:bookmark_xporter/screens/export_screen.dart';
import 'package:bookmark_xporter/screens/files_screen.dart';
import 'package:bookmark_xporter/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void openSettings() => setState(() => _index = 3);

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Accounts',
    ),
    NavigationDestination(
      icon: Icon(Icons.download_outlined),
      selectedIcon: Icon(Icons.download),
      label: 'Export',
    ),
    NavigationDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: 'Files',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final screens = <Widget>[
      AccountsScreen(onExportRequested: () => setState(() => _index = 1)),
      const ExportScreen(),
      const FilesScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (index) => setState(() => _index = index),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final destination in _destinations)
                  NavigationRailDestination(
                    icon: destination.icon,
                    selectedIcon: destination.selectedIcon,
                    label: Text(destination.label),
                  ),
              ],
            ),
          Expanded(child: screens[_index]),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (index) => setState(() => _index = index),
              destinations: _destinations,
            ),
    );
  }
}

void goToSettings(BuildContext context) {
  context.findAncestorStateOfType<_HomeShellState>()?.openSettings();
}

AppController appController(BuildContext context) => AppScope.of(context);
