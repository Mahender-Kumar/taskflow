import '../../core/network/simulated_network.dart';
import '../../domain/entities/org_member_info.dart';
import '../../domain/repositories/org_member_repository.dart';
import '../datasources/mock_data_source.dart';

class OrgMemberRepositoryImpl implements OrgMemberRepository {
  OrgMemberRepositoryImpl(this._dataSource, this._simulatedNetwork);

  final MockDataSource _dataSource;
  final SimulatedNetwork _simulatedNetwork;

  @override
  Future<List<OrgMemberInfo>> getOrgMembers(String orgId) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final members = _dataSource.getOrgMembers(orgId);
      return members
          .map((m) {
            final user = _dataSource.findUserById(m.userId);
            if (user == null) return null;
            return OrgMemberInfo(user: user.toEntity(), role: m.role);
          })
          .whereType<OrgMemberInfo>()
          .toList(growable: false);
    });
  }

  @override
  Future<bool> isUserInOrg({required String userId, required String orgId}) async {
    await _dataSource.ensureLoaded();
    return _dataSource.findOrgMember(orgId, userId) != null;
  }
}
