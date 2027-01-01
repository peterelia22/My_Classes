import 'dart:developer';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:my_classes/core/errors/exceptions.dart';
import 'package:my_classes/core/errors/failures.dart';
import 'package:my_classes/core/network/network_info.dart';
import 'package:my_classes/features/groups/data/datasources/group_local_datasource.dart';
import 'package:my_classes/features/groups/data/datasources/group_remote_datasource.dart';
import 'package:my_classes/features/groups/data/models/group_isar_model.dart';
import 'package:my_classes/features/groups/data/models/group_model.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';
import 'package:my_classes/features/groups/domain/repos/group_repo.dart';
import 'package:uuid/uuid.dart';

class GroupRepoImpl implements GroupRepo {
  final GroupRemoteDatasource remote;
  final GroupLocalDatasource local;
  final NetworkInfo network;
  Future<Either<Failure, void>>? _groupSync;

  GroupRepoImpl({
    required this.remote,
    required this.local,
    required this.network,
  });

  @override
  Future<Either<Failure, List<GroupEntity>>> getGroups() async {
    try {
      if (await network.isConnected) {
        await syncUnsyncedGroups();
        try {
          final groups = await remote.getGroups();
          final localGroups = await local.getGroups();
          if (groups.isEmpty) {
            return Right(localGroups.map((e) => e.toEntity()).toList());
          }

          final groupsById = <String, GroupEntity>{
            for (final group in groups) group.id: group,
          };
          for (final group in localGroups.where((group) => !group.isSynced)) {
            groupsById.putIfAbsent(group.remoteId, group.toEntity);
          }

          await local.saveGroups(
            groups
                .map((e) => GroupIsarModel.fromEntity(e, isSynced: true))
                .toList(),
          );
          return Right(groupsById.values.toList());
        } catch (e, stackTrace) {
          log(
            'Remote groups fetch failed; falling back to Isar',
            error: e,
            stackTrace: stackTrace,
          );
          final localGroups = await local.getGroups();
          if (localGroups.isNotEmpty) {
            return Right(localGroups.map((e) => e.toEntity()).toList());
          }
          rethrow;
        }
      } else {
        final localGroups = await local.getGroups();
        return Right(localGroups.map((e) => e.toEntity()).toList());
      }
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(ServerFailure('لا يوجد اتصال بالإنترنت'));
    } catch (e, stackTrace) {
      log('GroupRepoImpl.getGroups failed', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('حدث خطأ أثناء تحميل المجموعات'));
    }
  }

  @override
  Future<Either<Failure, void>> addGroup(GroupEntity group) async {
    try {
      final isarModel = GroupIsarModel.fromEntity(group, isSynced: false)
        ..remoteId = const Uuid().v4();

      await local.saveGroup(isarModel);

      if (await network.isConnected) {
        final remoteModel = GroupModel.fromEntity(
          group,
          id: isarModel.remoteId,
        );
        await remote.addGroup(remoteModel);
        isarModel.isSynced = true;
        await local.saveGroup(isarModel);
      }

      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم الحفظ محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log('GroupRepoImpl.addGroup failed', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('حدث خطأ أثناء إضافة المجموعة'));
    }
  }

  @override
  Future<Either<Failure, void>> updateGroup(GroupEntity group) async {
    try {
      final isarModel = GroupIsarModel.fromEntity(group, isSynced: false);
      await local.updateGroup(isarModel);

      if (await network.isConnected) {
        await remote.updateGroup(GroupModel.fromEntity(group, id: group.id));
        isarModel.isSynced = true;
        await local.updateGroup(isarModel);
      }

      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم التعديل محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log('GroupRepoImpl.updateGroup failed', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('حدث خطأ أثناء تعديل المجموعة'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteGroup(String id) async {
    try {
      await local.deleteGroup(id);

      if (await network.isConnected) {
        await remote.deleteGroup(id);
      }

      return const Right(null);
    } on CustomException catch (e) {
      return Left(ServerFailure(e.message));
    } on SocketException {
      return Left(
        ServerFailure('تم الحذف محلياً وسيتم المزامنة عند عودة الإنترنت'),
      );
    } catch (e, stackTrace) {
      log('GroupRepoImpl.deleteGroup failed', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('حدث خطأ أثناء حذف المجموعة'));
    }
  }

  @override
  Future<Either<Failure, void>> syncUnsyncedGroups() {
    return _groupSync ??= _performGroupSync().whenComplete(() {
      _groupSync = null;
    });
  }

  Future<Either<Failure, void>> _performGroupSync() async {
    try {
      if (await network.isConnected) {
        final unsyncedGroups = await local.getUnsyncedGroups();
        if (unsyncedGroups.isEmpty) return const Right(null);

        for (final isarModel in unsyncedGroups) {
          final remoteModel = GroupModel.fromEntity(
            isarModel.toEntity(),
            id: isarModel.remoteId,
          );

          // Use upsert via addGroup (which passes documentId)
          await remote.addGroup(remoteModel);

          isarModel.isSynced = true;
          await local.saveGroup(isarModel);
        }

        log('تمت المزامنة بنجاح!');
      }
      return const Right(null);
    } catch (e, stackTrace) {
      log('خطأ أثناء المزامنة تلقائياً', error: e, stackTrace: stackTrace);
      return Left(ServerFailure('فشلت عملية المزامنة التلقائية'));
    }
  }

  @override
  Future<bool> ensureGroupExists(String id) async {
    if (!await network.isConnected) return false;
    if (await remote.groupExists(id)) return true;

    final localGroup = await local.getGroupByRemoteId(id);
    if (localGroup == null) return false;

    await remote.addGroup(
      GroupModel.fromEntity(localGroup.toEntity(), id: localGroup.remoteId),
    );
    localGroup.isSynced = true;
    await local.saveGroup(localGroup);
    return true;
  }
}
