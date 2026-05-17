import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/presentation/app_shell.dart';
import '../features/home/presentation/section_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoute.today.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          for (final route in AppRoute.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: route.path,
                  pageBuilder: (context, state) {
                    return NoTransitionPage<void>(
                      child: SectionPage(section: route.section),
                    );
                  },
                ),
              ],
            ),
        ],
      ),
    ],
  );
});

enum AppRoute {
  today('/', AppSection.today),
  prayer('/prayer', AppSection.prayer),
  amal('/amal', AppSection.amal),
  dhikr('/dhikr', AppSection.dhikr),
  reading('/reading', AppSection.reading),
  dua('/dua', AppSection.dua),
  reflection('/reflection', AppSection.reflection),
  stats('/stats', AppSection.stats),
  reports('/reports', AppSection.reports),
  settings('/settings', AppSection.settings),
  reminders('/reminders', AppSection.reminders),
  routines('/routines', AppSection.routines);

  const AppRoute(this.path, this.section);

  final String path;
  final AppSection section;
}
