import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/glass/glass_background.dart';
import '../core/glass/glass_fab.dart';
import '../core/glass/glass_tab_bar.dart';
import '../core/motion.dart';
import '../data/note.dart';
import '../features/account/account_page.dart';
import '../features/library/all_notes_page.dart';
import '../features/library/archive_page.dart';
import '../features/library/trash_page.dart';
import '../features/notes/new_note_sheet.dart';
import '../features/notes/note_editor_page.dart';
import '../features/notes/notes_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/theme_page.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Masuk dari kanan (geser 36 px plus memudar), keluar arah sebaliknya.
CustomTransitionPage<void> _slidePage(BuildContext context, GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Motion.d(context, Motion.editorIn),
    reverseTransitionDuration: Motion.d(context, Motion.editorOut),
    transitionsBuilder: (context, animation, secondary, child) {
      final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) => Opacity(
          opacity: a.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset((1 - a.value) * Motion.editorSlide, 0),
            child: child,
          ),
        ),
      );
    },
  );
}

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', builder: (_, __) => const NotesPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/cari', builder: (_, __) => const SearchPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/akun', builder: (_, __) => const AccountPage()),
        ]),
      ],
    ),
    GoRoute(
      path: '/editor/:id',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => _slidePage(
        context,
        state,
        NoteEditorPage(
          noteId: state.pathParameters['id']!,
          initialType: state.uri.queryParameters['type'] == 'akun'
              ? NoteType.akun
              : NoteType.biasa,
        ),
      ),
    ),
    GoRoute(
      path: '/semua',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (c, s) => _slidePage(c, s, const AllNotesPage()),
    ),
    GoRoute(
      path: '/arsip',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (c, s) => _slidePage(c, s, const ArchivePage()),
    ),
    GoRoute(
      path: '/tema',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (c, s) => _slidePage(c, s, const ThemePage()),
    ),
    GoRoute(
      path: '/pengaturan',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (c, s) => _slidePage(c, s, const SettingsPage()),
    ),
    GoRoute(
      path: '/tong-sampah',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (c, s) => _slidePage(c, s, const TrashPage()),
    ),
  ],
);

/// Kerangka: latar, halaman aktif, tab bar kaca melayang, dan FAB.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: GlassBackground()),
          Positioned.fill(child: shell),
          Positioned(
            right: 20,
            bottom: bottom + 92,
            child: GlassFab(
              visible: shell.currentIndex == 0,
              onTap: () => showNewNoteSheet(context),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: bottom + 12,
            child: GlassTabBar(
              currentIndex: shell.currentIndex,
              onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
            ),
          ),
        ],
      ),
    );
  }
}
