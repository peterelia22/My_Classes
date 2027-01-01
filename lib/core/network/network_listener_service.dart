import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:my_classes/core/network/network_info.dart';

import '../../features/payments/domain/repos/payment_repo.dart';
import '../../features/students/domain/repos/student_repo.dart';

class NetworkListenerService {
  final NetworkInfo networkInfo;
  final StudentRepo studentRepo;
  final PaymentRepo paymentRepo;
  bool _isSyncing = false;

  NetworkListenerService({
    required this.networkInfo,
    required this.studentRepo,
    required this.paymentRepo,
  });

  void startListening() {
    Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) async {
      if (results.isNotEmpty && !results.contains(ConnectivityResult.none)) {
        if (_isSyncing) return;
        _isSyncing = true;
        try {
          if (!await networkInfo.isConnected) return;
          final studentsSynced = await studentRepo.syncUnsyncedStudents();
          if (studentsSynced.isLeft()) return;
          await paymentRepo.syncUnsyncedPayments();
        } finally {
          _isSyncing = false;
        }
      }
    });
  }
}
