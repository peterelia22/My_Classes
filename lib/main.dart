import 'dart:async';
import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_classes/core/network/network_listener_service.dart';
import 'package:my_classes/core/services/supbase_service.dart';
import 'package:my_classes/core/services/custom_bloc_observer.dart';
import 'package:my_classes/features/splash/presentation/splash_view.dart';
import 'package:my_classes/firebase_options.dart';
import 'package:my_classes/generated/l10n.dart';
import 'core/helpers/on_generate_routes.dart';
import 'core/services/get_it_service.dart';
import 'core/services/class_reminder_service.dart';
import 'core/theme/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SupabaseService.init();
    log('Supabase initialized');
  } on Exception catch (e) {
    log('Error initializing Supabase: ${e.toString()}');
    // TODO
  }
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    log('Firebase initialized');
  } catch (e) {
    log('Error initializing Firebase: ${e.toString()}');
  }
  await setupGetIt();

  getIt<NetworkListenerService>().startListening();

  Bloc.observer = CustomBlocObserver();
  runApp(const MyClasses());
  unawaited(_startClassReminders());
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
