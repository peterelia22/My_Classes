import 'package:my_classes/core/constants/backend_endpoints.dart';
import 'package:my_classes/core/services/database_sevice.dart';
import '../models/group_model.dart';

class GroupRemoteDatasource {
  final DatabaseService db;
  GroupRemoteDatasource({required this.db});

  Future<List<GroupModel>> getGroups() async {
    final data = await db.getData(path: BackendEndpoints.groups);
    return (data as List).map((e) => GroupModel.fromJson(e)).toList();
  }

  Future<void> addGroup(GroupModel group) async {
    await db.addData(
      path: BackendEndpoints.groups,
      data: group.toMap(),
      documentId: group.id,
    );
  }

  Future<void> updateGroup(GroupModel group) async {
    await db.updateData(
      path: BackendEndpoints.groups,
      documentId: group.id,
      data: group.toMap(),
    );
  }

  Future<void> deleteGroup(String id) async {
    await db.deleteData(path: BackendEndpoints.groups, documentId: id);
  }

  Future<bool> groupExists(String id) {
    return db.checksIfDataExists(path: BackendEndpoints.groups, documentId: id);
  }
}
