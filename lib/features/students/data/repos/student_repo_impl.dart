import 'dart:developer';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:my_classes/core/errors/exceptions.dart';
import 'package:my_classes/core/errors/failures.dart';
import 'package:my_classes/core/network/network_info.dart';
import 'package:my_classes/features/payments/data/datasources/payment_local_datasource.dart';
import 'package:my_classes/features/students/data/datasources/student_local_datasource.dart';
import 'package:my_classes/features/students/data/datasources/student_remote_datasource.dart';
import 'package:my_classes/features/students/data/models/student_isar_model.dart';
import 'package:my_classes/features/students/data/models/student_model.dart';
import 'package:my_classes/features/students/domain/entities/student_entity.dart';
import 'package:my_classes/features/students/domain/repos/student_repo.dart';
import 'package:my_classes/features/groups/domain/repos/group_repo.dart';
import 'package:uuid/uuid.dart';

class StudentRepoImpl implements StudentRepo {
  final StudentRemoteDatasource remote;
  final StudentLocalDatasource local;
  final PaymentLocalDatasource paymentLocal;
  final NetworkInfo network;
  final GroupRepo groupRepo;
  Future<Either<Failure, void>>? _studentSync;

  StudentRepoImpl({
    required this.remote,
    required this.local,
    required this.paymentLocal,
    required this.network,
    required this.groupRepo,
  });

  @override
  Future<Either<Failure, void>> addStudent({
    required StudentEntity student,
    required String password,
  }) async {
    try {
      final isarModel = StudentIsarModel.fromEntity(student, isSynced: false)
        ..remoteId = const Uuid().v4();
      await local.saveStudent(isarModel);

      if (await network.isConnected) {
        final groupsSynced = await _syncGroupsBeforeStudents();
        if (!groupsSynced) {
          return Left(ServerFailure('تعذرت مزامنة المجموعات قبل إضافة الطالب'));
        }
        if (!await groupRepo.ensureGroupExists(student.groupId)) {
          return Left(ServerFailure('المجموعة المرتبطة بالطالب غير موجودة'));
        }
        final localStudentId = isarModel.remoteId;
        final remoteStudentId = await remote.addStudent(
          name: student.name,
          email: student.email,
          password: password,
          groupId: student.groupId,
          gradeLevel: student.gradeLevel,
          phone: student.phone,
        );
        await paymentLocal.reassignStudentId(localStudentId, remoteStudentId);
        isarModel.remoteId = remoteStudentId;
        isarModel.isSynced = true;
        await local.saveStudent(isarModel);
      }
      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم الحفظ محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log(
        'StudentRepoImpl.addStudent failed',
        error: e,
        stackTrace: stackTrace,
      );
      return Left(ServerFailure('حدث خطأ أثناء إضافة الطالب'));
    }
  }

  @override
  Future<Either<Failure, void>> updateStudent(StudentEntity student) async {
    try {
      final isarModel = StudentIsarModel.fromEntity(student, isSynced: false);
      await local.saveStudent(isarModel);

      if (await network.isConnected) {
        if (!await groupRepo.ensureGroupExists(student.groupId)) {
          return Left(ServerFailure('المجموعة المرتبطة بالطالب غير موجودة'));
        }
        await remote.updateStudent(StudentModel.fromEntity(student));
        isarModel.isSynced = true;
        await local.saveStudent(isarModel);
      }
      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم التعديل محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log(
        'StudentRepoImpl.updateStudent failed',
        error: e,
        stackTrace: stackTrace,
      );
      return Left(ServerFailure('حدث خطأ أثناء تعديل الطالب'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteStudent(String id) async {
    try {
      await local.deleteStudent(id);
      if (await network.isConnected) {
        await remote.deleteStudent(id);
      }
      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم الحذف محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log(
        'StudentRepoImpl.deleteStudent failed',
        error: e,
        stackTrace: stackTrace,
      );
      return Left(ServerFailure('حدث خطأ أثناء حذف الطالب'));
    }
  }

  @override
  Future<Either<Failure, void>> syncUnsyncedStudents() {
    return _studentSync ??= _performStudentSync().whenComplete(() {
      _studentSync = null;
    });
  }

  Future<Either<Failure, void>> _performStudentSync() async {
    try {
      if (await network.isConnected) {
        if (!await _syncGroupsBeforeStudents()) {
          return Left(
            ServerFailure('تعذرت مزامنة المجموعات قبل مزامنة الطلاب'),
          );
        }
        final unsynced = await local.getUnsyncedStudents();
        if (unsynced.isEmpty) return const Right(null);

        final ensuredGroupIds = <String>{};
        for (final isarModel in unsynced) {
          try {
            if (!ensuredGroupIds.contains(isarModel.groupId)) {
              if (!await groupRepo.ensureGroupExists(isarModel.groupId)) {
                log(
                  'Cannot sync student ${isarModel.remoteId}: '
                  'group ${isarModel.groupId} is missing locally and remotely',
                );
                continue;
              }
              ensuredGroupIds.add(isarModel.groupId);
            }
            final localStudentId = isarModel.remoteId;
            final remoteStudentId = await remote.addStudent(
              name: isarModel.name,
              email: isarModel.email,
              password: isarModel.tempPassword ?? '',
              groupId: isarModel.groupId,
              gradeLevel: isarModel.gradeLevel,
              phone: isarModel.phone,
            );
            await paymentLocal.reassignStudentId(
              localStudentId,
              remoteStudentId,
            );
            isarModel.remoteId = remoteStudentId;
            isarModel.isSynced = true;
            await local.saveStudent(isarModel);
          } catch (e, stackTrace) {
            log(
              'Failed to sync student ${isarModel.remoteId}',
              error: e,
              stackTrace: stackTrace,
            );
          }
        }
        final remaining = await local.getUnsyncedStudents();
        if (remaining.isNotEmpty) {
          return Left(ServerFailure('تعذرت مزامنة بعض الطلاب'));
        }
        log('تمت مزامنة الطلاب بنجاح!');
      }
      return const Right(null);
    } catch (e, stackTrace) {
      log('خطأ أثناء مزامنة الطلاب', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('فشلت عملية المزامنة'));
    }
  }

  Future<bool> _syncGroupsBeforeStudents() async {
    final result = await groupRepo.syncUnsyncedGroups();
    return result.fold((failure) {
      log('Cannot sync students before their groups', error: failure.message);
      return false;
    }, (_) => true);
  }

  @override
  Future<Either<Failure, List<StudentEntity>>> getAllStudents() async {
    try {
      if (await network.isConnected) {
        await syncUnsyncedStudents();
        try {
          final students = await remote.getAllStudents();
          final localStudents = await local.getAllStudents();
          if (students.isEmpty) {
            return Right(localStudents.map((e) => e.toEntity()).toList());
          }

          final studentsById = <String, StudentEntity>{
            for (final student in students) student.id: student,
          };
          for (final student in localStudents.where(
            (student) => !student.isSynced,
          )) {
            studentsById.putIfAbsent(student.remoteId, student.toEntity);
          }

          await local.saveStudents(
            students
                .map((e) => StudentIsarModel.fromEntity(e, isSynced: true))
                .toList(),
          );
          return Right(studentsById.values.toList());
        } catch (e, stackTrace) {
          log(
            'Remote students fetch failed; falling back to Isar',
            error: e,
            stackTrace: stackTrace,
          );
          final localStudents = await local.getAllStudents();
          if (localStudents.isNotEmpty) {
            return Right(localStudents.map((e) => e.toEntity()).toList());
          }
          rethrow;
        }
      } else {
        final localStudents = await local.getAllStudents();
        return Right(localStudents.map((e) => e.toEntity()).toList());
      }
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(ServerFailure('لا يوجد اتصال بالإنترنت'));
    } catch (e, stackTrace) {
      log(
        'StudentRepoImpl.getAllStudents failed',
        error: e,
        stackTrace: stackTrace,
      );
      return Left(ServerFailure('حدث خطأ أثناء تحميل الطلاب'));
    }
  }
}
