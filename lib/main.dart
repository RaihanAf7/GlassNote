import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/motion.dart';
import 'data/auth_service.dart';
import 'data/crypto_service.dart';
import 'data/note.dart';
import 'data/note_repository.dart';
import 'data/security_service.dart';
import 'data/settings_repository.dart';
import 'data/sync_service.dart';
import 'data/widget_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Hive.initFlutter();
  await Hive.openBox<String>(notesBoxName);
  await Hive.openBox<String>(tombstonesBoxName);
  await Hive.openBox(settingsBoxName);
  await CryptoService.instance.init();
  await SecurityService.instance.init();
  await AuthService.init();
  runApp(const ProviderScope(child: GlassNoteApp()));
}

class GlassNoteApp extends ConsumerStatefulWidget {
  const GlassNoteApp({super.key});

  @override
  ConsumerState<GlassNoteApp> createState() => _GlassNoteAppState();
}

class _GlassNoteAppState extends ConsumerState<GlassNoteApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Menyalakan pendengar sinkron (login otomatis memicu sinkron pertama).
    ref.read(syncProvider);
    WidgetService.schedule(ref.read(notesProvider));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Catatan terkunci wajib dibuka ulang setelah aplikasi ke latar belakang.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      SecurityService.instance.lock();
    }
    if (state == AppLifecycleState.resumed) {
      ref.read(syncProvider.notifier).schedule(immediate: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<Note>>(notesProvider, (_, next) {
      WidgetService.schedule(next);
      ref.read(syncProvider.notifier).schedule();
    });
    final s = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'GlassNote',
      debugShowCheckedModeBanner: false,
      themeMode: s.themeMode,
      theme: buildTheme(Brightness.light, s.accent),
      darkTheme: buildTheme(Brightness.dark, s.accent),
      themeAnimationDuration: Motion.theme,
      routerConfig: appRouter,
    );
  }
}
