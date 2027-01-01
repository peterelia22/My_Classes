import 'dart:developer';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:my_classes/core/errors/exceptions.dart';
import 'package:my_classes/core/errors/failures.dart';
import 'package:my_classes/core/network/network_info.dart';
import 'package:my_classes/features/payments/data/datasources/payment_local_datasource.dart';
import 'package:my_classes/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:my_classes/features/payments/data/models/payment_isar_model.dart';
import 'package:my_classes/features/payments/data/models/payment_model.dart';
import 'package:my_classes/features/payments/domain/entities/payment_entity.dart';
import 'package:my_classes/features/payments/domain/repos/payment_repo.dart';
import 'package:my_classes/features/students/domain/repos/student_repo.dart';

class PaymentRepoImpl implements PaymentRepo {
  final PaymentRemoteDatasource remote;
  final PaymentLocalDatasource local;
  final NetworkInfo network;
  final StudentRepo studentRepo;
  Future<Either<Failure, void>>? _paymentSync;

  PaymentRepoImpl({
    required this.remote,
    required this.local,
    required this.network,
    required this.studentRepo,
  });

  @override
  Future<Either<Failure, List<PaymentEntity>>> getPaymentsByStudent(
    String studentId,
  ) async {
    try {
      if (await network.isConnected) {
        await syncUnsyncedPayments();
        try {
          final payments = await remote.getPaymentsByStudent(studentId);
          final localPayments = await local.getPaymentsByStudent(studentId);
          if (payments.isEmpty) {
            return Right(localPayments.map((e) => e.toEntity()).toList());
          }

          final paymentsById = <String, PaymentEntity>{
            for (final payment in payments) payment.id: payment,
          };
          for (final payment in localPayments.where(
            (payment) => !payment.isSynced,
          )) {
            paymentsById.putIfAbsent(payment.remoteId, payment.toEntity);
          }

          await local.savePayments(
            payments
                .map((e) => PaymentIsarModel.fromEntity(e, isSynced: true))
                .toList(),
          );
          return Right(paymentsById.values.toList());
        } catch (e, stackTrace) {
          log(
            'Remote payments fetch failed; falling back to Isar',
            error: e,
            stackTrace: stackTrace,
          );
          final localPayments = await local.getPaymentsByStudent(studentId);
          if (localPayments.isNotEmpty) {
            return Right(localPayments.map((e) => e.toEntity()).toList());
          }
          rethrow;
        }
      } else {
        final local_ = await local.getPaymentsByStudent(studentId);
        return Right(local_.map((e) => e.toEntity()).toList());
      }
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(ServerFailure('لا يوجد اتصال بالإنترنت'));
    } catch (e, s) {
      log(
        'PaymentRepoImpl.getPaymentsByStudent failed',
        error: e,
        stackTrace: s,
      );
      return Left(ServerFailure('حدث خطأ أثناء تحميل المدفوعات'));
    }
  }

  @override
  Future<Either<Failure, List<PaymentEntity>>> getAllPayments() async {
    try {
      if (await network.isConnected) {
        await syncUnsyncedPayments();
        try {
          final payments = await remote.getAllPayments();
          final localPayments = await local.getAllPayments();
          if (payments.isEmpty) {
            return Right(localPayments.map((e) => e.toEntity()).toList());
          }

          final paymentsById = <String, PaymentEntity>{
            for (final payment in payments) payment.id: payment,
          };
          for (final payment in localPayments.where(
            (payment) => !payment.isSynced,
          )) {
            paymentsById.putIfAbsent(payment.remoteId, payment.toEntity);
          }

          await local.savePayments(
            payments
                .map((e) => PaymentIsarModel.fromEntity(e, isSynced: true))
                .toList(),
          );
          return Right(paymentsById.values.toList());
        } catch (e, stackTrace) {
          log(
            'Remote payments fetch failed; falling back to Isar',
            error: e,
            stackTrace: stackTrace,
          );
          final localPayments = await local.getAllPayments();
          if (localPayments.isNotEmpty) {
            return Right(localPayments.map((e) => e.toEntity()).toList());
          }
          rethrow;
        }
      } else {
        final local_ = await local.getAllPayments();
        return Right(local_.map((e) => e.toEntity()).toList());
      }
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(ServerFailure('لا يوجد اتصال بالإنترنت'));
    } catch (e, s) {
      log('PaymentRepoImpl.getAllPayments failed', error: e, stackTrace: s);
      return Left(ServerFailure('حدث خطأ أثناء تحميل المدفوعات'));
    }
  }

  @override
  Future<Either<Failure, bool>> addPayment(PaymentEntity payment) async {
    try {
      final isarModel = PaymentIsarModel.fromEntity(payment, isSynced: false);
      await local.savePayment(isarModel);

      if (await network.isConnected) {
        final studentsSynced = await studentRepo.syncUnsyncedStudents();
        if (studentsSynced.isLeft()) return const Right(false);

        try {
          await remote.addPayment(PaymentModel.fromEntity(payment));
          isarModel.isSynced = true;
          await local.savePayment(isarModel);
          return const Right(true);
        } on CustomException catch (e) {
          if (!e.isNetworkError) rethrow;
        } on SocketException {
          // Keep the locally saved payment pending synchronization.
        }
      }
      return const Right(false);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e, s) {
      log('PaymentRepoImpl.addPayment failed', error: e, stackTrace: s);
      return Left(ServerFailure('حدث خطأ أثناء إضافة الدفعة'));
    }
  }

  @override
  Future<Either<Failure, bool>> updatePayment(PaymentEntity payment) async {
    try {
      final isarModel = PaymentIsarModel.fromEntity(payment, isSynced: false);
      await local.savePayment(isarModel);

      if (await network.isConnected) {
        final studentsSynced = await studentRepo.syncUnsyncedStudents();
        if (studentsSynced.isLeft()) return const Right(false);

        try {
          await remote.updatePayment(PaymentModel.fromEntity(payment));
          isarModel.isSynced = true;
          await local.savePayment(isarModel);
          return const Right(true);
        } on CustomException catch (e) {
          if (!e.isNetworkError) rethrow;
        } on SocketException {
          // Keep the locally saved payment pending synchronization.
        }
      }
      return const Right(false);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e, s) {
      log('PaymentRepoImpl.updatePayment failed', error: e, stackTrace: s);
      return Left(ServerFailure('حدث خطأ أثناء تعديل الدفعة'));
    }
  }

  @override
  Future<Either<Failure, void>> deletePayment(String id) async {
    try {
      await local.deletePayment(id);
      if (await network.isConnected) {
        await remote.deletePayment(id);
      }
      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم الحذف محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, s) {
      log('PaymentRepoImpl.deletePayment failed', error: e, stackTrace: s);
      return Left(ServerFailure('حدث خطأ أثناء حذف الدفعة'));
    }
  }

  @override
  Future<Either<Failure, void>> syncUnsyncedPayments() {
    return _paymentSync ??= _performPaymentSync().whenComplete(() {
      _paymentSync = null;
    });
  }

  Future<Either<Failure, void>> _performPaymentSync() async {
    try {
      if (await network.isConnected) {
        final studentsSynced = await studentRepo.syncUnsyncedStudents();
        if (studentsSynced.isLeft()) {
          log('Payment sync skipped because student sync did not complete');
          return Left(ServerFailure('تعذرت مزامنة الطلاب قبل المدفوعات'));
        }

        final unsynced = await local.getUnsyncedPayments();
        if (unsynced.isEmpty) return const Right(null);

        for (final isarModel in unsynced) {
          await remote.addPayment(
            PaymentModel.fromEntity(isarModel.toEntity()),
          );
          isarModel.isSynced = true;
          await local.savePayment(isarModel);
        }
        log('تمت مزامنة المدفوعات بنجاح!');
      }
      return const Right(null);
    } catch (e, s) {
      log('خطأ أثناء مزامنة المدفوعات', error: e, stackTrace: s);
      return Left(ServerFailure('فشلت عملية المزامنة'));
    }
  }
}
