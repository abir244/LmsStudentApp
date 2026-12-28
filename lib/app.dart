import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/routing/app_router.dart';
import 'core/sync/sync_view_model.dart';
import 'core/theme/app_theme.dart';

class LmsStudentApp extends ConsumerStatefulWidget {
  const LmsStudentApp({super.key});

  @override
  ConsumerState<LmsStudentApp> createState() => _LmsStudentAppState();
}

class _LmsStudentAppState extends ConsumerState<LmsStudentApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(syncViewModelProvider.notifier).syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'LMS Student',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
