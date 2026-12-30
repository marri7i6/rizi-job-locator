import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';
import '../services/storage_service.dart';
import 'jobs_screen.dart';
import 'owner_login_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import 'scholarships_screen.dart';

class HomeShell extends StatefulWidget {
  final StorageService storage;

  const HomeShell({super.key, required this.storage});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.storage,
      builder: (context, _) {
        final eligibleCount = widget.storage.eligibleScholarshipCount;
        final pages = [
          JobsScreen(storage: widget.storage),
          ScholarshipsScreen(
            storage: widget.storage,
            onOpenProfile: () => setState(() => _index = 3),
          ),
          SavedScreen(storage: widget.storage),
          ProfileScreen(storage: widget.storage),
        ];

        final titles = [
          'Rizi Job Locator',
          'Scholarships & Free Schools',
          'Saved & Applied',
          'Profile & Settings',
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(titles[_index]),
            actions: [
              IconButton(
                tooltip: 'Owner Portion',
                icon: const Icon(Icons.admin_panel_settings_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          OwnerLoginScreen(storage: widget.storage),
                    ),
                  );
                },
              ),
            ],
          ),
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: SafeArea(
            top: false,
            child: NavigationBar(
              selectedIndex: _index,
              backgroundColor: Colors.white,
              indicatorColor: AppTheme.primaryNavy.withValues(alpha: 0.14),
              onDestinationSelected: (idx) => setState(() => _index = idx),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.work_outline),
                  selectedIcon: Icon(Icons.work, color: AppTheme.primaryNavy),
                  label: 'Jobs',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: eligibleCount > 0,
                    label: Text('$eligibleCount'),
                    backgroundColor: AppTheme.eligibleGreen,
                    child: const Icon(Icons.school_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: eligibleCount > 0,
                    label: Text('$eligibleCount'),
                    backgroundColor: AppTheme.eligibleGreen,
                    child: const Icon(
                      Icons.school,
                      color: AppTheme.primaryNavy,
                    ),
                  ),
                  label: 'Scholarships',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.bookmark_outline),
                  selectedIcon:
                      Icon(Icons.bookmark, color: AppTheme.primaryNavy),
                  label: 'Saved',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon:
                      Icon(Icons.person, color: AppTheme.primaryNavy),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
