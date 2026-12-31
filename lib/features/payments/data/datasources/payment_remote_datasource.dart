import 'package:my_classes/core/constants/backend_endpoints.dart';
import 'package:my_classes/core/services/supbase_database_service.dart';
import '../models/payment_model.dart';

class PaymentRemoteDatasource {
  final SupabaseDatabaseService db;
  PaymentRemoteDatasource({required this.db});

  Future<List<PaymentModel>> getPaymentsByStudent(String studentId) async {
    final data = await db.getData(
      path: BackendEndpoints.payments,
      query: {'student_id': studentId},
    );
    return (data as List).map((e) => PaymentModel.fromJson(e)).toList();
  }

  Future<List<PaymentModel>> getAllPayments() async {
    final data = await db.getData(path: BackendEndpoints.payments);
    return (data as List).map((e) => PaymentModel.fromJson(e)).toList();
  }

  Future<void> addPayment(PaymentModel payment) async {
    await db.addData(
      path: BackendEndpoints.payments,
      data: payment.toMap(),
      documentId: payment.id,
    );
  }

  Future<void> updatePayment(PaymentModel payment) async {
    await db.updateData(
      path: BackendEndpoints.payments,
      documentId: payment.id,
      data: payment.toMap(),
    );
  }

  Future<void> deletePayment(String id) async {
    await db.deleteData(path: BackendEndpoints.payments, documentId: id);
  }
}
