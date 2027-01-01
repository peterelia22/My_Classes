import 'package:get_it/get_it.dart';
import 'package:my_classes/core/network/network_info.dart';
import 'package:my_classes/core/services/isar_service.dart';
import 'package:my_classes/core/services/class_reminder_service.dart';
import 'package:my_classes/core/services/supbase_auth_service.dart';
import 'package:my_classes/core/services/supbase_database_service.dart';
import 'package:my_classes/features/auth/login/data/repos/auth_repo_impl.dart';
import 'package:my_classes/features/auth/login/domain/repos/auth_repo.dart';
import 'package:my_classes/features/groups/data/datasources/group_local_datasource.dart';
import 'package:my_classes/features/groups/data/datasources/group_remote_datasource.dart';
import 'package:my_classes/features/groups/data/repos/group_repo_impl.dart';
import 'package:my_classes/features/groups/domain/repos/group_repo.dart';
import 'package:my_classes/core/network/network_listener_service.dart';

import '../../features/payments/data/datasources/payment_local_datasource.dart';
import '../../features/payments/data/datasources/payment_remote_datasource.dart';
import '../../features/payments/data/repos/payment_repo_impl.dart';
import '../../features/payments/domain/repos/payment_repo.dart';
import '../../features/students/data/datasources/student_local_datasource.dart';
import '../../features/students/data/datasources/student_remote_datasource.dart';
import '../../features/students/data/repos/student_repo_impl.dart';
import '../../features/students/domain/repos/student_repo.dart';

final getIt = GetIt.instance;

Future<void> setupGetIt({IsarService? isarService}) async {
  // Services
  final storage = isarService ?? IsarService();
  if (isarService == null) {
    await storage.init();
  }
  getIt.registerSingleton<IsarService>(storage);
  getIt.registerSingleton<ClassReminderService>(
    ClassReminderService(isarService: getIt<IsarService>()),
  );
  getIt.registerSingleton<SupabaseAuthService>(SupabaseAuthService());
  getIt.registerSingleton<SupabaseDatabaseService>(SupabaseDatabaseService());
  getIt.registerSingleton<NetworkInfo>(NetworkInfoImpl());

  // Auth
  getIt.registerSingleton<AuthRepo>(
    AuthRepoImpl(supbaseauthService: getIt<SupabaseAuthService>()),
  );

  // Groups
  getIt.registerSingleton<GroupLocalDatasource>(
    GroupLocalDatasource(isarService: getIt<IsarService>()),
  );
  getIt.registerSingleton<GroupRemoteDatasource>(
    GroupRemoteDatasource(db: getIt<SupabaseDatabaseService>()),
  );
  getIt.registerSingleton<GroupRepo>(
    GroupRepoImpl(
      remote: getIt<GroupRemoteDatasource>(),
      local: getIt<GroupLocalDatasource>(),
      network: getIt<NetworkInfo>(),
    ),
  );

  // Students
  getIt.registerSingleton<StudentLocalDatasource>(
    StudentLocalDatasource(isarService: getIt<IsarService>()),
  );
  getIt.registerSingleton<StudentRemoteDatasource>(
    StudentRemoteDatasource(db: getIt<SupabaseDatabaseService>()),
  );
  getIt.registerSingleton<PaymentLocalDatasource>(
    PaymentLocalDatasource(isarService: getIt<IsarService>()),
  );
  getIt.registerSingleton<StudentRepo>(
    StudentRepoImpl(
      remote: getIt<StudentRemoteDatasource>(),
      local: getIt<StudentLocalDatasource>(),
      paymentLocal: getIt<PaymentLocalDatasource>(),
      network: getIt<NetworkInfo>(),
      groupRepo: getIt<GroupRepo>(),
    ),
  );
  // Payments
  getIt.registerSingleton<PaymentRemoteDatasource>(
    PaymentRemoteDatasource(db: getIt<SupabaseDatabaseService>()),
  );
  getIt.registerSingleton<PaymentRepo>(
    PaymentRepoImpl(
      remote: getIt<PaymentRemoteDatasource>(),
      local: getIt<PaymentLocalDatasource>(),
      network: getIt<NetworkInfo>(),
      studentRepo: getIt<StudentRepo>(),
    ),
  );
  // Network Listener
  getIt.registerSingleton<NetworkListenerService>(
    NetworkListenerService(
      networkInfo: getIt<NetworkInfo>(),
      studentRepo: getIt<StudentRepo>(),
      paymentRepo: getIt<PaymentRepo>(),
    ),
  );
}
