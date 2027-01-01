import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_classes/core/network/network_listener_service.dart';
import 'package:my_classes/core/services/isar_service.dart';
import 'package:my_classes/core/services/supbase_service.dart';
import 'package:my_classes/core/services/custom_bloc_observer.dart';
import 'package:my_classes/features/splash/presentation/splash_view.dart';
import 'package:my_classes/generated/l10n.dart';
import 'core/helpers/on_generate_routes.dart';
import 'core/services/get_it_service.dart';
import 'core/services/class_reminder_service.dart';
import 'core/theme/app_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = CustomBlocObserver();
  runApp(const _AppBootstrap());
}

class _AppBootstrap extends StatefulWidget {
  const _AppBootstrap();

  @override
  State<_AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<_AppBootstrap> {
  bool _isReady = false;
  bool _isInitializing = false;
  Object? _initializationError;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    if (_isInitializing) return;
    setState(() {
      _isInitializing = true;
      _initializationError = null;
    });

    final isarService = IsarService();
    try {
      await Future.wait<void>([SupabaseService.init(), isarService.init()]);
      log('Supabase initialized');
      await setupGetIt(isarService: isarService);
      getIt<NetworkListenerService>().startListening();

      if (!mounted) return;
      setState(() => _isReady = true);
      unawaited(_startClassReminders());
    } catch (error, stackTrace) {
      log('App initialization failed', error: error, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _initializationError = error);
      }
    } finally {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isReady) return const MyClasses();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: _initializationError == null
              ? const CircularProgressIndicator(color: AppColors.primaryColor)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('تعذر تجهيز التطبيق'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _isInitializing ? null : _initialize,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

Future<void> _startClassReminders() async {
  final reminderService = getIt<ClassReminderService>();
  try {
    await reminderService.start();
    const showTestNotification = bool.fromEnvironment(
      'TEST_LOCAL_NOTIFICATION',
    );
    if (kDebugMode && showTestNotification) {
      await reminderService.showTestNotification();
    }
  } catch (error, stackTrace) {
    log(
      'Class reminder service initialization failed',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

class MyClasses extends StatelessWidget {
  const MyClasses({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        fontFamily: 'Cairo',
        // brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryColor),
        scaffoldBackgroundColor: Colors.white,
      ),
      // themeMode: ThemeMode.light,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: const Locale('ar'),
      onGenerateRoute: onGenerateRoutes,
      initialRoute: SplashView.routeName,
    );
  }
}
